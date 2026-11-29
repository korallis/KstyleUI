-- test-actionbars-crest-healer-reach-trees.lua: test-actionbars-crest-healer-reach.lua's check at 1280x720 on each of the priest's, druid's and shaman's three talent trees, which change the medals each rail seats and which fly to the crown, in both layouts (Tools/regression/ranged_reach.lua; 1920x1080 is test-actionbars-crest-healer-reach-trees-1080.lua).
local Reach = dofile("Tools/regression/ranged_reach.lua")
for _, low in ipairs({ false, true }) do
	Reach.Check({ { 1280, 720 } }, low, { "PRIEST", "DRUID", "SHAMAN" }, { 1, 2, 3 }, "crestRail")
end
print("actionbars crest healer reach trees ok")
