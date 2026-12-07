-- test-actionbars-crest-crisp-size.lua: Codex round 2's P2 on step 27c (test-actionbars-crest-crisp-size-after.lua has the size change after leaving Birg, and at 2560x1440). At 1920x1080, an Interface Size change to 75% while Birg is picked or before it gives DPS exactly the crest it has without Birg's whole-pixel pass (KstyleUI_ActionBars/Slab.lua Crisp and Leave; Core/Widgets/Base.lua Keep, Mirror and Return): every region under the hub, DPS's and Birg's own, has the size, rect and anchors of a reference where Slab sees no own layout, and the seat ring's corner piece keeps the 44.25 px it was built to, never laid out again. Birg's crest is on whole pixels at each step it is picked, at 75% too.
local L = dofile("Tools/regression/crest_crisp_lib.lua")

local n = L.Compare({
	{ size = { 1920, 1080 }, path = { "Birg", "size", "DPS" }, corner = 44.25 },
	{ size = { 1920, 1080 }, path = { "size", "Birg", "DPS" }, corner = 44.25 },
})
print("actionbars crest crisp size ok: " .. n .. " orders of Birg and Interface Size 75% give DPS the crest it has without the whole-pixel pass, its seat ring corner at 44.25 px")
