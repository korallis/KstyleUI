-- test-actionbars-crest-melee-reach-warrior-1440.lua: test-actionbars-crest-melee-reach.lua's check of the warrior's shield on Fury and Protection at 2560x1440 and 3440x1440 with the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 }, { 3440, 1440 } }, true, { "WARRIOR" }, { 2, 3 }, { "crestRail", "crestOrb" })
print("actionbars crest melee reach warrior 1440 ok")
