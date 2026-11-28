-- test-actionbars-crest-melee-reach-paladin-wide.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the paladin's hammer on each tree in the centred layout, its sunburst, sun stone, frame and each tree's procs, Reckoning's rim bands included, at 5120x1440 and 3840x2160.
dofile("Tools/regression/ranged_reach.lua").Check({ { 5120, 1440 }, { 3840, 2160 } }, true, { "PALADIN" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest melee reach paladin wide ok")
