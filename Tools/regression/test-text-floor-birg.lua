-- test-text-floor-birg.lua: test-text-floor.lua's check on the Birg reference: no KstyleUI text in the Birg HUD under 11 px at 1080 lines, at 1920x1080 and on 5120x1440 Centred (its -spread twin: 5120x1440 Spread); text fitted inside a small icon or a dense group lane (Widgets.Fitted) keeps its own size.
rawset(_G, "RENDER_SCENE_LIB", true)

local FLOOR = 11

-- One case in its own function, so its scene, which holds every module's environment, is out of reach when the next
-- case collects.
local function Case(case)
	local width, height = case[1], case[2]
	local label = width .. "x" .. height .. (case[3] and " " .. case[3] or "")
	local Reference = dofile("Tools/render/scenes/_reference.lua")
	Reference.SCREEN = { width = width, height = height, uiScale = 768 / 1080, size = "auto" }
	rawset(_G, "RENDER_ARRANGEMENT", case[3])
	local scene = Reference.Build({ layout = "Birg" })
	rawset(_G, "RENDER_ARRANGEMENT", nil)
	local texts, small = 0, {}
	for _, item in ipairs(scene.items) do
		local file = item.kind == "text" and item.font and tostring(item.font.file) or ""
		local K = item.object and item.object._env and item.object._env.KstyleUI
		if file:find("^Media/") and not (K and K.Widgets.IsFitted(item.object)) then
			texts = texts + 1
			local minimum = math.floor(FLOOR * height / 1080 + 0.5)
			if item.font.size * height / 1080 < minimum - 0.01 then
				small[#small + 1] = string.format("%s: '%s' is %.2f px, under the required floor of %.2f px", label, tostring(item.text), item.font.size * height / 1080, minimum)
			end
		end
	end
	assert(#small == 0, table.concat(small, "\n"))
	assert(texts > 60, label .. ": the Birg HUD draws its texts, got " .. texts)
end

-- The -spread twin (BIRG_TEXT_FLOOR_SPREAD) runs 5120x1440 Spread through this file, so each stays inside its CPU budget.
local SPREAD = rawget(_G, "BIRG_TEXT_FLOOR_SPREAD") == true
for _, case in ipairs(SPREAD and { { 5120, 1440, "spread" } } or { { 1920, 1080 }, { 5120, 1440 } }) do
	Case(case)
	collectgarbage("collect")
end

print("text floor Birg ok" .. (SPREAD and ": 5120x1440 Spread" or ": 1920x1080 and 5120x1440 Centred"))
