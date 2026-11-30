-- test-actionbars-crest-healer-reach-druid-split.lua: test-actionbars-crest-healer-reach-druid.lua's check at 1280x720 and 1920x1080 with the Medallions slab off, so bars 1 and 2 split and the crest stands on its own (Tools/regression/ranged_reach.lua).
dofile("Tools/regression/ranged_reach.lua").Antlers({ { 1280, 720 }, { 1920, 1080 } }, "slab")
print("actionbars crest healer reach druid split ok")
