-- test-actionbars-medallions-rows-wide-bar5.lua: from a stub-client report: with the Medallions Extra bars layout on Two rows on the slab, bar 5 raised on its own to a larger Button size than bar 2's leaves the player frame and its cast bar clear of bar 5's plate, joined and with Join bars 1 and 2 in the slab off, in both cast bar modes; bar 5 lines its crest-side edge up with bar 2's and grows outward, so it also stays off the crest and bar 4; the interface size counts each row where it is drawn, and setting the size back puts bar 5 back where the preset put it.
local Suite = dofile("Tools/regression/suite_env.lua")

-- Centred over bar 2 at 1920x1080, joined, bar 5 at 64 reached across the crest, put the player cast bar 22.40 units and the player frame 1.07 units into its plate,
-- and covered 25.6 units of bar 4's buttons; with Join off the player frame was 3.56 units into it, and at 1366x768 2.67. At 2560x1440 with bar 5 at 55
-- and at 3440x1440 (21:9) with bar 5 at 64 the player frame stayed clear, but bar 5 still covered the crest.
local CASES = {
	{ 1920, 1080, "DPS", { bar5 = 64 }, setBack = true },
	{ 1920, 1080, "DPS", { bar5 = 64 }, slab = false },
	{ 1920, 1080, "Tank", { bar5 = 64 }, onFrame = false },
	{ 1366, 768, "Healer", { bar5 = 64 }, slab = false, onFrame = false },
	{ 2560, 1440, "DPS", { bar5 = 55 } },
	{ 3440, 1440, "DPS", { bar5 = 64 } },
}

-- InRoot(root, region) -> the region's left, bottom, right, top in root units from the root's corner, where K.Layout.Rect measures.
local function InRoot(root, region)
	local unit, s = root:GetEffectiveScale(), region:GetEffectiveScale()
	return { region:GetLeft() * s / unit - root:GetLeft(), region:GetBottom() * s / unit - root:GetBottom(), region:GetRight() * s / unit - root:GetLeft(), region:GetTop() * s / unit - root:GetBottom() }
end

-- Drawn(root, bar) -> left, bottom, right, top of the bar's shown buttons.
local function Drawn(root, bar)
	local out
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local r = InRoot(root, button)
			out = out and { math.min(out[1], r[1]), math.min(out[2], r[2]), math.max(out[3], r[3]), math.max(out[4], r[4]) } or r
		end
	end
	assert(out, bar.def.key .. " shows buttons")
	return out
end

local function Apart(label, what, a, b)
	local across, up = math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[4], b[4]) - math.max(a[2], b[2])
	assert(across <= 0 or up <= 0, string.format("%s: %s overlap by %.2f across and %.2f up", label, what, across, up))
end

local function Casts(env)
	local now = env._time or 0
	env.UnitCastingInfo = function(unit)
		if unit == "player" then return "Frostbolt", "Frostbolt", 135846, now * 1000, now * 1000 + 3000, false, "Cast-1", false, 116 end
		if unit == "target" then return "Shadow Bolt", "Shadow Bolt", 136197, now * 1000, now * 1000 + 3000, false, "Cast-2", false, 686 end
	end
	env.SetTarget(true)
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-1", 116)
	env.FireEvent("UNIT_SPELLCAST_START", "target", "Cast-2", 686)
	env.RunTimers()
end

-- The player's side: the frame, and its cast bar under the frame, or in its own place over the crest with Cast bars on unit frames off.
local function PlayerSide(env, K, root, label, onFrame)
	local uf = env._addons.KstyleUI_UnitFrames
	local out = { { "the player frame", InRoot(root, K.Layout.Element("unitframes.player").frame) } }
	local bar
	if onFrame then
		bar = uf.Frames.Get("player").views[1].castbar.panel
		assert(bar:IsVisible(), label .. ": the player cast bar shows under the player frame while the player casts")
	else
		local own = uf.CastBars.Get("player")
		bar = own and own[1] and own[1].frame
		assert(bar and bar:IsVisible(), label .. ": the player cast bar shows in its own place over the crest while the player casts")
	end
	out[2] = { "the player cast bar", InRoot(root, bar) }
	return out
end

local checked = 0
local function Check(env, K, label, raised, onFrame)
	local ab = env._addons.KstyleUI_ActionBars
	local root = K.Scale.Root()
	-- Buttons snap to whole pixels, so an edge that lines up can land one pixel, plus float error, past the edge it lines up with.
	local pixel = K.Scale.Pixel(1) + 1e-6
	Casts(env)
	local ring = InRoot(root, ab.Slab.hub)
	local positions = K.Setup.Layouts.Positions(K.Store.Module("Layout").preset, "medallions", K.Scale.Aspect())
	local rootWidth = K.Layout.RootSize()
	local drawn = {}
	for _, key in ipairs({ "bar1", "bar2", "bar4", "bar5" }) do drawn[key] = Drawn(root, ab.bars[key]) end
	for _, pair in ipairs({ { "bar4", "bar1" }, { "bar5", "bar2" } }) do
		local upper, lower = drawn[pair[1]], drawn[pair[2]]
		local what = string.format("%s, %s", label, pair[1])
		assert(upper[2] > lower[4], string.format("%s: its buttons (bottom %.1f) stand above %s's (top %.1f)", what, upper[2], pair[2], lower[4]))
		local across, up = math.min(upper[3], ring[3]) - math.max(upper[1], ring[1]), math.min(upper[4], ring[4]) - math.max(upper[2], ring[2])
		assert(across <= 0 or up <= 0, string.format("%s: its buttons stay off the drawn crest ring (%.1f..%.1f against %.1f..%.1f)", what, upper[1], upper[3], ring[1], ring[3]))
		if raised[pair[1]] then
			-- Wider than bar 2, bar 5 keeps its left edge, the crest side, where bar 2's is and grows outward.
			assert(math.abs(upper[1] - lower[1]) <= pixel, string.format("%s: its crest-side edge (%.2f) lines up with %s's (%.2f)", what, upper[1], pair[2], lower[1]))
		end
		-- The automatic interface size fits the places Positions gives, so they must be where the row is drawn.
		local place = positions["actionbars." .. pair[1]]
		local centre = (upper[1] + upper[3]) / 2 - rootWidth / 2
		assert(place.anchor == "BOTTOM" and math.abs(upper[2] - place.y) <= pixel and math.abs(centre - place.x) <= pixel,
			string.format("%s: the size calculation counts it where it is drawn (bottom %.1f, centre %.1f; counted %.1f, %.1f)", what, upper[2], centre, place.y, place.x))
		checked = checked + 1
	end
	Apart(label, "bar 4's and bar 5's buttons", drawn.bar4, drawn.bar5)
	assert(ab.Slab.sides.bar5 and ab.Slab.sides.bar5:IsVisible(), label .. ": bar 5 wears its own plate")
	local plate = InRoot(root, ab.Slab.sides.bar5)
	for _, part in ipairs(PlayerSide(env, K, root, label, onFrame)) do Apart(label, part[1] .. " and bar 5's plate", part[2], plate) end
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
	return drawn
end

local function Open(case)
	local env, K = Suite.New(nil, case[1], case[2], function(e) e.GetTime = function() return e._time or 0 end end, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", case[3]
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	if case.slab == false then K.Options.Write("ActionBars", "slab", false) end
	if case.onFrame == false then K.Options.Write("UnitFrames", "castbarOnFrame", false) end
	env.RunTimers()
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	env.RunTimers()
	return env, K
end

for _, case in ipairs(CASES) do
	local sizes = {}
	for bar, size in pairs(case[4]) do sizes[#sizes + 1] = bar .. " " .. size end
	table.sort(sizes)
	local label = string.format("%dx%d %s%s%s, %s", case[1], case[2], case[3], case.slab == false and ", Join off" or "", case.onFrame == false and ", cast bars over the crest" or "", table.concat(sizes, ", "))
	local env, K = Open(case)
	local bars = K.Store.Module("ActionBars")
	assert(bars.extraBarsApplied == "rows" and K.Setup.Layouts.SlabJoined(bars) == (case.slab ~= false), label .. ": the choices applied")
	local picked = { size = bars.bar5.size, rect = Drawn(K.Scale.Root(), env._addons.KstyleUI_ActionBars.bars.bar5), user = K.Scale.AppliedUserScale() }
	for bar, size in pairs(case[4]) do K.Options.Write("ActionBars", bar .. ".size", size) end
	env.RunTimers()
	Check(env, K, label, case[4], case.onFrame ~= false)
	if case.setBack then
		K.Options.Write("ActionBars", "bar5.size", picked.size)
		env.RunTimers()
		assert(K.Scale.AppliedUserScale() == picked.user, label .. ", set back: the interface size returns to the pick's")
		local now = Drawn(K.Scale.Root(), env._addons.KstyleUI_ActionBars.bars.bar5)
		for i = 1, 4 do assert(math.abs(now[i] - picked.rect[i]) < 0.01, label .. ", set back: bar 5 stands where the preset put it") end
	end
end

print("ok - test-actionbars-medallions-rows-wide-bar5 (" .. #CASES .. " cases, " .. checked .. " rows against the size calculation)")
