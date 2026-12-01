-- test-actionbars-crest-melee-reach-paladin.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the paladin's hammer on each tree in the centred layout, its sunburst, sun stone, frame and each tree's procs, Reckoning's rim bands included, at 1280x720 and 1920x1080 (the other screens are test-actionbars-crest-melee-reach-paladin-1440.lua and test-actionbars-crest-melee-reach-paladin-wide.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 1280, 720 }, { 1920, 1080 } }, true, { "PALADIN" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest melee reach paladin ok")
