-- test-actionbars-medallions-rows-castbar.lua: from a stub-client report: picking the Medallions Extra bars layout Two rows on the slab after raising bars 1 and 2 Button size leaves the player cast bar clear above the plate around bar 4, as it is when the size is raised after the pick, joined, with Join off before or after the size change, and after a reload, without costing interface size or moving what bar 4 does not reach.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

-- The report's three screens and its Button size. slab turns Join bars 1 and 2 in the slab off; rows picks Two rows on the slab.
-- A lift by bar 1's height alone puts the plate 6.2 to 7.5 units into the cast bar in the size-first orders joined, 5.3 to 8.0 with Join off after the size and 21.3 to 24.0 with Join off first.
-- focus names the two cases whose focus frame places are compared below.
local CASES = {
	{ 1920, 1080, { "size", "rows" }, reload = true, focus = "after" },
	{ 2560, 1440, { "size", "rows" } },
	{ 1366, 768, { "size", "rows", "slab" } },
	{ 2560, 1440, { "size", "slab", "rows" } },
	{ 1920, 1080, { "slab", "size", "rows" } },
	{ 1920, 1080, { "rows", "size" }, focus = "first" },
}
local SIZE = 64

local STEPS = {
	slab = function(K) K.Options.Write("ActionBars", "slab", false) end,
	rows = function(K) K.Options.Write("ActionBars", "extraBarsLayout", "rows") end,
	size = function(K, size)
		K.Options.Write("ActionBars", "bar1.size", size)
		K.Options.Write("ActionBars", "bar2.size", size)
	end,
}

-- Boot(w, h, steps, size) -> env, K and whether bars 1 and 2 are still joined, after the first-run Medallions DPS choice and the steps in order.
local function Boot(w, h, steps, size)
	local env, K = Suite.New(nil, w, h, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	local joined = true
	for _, step in ipairs(steps) do
		STEPS[step](K, size)
		env.RunTimers()
		joined = joined and step ~= "slab"
	end
	return env, K, joined
end

-- Rect(unit, region) -> left, bottom, right, top in root units.
local function Rect(unit, region)
	local s = region:GetEffectiveScale() / unit
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Buttons(unit, bar)
	local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local rect = Rect(unit, button)
			l, b, r, t = math.min(l, rect[1]), math.min(b, rect[2]), math.max(r, rect[3]), math.max(t, rect[4])
		end
	end
	assert(l < r, bar.def.key .. " shows buttons")
	return { l, b, r, t }
end

-- Bar 4 wears its own plate when it stands apart from bar 1; when its row lines up with the joined slab's, the slab joins it and grows its plate around it, and bar 4 has no plate of its own.
local function Plate(unit, ns, label)
	assert(ns.bars.bar4.holder:IsVisible(), label .. ": bar 4 shows")
	local own = ns.Slab.sides.bar4
	if own and own:IsVisible() then return Rect(unit, own), "its own plate" end
	assert(ns.Slab.joined and ns.Slab.joined.bar4 and ns.Slab.frame:IsVisible(), label .. ": bar 4 is drawn on its own plate or joined to the slab's")
	local slab, buttons = Rect(unit, ns.Slab.frame), Buttons(unit, ns.bars.bar4)
	assert(slab[1] <= buttons[1] and slab[3] >= buttons[3] and slab[4] >= buttons[4], label .. ": the joined slab's plate holds bar 4")
	return slab, "the joined slab's plate"
end

local function Cast(env, K)
	local now = env._time or 0
	env.UnitCastingInfo = function(unit)
		if unit == "player" then return "Frostbolt", "Frostbolt", 135846, now * 1000, now * 1000 + 3000, false, "Cast-1", false, 116 end
	end
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-1", 116)
	env.RunTimers()
	local panel = env._addons.KstyleUI_UnitFrames.Frames.Get("player").views[1].castbar.panel
	assert(panel:IsVisible(), "the player cast bar shows while casting")
	return panel
end

local function Check(env, K, label)
	local unit = K.Scale.Root():GetEffectiveScale()
	local cast = Rect(unit, Cast(env, K))
	local plate, which = Plate(unit, env._addons.KstyleUI_ActionBars, label)
	assert(math.min(cast[3], plate[3]) > math.max(cast[1], plate[1]), string.format("%s: the cast bar (%.1f..%.1f) stands over %s (%.1f..%.1f)", label, cast[1], cast[3], which, plate[1], plate[3]))
	assert(cast[2] > plate[4], string.format("%s: the player cast bar's bottom (%.2f) stays above the top of %s around bar 4 (%.2f), %.2f units into it", label, cast[2], which, plate[4], plate[4] - cast[2]))
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

local focus = {}
for _, case in ipairs(CASES) do
	local label = string.format("%dx%d %s", case[1], case[2], table.concat(case[3], ", "))
	local env, K, joined = Boot(case[1], case[2], case[3], SIZE)
	local bars = K.Store.Module("ActionBars")
	assert(bars.extraBarsApplied == "rows" and K.Setup.Layouts.SlabJoined(bars) == joined, label .. ": the choices applied")
	Check(env, K, label)
	if case.focus then focus[case.focus] = { K.Layout.Rect("unitframes.focus") } end
	if case.reload then
		env.FireEvent("PLAYER_LOGOUT")
		local reloaded, kit = Suite.New(CoreEnv.DeepCopy(env.KstyleUIDB), case[1], case[2])
		reloaded.FireEvent("PLAYER_ENTERING_WORLD", false, true)
		reloaded.RunTimers()
		Check(reloaded, kit, label .. ", after a reload")
	end
end
-- Only what stands over bar 4 lifts past bar 1's height: the focus frames sit far above it, and lifting them too put the focus frame 1.45 units into the raid frames at 1366x768 under the Healer layout.
assert(#focus.first == 4 and table.concat(focus.after, " ") == table.concat(focus.first, " "), string.format("picking Two rows on the slab after Button size 64 leaves the focus frame where picking it first does (%s; picked first %s)", table.concat(focus.after, " "), table.concat(focus.first, " ")))

-- Lifting combat text over the taller bar 4 as well puts it one pixel into the boss frames at Button size 49 on 1920x1080 and takes the interface size from 93.75% to 87.5% when picked after the size.
-- At Button size 40 joined, bar 4's row is shorter than bar 1's usual one; a lift that followed it down took 4.3 units off a cast bar gap that already cleared it.
local scales, players = {}, {}
for i, steps in ipairs({ { "rows", "size" }, { "size", "rows" } }) do
	local env, K = Boot(1920, 1080, steps, 49)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
	scales[i] = K.Scale.AppliedUserScale()
	env, K = Boot(1920, 1080, steps, 40)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
	players[i] = table.concat({ K.Layout.Rect("unitframes.player") }, " ")
end
assert(scales[2] == scales[1], string.format("picking Two rows on the slab after Button size 49 keeps the interface size of picking it first (%.4f, picked first %.4f)", scales[2], scales[1]))
assert(players[1] ~= "" and players[2] == players[1], string.format("picking Two rows on the slab after Button size 40 leaves the player frame where picking it first does (%s; picked first %s)", players[2], players[1]))

print("ok - test-actionbars-medallions-rows-castbar (" .. #CASES .. " orders, one reload, the focus frame, one interface size, one short upper row)")
