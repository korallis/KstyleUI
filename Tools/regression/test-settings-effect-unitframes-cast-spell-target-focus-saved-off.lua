-- test-settings-effect-unitframes-cast-spell-target-focus-saved-off.lua: on the focus cast bar with Spell target saved off, and in the settings window's live preview of the focus, the spell target rows as test-settings-effect-unitframes-cast-spell-target-saved-off.lua checks them on the target.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local results, problems = U.SweepAll(Effect, { U.SpellTargetWho("focus", false) })
for _, text in ipairs(U.PreviewSpellTarget(Effect, "focus")) do problems[#problems + 1] = text end
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames focus spell target saved off settings effect ok")
