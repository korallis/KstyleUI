-- test-actionbars-crest-healer-reach-priest.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the priest's halo on each tree in the centred layout, its sunburst, jewel, frame and Holy's procs, at 1280x720 and 1920x1080 (the other screens are test-actionbars-crest-healer-reach-priest-1440.lua and test-actionbars-crest-healer-reach-priest-wide.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 1280, 720 }, { 1920, 1080 } }, true, { "PRIEST" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest healer reach priest ok")
