-- test-actionbars-crest-ranged-reach-warlock-1440.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the warlock's Demonology and Destruction trees in the centred layout: every piece, the soul shard with Decimation's window and Flame and Shadow's two halves included, at 2560x1440 and 3440x1440.
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 }, { 3440, 1440 } }, true, { "WARLOCK" }, { 2, 3 })
print("actionbars crest ranged reach warlock-1440 ok")
