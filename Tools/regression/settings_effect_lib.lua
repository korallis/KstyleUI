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
-- show, and compares what the renderer draws (Snapshot below: every item Tools/render/scene.lua draws, as the page
-- draws it, and the animations playing on it) with what it drew before the write. It never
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

-- A snapshot is what the renderer draws (Tools/render/scene.lua Scene.Build, opts.read): its item list, each item as the
-- page draws it, at one time, the env's clock. So a write that changes only something the renderer draws nothing of is
-- dead by construction: an object it cannot place, one at alpha 0 through its parents or its animations, one a clipping
-- ancestor cuts off, a frame's own setter state (a button's state, the mouse, an attribute), a cooldown with its swipe,
-- edge and numbers all off, a fill with no share. Each item line holds:
--   its object's label (Label), the item kind and where the renderer put it in the draw order (Scene.DrawOrder, not the
--     order the objects were made in, which two loads may not share);
--   every field of the item, as Scene.Build gives it: its rect in screen units, alpha (its parents' and its animations'
--     at the clock), colour, vertex colour, file path, texture coordinates, masks, clipping, fill share, text, font,
--     justification and shadow; a swipe only the parts the page draws of it (Scene.SwipeParts); never the local file a
--     path resolves to, nor the marks and missing-art flags that only help a person read a render;
--   motion: the animation groups playing on the object or its parents, with the fields the renderer samples them by
--     (scene.lua animationState), so a write that changes how something moves acts. A group that is not playing draws
--     nothing. A playing group is read by what it draws over its whole run, not where the clock has it: the read samples
--     every group at the start of its run, and, while any plays, again with each one-shot group at its end, through the
--     renderer's own sampling (Scene.Build opts.settle); the end adds a line ("at end:") only for an item it paints
--     otherwise than the start. A restart reads alike; a group that starts, stops or changes its configuration still
--     counts, and one that changes nothing it draws adds nothing.
--   stacking: the items of the same draw key that it overlaps and that the renderer draws under it, so a write that
--     changes which of two overlapping pieces is on top acts, while the order unrelated pieces were made in does not;
--     two additive pieces (ADD) are left unordered, as the page sums their light in either order, and so are two pieces
--     that paint one solid colour, the same (Solid).
-- The read keeps what the page draws (Scene.Blank): a texture draws its one active paint source (Scene.PaintSource), so
-- a cleared texture draws nothing whatever colour it held. Two differences from the page are deliberate
-- (Tools/regression/README.md, The settings checker): a HIGHLIGHT layer counts as drawn (the build hovers every frame),
-- and a texture never given a file, atlas or colour counts as drawn, as the engine paints those with no Lua call the
-- stubs see.
-- The build keeps its measures in its own solver; Read puts back the three caches it leaves on stub objects, so a read
-- changes nothing the addon or a later read sees.

-- Clock(env) -> the env's clock, the one time a snapshot reads everything that changes with time at: the game's GetTime
-- where the env answers it with a plain number, else the stub's _time, else its clock _now (which time() answers and
-- animation groups start from), or nil where none is a plain number.
local function Clock(env)
	local now = type(env.GetTime) == "function" and env.GetTime() or nil
	if type(now) ~= "number" or env.issecretvalue(now) then now = rawget(env, "_time") end
	if type(now) ~= "number" then now = rawget(env, "_now") end
	return type(now) == "number" and now or nil
end

local HOVERED = setmetatable({}, { __index = function() return true end })

-- Read(env, now) -> the items Scene.Build draws at now with every frame hovered, in read mode. The build writes three
-- caches on stub objects that the stub's own measuring and the render audits read after it: a countdown's text
-- (_renderText), a fill's owner (_barOwner) and a texture's atlas size (_atlasSize, cleared on every texture); Read puts
-- each back as it was. Everything else it works out stays in its solver.
local function Read(env, now, settle)
	local saved, n = {}, 0
	local function keep(object, field)
		n = n + 3
		saved[n - 2], saved[n - 1], saved[n] = object, field, rawget(object, field)
	end
	for _, frame in ipairs(env._frames) do
		local countdown, fill = rawget(frame, "_countdown"), rawget(frame, "_barTexture")
		if countdown then keep(countdown, "_renderText") end
		if fill then keep(fill, "_barOwner") end
		for _, region in ipairs(frame._regions) do
			if region._type == "Texture" and (region._state.Atlas or rawget(region, "_atlasSize") ~= nil) then keep(region, "_atlasSize") end
		end
	end
	local scene = Scene.Build(env, { time = now, hover = HOVERED, read = true, settle = settle })
	for i = 1, n, 3 do rawset(saved[i], saved[i + 1], saved[i + 2]) end
	return scene.items
end

local LEFT_OUT = { object = true, mark = true, missing = true }
local MOTION = { "Duration", "StartDelay", "EndDelay", "Order", "Smoothing", "FromAlpha", "ToAlpha", "Offset", "ScaleFrom",
	"ScaleTo", "Degrees", "Radians", "FlipBookColumns", "FlipBookRows", "FlipBookFrames", "Target" }

-- Motion(env, object, labels, motions) -> the playing animation groups on the object and its parents, each with its
-- looping and each animation's type and the fields the renderer samples it by, or "" when none plays.
local function Motion(env, object, labels, motions)
	if object == nil then return "" end
	local known = motions[object]
	if known then return known end
	local parts = {}
	for _, group in ipairs(rawget(object, "_groups") or {}) do
		if type(rawget(group, "_playedAt")) == "number" then
			local anims = {}
			for i, anim in ipairs(rawget(group, "_anims") or {}) do
				local fields = {}
				for _, field in ipairs(MOTION) do
					local stored = anim._state[field]
					if stored then fields[#fields + 1] = field .. "=" .. Value(env, stored, labels, 1) end
				end
				anims[i] = tostring(rawget(anim, "_type")) .. "[" .. concat(fields, ";") .. "]"
			end
			parts[#parts + 1] = "group[" .. Value(env, group._state.Looping, labels, 1) .. "|" .. concat(anims, "|") .. "]"
		end
	end
	local parent = rawget(object, "_parent")
	local text = concat(parts, ";") .. (parent and Motion(env, parent, labels, motions) ~= "" and "<" .. Motion(env, parent, labels, motions) or "")
	motions[object] = text
	return text
end

-- COLOUR_FIELDS: the item fields that hold a colour, at any depth (a shadow's colour, a gradient's stops).
local COLOUR_FIELDS = { color = true, edge = true, from = true, to = true, paint = true }

-- Colour(c) -> a colour as the page paints it (Tools/render/render.js rgba): each of red, green and blue in steps of
-- 1/255, alpha as it is.
local function Colour(c)
	local function Step(v) return format("%d", math.floor((tonumber(v) or 0) * 255 + 0.5)) end
	return "rgb(" .. Step(c[1]) .. "," .. Step(c[2]) .. "," .. Step(c[3]) .. "," .. format("%.6g", c[4] or 1) .. ")"
end

-- Encode(env, value, labels, key) -> a field of an item as text: a colour as the page paints it, a number to three
-- places, a list in order, a table by sorted keys, an object by its label.
local function Encode(env, value, labels, key)
	local kind = type(value)
	if kind == "number" then return Number(value) end
	if kind ~= "table" or rawget(value, "_type") or env.issecretvalue(value) then return Value(env, value, labels, 1) end
	if COLOUR_FIELDS[key] and type(value[1]) == "number" then return Colour(value) end
	local n, parts = #value, {}
	if n > 0 and next(value, n) == nil then
		for i = 1, n do parts[i] = Encode(env, value[i], labels) end
		return "(" .. concat(parts, ",") .. ")"
	end
	local keys = {}
	for each in pairs(value) do keys[#keys + 1] = each end
	sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for i, each in ipairs(keys) do parts[i] = tostring(each) .. "=" .. Encode(env, value[each], labels, each) end
	return "{" .. concat(parts, ",") .. "}"
end

-- Tinted(item) -> a texture item with its colour and vertex colour as the one colour the page paints it in: their
-- product, as drawTexture tints a file or fills a flat colour.
local function Tinted(item)
	local out = {}
	for key, value in pairs(item) do out[key] = value end
	local colour, vertex = item.color or { 1, 1, 1, 1 }, item.vertex or { 1, 1, 1, 1 }
	out.color, out.vertex = nil, nil
	out.paint = { colour[1] * vertex[1], colour[2] * vertex[2], colour[3] * vertex[3], (colour[4] or 1) * (vertex[4] or 1) }
	out.flat = item.color ~= nil or nil
	return out
end

-- ItemLine(env, item, labels, motions) -> one line that holds everything the renderer draws of one item but its stacking
-- (see above).
local function ItemLine(env, item, labels, motions)
	local object = item.object
	local drawn = item.kind == "swipe" and Scene.SwipeParts(item) or item.kind == "texture" and Tinted(item) or item
	local fields = {}
	for key in pairs(drawn) do
		local resolvedFile = key == "file" and (drawn.path or drawn.fileID or drawn.atlas)
		if not LEFT_OUT[key] and not resolvedFile then fields[#fields + 1] = key end
	end
	sort(fields)
	local strata, level, layer, sublevel = Scene.DrawOrder(item)
	local parts = { object and Label(object, labels) or "?", "z=" .. concat({ strata, level, layer, sublevel }, ",") }
	for _, key in ipairs(fields) do parts[#parts + 1] = key .. "=" .. Encode(env, drawn[key], labels, key) end
	local motion = Motion(env, object, labels, motions)
	if motion ~= "" then parts[#parts + 1] = "motion=" .. motion end
	return concat(parts, " ")
end

local kept = setmetatable({}, { __mode = "k" })

-- Playing(env) -> true while some animation group in the load is playing.
local function Playing(env)
	for _, frame in ipairs(env._frames) do
		for _, object in ipairs({ frame, unpack(frame._regions) }) do
			for _, group in ipairs(rawget(object, "_groups") or {}) do
				if type(rawget(group, "_playedAt")) == "number" then return true end
			end
		end
	end
	return false
end

-- Solid(item) -> the one colour a normally blended texture item paints everywhere, as the page tints it (Colour), or nil:
-- a flat fill's colour, or black for a file tinted black, whose every pixel the tint makes black. Two layers of one solid
-- colour blend alike in either order.
local function Solid(item)
	if item.kind ~= "texture" or (item.blend and item.blend ~= "BLEND") or item.gradient then return nil end
	local colour, vertex = item.color, item.vertex or { 1, 1, 1, 1 }
	if colour and not (item.file or item.path or item.fileID or item.atlas) then
		return Colour({ colour[1] * vertex[1], colour[2] * vertex[2], colour[3] * vertex[3], 1 })
	end
	local black = Colour({ (colour and colour[1] or 1) * vertex[1], (colour and colour[2] or 1) * vertex[2], (colour and colour[3] or 1) * vertex[3], 1 })
	return black == Colour({ 0, 0, 0, 1 }) and black or nil
end

-- Overlap(a, b) -> true when two item rects ({ x, y, width, height }) share some area.
local function Overlap(a, b)
	return a ~= nil and b ~= nil and a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4]
end

-- Snapshot(env, observe) -> { lines = { [line] = count } }: one line per item the renderer draws (see above), plus the
-- CVars a stub keeps in env._cvars, the lines observe(env) returns for effects no frame shows, and the rounds Keep kept.
function Effect.Snapshot(env, observe)
	local lines, labels, motions = {}, {}, {}
	local function add(line)
		lines[line] = (lines[line] or 0) + 1
	end
	for _, line in ipairs(kept[env] or {}) do add(line) end
	local now = Clock(env)
	-- Phase(settle) -> each item's full line in that read, keyed by its object and kind, as a list per key.
	local function Phase(settle)
		local ties, out = {}, {}
		for _, item in ipairs(Read(env, now, settle)) do
			local line = ItemLine(env, item, labels, motions)
			local key = concat({ Scene.DrawOrder(item) }, ",")
			local tie = ties[key] or {}
			ties[key] = tie
			local under, additive, solid = {}, item.blend == "ADD", Solid(item)
			for _, other in ipairs(tie) do
				local alike = (additive and other.additive) or (solid ~= nil and solid == other.solid)
				if Overlap(other.rect, item.rect) and not alike then under[#under + 1] = other.line end
			end
			tie[#tie + 1] = { rect = item.rect, line = line, additive = additive, solid = solid }
			sort(under)
			local id = item.object or line
			out[id] = out[id] or {}
			local each = out[id]
			each[#each + 1] = under[1] and line .. " over=[" .. concat(under, " | ") .. "]" or line
		end
		return out
	end
	local start = Phase("start")
	for _, list in pairs(start) do
		for _, line in ipairs(list) do add(line) end
	end
	-- The end of each one-shot run counts only where it paints otherwise than the start: an item whose line differs, one
	-- that appears, or one that is gone ("at end: gone"). An animation that changes nothing it draws adds nothing.
	if Playing(env) then
		local finish = Phase("end")
		for id, list in pairs(finish) do
			local before = {}
			for _, line in ipairs(start[id] or {}) do before[line] = (before[line] or 0) + 1 end
			for _, line in ipairs(list) do
				if (before[line] or 0) > 0 then before[line] = before[line] - 1 else add("at end: " .. line) end
			end
		end
		for id, list in pairs(start) do
			local after = {}
			for _, line in ipairs(finish[id] or {}) do after[line] = (after[line] or 0) + 1 end
			for _, line in ipairs(list) do
				if (after[line] or 0) > 0 then after[line] = after[line] - 1 else add("at end: gone " .. line) end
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
-- EFFECT_MUTATE (a one-off campaign, never run in checks): "list" prints one line per judged row, and "freeze" judges
-- each row other than the control with its key frozen at its old value: every write stores the old value, so the
-- module's reads of the key, the SettingChanged argument included, return what they did before. A row still judged live
-- under the freeze is a survivor: something other than its own reader made the change.
local MUTATE = os.getenv("EFFECT_MUTATE")

function Effect.Judge(spec)
	local Boot = spec.boot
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

	-- Write(key, value, original) writes value, or original for a frozen row (see EFFECT_MUTATE).
	local function Write(key, value, original)
		if MUTATE == "freeze" and key ~= spec.control then value = original end
		K.Options.Write(spec.module, key, value)
	end

	local function TryValue(entry, value, base, original)
		local key = entry.row.key
		Write(key, value, original)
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
		Write(key, value, original)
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
			local after, changes, count = TryValue(entry, value, base, original)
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
		if MUTATE and key ~= spec.control then
			local sample
			for _, tried in ipairs(verdict.values) do sample = sample or tried.sample end
			io.stderr:write(concat({ "MUTATE", MUTATE, spec.label, key, tostring(verdict.acts and true or false), sample or "" }, "\t"):gsub("\n", " ") .. "\n")
		end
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
