-- test-actionbars-crest-healer-reach-wide.lua: test-actionbars-crest-healer-reach.lua's check at 5120x1440 and 3840x2160 in both layouts (Tools/regression/ranged_reach.lua).
local Reach = dofile("Tools/regression/ranged_reach.lua")
for _, low in ipairs({ false, true }) do
	Reach.Check({ { 5120, 1440 }, { 3840, 2160 } }, low, { "PRIEST", "DRUID", "SHAMAN" }, nil, "crestRail")
end
print("actionbars crest healer reach wide ok")
