-- test-actionbars-crest-healer-reach-druid-split-1440.lua: test-actionbars-crest-healer-reach-druid.lua's check at 2560x1440 and 3440x1440 with the Medallions slab off, so bars 1 and 2 split and the crest stands on its own (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Antlers({ { 2560, 1440 }, { 3440, 1440 } }, "slab")
print("actionbars crest healer reach druid split 1440 ok")
