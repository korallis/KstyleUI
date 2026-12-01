-- test-actionbars-crest-ranged-reach-free-fives-1080.lua: test-actionbars-crest-ranged-reach-free.lua's check at 2560x1080 with the upper bars in three rows of five and the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1080 } }, true, nil, nil, nil, "free", "fives")
print("actionbars crest ranged reach free fives 1080 ok")
