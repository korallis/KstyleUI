-- test-setup-birg.lua: Birg is setup's fifth card (the Birg build specification, step 29). On the ten test screens, at the automatic and the shipped Interface size and the game's UI scale, at window scale 1 and 0.65, with either HUD style picked and the pictures big, small or off, the Birg card shows its name, its note and its picture inside the card, the window stays on screen, and pointing at it shows its Medallions picture, no narrower than measured at each size (440 or more at Auto and window scale 1; about 375 at 16/19 on 1080 lines, accepted), with a hint that Birg always uses Medallions (on wide screens too), or its own diagram as Apply and its settings bundle leave it (its places at 16:9, its five accented pieces with the power orb on the axis, the essential cooldowns split into two flanks round the centre gap and the framed utility tray, its story slot top left); a click never writes the HUD style; the HUD style step, the summary and Apply use Medallions for Birg, and picking Frames returns the layout to DPS; every step draws on its first show with Birg picked; each picture path names a shipped file.
local W = dofile("Tools/regression/widget_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local Fake = dofile("Tools/regression/addons_fake.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Scene = Common.Scene
local Guard = dofile("Tools/render/guard.lua")

local ADDON = "Interface\\AddOns\\KstyleUI\\"
local SMALL = ADDON .. "Media\\Textures\\LayoutMedallionsBirg.tga"
local BIG = ADDON .. "Media\\Textures\\Setup\\MedallionsBirg.blp"
local SLACK = 0.5
local ORB_KEY = "actionbars.crest"
local NOTE = "One line across the middle: you, a power orb and your target. Bars hide until pointed at; cooldowns wait in a tray below."

local function Boot(screen, locale)
	rawset(_G, "RENDER_SCREEN", { width = screen[1], height = screen[2], uiScale = screen.uiScale or 768 / 1080, size = screen.size })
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

local function Inside(inner, outer, slack)
	slack = slack or SLACK
	return inner:GetLeft() >= outer:GetLeft() - slack and inner:GetRight() <= outer:GetRight() + slack
		and inner:GetBottom() >= outer:GetBottom() - slack and inner:GetTop() <= outer:GetTop() + slack
end

-- Pixel(frame, height): one physical pixel in the frame's units on a screen that many pixels tall; snapping to pixels
-- can carry a row of five cards one pixel past the page, into the window's padding.
local function Pixel(frame, height)
	return 768 / (height * frame:GetEffectiveScale())
end

-- OnDisk(path): the file a texture path names, read from the repository as the client reads it from the addon folder.
local function OnDisk(path)
	assert(path:sub(1, #ADDON) == ADDON, "a setup picture lives in the addon's folder: " .. path)
	local file = io.open((path:sub(#ADDON + 1):gsub("\\", "/")), "rb")
	if file then file:close() end
	return file ~= nil
end

-- Lit(cards): the key of the one card setup shows as picked.
local function Lit(cards)
	local lit
	for key, card in pairs(cards) do
		if card.selected then
			assert(not lit, "one card is picked, not " .. tostring(lit) .. " and " .. key)
			lit = key
		end
	end
	return lit
end

-- 1. The card at every size the setup renders ----------------------------------------------------------------------

-- picture: the big picture's measured width at each window scale the case checks with Big pictures, so a further loss fails.
local CASES = {
	{ 1280, 720, size = "auto", picture = { [1] = 467, [0.65] = 475 } }, { 1366, 768, size = "auto", picture = { [1] = 459 } },
	{ 1920, 1080, size = "auto", picture = { [1] = 456, [0.65] = 274 } }, { 2560, 1440, size = "auto", picture = { [1] = 460 } },
	{ 3440, 1440, size = "auto", picture = { [0.65] = 262 } }, { 3840, 1080, size = "auto", picture = { [1] = 456 } },
	{ 5120, 1440, size = "auto", picture = { [0.65] = 463 } }, { 3840, 2160, size = "auto", picture = { [1] = 476 } },
	{ 2383, 1540, size = "auto", picture = { [0.65] = 252 } }, { 3456, 2234, size = "auto", picture = { [1] = 469 } },
	{ 1280, 720, picture = { [0.65] = 476 } }, { 1920, 1080, picture = { [1] = 375 } }, { 2383, 1540, picture = { [0.65] = 252 } },
	{ 1280, 720, uiScale = 1, picture = { [1] = 475 } }, { 1920, 1080, uiScale = 0.64, picture = { [0.65] = 299 } },
}
-- What Apply wears for Birg, in reference units: the essential cooldowns' four 32-unit icons split two and two round a
-- 200-unit centre gap, the utility tray's eight framed icons (477 x 62), and the orb, 98 units at the Minimal look.
local FLANK, GAP, TRAY, ORB = { 64, 32 }, 200, { 477, 62 }, 98
for i, screen in ipairs(CASES) do
	local label = screen[1] .. "x" .. screen[2] .. (screen.size and " Auto" or " 16/19") .. "@" .. string.format("%.2f", screen.uiScale or 768 / 1080)
	local env, K = Boot(screen)
	local Layouts, L = K.Setup.Layouts, K.L
	assert(K.Setup.Open())
	local panel = K.Setup.window
	local card, preview = panel.cards.Birg, panel.preview
	assert(card and card.layout == "Birg", label .. ": the layout step has a Birg card")
	-- 1280x720 and 1920x1080 at Auto check every combination; the other cases one HUD style each and each picture
	-- mode at one window scale, alternating, to stay inside the CPU budget.
	local full = i == 1 or i == 3
	local odd = i % 2 == 1
	for _, style in ipairs(full and { "medallions", "frames" } or { odd and "frames" or "medallions" }) do
		for m, mode in ipairs({ "big", "small", "off" }) do
			for _, scale in ipairs(full and { 1, 0.65 } or { (m % 2 == 1) == odd and 0.65 or 1 }) do
				local what = string.format("%s, %s picked, pictures %s, window at %s", label, style, mode, scale)
				local choice = K.Setup.Choice()
				choice.hudStyle, choice.layout = style, "DPS"
				K.Options.Write("Setup", "layoutPictures", mode ~= "off")
				K.Options.Write("Setup", "bigPictures", mode == "big")
				K.Layout.Set("setup.window", "scale", scale)
				K.Setup.Go(3)
				Settle(env)
				-- Five cards in one row, the same width, inside the page; Birg's name and note inside its card.
				local names, width = Layouts.Names(), card:GetWidth()
				names[#names + 1] = K.Setup.LIGHT
				assert(#names == 5, what .. ": five cards")
				for n, name in ipairs(names) do
					local other = panel.cards[name]
					assert(other:IsVisible() and math.abs(other:GetWidth() - width) <= SLACK and math.abs(other:GetTop() - card:GetTop()) <= SLACK, what .. ": the " .. name .. " card stands in the row at Birg's width")
					local page = panel.pages[3]
					assert(Inside(other, page, Pixel(page, screen[2]) + SLACK), what .. ": the " .. name .. string.format(" card is inside the page: %.2f..%.2f x %.2f..%.2f in %.2f..%.2f x %.2f..%.2f", other:GetLeft(), other:GetRight(), other:GetBottom(), other:GetTop(), page:GetLeft(), page:GetRight(), page:GetBottom(), page:GetTop()))
					if n > 1 then assert(other:GetLeft() >= panel.cards[names[n - 1]]:GetRight() - SLACK, what .. ": the " .. name .. " card follows " .. names[n - 1]) end
				end
				assert(names[4] == "Birg" and card:GetLeft() > panel.cards.Healer:GetRight(), what .. ": Birg is the fourth card, after Healer and before Light")
				assert(card.title:IsVisible() and card.title:GetText() == L["Birg"] and Layouts.Label("Birg") == L["Birg"], what .. ": the card is named Birg")
				assert(card.note:IsVisible() and card.note:GetText() == L[NOTE] and Layouts.Note("Birg") == L[NOTE], what .. ": the card shows Birg's note")
				assert(Inside(card.title, card) and Inside(card.note, card), what .. ": the name and note sit inside the card")
				assert(card.note:GetBottom() >= card:GetBottom() + K.Widgets.Snap(card, K.Tokens.Size("gapLarge")) - SLACK, what .. ": the note keeps the card's pad below it")
				-- The small picture is always the Medallions one; the big ones load only on the big preview.
				if mode == "small" then
					local picture = card.picture
					assert(picture:IsVisible() and picture:GetTexture() == SMALL, what .. ": the card shows the Medallions Birg picture whatever HUD style is picked, got " .. tostring(picture:GetTexture()))
					assert(Inside(picture, card) and math.abs(picture:GetWidth() / picture:GetHeight() - 2) < 0.05 and math.abs(picture:GetWidth() - panel.cards.DPS.picture:GetWidth()) <= SLACK and math.abs(picture:GetHeight() - panel.cards.DPS.picture:GetHeight()) <= SLACK and picture:GetWidth() >= 0.9 * width, what .. string.format(": the picture fills the card at 2:1, inside it, as large as the DPS picture: %.2f x %.2f in a card %.2f wide, %.2f..%.2f in %.2f..%.2f", picture:GetWidth(), picture:GetHeight(), width, picture:GetLeft(), picture:GetRight(), card:GetLeft(), card:GetRight()))
					assert(card.title:GetTop() <= picture:GetBottom() + SLACK, what .. ": the name sits under the picture")
					assert(panel.layoutHint:GetText():find("Birg always uses Medallions", 1, true), what .. ": the step says Birg's picture is Medallions")
				else
					assert(not card.picture:IsShown() and card.picture:GetTexture() == nil, what .. ": the small picture neither shows nor loads")
				end
				W.Enter(card)
				if mode == "big" then
					assert(preview.picture:IsVisible() and preview.picture:GetTexture() == BIG, what .. ": pointing at Birg shows its Medallions picture, got " .. tostring(preview.picture:GetTexture()))
					-- 440 wide at Auto and window scale 1, as test-setup-first-run checks. At window scale 0.65, and at 16/19 on 1080
					-- and 1440 lines, the reading floor keeps the notes' text at its size, so the cards grow and the picture shrinks
					-- (375 wide at 16/19 at scale 1; 401 with staging's four cards): the measured width is the floor.
					local least = screen.picture[scale]
					assert(least and (least >= 440 or not (scale == 1 and screen.size == "auto")), what .. ": a measured width, 440 or more at Auto and window scale 1")
					assert(preview:GetWidth() >= least and math.abs(preview:GetWidth() / preview:GetHeight() - 16 / 9) < 0.02 and Inside(preview, panel.pages[3], Pixel(preview, screen[2]) + SLACK), what .. ": the picture is " .. least .. " wide or more, 16:9, inside the page: " .. preview:GetWidth())
					assert(panel.previewName:GetText():find("Birg", 1, true), what .. ": the caption names Birg")
					assert(panel.layoutHint:GetText():find("Birg always uses Medallions", 1, true), what .. ": the step says Birg's picture is Medallions, beside the arrangements too: " .. panel.layoutHint:GetText())
				elseif mode == "off" then
					assert(preview:IsVisible() and not preview.picture:IsShown(), what .. ": with pictures off, pointing at Birg draws its diagram")
					local diagram, own = Layouts.Diagram("Birg")
					assert(own == "medallions", what .. ": the diagram draws Birg's own places")
					local accent, lit = {}, {}
					for _, key in ipairs(Layouts.Accent("Birg")) do accent[key] = true end
					local s = preview:GetWidth() / (Layouts.HEIGHT * 16 / 9)
					for _, rect in ipairs(preview.rects) do
						local key = rect.element.key
						if rect:IsShown() then
							assert(rect.role == (accent[key] == true), what .. ": only Birg's accented pieces are, not " .. key)
							if rect.role then lit[key] = true end
							assert(Inside(rect, preview), what .. ": " .. key .. " lies inside the diagram")
						end
						if key == "unitframes.player" or key == "unitframes.target" then
							local w = Layouts.Footprint("Birg", key, Layouts.ASPECTS[1], "medallions")
							local l = Layouts.Rect({ width = w, height = 1 }, diagram[key], Layouts.HEIGHT * 16 / 9, Layouts.HEIGHT)
							local dw = Layouts.Footprint("DPS", key)
							local dl = Layouts.Rect({ width = dw, height = 1 }, Layouts.Get("DPS")[key], Layouts.HEIGHT * 16 / 9, Layouts.HEIGHT)
							assert(math.abs(rect:GetLeft() - preview:GetLeft() - l * s) <= Pixel(preview, screen[2]) + SLACK and math.abs(l - dl) * s > 4 * Pixel(preview, screen[2]), what .. ": " .. key .. " stands at Birg's own place, not DPS's")
						end
					end
					-- The crest is Action Bars' own element, not one of Layouts.ELEMENTS: the diagram draws it as the orb.
					local orb, near = preview.orb, 2 * Pixel(preview, screen[2]) + SLACK
					local function Near(value, units) return math.abs(value - units * s) <= near end
					assert(orb:IsShown() and orb.role and Inside(orb, preview), what .. ": the power orb is drawn and accented")
					assert(Near(orb:GetWidth(), ORB) and Near(orb:GetHeight(), ORB), what .. string.format(": the orb is %d units across, got %.1f", ORB, orb:GetWidth() / s))
					assert(Near((orb:GetLeft() + orb:GetRight()) / 2 - preview:GetLeft(), Layouts.HEIGHT * 8 / 9) and Near((orb:GetBottom() + orb:GetTop()) / 2 - preview:GetBottom(), Layouts.Metric("Birg", "axis")), what .. ": the orb sits on the axis, mid-screen")
					lit[ORB_KEY] = true
					for key in pairs(accent) do assert(lit[key], what .. ": Birg's " .. key .. " is accented") end
					local left, right, tray
					for _, rect in ipairs(preview.rects) do
						if rect.element.key == "cooldowns.essential" then left = rect elseif rect.element.key == "cooldowns.utility" then tray = rect end
					end
					right = preview.flank
					assert(left:IsShown() and right:IsShown(), what .. ": the essential cooldowns are drawn as two flanks")
					for _, flank in ipairs({ left, right }) do
						assert(Near(flank:GetWidth(), FLANK[1]) and Near(flank:GetHeight(), FLANK[2]), what .. string.format(": each flank is %d x %d units, got %.1f x %.1f", FLANK[1], FLANK[2], flank:GetWidth() / s, flank:GetHeight() / s))
					end
					assert(Near(right:GetLeft() - left:GetRight(), GAP) and math.abs(left:GetBottom() - right:GetBottom()) <= SLACK, what .. string.format(": the flanks stand level round a %d-unit gap, got %.1f", GAP, (right:GetLeft() - left:GetRight()) / s))
					assert(Near((left:GetLeft() + right:GetRight()) / 2 - preview:GetLeft(), Layouts.HEIGHT * 8 / 9), what .. ": the flanks are centred")
					assert(Near(tray:GetWidth(), TRAY[1]) and Near(tray:GetHeight(), TRAY[2]), what .. string.format(": the tray is the framed %d x %d, got %.1f x %.1f", TRAY[1], TRAY[2], tray:GetWidth() / s, tray:GetHeight() / s))
					assert(lit["unitframes.player"] and lit["unitframes.target"] and lit["cooldowns.utility"] and lit["auras.buffs"], what .. ": the line frames, the tray and the corner buffs are accented")
					local slot = preview.slot
					assert(slot:IsShown() and slot:GetLeft() - preview:GetLeft() < preview:GetWidth() / 4 and preview:GetTop() - slot:GetTop() < preview:GetHeight() / 8, what .. ": Birg's story slot is outlined top left")
				end
				W.Leave(card)
				-- A click picks Birg and leaves the HUD style alone.
				W.Click(card)
				assert(choice.layout == "Birg" and choice.hudStyle == style and not choice.light, what .. ": the click picks Birg and keeps the HUD style picked")
				assert(Lit(panel.cards) == "Birg", what .. ": the Birg card shows as picked")
				local x, y, w, h = Scene.Rect(env, panel)
				assert(x >= -SLACK and y >= -SLACK and x + w <= 1080 * screen[1] / screen[2] + SLACK and y + h <= 1080 + SLACK, what .. string.format(": the window stays on screen, at %.1f, %.1f, %.1f x %.1f", x, y, w, h))
				if full and scale == 0.65 or not full then
					local findings = Guard.Check(Scene.Build(env))
					assert(#findings == 0, what .. ": " .. tostring(findings[1] and (findings[1].kind .. " " .. findings[1].subject)))
				end
				for _, path in ipairs({ card.picture:GetTexture(), preview.picture:GetTexture() }) do
					assert(OnDisk(path), what .. ": " .. path .. " is a shipped file")
				end
			end
		end
	end
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	panel:Close()
	Settle(env)
	assert(preview.picture:GetTexture() == nil, label .. ": closing setup releases Birg's picture")
	collectgarbage("collect")
end
assert(OnDisk(SMALL) and OnDisk(BIG), "both Birg pictures ship")

-- Every locale fits Birg's name and note at the smallest window --------------------------------------------------

for _, locale in ipairs({ "deDE", "frFR", "esES", "zhCN" }) do
	local env, K = Boot({ 1280, 720, size = "auto" }, locale)
	assert(K.Setup.Open())
	local panel = K.Setup.window
	K.Options.Write("Setup", "bigPictures", false)
	K.Layout.Set("setup.window", "scale", 0.65)
	K.Setup.Go(3)
	Settle(env)
	local card = panel.cards.Birg
	assert(card.title:GetText() == K.L["Birg"] and card.note:GetText() == K.L[NOTE] and Inside(card.note, card), locale .. ": Birg's name and note sit in the card")
	local findings = Guard.Check(Scene.Build(env))
	assert(#findings == 0, locale .. ": " .. tostring(findings[1] and (findings[1].kind .. " " .. findings[1].subject)))
	assert(#env._errors == 0, locale .. ": " .. tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

-- 2. Birg brings Medallions: the HUD style step, the pictures, the summary and Apply ----------------------------------

do
	local env, K = Boot({ 1920, 1080, size = "auto" })
	local choice
	local function Picture(name) return ADDON .. "Media\\Textures\\Setup\\" .. name .. ".blp" end
	assert(K.Setup.Open())
	local panel = K.Setup.window
	local hint = "Birg is a Medallions layout, so picking Frames returns your layout to DPS."
	K.Setup.Go(2)
	Settle(env)
	W.Click(panel.styleCards.frames)
	choice = K.Setup.Choice()
	assert(choice.hudStyle == "frames" and Lit(panel.styleCards) == "frames", "Frames is picked on the HUD style step")
	assert(not panel.styleHint:GetText():find(hint, 1, true), "with a role picked, the step says nothing of Birg")
	K.Setup.Go(3)
	Settle(env)
	assert(panel.preview.picture:GetTexture() == Picture("FramesDPS"), "DPS shows in Frames")
	W.Click(panel.cards.Birg)
	assert(choice.layout == "Birg" and choice.hudStyle == "frames", "Birg picked from a Frames choice leaves the choice's HUD style alone")
	assert(panel.preview.picture:GetTexture() == Picture("MedallionsBirg"), "the layout step shows Birg in Medallions")
	W.Enter(panel.cards.Tank)
	assert(panel.preview.picture:GetTexture() == Picture("FramesTank"), "pointing at a role shows it in the HUD style picked")
	W.Leave(panel.cards.Tank)
	assert(panel.preview.picture:GetTexture() == Picture("MedallionsBirg"), "leaving shows Birg again")
	K.Options.Write("Setup", "bigPictures", false)
	Settle(env)
	assert(panel.cards.Birg.picture:GetTexture() == SMALL and panel.cards.DPS.picture:GetTexture():find("LayoutFramesDPS.tga", 1, true), "the small pictures: Birg in Medallions beside the roles in Frames")
	K.Options.Write("Setup", "bigPictures", true)
	-- The HUD style step shows the style Birg applies and says what Frames would do.
	K.Setup.Go(2)
	Settle(env)
	assert(Lit(panel.styleCards) == "medallions", "with Birg picked, the HUD style step shows Medallions picked")
	assert(panel.styleHint:GetText():find(hint, 1, true), "and says that Frames returns the layout to DPS")
	local findings = Guard.Check(Scene.Build(env))
	assert(#findings == 0, "the HUD style step with Birg's line: " .. tostring(findings[1] and (findings[1].kind .. " " .. findings[1].subject)))
	-- The summary names Medallions and shows Birg.
	K.Setup.Go(5)
	Settle(env)
	local text = panel.summary:GetText()
	assert(text:find("HUD style: Medallions.", 1, true) and text:find("Layout: Birg.", 1, true), "the summary names Medallions and Birg: " .. text)
	assert(panel.summaryPreview.picture:GetTexture() == Picture("MedallionsBirg") and panel.summaryLayout.cap.label:GetText():upper():find("BIRG", 1, true), "the summary shows Birg's Medallions picture: " .. tostring(panel.summaryPreview.picture:GetTexture()) .. ", " .. tostring(panel.summaryLayout.cap.label:GetText()))
	-- Frames on the HUD style step returns the layout to DPS.
	K.Setup.Go(2)
	Settle(env)
	W.Click(panel.styleCards.frames)
	assert(choice.layout == "DPS" and choice.hudStyle == "frames" and Lit(panel.styleCards) == "frames", "picking Frames with Birg picked returns the layout to DPS")
	assert(not panel.styleHint:GetText():find(hint, 1, true), "the Birg line goes with Birg")
	K.Setup.Go(3)
	Settle(env)
	assert(Lit(panel.cards) == "DPS" and panel.preview.picture:GetTexture() == Picture("FramesDPS"), "the layout step shows DPS in Frames")
	K.Setup.Go(5)
	Settle(env)
	text = panel.summary:GetText()
	assert(text:find("HUD style: Frames.", 1, true) and text:find("Layout: DPS.", 1, true), "the summary names Frames and DPS: " .. text)
	-- Medallions with Birg picked keeps Birg; Light and back leaves the HUD style alone.
	K.Setup.Go(3)
	Settle(env)
	W.Click(panel.cards.Birg)
	K.Setup.Go(2)
	Settle(env)
	W.Click(panel.styleCards.medallions)
	assert(choice.layout == "Birg" and choice.hudStyle == "medallions", "picking Medallions with Birg picked keeps Birg")
	W.Click(panel.styleCards.frames)
	K.Setup.Go(3)
	Settle(env)
	W.Click(panel.cards.Birg)
	W.Click(panel.cards.Light)
	assert(choice.light and choice.layout == "DPS" and choice.hudStyle == "frames", "Light after Birg uses DPS's places in the HUD style picked")
	W.Click(panel.cards.Birg)
	assert(not choice.light and choice.layout == "Birg" and choice.hudStyle == "frames", "Birg after Light")
	-- Apply wears Medallions and Birg.
	K.Setup.Go(5)
	Settle(env)
	W.Click(panel.apply)
	Settle(env)
	assert(K.Options.Read("HudStyle", "style") == "medallions" and K.Options.Read("Layout", "preset") == "Birg", "Apply of Birg picked from Frames wears Medallions and Birg")
	assert(choice.hudStyle == "frames", "Apply leaves the choice as picked")
	-- The preset browser lists Birg by its name.
	local listed
	for _, entry in ipairs(K.Profiles.Presets()) do
		if entry.value == "Birg" then listed = entry.label end
	end
	assert(listed == K.L["Birg"], "New profile from a preset lists Birg")
	assert(#env._errors == 0, tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

-- 3. First show: every step reached by Next draws, with Birg picked from a Frames choice, pictures big, small or off ----

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local STEPS = { "Welcome", "HUD style", "Layout", "Modules", "Your addons", "Summary" }
for _, screen in ipairs({ { 1280, 720 }, { 1920, 1080 } }) do
	for _, mode in ipairs({ "big", "small", "off" }) do
		local label = screen[1] .. "x" .. screen[2] .. ", pictures " .. mode
		local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, screen[1], screen[2], Fake.Install)
		K.Motion.SetLevel("full")
		K.Options.Write("Setup", "layoutPictures", mode ~= "off")
		K.Options.Write("Setup", "bigPictures", mode == "big")
		assert(K.Setup.Open(true))
		local panel = K.Setup.window
		for step = 1, #STEPS do
			if step > 1 then W.Click(panel.next) end
			assert(K.Setup.Step() == step, label .. ": Next reaches " .. STEPS[step])
			if step == 2 then W.Click(panel.styleCards.frames) end
			if step == 3 then
				local card = panel.cards.Birg
				W.Click(card)
				assert(K.Setup.Choice().layout == "Birg" and card.title:IsVisible() and card.note:IsVisible(), label .. ": Birg is picked and shows its name and note")
				if mode == "small" then
					assert(card.picture:IsVisible() and card.picture:IsRectValid() and card.picture:GetTexture() == SMALL, label .. ": Birg's picture draws on its first show")
				elseif mode == "big" then
					assert(panel.preview.picture:IsVisible() and panel.preview.picture:IsRectValid() and panel.preview.picture:GetTexture() == BIG, label .. ": Birg's big picture draws on its first show")
				else
					local placed = 0
					for _, rect in ipairs(panel.preview.rects) do
						if rect:IsVisible() and rect:IsRectValid() then placed = placed + 1 end
					end
					assert(placed > 0 and panel.preview.slot:IsVisible(), label .. ": Birg's diagram places its blocks and slot as it shows")
				end
			end
			local undrawn = Undrawn(panel, {})
			assert(#undrawn == 0, label .. ": on " .. STEPS[step] .. "'s first show with Birg picked, " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or undrawn[1]:GetAtlas() or "a colour fill")))
		end
		assert(panel.summary:GetText():find("HUD style: Medallions.", 1, true), label .. ": the summary names Medallions")
		assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
		collectgarbage("collect")
	end
end

print("setup birg ok")
