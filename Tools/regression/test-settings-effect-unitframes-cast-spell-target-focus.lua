-- test-settings-effect-unitframes-cast-spell-target-focus.lua: on the focus cast bar with Spell target on, the spell target rows as test-settings-effect-unitframes-cast-spell-target.lua checks them on the target: while cast targets and interrupts is on, place, X and Y move the who text while the toggle, size and colour hide and change nothing; off, the toggle, size, colour, X and Y act on the spell target's own text. test-settings-effect-unitframes-cast-spell-target-focus-saved-off.lua checks the focus with Spell target off, and -focus-preview.lua its settings preview.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local results, problems = U.SweepAll(Effect, {
	U.SpellTargetWho("focus", true),
	U.SpellTargetOwn({ "focus" }, "spell target, cast targets off", { reload = false, shared = function() return { castCaster = false } end }),
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames focus spell target settings effect ok")
