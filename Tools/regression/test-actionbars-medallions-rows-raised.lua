-- test-actionbars-medallions-rows-raised.lua: from a stub-client report: with the Medallions Extra bars layout on Two rows on the slab, raising bars 1 and 2 Button size keeps bar 4's shown buttons above bar 1's and bar 5's above bar 2's without overlapping them or the crest, on every screen shape, role layout and Join setting the report tried, also with Join off and bars 1 and 2 at different sizes, where the automatic interface size must count bars 4 and 5 where they are drawn.
local Suite = dofile("Tools/regression/suite_env.lua")

-- 1920x1080 and 3440x1440 are the report's screens; 1280x720 is the smallest 16:9 one and 5120x1440 is 32:9.
local CASES = {
	{ 1920, 1080, "DPS" }, { 1920, 1080, "Tank", slab = false }, { 3440, 1440, "Healer" }, { 3440, 1440, "DPS", slab = false },
	{ 1280, 720, "Healer" }, { 5120, 1440, "Tank" },
}
-- The report put bar 4 about 12 units into bar 1 at 64; at 49 bar 4 sat on bar 1's top with no socket gap between them.
local SIZES = { { 49, 49 }, { 55, 55 }, { 64, 64 } }
-- With Join off each bar keeps its own Button size, so bar 5 must follow bar 2's height, not bar 1's.
local UNEVEN = {
	{ 1920, 1080, "DPS", slab = false, sizes = { { 64, nil }, { nil, 64 }, { 49, 64 } } },
	{ 3440, 1440, "Healer", slab = false, sizes = { { 64, 49 } } },
}

-- InRoot(root, l, b, r, t) -> a rect measured in screen pixels, in root units from the root's corner, where K.Layout.Rect measures.
-- On screens wider than the root, such as 32:9, the root does not start at the screen's left edge.
local function InRoot(root, l, b, r, t)
	local unit, x, y = root:GetEffectiveScale(), root:GetLeft(), root:GetBottom()
	return { l / unit - x, b / unit - y, r / unit - x, t / unit - y }
end

-- Drawn(root, bar) -> left, bottom, right, top of the bar's shown buttons.
local function Drawn(root, bar)
	local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local s = button:GetEffectiveScale()
			l, b = math.min(l, button:GetLeft() * s), math.min(b, button:GetBottom() * s)
			r, t = math.max(r, button:GetRight() * s), math.max(t, button:GetTop() * s)
		end
	end
	assert(l < r, bar.def.key .. " shows buttons")
	return InRoot(root, l, b, r, t)
end

local function Frame(root, region)
	local s = region:GetEffectiveScale()
	return InRoot(root, region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s)
end

-- Gap(a, b) -> how far apart two rects stand: 0 when they touch or overlap, else the larger of the two axis gaps.
local function Gap(a, b)
	return math.max(0, a[1] - b[3], b[1] - a[3], a[2] - b[4], b[2] - a[4])
end

local checked = 0
local function Check(env, K, case, label, sizes)
	local ns = env._addons.KstyleUI_ActionBars
	-- A plate reaches this pad past its buttons, so an upper row further up than this would no longer read as part of the slab.
	local pad = K.Setup.Layouts.MEDALLIONS_SLAB.pad
	local root = K.Scale.Root()
	-- Buttons snap to whole pixels at the interface size these Button sizes leave, so an edge that lines up can land one pixel, plus float error, past the edge it lines up with.
	local pixel = K.Scale.Pixel(1) + 1e-6
	assert(ns.Slab.hub:IsVisible(), label .. ": the crest shows")
	local ring = Frame(root, ns.Slab.hub)
	local cx, cy, cw, ch = K.Layout.Rect("actionbars.crest")
	local positions = K.Setup.Layouts.Positions(case[3], "medallions", K.Scale.Aspect())
	local rootWidth = K.Layout.RootSize()
	for _, pair in ipairs({ { "bar1", "bar4" }, { "bar2", "bar5" } }) do
		local what = string.format("%s, Button size %s/%s: %s over %s", label, tostring(sizes[1] or "as given"), tostring(sizes[2] or "as given"), pair[2], pair[1])
		local lower, upper = Drawn(root, ns.bars[pair[1]]), Drawn(root, ns.bars[pair[2]])
		local gap = upper[2] - lower[4]
		assert(gap > 0, string.format("%s: its buttons (bottom %.1f) stand above the lower bar's (top %.1f)", what, upper[2], lower[4]))
		assert(gap < pad, string.format("%s: it stays on the slab, %.1f units up, less than the plate's %d-unit pad", what, gap, pad))
		assert(upper[1] >= lower[1] - pixel and upper[3] <= lower[3] + pixel, string.format("%s: it stands over the lower bar (%.1f..%.1f within %.1f..%.1f)", what, upper[1], upper[3], lower[1], lower[3]))
		-- With Join off on a 16:9 screen a larger bar 1 grows in place across the crest, so standing over it must not carry bar 4 onto the crest too.
		assert(Gap(upper, ring) > 0, string.format("%s: it stays off the drawn crest ring (%.1f..%.1f against %.1f..%.1f)", what, upper[1], upper[3], ring[1], ring[3]))
		-- The crest's layout box, which the automatic interface size keeps clear, reaches past the drawn ring; where pixel snapping puts bars 1 and 2 one pixel into it, a row lined up with them lands there too.
		local across = math.min(upper[3], cx + cw) - math.max(upper[1], cx)
		assert(across <= pixel or upper[2] >= cy + ch or upper[4] <= cy, string.format("%s: it stays off the crest's layout box (%.2f units across it)", what, across))
		-- The automatic interface size fits the places Positions gives, so they must be where the row is drawn.
		local place = positions["actionbars." .. pair[2]]
		assert(place.anchor == "BOTTOM", what .. ": the size calculation places it by its bottom")
		local centre = (upper[1] + upper[3]) / 2 - rootWidth / 2
		assert(math.abs(upper[2] - place.y) <= pixel and math.abs(centre - place.x) <= pixel, string.format("%s: the size calculation counts it where it is drawn (bottom %.1f, centre %.1f; counted %.1f, %.1f)", what, upper[2], centre, place.y, place.x))
		checked = checked + 1
	end
end

local function Open(case)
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
	local settings = K.Store.Module("ActionBars")
	assert(settings.extraBarsApplied == "rows", label .. ": Two rows on the slab applies")
	return env, K, label, { settings.bar1.size, settings.bar2.size }
end

-- A size left out keeps the bar at the size the HUD gave it.
local function Resize(env, K, sizes, given)
	K.Options.Write("ActionBars", "bar1.size", sizes[1] or given[1])
	K.Options.Write("ActionBars", "bar2.size", sizes[2] or given[2])
	env.RunTimers()
end

for _, case in ipairs(CASES) do
	local env, K, label, given = Open(case)
	for _, sizes in ipairs(SIZES) do
		Resize(env, K, sizes, given)
		Check(env, K, case, label, sizes)
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end
for _, case in ipairs(UNEVEN) do
	local env, K, label, given = Open(case)
	for _, sizes in ipairs(case.sizes) do
		Resize(env, K, sizes, given)
		Check(env, K, case, label, sizes)
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end
print("ok - test-actionbars-medallions-rows-raised (" .. checked .. " pairs, each against the size calculation)")
