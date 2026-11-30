-- test-actionbars-crest-ranged-reach-free-fives.lua: test-actionbars-crest-ranged-reach-free.lua's check at 3840x2160 with the upper bars in three rows of five and the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 3840, 2160 } }, true, nil, nil, nil, "free", "fives")
print("actionbars crest ranged reach free fives ok")
