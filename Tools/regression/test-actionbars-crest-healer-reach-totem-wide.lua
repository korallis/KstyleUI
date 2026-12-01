-- test-actionbars-crest-healer-reach-totem-wide.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the shaman's totem on each tree in the centred layout, its storm, frame and each tree's procs, Maelstrom Weapon's rim bands and Water Shield's three globes included, at 5120x1440 and 3840x2160.
dofile("Tools/regression/ranged_reach.lua").Check({ { 5120, 1440 }, { 3840, 2160 } }, true, { "SHAMAN" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest healer reach totem-wide ok")
