-- test-actionbars-crest-crisp-healer.lua: a role other than DPS gets its crest back from Birg exactly as without Birg's whole-pixel pass (KstyleUI_ActionBars/Slab.lua Crisp and Leave; Core/Widgets/Base.lua Keep, Mirror and Return): every region under the hub has the size, rect and anchors of a reference where Slab sees no own layout, after Healer, Birg, Interface Size 75%, Healer and after Birg, Healer, at 1920x1080.
local L = dofile("Tools/regression/crest_crisp_lib.lua")

local n = L.Compare({
	{ size = { 1920, 1080 }, path = { "Healer", "Birg", "size", "Healer" } },
	{ size = { 1920, 1080 }, path = { "Birg", "Healer" } },
})
print("actionbars crest crisp healer ok: " .. n .. " paths out of Birg give Healer the crest it has without the whole-pixel pass")
