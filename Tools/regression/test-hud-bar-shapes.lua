-- test-hud-bar-shapes.lua: a bar shape the options offer never shrinks the HUD below the smallest Interface size, a Medallions slab Button size whose pairs overlap at every size, or meet a neighbour only through pixel rounding at the smallest size, keeps the setup's size or the largest size at which bar 1 clears the chat window, which on a 5:4 screen lies below the smallest Interface size, Frames bars 1 and 2 at a raised Button size stand clear of each other, the pet and stance bars, the tray card and the frames above, keep the setup's size and let Interface size 1.5 apply whole, at Button size 64 the focus frame and its debuff room stay clear of a full 25-player raid card at 2560x1440 and 2560x1600, an overlap no size cures that alone blocks the largest Interface size leaves that size as the limit, and a bar 1 or 2 in two rows (or at 8 per row, rows of 8 and 4, also detached from the Medallions slab at its socket size) stands clear of the other bar and the frames above it (a player's v0.3.5.1 report: Frames, bar 2 in two rows, the whole HUD at a quarter size with the bar's upper row under the player frame).
local Suite = dofile("Tools/regression/suite_env.lua")

local function Fresh(width, height, style, layout, game)
	local env, K = Suite.New(nil, width, height, game, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = style, layout or "DPS"
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	return env, K
end

local function Clear(K, a, b)
	local ax, ay, aw, ah = K.Layout.Rect(a)
	local bx, by, bw, bh = K.Layout.Rect(b)
	return ax + aw <= bx + 0.5 or bx + bw <= ax + 0.5 or ay + ah <= by + 0.5 or by + bh <= ay + 0.5
end

local TWO_ROWS = {
	{ "Frames, bar 2 in two rows", "frames", { { "bar2.rows", 2 } } },
	{ "Frames, bar 1 in two rows", "frames", { { "bar1.rows", 2 } } },
	{ "Medallions without the slab, bar 2 in two rows", "medallions", { { "slab", false }, { "bar2.rows", 2 } } },
	{ "Frames, bar 2 at 8 per row", "frames", { { "bar2.perRow", 8 } }, 8 },
	{ "Medallions without the slab, bar 2 at 8 per row", "medallions", { { "slab", false }, { "bar2.perRow", 8 } }, 8, true },
}
local checked = 0
for _, screen in ipairs({ { 3456, 2234, #TWO_ROWS, 1 }, { 1920, 1080, 1, 0 } }) do
	local where = " at " .. screen[1] .. "x" .. screen[2]
	for index = 1, screen[3] do
		local case = TWO_ROWS[index]
		local env, K = Fresh(screen[1], screen[2], case[2])
		for _, write in ipairs(case[3]) do
			K.Options.Write("ActionBars", write[1], write[2])
			env.RunTimers()
		end
		local label = case[1] .. where
		if case[4] then
			local live = env._addons.KstyleUI_ActionBars.bars.bar2.buttons
			local cfg = K.Store.Module("ActionBars").bar2
			assert(cfg.rows == 2, label .. ": Rows follows to 2")
			assert(math.abs(live[case[4] + 1]:GetLeft() - live[1]:GetLeft()) < 0.01 and live[case[4]]:GetLeft() > live[1]:GetLeft(), label .. ": the second row starts at button " .. (case[4] + 1))
			for slot = 1, #live do
				local row = slot <= case[4] and live[1] or live[case[4] + 1]
				assert(math.abs(live[slot]:GetTop() - row:GetTop()) < 0.01, label .. ": button " .. slot .. " sits on row " .. (slot <= case[4] and 1 or 2))
			end
			assert(math.abs(live[case[4] + 1]:GetTop() - live[1]:GetTop()) > 1, label .. ": the second row stands apart from the first")
			-- Detached from the slab, a bar keeps the slab's socket size through a new shape (KSTY-171 part 2, KSTY-179: clear of the crest).
			assert(not case[5] or math.abs(live[1]:GetWidth() - select(5, K.Setup.Layouts.MedallionsGroup(K.Scale.Aspect()))) < 1, label .. ": bar 2 keeps the socket size, got " .. live[1]:GetWidth())
		end
		assert(K.Scale.AppliedUserScale() >= K.Scale.MIN_USER_SCALE, label .. ": the HUD must stay at or above the smallest Interface size, got " .. K.Scale.AppliedUserScale())
		assert(Clear(K, "actionbars.bar1", "actionbars.bar2"), label .. ": bars 1 and 2 must not overlap")
		for _, bar in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
			for _, frame in ipairs({ "unitframes.player", "unitframes.target" }) do
				assert(Clear(K, bar, frame), label .. ": " .. bar .. " must stand clear of " .. frame)
			end
		end
		assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
		checked = checked + 1
	end
	for _ = 1, screen[4] do
		local env, K = Fresh(screen[1], screen[2], "frames")
		K.Options.Write("ActionBars", "bar4.rows", 1)
		env.RunTimers()
		local label = "Frames, bar 4 set to one row" .. where
		assert(not Clear(K, "actionbars.bar4", "actionbars.bar5"), label .. ": a one-row bar 4 overlaps bar 5 on the right rail at every size, which is the case this guards")
		assert(K.Scale.AppliedUserScale() >= K.Scale.MIN_USER_SCALE, label .. ": an overlap no size cures must not shrink the HUD, got " .. K.Scale.AppliedUserScale())
		-- KSTY-284: with only that pair and no story cards, the pair alone blocks the largest Interface size. Once the limit
		-- exempts the pair it must try that size again: a limit a hair under it made Interface size 1.5 fall a whole step.
		local Layouts, preset, top = K.Setup.Layouts, K.Store.Module("Layout").preset, K.Scale.MAX_USER_SCALE
		local alone = {}
		for _, element in ipairs(Layouts.ELEMENTS) do alone[element.key] = false end
		alone["actionbars.bar4"], alone[Layouts.STORY_KEYS.guide], alone[Layouts.STORY_KEYS.quests] = true, false, false
		local single = Layouts.Fits(preset, screen[1], screen[2], top, alone, nil, nil, "frames")
		alone["actionbars.bar5"] = true
		assert(single and not Layouts.Fits(preset, screen[1], screen[2], top, alone, nil, nil, "frames"),
			label .. ", bars 4 and 5 alone: only the pair blocks the largest Interface size, which is the case this guards")
		local limit = Layouts.ScaleLimit(screen[1], screen[2], preset, alone, "frames")
		assert(limit == top, label .. ", bars 4 and 5 alone: the limit must be the largest Interface size " .. top .. ", got " .. string.format("%.17g", limit))
		assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
		checked = checked + 1
	end
end
-- KSTY-174: with bars 1 and 2 joined in the Medallions slab, from Button size 55 the crest ring sits on the resource bar at every
-- size, and at 64 bar 1 also meets the player frame at the smallest Interface size. v0.3.5.2 promised that such a size keeps the HUD
-- at the largest size the rest of the layout allows: here the largest pixel step, 1080 / (16 * screen height), at which bar 1 and
-- the slab's plate round it clear the chat window. KSTY-449: at 64 on 3456x2234 the 24th step left the plate's 9-unit outer pad
-- 9.33 units into the chat window, so the HUD takes the 23rd.
local function FitsAt(K, width, height, size)
	local Layouts = K.Setup.Layouts
	local preset = K.Store.Module("Layout").preset
	local enabled = Layouts.Enabled(preset, K.Store.Profile())
	enabled["consumables.bar"] = false
	return Layouts.Fits(preset, width, height, size, enabled, nil, nil, K.HudStyle.Current())
end
for _, screen in ipairs({ { 1920, 1080, { [55] = 14, [64] = 13 } }, { 3456, 2234, { [55] = 25, [64] = 23 } } }) do
	local env, K = Fresh(screen[1], screen[2], "medallions")
	local floor, step, label = K.Scale.MIN_USER_SCALE, 1080 / (16 * screen[2])
	for _, size in ipairs({ 55, 64 }) do
		K.Options.Write("ActionBars", "bar1.size", size)
		env.RunTimers()
		label = "Medallions slab, Button size " .. size .. " at " .. screen[1] .. "x" .. screen[2]
		assert(not FitsAt(K, screen[1], screen[2], floor) and not FitsAt(K, screen[1], screen[2], floor / 2), label .. ": the layout fits at neither the smallest Interface size nor half of it, which is the case this guards")
		local want = screen[3][size] * step
		assert(math.abs(K.Scale.AppliedUserScale() - want) < 1e-6, label .. ": the HUD must take the largest step at which bar 1 and its plate clear the chat, " .. want .. ", got " .. K.Scale.AppliedUserScale())
		checked = checked + 1
	end
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 1)
	env.RunTimers()
	assert(K.Scale.IsAuto() == false and K.Scale.UserScale() == 1, label .. ": Auto off with Interface size 1 must take effect")
	local want = screen[3][64] * step
	assert(math.abs(K.Scale.AppliedUserScale() - want) < 1e-6, label .. ", Interface size 1: the HUD must take the largest step at which bar 1 and its plate clear the chat, " .. want .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
-- Frames, bars 1 and 2 at a raised Button size: bar 2 and the frames above them rise by the added button height and the pet and
-- stance bars move out past the wider tray, so no bar covers another and the HUD keeps the setup's size. KSTY-284: at 50 bar 2,
-- placed for the default buttons, sat about a pixel into bar 1. KSTY-291: at 58 and 58.5 on 1280x720 bar 1 met bar 2, the pet bar
-- and the stance bar at every size, and the HUD dropped to 0.47 and 0.375. At 64 on 1920x1080 (found while fixing the split
-- Medallions bars) bar 2's buttons sat over bar 1's, the pet and stance bars over bar 1's ends, and bar 2 under the player frame.
local function Drawn(bar)
	local left, right, bottom, top, count = math.huge, -math.huge, math.huge, -math.huge, 0
	for _, button in ipairs(bar.buttons) do
		if button:IsVisible() then
			left, right = math.min(left, button:GetLeft()), math.max(right, button:GetRight())
			bottom, top = math.min(bottom, button:GetBottom()), math.max(top, button:GetTop())
			count = count + 1
		end
	end
	return count, left, bottom, right - left, top - bottom
end
local function Apart(ax, ay, aw, ah, bx, by, bw, bh)
	return ax + aw <= bx + 0.5 or bx + bw <= ax + 0.5 or ay + ah <= by + 0.5 or by + bh <= ay + 0.5
end
-- Each layout plays a class whose side bar draws buttons: a warlock with its imp's Firebolt, Blood Pact, Fire Shield and Phase
-- Shift from pet slot 4, a warrior with its three stances, a druid with Bear, Aquatic, Cat and Travel Form.
local PLAYERS = {
	DPS = { "Warlock", "WARLOCK", 9, side = "pet", pet = { { 3110, 135809 }, { 6307, 136168 }, { 2947, 135806 }, { 4511, 136164 } } },
	Tank = { "Warrior", "WARRIOR", 1, side = "stance", forms = { { 2457, 132349 }, { 71, 132341 }, { 2458, 132275 } } },
	Healer = { "Druid", "DRUID", 11, side = "stance", forms = { { 5487, 132276 }, { 1066, 132112 }, { 768, 132115 }, { 783, 132144 } } },
}
local function Player(layout)
	local player = PLAYERS[layout]
	return player, function(e)
		e.UnitClass = function(unit) if unit == "player" then return player[1], player[2], player[3] end end
		local forms, pet = player.forms or {}, player.pet
		e.GetNumShapeshiftForms = function() return #forms end
		e.GetShapeshiftFormInfo = function(i) if forms[i] then return forms[i][2], i == 1, true, forms[i][1] end end
		e.GetPetActionInfo = function(i)
			local spell = pet and pet[i - 3]
			if spell then return "Pet " .. spell[1], spell[2], false, false, true, true, spell[1] end
		end
		local exists = e.UnitExists
		e.UnitExists = function(unit) if unit == "pet" then return pet ~= nil end return exists(unit) end
		e.UnitReaction = function() return 5 end
	end
end
local SIDES = { "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance" }
for _, screen in ipairs({ { 1920, 1080, { 50, 64 }, { "DPS", "Tank", "Healer" } }, { 1280, 720, { 50, 58, 58.5 } }, { 3840, 2160, { 50 } } }) do
	local width, height = screen[1], screen[2]
	for _, layout in ipairs(screen[4] or { "DPS" }) do
		local player, game = Player(layout)
		local env, K = Fresh(width, height, "frames", layout, game)
		local setup, bars = K.Scale.AppliedUserScale(), env._addons.KstyleUI_ActionBars
		for _, size in ipairs(screen[3]) do
			K.Options.Write("ActionBars", "bar1.size", size)
			K.Options.Write("ActionBars", "bar2.size", size)
			env.RunTimers()
			local label = "Frames, " .. layout .. " " .. player[1] .. ", bars 1 and 2 at Button size " .. size .. " at " .. width .. "x" .. height
			for i = 1, #SIDES do
				for j = i + 1, #SIDES do
					assert(Clear(K, SIDES[i], SIDES[j]), label .. ": " .. SIDES[i] .. " must not overlap " .. SIDES[j])
				end
			end
			local card = bars.Tray.card
			assert(card and card:IsShown(), label .. ": the tray card stays behind the stacked bars")
			local drawn = {
				{ "bar 1", Drawn(bars.bars.bar1) }, { "bar 2", Drawn(bars.bars.bar2) }, { "the " .. player.side .. " bar", Drawn(bars.bars[player.side]) },
				{ "the tray card", 1, card:GetLeft(), card:GetBottom(), card:GetRight() - card:GetLeft(), card:GetTop() - card:GetBottom() },
			}
			for i = 1, 3 do
				assert(drawn[i][2] > 0, label .. ": " .. drawn[i][1] .. " draws its buttons")
			end
			for i = 1, #drawn do
				for j = i + 1, #drawn do
					local a, b = drawn[i], drawn[j]
					assert((i <= 2 and j == 4) or Apart(a[3], a[4], a[5], a[6], b[3], b[4], b[5], b[6]), label .. ": " .. a[1] .. "'s buttons must not cover " .. b[1] .. (j < 4 and "'s" or ""))
				end
			end
			for _, side in ipairs({ "actionbars.pet", "actionbars.stance" }) do
				local sx, sy, sw, sh = K.Layout.Rect(side)
				assert(Apart(sx, sy, sw, sh, drawn[4][3], drawn[4][4], drawn[4][5], drawn[4][6]), label .. ": " .. side .. " must stand clear of the tray card")
			end
			for _, frame in ipairs({ "unitframes.player", "unitframes.target" }) do
				assert(Clear(K, "actionbars.bar2", frame), label .. ": bar 2 must stand clear of " .. frame)
			end
			assert(K.Scale.AppliedUserScale() == setup, label .. ": keep the setup's size " .. setup .. ", got " .. K.Scale.AppliedUserScale())
			checked = checked + 1
			if width == 1920 and size == 50 and layout == "DPS" then
				-- KSTY-284: with only bars 1 and 2 and no story cards, Interface size 1.5 must apply whole; it fell a whole step
				-- to 1.4375 while bar 2 sat on bar 1.
				local Layouts, preset = K.Setup.Layouts, K.Store.Module("Layout").preset
				local alone = {}
				for _, element in ipairs(Layouts.ELEMENTS) do alone[element.key] = false end
				alone["actionbars.bar1"], alone["actionbars.bar2"], alone[Layouts.STORY_KEYS.guide], alone[Layouts.STORY_KEYS.quests] = true, true, false, false
				local limit, fits = Layouts.ScaleLimit(width, height, preset, alone, "frames")
				assert(K.Scale.Nearest(1.5, height, limit, fits) == 1.5, label .. ", bars 1 and 2 alone: Interface size 1.5 must apply whole, got "
					.. K.Scale.Nearest(1.5, height, limit, fits))
				checked = checked + 1
			end
		end
		assert(#env._errors + K.ErrorCount() == 0, "Frames, " .. layout .. " at " .. width .. "x" .. height .. ": no Lua error")
	end
end
-- A raid of 21 to 25 draws the raid frames' tallest card. Lifted with the Button size, the Frames focus frame stood up to 37 units
-- inside that card at 2560x1440 (every layout) and 2560x1600 (Healer) at Button size 64; its footprint, the debuff room above the
-- frame included, stays clear of it.
local Group = dofile("Tools/regression/group_env.lua")
for _, screen in ipairs({ { 2560, 1440, "DPS" }, { 2560, 1600, "Healer" } }) do
	local width, height, layout = screen[1], screen[2], screen[3]
	local player, game = Player(layout)
	local env, K = Fresh(width, height, "frames", layout, function(e)
		Group.Install(e)
		local unitClass = e.UnitClass
		game(e)
		local playerClass = e.UnitClass
		e.UnitClass = function(unit) if unit == "player" then return playerClass(unit) end return unitClass(unit) end
		e._units = e._units or {}
		e._units.focus = { name = "Focus", class = "WARRIOR", reaction = 2, hostile = true, exists = true, health = 3000, maxHealth = 4000, power = 60, maxPower = 100, level = 60 }
		Group.SetRoster(e, "raid", Group.Members(25, function(i, m) m.name = "M" .. i end), { name = "Tester", class = player[2], health = 3000, maxHealth = 4000, power = 60, maxPower = 100, level = 60 }, true)
	end)
	K.Options.Write("ActionBars", "bar1.size", 64)
	K.Options.Write("ActionBars", "bar2.size", 64)
	env.RunTimers()
	env.FireEvent("GROUP_ROSTER_UPDATE")
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunStateDrivers()
	env.UpdateHeaders()
	env.RunTimers()
	local label = "Frames, " .. layout .. ", bars 1 and 2 at Button size 64 at " .. width .. "x" .. height .. " in a raid of 25"
	local groups, root = env._addons.KstyleUI_GroupFrames.Headers, env.KstyleUI_Root
	local shown = 0
	for _, header in ipairs(groups.raid) do
		local i = 1
		while header._attributes["child" .. i] do
			if header._attributes["child" .. i]:IsVisible() then shown = shown + 1 end
			i = i + 1
		end
	end
	assert(shown == 25, label .. ": the raid card must show all 25 members, showed " .. shown)
	local function Box(frame)
		local s = frame:GetEffectiveScale() / root:GetEffectiveScale()
		local left, bottom = frame:GetLeft() * s, frame:GetBottom() * s
		return left, bottom, frame:GetRight() * s - left, frame:GetTop() * s - bottom
	end
	local card, focus = groups.cards.raid.frame, K.Layout.Element("unitframes.focus").frame
	assert(card:IsVisible() and focus:IsVisible(), label .. ": the raid card and the focus frame must both show")
	local cx, cy, cw, ch = Box(card)
	local fx, fy, fw = Box(focus)
	local _, reserve = K.Setup.Layouts.Footprint(layout, "unitframes.focus")
	assert(Apart(cx, cy, cw, ch, fx, fy, fw, reserve), label .. ": the focus frame and its debuff room must stand clear of the raid card, they reach "
		.. (fy + reserve) .. " and the card's foot is at " .. cy)
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
-- KSTY-284: from Button size 55 the crest ring overlaps the resource bar at every size; at 1280x720 rounding parted the two at
-- 0.5625, so Button size 55 left a smaller HUD than 58 did. A larger Button size must never leave the HUD larger.
-- Pixel perfect sizing at 1280x720 moves in whole steps of 1080 / (16 * 720).
local slab, lowest = {}
for _, size in ipairs({ 53, 55, 58 }) do
	local env, K = Fresh(1280, 720, "medallions")
	local step = 1080 / (16 * 720)
	lowest = math.ceil(K.Scale.MIN_USER_SCALE / step) * step
	K.Options.Write("ActionBars", "bar1.size", size)
	env.RunTimers()
	slab[#slab + 1] = K.Scale.AppliedUserScale()
	assert(#env._errors + K.ErrorCount() == 0, "Medallions slab, Button size " .. size .. " at 1280x720: no Lua error")
end
assert(slab[1] >= slab[2] and slab[2] >= slab[3], "Medallions slab at 1280x720: Button sizes 53, 55 and 58 must leave the HUD no larger as the size grows, got "
	.. table.concat(slab, ", "))
assert(slab[2] > lowest, "Medallions slab at 1280x720: Button size 55 must keep the HUD above the lowest step " .. lowest .. ", got " .. slab[2])
checked = checked + 1
-- In the joined slab at Button size 62, a sample without rounding exempts only the crest ring on the resource bar, and that
-- exemption lets half the smallest Interface size fit. Bar 1 still meets the player frame with rounding at the smallest size, a
-- pair only the rounded fallback exempts, so that fallback keeps its own trigger: run after the unrounded sample, it never ran
-- and the HUD fell from 0.9375 to 0.84375 here.
do
	local env, K = Fresh(2560, 1440, "medallions", "Healer")
	local floor, setup = K.Scale.MIN_USER_SCALE, K.Scale.AppliedUserScale()
	K.Options.Write("ActionBars", "bar1.size", 62)
	K.Options.Write("ActionBars", "bar2.size", 62)
	env.RunTimers()
	local label = "Medallions slab, Healer, bars 1 and 2 at Button size 62 at 2560x1440"
	assert(not FitsAt(K, 2560, 1440, floor) and not FitsAt(K, 2560, 1440, floor / 2), label .. ": the layout fits at neither the smallest Interface size nor half of it, which is the case this guards")
	assert(K.Scale.AppliedUserScale() == setup, label .. ": keep the setup's size " .. setup .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
-- On a 5:4 screen the joined slab at Button size 64 still reaches the DPS and Tank chat window at the smallest Interface size and
-- parts from it only below that size, where the root is wider. The fallback exempted the pair because it overlapped at the smallest
-- size, so bar 1's buttons stood 128 units inside the chat window at 0.6592. At 1280x1024 a step is 1080 / (16 * 1024): bar 1's
-- outer button reaches 692.8 units left of the centre and the chat window ends 459.2 units from the left edge, so step 9 (a root
-- 2275 units wide) still overlaps and step 8 (2560) is the largest that clears.
local function Inside(K, frame, x, y, w, h)
	local root = K.Scale.Root()
	local s = frame:GetEffectiveScale() / root:GetEffectiveScale()
	local left, bottom = frame:GetLeft() * s - root:GetLeft(), frame:GetBottom() * s - root:GetBottom()
	return not Apart(left, bottom, frame:GetRight() * s - root:GetLeft() - left, frame:GetTop() * s - root:GetBottom() - bottom, x, y, w, h)
end
for _, layout in ipairs({ "DPS", "Tank" }) do
	local env, K = Fresh(1280, 1024, "medallions", layout)
	local floor, want = K.Scale.MIN_USER_SCALE, 8 * 1080 / (16 * 1024)
	K.Options.Write("ActionBars", "bar1.size", 64)
	K.Options.Write("ActionBars", "bar2.size", 64)
	env.RunTimers()
	local label = "Medallions slab, " .. layout .. ", bars 1 and 2 at Button size 64 at 1280x1024"
	assert(not FitsAt(K, 1280, 1024, floor) and not FitsAt(K, 1280, 1024, floor / 2), label .. ": the layout fits at neither the smallest Interface size nor half of it, which is the case this guards")
	for _, mode in ipairs({ "Auto", "Interface size 1" }) do
		if mode ~= "Auto" then
			K.Options.Write("Appearance", "uiScaleAuto", false)
			K.Options.Write("Appearance", "uiScale", 1)
			env.RunTimers()
			assert(K.Scale.IsAuto() == false and K.Scale.UserScale() == 1, label .. ": Auto off with Interface size 1 must take effect")
		end
		assert(math.abs(K.Scale.AppliedUserScale() - want) < 1e-6, label .. ", " .. mode .. ": the HUD must take the largest step at which bar 1 clears the chat, " .. want .. ", got " .. K.Scale.AppliedUserScale())
		local x, y, w, h = K.Layout.Rect("chat.main")
		local bars = env._addons.KstyleUI_ActionBars
		local shown = 0
		for slot, button in ipairs(bars.bars.bar1.buttons) do
			if button:IsVisible() then
				shown = shown + 1
				assert(not Inside(K, button, x, y, w, h), label .. ", " .. mode .. ": bar 1's button " .. slot .. " must stand clear of the chat window")
			end
		end
		assert(shown == 12, label .. ", " .. mode .. ": bar 1 must show its twelve buttons, showed " .. shown)
		assert(bars.Slab.frame:IsVisible() and not Inside(K, bars.Slab.frame, x, y, w, h), label .. ", " .. mode .. ": the slab must show and stand clear of the chat window")
		checked = checked + 1
	end
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end
print("hud bar shapes ok: " .. checked .. " shapes keep the HUD size and two-row bars clear of the frames above")
