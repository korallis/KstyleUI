-- test-actionbars-crest-healer-reach-druid-split-wide.lua: test-actionbars-crest-healer-reach-druid.lua's check at 5120x1440 and 3840x2160 with the Medallions slab off, so bars 1 and 2 split and the crest stands on its own (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Antlers({ { 5120, 1440 }, { 3840, 2160 } }, "slab")
print("actionbars crest healer reach druid split wide ok")
