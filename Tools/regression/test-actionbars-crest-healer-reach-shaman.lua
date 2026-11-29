-- test-actionbars-crest-healer-reach-shaman.lua: the shaman's rail as a player can build it, a troll Elemental, a tauren Enhancement and an orc Restoration shaman with only their own race's racials and the second rail that build leaves over, at 1280x720 and 1920x1080 in both layouts (Tools/regression/ranged_reach.lua's ATTAINABLE; test-actionbars-crest-healer-reach.lua stresses the widest rail).
local Reach = dofile("Tools/regression/ranged_reach.lua")
for _, low in ipairs({ false, true }) do
	Reach.Check({ { 1280, 720 }, { 1920, 1080 } }, low, { "SHAMAN/Troll", "SHAMAN/Tauren", "SHAMAN/Orc" }, nil, "crestRail")
end
print("actionbars crest healer reach shaman ok")
