-- test-actionbars-medallions-split-chat-plate.lua: KSTY-445, from the KSTY-392 proof's measurement: on a first-run Medallions Healer HUD with Join bars 1 and 2 in the slab off and bars 1 and 2 raised, the plates drawn around bar 1 and, with Two rows on the slab, bar 4 stay clear of the chat window at the interface size the size check picks. At 1366x768 with bars 1 and 2 at 64 and Two rows the size rose to 79.1% and both plates stood 8.89 units into the chat window.
local Suite = dofile("Tools/regression/suite_env.lua")

-- The proof's case, the same without Two rows, and a 16:10 screen where bar 1's plate stood 7.38 units into the chat
-- window at Button size 49.
local CASES = {
	{ 1366, 768, size = 64, extra = "rows" },
	{ 1366, 768, size = 64 },
	{ 1680, 1050, size = 49 },
}

local function FirstRun(width, height)
	local env, K = Suite.New(nil, width, height, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "Healer"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	return env, K, env._addons.KstyleUI_ActionBars
end

for _, case in ipairs(CASES) do
	local env, K, ns = FirstRun(case[1], case[2])
	local what = string.format("%dx%d Healer, Join off, bars 1 and 2 at %d%s", case[1], case[2], case.size, case.extra and ", Two rows" or "")
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	if case.extra then
		K.Options.Write("ActionBars", "extraBarsLayout", case.extra)
		env.RunTimers()
	end
	K.Options.Write("ActionBars", "bar1.size", case.size)
	K.Options.Write("ActionBars", "bar2.size", case.size)
	env.RunTimers()
	assert(K.Store.Module("ActionBars").slabApplied == "detached", what .. ": the bars detach")
	local root = K.Scale.Root()
	local unit, rx, ry = root:GetEffectiveScale(), root:GetLeft(), root:GetBottom()
	local x, y, w, h = K.Layout.Rect("chat.main")
	local plates = { "bar1" }
	if case.extra then plates[2] = "bar4" end
	for _, key in ipairs(plates) do
		local plate = ns.Slab.sides[key]
		assert(plate and plate:IsVisible(), what .. ": the plate around " .. key .. " is shown")
		local s = plate:GetEffectiveScale() / unit
		local l, b, r, t = plate:GetLeft() * s - rx, plate:GetBottom() * s - ry, plate:GetRight() * s - rx, plate:GetTop() * s - ry
		local apart = math.max(x - r, l - (x + w), y - t, b - (y + h))
		assert(apart >= 0, string.format("%s: the plate around %s (%.2f..%.2f) is clear of the chat window (%.2f..%.2f) at an interface size of %s", what, key, l, r, x, x + w, tostring(K.Scale.AppliedUserScale())))
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. tostring(env._errors[1]))
end

print("ok - test-actionbars-medallions-split-chat-plate (" .. #CASES .. " cases)")
