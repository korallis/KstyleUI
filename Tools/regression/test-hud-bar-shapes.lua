-- test-hud-bar-shapes.lua: a bar shape or Medallions slab Button size the options offer never shrinks the HUD below the smallest Interface size, a Button size whose bars overlap by about a pixel at every size, or meet a neighbour only through pixel rounding at the smallest size, keeps the setup's size, a slab Button size whose bar 1 meets the player frame only through pixel rounding keeps the largest step under the size limit, Interface size 1.5 applies whole when such a pair alone blocks it, and a bar 1 or 2 in two rows (or at 8 per row, rows of 8 and 4, also detached from the Medallions slab at its socket size) stands clear of the other bar and the frames above it (a player's v0.3.5.1 report: Frames, bar 2 in two rows, the whole HUD at a quarter size with the bar's upper row under the player frame).
local Suite = dofile("Tools/regression/suite_env.lua")

local function Fresh(width, height, style, layout)
	local env, K = Suite.New(nil, width, height, nil, function(_, K)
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
		assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
		checked = checked + 1
	end
end
-- KSTY-174: with bars 1 and 2 joined in the Medallions slab, from Button size 55 the crest ring sits on the resource bar at every
-- size, and at 64 bar 1 also meets the player frame at the smallest Interface size. v0.3.5.2 promised that such a size keeps the HUD
-- at the largest size the rest of the layout allows: here the largest pixel step, 1080 / (16 * screen height), at which bar 1 clears
-- the chat window.
local function FitsAt(K, width, height, size)
	local Layouts = K.Setup.Layouts
	local preset = K.Store.Module("Layout").preset
	local enabled = Layouts.Enabled(preset, K.Store.Profile())
	enabled["consumables.bar"] = false
	return Layouts.Fits(preset, width, height, size, enabled, nil, nil, K.HudStyle.Current())
end
for _, screen in ipairs({ { 1920, 1080, { [55] = 14, [64] = 13 } }, { 3456, 2234, { [55] = 25, [64] = 24 } } }) do
	local env, K = Fresh(screen[1], screen[2], "medallions")
	local floor, step, label = K.Scale.MIN_USER_SCALE, 1080 / (16 * screen[2])
	for _, size in ipairs({ 55, 64 }) do
		K.Options.Write("ActionBars", "bar1.size", size)
		env.RunTimers()
		label = "Medallions slab, Button size " .. size .. " at " .. screen[1] .. "x" .. screen[2]
		assert(not FitsAt(K, screen[1], screen[2], floor) and not FitsAt(K, screen[1], screen[2], floor / 2), label .. ": the layout fits at neither the smallest Interface size nor half of it, which is the case this guards")
		local want = screen[3][size] * step
		assert(math.abs(K.Scale.AppliedUserScale() - want) < 1e-6, label .. ": the HUD must take the largest step at which bar 1 clears the chat, " .. want .. ", got " .. K.Scale.AppliedUserScale())
		checked = checked + 1
	end
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 1)
	env.RunTimers()
	assert(K.Scale.IsAuto() == false and K.Scale.UserScale() == 1, label .. ": Auto off with Interface size 1 must take effect")
	local want = screen[3][64] * step
	assert(math.abs(K.Scale.AppliedUserScale() - want) < 1e-6, label .. ", Interface size 1: the HUD must take the largest step at which bar 1 clears the chat, " .. want .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
-- KSTY-284: at Button size 50 a Frames bar 2, placed for the default buttons, overlaps bar 1 by about a pixel at every size,
-- and pixel rounding parts the two only at some small sizes; the HUD must keep the setup's size instead of dropping there.
for _, screen in ipairs({ { 1920, 1080 }, { 1280, 720 }, { 3840, 2160 } }) do
	local width, height = screen[1], screen[2]
	local env, K = Fresh(width, height, "frames")
	local floor, setup = K.Scale.MIN_USER_SCALE, K.Scale.AppliedUserScale()
	K.Options.Write("ActionBars", "bar1.size", 50)
	K.Options.Write("ActionBars", "bar2.size", 50)
	env.RunTimers()
	local label = "Frames, bars 1 and 2 at Button size 50 at " .. width .. "x" .. height
	local Layouts, preset = K.Setup.Layouts, K.Store.Module("Layout").preset
	local alone = Layouts.Enabled(preset, K.Store.Profile())
	alone["consumables.bar"], alone["actionbars.bar2"] = false, false
	assert(not FitsAt(K, width, height, setup) and (FitsAt(K, width, height, floor) or FitsAt(K, width, height, floor / 2))
		and Layouts.Fits(preset, width, height, setup, alone, nil, nil, "frames"),
		label .. ": bar 2 overlaps bar 1 at the setup's size and rounding parts them at the smallest Interface size or half of it, which is the case this guards")
	assert(K.Scale.AppliedUserScale() == setup, label .. ": keep the setup's size " .. setup .. ", got " .. K.Scale.AppliedUserScale())
	if width == 1920 then
		-- With only bars 1 and 2 and no story cards, the pair alone blocks the largest Interface size. Once the limit exempts
		-- the pair it must try that size again: a limit a hair under 1.5 made Interface size 1.5 fall a whole step to 1.4375.
		local bars = {}
		for _, element in ipairs(Layouts.ELEMENTS) do bars[element.key] = false end
		bars["actionbars.bar1"], bars[Layouts.STORY_KEYS.guide], bars[Layouts.STORY_KEYS.quests] = true, false, false
		local single = Layouts.Fits(preset, width, height, 1.5, bars, nil, nil, "frames")
		bars["actionbars.bar2"] = true
		assert(single and not Layouts.Fits(preset, width, height, 1.5, bars, nil, nil, "frames"),
			label .. ", bars 1 and 2 alone: only the pair blocks Interface size 1.5, which is the case this guards")
		local limit, fits = Layouts.ScaleLimit(width, height, preset, bars, "frames")
		assert(K.Scale.Nearest(1.5, height, limit, fits) == 1.5, label .. ", bars 1 and 2 alone: Interface size 1.5 must apply whole, got "
			.. K.Scale.Nearest(1.5, height, limit, fits))
		checked = checked + 1
	end
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
-- KSTY-291: at 1280x720 a Frames Button size of 58 or 58.5 fits at neither the smallest Interface size nor half of it with
-- rounding, and bar 1 meets bar 2, the pet bar and the stance bar at every size; the HUD dropped to 0.47 and 0.375.
do
	local env, K = Fresh(1280, 720, "frames")
	local floor, setup = K.Scale.MIN_USER_SCALE, K.Scale.AppliedUserScale()
	for _, size in ipairs({ 58, 58.5 }) do
		K.Options.Write("ActionBars", "bar1.size", size)
		K.Options.Write("ActionBars", "bar2.size", size)
		env.RunTimers()
		local label = "Frames, bars 1 and 2 at Button size " .. size .. " at 1280x720"
		assert(not FitsAt(K, 1280, 720, floor) and not FitsAt(K, 1280, 720, floor / 2), label .. ": the layout fits at neither the smallest Interface size nor half of it, which is the case this guards")
		assert(K.Scale.AppliedUserScale() == setup, label .. ": keep the setup's size " .. setup .. ", got " .. K.Scale.AppliedUserScale())
		checked = checked + 1
	end
	assert(#env._errors + K.ErrorCount() == 0, "Frames at 1280x720: no Lua error")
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
-- KSTY-315: at Button size 59 the joined slab leaves bar 1's top under a tenth of a unit below the player frame's power
-- reserve at every size. Pixel rounding overlapped the two at four of the five steps under the size limit, where the chat window
-- meets the pet bar (KSTY-293), so the HUD at 2560x1080 fell from 13 / 16 to 10 / 16, under Auto and under Interface size 1.
do
	local width, height = 2560, 1080
	local env, K = Fresh(width, height, "medallions")
	K.Options.Write("ActionBars", "bar1.size", 59)
	K.Options.Write("ActionBars", "bar2.size", 59)
	env.RunTimers()
	local label = "Medallions slab, DPS, bars 1 and 2 at Button size 59 at 2560x1080"
	local Layouts, preset = K.Setup.Layouts, K.Store.Module("Layout").preset
	local state = Layouts.PrepareFits(preset, width, height, Layouts.Enabled(preset, K.Store.Profile()), nil, true, "medallions")
	local bar, player, positions = {}, {}, state.positions
	for _, size in ipairs(state.sizes) do
		if size[6] == "actionbars.bar1" then bar = size elseif size[6] == "unitframes.player" then player = size end
	end
	local gap = positions["unitframes.player"].y + player[4] - positions["actionbars.bar1"].y - bar[2]
	local want = 13 / 16
	assert(positions["unitframes.player"].anchor == "BOTTOM" and positions["actionbars.bar1"].anchor == "BOTTOM" and gap > 0 and gap * want < 1,
		label .. ": bar 1 stands clear of the player frame's power reserve by less than a pixel at every size, which is the case this guards, got " .. gap .. " units")
	assert(K.Scale.MaxUserScale() < 14 / 16, label .. ": the chat window must still meet the pet bar below the next step, got a limit of " .. K.Scale.MaxUserScale())
	assert(K.Scale.AppliedUserScale() == want, label .. ": keep the largest step under the size limit, " .. want .. ", got " .. K.Scale.AppliedUserScale())
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 1)
	env.RunTimers()
	assert(K.Scale.IsAuto() == false and K.Scale.UserScale() == 1, label .. ": Auto off with Interface size 1 must take effect")
	assert(K.Scale.AppliedUserScale() == want, label .. ", Interface size 1: keep the largest step under the size limit, " .. want .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
print("hud bar shapes ok: " .. checked .. " shapes keep the HUD size and two-row bars clear of the frames above")
