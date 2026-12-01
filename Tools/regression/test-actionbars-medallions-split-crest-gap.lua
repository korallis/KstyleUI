-- test-actionbars-medallions-split-crest-gap.lua: KSTY-311, from measurements at 16:9: on a first-run Medallions HUD with Join bars 1 and 2 in the slab off, alone or with Beside the slab, a bars 1 and 2 Button size of 49 or more keeps bar 1's and bar 2's drawn buttons apart with the crest's gap between them and the crest's ring clear of both, bars 4 and 5 outside them, and bar 1 clear of the chat window at the interface size the size check picks, also when the size was raised before Join was turned off, which then saves no place.
local Suite = dofile("Tools/regression/suite_env.lua")

-- Screens the report measured, from the coarsest pixel to the finest; 3456x2234 is a 16:10 laptop, which Scale files
-- under 16:9. joined is the Button size the player raised before turning Join off: Join off then keeps the bars where
-- the joined slab stood them, which is also their detached default place, so it saves no place; a saved place would
-- hold each bar's centre and grow it back over the crest at 64. 52 is the size whose joined place came a
-- rounding error off the detached one at 3440x1440 (KSTY-297).
local SCREENS = { { 1280, 720 }, { 1920, 1080, joined = 49 }, { 3456, 2234 }, { 3840, 2160, joined = 52 } }
-- The report's smallest and largest sizes: at 49 the bars stood about 27 units over each other at 1920x1080, and
-- 64 is the largest Button size. Beside the slab then goes on for the same HUD, so its sizes run back down.
local MODES = {
	{ label = "Join off", sizes = { 49, 64 } },
	{ label = "Join off with Beside the slab", extra = "beside", sizes = { 64, 49 } },
}

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

-- Drawn(bar) -> left, bottom, right, top of the bar's shown buttons in screen pixels.
local function Drawn(bar)
	local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local rect = Rect(button)
			l, b, r, t = math.min(l, rect[1]), math.min(b, rect[2]), math.max(r, rect[3]), math.max(t, rect[4])
		end
	end
	assert(l < r, bar.def.key .. " shows buttons")
	return { l, b, r, t }
end

local function FirstRun(screen)
	local env, K = Suite.New(nil, screen[1], screen[2], nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	assert(K.Scale.Aspect() == K.Setup.Layouts.ASPECTS[1], screen[1] .. "x" .. screen[2] .. " is a 16:9-class screen")
	return env, K, env._addons.KstyleUI_ActionBars
end

local function SetSize(env, K, size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end

-- Apart(K, ns, what) checks the drawn bars against the crest and the chat window. Each bar's place and drawn width
-- snap to the physical pixel grid on their own, so each inner edge may stand up to a pixel inside the gap's side:
-- the gap comes to 156 units at 1280x720 and Button size 49, where a pixel is 2 units, while the crest's 150-unit
-- ring still clears both bars.
local checked = 0
local function Apart(K, ns, what)
	local unit, px = K.Scale.Root():GetEffectiveScale(), K.Scale.Pixel(1)
	local hubGap = K.Setup.Layouts.MEDALLIONS_HUB_GAP
	local one, two = Drawn(ns.bars.bar1), Drawn(ns.bars.bar2)
	local gap = (two[1] - one[3]) / unit
	assert(gap >= hubGap - 2 * px, string.format("%s: bar 1 (%.1f..%.1f) and bar 2 (%.1f..%.1f) stand the crest's gap of %d units apart, got %.2f", what, one[1], one[3], two[1], two[3], hubGap, gap))
	local hub = ns.Slab.hub
	assert(hub:IsVisible(), what .. ": the crest is shown")
	local ring = Rect(hub)
	assert(one[3] <= ring[1] and two[1] >= ring[3], string.format("%s: the crest's ring (%.1f..%.1f) stands between bar 1's last button (%.1f) and bar 2's first (%.1f)", what, ring[1], ring[3], one[3], two[1]))
	-- Beside the slab lifts the chat window over bar 4 at 16:9, so bar 1 may pass under it: either axis may part them.
	local x, y, w, h = K.Layout.Rect("chat.main")
	local apart = math.max(x - one[3] / unit, one[1] / unit - (x + w), y - one[4] / unit, one[2] / unit - (y + h))
	assert(apart > 0, string.format("%s: bar 1 (%.1f..%.1f) is clear of the chat window (%.1f..%.1f) at an interface size of %s", what, one[1] / unit, one[3] / unit, x, x + w, tostring(K.Scale.AppliedUserScale())))
	checked = checked + 1
	return one, two
end

for _, screen in ipairs(SCREENS) do
	local env, K, ns = FirstRun(screen)
	if screen.joined then SetSize(env, K, screen.joined) end
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	local what = string.format("%dx%d, Button size %s joined, then Join off", screen[1], screen[2], tostring(screen.joined or "default"))
	assert(K.Store.Module("ActionBars").slabApplied == "detached", what .. ": the bars detach")
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
		local saved = K.Layout.Saved("medallions:" .. key)
		assert(not (saved and saved.anchor), string.format("%s: Join off saves no place for %s, got x %s", what, key, tostring(saved and saved.x)))
	end
	if screen.joined then Apart(K, ns, what) end
	for _, mode in ipairs(MODES) do
		if mode.extra then
			K.Options.Write("ActionBars", "extraBarsLayout", mode.extra)
			env.RunTimers()
			assert(K.Store.Module("ActionBars").extraBarsApplied == mode.extra, mode.label .. ": the preset applies")
		end
		for _, size in ipairs(mode.sizes) do
			SetSize(env, K, size)
			local case = string.format("%dx%d, %s, Button size %d", screen[1], screen[2], mode.label, size)
			local one, two = Apart(K, ns, case)
			if mode.extra == "beside" then
				local four, five = Drawn(ns.bars.bar4), Drawn(ns.bars.bar5)
				assert(four[3] <= one[1] and five[1] >= two[3], string.format("%s: bars 4 and 5 stay outside bars 1 and 2, bar 4 ends at %.1f against bar 1 at %.1f, bar 5 starts at %.1f against bar 2 at %.1f", case, four[3], one[1], five[1], two[3]))
			end
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, screen[1] .. "x" .. screen[2] .. ": " .. tostring(env._errors[1]))
end

print("ok - test-actionbars-medallions-split-crest-gap (" .. checked .. " cases)")
