-- test-settings-effect-unitframes-slab-level.lua: on the Medallions slab with no medal (target of target and focus target), the Level row shows the unit's level after its name without a Lua error, and the level text's size and X and Y rows then move what a player sees, live; a fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KINDS = { "targettarget", "focustarget" }
local UNIT = { name = "Archmage Arugal of Shadowfang Keep", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true }

local function Slab(_, context)
	return context.hud == "medallions" and context.form == "slab"
end

local function Family(label, keys, own)
	return {
		label = label, keys = keys, when = Slab,
		control = function(kind) return kind .. ".nameCaps" end,
		own = function() return own end,
		show = function(kind) return U.EffectShow(kind, UNIT) end,
	}
end

local results, problems = U.SweepAll(Effect, {
	{ KINDS, Family("level", function(kind) return { kind .. ".level" } end, {}) },
	{ KINDS, Family("level text", function(kind)
		return { kind .. ".fonts.level.size", kind .. ".fonts.level.x", kind .. ".fonts.level.y" }
	end, { level = true }) },
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames slab level settings effect ok")
