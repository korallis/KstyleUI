-- test-actionbars-crest-ranged-reach-split-moved-2160-centred.lua: test-actionbars-crest-ranged-reach-split.lua's check at 3840x2160 with bar 2 moved up out of line and the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 3840, 2160 } }, true, nil, nil, nil, "moved")
print("actionbars crest ranged reach split moved 2160 centred ok")
