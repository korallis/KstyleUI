-- test-actionbars-crest-ranged-reach-free-rows.lua: test-actionbars-crest-ranged-reach-free.lua's check at 1920x1080 with the upper bars in rows and the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 1920, 1080 } }, true, nil, nil, nil, "free", "rows")
print("actionbars crest ranged reach free rows ok")
