-- test-actionbars-medallions-rows-raised.lua: from a stub-client report: with the Medallions Extra bars layout on Two rows on the slab, raising bars 1 and 2 Button size keeps bar 4 above bar 1 and bar 5 above bar 2 without overlapping them, on every screen shape, role layout and Join setting the report tried.
local Suite = dofile("Tools/regression/suite_env.lua")

-- 1920x1080 and 3440x1440 are the report's screens; 1280x720 is the smallest 16:9 one and 5120x1440 is 32:9.
local CASES = {
	{ 1920, 1080, "DPS" }, { 1920, 1080, "Tank", slab = false }, { 3440, 1440, "Healer" }, { 3440, 1440, "DPS", slab = false },
	{ 1280, 720, "Healer" }, { 5120, 1440, "Tank" },
}
-- The report put bar 4 about 12 units into bar 1 at 64; at 49 bar 4 sat on bar 1's top with no socket gap between them.
local SIZES = { 49, 55, 64 }

local function Box(K, key)
	local x, y, w, h = K.Layout.Rect(key)
	assert(x, key .. " is placed")
	return x, y, x + w, y + h
end

local checked = 0
for _, case in ipairs(CASES) do
	local env, K = Suite.New(nil, case[1], case[2], nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", case[3]
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	local label = string.format("%dx%d %s%s", case[1], case[2], case[3], case.slab == false and ", Join off" or "")
	if case.slab == false then
		K.Options.Write("ActionBars", "slab", false)
		env.RunTimers()
		assert(K.Store.Module("ActionBars").slabApplied == "detached", label .. ": the bars detach")
	end
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	env.RunTimers()
	assert(K.Store.Module("ActionBars").extraBarsApplied == "rows", label .. ": Two rows on the slab applies")
	-- A plate reaches this pad past its buttons, so an upper row further up than this would no longer read as part of the slab.
	local pad = K.Setup.Layouts.MEDALLIONS_SLAB.pad
	for _, size in ipairs(SIZES) do
		K.Options.Write("ActionBars", "bar1.size", size)
		K.Options.Write("ActionBars", "bar2.size", size)
		env.RunTimers()
		-- Rects snap to whole pixels at the interface size this Button size leaves, so an edge that lines up can land one pixel, plus float error, past the edge it lines up with.
		local pixel = K.Scale.Pixel(1) + 1e-6
		for _, pair in ipairs({ { "actionbars.bar1", "actionbars.bar4" }, { "actionbars.bar2", "actionbars.bar5" } }) do
			local what = string.format("%s, Button size %d: %s over %s", label, size, pair[2], pair[1])
			local l1, _, r1, t1 = Box(K, pair[1])
			local l2, b2, r2, t2 = Box(K, pair[2])
			assert(b2 - t1 > 0, string.format("%s: its bottom (%.1f) stands above the lower bar's top (%.1f)", what, b2, t1))
			assert(b2 - t1 < pad, string.format("%s: it stays on the slab, %.1f units up, less than the plate's %d-unit pad", what, b2 - t1, pad))
			assert(l2 >= l1 - pixel and r2 <= r1 + pixel, string.format("%s: it stands over the lower bar (%.1f..%.1f within %.1f..%.1f)", what, l2, r2, l1, r1))
			-- With Join off on a 16:9 screen a larger bar 1 grows in place across the crest, so standing over it must not carry bar 4 onto the crest too.
			local cl, cb, cr, ct = Box(K, "actionbars.crest")
			local across = math.min(r2, cr) - math.max(l2, cl)
			assert(across <= pixel or b2 >= ct or t2 <= cb, string.format("%s: it stays off the crest (%.1f units across it)", what, across))
			checked = checked + 1
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end
print("ok - test-actionbars-medallions-rows-raised (" .. checked .. " pairs)")
