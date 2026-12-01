-- test-hud-bar-shapes-rounding.lua: with bars 1 and 2 joined in the Medallions slab at Button size 59, bar 1 stands a fraction of a unit under the player frame, so a size where pixel rounding alone makes them meet by under a pixel keeps the HUD at the largest step under the size limit under Auto (a chosen Interface size 1 applies its own step), with the cast bars on the player and target frames ending on bars 1 and 2, while a rounding touch of more than a pixel still keeps the step below and a real overlap of under a pixel still fails the fit test.
local Suite = dofile("Tools/regression/suite_env.lua")

local function Fresh(width, height, layout)
	local env, K = Suite.New(nil, width, height, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", layout
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	K.Options.Write("ActionBars", "bar1.size", 59)
	K.Options.Write("ActionBars", "bar2.size", 59)
	env.RunTimers()
	return env, K
end

-- Root units from bar 1's top up to the bottom of the player frame's power reserve. Both are BOTTOM-anchored, so the gap is
-- the same at every size; a positive gap means the two never overlap without pixel rounding.
local function Gap(K, width, height, label)
	local Layouts, preset = K.Setup.Layouts, K.Store.Module("Layout").preset
	local state = Layouts.PrepareFits(preset, width, height, Layouts.Enabled(preset, K.Store.Profile()), nil, true, "medallions")
	local bar, player, positions = {}, {}, state.positions
	for _, size in ipairs(state.sizes) do
		if size[6] == "actionbars.bar1" then bar = size elseif size[6] == "unitframes.player" then player = size end
	end
	assert(positions["unitframes.player"].anchor == "BOTTOM" and positions["actionbars.bar1"].anchor == "BOTTOM", label .. ": bar 1 and the player frame share the bottom anchor")
	return positions["unitframes.player"].y + player[4] - positions["actionbars.bar1"].y - bar[2]
end

-- KSTY-315: rounding overlapped bar 1 and the player frame at four of the five steps under the size limit, where the chat
-- window meets the pet bar (KSTY-293), so the HUD at 2560x1080 fell from 13 / 16 to 10 / 16 under Auto.
do
	local width, height = 2560, 1080
	local env, K = Fresh(width, height, "DPS")
	local label = "Medallions slab, DPS, bars 1 and 2 at Button size 59 at 2560x1080"
	local want = 13 / 16
	local gap = Gap(K, width, height, label)
	assert(gap > 0 and gap * want < 1, label .. ": bar 1 stands clear of the player frame by less than a pixel, which is the case this guards, got " .. gap .. " units")
	assert(K.Scale.MaxUserScale() < 14 / 16, label .. ": the chat window must still meet the pet bar below the next step, got a limit of " .. K.Scale.MaxUserScale())
	assert(K.Scale.AppliedUserScale() == want, label .. ": keep the largest step under the size limit, " .. want .. ", got " .. K.Scale.AppliedUserScale())
	-- A chosen size is the player's: Interface size 1 applies 16 / 16 though the chat window then meets the pet bar, and Auto
	-- comes back to the largest step under the limit.
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 1)
	env.RunTimers()
	assert(K.Scale.IsAuto() == false and K.Scale.AppliedUserScale() == 16 / 16, label .. ", Interface size 1: the HUD must take the step nearest 1, got " .. K.Scale.AppliedUserScale())
	K.Options.Write("Appearance", "uiScaleAuto", true)
	env.RunTimers()
	assert(K.Scale.AppliedUserScale() == want, label .. ", Auto again: keep the largest step under the size limit, " .. want .. ", got " .. K.Scale.AppliedUserScale())

	-- At this size rounding makes bar 1 meet the player frame, and a cast bar that filled the frames' reserve covered the top
	-- pixel row of bars 1 and 2 while casting. The cast bars end on the last whole pixel inside the reserve instead.
	local units = env._addons.KstyleUI_UnitFrames
	for _, pair in ipairs({ { "player", "bar1" }, { "target", "bar2" } }) do
		local strip = units.CastBars.Inline(pair[1])[1].frame
		local bar = K.Layout.Element("actionbars." .. pair[2]).frame
		local over = (bar:GetTop() * bar:GetEffectiveScale() - strip:GetBottom() * strip:GetEffectiveScale()) * height / 768
		assert(over <= 1e-6, label .. ": the " .. pair[1] .. " frame's cast bar ends at or above " .. pair[2] .. ", got " .. over .. " pixels over it")
	end

	-- Rounding may let the two meet only while they stand apart without it. The size limit first keeps every pair that
	-- overlaps at half the smallest size, with the story cards and the consumables bar off, so those pairs are kept here from
	-- the unraised layout; then bar 1 is raised into the frame by a fraction of a pixel. That overlap is not kept and rounds to
	-- under a pixel at 13 / 16, so only the unrounded check refuses that step.
	local Layouts, preset = K.Setup.Layouts, K.Store.Module("Layout").preset
	local enabled, fixed = {}, {}
	for key, value in pairs(Layouts.Enabled(preset, K.Store.Profile())) do enabled[key], fixed[key] = value, value end
	enabled["consumables.bar"], fixed["consumables.bar"] = false, false
	fixed[Layouts.STORY_KEYS.guide], fixed[Layouts.STORY_KEYS.quests] = false, false
	local state = Layouts.PrepareFits(preset, width, height, enabled, nil, true, "medallions")
	state.kept, state.exact = { true }, true
	Layouts.Fits(preset, width, height, K.Scale.MIN_USER_SCALE / 2, fixed, nil, state, "medallions")
	state.kept[1], state.exact = false, false
	assert(not state.kept["actionbars.bar1unitframes.player"] and not state.kept["unitframes.playeractionbars.bar1"], label .. ": bar 1 and the player frame are not a kept overlap")
	assert(Layouts.Fits(preset, width, height, want, enabled, nil, state, "medallions"), label .. ": " .. want .. " fits before bar 1 is raised")
	local raise = 0.1
	assert(raise > gap and (raise - gap) * want < 1, label .. ": the raise puts bar 1 into the player frame by under a pixel, got " .. (raise - gap) .. " units")
	state.positions["actionbars.bar1"].y = state.positions["actionbars.bar1"].y + raise
	assert(not Layouts.Fits(preset, width, height, want, enabled, nil, state, "medallions"), label .. ", bar 1 raised " .. raise .. " units into the player frame: " .. want .. " must not fit")
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end

-- KSTY-315: the game aligns each frame to whole pixels, so a touch through rounding is drawn. At 3840x1600 under Healer the
-- step under the size limit rounds bar 1 1.25 pixels into the player frame, and the cast bar under the frame then covers two
-- pixel rows of bar 1. Rounding alone may let the two meet by under a pixel, where the cast bar ends on bar 1.
do
	local width, height = 3840, 1600
	local env, K = Fresh(width, height, "Healer")
	local label = "Medallions slab, Healer, bars 1 and 2 at Button size 59 at 3840x1600"
	local step = 1080 / (16 * height)
	assert(Gap(K, width, height, label) > 0, label .. ": bar 1 stands clear of the player frame without rounding, which is the case this guards")
	assert(K.Scale.MaxUserScale() >= 22 * step, label .. ": the size limit alone must allow step 22, got a limit of " .. K.Scale.MaxUserScale())
	assert(math.abs(K.Scale.AppliedUserScale() - 21 * step) < 1e-9, label .. ": keep step 21, " .. 21 * step .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end
print("hud bar shapes rounding ok: a touch under a pixel keeps the largest step with the cast bars clear, one of more keeps the step below, a real overlap still fails")
