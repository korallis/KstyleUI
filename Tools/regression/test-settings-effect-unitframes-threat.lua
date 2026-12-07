-- test-settings-effect-unitframes-threat.lua: on a Medallions slab, the target's and focus's Threat percent place row (slabThreatPercentPosition) moves the threat percentage a player sees while the game shares their threat on the unit, live; a fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local UNIT = { name = "Ogre Mage", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true }
local results, problems = U.Sweep(Effect, { "target", "focus" }, {
	label = "threat percent",
	keys = function(kind) return { kind .. ".slabThreatPercentPosition" } end,
	control = function(kind) return kind .. ".threatPercentColor" end,
	own = function() return { threatPercent = true } end,
	when = function(_, context) return context.form == "slab" end,
	show = function(kind)
		local show = U.EffectShow(kind, UNIT)
		return function(env)
			env.UnitDetailedThreatSituation = function() return false, 2, 64, 80, 100 end
			show(env)
			env.FireEvent("UNIT_THREAT_LIST_UPDATE", kind)
		end
	end,
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames threat percent settings effect ok")
