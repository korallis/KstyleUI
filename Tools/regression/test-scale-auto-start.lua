-- test-scale-auto-start.lua: from a stub-client report: the automatic Interface size for one screen, layout and set of settings comes out the same whether the settings change while the current size is the one Auto settled at, a smaller one or a larger one; the size check counted the Medallions crest map's spot, which keeps one physical pixel inside the screen margin, at the current size's pixel instead of the pixel of the size it tried.
local Suite = dofile("Tools/regression/suite_env.lua")

-- The report: at 1366x768 Healer with Two rows on the slab and bar 4 at Button size 64, Auto settled at 70.31% with bar 4's plate; setting its Panel to
-- None kept 70.31%, because counted from there the crest map met the buff row by 0.14 pixels at 79.10%, while from the pick's 96.68% the same settings
-- rose to 79.10%.
-- A sweep of 13 screens found the second: at 1280x720 Healer, raising bar 1's Button size to 64 (bar 2 follows it in the slab) from the pick's 93.75%
-- gives 84.38%; from 65.63% the fit is the same, but at 84.38%, the step Auto tries, the crest map met the buff row by 0.14 pixels, so Auto fell to 75%.
local CASES = {
	{ 1366, 768, "Healer", { { "extraBarsLayout", "rows" }, { "bar4.size", 64 } }, { "bar4.panel", "none" }, rises = true },
	{ 1280, 720, "Healer", {}, { "bar1.size", 64 } },
}
-- false: the change lands while Auto still holds the size it settled at.
local STARTS = { false, 0.6, 1.5 }

local function Open(case)
	local env, K = Suite.New(nil, case[1], case[2], nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", case[3]
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	for _, write in ipairs(case[4]) do
		K.Options.Write("ActionBars", write[1], write[2])
		env.RunTimers()
	end
	return env, K
end

for _, case in ipairs(CASES) do
	local label = string.format("%dx%d %s, %s %s", case[1], case[2], case[3], case[5][1], tostring(case[5][2]))
	local sizes = {}
	for _, start in ipairs(STARTS) do
		local env, K = Open(case)
		local Scale = K.Scale
		local settled = Scale.AppliedUserScale()
		local from = start and string.format("from %.4f", start) or string.format("from the settled %.4f", settled)
		if start then
			K.Options.Write("Appearance", "uiScaleAuto", false)
			K.Options.Write("Appearance", "uiScale", start)
			env.RunTimers()
			local current = Scale.AppliedUserScale()
			assert(start < 1 and current < settled or start > 1 and current > settled,
				string.format("%s %s: the size the change lands on (%.4f) is on that side of the settled %.4f", label, from, current, settled))
		end
		K.Options.Write("ActionBars", case[5][1], case[5][2])
		env.RunTimers()
		if start then
			K.Options.Write("Appearance", "uiScaleAuto", true)
			env.RunTimers()
		end
		assert(Scale.IsAuto(), label .. " " .. from .. ": Auto is on")
		if case.rises and not start then
			assert(Scale.AppliedUserScale() > settled, string.format("%s %s: the interface size rises above the plate's (%.4f)", label, from, Scale.AppliedUserScale()))
		end
		sizes[#sizes + 1] = { from, Scale.AppliedUserScale(), Scale.MaxUserScale() }
		assert(#env._errors == 0 and K.ErrorCount() == 0, label .. " " .. from .. ": " .. tostring(env._errors[1]))
	end
	for i = 2, #sizes do
		assert(sizes[i][2] == sizes[1][2], string.format("%s: Auto picks %.6f (fit %.6f) %s but %.6f (fit %.6f) %s",
			label, sizes[i][2], sizes[i][3], sizes[i][1], sizes[1][2], sizes[1][3], sizes[1][1]))
	end
end

print("ok - test-scale-auto-start (" .. #CASES .. " cases, each from the settled size, a smaller one and a larger one)")
