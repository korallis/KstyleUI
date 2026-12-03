-- test-actionbars-crest-crisp-leave.lua: leaving Birg gives a role exactly the crest it has without Birg's whole-pixel pass (KstyleUI_ActionBars/Slab.lua Crisp and Leave; Core/Widgets/Base.lua Keep, Mirror and Return): every region under the hub, the role's and those Birg made (its power gauge and class energy), has the size, rect and anchors of a reference where Slab sees no own layout: after DPS, Birg, DPS at 1920x1080, and after the Crest element at scale 1.5 and back in Birg, where Layout places the crest's art again at Birg's scale (test-actionbars-crest-crisp-healer.lua has Healer, -size.lua and -size-after.lua the changes of Interface Size).
local L = dofile("Tools/regression/crest_crisp_lib.lua")

local n = L.Compare({
	{ size = { 1920, 1080 }, path = { "Birg", "DPS" } },
	{ size = { 1920, 1080 }, path = { "Birg", "crest1.5", "crest1", "DPS" } },
})
print("actionbars crest crisp leave ok: " .. n .. " paths out of Birg give the role the crest it has without the whole-pixel pass")
