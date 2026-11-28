-- test-actionbars-crest-melee-reach-paladin-1440.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the paladin's hammer on each tree in the centred layout, its sunburst, sun stone, frame and each tree's procs, Reckoning's rim bands included, at 2560x1440 and 3440x1440.
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 }, { 3440, 1440 } }, true, { "PALADIN" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest melee reach paladin 1440 ok")
