-- test-birg-bars-name.lua: Birg's tracked bars (cooldowns.bars, Rapid Fire and Mend Pet in the reference) stand clear of the target's name under them (step 32, finding M1 of step 27's pictures, where they sat 2 pixels over it at 1280x720). In the Birg reference scene at Auto on 1280x720, 1920x1080 and 2560x1440, the lowest box the bars draw (fill, edge, label or time; the soft drop shadow left out) ends at least 8 root units over the top of the name's text box.
rawset(_G, "RENDER_SCENE_LIB", true)
local Reference = dofile("Tools/render/scenes/_reference.lua")

-- Scene items are in 1920x1080 units from the top left; the root is 1152 units tall at 16:9.
local CLEAR = 8 * 1080 / 1152
local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 } }

local saved = Reference.SCREEN
for _, screen in ipairs(SCREENS) do
	local label = screen[1] .. "x" .. screen[2]
	Reference.SCREEN = { width = screen[1], height = screen[2], uiScale = 768 / 1080, size = "auto" }
	local built = Reference.Build({ layout = "Birg", modules = { "unitframes", "cooldowns" } })
	for _, line in ipairs(built.log) do
		assert(not tostring(line):find("error:", 1, true), label .. ": the Birg scene logs no error: " .. tostring(line))
	end
	local first, name
	for _, item in ipairs(built.items) do
		if item.text == "Rapid Fire" then first = item end
		if item.text == "BLOODTALON MATRIARCH" then name = item end
	end
	assert(first and name, label .. ": the scene draws the first tracked bar and the target's name")
	-- The bars' column: from the first bar's label to past its time, from above the first bar down to the name.
	local left, right = first.rect[1] - 6, first.rect[1] + first.rect[3] + 30
	local bottom, what = 0
	for _, item in ipairs(built.items) do
		local r = item.rect
		if r and not tostring(item.path):find("Shadow.png", 1, true) and r[1] >= left and r[1] + r[3] <= right
			and r[2] >= first.rect[2] - 30 and r[2] < name.rect[2] and r[2] + r[4] > bottom then
			bottom, what = r[2] + r[4], item.text or item.path or item.kind
		end
	end
	local gap = name.rect[2] - bottom
	assert(gap >= CLEAR, string.format("%s: the tracked bars (lowest box %s at %.2f) end %.2f scene units over the target's name (top %.2f), want %.2f (8 root units)", label, tostring(what), bottom, gap, name.rect[2], CLEAR))
end
Reference.SCREEN = saved
assert(rawget(_G, "RENDER_SCREEN") == nil, "the build gives the global screen back")
print("ok birg bars name")
