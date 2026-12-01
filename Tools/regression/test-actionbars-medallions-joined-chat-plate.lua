-- test-actionbars-medallions-joined-chat-plate.lua: KSTY-449, from the KSTY-445 proof's measurement: on a first-run Medallions HUD with Join bars 1 and 2 in the slab on and bars 1 and 2 raised to Button size 64, the plate drawn round the joined bars stays clear of the chat window at the interface size the size check picks. The check counted the buttons but not the plate's 9-unit outer pad, so the slab's plate stood 2.46 units into the chat window at 1680x1050 Healer (83.6%) and 9.33 units at 3456x2234 Tank (72.5%); with bar 2 off, bar 1's own plate stood 9.33 units into it there too.
local Suite = dofile("Tools/regression/suite_env.lua")

local CASES = {
	{ 1680, 1050, "Healer" },
	{ 3456, 2234, "Tank" },
	{ 3456, 2234, "Tank", off = "bar2" },
}

local function FirstRun(width, height, role)
	local env, K = Suite.New(nil, width, height, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", role
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	return env, K, env._addons.KstyleUI_ActionBars
end

for _, case in ipairs(CASES) do
	local env, K, ns = FirstRun(case[1], case[2], case[3])
	local what = string.format("%dx%d %s, joined, %s at 64", case[1], case[2], case[3], case.off and "bar 2 off and bar 1" or "bars 1 and 2")
	if case.off then
		K.Options.Write("ActionBars", case.off .. ".enabled", false)
		env.RunTimers()
	end
	for _, key in ipairs({ "bar1", "bar2" }) do
		if key ~= case.off then K.Options.Write("ActionBars", key .. ".size", 64) end
	end
	env.RunTimers()
	assert(K.Store.Module("ActionBars").slabApplied ~= "detached", what .. ": the bars stay joined")
	local plate = case.off and ns.Slab.sides.bar1 or ns.Slab.frame
	assert(plate and plate:IsVisible(), what .. ": the plate round the bars is shown")
	local root = K.Scale.Root()
	local unit, rx, ry = root:GetEffectiveScale(), root:GetLeft(), root:GetBottom()
	local s = plate:GetEffectiveScale() / unit
	local l, b, r, t = plate:GetLeft() * s - rx, plate:GetBottom() * s - ry, plate:GetRight() * s - rx, plate:GetTop() * s - ry
	local x, y, w, h = K.Layout.Rect("chat.main")
	local apart = math.max(x - r, l - (x + w), y - t, b - (y + h))
	assert(apart >= 0, string.format("%s: the plate (%.2f..%.2f) is clear of the chat window (%.2f..%.2f) at an interface size of %s", what, l, r, x, x + w, tostring(K.Scale.AppliedUserScale())))
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. tostring(env._errors[1]))
end

print("ok - test-actionbars-medallions-joined-chat-plate (" .. #CASES .. " cases)")
