-- test-settings-effect-unitframes-cast-spell-target-preview.lua: the settings window's live preview of the target, or of the frame kinds given, draws its sample spell target where the game draws one, under both HUD styles: while cast targets and interrupts is on, through the who text in the spell target's own place, which Spell target place, X and Y move, while the Spell target toggle, size and colour hide and change nothing; off, in the spell target's own text, which the toggle, size and colour change. test-settings-effect-unitframes-cast-spell-target-focus-preview.lua runs it on the focus.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KINDS = { ... }
if #KINDS == 0 then KINDS = { "target" } end
local problems = {}
for _, kind in ipairs(KINDS) do
	for _, text in ipairs(U.PreviewSpellTarget(Effect, kind)) do problems[#problems + 1] = text end
end
Effect.Assert({}, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " spell target preview settings effect ok")
