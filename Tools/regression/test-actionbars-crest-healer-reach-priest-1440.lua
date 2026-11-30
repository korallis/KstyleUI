-- test-actionbars-crest-healer-reach-priest-1440.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the priest's halo on each tree in the centred layout, its sunburst, jewel, frame and Holy's procs, at 2560x1440 and 3440x1440.
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 }, { 3440, 1440 } }, true, { "PRIEST" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest healer reach priest 1440 ok")
