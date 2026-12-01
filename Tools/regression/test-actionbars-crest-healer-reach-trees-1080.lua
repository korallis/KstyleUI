-- test-actionbars-crest-healer-reach-trees-1080.lua: test-actionbars-crest-healer-reach-trees.lua's check at 1920x1080 (Tools/regression/ranged_reach.lua).
local Reach = dofile("Tools/regression/ranged_reach.lua")
for _, low in ipairs({ false, true }) do
	Reach.Check({ { 1920, 1080 } }, low, { "PRIEST", "DRUID", "SHAMAN" }, { 1, 2, 3 }, "crestRail")
end
print("actionbars crest healer reach trees 1080 ok")
