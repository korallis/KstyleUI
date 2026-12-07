-- KstyleUI_UnitFrames.lua: the unit frames' combat paths, with their time budgets in microseconds per call, for test-perf.lua.
local Perf = ...
local U = dofile("Tools/regression/unitframes_env.lua")

local WOLF = {
	name = "Wolf", level = 12, health = 50, healthMax = 200, power = 10, powerMax = 100,
	powerType = 1, powerToken = "RAGE", reaction = 2, canAttack = true,
}

local function Target()
	local env = U.New()
	U.SetUnit(env, "target", WOLF)
	env.SetTarget(true)
	return env
end

return {
	{
		name = "UnitFrames UNIT_TARGETABLE_CHANGED for a non-boss unit",
		budget = 10,
		setup = function()
			local env = Target()
			return env, Perf.Event(env, "UNIT_TARGETABLE_CHANGED", "raid7")
		end,
	},
	{
		name = "UnitFrames UNIT_HEALTH",
		budget = 50,
		setup = function()
			local env = Target()
			return env, Perf.Event(env, "UNIT_HEALTH", "target")
		end,
	},
	{
		name = "UnitFrames UNIT_HEALTH on the player: loss band, hit flash, spark and low-health curve",
		budget = 60,
		setup = function()
			local env = Target()
			return env, Perf.Event(env, "UNIT_HEALTH", "player")
		end,
	},
	{
		name = "UnitFrames UNIT_POWER_UPDATE",
		budget = 25,
		setup = function()
			local env = Target()
			return env, Perf.Event(env, "UNIT_POWER_UPDATE", "player", "MANA")
		end,
	},
	{
		name = "UnitFrames UNIT_FLAGS",
		budget = 95,
		setup = function()
			local env = Target()
			return env, Perf.Event(env, "UNIT_FLAGS", "target")
		end,
	},
	{
		name = "UnitFrames UNIT_THREAT_LIST_UPDATE",
		budget = 15,
		setup = function()
			local env = Target()
			env._units.target.threatOn = 3
			env.FireEvent("UNIT_THREAT_LIST_UPDATE", "target")
			return env, Perf.Event(env, "UNIT_THREAT_LIST_UPDATE", "target")
		end,
	},
	{
		name = "UnitFrames UNIT_THREAT_LIST_UPDATE for another unit",
		budget = 10,
		setup = function()
			local env = Target()
			return env, Perf.Event(env, "UNIT_THREAT_LIST_UPDATE", "nameplate7")
		end,
	},
	{
		name = "UnitFrames UNIT_SPELLCAST_START",
		budget = 80,
		setup = function()
			local env = Target()
			env._units.player.cast = { name = "Frostbolt", texture = 135846, start = 1000, finish = 3500, spellID = 116 }
			return env, Perf.Event(env, "UNIT_SPELLCAST_START", "player", "Cast-1", 116)
		end,
	},
	{
		-- Each cast shows the cast bar again after the last one hid, and the bar re-anchors what it laid out while hidden.
		name = "UnitFrames UNIT_SPELLCAST_START showing the player's hidden cast bar",
		budget = 1200,
		calls = 50,
		setup = function()
			local env, _, ns = U.New()
			U.SetUnit(env, "target", WOLF)
			env.SetTarget(true)
			env._units.player.cast = { name = "Frostbolt", texture = 135846, start = 10000, finish = 12500, spellID = 116, barID = 1 }
			local bars = {}
			for _, list in ipairs({ ns.CastBars.Get("player") or {}, ns.CastBars.Inline("player") or {} }) do
				for _, cb in ipairs(list) do
					bars[#bars + 1] = cb.frame
				end
			end
			return env, function()
				for i = 1, #bars do
					bars[i]:Hide()
				end
				env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-1", 116, 1)
			end
		end,
	},
	{
		name = "UnitFrames target change at Full, rank changes",
		budget = 1365,
		calls = 50,
		setup = function()
			local env = Target()
			local elite = env._units.target
			elite.classification = "elite"
			local normal = { name = "Kobold Laborer", level = 11, health = 80, healthMax = 160, reaction = 2, canAttack = true, classification = "normal" }
			env.FireEvent("PLAYER_TARGET_CHANGED")
			env.RunTimers()
			local changed, flip = Perf.Event(env, "PLAYER_TARGET_CHANGED"), false
			return env, function()
				flip = not flip
				env._units.target = flip and normal or elite
				changed()
				env.RunTimers()
			end
		end,
	},
	{
		name = "UnitFrames Medallions cast flash",
		budget = 200,
		setup = function()
			local env, _, ns = U.New()
			env.RunTimers()
			local cb = ns.CastBars.NewBar(env.UIParent, "player", false)
			cb.frame:SetSize(240, 20)
			cb.bar:SetSize(220, 12)
			cb.frame:Show()
			assert(ns.CastEffects.Flash(cb, "giltLit", 0.6) and cb.medStreak, "the fixture runs the Medallions flash")
			return env, function()
				ns.CastEffects.Flash(cb, "giltLit", 0.6)
			end
		end,
	},
}
