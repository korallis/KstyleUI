-- test-settings-effect-checker.lua: the settings checker reads a load as the renderer draws it (Tools/render/scene.lua), so it sees a texture, text, fill, swipe, edit box text or mask only where the renderer draws it, at the env's one clock, with secrets revealed: an emptied holder, an unplaced or clipped piece, a piece at alpha 0 through its parents or an animation that holds it there, an alpha an animation overrides, a cooldown that is idle or has its swipe, edge and numbers off, hidden countdown numbers, a fill with no share or a closed radial sector, a cleared or zero-sized texture, text with no colour alpha and a button's state alone change nothing it reads, and Judge calls a row dead that changes only those; while anything that draws (a texture, its alpha, a moved piece, a running fill, a visible swipe, a pushed texture) reads as changed, and Judge certifies those rows.
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

-- Drawn(dress) -> the snapshot of a load with one box on screen and, when dress is given, an unnamed holder
-- over it that dress(env, holder) fills.
local function Drawn(dress)
	local env, K = W.New({ setup = function(e) e.SetCallLog(false) end })
	local box = env.CreateFrame("Frame", nil, K.Scale.Root())
	box:SetSize(100, 100)
	box:SetPoint("CENTER")
	local fill = box:CreateTexture(nil, "ARTWORK")
	fill:SetAllPoints(box)
	fill:SetColorTexture(0.2, 0.2, 0.2, 1)
	if dress then
		local holder = env.CreateFrame("Frame", nil, box)
		holder:SetAllPoints(box)
		holder:SetID(1)
		holder:SetFrameLevel(5)
		holder:SetFrameStrata("HIGH")
		holder:SetClipsChildren(true)
		holder:SetAlpha(0.5)
		dress(env, holder)
	end
	env.RunTimers()
	return Effect.Snapshot(env)
end

local function DrawingChild(env, holder)
	local child = env.CreateFrame("Frame", nil, holder)
	child:SetAllPoints(holder)
	local paint = child:CreateTexture(nil, "ARTWORK")
	paint:SetAllPoints(child)
	paint:SetColorTexture(1, 0, 0, 1)
end

local CASES = {
	{ "an emptied holder", false, function() end },
	{ "a chain of emptied holders", false, function(env, holder) env.CreateFrame("Frame", nil, holder):SetAllPoints(holder) end },
	{ "a holder whose only texture is hidden", false, function(_, holder) holder:CreateTexture(nil, "ARTWORK"):Hide() end },
	{ "a holder its own setters only flag", false, function(_, holder)
		holder:SetToplevel(true)
		holder:SetUsingParentLevel(true)
		holder:SetFlattensRenderLayers(true)
		holder:SetHitRectInsets(2, 2, 2, 2)
		holder:SetDrawLayerEnabled("ARTWORK", false)
	end },
	{ "a holder that only takes the mouse", false, function(_, holder) holder:EnableMouse(true) end },
	{ "a holder that shows a texture", true, function(_, holder)
		local paint = holder:CreateTexture(nil, "ARTWORK")
		paint:SetAllPoints(holder)
		paint:SetColorTexture(1, 1, 1, 1)
	end },
	{ "a holder with a cooldown that draws from its state", true, function(env, holder)
		local cooldown = env.CreateFrame("Cooldown", nil, holder)
		cooldown:SetAllPoints(holder)
		cooldown:SetCooldown(env._now, 10)
	end },
	{ "a holder with a child that draws", true, function(env, holder) DrawingChild(env, holder) end },
}

local bare = Drawn(nil)
local problems, seen = {}, 0
for _, case in ipairs(CASES) do
	local label, draws, dress = case[1], case[2], case[3]
	local lines, count = Effect.Mismatch(Drawn(dress), bare)
	if count > 0 then seen = seen + 1 end
	if (count > 0) ~= draws then
		problems[#problems + 1] = label .. (draws and ": reads as nothing" or ": reads as drawn: " .. table.concat(lines, "; "))
	end
end
-- A report names what a line draws even when its fields make it long: the item's kind stays in the clipped line.
local cooldown
for _, case in ipairs(CASES) do
	if case[1]:find("cooldown", 1, true) then cooldown = case end
end
assert(cooldown, "the cooldown case is gone")
local report = table.concat((Effect.Mismatch(Drawn(cooldown[3]), bare, 99)), "\n")
if not report:find('kind="swipe"', 1, true) then
	problems[#problems + 1] = "a long line's report leaves out the state that draws: " .. report
end

-- A holder whose child draws keeps its own line, which says where it sits: the child's line names the holder by path,
-- so moving the holder alone shows only there.
local _, moved = Effect.Mismatch(Drawn(DrawingChild), Drawn(function(env, holder)
	holder:ClearAllPoints()
	holder:SetPoint("TOPLEFT", holder:GetParent(), "TOPLEFT", 10, -10)
	holder:SetSize(50, 50)
	DrawingChild(env, holder)
end))
if moved == 0 then problems[#problems + 1] = "a holder with a child that draws, moved: reads as unmoved" end
-- A piece a write set back to the game's own starting value reads as one never set: alpha 1, and a text width of 0,
-- which lets the text size itself. A text given a real width still reads.
local function Text(width)
	return function(_, holder)
		local text = holder:CreateFontString(nil, "ARTWORK")
		text:SetPoint("CENTER", holder, "CENTER")
		text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
		text:SetText("Rail seat")
		if width then text:SetWidth(width) end
	end
end
local function Tile(alpha)
	return function(_, holder)
		local tile = holder:CreateTexture(nil, "ARTWORK")
		tile:SetAllPoints(holder)
		tile:SetTexture("Interface\\Buttons\\WHITE8X8")
		if alpha then tile:SetAlpha(alpha) end
	end
end
-- Countdown(hide, size) dresses a holder with a cooling cooldown whose countdown numbers, in a font of size, it hides or
-- shows: the game draws hidden numbers in no font.
local function Countdown(hide, size)
	return function(env, holder)
		local timer = env.CreateFrame("Cooldown", nil, holder)
		timer:SetAllPoints(holder)
		timer:SetCooldown(env._now, 10)
		timer:SetHideCountdownNumbers(hide)
		timer:GetCountdownFontString():SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE")
	end
end
-- Hung(x, colour, anchor) dresses a holder with an anchor at x, an empty frame ("frame"), a frame at alpha 0 ("faded")
-- or a font string that holds no text in colour, and a visible text hung from it: moving the anchor moves what the
-- player sees, recolouring a blank one does not.
local function Hung(x, colour, anchor)
	return function(env, holder)
		local base
		if anchor == "frame" or anchor == "faded" then
			base = env.CreateFrame("Frame", nil, holder)
			base:SetSize(10, 10)
			if anchor == "faded" then
				base:SetAlpha(0)
				local paint = base:CreateTexture(nil, "ARTWORK")
				paint:SetAllPoints(base)
				paint:SetColorTexture(1, 1, 1, 1)
			end
		else
			base = holder:CreateFontString(nil, "ARTWORK")
			base:SetSize(40, 12)
			base:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
			base:SetText("")
			base:SetTextColor(colour, colour, colour, 1)
		end
		base:SetPoint("LEFT", holder, "LEFT", x, 0)
		local text = holder:CreateFontString(nil, "OVERLAY")
		text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
		text:SetText("You")
		text:SetAllPoints(base)
	end
end
-- Clocked(env, now) moves the stub's one clock to now (env._now, which GetTime then reads, and the start of every playing
-- animation group with it) and gives it the game's timer directions, so a timer bar fills by its duration object
-- ({ start, finish }) as the renderer reads it (Tools/render/scene.lua Scene.BarFraction).
local function Clocked(env, now)
	local shift = now - env._now
	for _, frame in ipairs(env._frames) do
		for _, object in ipairs({ frame, unpack(frame._regions) }) do
			for _, group in ipairs(rawget(object, "_groups") or {}) do
				if group._playedAt then group._playedAt = group._playedAt + shift end
			end
		end
	end
	env._now = now
	env.GetTime = function() return env._now end
	env.Enum = env.Enum or {}
	env.Enum.StatusBarTimerDirection = env.Enum.StatusBarTimerDirection or { ElapsedTime = 0, RemainingTime = 1 }
end
-- Idle(start) dresses a holder with a cooldown whose countdown is in a font of size, run by start(env, timer): the game
-- draws countdown numbers only while the cooldown runs.
local function Idle(start, size)
	return function(env, holder)
		Clocked(env, 100)
		local timer = env.CreateFrame("Cooldown", nil, holder)
		timer:SetAllPoints(holder)
		start(timer)
		timer:GetCountdownFontString():SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE")
	end
end
local function Never() end
local function Zero(timer) timer:SetCooldown(90, 0) end
local function Ended(timer) timer:SetCooldown(50, 30) end
local function Running(timer) timer:SetCooldown(90, 30) end
local function Restarted(timer)
	timer:Clear()
	timer:SetCooldown(90, 30)
end
-- Unplaced(tint) dresses a holder with a frame with no anchor, laid with a texture in tint: neither the game nor the
-- renderer gives it a rect, so nothing on it draws.
local function Unplaced(tint)
	return function(env, holder)
		local frame = env.CreateFrame("Frame", nil, holder)
		frame:SetSize(20, 20)
		local fill = frame:CreateTexture(nil, "ARTWORK")
		fill:SetAllPoints(frame)
		fill:SetColorTexture(tint, tint, tint, 1)
	end
end
-- Stray(tint) dresses a holder with a texture given no anchor of its own, in tint: it has no rect, so it draws nothing.
local function Stray(tint)
	return function(_, holder)
		local texture = holder:CreateTexture(nil, "ARTWORK")
		texture:SetSize(10, 10)
		texture:SetColorTexture(tint, tint, tint, 1)
	end
end
-- Masked(shown, path) dresses a holder with a texture, shown or hidden, under a mask drawn from path: a mask draws only
-- through a shown texture it masks.
local function Masked(shown, path)
	return function(_, holder)
		local texture = holder:CreateTexture(nil, "ARTWORK")
		texture:SetAllPoints(holder)
		texture:SetColorTexture(1, 1, 1, 1)
		local mask = holder:CreateMaskTexture()
		mask:SetAllPoints(texture)
		mask:SetTexture(path)
		texture:AddMaskTexture(mask)
		texture:SetShown(shown)
	end
end
-- Inked(alpha, size) dresses a holder with a text in a font of size whose text colour alpha is alpha; Sized(width) one
-- with a white texture width wide; "secret <n>" for either gives a secret n, which the renderer reveals and draws as n,
-- as the game draws a secret it hides from Lua; Unfilled(size) one with a texture given no file, size wide, which the engine may
-- fill with no Lua call (a portrait, an aura icon), and Cleared(size) one whose file was cleared.
local function Inked(alpha, size)
	return function(env, holder)
		local text = holder:CreateFontString(nil, "OVERLAY")
		text:SetPoint("CENTER", holder, "CENTER")
		text:SetFont("Fonts\\FRIZQT__.TTF", size, "")
		text:SetText("Ink")
		text:SetTextColor(1, 1, 1, type(alpha) == "string" and env.Secret(tonumber(alpha:match("%d+"))) or alpha)
	end
end
local function Sized(width)
	return function(env, holder)
		local texture = holder:CreateTexture(nil, "ARTWORK")
		texture:SetPoint("CENTER", holder, "CENTER")
		texture:SetSize(type(width) == "string" and env.Secret(tonumber(width:match("%d+"))) or width, 10)
		texture:SetColorTexture(1, 1, 1, 1)
	end
end
local function Unfilled(size)
	return function(_, holder)
		local texture = holder:CreateTexture(nil, "ARTWORK")
		texture:SetPoint("CENTER", holder, "CENTER")
		texture:SetSize(size, size)
	end
end
local function Cleared(size)
	return function(_, holder)
		local texture = holder:CreateTexture(nil, "ARTWORK")
		texture:SetPoint("CENTER", holder, "CENTER")
		texture:SetSize(size, size)
		texture:SetTexture(nil)
	end
end
-- Bar(value, width) dresses a holder with a status bar the addon made, with a bar texture, a range of 0 to 1 and value
-- ("secret <n>" for a secret n, drawn as n), width wide: its fill draws while the value is above the minimum.
local function Bar(value, width)
	return function(env, holder)
		local bar = env.CreateFrame("StatusBar", nil, holder)
		bar:SetPoint("CENTER", holder, "CENTER")
		bar:SetSize(width, 6)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(type(value) == "string" and env.Secret(tonumber(value:match("[%d.]+"))) or value)
	end
end
-- Faded(value, alpha, width, backed) dresses a holder with a status bar the addon made, width wide, holding value of 0
-- to 1 with a fill at alpha, and, when backed, a visible backing laid over the bar: the fill's state counts only while
-- the fill draws, and the backing draws whatever the fill does.
local function Faded(value, alpha, width, backed)
	return function(env, holder)
		local bar = env.CreateFrame("StatusBar", nil, holder)
		bar:SetPoint("CENTER", holder, "CENTER")
		bar:SetSize(width, 6)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:GetStatusBarTexture():SetAlpha(alpha)
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(value)
		if backed then
			local backing = bar:CreateTexture(nil, "BACKGROUND")
			backing:SetAllPoints(bar)
			backing:SetColorTexture(0.1, 0.1, 0.1, 1)
		end
	end
end
-- Timed(r) dresses a holder with a status bar the addon made that counts a duration object down by SetTimerDuration,
-- as a timer bar does, its fill in red r and no value of its own: the engine fills it.
local function Timed(r)
	return function(env, holder)
		Clocked(env, 3)
		local bar = env.CreateFrame("StatusBar", nil, holder)
		bar:SetPoint("CENTER", holder, "CENTER")
		bar:SetSize(40, 6)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:SetTimerDuration({ start = 1, finish = 5 })
		bar:SetStatusBarColor(r, 0, 0, 1)
	end
end
-- Ticking(alpha, seconds, direction) dresses a holder with a backed status bar the addon made, its fill at alpha,
-- counting a duration object of seconds from second 1 down by SetTimerDuration in direction at second 2: while the
-- fill draws nothing, no fill field reaches the screen, the timer included.
local function Ticking(alpha, seconds, direction)
	return function(env, holder)
		Clocked(env, 2)
		local bar = env.CreateFrame("StatusBar", nil, holder)
		bar:SetPoint("CENTER", holder, "CENTER")
		bar:SetSize(40, 6)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:GetStatusBarTexture():SetAlpha(alpha)
		bar:SetTimerDuration({ start = 1, finish = 1 + seconds }, 0, direction)
		local backing = bar:CreateTexture(nil, "BACKGROUND")
		backing:SetAllPoints(bar)
		backing:SetColorTexture(0.1, 0.1, 0.1, 1)
	end
end
-- Made(redFirst, gap, blend, shade) dresses a holder with a red and a blue opaque unnamed texture on one layer, in blend
-- mode blend, the red made first or second, gap apart; with shade, each shows a file tinted grey shade at its own alpha.
-- Apart, the order they were made in draws nothing; overlapping, the later one draws on top, unless both add their
-- light (ADD), which the page sums in either order, or both paint one solid colour (black), whose layers blend alike in
-- either order.
local function Made(redFirst, gap, blend, shade)
	return function(_, holder)
		local function Square(x, r, b)
			local tile = holder:CreateTexture(nil, "ARTWORK")
			tile:SetPoint("TOPLEFT", holder, "TOPLEFT", x, -2)
			tile:SetSize(10, 10)
			tile:SetColorTexture(r, 0, b, 1)
			if blend then tile:SetBlendMode(blend) end
			if shade then
				tile:SetTexture("Media/Logo/Logo64.png")
				tile:SetVertexColor(shade, shade, shade, r > 0 and 0.7 or 0.4)
			end
		end
		if redFirst then
			Square(2, 1, 0)
			Square(2 + gap, 0, 1)
		else
			Square(2 + gap, 0, 1)
			Square(2, 1, 0)
		end
	end
end
local PAIRS = {
	{ "two apart textures on one layer, made in the other order", Made(true, 20), Made(false, 20), false },
	{ "two overlapping textures on one layer, made in the other order", Made(true, 4), Made(false, 4), true },
	{ "two overlapping additive textures on one layer, made in the other order", Made(true, 4, "ADD"), Made(false, 4, "ADD"), false },
	{ "two overlapping files tinted black on one layer, made in the other order", Made(true, 4, nil, 0), Made(false, 4, nil, 0), false },
	{ "two overlapping files tinted white on one layer, made in the other order", Made(true, 4, nil, 1), Made(false, 4, nil, 1), true },
	{ "a backed bar with a transparent fill, its timer direction changed", Ticking(0, 5, 0), Ticking(0, 5, 1), false },
	{ "a backed bar with a transparent fill, its timer duration changed", Ticking(0, 5, 0), Ticking(0, 9, 0), false },
	{ "a backed bar with an opaque fill, its timer direction changed", Ticking(1, 5, 0), Ticking(1, 5, 1), true },
	{ "a timer bar the engine fills, recoloured", Timed(1), Timed(0.5), true },
	{ "a backed bar with an opaque fill, its value changed", Faded(0.8, 1, 40, true), Faded(0.5, 1, 40, true), true },
	{ "a backed bar with a transparent fill, its value changed", Faded(0.8, 0, 40, true), Faded(0.5, 0, 40, true), false },
	{ "a half-full bar with a transparent fill, resized", Faded(0.5, 0, 40), Faded(0.5, 0, 20), false },
	{ "a half-full bar with an opaque fill, resized", Faded(0.5, 1, 40), Faded(0.5, 1, 20), true },
	{ "a status bar at its minimum, resized", Bar(0, 40), Bar(0, 20), false },
	{ "a status bar above its minimum, resized", Bar(0.5, 40), Bar(0.5, 20), true },
	{ "a status bar of secret value 0.5, resized", Bar("secret 0.5", 40), Bar("secret 0.5", 20), true },
	{ "a status bar of secret value 0, resized", Bar("secret 0", 40), Bar("secret 0", 20), false },
	{ "a text whose colour alpha is a secret 1, in a larger font", Inked("secret 1", 20), Inked("secret 1", 12), true },
	{ "a text whose colour alpha is a secret 0, in a larger font", Inked("secret 0", 20), Inked("secret 0", 12), false },
	{ "a text whose colour alpha is 0, in a larger font", Inked(0, 20), Inked(0, 12), false },
	{ "a 0-wide texture against one 10 wide", Sized(0), Sized(10), true },
	{ "a texture of secret width 10 against one 10 wide", Sized("secret 10"), Sized(10), false },
	{ "a texture of secret width 20 against one 10 wide", Sized("secret 20"), Sized(10), true },
	{ "a texture never given a file, resized", Unfilled(20), Unfilled(10), true },
	{ "a texture whose file was cleared, resized", Cleared(20), Cleared(10), false },
	{ "a texture with no anchor, recoloured", Stray(0.5), Stray(1), false },
	{ "a mask over a hidden texture, redrawn", Masked(false, "Dot.png"), Masked(false, "Ring.png"), false },
	{ "a mask over a shown texture, redrawn", Masked(true, "Dot.png"), Masked(true, "Ring.png"), true },
	{ "a frame with no anchor, recoloured", Unplaced(0.5), Unplaced(1), false },
	{ "the countdown of a cooldown never set, in a larger font", Idle(Never, 20), Idle(Never, 12), false },
	{ "the countdown of a cooldown set to duration 0, in a larger font", Idle(Zero, 20), Idle(Zero, 12), false },
	{ "the countdown of a cooldown that has ended, in a larger font", Idle(Ended, 20), Idle(Ended, 12), false },
	{ "the countdown of a running cooldown, in a larger font", Idle(Running, 20), Idle(Running, 12), true },
	{ "the countdown of a cooldown cleared and set again, in a larger font", Idle(Restarted, 20), Idle(Restarted, 12), true },
	{ "a blank label a shown text hangs from, moved", Hung(20, 1), Hung(0, 1), true },
	{ "an empty frame a shown text hangs from, moved", Hung(20, 1, "frame"), Hung(0, 1, "frame"), true },
	{ "a frame at alpha 0 a shown text hangs from, moved", Hung(20, 1, "faded"), Hung(0, 1, "faded"), true },
	{ "a blank label a shown text hangs from, recoloured", Hung(0, 0.5), Hung(0, 1), false },
	{ "a tile set back to alpha 1", Tile(1), Tile(nil), false },
	{ "a tile at alpha 0.5", Tile(0.5), Tile(nil), true },
	{ "a text set back to width 0", Text(0), Text(nil), false },
	{ "a text 50 wide", Text(50), Text(nil), true },
	{ "hidden countdown numbers in a larger font", Countdown(true, 20), Countdown(true, 12), false },
	{ "shown countdown numbers in a larger font", Countdown(false, 20), Countdown(false, 12), true },
}
-- A snapshot leaves every stub object as it found it: the renderer's measures stay its own, so a stand-in that keeps
-- its own state in a field of the same name (group_env.lua's secure snippet in _wrapped) still works after a read.
do
	local env, K = W.New({ setup = function(e) e.SetCallLog(false) end })
	local box = env.CreateFrame("Frame", nil, K.Scale.Root())
	box:SetSize(100, 100)
	box:SetPoint("CENTER")
	box._wrapped = function() end
	local words = box:CreateFontString(nil, "OVERLAY")
	words:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	words:SetPoint("TOPLEFT", box, "TOPLEFT")
	words:SetWidth(30)
	words:SetText("a text long enough to wrap across lines")
	local line = box:CreateLine(nil, "ARTWORK")
	line:SetStartPoint("TOPLEFT", box)
	line:SetEndPoint("BOTTOMRIGHT", box)
	line:SetColorTexture(1, 1, 1, 1)
	local timer = env.CreateFrame("Cooldown", nil, box)
	timer:SetAllPoints(box)
	timer:SetCooldown(env._now, 30)
	local bar = env.CreateFrame("StatusBar", nil, box)
	bar:SetAllPoints(box)
	bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0.5)
	local atlas = box:CreateTexture(nil, "ARTWORK")
	atlas:SetPoint("CENTER")
	atlas:SetAtlas("UI-HUD-ActionBar-IconFrame", true)
	env.RunTimers()
	local function Fields()
		local out = {}
		for _, frame in ipairs(env._frames) do
			for _, object in ipairs({ frame, unpack(frame._regions) }) do
				for key, value in pairs(object) do
					if type(key) == "string" then out[tostring(object) .. "." .. key] = value end
				end
			end
		end
		return out
	end
	local before = Fields()
	Effect.Snapshot(env)
	local after, touched, names = Fields(), {}, {}
	for key, value in pairs(before) do
		if after[key] ~= value then touched[key:match("%.([^.]+)$")] = true end
	end
	for key in pairs(after) do
		if before[key] == nil then touched[key:match("%.([^.]+)$")] = true end
	end
	for name in pairs(touched) do names[#names + 1] = name end
	table.sort(names)
	if names[1] then problems[#problems + 1] = "a snapshot wrote on stub objects: " .. table.concat(names, ", ") end
end
-- A snapshot reads and never runs the addon's code or marks its data: a countdown formatter is not called (two tests
-- count its calls), a font string's formatted arguments are not marked, an atlas size a render left stays after a later
-- file, and two snapshots with no write between them match.
do
	local env, K = W.New({ setup = function(e) e.SetCallLog(false) end })
	local box = env.CreateFrame("Frame", nil, K.Scale.Root())
	box:SetSize(100, 100)
	box:SetPoint("CENTER")
	local timer = env.CreateFrame("Cooldown", nil, box)
	timer:SetAllPoints(box)
	local formatter = { calls = 0 }
	function formatter.Format(self, seconds) self.calls = self.calls + 1 return ("%d [%d]"):format(seconds, self.calls) end
	formatter.FormatNumber = formatter.Format
	timer:SetCountdownFormatter(formatter)
	timer:SetCooldown(env._now, 30)
	local label = box:CreateFontString(nil, "OVERLAY")
	label:SetPoint("TOPLEFT")
	label:SetFont("Fonts\\FRIZQT__.TTF", 16, "")
	label:SetFormattedText("Sample %d", 17)
	local tile = box:CreateTexture(nil, "ARTWORK")
	tile:SetPoint("CENTER")
	tile:SetAtlas("sample-sized", true)
	local Scene = dofile("Tools/render/scene.lua")
	local atlases = Scene.ATLAS
	Scene.ATLAS = { ["sample-sized"] = { file = "/nonexistent/sample.png", fileID = 1, left = 0, right = 1, top = 0, bottom = 1, width = 64, height = 32 } }
	Scene.Build(env, { time = env._now })
	Scene.ATLAS = atlases
	tile:SetTexture("Interface\\Buttons\\WHITE8X8")
	env.RunTimers()
	-- SetAlpha moves the stub's layout generation on, so GetLeft and GetRight measure afresh rather than from its cache.
	local function Placed()
		tile:SetAlpha(1)
		local left, right = tile:GetLeft(), tile:GetRight()
		return left and right and right - left
	end
	local width, calls = Placed(), formatter.calls
	local first = Effect.Snapshot(env)
	local _, again = Effect.Mismatch(first, Effect.Snapshot(env))
	if formatter.calls > calls then problems[#problems + 1] = "a snapshot called the countdown formatter " .. formatter.calls - calls .. " times" end
	if label._state.FormattedText.format ~= nil then problems[#problems + 1] = "a snapshot marked a font string's formatted arguments" end
	if Placed() ~= width then problems[#problems + 1] = "a snapshot dropped an atlas size: placed width " .. tostring(width) .. " became " .. tostring(Placed()) end
	if again > 0 then problems[#problems + 1] = "two snapshots with no write between them differ in " .. again .. " lines" end
end
for _, pair in ipairs(PAIRS) do
	local label, one, other, differs = pair[1], pair[2], pair[3], pair[4]
	local lines, count = Effect.Mismatch(Drawn(one), Drawn(other))
	if count > 0 then seen = seen + 1 end
	if (count > 0) ~= differs then
		problems[#problems + 1] = label .. (differs and ": reads as never set" or ": reads unlike one never set: " .. table.concat(lines, "; "))
	end
end
-- Judge must call a row dead when all it changes is a font string that holds no text or a holder that
-- draws nothing, and certify the same rows once the label holds text and the holder shows a texture. The tint control
-- recolours a box the player sees, so each judgement reaches the screen.
local PROBE = "EffectProbe"

-- Probe(filled) -> a boot(saved) for a module whose rows each change one piece: blankSize a label's font, holderOffset
-- an unnamed holder's place, countdownSize a cooldown's countdown font, fadedSize a text's font, shadeSize the font of
-- a text inside a frame, looseSize an unnamed frame's size, looseTint that frame's texture, looseText the font of a
-- text in a child frame laid over it, strayTint a texture laid on the box, and quietSize another cooldown's countdown
-- font. In the empty probe none of them
-- draws: the label holds no text, the holder nothing, the first cooldown was cleared, the text and the frame are at
-- alpha 0, the unnamed frame has no anchor, so neither it nor anything placed on it gets a rect, the texture the addon
-- laid has no anchor of its own, and the other cooldown hides its numbers. glassOffset moves a holder whose only
-- texture is transparent, veilMask changes a mask over a transparent texture, swipeTint recolours the cleared
-- cooldown's swipe, plaqueOffset moves an empty named frame the addon made and pulseOffset an empty frame that holds an
-- animation; in the filled probe each texture is opaque, the cooldown runs and each frame holds a texture. clearTint
-- recolours a texture whose colour alpha is 0, vertexTint one whose vertex alpha is 0, inkSize sizes a text whose text
-- colour alpha is 0, flatTint recolours a texture sized 0 x 0 and bareSize sizes a texture whose file was cleared;
-- filled gives each an alpha of 1, a size, or a colour. barlessSize sizes a status bar the addon made with a range and
-- a value but no bar texture, and drainedSize one with a bar texture at its minimum; filled gives the first a bar
-- texture and the second a value above its minimum. filled makes each one draw.
local function Probe(filled)
	return function(saved)
		local env, K = W.New({ saved = saved, setup = function(e) e.SetCallLog(false) end })
		K.Store.RegisterDefaults(PROBE, { tint = 0.2, blankSize = 12, holderOffset = 0, countdownSize = 12, fadedSize = 12,
			shadeSize = 12, looseSize = 20, looseTint = 0.5, looseText = 12, strayTint = 0.5,
			quietSize = 12, glassOffset = 0, veilMask = 12, swipeTint = 0.5, plaqueOffset = 0, pulseOffset = 0,
			clearTint = 0.5, vertexTint = 0.5, inkSize = 12, flatTint = 0.5, bareSize = 10, barlessSize = 20, drainedSize = 20 })
		K.Options.Register(PROBE, {
			{ type = "slider", key = "tint", label = "Tint", help = "Box tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "blankSize", label = "Label size", help = "Label font size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "holderOffset", label = "Holder offset", help = "Holder offset.", min = -20, max = 20, step = 1 },
			{ type = "slider", key = "countdownSize", label = "Countdown size", help = "Countdown size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "fadedSize", label = "Faded size", help = "Faded text size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "shadeSize", label = "Shade size", help = "Shaded text size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "looseSize", label = "Loose size", help = "Loose frame size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "looseTint", label = "Loose tint", help = "Loose frame tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "looseText", label = "Loose text", help = "Loose text size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "strayTint", label = "Stray tint", help = "Stray texture tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "glassOffset", label = "Glass offset", help = "Glass holder offset.", min = -20, max = 20, step = 1 },
			{ type = "slider", key = "veilMask", label = "Veil mask", help = "Veil mask shape.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "swipeTint", label = "Swipe tint", help = "Swipe tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "plaqueOffset", label = "Plaque offset", help = "Plaque offset.", min = -20, max = 20, step = 1 },
			{ type = "slider", key = "pulseOffset", label = "Pulse offset", help = "Pulse offset.", min = -20, max = 20, step = 1 },
			{ type = "slider", key = "clearTint", label = "Clear tint", help = "Clear tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "vertexTint", label = "Vertex tint", help = "Vertex tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "inkSize", label = "Ink size", help = "Ink size.", min = 8, max = 30, step = 1 },
			{ type = "slider", key = "flatTint", label = "Flat tint", help = "Flat tint.", min = 0, max = 1, step = 0.1 },
			{ type = "slider", key = "bareSize", label = "Bare size", help = "Bare size.", min = 4, max = 30, step = 1 },
			{ type = "slider", key = "barlessSize", label = "Barless size", help = "Barless size.", min = 8, max = 40, step = 1 },
			{ type = "slider", key = "drainedSize", label = "Drained size", help = "Drained size.", min = 8, max = 40, step = 1 },
			{ type = "slider", key = "quietSize", label = "Quiet size", help = "Quiet countdown size.", min = 8, max = 30, step = 1 },
		})
		local box = env.CreateFrame("Frame", nil, K.Scale.Root())
		box:SetSize(100, 100)
		box:SetPoint("CENTER")
		local fill = box:CreateTexture(nil, "ARTWORK")
		fill:SetAllPoints(box)
		local label = box:CreateFontString(nil, "OVERLAY")
		label:SetPoint("TOP", box, "TOP", 0, -4)
		local holder = env.CreateFrame("Frame", nil, box)
		holder:SetSize(40, 20)
		if filled then
			local paint = holder:CreateTexture(nil, "ARTWORK")
			paint:SetAllPoints(holder)
			paint:SetColorTexture(1, 1, 1, 1)
		end
		local timer = env.CreateFrame("Cooldown", nil, box)
		timer:SetAllPoints(box)
		timer:SetCooldown(env._now, 30)
		if not filled then timer:Clear() end
		local faded = box:CreateFontString(nil, "OVERLAY")
		faded:SetPoint("BOTTOM", box, "BOTTOM", 0, 4)
		if not filled then faded:SetAlpha(0) end
		local shade = env.CreateFrame("Frame", nil, box)
		shade:SetAllPoints(box)
		if not filled then shade:SetAlpha(0) end
		local shaded = shade:CreateFontString(nil, "OVERLAY")
		shaded:SetPoint("LEFT", shade, "LEFT", 4, 0)
		local loose = env.CreateFrame("Frame", nil, box)
		local looseFill = loose:CreateTexture(nil, "ARTWORK")
		looseFill:SetAllPoints(loose)
		if filled then loose:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2) end
		local inner = env.CreateFrame("Frame", nil, loose)
		inner:SetAllPoints(loose)
		local innerText = inner:CreateFontString(nil, "OVERLAY")
		innerText:SetPoint("CENTER", inner, "CENTER")
		local stray = box:CreateTexture(nil, "ARTWORK")
		if filled then stray:SetPoint("TOPRIGHT", box, "TOPRIGHT", -2, -2) end
		stray:SetSize(10, 10)
		local glass = env.CreateFrame("Frame", nil, box)
		glass:SetSize(30, 30)
		local pane = glass:CreateTexture(nil, "ARTWORK")
		pane:SetAllPoints(glass)
		pane:SetColorTexture(1, 1, 1, filled and 1 or 0)
		local veiled = box:CreateTexture(nil, "ARTWORK")
		veiled:SetAllPoints(box)
		veiled:SetColorTexture(0, 0, 1, filled and 1 or 0)
		local veil = box:CreateMaskTexture()
		veil:SetAllPoints(veiled)
		veiled:AddMaskTexture(veil)
		local plaque = env.CreateFrame("Frame", "KstyleUI_ProbePlaque", box)
		plaque:SetSize(30, 30)
		if filled then plaque:CreateTexture(nil, "ARTWORK"):SetAllPoints(plaque) end
		local pulse = env.CreateFrame("Frame", nil, box)
		pulse:SetSize(30, 30)
		pulse:CreateAnimationGroup():CreateAnimation("Alpha"):SetToAlpha(0.5)
		if filled then pulse:CreateTexture(nil, "ARTWORK"):SetAllPoints(pulse) end
		local opacity = filled and 1 or 0
		local clear = box:CreateTexture(nil, "ARTWORK")
		clear:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
		clear:SetSize(10, 10)
		local vertex = box:CreateTexture(nil, "ARTWORK")
		vertex:SetPoint("TOPRIGHT", box, "TOPRIGHT", -2, -2)
		vertex:SetSize(10, 10)
		vertex:SetTexture("Interface\\Buttons\\WHITE8X8")
		local ink = box:CreateFontString(nil, "OVERLAY")
		ink:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 4, 4)
		local flat = box:CreateTexture(nil, "ARTWORK")
		flat:SetPoint("LEFT", box, "LEFT", 2, 0)
		flat:SetSize(filled and 10 or 0, filled and 10 or 0)
		local unfilled = box:CreateTexture(nil, "ARTWORK")
		unfilled:SetPoint("RIGHT", box, "RIGHT", -2, 0)
		if filled then unfilled:SetColorTexture(1, 1, 1, 1) else unfilled:SetTexture(nil) end
		local barless = env.CreateFrame("StatusBar", nil, box)
		barless:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
		if filled then barless:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8") end
		barless:SetMinMaxValues(0, 1)
		barless:SetValue(0.5)
		local drained = env.CreateFrame("StatusBar", nil, box)
		drained:SetPoint("BOTTOM", box, "BOTTOM", 0, 2)
		drained:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		drained:SetMinMaxValues(0, 1)
		drained:SetValue(filled and 0.5 or 0)
		local quiet = env.CreateFrame("Cooldown", nil, box)
		quiet:SetAllPoints(box)
		quiet:SetCooldown(env._now, 30)
		quiet:SetHideCountdownNumbers(not filled)
		local function Apply()
			local values = K.Store.Module(PROBE)
			fill:SetColorTexture(values.tint, values.tint, values.tint, 1)
			label:SetFont("Fonts\\FRIZQT__.TTF", values.blankSize, "")
			label:SetText(filled and "Probe" or "")
			holder:ClearAllPoints()
			holder:SetPoint("BOTTOM", box, "BOTTOM", values.holderOffset, 0)
			timer:GetCountdownFontString():SetFont("Fonts\\FRIZQT__.TTF", values.countdownSize, "OUTLINE")
			faded:SetFont("Fonts\\FRIZQT__.TTF", values.fadedSize, "")
			faded:SetText("Faded")
			shaded:SetFont("Fonts\\FRIZQT__.TTF", values.shadeSize, "")
			shaded:SetText("Shaded")
			loose:SetSize(values.looseSize, values.looseSize)
			looseFill:SetColorTexture(0, values.looseTint, 0, 1)
			innerText:SetFont("Fonts\\FRIZQT__.TTF", values.looseText, "")
			innerText:SetText("Loose")
			stray:SetColorTexture(values.strayTint, 0, 0, 1)
			glass:ClearAllPoints()
			glass:SetPoint("LEFT", box, "LEFT", values.glassOffset, 0)
			veil:SetTexture(("Mask%d.png"):format(values.veilMask))
			timer:SetSwipeColor(values.swipeTint, 0, 0, 1)
			plaque:ClearAllPoints()
			plaque:SetPoint("RIGHT", box, "RIGHT", values.plaqueOffset, 0)
			pulse:ClearAllPoints()
			pulse:SetPoint("TOP", box, "TOP", values.pulseOffset, 0)
			clear:SetColorTexture(values.clearTint, 0, 0, opacity)
			vertex:SetVertexColor(0, values.vertexTint, 0, opacity)
			ink:SetFont("Fonts\\FRIZQT__.TTF", values.inkSize, "")
			ink:SetText("Ink")
			ink:SetTextColor(1, 1, 1, opacity)
			flat:SetColorTexture(0, 0, values.flatTint, 1)
			unfilled:SetSize(values.bareSize, values.bareSize)
			barless:SetSize(values.barlessSize, 6)
			drained:SetSize(values.drainedSize, 6)
			quiet:GetCountdownFontString():SetFont("Fonts\\FRIZQT__.TTF", values.quietSize, "OUTLINE")
		end
		K.Callbacks.Register("SettingChanged", PROBE, function(_, module) if module == PROBE then Apply() end end)
		Apply()
		env.RunTimers()
		return env, K
	end
end

local PROBE_KEYS = { "blankSize", "holderOffset", "countdownSize", "fadedSize", "shadeSize", "looseSize", "looseTint",
	"looseText", "strayTint", "quietSize", "glassOffset", "veilMask", "swipeTint", "plaqueOffset", "pulseOffset", "clearTint",
	"vertexTint", "inkSize", "flatTint", "bareSize", "barlessSize", "drainedSize" }
local judged = 0
do
	for _, filled in ipairs({ false, true }) do
		local label = (filled and "filled" or "empty") .. " probe"
		local result = Effect.Judge({ module = PROBE, label = label, boot = Probe(filled), control = "tint", keys = PROBE_KEYS })
		judged = judged + 1
		if not (result.control and result.control.acts) then
			problems[#problems + 1] = label .. ": the visible tint control does not act"
		end
		for _, key in ipairs(PROBE_KEYS) do
			local verdict = result.keys[key]
			if not verdict then
				problems[#problems + 1] = label .. ": " .. key .. " was not judged"
			elseif filled and not verdict.acts then
				problems[#problems + 1] = label .. ": " .. key .. " reads as dead though it changes what draws"
			elseif not filled and verdict.acts then
				problems[#problems + 1] = label .. ": " .. key .. " is certified though it changes only what draws nothing: "
					.. tostring(verdict.values[1] and verdict.values[1].sample)
			end
		end
	end
end

-- Each status bar case loads one bar the addon made, 100 wide and a quarter full, dresses it, writes once, and must read
-- as changed exactly when the renderer draws something else (Tools/render/scene.lua): the fill's share, its drawn
-- rect and its colour with the bar's applied, and a drawn piece anchored to the fill's edge, which moves with it.
local function Tint(alpha) return function(_, bar) bar:SetStatusBarColor(1, 1, 1, alpha) end end
local function Longer(bar) bar:SetValue(0.75) end
local function Cursor(alpha)
	return function(_, bar)
		local fill = bar:GetStatusBarTexture()
		fill:SetAlpha(alpha)
		local cursor = bar:CreateTexture(nil, "OVERLAY")
		cursor:SetSize(3, 8)
		cursor:SetPoint("CENTER", fill, "RIGHT", 0, 0)
		cursor:SetColorTexture(1, 1, 1, 1)
	end
end
local function TimerBar(env, bar)
	bar:SetTimerDuration({ start = 1, finish = 5 }, 0, env.Enum.StatusBarTimerDirection.RemainingTime)
	bar:SetStatusBarColor(1, 1, 1, 1)
end
local function Recolour(bar) bar:SetStatusBarColor(0.5, 1, 1, 1) end
-- HeldFill(alpha) dresses an opaque bar whose fill a playing alpha animation holds at alpha.
local function HeldFill(alpha)
	return function(_, bar)
		bar:SetStatusBarColor(1, 1, 1, 1)
		local group = bar:GetStatusBarTexture():CreateAnimationGroup()
		local fade = group:CreateAnimation("Alpha")
		fade:SetFromAlpha(alpha)
		fade:SetToAlpha(alpha)
		fade:SetDuration(10)
		group:SetLooping("REPEAT")
		group:Play()
	end
end
-- Radial(alpha, gap) dresses the bar in the Radial render mode (StatusBar:SetRenderMode), its fill at alpha, the fill's
-- start and end offsets each gap of a turn: the renderer keeps the whole rect and cuts the sector the value sweeps.
local function Radial(alpha, gap)
	return function(env, bar)
		env.Enum.StatusBarRenderMode = env.Enum.StatusBarRenderMode or { Default = 0, Radial = 1 }
		bar:SetRenderMode(env.Enum.StatusBarRenderMode.Radial)
		local fill = bar:GetStatusBarTexture()
		fill:SetAlpha(alpha)
		fill:SetRadialProgressBarStartOffset(gap)
		fill:SetRadialProgressBarEndOffset(gap)
	end
end
-- SecretValue(alpha) dresses the bar with a secret value of a quarter and a bar colour at alpha: the renderer drops a
-- fill whose colour has no alpha before it reads the share, so a secret share earns a transparent fill nothing.
local function SecretValue(alpha)
	return function(env, bar)
		bar:SetValue(env.Secret(0.25))
		bar:SetStatusBarColor(1, 1, 1, alpha)
	end
end
local function SecretRadial(env, bar)
	Radial(1, 0.05)(env, bar)
	bar:SetValue(env.Secret(0.25))
end
local function Rgb(alpha) return function(bar) bar:SetStatusBarColor(0.5, 1, 1, alpha) end end
local BARS = {
	{ "a transparent bar of secret value, its colour's RGB changed", 10, SecretValue(0), Rgb(0), false },
	{ "an opaque bar of secret value, its colour's RGB changed", 10, SecretValue(1), Rgb(1), true },
	{ "an opaque radial bar of secret value, recoloured", 10, SecretRadial, Rgb(1), true },
	{ "an opaque radial bar, its value changed", 10, Radial(1, 0.05), Longer, true },
	{ "a transparent radial bar, its value changed", 10, Radial(0, 0.05), Longer, false },
	{ "a radial bar whose offsets leave no sector, its value changed", 10, Radial(1, 0.5), Longer, false },
	{ "a radial bar whose offsets leave no sector, recoloured", 10, Radial(1, 0.5), function(bar) bar:SetStatusBarColor(0.5, 1, 1, 1) end, false },
	{ "a bar whose colour alpha is 0, its value changed", 10, Tint(0), Longer, false },
	{ "an opaque bar, its value changed", 10, Tint(1), Longer, true },
	{ "an opaque quarter-full bar, its range and value doubled", 10, Tint(1), function(bar)
		bar:SetMinMaxValues(0, 2)
		bar:SetValue(0.5)
	end, false },
	{ "a cursor on a transparent fill's edge, the value changed", 10, Cursor(0), Longer, true },
	{ "a cursor on an opaque fill's edge, the value changed", 10, Cursor(1), Longer, true },
	{ "an expired countdown, its fill recoloured", 10, TimerBar, Recolour, false },
	{ "a running countdown, its fill recoloured", 3, TimerBar, Recolour, true },
	{ "a bar whose fill a playing alpha animation holds at 0, its value changed", 10, HeldFill(0), Longer, false },
	{ "a bar whose fill a playing alpha animation holds at 1, its value changed", 10, HeldFill(1), Longer, true },
}
do
	for _, case in ipairs(BARS) do
		local label, clock, dress, write, differs = case[1], case[2], case[3], case[4], case[5]
		local env = W.New({ setup = function(e) e.SetCallLog(false) end })
		Clocked(env, clock)
		local bar = env.CreateFrame("StatusBar", nil, env.UIParent)
		bar:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 20, -20)
		bar:SetSize(100, 8)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(0.25)
		dress(env, bar)
		local before = Effect.Snapshot(env)
		write(bar)
		local lines, count = Effect.Mismatch(before, Effect.Snapshot(env))
		if count > 0 then seen = seen + 1 end
		if (count > 0) ~= differs then
			problems[#problems + 1] = label
				.. (differs and ": reads as unchanged" or ": reads as changed: " .. table.concat(lines, "; "))
		end
	end
end

-- Each fold case loads a box on the root with build(env, box) -> the object a write changes, writes once, and must read
-- as changed exactly where the renderer (Tools/render/scene.lua) draws something else: alpha revealed where secret,
-- nothing it cannot place, nothing a clipping ancestor cuts off, a mask only through the texture it masks, and a
-- widget's own state only where the renderer draws it (a cooldown's swipe, an edit box's text).
local function Patch(holder, x)
	local tile = holder:CreateTexture(nil, "ARTWORK")
	tile:SetPoint("TOPLEFT", holder, "TOPLEFT", x or 2, -2)
	tile:SetSize(10, 10)
	tile:SetColorTexture(1, 1, 1, 1)
	return tile
end
local function Retint(texture) texture:SetColorTexture(0.5, 1, 1, 1) end
local function Resize(texture) texture:SetSize(14, 14) end
local function Transparent(alpha)
	return function(env, box)
		local tile = Patch(box)
		tile:SetAlpha(env.Secret(alpha))
		return tile
	end
end
local function OnFrame(anchored)
	return function(env, box)
		local frame = env.CreateFrame("Frame", "EffectProbeHung", box)
		frame:SetSize(20, 20)
		if anchored then frame:SetPoint("CENTER", box, "CENTER") end
		local tile = frame:CreateTexture(nil, "ARTWORK")
		tile:SetAllPoints(frame)
		tile:SetColorTexture(1, 1, 1, 1)
		return tile
	end
end
local function Clipped(x)
	return function(env, box)
		local window = env.CreateFrame("Frame", nil, box)
		window:SetPoint("TOPLEFT", box, "TOPLEFT")
		window:SetSize(20, 20)
		window:SetClipsChildren(true)
		return Patch(window, x)
	end
end
local function MaskOver(env, box)
	local tile = Patch(box)
	local mask = box:CreateMaskTexture()
	mask:SetAllPoints(tile)
	mask:SetTexture("Dot.png")
	tile:AddMaskTexture(mask)
	return mask
end
local function Button(env, box)
	local button = env.CreateFrame("Button", nil, box)
	button:SetPoint("CENTER", box, "CENTER")
	button:SetSize(20, 20)
	button:SetButtonState("NORMAL")
	return button
end
-- Held(alpha) -> a texture a playing alpha animation holds at alpha from start to end, looping, so the renderer draws it at
-- that alpha at the snapshot's clock whatever its own alpha.
local function Held(alpha)
	return function(_, box)
		local tile = Patch(box)
		local group = tile:CreateAnimationGroup()
		local fade = group:CreateAnimation("Alpha")
		fade:SetFromAlpha(alpha)
		fade:SetToAlpha(alpha)
		fade:SetDuration(10)
		group:SetLooping("REPEAT")
		group:Play()
		return tile
	end
end
-- Carried(x) -> a texture inside a clipping window that a playing translation animation holds x to the right: at 100 the
-- renderer draws it wholly outside the window, at the snapshot's clock.
local function Carried(x)
	return function(env, box)
		local tile = Clipped(2)(env, box)
		local group = tile:CreateAnimationGroup()
		local move = group:CreateAnimation("Translation")
		move:SetOffset(x, 0)
		move:SetDuration(0)
		group:SetLooping("REPEAT")
		group:Play()
		return tile
	end
end
-- Cooling(swipe, edge, numbers) -> a cooldown over the box running from the stub's clock, drawing its swipe, its edge and
-- its countdown numbers as each is true: with all three off the game draws nothing of it.
local function Cooling(swipe, edge, numbers, elapsed)
	return function(env, box)
		local timer = env.CreateFrame("Cooldown", nil, box)
		timer:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
		timer:SetSize(20, 20)
		timer:SetCooldown(env._now - (elapsed or 0), 30)
		timer:SetDrawSwipe(swipe)
		timer:SetDrawEdge(edge)
		timer:SetHideCountdownNumbers(not numbers)
		return timer
	end
end
local function Reswipe(timer) timer:SetSwipeColor(1, 0, 0, 0.8) end
local function Grow(object) object:SetSize(30, 30) end
-- Recleared(env, box) -> a texture given a flat colour, then cleared with SetTexture(nil): the game draws nothing of it.
local function Recleared(_, box)
	local tile = Patch(box)
	tile:SetTexture(nil)
	return tile
end
-- Refiled(env, box) -> a texture given a flat colour, then a file: the game draws the file.
local function Refiled(_, box)
	local tile = Patch(box)
	tile:SetTexture("Interface\\Buttons\\WHITE8X8")
	return tile
end
-- Stacked(env, box) -> two opaque unnamed textures on the box, one layer and one rect, the second drawn over the first;
-- the write swaps their colours, so only the colour on top changes.
local function Stacked(_, box)
	local under, over = Patch(box), Patch(box)
	under:SetColorTexture(1, 0, 0, 1)
	over:SetColorTexture(0, 0, 1, 1)
	return { under, over }
end
local function Swap(pair)
	pair[1]:SetColorTexture(0, 0, 1, 1)
	pair[2]:SetColorTexture(1, 0, 0, 1)
end
-- Words(alpha, flags, text, shadow) -> a font string over the box in white at colour alpha, with font flags, a shadow when
-- asked, holding text: an outline, a shadow or an inline glyph draws under a colour with no alpha.
local function Words(alpha, flags, text, shadow, sized)
	return function(_, box)
		local words = box:CreateFontString(nil, "OVERLAY")
		words:SetPoint("CENTER", box, "CENTER")
		if sized then words:SetSize(80, 20) end
		words:SetFont("Fonts\\FRIZQT__.TTF", 16, flags or "")
		words:SetTextColor(1, 1, 1, alpha)
		if shadow then
			words:SetShadowColor(0, 1, 0, 1)
			words:SetShadowOffset(3, -3)
		end
		words:SetText(text)
		return words
	end
end
local function Bigger(words) words:SetFont("Fonts\\FRIZQT__.TTF", 24, select(3, words:GetFont())) end
local function Retext(text) return function(words) words:SetText(text) end end
-- Swiping(reverse, r, a) -> a cooldown running from the stub's clock that draws its swipe in colour (r, 0, 0, a) only,
-- reversed or not: a reversed swipe at full time sweeps nothing, and a swipe with no colour alpha draws nothing.
local function Swiping(reverse, r, a)
	return function(env, box)
		local timer = env.CreateFrame("Cooldown", nil, box)
		timer:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
		timer:SetSize(40, 20)
		timer:SetHideCountdownNumbers(true)
		timer:SetDrawEdge(false)
		timer:SetReverse(reverse)
		timer:SetSwipeColor(r, 0, 0, a)
		timer:SetCooldown(env._now, 30)
		return timer
	end
end
-- Clipping(env, box) -> a narrow window that clips a swipe running in it; widening the window shows more of the swipe.
local function Clipping(env, box)
	local window = env.CreateFrame("Frame", nil, box)
	window:SetPoint("TOPLEFT", box, "TOPLEFT")
	window:SetSize(12, 40)
	window:SetClipsChildren(true)
	Swiping(false, 1, 0.8)(env, window)
	return window
end
-- Zoomed(env, box) -> a cooldown's countdown numbers under a Scale animation a second into its two-second growth; the
-- write restarts the animation and resizes the cooldown, so the numbers draw at another zoom.
local function Zoomed(env, box)
	local timer = env.CreateFrame("Cooldown", nil, box)
	timer:SetPoint("CENTER", box, "CENTER")
	timer:SetSize(48, 24)
	timer:SetDrawSwipe(false)
	timer:SetDrawEdge(false)
	timer:SetHideCountdownNumbers(false)
	timer:SetCooldown(env._now, 30)
	local group = timer:CreateAnimationGroup()
	local grow = group:CreateAnimation("Scale")
	grow:SetScaleFrom(1, 1)
	grow:SetScaleTo(3, 3)
	grow:SetDuration(2)
	env._now = env._now - 1
	group:Play()
	env._now = env._now + 1
	return { timer = timer, group = group }
end
local function Rezoom(zoomed)
	zoomed.group:Stop()
	zoomed.group:Play()
	zoomed.timer:SetSize(96, 48)
end
-- Flat(env, box) -> a flat red fill over the box; Pictured one showing a file: a flat fill reads no texture coordinates
-- or rotation, a file does.
local function Flat(_, box)
	local tile = Patch(box)
	tile:SetColorTexture(0.4999, 0, 0, 1)
	return tile
end
local function Pictured(_, box)
	local tile = Patch(box)
	tile:SetTexture("Media/Logo/Logo64.png")
	return tile
end
local function Rotate(tile) tile:SetRotation(0.8) end
-- Portrait(env, box) -> a texture given no file, atlas or colour, as SetPortraitTexture leaves it: the engine paints it,
-- and its texture coordinates zoom what it paints.
local function Portrait(_, box)
	local face = box:CreateTexture(nil, "ARTWORK")
	face:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
	face:SetSize(20, 20)
	return face
end
local function Crop(tile) tile:SetTexCoord(0, 0.5, 0, 0.5) end
-- Pulsing(looping) -> a texture an alpha animation takes from 1 to 0.3 over a second, repeating or once, a quarter of a
-- second in; the writes change its duration or amplitude, stop it, or restart it later in the clock.
local function Pulsing(looping)
	return function(env, box)
		local tile = Patch(box)
		local group = tile:CreateAnimationGroup()
		local fade = group:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0.3)
		fade:SetDuration(1)
		if looping then group:SetLooping("REPEAT") end
		env._now = env._now - 0.25
		group:Play()
		env._now = env._now + 0.25
		return { env = env, group = group, fade = fade }
	end
end
-- Ready(alpha, from, to) -> a texture at its own alpha with a looping alpha animation from from to to, made and not
-- played; the write starts it.
local function Ready(alpha, from, to)
	return function(_, box)
		local tile = Patch(box)
		tile:SetAlpha(alpha)
		local group = tile:CreateAnimationGroup()
		local fade = group:CreateAnimation("Alpha")
		fade:SetFromAlpha(from)
		fade:SetToAlpha(to)
		fade:SetDuration(1)
		group:SetLooping("REPEAT")
		return group
	end
end
local function Start(group) group:Play() end
-- Graded(alpha) -> a white texture under a gradient whose stops have alpha (alpha, alpha), or (0, 1) when alpha is nil.
local function Graded(alpha)
	return function(_, box)
		local tile = Patch(box)
		tile:SetGradient("HORIZONTAL", { r = 1, g = 1, b = 1, a = alpha or 0 }, { r = 1, g = 1, b = 1, a = alpha or 1 })
		return tile
	end
end
local function Restart(pulse)
	pulse.group:Stop()
	pulse.env._now = pulse.env._now + 0.4
	pulse.group:Play()
	pulse.env._now = pulse.env._now - 0.4
end
-- Pressed(art) -> a button that draws a texture; with art its pushed state shows another texture in its place, as the
-- engine shows a button's pushed art while it is pushed. The write pushes it (PushTo).
local function Pressed(art)
	return function(env, box)
		local button = Button(env, box)
		local normal = button:CreateTexture(nil, "ARTWORK")
		normal:SetAllPoints(button)
		normal:SetColorTexture(1, 1, 1, 1)
		button.normal = normal
		if art then
			local pushed = button:CreateTexture(nil, "ARTWORK")
			pushed:SetAllPoints(button)
			pushed:SetColorTexture(0.4, 0.4, 0.4, 1)
			pushed:Hide()
			button.pushed = pushed
		end
		return button
	end
end
local function PushTo(button)
	button:SetButtonState("PUSHED")
	if button.pushed then
		button.normal:Hide()
		button.pushed:Show()
	end
end
local function EditBox(env, box)
	local edit = env.CreateFrame("EditBox", nil, box)
	edit:SetPoint("CENTER", box, "CENTER")
	edit:SetSize(60, 20)
	edit:SetText("Effect")
	return edit
end
local FOLDS = {
	{ "a texture at secret alpha 0, resized", Transparent(0), Resize, false },
	{ "a texture at secret alpha 1, resized", Transparent(1), Resize, true },
	{ "a texture on a named frame the renderer cannot place, recoloured", OnFrame(false), Retint, false },
	{ "a texture on a placed named frame, recoloured", OnFrame(true), Retint, true },
	{ "a texture outside its clipping parent, recoloured", Clipped(100), Retint, false },
	{ "a texture inside its clipping parent, recoloured", Clipped(2), Retint, true },
	{ "a mask over a shown texture, its vertex colour changed", MaskOver, function(mask) mask:SetVertexColor(1, 0, 0, 1) end, false },
	{ "a mask over a shown texture, its file changed", MaskOver, function(mask) mask:SetTexture("Ring.png") end, true },
	{ "a button with nothing drawn, its state changed", Button, function(button) button:SetButtonState("PUSHED") end, false },
	{ "an edit box, its text changed", EditBox, function(edit) edit:SetText("Probe") end, true },
	{ "a texture a playing alpha animation holds at 0, recoloured", Held(0), Retint, false },
	{ "a texture a playing alpha animation holds at 1, recoloured", Held(1), Retint, true },
	{ "a repeating pulse, restarted at another point of its run", Pulsing(true), Restart, false },
	{ "a one-shot fade, restarted at another point of its run", Pulsing(false), Restart, false },
	{ "a repeating pulse, its duration doubled", Pulsing(true), function(pulse) pulse.fade:SetDuration(2) end, true },
	{ "a repeating pulse, its amplitude changed", Pulsing(true), function(pulse) pulse.fade:SetToAlpha(0.6) end, true },
	{ "a repeating pulse, turned off", Pulsing(true), function(pulse) pulse.group:Stop() end, true },
	{ "a cooldown that draws only its edge, in a colour with no alpha, halfway, resized",
		function(env, box) local timer = Cooling(false, true, false, 15)(env, box) timer:SetEdgeColor(1, 0, 0, 0) return timer end, Grow, false },
	{ "a texture under a gradient whose stops have no alpha, resized", Graded(0), Resize, false },
	{ "a texture under a gradient with one stop at full alpha, resized", Graded(nil), Resize, true },
	{ "a texture a playing alpha animation holds at 1, its own alpha halved", Held(1), function(tile) tile:SetAlpha(0.5) end, false },
	{ "a texture, its alpha halved", function(_, box) return Patch(box) end, function(tile) tile:SetAlpha(0.5) end, true },
	{ "a running cooldown that draws no swipe, edge or numbers, its swipe recoloured", Cooling(false, false, false), Reswipe, false },
	{ "a running cooldown that draws only its edge, its swipe recoloured", Cooling(false, true, false), Reswipe, false },
	{ "a running cooldown that draws its swipe, recoloured", Cooling(true, false, false), Reswipe, true },
	{ "a cooldown that draws only its edge, at full time, resized", Cooling(false, true, false), Grow, false },
	{ "a cooldown that draws only its edge, halfway, resized", Cooling(false, true, false, 15), Grow, true },
	{ "a flat colour, cleared with SetTexture(nil), resized", Recleared, Resize, false },
	{ "a flat colour, then a file, resized", Refiled, Resize, true },
	{ "two overlapping textures on one layer, their colours swapped", Stacked, Swap, true },
	{ "text in a colour with no alpha, outlined, in a larger font", Words(0, "OUTLINE", "Rail seat"), Bigger, true },
	{ "text in a colour with no alpha, with a shadow, rewritten", Words(0, nil, "Rail seat", true), Retext("Rail seat two"), true },
	{ "text in a colour with no alpha, one inline glyph made larger", Words(0, nil, "|A:sample-paint:16:16|a"), Retext("|A:sample-paint:32:32|a"), true },
	{ "opaque outlined text, in a larger font", Words(1, "OUTLINE", "Rail seat"), Bigger, true },
	{ "text of spaces only, more spaces", Words(1, nil, " "), Retext("   "), false },
	{ "sized text of colour codes only, another colour", Words(1, nil, "|cffff0000|r", nil, true), Retext("|cff00ff00|r"), false },
	{ "a swipe with no colour alpha, reversed", Swiping(false, 1, 0), function(timer) timer:SetReverse(true) end, false },
	{ "a swipe with no colour alpha, recoloured", Swiping(false, 1, 0), function(timer) timer:SetSwipeColor(0, 1, 1, 0) end, false },
	{ "a reversed swipe at full time, recoloured", Swiping(true, 1, 0.8), function(timer) timer:SetSwipeColor(1, 0, 1, 0.9) end, false },
	{ "a swipe at full time, recoloured", Swiping(false, 1, 0.8), function(timer) timer:SetSwipeColor(1, 0, 1, 0.9) end, true },
	{ "a swipe in a clipping window, the window widened", Clipping, function(window) window:SetWidth(36) end, true },
	{ "countdown numbers under a Scale animation, restarted and resized", Zoomed, Rezoom, true },
	{ "a flat fill, rotated", Flat, Rotate, false },
	{ "a flat fill, its texture coordinates cropped", Flat, Crop, false },
	{ "a texture the engine paints, its texture coordinates cropped", Portrait, Crop, true },
	{ "a file, rotated", Pictured, Rotate, true },
	{ "a flat fill, its red from 0.4999 to 0.5001, a step of the page's colour", Flat, function(tile) tile:SetColorTexture(0.5001, 0, 0, 1) end, true },
	{ "a texture a playing animation carries outside its clipping parent, recoloured", Carried(100), Retint, false },
	{ "a texture a playing animation keeps inside its clipping parent, recoloured", Carried(0), Retint, true },
	{ "a button with an unchanged texture and no pushed art, NORMAL to PUSHED", Pressed(false), PushTo, false },
	{ "a button with no pushed art, its texture recoloured", Pressed(false), function(button) Retint(button.normal) end, true },
	{ "a button whose pushed art is another texture, NORMAL to PUSHED", Pressed(true), PushTo, true },
}
do
	for _, case in ipairs(FOLDS) do
		local label, build, write, differs = case[1], case[2], case[3], case[4]
		local env, K = W.New({ setup = function(e) e.SetCallLog(false) end })
		local box = env.CreateFrame("Frame", nil, K.Scale.Root())
		box:SetSize(100, 100)
		box:SetPoint("CENTER")
		local fill = box:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints(box)
		fill:SetColorTexture(0.2, 0.2, 0.2, 1)
		local object = build(env, box)
		env.RunTimers()
		local before = Effect.Snapshot(env)
		write(object)
		local lines, count = Effect.Mismatch(before, Effect.Snapshot(env))
		if count > 0 then seen = seen + 1 end
		if (count > 0) ~= differs then
			problems[#problems + 1] = label
				.. (differs and ": reads as unchanged" or ": reads as changed: " .. table.concat(lines, "; "))
		end
	end
end

-- In a load where nothing else plays, starting an animation that draws nothing (a looping alpha held at 0 on an invisible
-- texture) changes nothing a snapshot holds, while starting a visible pulse does.
do
	local Stubs = dofile("Tools/regression/stubs/wow.lua")
	for _, case in ipairs({
		{ "an invisible texture, an animation held at alpha 0 started on it", Ready(0, 0, 0), false },
		{ "a visible texture, a pulse started on it", Ready(1, 1, 0.3), true },
	}) do
		local env = Stubs.NewEnv()
		local box = env.CreateFrame("Frame", nil, env.UIParent)
		box:SetSize(100, 100)
		box:SetPoint("CENTER")
		local fill = box:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints(box)
		fill:SetColorTexture(0.2, 0.2, 0.2, 1)
		local group = case[2](env, box)
		local before = Effect.Snapshot(env)
		Start(group)
		local lines, count = Effect.Mismatch(before, Effect.Snapshot(env))
		if count > 0 then seen = seen + 1 end
		if (count > 0) ~= case[3] then
			problems[#problems + 1] = case[1] .. (case[3] and ": reads as unchanged" or ": reads as changed: " .. table.concat(lines, "; "))
		end
	end
end
assert(seen > 0, "positive control: no case read as drawn")
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("settings checker ok (" .. #CASES + #PAIRS + 1 .. " cases, " .. seen + 1 .. " drawn, " .. judged .. " judged)")
