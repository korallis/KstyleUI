-- test-actionbars-crest-ranged-reach-mage-arc.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the mage's Fire tree on the arc, with the cast bars on the unit frames, at 1280x720 and 1920x1080. Fire is the only tree that seats Cone of Cold (KstyleUI_ActionBars/SlabRanged.lua), and the arc files run the lit story's Arcane tree, so this file is where Cone of Cold's animated sigil aura is measured on the arc.
local measured = dofile("Tools/regression/ranged_reach.lua").Check({ { 1280, 720 }, { 1920, 1080 } }, false, { "MAGE" }, { 2 })
assert(measured["Media/Textures/Auras/Sigils/Cone.png"], "Cone of Cold's aura sheet is measured on the Fire mage's arc")
print("actionbars crest ranged reach mage arc ok")
