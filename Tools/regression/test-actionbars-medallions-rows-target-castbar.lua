-- test-actionbars-medallions-rows-target-castbar.lua: from a stub-client report: with the Medallions Extra bars layout on Two rows on the slab and Join bars 1 and 2 in the slab off, a bar 2 Button size larger than bar 1's leaves the target cast bar clear above bar 5's plate, whether the preset is picked before or after the size is raised, and after a reload; with Cast bars on unit frames off the lifted target frame stays clear of bar 5's plate and of the cast bars over the crest; in both cast bar modes the target frame and the cast bars over the crest stay clear of the shown essential and utility cooldown rows; and the lift costs no step of interface size.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Cooldowns = dofile("Tools/regression/cooldowns_env.lua")

-- The report's screens and sizes: bar 2 at 64 over bar 1 at the default, and over bar 1 at 49, where the preset gives bar 5 bar 1's taller row.
-- Bars 2 and 5 at 64 over bar 1 at its smallest size, 16, lift the target frame furthest past bar 1's side; bar 5 is raised after the preset, which overwrites an earlier bar 5 size.
-- A lift read from bar 1 and bar 4 alone puts bar 5's plate 22.40 units into the target cast bar at 1920x1080, 24.00 at 2560x1440, 14.93 at 2560x1080 and 8.89 with bar 1 at 49,
-- and with the cast bars over the crest it leaves the target frame 1.07 units into bar 5's plate at 1920x1080.
-- Lifting the target frame without those cast bars put it into them, and at 3440x1440 with bar 2 at 49 the interface size check then shrank the interface a step.
-- Leaving the cooldown rows on the bar 1 and bar 4 lift puts the cast bars over the crest 22.40 units into the essential row at 1920x1080 with bar 2 at 64,
-- and leaving them there only while the cast bars hang under the frames puts the target frame 16.00 units into it with bar 1 at 16 and bars 2 and 5 at 64.
local CASES = {
	{ 1920, 1080, { "joinOff", "setSizes", "pickTwoRows" }, { bar2 = 64 }, reload = true },
	{ 1920, 1080, { "joinOff", "pickTwoRows", "setSizes" }, { bar2 = 64 } },
	{ 2560, 1440, { "joinOff", "setSizes", "pickTwoRows" }, { bar2 = 64 } },
	{ 2560, 1440, { "joinOff", "pickTwoRows", "setSizes" }, { bar2 = 64 } },
	{ 1366, 768, { "joinOff", "setSizes", "pickTwoRows" }, { bar2 = 64 } },
	{ 2560, 1080, { "joinOff", "setSizes", "pickTwoRows" }, { bar2 = 64 } },
	{ 1920, 1080, { "joinOff", "setSizes", "pickTwoRows" }, { bar1 = 49, bar2 = 64 } },
	{ 1920, 1080, { "joinOff", "castBarsOffFrames", "setSizes", "pickTwoRows" }, { bar2 = 64 }, centred = true },
	{ 3440, 1440, { "joinOff", "setSizes", "pickTwoRows" }, { bar2 = 49 }, keepsSize = true },
	{ 1920, 1080, { "joinOff", "pickTwoRows", "setSizes" }, { bar1 = 16, bar2 = 64, bar5 = 64 } },
}

local function Steps(K, sizes)
	return {
		joinOff = function() K.Options.Write("ActionBars", "slab", false) end,
		castBarsOffFrames = function() K.Options.Write("UnitFrames", "castbarOnFrame", false) end,
		pickTwoRows = function() K.Options.Write("ActionBars", "extraBarsLayout", "rows") end,
		setSizes = function()
			for _, bar in ipairs({ "bar1", "bar2", "bar5" }) do
				if sizes[bar] then K.Options.Write("ActionBars", bar .. ".size", sizes[bar]) end
			end
		end,
	}
end

-- The suite stub has no GetTime, which the target frame reads when a target appears, and no Cooldown Manager for the cooldown rows to mirror.
local function Game(env)
	env.GetTime = function() return env._time or 0 end
	Cooldowns.Install(env)
	Cooldowns.Viewers(env)
end

local function Boot(w, h, steps, sizes)
	local env, K = Suite.New(nil, w, h, Game, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	local run, before = Steps(K, sizes)
	for _, step in ipairs(steps) do
		if step == "pickTwoRows" then before = K.Scale.AppliedUserScale() end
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

local function Row(unit, cooldowns, group)
	local row = cooldowns.Mirror.Row(group)
	row:SetCount(12)
	local around = Rect(unit, row.icons[1])
	for i = 2, 12 do
		local icon = Rect(unit, row.icons[i])
		around = { math.min(around[1], icon[1]), math.min(around[2], icon[2]), math.max(around[3], icon[3]), math.max(around[4], icon[4]) }
	end
	return around
end

local function Apart(label, what, a, b)
	local across, up = math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[4], b[4]) - math.max(a[2], b[2])
	assert(across <= 0 or up <= 0, string.format("%s: %s overlap by %.2f by %.2f units", label, what, across, up))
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
	local target = Rect(unit, K.Layout.Element("unitframes.target").frame)
	local rows = {}
	for _, group in ipairs({ "essential", "utility" }) do
		rows[group] = Row(unit, env._addons.KstyleUI_Cooldowns, group)
		Apart(label, "the target frame and the " .. group .. " cooldown row", target, rows[group])
	end
	if centred then
		Above(label, "the target frame", plate, target)
		for _, who in ipairs({ "player", "target" }) do
			local bar = uf.CastBars.Get(who)[1].frame
			assert(bar:IsVisible(), string.format("%s: the %s cast bar shows over the crest while casting", label, who))
			Above(label, "the " .. who .. " cast bar over the crest", target, Rect(unit, bar))
			for _, group in ipairs({ "essential", "utility" }) do Above(label, "the " .. group .. " cooldown row", Rect(unit, bar), rows[group]) end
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
		local reloaded, kit = Suite.New(CoreEnv.DeepCopy(env.KstyleUIDB), case[1], case[2], Game)
		reloaded.FireEvent("PLAYER_ENTERING_WORLD", false, true)
		reloaded.RunTimers()
		Check(reloaded, kit, label .. ", after a reload", case.centred)
	end
end

print("ok - test-actionbars-medallions-rows-target-castbar (" .. #CASES .. " cases, one reload)")
