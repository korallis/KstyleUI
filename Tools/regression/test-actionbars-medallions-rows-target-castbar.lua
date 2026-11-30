-- test-actionbars-medallions-rows-target-castbar.lua: from a stub-client report: with the Medallions Extra bars layout on Two rows on the slab and Join bars 1 and 2 in the slab off, a bar 2 Button size larger than bar 1's leaves the target cast bar clear above bar 5's plate, whether the preset is picked before or after the size is raised, and after a reload; with Cast bars on unit frames off the lifted target frame stays clear of bar 5's plate and of the cast bars over the crest, and the lift costs no step of interface size.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

-- The report's screens and sizes: bar 2 at 64 over bar 1 at the default, and over bar 1 at 49, where the preset gives bar 5 bar 1's taller row.
-- slab turns Join bars 1 and 2 in the slab off, onframe turns Cast bars on unit frames off and rows picks Two rows on the slab; sizes are written in the order listed.
-- A lift read from bar 1 and bar 4 alone puts bar 5's plate 22.40 units into the target cast bar at 1920x1080, 24.00 at 2560x1440, 14.93 at 2560x1080 and 8.89 with bar 1 at 49,
-- and with the cast bars over the crest it leaves the target frame 1.07 units into bar 5's plate at 1920x1080.
-- Lifting the target frame without those cast bars put it into them, and at 3440x1440 with bar 2 at 49 the interface size check then shrank the interface a step.
local CASES = {
	{ 1920, 1080, { "slab", "size", "rows" }, { bar2 = 64 }, reload = true },
	{ 1920, 1080, { "slab", "rows", "size" }, { bar2 = 64 } },
	{ 2560, 1440, { "slab", "size", "rows" }, { bar2 = 64 } },
	{ 2560, 1440, { "slab", "rows", "size" }, { bar2 = 64 } },
	{ 1366, 768, { "slab", "size", "rows" }, { bar2 = 64 } },
	{ 2560, 1080, { "slab", "size", "rows" }, { bar2 = 64 } },
	{ 1920, 1080, { "slab", "size", "rows" }, { bar1 = 49, bar2 = 64 } },
	{ 1920, 1080, { "slab", "onframe", "size", "rows" }, { bar2 = 64 }, centred = true },
	{ 3440, 1440, { "slab", "size", "rows" }, { bar2 = 49 }, keepsSize = true },
}

local function Steps(K, sizes)
	return {
		slab = function() K.Options.Write("ActionBars", "slab", false) end,
		onframe = function() K.Options.Write("UnitFrames", "castbarOnFrame", false) end,
		rows = function() K.Options.Write("ActionBars", "extraBarsLayout", "rows") end,
		size = function()
			for _, bar in ipairs({ "bar1", "bar2" }) do
				if sizes[bar] then K.Options.Write("ActionBars", bar .. ".size", sizes[bar]) end
			end
		end,
	}
end

-- The suite stub has no GetTime, and the target frame reads it when a target appears.
local function Clock(env)
	env.GetTime = function() return env._time or 0 end
end

local function Boot(w, h, steps, sizes)
	local env, K = Suite.New(nil, w, h, Clock, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	local run, before = Steps(K, sizes)
	for _, step in ipairs(steps) do
		if step == "rows" then before = K.Scale.AppliedUserScale() end
		run[step]()
		env.RunTimers()
	end
	return env, K, before
end

-- Rect(unit, region) -> left, bottom, right, top in root units.
local function Rect(unit, region)
	local s = region:GetEffectiveScale() / unit
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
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

local function Above(label, what, low, high)
	assert(math.min(low[3], high[3]) > math.max(low[1], high[1]), string.format("%s: %s (%.1f..%.1f) stands over (%.1f..%.1f)", label, what, high[1], high[3], low[1], low[3]))
	assert(high[2] > low[4], string.format("%s: %s's bottom (%.2f) stays above %.2f, %.2f units into it", label, what, high[2], low[4], low[4] - high[2]))
end

local function Check(env, K, label, centred)
	local unit = K.Scale.Root():GetEffectiveScale()
	Casts(env)
	local ab, uf = env._addons.KstyleUI_ActionBars, env._addons.KstyleUI_UnitFrames
	assert(ab.bars.bar5.holder:IsVisible() and ab.Slab.sides.bar5 and ab.Slab.sides.bar5:IsVisible(), label .. ": with Join off, bar 5 shows on its own plate")
	local plate = Rect(unit, ab.Slab.sides.bar5)
	if centred then
		local target = Rect(unit, K.Layout.Element("unitframes.target").frame)
		Above(label, "the target frame", plate, target)
		for _, who in ipairs({ "player", "target" }) do
			local bar = uf.CastBars.Get(who)[1].frame
			assert(bar:IsVisible(), string.format("%s: the %s cast bar shows over the crest while casting", label, who))
			Above(label, "the " .. who .. " cast bar over the crest", target, Rect(unit, bar))
		end
	else
		local panel = uf.Frames.Get("target").views[1].castbar.panel
		assert(panel:IsVisible(), label .. ": the target cast bar shows under the target frame while the target casts")
		Above(label, "the target cast bar", plate, Rect(unit, panel))
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

for _, case in ipairs(CASES) do
	local sizes = {}
	for bar, size in pairs(case[4]) do sizes[#sizes + 1] = bar .. " " .. size end
	table.sort(sizes)
	local label = string.format("%dx%d %s, %s", case[1], case[2], table.concat(case[3], ", "), table.concat(sizes, ", "))
	local env, K, before = Boot(case[1], case[2], case[3], case[4])
	local bars = K.Store.Module("ActionBars")
	assert(bars.extraBarsApplied == "rows" and not K.Setup.Layouts.SlabJoined(bars) and bars.bar2.size == case[4].bar2, label .. ": the choices applied")
	assert(not case.centred or K.Store.Module("UnitFrames").castbarOnFrame == false, label .. ": cast bars stand over the crest")
	if case.keepsSize then
		assert(K.Scale.AppliedUserScale() == before, string.format("%s: picking Two rows on the slab keeps the interface size %.4f, not %.4f", label, before, K.Scale.AppliedUserScale()))
	end
	Check(env, K, label, case.centred)
	if case.reload then
		env.FireEvent("PLAYER_LOGOUT")
		local reloaded, kit = Suite.New(CoreEnv.DeepCopy(env.KstyleUIDB), case[1], case[2], Clock)
		reloaded.FireEvent("PLAYER_ENTERING_WORLD", false, true)
		reloaded.RunTimers()
		Check(reloaded, kit, label .. ", after a reload", case.centred)
	end
end

print("ok - test-actionbars-medallions-rows-target-castbar (" .. #CASES .. " cases, one reload)")
