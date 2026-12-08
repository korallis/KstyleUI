-- test-settings-effect-unitframes-cast-spell-target.lua: on the target cast bar while the target casts at someone, in every style where the spell target rows show under both HUD styles, with Spell target on: while cast targets and interrupts is on, the who text takes the spell target's own place, so Spell target place, X and Y move it while the Spell target toggle, size and colour hide and change nothing; off, the spell target's own text names the target and the toggle, size, colour, X and Y act. Each row the frame hides changes nothing, a fresh load draws the same, and a write in combat lands once combat ends. test-settings-effect-unitframes-cast-spell-target-saved-off.lua checks the target with Spell target off, -preview.lua the settings preview, -focus.lua the focus, and -others.lua the player, pet and boss.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local results, problems = U.SweepAll(Effect, {
	U.SpellTargetWho("target", true),
	U.SpellTargetOwn({ "target" }, "spell target, cast targets off", { reload = false, shared = function() return { castCaster = false } end }),
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames target spell target settings effect ok")
