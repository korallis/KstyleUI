-- test-actionbars-crest-ranged-reach-split-centred.lua: test-actionbars-crest-ranged-reach-split.lua's check at 1280x720 with the slab off and the centred cast bars (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Check({ { 1280, 720 } }, true, nil, nil, nil, "slab")
print("actionbars crest ranged reach split centred ok")
