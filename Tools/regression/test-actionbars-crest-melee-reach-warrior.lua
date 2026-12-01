-- test-actionbars-crest-melee-reach-warrior.lua: test-actionbars-crest-melee-reach.lua's check of the warrior's shield on Fury and Protection at 1280x720 and 1920x1080 with the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 1280, 720 }, { 1920, 1080 } }, true, { "WARRIOR" }, { 2, 3 }, { "crestRail", "crestOrb" })
print("actionbars crest melee reach warrior ok")
