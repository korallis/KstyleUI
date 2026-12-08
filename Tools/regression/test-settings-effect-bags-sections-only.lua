-- test-settings-effect-bags-sections-only.lua: Empty categories, Add category entry, Only in Pinned and the three custom categories' names and rules act only in sections, so outside them (the fixed grid and compact bags in one grid, under both HUD styles, with the category list, pins and a custom category on) their rows are hidden while Slot size there still acts. Where they show, in sections, the -currencies-list, -recent-pins and -custom-list files judge them acting.
local S = dofile("Tools/regression/bags_effect_env.lua")

local KEYS = { "sidebarEmpty", "sidebarAdd", "pinsOnly", "custom1.name", "custom1.rule", "custom2.name", "custom2.rule", "custom3.name", "custom3.rule" }
local ON = { sidebar = true, pins = true, custom1 = { name = "Brews", rule = "potion" } }

local checked = 0
for _, style in ipairs({ "medallions", "frames" }) do
	for _, layout in ipairs({ { "the fixed grid", {} }, { "compact bags in one grid", { compactBags = true, layout = "grid" } } }) do
		local bags = {}
		for key, value in pairs(ON) do bags[key] = value end
		for key, value in pairs(layout[2]) do bags[key] = value end
		local results = S.Exact(layout[1], style, bags, { keys = KEYS })
		local result = results[1]
		assert(result.control and result.control.acts and not result.unreached, result.label .. ": Slot size acts, so the window is reached")
		assert(results[2], result.label .. ": no row hid, so none was judged inert")
		S.Effect.Assert(results)
		for _, key in ipairs(KEYS) do
			local verdict = result.keys[key]
			assert(verdict and verdict.shown == "hidden", result.label .. ": " .. key .. " acts only in sections, so it is hidden here; it is " .. tostring(verdict and verdict.shown))
			checked = checked + 1
		end
	end
end
print("bags section-only rows hidden outside sections: " .. checked .. " checks ok")
