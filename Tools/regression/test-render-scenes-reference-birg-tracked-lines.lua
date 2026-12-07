-- test-render-scenes-reference-birg-tracked-lines.lua: Birg's tracked bars in the Birg reference (Setup.Apply, Birg's
-- own Edit Mode layout, Auto size) are thin lines with their name and time whole at the screens where they are
-- tightest, at the render's UI scale and at 768 over the screen's height. At 1452x1089 and 1685x1123 the text floor
-- draws the caption 11 pixels tall while Auto size makes a unit 0.75 and 0.875 pixels, so Birg's slot must hold 11
-- pixels and the outline under the line; at 1280x720 and 1280x1024 there is no floor and a unit is 0.625 pixels, so
-- Birg's caption must be small enough. Whole: each text's font, with a pixel of outline above and one below, inside
-- the lane under the line, counted in whole pixels of the item's own units.
rawset(_G, "RENDER_SCENE_LIB", true)
local Reference = dofile("Tools/render/scenes/_reference.lua")

local SCREENS = { { 1452, 1089 }, { 1685, 1123 }, { 1280, 720 }, { 1280, 1024 } }
local OUTLINE_PIXELS = 2

local function Pixels(units, pixel)
	return math.floor(units / pixel + 0.5)
end

local function Whole(K, item, what)
	local Widgets, bar = K.Widgets, item.Bar
	assert(not Widgets.BarEdge(bar).hard:IsShown(), what .. ": the bar is a thin line, not the square bar")
	local p, rel, rp, _, gapY = bar.Name:GetPoint(1)
	assert(p == "TOPLEFT" and rel == bar and rp == "BOTTOMLEFT", what .. ": the name is under the line")
	local pixel = K.Scale.Pixel(1) / Widgets.ScaleFactor(item)
	local lane = Pixels(item:GetHeight() - bar:GetHeight() + gapY, pixel)
	for _, text in ipairs({ bar.Name, bar.Duration }) do
		local _, size = text:GetFont()
		local drawn = Pixels(size, pixel)
		assert(drawn + OUTLINE_PIXELS <= lane, string.format("%s: the text is whole, its %d-pixel font and outline in a %d-pixel lane", what, drawn, lane))
	end
end

local previous, cases = Reference.SCREEN, 0
for _, size in ipairs(SCREENS) do
	local width, height = size[1], size[2]
	for _, uiScale in ipairs({ 768 / 1080, 768 / height }) do
		local label = string.format("%dx%d at UI scale %.3f", width, height, uiScale)
		Reference.SCREEN = { width = width, height = height, uiScale = uiScale, size = "auto" }
		local env
		Reference.Build({ layout = "Birg", modules = { "cooldowns" }, inspect = function(_, envOf)
			env = envOf("cooldowns")
		end })
		local K, viewer = env._addons.KstyleUI, env.BuffBarCooldownViewer
		local shown = 0
		for i, item in ipairs(viewer._items or {}) do
			if item:IsVisible() then
				shown = shown + 1
				Whole(K, item, label .. ", bar " .. i)
			end
		end
		assert(shown >= 2, label .. ": the reference shows both sample tracked bars, got " .. shown)
		cases = cases + 1
	end
end
Reference.SCREEN = previous
print("ok render scenes reference Birg tracked lines: " .. cases .. " screen and UI scale cases draw thin lines with whole text")
