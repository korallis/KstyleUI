-- settings_effect_lib.lua: proves that each settings row changes what the player sees, live, wherever the row shows.
--
--   local Effect = dofile("Tools/regression/settings_effect_lib.lua")
--   local result = Effect.Judge({
--     module = "CombatText", label = "CombatText under Medallions",
--     boot = function(saved) ... return env, K end,     -- a fresh load from saved data (nil: first run)
--     context = function(env, K) ... end,              -- puts the HUD style, form or state in place
--     show = function(env, K) ... end,                 -- what the player does to put the family on screen
--     control = "missColor",                           -- a sibling that already works
--     keys = { "damageColor", "critTint" },            -- or match = function(key, row) -> true
--   })
--   Effect.Assert(result)
--
-- Judge boots once, applies the context and the show, then for each row of the family that shows and is enabled:
-- writes each test value through K.Options.Write (the player's own path, no reload), runs the timers, replays the
-- show, and compares the resolved state of every visible frame and region (shown, scale, size, alpha, points, the
-- stored state of its setters, its resolved font and its animations) with the state before the write. It never
-- counts calls: modules re-apply unchanged values. A write that changes nothing is dead in that context. Writing
-- the original value back must give the original state (it switches back live). One value per row is also saved,
-- loaded fresh and shown: that state must match the live one, or the row only works after a reload.
--
-- The control row is judged first in every context. If it changes nothing, the show never reached the family and
-- the context fails as unreached, never as dead (the positive-control rule, AGENTS.md #1140).
--
-- Effect.Inert(spec) is the reverse: with the same spec, each of keys must be hidden or greyed in the context, and no
-- value written to it may change the screen. A row that hides where its value still acts fails it, not Judge.
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Scene = dofile("Tools/render/scene.lua")

local Effect = {}

local format, concat, sort = string.format, table.concat, table.sort

local function Number(value)
	if value ~= value then return "nan" end
	if value == math.huge or value == -math.huge then return tostring(value) end
	local text = format("%.3f", value)
	return text == "-0.000" and "0.000" or text
end

-- Label(object, labels) -> the object's name, or its nearest named ancestor's name followed by the types below it.
-- It carries no sibling index, so the same object reads the same in two loads that created frames in another order.
local function Label(object, labels)
	local known = labels[object]
	if known then return known end
	local name = rawget(object, "_name")
	local text
	if type(name) == "string" then
		text = name
	else
		local parent = rawget(object, "_parent")
		text = (parent and Label(parent, labels) .. ">" or "") .. tostring(rawget(object, "_type"))
	end
	labels[object] = text
	return text
end

local function Value(env, value, labels, depth)
	local kind = type(value)
	if kind == "number" then return Number(value) end
	if kind == "string" then return format("%q", value) end
	if kind == "boolean" or kind == "nil" then return tostring(value) end
	if kind ~= "table" then return kind end
	if env.issecretvalue(value) then return "secret" end
	if rawget(value, "_type") then return "<" .. Label(value, labels) .. ">" end
	if depth > 3 then return "{...}" end
	local count = rawget(value, "n")
	local parts = {}
	if type(count) == "number" then
		for i = 1, count do parts[i] = Value(env, value[i], labels, depth + 1) end
		return "(" .. concat(parts, ",") .. ")"
	end
	local keys = {}
	for key in pairs(value) do keys[#keys + 1] = key end
	sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for i, key in ipairs(keys) do parts[i] = tostring(key) .. "=" .. Value(env, value[key], labels, depth + 1) end
	return "{" .. concat(parts, ",") .. "}"
end

-- The stub keeps each setter's last arguments, so a pooled font string that showed formatted text and then plain text
-- holds both. The game shows only the last, so a line reads the resolved text and font instead of these fields.
local RESOLVED = { Text = true, FormattedText = true, Font = true, FontObject = true }

local function StateText(env, state, labels, skip, keep)
	local fields = {}
	for field in pairs(state) do
		if not (skip and skip[field]) and (not keep or keep[field]) then fields[#fields + 1] = field end
	end
	sort(fields)
	local parts = {}
	for i, field in ipairs(fields) do parts[i] = field .. "=" .. Value(env, state[field], labels, 1) end
	return concat(parts, ";")
end

local function Animations(env, object, labels)
	local groups = rawget(object, "_groups")
	if not groups then return "" end
	local parts = {}
	for _, group in ipairs(groups) do
		local anims = {}
		for i, anim in ipairs(rawget(group, "_anims") or {}) do
			anims[i] = tostring(rawget(anim, "_type")) .. "[" .. StateText(env, anim._state, labels) .. "]"
		end
		parts[#parts + 1] = "group[" .. StateText(env, group._state, labels) .. "|" .. concat(anims, "|") .. "]"
	end
	return concat(parts, ";")
end

-- Every read keeps only what the game draws, so a write that changes only something that draws nothing is dead. One
-- predicate decides every credit (Snapshot's Seen, Shows, Paints and Draws), and where the renderer decides the same
-- question it is the renderer's own decision (Tools/render/scene.lua Scene.Reader and Scene.FillPaint, with caches of
-- their own, never Scene.Build): a region draws when it is seen and not blank, numberless or empty; a frame gets a line
-- when it is seen and it paints, one of its regions draws, or a shown child frame draws. Seen means:
--   shown through its parents;
--   placed: the renderer's rect solver places it, so a frame or region with no anchor, and whatever is anchored only to
--     one, draws nothing, as the game gives it no rect. A cooldown's countdown string is placed where its cooldown is,
--     since the cooldown writes its text;
--   seen: its alpha through its parents is above 0 as the renderer reads it (a secret alpha revealed, alpha animations
--     applied, colour and vertex alpha included), so a fully transparent texture does not make its holder drawn;
--   not clipped: no ancestor that clips its children (SetClipsChildren) cuts it off wholly, as the renderer drops it.
-- And beyond seen:
--   blank: a font string that holds no text (none given, or nil or "" last, plainly or once formatted), whatever its
--     font, size or place, reads as the nothing it draws; a cooldown's countdown is blank while the cooldown does not run
--     (never set, cleared, set to duration 0 or ended), since the cooldown fills it only while it runs;
--   empty: a frame that paints nothing itself, with no region that draws and no shown child frame that draws, is left
--     out, whatever it holds besides: a box kept only to size a backdrop that is now hidden or transparent, a holder a
--     layout keeps shown and emptied for its next use (its ID, stacking and clipping kept), a frame that only takes the
--     mouse or only holds an animation, a button whose only change is its state. A frame paints itself only where the
--     renderer draws it: a cooldown's swipe while it runs, a status bar's fill, an edit box's own text;
--   bars: a status bar's fill reads as the renderer paints it (Scene.FillPaint): its drawn rect, its share (value over
--     range, or a timer at the stub's clock), its colour with the bar's applied, and its radial sector or texture
--     coordinates. The fill draws, in the renderer's order, while it lays by the region rules, Scene.FillPaint does not
--     drop it (its alpha through its parents, its colour's alpha), its offsets leave a sector, and its share covers
--     something: its rect has area and a radial share is above 0. A secret value, range or timer bypasses only the share,
--     which the secret hides. While it draws, the bar's line holds that paint, never the setters behind it; while it does
--     not, nothing of the fill. Either way the bar's own line keeps only what the renderer reads from a frame
--     (FRAME_STATE), and its other regions, such as a backing, draw by the region rules. A fill a drawn piece hangs from
--     keeps its drawn rect on its place line, so a cursor on its edge records the move;
--   empty regions: a font string whose text colour alpha is 0, a texture sized 0 wide or 0 high where its anchors do
--     not span that edge pair, and a texture whose file or atlas was cleared with no colour draw nothing (Empty); a
--     secret alpha, size or file reads as drawn;
--   masks: a mask texture gets no line of its own; a texture it masks carries the renderer's mask list (each mask's
--     drawn rect, file path and clamp), so a mask counts only through what it cuts from a texture that draws;
--   numbers: a cooldown's countdown font string (GetCountdownFontString) is left out while the cooldown hides its
--     numbers (SetHideCountdownNumbers(true)): the game draws no numbers then, whatever their font;
--   hung: lines name an anchor by its path, not its place, so any piece left out above that something drawn hangs
--     from, directly or through other anchors, keeps a line of where it sits (its scale, size and anchors) and nothing
--     else: moving it moves what hangs from it, while its colour, font or alpha draws nothing.
-- Two differences from the renderer are deliberate (Tools/regression/README.md, The settings checker): a HIGHLIGHT
-- layer counts as drawn, and a cleared texture or a missing file counts as nothing drawn.
-- A load booted for a spec with resolved = true also reads two loads that the game draws alike as alike, where the
-- stub keeps more than the game shows:
--   anchors: an omitted offset is 0 and an omitted relative point is the point itself, so SetPoint("TOP", f, "TOP")
--     and the same anchor replayed from the stub's GetPoint as SetPoint("TOP", f, "TOP", nil, nil) read alike;
--   alpha: a pooled frame keeps the last arguments of each alpha setter from the unit it showed before (a range fade's
--     SetAlphaFromBoolean beside a later SetAlpha), so the line reads the alpha the frame ends with, revealed where it
--     is secret: the game draws the alpha a secret check picks, it only hides it from Lua;
--   defaults: an alpha never set is the 1 the game starts every frame and region at, and a font string's width set to
--     0 is the unset width that lets its text size itself, so a piece a write set back to them reads as one never set;
--   size: where a region's anchors pin both side edges, or both top and bottom, the game takes that width or height
--     from the anchors, so an explicit size along it reads as unset: a ring texture sized for one layout and pinned
--     corner to corner in the next draws the same as one never sized.
local drawn = setmetatable({}, { __mode = "k" })
local ALPHA_SETTERS = { Alpha = true, AlphaFromBoolean = true }
local DRAWN_TEXT = {}
for field in pairs(RESOLVED) do DRAWN_TEXT[field] = true end
for field in pairs(ALPHA_SETTERS) do DRAWN_TEXT[field] = true end

-- FRAME_STATE: the setter state a frame's own line keeps, exactly what Tools/render/scene.lua reads from a frame: its
-- strata (scene.lua:584), whether it takes its parent's level (594) and whether it clips its children (1319, 1861). The
-- line also carries its scale (303-305), size and anchors (the rect solver), alpha (466) and animations (384-470), and
-- the level (597) and parent alpha and scale it ignores (493, 303), which the stub keeps outside the setter state. Some
-- types draw from more: a cooldown its swipe, edge and numbers (1166, 1182, 1734-1769, 1935), a scroll frame where its
-- child sits (965-966), and an edit box its own text (1677-1720, 1791-1796). Any other setter state, such as a button's
-- state, the mouse or an attribute, draws nothing by itself: it counts only through the regions it shows, hides or
-- changes, which carry their own lines, or through a behaviour check a test adds (an observe line). A status bar's fill
-- shapes are read from its paint (Fill), so its line keeps FRAME_STATE only.
local FRAME_STATE = { FrameStrata = true, UsingParentLevel = true, ClipsChildren = true }
local TYPE_STATE = {
	Cooldown = { Cooldown = true, CooldownFromDurationObject = true, DrawSwipe = true, Reverse = true, SwipeColor = true,
		SwipeTexture = true, DrawEdge = true, EdgeColor = true, EdgeScale = true, EdgeTexture = true,
		HideCountdownNumbers = true, CountdownFormatter = true },
	ScrollFrame = { ScrollChild = true, HorizontalScroll = true, VerticalScroll = true },
	EditBox = { Text = true, FormattedText = true, Font = true, FontObject = true, TextColor = true, JustifyH = true,
		JustifyV = true, ShadowOffset = true, ShadowColor = true, WordWrap = true, Spacing = true, MaxLines = true,
		TextInsets = true, MultiLine = true },
}
local FRAME_KEEP = {}

-- FrameKeep(kind) -> the setter state a frame of this type keeps on its line (FRAME_STATE and its type's).
local function FrameKeep(kind)
	if not FRAME_KEEP[kind] then
		local keep = {}
		for field in pairs(FRAME_STATE) do keep[field] = true end
		for field in pairs(TYPE_STATE[kind] or {}) do keep[field] = true end
		FRAME_KEEP[kind] = keep
	end
	return FRAME_KEEP[kind]
end

local function Anchor(point)
	if type(point[2]) == "number" then
		local n = point.n or #point
		while n > 0 and point[n] == nil do n = n - 1 end
		local out = { n = n }
		for i = 1, n do out[i] = point[i] end
		return out
	end
	return { n = 5, point[1], point[2], point[3] or point[1], point[4] or 0, point[5] or 0 }
end

local EDGES = { "LEFT", "RIGHT", "TOP", "BOTTOM" }

-- Spans(points) -> wide, tall: whether the anchors pin both side edges and both top and bottom (see size above).
local function Spans(points)
	local pinned = {}
	for _, point in ipairs(points) do
		for _, edge in ipairs(EDGES) do
			if type(point[1]) == "string" and point[1]:find(edge, 1, true) then pinned[edge] = true end
		end
	end
	return pinned.LEFT and pinned.RIGHT, pinned.TOP and pinned.BOTTOM
end

-- Children(env) -> each frame's shown child frames (see empty above).
local function Children(env)
	local children = {}
	for _, frame in ipairs(env._frames) do
		local parent = frame._parent
		if parent and frame._shown then
			children[parent] = children[parent] or {}
			children[parent][#children[parent] + 1] = frame
		end
	end
	return children
end

local function Numberless(frame, region)
	local hide = rawget(frame, "_countdown") == region and frame._state.HideCountdownNumbers
	return hide ~= nil and hide ~= false and hide[1] == true
end

-- Clock(env) -> the env's clock, the one time a snapshot reads everything that changes with time at: the game's GetTime
-- where the env answers it with a plain number, else the stub's _time, else its clock _now (which time() answers and
-- animation groups start from), or nil where none is a plain number.
local function Clock(env)
	local now = type(env.GetTime) == "function" and env.GetTime() or nil
	if type(now) ~= "number" or env.issecretvalue(now) then now = rawget(env, "_time") end
	if type(now) ~= "number" then now = rawget(env, "_now") end
	return type(now) == "number" and now or nil
end

-- Runs(env, cooldown, now) -> true while the cooldown runs, as the game decides: a setter started it and nothing cleared
-- it since (the stub's _lastCooldown), and a SetCooldown start has a duration above 0 and has not ended by now, the
-- snapshot's clock, where it has one. A secret start or duration runs: the game draws it, it only hides it from Lua. Any
-- other setter (a duration object, an expiration time) runs until Clear.
local function Runs(env, cooldown, now)
	local last = rawget(cooldown, "_lastCooldown")
	if not last then return false end
	if last.field ~= "Cooldown" then return true end
	local start, duration = last.args[1], last.args[2]
	if env.issecretvalue(start) or env.issecretvalue(duration) then return true end
	if type(duration) ~= "number" or duration <= 0 then return false end
	if type(start) ~= "number" or type(now) ~= "number" then return true end
	return start + duration > now
end

-- Unwritten(env, object) -> true for a font string or edit box that shows no text: never given any, or last given nil or
-- "", plainly or once formatted. Text that holds a secret is drawn: the game shows it, it only hides it from Lua.
local function Unwritten(env, object)
	local text = rawget(object, "_lastText")
	if not text then return true end
	for i = 1, text.n do
		if env.issecretvalue(text[i]) then return false end
	end
	if text[1] == nil then return true end
	if text ~= object._state.FormattedText then return tostring(text[1]) == "" end
	local ok, shown = pcall(format, unpack(text, 1, text.n))
	return ok and shown == ""
end

-- Blank(env, frame, region, now) -> true for a font string that shows no text (Unwritten). A cooldown's countdown font
-- string is blank exactly while the cooldown does not run at now: the cooldown writes its numbers, not SetText, and only
-- while it runs.
local function Blank(env, frame, region, now)
	if region._type ~= "FontString" then return false end
	if rawget(frame, "_countdown") == region then return not Runs(env, frame, now) end
	return Unwritten(env, region)
end

local REGION_TYPES = { Texture = true, FontString = true, MaskTexture = true, Line = true }

local function Zero(env, value)
	return type(value) == "number" and not env.issecretvalue(value) and value == 0
end

-- Empty(env, region) -> true for a region the game draws nothing of whatever its alpha and place: a font string whose
-- text colour alpha is 0, a texture its width or height sets to 0 where its anchors do not span that edge pair, and a
-- texture whose file or atlas was last set to nothing and that holds no colour. A texture never given a file stays
-- drawn: the engine fills such textures with no Lua call the stubs see (SetPortraitTexture, an aura button's icon).
local function Empty(env, region)
	local state = region._state
	if region._type == "FontString" then return state.TextColor ~= nil and Zero(env, state.TextColor[4]) end
	if region._type ~= "Texture" then return false end
	local wide, tall = Spans(region._points)
	if (not wide and Zero(env, rawget(region, "_width"))) or (not tall and Zero(env, rawget(region, "_height"))) then return true end
	if state.ColorTexture then return false end
	local file, atlas = state.Texture, state.Atlas
	local cleared = (file and (file[1] == nil or file[1] == "")) or (atlas and (atlas[1] == nil or atlas[1] == ""))
	return cleared and true or false
end

-- Secretly(env, bar) -> true when a status bar's value, range or timer is secret: the game draws it, so its fill
-- reads as drawn.
local function Secretly(env, bar)
	for _, field in ipairs({ "Value", "MinMaxValues", "TimerDuration" }) do
		for _, value in ipairs(bar._state[field] or {}) do
			if env.issecretvalue(value) then return true end
		end
	end
	return false
end

-- Line(env, object, labels, place, extra) -> one line that holds everything the player can see of a visible object, a
-- frame's only what the renderer reads from it (FRAME_STATE); with place, only where it sits (see hung above), prefixed
-- "places".
local function Line(env, object, labels, place, extra)
	local resolved = drawn[env]
	local points = {}
	for i, point in ipairs(object._points) do points[i] = Value(env, resolved and Anchor(point) or point, labels, 1) end
	local text = object._type == "FontString"
	local skip = text and (resolved and DRAWN_TEXT or RESOLVED) or resolved and ALPHA_SETTERS or nil
	local alpha = rawget(object, "_alpha")
	if resolved and env.issecretvalue(alpha) then alpha = env.Look(alpha) end
	if resolved and alpha == nil then alpha = 1 end
	local width, height = rawget(object, "_width"), rawget(object, "_height")
	if resolved then
		local wide, tall = Spans(object._points)
		if wide or (text and width == 0) then width = nil end
		if tall then height = nil end
	end
	local label, scale = Label(object, labels), "scale=" .. Number(object._scale)
	local size = "size=" .. Value(env, width, labels, 1) .. "x" .. Value(env, height, labels, 1)
	local anchors = "points=" .. concat(points, ",")
	if place then return concat({ "places", label, scale, size, anchors, extra }, " ") end
	local frame = not REGION_TYPES[object._type]
	local parts = {
		label, scale, size, "alpha=" .. Value(env, alpha, labels, 1), anchors,
		"state=" .. StateText(env, object._state, labels, skip, frame and FrameKeep(object._type) or nil),
	}
	if frame then
		parts[#parts + 1] = "level=" .. Value(env, rawget(object, "_level"), labels, 1) .. " ignores="
			.. tostring(rawget(object, "_ignoreParentAlpha") == true) .. "," .. tostring(rawget(object, "_ignoreParentScale") == true)
	end
	if text then
		parts[#parts + 1] = "text=" .. Value(env, rawget(object, "_lastText"), labels, 1)
		parts[#parts + 1] = "font=" .. Value(env, { n = 3, object:GetFont() }, labels, 1)
	end
	parts[#parts + 1] = Animations(env, object, labels)
	parts[#parts + 1] = extra
	return concat(parts, " ")
end

local kept = setmetatable({}, { __mode = "k" })

-- Resolve(env) reads every later snapshot of this load as the game draws it (see drawn above).
function Effect.Resolve(env)
	drawn[env] = true
end

-- Snapshot(env, observe) -> { lines = { [line] = count } } over every visible frame and region, plus the CVars a stub
-- keeps in env._cvars, the lines observe(env) returns for effects no frame shows, and the rounds Keep kept.
function Effect.Snapshot(env, observe)
	local lines, labels = {}, {}
	local function add(line)
		lines[line] = (lines[line] or 0) + 1
	end
	for _, line in ipairs(kept[env] or {}) do add(line) end
	-- One clock for the whole snapshot: every renderer read that changes with time (the reader's alpha, draw maps and
	-- clipping, its rect solver, the fill paint) and the cooldowns and countdowns take it.
	local now = Clock(env)
	local children, contains, reader = Children(env), {}, Scene.Reader(env, now)
	local function Visible(object)
		if REGION_TYPES[object._type] then return object._shown == true and object._parent:IsVisible() end
		return object:IsVisible()
	end
	-- Seen(object) -> the renderer draws the object at all (Tools/render/scene.lua Scene.Reader): it is shown through
	-- its parents, the renderer places it, its alpha through its parents is above 0 (a secret revealed, alpha
	-- animations applied), and no clipping ancestor cuts it off.
	-- A cooldown's countdown font string is placed where its cooldown is: the cooldown writes its numbers, so the
	-- renderer sizes the string from text Scene.Build writes there first, which a reader must not write; whether the
	-- numbers draw stays with Blank and Numberless.
	local function Placed(object)
		local owner = object._parent
		if owner and rawget(owner, "_countdown") == object then return reader.rect(owner) ~= nil end
		return reader.rect(object) ~= nil
	end
	local function Seen(object)
		return Visible(object) and Placed(object) and reader.alpha(object) > 0 and not reader.cut(object)
	end
	-- Lays(region) -> the region is seen and draws by the region rules: not blank, numberless or empty.
	local function Lays(region)
		if not Seen(region) then return false end
		local frame = region._parent
		return not (Blank(env, frame, region, now) or Numberless(frame, region) or Empty(env, region))
	end
	local paints, fills = {}, {}
	-- Paint(bar) -> what the renderer paints for a status bar's fill (Tools/render/scene.lua Scene.FillPaint): its rect,
	-- share, colour with the bar's, and its radial sector or texture coordinates, worked out once per snapshot. A fill on
	-- a HIGHLIGHT layer counts as hovered: the game shows it on hover.
	local function Paint(bar)
		if not paints[bar] then
			paints[bar] = Scene.FillPaint(env, reader.solver, bar._barTexture, bar, now, true)
		end
		return paints[bar]
	end
	-- Open(paint) -> a radial fill's offsets leave it a sector to sweep, as they do a linear fill always: known
	-- without the share, so a secret share never opens a sector the offsets close.
	local function Open(paint)
		local radial = paint.radial
		return not radial or 1 - radial.start - radial.finish > 0
	end
	-- Covers(paint) -> the share covers something: the fill's rect has area (where the bar's rect does not resolve, its
	-- share is above 0) and a radial fill's share sweeps some of its sector.
	local function Covers(paint)
		local rect, radial = paint.rect, paint.radial
		local area = rect and rect[3] > rect[1] and rect[4] > rect[2] or not rect and paint.fraction > 0
		return area and (not radial or radial.fraction > 0)
	end
	-- Fill(bar) -> what a status bar's fill texture draws, as one text for the bar's line, or nil while it draws
	-- nothing, decided in the renderer's order: it lays by the region rules (shown, placed, not blank or empty);
	-- Scene.FillPaint does not drop it (its layer, its alpha through its parents and its colour's alpha, as
	-- Scene.Build drops a fill); its offsets leave a sector open; and its share covers something. A secret value,
	-- range or timer bypasses only that last step, the one a secret hides. The text is the renderer's whole paint for
	-- the fill, never the value, range or timer behind it, so equal fills read alike however they were set.
	local function Fill(bar)
		if fills[bar] == nil then
			fills[bar] = false
			local fill = rawget(bar, "_barTexture")
			if fill and Lays(fill) then
				local paint = Paint(bar)
				if not paint.dropped and Open(paint) and (Secretly(env, bar) or Covers(paint)) then
					fills[bar] = "fill=" .. Value(env, paint, labels, 1)
				end
			end
		end
		return fills[bar] or nil
	end
	-- Shows(region) -> the region draws: a status bar's fill while Fill reads it, a mask only through a texture it
	-- masks that draws, and any other region while it lays.
	local function Shows(region)
		if region._type == "MaskTexture" then return false end
		local frame = region._parent
		if rawget(frame, "_barTexture") == region then return Fill(frame) ~= nil end
		return Lays(region)
	end
	-- Paints(frame) -> the frame draws from its own state, as only these do in the renderer: a cooldown's swipe while it
	-- runs, a status bar's fill while Fill reads it, and an edit box's own text. A frame of any other type, named or
	-- not, draws only through its regions and child frames.
	local function Paints(frame)
		if frame._type == "Cooldown" then return Runs(env, frame, now) end
		if frame._type == "StatusBar" then return rawget(frame, "_barTexture") ~= nil and Fill(frame) ~= nil end
		if frame._type == "EditBox" then return not Unwritten(env, frame) end
		return false
	end
	-- Draws(frame) -> something in the frame draws: the frame itself, seen, paints, or one of its regions shows, or a
	-- shown child frame draws.
	local function Draws(frame)
		if contains[frame] == nil then
			contains[frame] = false
			local found = Seen(frame) and Paints(frame)
			for _, region in ipairs(frame._regions) do found = found or Shows(region) end
			for _, child in ipairs(children[frame] or {}) do found = found or Draws(child) end
			contains[frame] = found
		end
		return contains[frame]
	end
	local lined, hung = {}, {}
	local function Hang(object)
		for _, point in ipairs(object._points) do
			local to = point[2]
			if type(to) == "table" and rawget(to, "_type") and not hung[to] then
				hung[to] = true
				Hang(to)
			end
		end
	end
	local function Lined(object)
		lined[object] = true
		local filled, masks = rawget(object, "_barTexture") ~= nil, rawget(object, "_masks")
		local extra = filled and Fill(object) or masks and #masks > 0 and "masks=" .. Value(env, reader.masks(object), labels, 1) or nil
		add(Line(env, object, labels, false, extra))
		Hang(object)
	end
	for _, frame in ipairs(env._frames) do
		if Seen(frame) and Draws(frame) then Lined(frame) end
		for _, region in ipairs(frame._regions) do
			if Shows(region) then Lined(region) end
		end
	end
	for _, frame in ipairs(env._frames) do
		if hung[frame] and not lined[frame] and Visible(frame) then add(Line(env, frame, labels, true)) end
		for _, region in ipairs(frame._regions) do
			if hung[region] and not lined[region] and Visible(region) then
				local rect = rawget(frame, "_barTexture") == region and Paint(frame).rect
				local spot = rect and "drawn=" .. Value(env, { n = 4, rect[1], rect[2], rect[3], rect[4] }, labels, 1) or nil
				add(Line(env, region, labels, true, spot))
			end
		end
	end
	local cvars = rawget(env, "_cvars")
	if type(cvars) == "table" then
		local names = {}
		for name in pairs(cvars) do names[#names + 1] = name end
		sort(names)
		for _, name in ipairs(names) do add("cvar " .. name .. "=" .. tostring(cvars[name])) end
	end
	for _, line in ipairs(observe and observe(env) or {}) do add("observed " .. line) end
	return { lines = lines }
end

-- Clip(line) -> the line, its middle cut when it is long: a line names the object first and ends with its state,
-- animations and text, the fields that say what it draws, while its anchors fill the middle.
local function Clip(line)
	if #line <= 240 then return line end
	return line:sub(1, 120) .. " ... " .. line:sub(-115)
end

-- Mismatch(a, b, limit, sides) -> the lines one snapshot holds more often than the other, at most limit of them, each
-- clipped, and the whole count. Lines carry no sibling index, so pooled frames that swapped places compare equal.
function Effect.Mismatch(a, b, limit, sides)
	sides = sides or { "live only:", "reload only:" }
	local out, count = {}, 0
	local function walk(from, to, side)
		for line, n in pairs(from.lines) do
			if (to.lines[line] or 0) < n then
				count = count + 1
				if #out < (limit or 4) then out[#out + 1] = side .. " " .. Clip(line) end
			end
		end
	end
	walk(a, b, sides[1])
	walk(b, a, sides[2])
	sort(out)
	return out, count
end

-- Rows(K, module) -> the schema's value rows in order, order-row children included, each with the header levels above
-- it, so Shown can prune a section the way the settings window does (KstyleUI_Options/Model.lua Visible).
function Effect.Rows(K, module)
	local out, headers = {}, {}
	local function walk(list)
		for _, row in ipairs(list or {}) do
			if row.type == "header" then
				local level = row.level or 1
				for i = #headers, 1, -1 do
					if headers[i].level >= level then headers[i] = nil end
				end
				headers[#headers + 1] = { level = level, row = row }
			elseif row.type ~= "note" and row.key then
				local above = {}
				for i, header in ipairs(headers) do above[i] = header.row end
				out[#out + 1] = { row = row, headers = above }
				if row.type == "order" then
					for _, option in ipairs(row.options) do walk(option.rows) end
				end
			end
		end
	end
	walk(K.Options.Get(module))
	return out
end

local function Passes(fn, settings)
	if not fn then return true end
	local ok, result = pcall(fn, settings)
	return ok and result and true or false
end

-- Shown(K, module, entry) -> "shown", "hidden" or "disabled", as the settings window would draw the row now.
function Effect.Shown(K, module, entry)
	local settings = K.Store.Module(module)
	for _, header in ipairs(entry.headers) do
		if not Passes(header.showWhen, settings) then return "hidden" end
	end
	if not Passes(entry.row.showWhen, settings) then return "hidden" end
	if entry.row.disabled or (entry.row.disableWhen and Passes(entry.row.disableWhen, settings)) then return "disabled" end
	return "shown"
end

local function Options(row)
	local options = row.options
	if type(options) == "function" then options = options() end
	return type(options) == "table" and options or {}
end

local function Same(a, b)
	return CoreEnv.DeepEqual(a, b) == true
end
Effect.Equal = Same

local COLOURS = { { r = 1, g = 0, b = 0 }, { r = 0.1, g = 0.3, b = 1 } }

-- Values(row, current) -> the values a player can pick that differ from the current one: both ends of a slider, two
-- colours far apart, every other choice (the first, middle and last of a list longer than four), and the other side of
-- a toggle.
function Effect.Values(row, current)
	local out = {}
	local function add(value)
		if value ~= nil and not Same(value, current) then
			for _, seen in ipairs(out) do
				if Same(seen, value) then return end
			end
			out[#out + 1] = value
		end
	end
	local kind = row.type
	if kind == "toggle" then
		add(not current)
	elseif kind == "slider" then
		add(row.min)
		add(row.max)
	elseif kind == "color" then
		for _, colour in ipairs(COLOURS) do
			local value = { r = colour.r, g = colour.g, b = colour.b }
			if type(current) == "table" and current.a ~= nil then value.a = current.a end
			add(value)
		end
	elseif kind == "text" then
		add("Effect probe")
	else
		local options = Options(row)
		local picks = #options > 4 and { options[1], options[math.floor((#options + 1) / 2)], options[#options] } or options
		for _, option in ipairs(picks) do add(option.value) end
	end
	return out
end

-- A slider's ends, a colour, a toggle and a text each draw something of their own, so every value tried must change
-- the screen. In a list of choices one may match what the current one draws (a shadow the outline already hides), so
-- the row acts when any choice does. A spec's extra values are strict too.
local STRICT = { slider = true, color = true, toggle = true, text = true }

local function ValueText(value)
	if type(value) == "table" and value.r then
		return format("{%.2f,%.2f,%.2f}", value.r, value.g, value.b)
	end
	return tostring(value)
end

-- FreshSaved(profile) -> KstyleUIDB for a player who has finished the first-run setup, so its window does not cover the
-- HUD, with profile's sections ({ HudStyle = { style = "frames" } }) saved, as a player who chose them before logging in.
function Effect.FreshSaved(profile)
	return { version = 2, profiles = { Default = CoreEnv.DeepCopy(profile or {}) }, characters = {}, layouts = {},
		account = { setupSeen = true }, devlog = {} }
end

-- Saved(env, K) -> KstyleUIDB as the game would write it at logout, without touching the live load.
function Effect.Saved(env, K)
	local saved = CoreEnv.DeepCopy(env.KstyleUIDB)
	for name, profile in pairs(saved.profiles or {}) do saved.profiles[name] = K.Store.WithoutDefaults(profile) end
	return saved
end

-- Keep(env, round) keeps what is visible now as one round of a show that plays in rounds, such as numbers that a
-- per-frame cap would push off screen before the last round; the next snapshot includes every round kept.
function Effect.Keep(env, round)
	local list = kept[env] or {}
	kept[env] = list
	local now = Effect.Snapshot(env)
	kept[env] = list
	for line, count in pairs(now.lines) do
		if not line:find("^round ") then
			for _ = 1, count do list[#list + 1] = "round " .. round .. ": " .. line end
		end
	end
end

local function Settle(env, K, spec)
	env.RunTimers()
	kept[env] = nil
	if spec.show then spec.show(env, K) end
	env.RunTimers()
end

local function Look(env, spec)
	return Effect.Snapshot(env, spec.observe)
end

-- Judge(spec) -> result: the row verdicts of one family in one context. spec fields:
--   module, label, boot(saved) -> env, K; context(env, K) and show(env, K), both optional
--   profile  optional saved sections the context loads with, such as the HUD style, so the context is a player's saved
--            choice rather than a live switch
--   control  the key of a sibling row that already works
--   keys     the family's keys, or match(key, row) -> true for each row of the family
--   values   optional (row, current, key) -> the values to try, defaulting to Effect.Values
--   extra    optional (key, row, current) -> more values to try, such as the other HUD style's default; each is
--            written even when it equals the stored value, because the frames may draw something else for it
--   observe  optional (env) -> lines for effects no frame shows, such as a global the module sets
--   combat   true for rows that move secure frames: the first value is written in combat lockdown, must raise
--            nothing, and must reach the out-of-combat result once combat ends
--   reload   false to skip the fresh-load comparison (a family whose show is not repeatable)
--   resolved true to read every snapshot of this spec's loads, rounds Keep keeps included, as the game draws it:
--            anchors with the game's defaults, the alpha a frame ends with, sizes its anchors set and a text width of
--            0 as unset (see drawn above). Use it where the stub keeps more than the game shows, and say which rule in
--            the test. Every read leaves out what the game draws nothing of, resolved or not.
function Effect.Judge(spec)
	local function Boot(saved)
		local booted, kit = spec.boot(saved)
		if spec.resolved then Effect.Resolve(booted) end
		return booted, kit
	end
	local env, K = Boot(Effect.FreshSaved(spec.profile))
	if spec.context then spec.context(env, K) end
	Settle(env, K, spec)
	local result = { label = spec.label, module = spec.module, rows = {}, problems = {}, keys = {} }
	local entries, byKey = {}, {}
	for _, entry in ipairs(Effect.Rows(K, spec.module)) do byKey[entry.row.key] = entry end
	local wanted = {}
	if spec.keys then
		for _, key in ipairs(spec.keys) do
			wanted[key] = true
			if not byKey[key] then result.problems[#result.problems + 1] = spec.label .. ": " .. key .. " has no settings row" end
		end
	end
	for _, entry in ipairs(Effect.Rows(K, spec.module)) do
		local key = entry.row.key
		if key ~= spec.control and (wanted[key] or (spec.match and spec.match(key, entry.row))) then
			entries[#entries + 1] = entry
		end
	end
	local function problem(text) result.problems[#result.problems + 1] = spec.label .. ": " .. text end

	local function TryValue(entry, value, base)
		local key = entry.row.key
		K.Options.Write(spec.module, key, value)
		Settle(env, K, spec)
		local after = Look(env, spec)
		local changes, count = Effect.Mismatch(base, after, 4, { "before:", "after:" })
		return after, changes, count
	end

	local function InCombat(entry, value, after, original, base)
		local key, errors = entry.row.key, #env._errors
		K.Options.Write(spec.module, key, original)
		Settle(env, K, spec)
		env.SetCombat(true)
		K.Options.Write(spec.module, key, value)
		Settle(env, K, spec)
		env.SetCombat(false)
		Settle(env, K, spec)
		if #env._errors > errors then
			problem(key .. " = " .. ValueText(value) .. " written in combat raised: " .. tostring(env._errors[errors + 1]))
		end
		local lines, count = Effect.Mismatch(after, Look(env, spec))
		if count > 0 then
			problem(key .. " = " .. ValueText(value) .. " written in combat does not reach the same result once combat ends: "
				.. concat(lines, " || "))
		end
	end

	local function Restore(entry, original, base)
		K.Options.Write(spec.module, entry.row.key, original)
		Settle(env, K, spec)
		local back = Look(env, spec)
		local changes, count = Effect.Mismatch(base, back, 4, { "first:", "now:" })
		if count > 0 then
			problem(entry.row.key .. " does not switch back live to " .. ValueText(original) .. "; " .. count
				.. " lines still differ: " .. concat(changes, " || "))
		end
	end

	local function Fresh()
		local fresh, kit = Boot(Effect.Saved(env, K))
		Settle(fresh, kit, spec)
		return Look(fresh, spec)
	end

	local baseline = spec.reload ~= false and Effect.Mismatch(Look(env, spec), Fresh(), 8)
	if baseline and #baseline > 0 then
		problem("the context itself draws differently after a reload than live, before any row is written: " .. concat(baseline, " || "))
	end

	local function Reload(entry, value, live)
		local lines, count = Effect.Mismatch(live, Fresh())
		if count > 0 then
			problem(entry.row.key .. " = " .. ValueText(value) .. " draws differently after a reload than live (" .. count
				.. " lines): " .. concat(lines, " || "))
		end
		return count == 0
	end

	local function Judge(entry)
		local key = entry.row.key
		local verdict = { key = key, context = spec.label, values = {} }
		local shown = Effect.Shown(K, spec.module, entry)
		verdict.shown = shown
		if shown ~= "shown" then return verdict end
		local original = K.Options.Copy(K.Options.Read(spec.module, key))
		local values = (spec.values or Effect.Values)(entry.row, original, key)
		local regular = #values
		for _, value in ipairs(spec.extra and spec.extra(key, entry.row, original) or {}) do values[#values + 1] = value end
		local base = Look(env, spec)
		local strict = STRICT[entry.row.type]
		if #values == 0 then problem(key .. " offers no value other than its current one to try") end
		local changed = false
		for i, value in ipairs(values) do
			local after, changes, count = TryValue(entry, value, base)
			verdict.values[#verdict.values + 1] = { value = ValueText(value), changed = count, sample = changes[1] }
			if count == 0 and (strict or i > regular) then
				verdict.dead = verdict.dead or ValueText(value)
			elseif count > 0 and not changed then
				changed = true
				if spec.reload ~= false then verdict.live = Reload(entry, value, after) end
				if spec.combat then InCombat(entry, value, after, original, base) end
			end
			Restore(entry, original, base)
		end
		if not changed and #values > 0 then verdict.dead = verdict.dead or ValueText(values[1]) end
		verdict.acts = changed and not verdict.dead
		return verdict
	end

	local controlEntry = spec.control and byKey[spec.control]
	if spec.control and not controlEntry then
		problem("the control " .. spec.control .. " has no settings row")
	elseif controlEntry then
		local control = Judge(controlEntry)
		result.control = control
		if control.shown ~= "shown" then
			problem("the control " .. spec.control .. " is " .. control.shown .. " in this context")
		elseif not control.acts then
			result.unreached = true
			problem("unreached: the control " .. spec.control .. " changed nothing, so the show never put the family on screen")
		end
	end
	if not result.unreached then
		for _, entry in ipairs(entries) do
			local verdict = Judge(entry)
			result.rows[#result.rows + 1] = verdict
			result.keys[verdict.key] = verdict
			if verdict.dead then
				problem(verdict.key .. " is dead: writing " .. verdict.dead .. " changed nothing on screen")
			end
		end
	end
	if #env._errors > 0 then problem("raised: " .. tostring(env._errors[1])) end
	result.env, result.K = env, K
	return result
end

-- Inert(spec) -> result: the reverse of Judge. Judge skips a row its context hides or greys, so a row that hides
-- where it still acts passes it. Inert takes Judge's spec, with keys the rows that must be hidden or greyed in this
-- context; Judge boots the context and proves with the control, a shown sibling that acts, that the show reaches the
-- screen. Then each row must not show here, and each value Values and extra offer, written through K.Options.Write as
-- a value saved in another context or an earlier version loads, must change nothing on screen. A greyed row counts: the
-- player sees its value but cannot change it, so the value must not act either.
function Effect.Inert(spec)
	local scene = {}
	for field, value in pairs(spec) do scene[field] = value end
	scene.keys, scene.match, scene.extra, scene.reload, scene.combat = nil, nil, nil, false, nil
	local result = Effect.Judge(scene)
	if not result.control or result.unreached then return result end
	local env, K, errors = result.env, result.K, #result.env._errors
	local byKey = {}
	for _, entry in ipairs(Effect.Rows(K, spec.module)) do byKey[entry.row.key] = entry end
	local function problem(text) result.problems[#result.problems + 1] = spec.label .. ": " .. text end
	for _, key in ipairs(spec.keys) do
		local entry = byKey[key]
		local shown = entry and Effect.Shown(K, spec.module, entry) or "missing"
		local verdict = { key = key, context = spec.label, shown = shown, values = {}, inert = true }
		result.rows[#result.rows + 1], result.keys[key] = verdict, verdict
		if shown == "missing" then
			problem(key .. " has no settings row")
		elseif shown == "shown" then
			problem(key .. " shows in this context, so it cannot be judged inert here")
		else
			local original = K.Options.Copy(K.Options.Read(spec.module, key))
			local base = Look(env, scene)
			local values = (spec.values or Effect.Values)(entry.row, original, key)
			for _, value in ipairs(spec.extra and spec.extra(key, entry.row, original) or {}) do values[#values + 1] = value end
			if #values == 0 then problem(key .. " offers no value other than its current one to try") end
			for _, value in ipairs(values) do
				K.Options.Write(spec.module, key, value)
				Settle(env, K, scene)
				local changes, count = Effect.Mismatch(base, Look(env, scene), 4, { "before:", "after:" })
				verdict.values[#verdict.values + 1] = { value = ValueText(value), changed = count, sample = changes[1] }
				if count > 0 then
					verdict.inert = false
					problem(key .. " is " .. shown .. " but writing " .. ValueText(value) .. " changed " .. count .. " lines on screen: "
						.. concat(changes, " || "))
				end
				K.Options.Write(spec.module, key, original)
				Settle(env, K, scene)
			end
		end
	end
	if #env._errors > errors then problem("raised: " .. tostring(env._errors[errors + 1])) end
	return result
end

-- Exact(spec) -> results: Judge, then Inert on each row the context hides or greys, so the family's rows show exactly
-- where they act. The test names no row as hidden: a rule that hides an acting row fails Inert, and one that shows a
-- dead row fails Judge. Both loads are dropped from the results.
function Effect.Exact(spec)
	local judged = Effect.Judge(spec)
	local results, hidden = { judged }, {}
	for _, verdict in ipairs(judged.rows) do
		if verdict.shown ~= "shown" then hidden[#hidden + 1] = verdict.key end
	end
	judged.env, judged.K = nil, nil
	if hidden[1] and not judged.unreached then
		local scene = {}
		for field, value in pairs(spec) do scene[field] = value end
		scene.keys, scene.match = hidden, nil
		local inert = Effect.Inert(scene)
		inert.env, inert.K = nil, nil
		results[2] = inert
	end
	collectgarbage()
	return results
end

-- Jumps(K) -> problems: from now on, each settings jump to a row (K.Options.Open with a target that names a key) adds
-- a problem when that row is not shown as the jump is made, then jumps: the window cannot land on a hidden or greyed
-- row, and opens Elements when the row is not listed (KstyleUI_Options/Window.lua Show). Read the list after the
-- player's clicks; a test that wants the jump made counts the calls of the Open it stubs first.
function Effect.Jumps(K)
	local problems, open = {}, K.Options.Open
	K.Options.Open = function(target, ...)
		if type(target) == "table" and target.key then
			local shown = "missing"
			for _, entry in ipairs(Effect.Rows(K, target.module)) do
				if entry.row.key == target.key then shown = Effect.Shown(K, target.module, entry) end
			end
			if shown ~= "shown" then
				problems[#problems + 1] = "a jump to " .. tostring(target.module) .. " " .. target.key .. " lands on a row that is " .. shown
			end
		end
		return open(target, ...)
	end
	return problems
end

-- Covered(results, keys) -> problems for each key that no context judged while its row showed.
function Effect.Covered(results, keys)
	local problems = {}
	for _, key in ipairs(keys) do
		local judged = false
		for _, result in ipairs(results) do
			local verdict = result.keys[key]
			judged = judged or (verdict and verdict.shown == "shown" and verdict.acts)
		end
		if not judged then problems[#problems + 1] = key .. " was never shown and judged in any context" end
	end
	return problems
end

-- Assert(results, extra) fails with every problem at once, so one run names every dead row.
function Effect.Assert(results, extra)
	local problems = {}
	for _, result in ipairs(results) do
		for _, text in ipairs(result.problems) do problems[#problems + 1] = text end
	end
	for _, text in ipairs(extra or {}) do problems[#problems + 1] = text end
	if #problems > 0 then
		error(#problems .. " settings problems:\n  " .. concat(problems, "\n  "), 0)
	end
end

-- Print(results) prints Report's lines when EFFECT_REPORT is set, for the result file; a normal run stays quiet.
function Effect.Print(results)
	if os.getenv("EFFECT_REPORT") then
		for _, line in ipairs(Effect.Report(results)) do print(line) end
	end
end

-- Report(results) -> one line per judged row: key, context, verdict and the values tried, for the result file.
function Effect.Report(results)
	local out = {}
	for _, result in ipairs(results) do
		for _, verdict in ipairs(result.rows) do
			local tried = {}
			for i, v in ipairs(verdict.values) do tried[i] = v.value .. ":" .. v.changed end
			out[#out + 1] = format("%s | %s | %s | %s", verdict.key, result.label,
				verdict.shown ~= "shown" and verdict.shown .. (verdict.inert == false and ", acts" or verdict.inert and ", inert" or "")
					or (verdict.acts and "acts" or "dead"), concat(tried, " "))
		end
	end
	return out
end

return Effect
