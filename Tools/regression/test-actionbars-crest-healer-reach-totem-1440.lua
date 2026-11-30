-- test-actionbars-crest-healer-reach-totem-1440.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the shaman's totem on each tree in the centred layout, its storm, frame and each tree's procs, Maelstrom Weapon's rim bands and Water Shield's three globes included, at 2560x1440 and 3440x1440.
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 }, { 3440, 1440 } }, true, { "SHAMAN" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest healer reach totem-1440 ok")
