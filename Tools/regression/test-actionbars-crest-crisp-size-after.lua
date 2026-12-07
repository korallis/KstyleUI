-- test-actionbars-crest-crisp-size-after.lua: an Interface Size change to 75% after leaving Birg for DPS at 1920x1080, and during Birg at 2560x1440, where DPS draws its joined crest at scale 0.996667, gives DPS exactly the crest it has without Birg's whole-pixel pass (KstyleUI_ActionBars/Slab.lua Crisp and Leave; Core/Widgets/Base.lua Keep, Mirror and Return): every region under the hub, DPS's and Birg's own, has the size, rect and anchors of a reference where Slab sees no own layout, and at 1920x1080 the seat ring's corner piece keeps the 44.25 px it was built to.
local L = dofile("Tools/regression/crest_crisp_lib.lua")

local n = L.Compare({
	{ size = { 1920, 1080 }, path = { "Birg", "DPS", "size" }, corner = 44.25 },
	{ size = { 2560, 1440 }, path = { "Birg", "size", "DPS" } },
})
print("actionbars crest crisp size after ok: " .. n .. " paths with Interface Size 75% give DPS the crest it has without the whole-pixel pass")
