-- test-auras-timer-floor.lua: at small Interface sizes the buff row spaces its icons for the timers the text floor holds at full size, so no two timers overlap, and at 100% the row keeps its pitch.
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Reported under Frames on 1920x1080, 2560x1440 and 3440x1440 screens at 60% and 62.5%: the strict render of the
-- reference scene found 14m, 28m, 58m, 10m and 23m crossing their neighbours (by 2.2 by 7.9 units on 1920x1080 at
-- 60%). The text floor holds each timer at 11 pixels on a 1080-line screen while the icons shrink with the
-- Interface size, so a two-digit minute timer outgrew its icon's pitch.
local SCREENS = { { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }

-- Timers(scene) -> the buff row's timer texts left to right, and every timer text the scene draws.
local function Timers(scene)
	local row, all = {}, {}
	local top
	for _, item in ipairs(scene.items) do
		if item.kind == "text" and item.text:match("^%d+[smh]$") then
			all[item.object] = true
			top = top and math.min(top, item.rect[2]) or item.rect[2]
		end
	end
	for _, item in ipairs(scene.items) do
		if all[item.object] and item.rect[2] == top then
			row[#row + 1] = item
		end
	end
	table.sort(row, function(a, b) return a.rect[1] < b.rect[1] end)
	return row, all
end

local function Build(screen, size, style)
	Reference.SCREEN = { width = screen[1], height = screen[2], uiScale = 768 / 1080, size = size }
	rawset(_G, "RENDER_HUD_STYLE", style)
	return Reference.Build({ layout = "DPS", modules = { "auras" } })
end

local function Center(item)
	return item.rect[1] + item.rect[3] / 2
end

-- At 100% on a 1080-line screen a unit is one pixel and the timers sit above the floor: the reference row keeps the
-- 27.6-unit icons at a 3.5-unit gap, one 31-pixel pitch (test-auras-model owns those defaults).
do
	local row = Timers(Build({ 1920, 1080 }, 1, "Frames"))
	assert(#row == 10, "Frames 1920x1080 at 100%: the reference row shows ten timers, read " .. #row)
	for i = 2, #row do
		local pitch = Center(row[i]) - Center(row[i - 1])
		assert(math.abs(pitch - 31) < 1e-6, string.format("Frames 1920x1080 at 100%%: the row keeps its 31-pixel pitch, read %.3f after %s", pitch, row[i - 1].text))
	end
end

local cases = 0
for _, style in ipairs({ "Frames", "Medallions" }) do
	for _, screen in ipairs(SCREENS) do
		for _, size in ipairs({ 0.6, 0.625 }) do
			local label = string.format("%s %dx%d at %g", style, screen[1], screen[2], size)
			local scene = Build(screen, size, style)
			local row, all = Timers(scene)
			assert(#row == 10, label .. ": the reference row shows ten timers, read " .. #row)
			local crossed = {}
			for _, finding in ipairs(Guard.Check(scene)) do
				if finding.kind == "overlap" and all[finding.object] then
					crossed[#crossed + 1] = finding.subject .. " (" .. finding.detail .. ")"
				end
			end
			assert(#crossed == 0, label .. ": no two timers overlap, read " .. table.concat(crossed, ", "))
			for i = 2, #row do
				local left, right = row[i - 1], row[i]
				assert(left.rect[1] + left.rect[3] <= right.rect[1] + 1e-6,
					string.format("%s: %s ends before %s starts, %.2f against %.2f", label, left.text, right.text, left.rect[1] + left.rect[3], right.rect[1]))
			end
			cases = cases + 1
			collectgarbage("collect")
		end
	end
end
rawset(_G, "RENDER_HUD_STYLE", nil)
print("test-auras-timer-floor: " .. cases .. " cases passed")
