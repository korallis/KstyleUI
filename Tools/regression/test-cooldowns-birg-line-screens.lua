-- test-cooldowns-birg-line-screens.lua: Birg's default tracked bars on Blizzard's restyled bars stay thin lines at
-- every supported screen. Birg is applied through Setup (Auto size, default text) at 1280x1024, 1366x768, 1920x1080,
-- 2560x1440, 5120x1440 and 3840x2160, and both sample bars must be 2-unit lines with their name and time whole: each
-- text's font, with a pixel of outline above and one below, inside the lane under the line, counted in whole pixels
-- of the item's own units. Below 1080 there is no text floor and Auto size makes a unit about 0.6 pixels, so Birg's
-- caption has to be small enough there; from 1080 up the text floor sets the caption's size. The screens where Birg's
-- slot has to be tall enough, 1452x1089 and 1685x1123 in Birg's own Edit Mode layout, are
-- test-render-scenes-reference-birg-tracked-lines.lua's.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local F = dofile("Tools/regression/editmode_fake.lua")

local SCREENS = { { 1280, 1024 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 } }
local OUTLINE_PIXELS = 2

local function Pixels(units, pixel)
	return math.floor(units / pixel + 0.5)
end

-- Whole(K, item, what): the bar is the line and each text Blizzard shows sits whole in the lane under it.
local function Whole(K, item, what)
	local Widgets, bar = K.Widgets, item.Bar
	assert(not Widgets.BarEdge(bar).hard:IsShown(), what .. ": the bar is a thin line, not the square bar")
	local p, rel, rp, _, gapY = bar.Name:GetPoint(1)
	assert(p == "TOPLEFT" and rel == bar and rp == "BOTTOMLEFT", what .. ": the name is under the line")
	local pixel = K.Scale.Pixel(1) / Widgets.ScaleFactor(item)
	local lane = Pixels(item:GetHeight() - bar:GetHeight() + gapY, pixel)
	for _, text in ipairs({ bar.Name, bar.Duration }) do
		assert(text:IsShown(), what .. ": Blizzard shows its name and its time")
		local _, size = text:GetFont()
		local drawn = Pixels(size, pixel)
		assert(drawn + OUTLINE_PIXELS <= lane, string.format("%s: the text is whole, its %d-pixel font and outline in a %d-pixel lane", what, drawn, lane))
	end
end

local previous = rawget(_G, "RENDER_SCREEN")
for _, screen in ipairs(SCREENS) do
	local w, h = screen[1], screen[2]
	rawset(_G, "RENDER_SCREEN", { width = w, height = h, uiScale = 768 / h, size = "auto" })
	local env, K = C.New({ setup = function(e)
		C.Game(e)
		Common.ForceScreen(e)
	end })
	F.Install(env, { saved = {}, active = 1 })
	C.Enable(env, K)
	local viewer = C.Native(env, "BuffBarCooldownViewer", F.Find(F.Modern(), F.VIEWER, F.BUFF_BAR), {
		{ id = 401, icon = 132208, name = "Rapid Fire", left = 9, total = 15 },
		{ id = 402, icon = 132179, name = "Mend Pet", left = 12, total = 15 },
	}, tostring)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = "Birg", "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply refused Birg")
	env.RunTimers()
	for i, item in ipairs(viewer._items) do
		Whole(K, item, string.format("%dx%d, bar %d", w, h, i))
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
end
rawset(_G, "RENDER_SCREEN", previous)
print("ok cooldowns Birg line screens: Birg's default tracked bars are thin lines with whole text at six screens")
