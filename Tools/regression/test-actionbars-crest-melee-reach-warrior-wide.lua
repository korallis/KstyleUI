-- test-actionbars-crest-melee-reach-warrior-wide.lua: test-actionbars-crest-melee-reach.lua's check of the warrior's shield on Fury and Protection at 5120x1440 and 3840x2160 with the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 5120, 1440 }, { 3840, 2160 } }, true, { "WARRIOR" }, { 2, 3 }, { "crestRail", "crestOrb" })
print("actionbars crest melee reach warrior wide ok")
