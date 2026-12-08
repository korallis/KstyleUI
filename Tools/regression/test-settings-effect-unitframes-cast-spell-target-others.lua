-- test-settings-effect-unitframes-cast-spell-target-others.lua: on the player, pet and boss cast bars, which never read casts by their caster, the spell target's own text names the target while the unit casts at someone, and the Spell target toggle, size, colour, X and Y change it, live, in every style where the rows show under both HUD styles; each row the frame hides changes nothing, a fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local results, problems = U.SweepAll(Effect, { U.SpellTargetOwn({ "player", "pet", "boss" }, "spell target") })
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames player, pet and boss spell target settings effect ok")
