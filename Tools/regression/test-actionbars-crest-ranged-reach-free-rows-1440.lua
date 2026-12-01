-- test-actionbars-crest-ranged-reach-free-rows-1440.lua: test-actionbars-crest-ranged-reach-free.lua's check at 2560x1440 with the upper bars in rows and the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 } }, true, nil, nil, nil, "free", "rows")
print("actionbars crest ranged reach free rows 1440 ok")
