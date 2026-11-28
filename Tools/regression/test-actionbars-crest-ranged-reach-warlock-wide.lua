-- test-actionbars-crest-ranged-reach-warlock-wide.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the warlock's Demonology and Destruction trees in the centred layout: every piece, the soul shard with Decimation's window and Flame and Shadow's two halves included, at 5120x1440 and 3840x2160.
dofile("Tools/regression/ranged_reach.lua").Check({ { 5120, 1440 }, { 3840, 2160 } }, true, { "WARLOCK" }, { 2, 3 })
print("actionbars crest ranged reach warlock-wide ok")
