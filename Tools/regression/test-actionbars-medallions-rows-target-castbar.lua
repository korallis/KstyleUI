-- test-actionbars-medallions-rows-target-castbar.lua: from a stub-client report: with the Medallions Extra bars layout on Two rows on the slab and Join bars 1 and 2 in the slab off, a bar 2 Button size larger than bar 1's leaves the target cast bar clear above bar 5's plate, whether the preset is picked before or after the size is raised, and after a reload.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

-- The report's screens and sizes: bar 2 at 64 over bar 1 at the default, and over bar 1 at 49, where the preset gives bar 5 bar 1's taller row.
-- slab turns Join bars 1 and 2 in the slab off and rows picks Two rows on the slab; sizes are written in the order listed.
-- A lift read from bar 1 and bar 4 alone puts bar 5's plate 22.40 units into the target cast bar at 1920x1080, 24.00 at 2560x1440, 14.93 at 2560x1080 and 8.89 with bar 1 at 49.
local CASES = {
	{ 1920, 1080, { "slab", "size", "rows" }, { bar2 = 64 }, reload = true },
	{ 1920, 1080, { "slab", "rows", "size" }, { bar2 = 64 } },
	{ 2560, 1440, { "slab", "size", "rows" }, { bar2 = 64 } },
	{ 2560, 1440, { "slab", "rows", "size" }, { bar2 = 64 } },
	{ 1366, 768, { "slab", "size", "rows" }, { bar2 = 64 } },
	{ 2560, 1080, { "slab", "size", "rows" }, { bar2 = 64 } },
	{ 1920, 1080, { "slab", "size", "rows" }, { bar1 = 49, bar2 = 64 } },
}

local function Steps(K, sizes)
	return {
		slab = function() K.Options.Write("ActionBars", "slab", false) end,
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
	local run = Steps(K, sizes)
	for _, step in ipairs(steps) do
		run[step]()
		env.RunTimers()
	end
	return env, K
end

-- Rect(unit, region) -> left, bottom, right, top in root units.
local function Rect(unit, region)
	local s = region:GetEffectiveScale() / unit
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function TargetCast(env)
	local now = env._time or 0
	env.UnitCastingInfo = function(unit)
		if unit == "target" then return "Shadow Bolt", "Shadow Bolt", 136197, now * 1000, now * 1000 + 3000, false, "Cast-1", false, 686 end
	end
	env.SetTarget(true)
	env.FireEvent("UNIT_SPELLCAST_START", "target", "Cast-1", 686)
	env.RunTimers()
	local panel = env._addons.KstyleUI_UnitFrames.Frames.Get("target").views[1].castbar.panel
	assert(panel:IsVisible(), "the target cast bar shows while the target casts")
	return panel
end

local function Check(env, K, label)
	local unit = K.Scale.Root():GetEffectiveScale()
	local cast = Rect(unit, TargetCast(env))
	local ab = env._addons.KstyleUI_ActionBars
	assert(ab.bars.bar5.holder:IsVisible() and ab.Slab.sides.bar5 and ab.Slab.sides.bar5:IsVisible(), label .. ": with Join off, bar 5 shows on its own plate")
	local plate = Rect(unit, ab.Slab.sides.bar5)
	assert(math.min(cast[3], plate[3]) > math.max(cast[1], plate[1]), string.format("%s: the target cast bar (%.1f..%.1f) stands over bar 5's plate (%.1f..%.1f)", label, cast[1], cast[3], plate[1], plate[3]))
	assert(cast[2] > plate[4], string.format("%s: the target cast bar's bottom (%.2f) stays above the top of bar 5's plate (%.2f), %.2f units into it", label, cast[2], plate[4], plate[4] - cast[2]))
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

for _, case in ipairs(CASES) do
	local sizes = {}
	for bar, size in pairs(case[4]) do sizes[#sizes + 1] = bar .. " " .. size end
	table.sort(sizes)
	local label = string.format("%dx%d %s, %s", case[1], case[2], table.concat(case[3], ", "), table.concat(sizes, ", "))
	local env, K = Boot(case[1], case[2], case[3], case[4])
	local bars = K.Store.Module("ActionBars")
	assert(bars.extraBarsApplied == "rows" and not K.Setup.Layouts.SlabJoined(bars) and bars.bar2.size == case[4].bar2, label .. ": the choices applied")
	Check(env, K, label)
	if case.reload then
		env.FireEvent("PLAYER_LOGOUT")
		local reloaded, kit = Suite.New(CoreEnv.DeepCopy(env.KstyleUIDB), case[1], case[2], Clock)
		reloaded.FireEvent("PLAYER_ENTERING_WORLD", false, true)
		reloaded.RunTimers()
		Check(reloaded, kit, label .. ", after a reload")
	end
end

print("ok - test-actionbars-medallions-rows-target-castbar (" .. #CASES .. " cases, one reload)")
