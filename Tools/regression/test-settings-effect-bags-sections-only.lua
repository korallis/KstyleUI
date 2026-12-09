-- test-settings-effect-bags-sections-only.lua: Empty categories, Add category entry, Only in Pinned and the three custom categories' names and rules act only in sections, so outside them (the fixed grid and compact bags in one grid, under both HUD styles, with the category list, pins and a custom category on) their rows are hidden while Slot size there still acts; Empty categories and Add category entry also hide in sections while the window opens to one grid or bag by bag. Where they show, in sections, the -currencies-list, -recent-pins and -custom-list files judge them acting.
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
-- Empty categories and Add category entry add to a list that names the category sections, so with sections on but
-- the window opening to one grid or bag by bag, where neither the window's list nor the preview's names a category,
-- their rows are hidden and change nothing (Codex round 3 #3).
local LIST_KEYS = { "sidebarEmpty", "sidebarAdd" }
for _, style in ipairs({ "medallions", "frames" }) do
	for _, view in ipairs({ { "sections opening to one grid", "grid" }, { "sections opening bag by bag", "bags" } }) do
		local results = S.Exact(view[1], style, { compactBags = true, sidebar = true, sidebarEmpty = true, openTo = view[2] }, { keys = LIST_KEYS })
		local result = results[1]
		assert(result.control and result.control.acts and not result.unreached, result.label .. ": Slot size acts, so the window is reached")
		S.Effect.Assert(results)
		for _, key in ipairs(LIST_KEYS) do
			local verdict = result.keys[key]
			assert(verdict and verdict.shown == "hidden", result.label .. ": " .. key .. " adds to no list on screen, so it is hidden here; it is " .. tostring(verdict and verdict.shown))
			checked = checked + 1
		end
	end
end
print("bags section-only rows hidden outside sections: " .. checked .. " checks ok")
