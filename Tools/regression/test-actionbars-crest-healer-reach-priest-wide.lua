-- test-actionbars-crest-healer-reach-priest-wide.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the priest's halo on each tree in the centred layout, its sunburst, jewel, frame and Holy's procs, at 5120x1440 and 3840x2160.
dofile("Tools/regression/ranged_reach.lua").Check({ { 5120, 1440 }, { 3840, 2160 } }, true, { "PRIEST" }, { 1, 2, 3 }, "crestOrb")
print("actionbars crest healer reach priest wide ok")
