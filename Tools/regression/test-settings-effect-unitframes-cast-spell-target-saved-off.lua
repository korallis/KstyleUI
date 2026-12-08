-- test-settings-effect-unitframes-cast-spell-target-saved-off.lua: on the target cast bar with Spell target saved off, while cast targets and interrupts is on, Spell target place, X and Y still move the who text in every style where they show under both HUD styles, while the hidden Spell target toggle, size and colour change nothing; in the settings window's live preview the toggle, size and colour hide and change nothing while cast targets and interrupts is on, and show and change the sample cast while it is off. test-settings-effect-unitframes-cast-spell-target.lua checks the target with Spell target on.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local results, problems = U.SweepAll(Effect, { U.SpellTargetWho("target", false) })
for _, text in ipairs(U.PreviewSpellTarget(Effect, "target")) do problems[#problems + 1] = text end
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames target spell target saved off settings effect ok")
