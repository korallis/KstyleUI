-- test-setup-birg-window.lua: the setup window with Birg's fifth card (the Birg build specification, step 29, review round 1). The HUD style step at 1920x1080, window scale 1 and Controls on fits on the screen at Interface size 145% and keeps its Close button on it at 150%, as the four-card window did, and keeps its full height where it fits; at 5120x1440, window scale 0.65 and Big pictures, the wide-screen hint says Birg always uses Medallions and the arrangement column clears the layout cards and the caption in German at 60% and in English at 16/19; at 1920x1080, 60% and window scale 0.5, every card title stays inside its card in each picture mode; an Interface size change while the Layout step shows refits it; the small layout pictures load only while the Layout step shows and the big picture comes back on return; Apply with Birg keeps the Gamepad bar set, as DPS does; and with every module loaded, Birg's diagram draws the essential cooldowns split round the bundle's 200-unit centre gap, or round a gap the player set by hand, which Apply keeps.
local W = dofile("Tools/regression/widget_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local Fake = dofile("Tools/regression/addons_fake.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Scene = Common.Scene
local Guard = dofile("Tools/render/guard.lua")

local ADDON = "Interface\\AddOns\\KstyleUI\\"
local SMALL = ADDON .. "Media\\Textures\\LayoutMedallionsBirg.tga"
local BIG = ADDON .. "Media\\Textures\\Setup\\MedallionsBirg.blp"
local SLACK = 0.5
local NAMES = { "DPS", "Tank", "Healer", "Birg", "Light" }

local function Boot(screen, locale)
	rawset(_G, "RENDER_SCREEN", { width = screen[1], height = screen[2], uiScale = 768 / 1080, size = screen.size })
	rawset(_G, "RENDER_LOCALE", locale or "enUS")
	local env, K = W.New(Common.ScreenOpts({ saved = Gallery.Saved({}), boot = false, setup = function(e)
		Gallery.Setup(e)
		e._textWidth = function(text, path, points) return Scene.TextWidth(Scene.PlainText(text), points, path) end
	end }))
	W.CoreEnv.Boot(env)
	return env, K
end

local function Settle(env)
	env.RunTimers(); W.Settle(env); env.RunTimers()
end

local function Clean(env, what)
	local findings = Guard.Check(Scene.Build(env))
	assert(#findings == 0, what .. ": " .. #findings .. " guard findings, the first " .. tostring(findings[1] and (findings[1].kind .. " " .. findings[1].subject .. " / " .. tostring(findings[1].other))))
end

local function Inside(inner, outer, slack)
	slack = slack or SLACK
	return inner:GetLeft() >= outer:GetLeft() - slack and inner:GetRight() <= outer:GetRight() + slack
		and inner:GetBottom() >= outer:GetBottom() - slack and inner:GetTop() <= outer:GetTop() + slack
end

-- Pixel(frame, height): one physical pixel in the frame's units on a screen that many pixels tall; the arrangement
-- column's width is snapped to whole pixels, which can carry it one pixel into the window's padding (as on staging).
local function Pixel(frame, height)
	return 768 / (height * frame:GetEffectiveScale())
end

-- 1. The HUD style step stays on the screen where the four-card window did (1080 lines, window scale 1, Controls on) ----

for _, case in ipairs({ { size = 1.45, whole = true }, { size = 1.5 }, { size = "auto", full = true } }) do
	local what = "1920x1080 at Interface size " .. tostring(case.size)
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, 1920, 1080, Fake.Install)
	if case.size ~= "auto" then
		K.Options.Write("Appearance", "uiScaleAuto", false)
		K.Options.Write("Appearance", "uiScale", case.size)
	end
	env.RunTimers()
	assert(K.Setup.Open())
	local panel = K.Setup.window
	K.Layout.Set("setup.window", "scale", 1)
	K.Setup.Choice().layout = "Birg"
	K.Setup.Go(3)
	Settle(env)
	local tall = panel.opts.height
	K.Setup.Go(2)
	Settle(env)
	assert(panel.padTabs:IsVisible(), what .. ": the Controls row shows")
	local _, y, _, h = Scene.Rect(env, panel)
	local _, closeY = Scene.Rect(env, panel.closeButton)
	assert(closeY >= -SLACK, what .. string.format(": the Close button stays on the screen, its top at %.1f", closeY))
	if case.whole then assert(y >= -SLACK and y + h <= 1080 + SLACK, what .. string.format(": the whole HUD style step fits on the screen, %.1f..%.1f", y, y + h)) end
	if case.full then
		local rows = panel.padCaption:GetTop() - panel.sizeTabs:GetBottom()
		assert(panel.opts.height - tall >= rows, what .. string.format(": where it fits, the HUD style step keeps the five-card window's %d and grows by its Controls and Interface size rows (%.1f), got %d", tall, rows, panel.opts.height))
	end
	assert(#env._errors == 0, what .. ": " .. tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

-- 2. The arrangement column on a wide screen clears the cards and the caption once the picture is at its widest ----

for _, case in ipairs({ { screen = { 5120, 1440, size = 0.6 }, locale = "deDE" }, { screen = { 5120, 1440 }, locale = "enUS" } }) do
	local what = string.format("5120x1440 at %s, %s, window 0.65", tostring(case.screen.size or "16/19"), case.locale)
	local env, K = Boot(case.screen, case.locale)
	assert(K.Setup.Open())
	local panel = K.Setup.window
	K.Layout.Set("setup.window", "scale", 0.65)
	K.Setup.Go(3)
	Settle(env)
	W.Click(panel.cards.Birg)
	Settle(env)
	local hint, cards = panel.layoutHint, panel.arrangeCards
	assert(hint:GetText() == K.L["Point at a layout or an arrangement to see it (Birg always uses Medallions)."], what .. ": the wide-screen hint says Birg always uses Medallions, got " .. tostring(hint:GetText()))
	for key, card in pairs(cards) do
		assert(card:IsVisible() and card:GetTop() <= hint:GetBottom() + SLACK, what .. ": the " .. key .. " arrangement sits under the hint")
		assert(card:GetTop() <= panel.cards.Birg:GetBottom() + SLACK, what .. ": the " .. key .. " arrangement clears the layout cards")
		assert(Inside(card, panel.pages[3], Pixel(panel.pages[3], 1440) + SLACK), what .. ": the " .. key .. " arrangement is inside the page")
	end
	local _, y, _, h = Scene.Rect(env, panel)
	assert(y >= -SLACK and y + h <= 1080 + SLACK, what .. ": the grown window stays on the screen")
	Clean(env, what)
	assert(#env._errors == 0, what .. ": " .. tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

-- 3. Card titles stay inside their cards at 60% and window scale 0.5, past the reading floor -----------------------

do
	local env, K = Boot({ 1920, 1080, size = 0.6 })
	assert(K.Setup.Open())
	local panel = K.Setup.window
	K.Layout.Set("setup.window", "scale", 0.5)
	K.Setup.Choice().layout = "Birg"
	for _, mode in ipairs({ "big", "small", "off" }) do
		local what = "1920x1080 at 60%, window 0.5, pictures " .. mode
		K.Options.Write("Setup", "layoutPictures", mode ~= "off")
		K.Options.Write("Setup", "bigPictures", mode == "big")
		K.Setup.Go(3)
		Settle(env)
		for _, name in ipairs(NAMES) do
			local card = panel.cards[name]
			local title, text = card.title, K.Widgets.TextWidth(card.title, 0)
			local set = title:GetWidth() or 0
			local shown = set > 0 and math.min(set, text) or text
			assert(title:IsVisible() and title:GetText() ~= "", what .. ": " .. name .. " shows its title")
			assert(title:GetLeft() + shown <= card:GetRight() + SLACK, what .. string.format(": %s's title ends inside its card, at %.1f of %.1f", name, title:GetLeft() + shown, card:GetRight()))
		end
		Clean(env, what)
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

-- 4. An Interface size change while the Layout step shows refits it -----------------------------------------------

do
	local what = "1920x1080, window 0.65, Auto to 60% on the Layout step"
	local env, K = Boot({ 1920, 1080, size = "auto" })
	assert(K.Setup.Open())
	local panel = K.Setup.window
	K.Layout.Set("setup.window", "scale", 0.65)
	K.Setup.Go(3)
	W.Click(panel.cards.Birg)
	Settle(env)
	Clean(env, "1920x1080, window 0.65, Auto")
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 0.6)
	local card = panel.cards.Birg
	assert(Inside(card.note, card), what .. ": Birg's note stays in its card")
	Clean(env, what)
	Settle(env)
	Clean(env, what .. ", settled")
	assert(#env._errors == 0, what .. ": " .. tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

-- 5. The layout pictures load only while the Layout step shows ----------------------------------------------------

do
	local env, K = Boot({ 1920, 1080, size = "auto" })
	K.Options.Write("Setup", "bigPictures", false)
	assert(K.Setup.Open())
	local panel = K.Setup.window
	Settle(env)
	local function Bound()
		local out = {}
		for name, card in pairs(panel.cards) do
			if card.picture:GetTexture() then out[#out + 1] = name end
		end
		table.sort(out)
		return table.concat(out, ", ")
	end
	assert(Bound() == "", "on the Welcome step no layout picture is loaded, got " .. Bound())
	K.Setup.Go(3)
	Settle(env)
	assert(panel.cards.Birg.picture:GetTexture() == SMALL and Bound() == "Birg, DPS, Healer, Tank", "on the Layout step the four pictures load, got " .. Bound())
	K.Setup.Go(4)
	Settle(env)
	assert(Bound() == "", "leaving the Layout step releases them, got " .. Bound())
	K.Setup.Go(3)
	Settle(env)
	assert(panel.cards.Birg.picture:GetTexture() == SMALL, "back on the Layout step Birg's picture loads again")
	K.Options.Write("Setup", "bigPictures", true)
	W.Click(panel.cards.Birg)
	Settle(env)
	assert(Bound() == "" and panel.preview.picture:GetTexture() == BIG, "with Big pictures only the big one loads")
	K.Setup.Go(4)
	Settle(env)
	assert(panel.preview.picture:GetTexture() == nil, "leaving the Layout step releases the big picture")
	K.Setup.Go(3)
	Settle(env)
	assert(panel.preview.picture:IsVisible() and panel.preview.picture:GetTexture() == BIG, "back on the Layout step it shows again")
	K.Options.Write("Setup", "bigPictures", false)
	Settle(env)
	panel:Close()
	Settle(env)
	assert(Bound() == "" and panel.preview.picture:GetTexture() == nil, "closing setup releases every picture, got " .. Bound())
	assert(#env._errors == 0, tostring(env._errors[1]))
	collectgarbage("collect")
end

-- 6. Apply keeps the Gamepad bar set under Birg, whose settings bundle detaches the slab, as under DPS --------------

do
	local env, K = AB.New({ setup = function(e)
		e.UnitPowerType = function() return 1, "RAGE" end
		e.UnitPower = function() return 40 end
		e.UnitPowerMax = function() return 100 end
		e.UnitPowerPercent = function() return 0.4 end
		e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
		e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
	end })
	AB.Enable(env, K)
	env.RunTimers()
	local Looks, cfg = K.Setup.Looks, K.Store.Module("ActionBars")
	for _, name in ipairs({ "DPS", "Birg", "DPS" }) do
		local choice = K.Setup.NewChoice()
		choice.controls, choice.layout = "Gamepad", name
		assert(K.Setup.Apply(choice), "Apply takes " .. name)
		Settle(env)
		assert(Looks.Controls() == "Gamepad", name .. ": Apply leaves the Gamepad set as picked, got " .. tostring((Looks.Controls())))
		assert(cfg.bar1.buttons == 8 and cfg.bar2.buttons == 8 and cfg.bar1.split == "on" and cfg.bar2.split == "on" and cfg.useTray == false, name .. ": both bars keep eight buttons and their split")
		assert(cfg.slab == (name ~= "Birg"), name .. ": the slab is " .. (name == "Birg" and "detached" or "joined"))
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
end

-- 7. With every module's settings registered, the diagram reads the bundle where Apply would wear it --------------

do
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, 1920, 1080, Fake.Install)
	assert(K.Store.Defaults("Cooldowns") and K.Store.Defaults("Crest"), "the Cooldowns and Crest settings are registered")
	K.Options.Write("Setup", "layoutPictures", false)
	assert(K.Setup.Open())
	local panel = K.Setup.window
	K.Setup.Go(3)
	Settle(env)
	local preview, card = panel.preview, panel.cards.Birg
	local s = preview:GetWidth() / (K.Setup.Layouts.HEIGHT * 16 / 9)
	local near = 2 * Pixel(preview, 1080) + SLACK
	local function Gap()
		W.Enter(card)
		local left
		for _, rect in ipairs(preview.rects) do
			if rect.element.key == "cooldowns.essential" then left = rect end
		end
		local shown = preview.flank:IsShown()
		local gap = shown and preview.flank:GetLeft() - left:GetRight() or 0
		W.Leave(card)
		return shown, gap
	end
	local shown, gap = Gap()
	assert(shown and math.abs(gap - 200 * s) <= near, string.format("the diagram splits the essential cooldowns round the bundle's 200-unit gap, got %.1f", gap / s))
	K.Options.Write("Cooldowns", "essential.centreGap", 120)
	shown, gap = Gap()
	assert(shown and math.abs(gap - 120 * s) <= near, string.format("a gap set by hand, which Apply keeps, is the one drawn, got %.1f", gap / s))
	assert(#env._errors == 0, tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

print("setup birg window ok")
