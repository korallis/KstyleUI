-- Window.lua: the setup, with HUD and layout pictures (each diagram piece shown before it is anchored, one big picture per layout, a layout with a HUD style of its own, Birg, always shown and applied in it, its diagram drawn as Apply and its settings bundle leave it, the orb and the split cooldown flanks included, and the arrangements on wide screens, beside the picture or, where the picture has reached its widest and the column outgrows it, hung under the hint with the window grown to hold them, the caption wrapped where one would leave its column), the Looks, the controls, the interface size, module and detected-addon choices and the Apply summary; card titles stay inside their cards (shrunk in whole points past the reading floor, then cut short), the window refits when the Interface size changes, the HUD style step gives back the fifth card's height (to the four-card window's) where it would run off the screen, and the layout thumbnails load only while their step shows.
local _, ns = ...

local Setup = ns.Setup
local Layouts = Setup.Layouts
local Widgets, Tokens, Scale = ns.Widgets, ns.Tokens, ns.Scale
local L = ns.L
local max, min = math.max, math.min

local WIDTH, HEIGHT = 760, 572
local SHORT_HEIGHT = 540
local STEPS = 5
local STRIP_HEIGHT = 32
local FOOTER_HEIGHT = 28
local CARD_HEIGHT = 120
local STYLE_PICTURE_SHARE = 0.5
local WELCOME_LABEL_BAND = 26
local REFERENCE_HEIGHT = ns.Setup.Layouts.HEIGHT
local REFERENCE_WIDTH = REFERENCE_HEIGHT * 16 / 9
local LABEL_ROOM = 2
local LABEL_FLOOR = 8
local PREVIEW_FALLBACK, LEGEND_WIDTH = 260, 240
local ROW_HEIGHT = 44
local NOTE_SIZE = 11
local LAYOUT_PICTURE_WIDTH, LAYOUT_PICTURE_HEIGHT = 180, 90
local LAYOUT_PICTURE_PATH = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\Layout"
local BIG_PICTURE_PATH = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\Setup\\"
local ARRANGEMENTS = {
	{ value = "centred", picture = "Centred", label = L["Centred"], note = L["The HUD stays in the middle, at the HUD width."] },
	{ value = "spread", picture = "Spread", label = L["Spread"], note = L["The side columns move out to your screen's edges."] },
}
local ROWS_PER_COLUMN = 8
local HEADER_HEIGHT = 32
local ELEMENT_ALPHA, ROLE_ALPHA = 0.22, 0.5
local SLOT_FILL, SLOT_EDGE = 0.08, 0.7
local WINDOW_KEY = "setup.window"
local WINDOW_POSITION = { anchor = "CENTER", x = 0, y = 40 }
local SKIP_IN_PREVIEW = { ["groupframes.raid"] = true }
local ORB = { key = "actionbars.crest", label = L["Power orb"], short = L["Crest"] }
local STORY = { label = L["Story rail"], short = L["Quests"] }
local LIGHT_NOTE = L["Only the modules you pick, each panel placed once at size 100%. Your Edit Mode layout stays as it is."]
local STEP_LABELS = { L["Welcome"], L["HUD style"], L["Layout"], L["Modules"], L["Summary"] }
local STYLES = {
	{ value = "medallions", label = L["Medallions"], note = L["Round portraits on your unit frames and a hub in the middle of one long action slab."], picture = "hudStyleMedallions" },
	{ value = "frames", label = L["Frames"], note = L["Your health and resource on the player frame above the action bars."], picture = "hudStyleFrames" },
}

local panel
local step, reached, applied, open = 0, 1, false, false
local laidOutStep

local function gap(name)
	return Widgets.Snap(panel, Tokens.Size(name))
end

local function Big()
	local setup = ns.Store.Module("Setup")
	return setup.layoutPictures and setup.bigPictures
end

local function Wide()
	return Big() and (Scale.Origin() > 0 or Scale.Band() > 0)
end

local function StyleOf(name)
	return Layouts.StyleFor(name) or Setup.Choice().hudStyle
end

local function BigPicture(name, style)
	style = style or StyleOf(name)
	return BIG_PICTURE_PATH .. style:sub(1, 1):upper() .. style:sub(2) .. name .. ".blp"
end

local function GuidePlaced()
	if Setup.Choice().modules.Skins ~= true then
		return false
	end
	local ok, skins = pcall(ns.Store.Module, "Skins")
	if not ok or type(skins) ~= "table" then
		return true
	end
	local rested, zygor = skins.restedXP, skins.zygor
	local function On(entry)
		return type(entry) == "table" and entry.enabled ~= false and entry.rail ~= false
	end
	if On(rested) or On(zygor) then
		return true
	end
	return type(rested) ~= "table" and type(zygor) ~= "table"
end

local function GuideStep()
	return applied and Setup.GuideLoaded() and not GuidePlaced()
end

local function FullWhy(choices, full, known)
	if not known then
		return L["Edit Mode's layouts could not be read. Press Try again."]
	elseif not full then
		return L["An account layout slot is free now. Press Try again."]
	elseif ns.Store.Module("Setup").replaceLayout then
		return L["All account layouts are in use. Choose Replace this one, then Apply."]
	end
	return L["All %d account layouts are in use. Delete one in Edit Mode, then try again."]:format(#choices - 1)
end

local NO_RESULT = { state = "none", notes = {} }

local function LastResult()
	local EditMode = Setup.EditMode
	if not EditMode or Setup.Choice().light then
		return NO_RESULT
	end
	return EditMode.Last()
end

local function EditModeText(choices, full, known)
	local EditMode = Setup.EditMode
	local last = LastResult()
	local lines = {}
	if last.state ~= "none" and (applied or last.state == "failed") then
		if last.state == "waiting" then
			lines[1] = string.format(L["Edit Mode: %s is written when combat ends."], last.layout)
		elseif last.state == "failed" then
			lines[1] = string.format(L["Edit Mode did not take %s. %s"], last.layout, last.full and FullWhy(choices, full, known) or last.why)
		else
			lines[1] = string.format(#last.notes > 0 and L["Edit Mode: %s is your active layout, with the quest tracker in the story rail."] or L["Edit Mode: %s is your active layout, with the quest tracker in the story rail and Blizzard's tracked buffs around your hands."], last.layout)
			for _, note in ipairs(last.notes) do
				lines[#lines + 1] = EditMode.Note(note)
			end
			if #last.notes > 0 then
				lines[#lines + 1] = EditMode.Step()
			end
		end
	end
	if GuideStep() then
		lines[#lines + 1] = L["RestedXP: drag its guide where you want it; Window skins place it only with their RestedXP guide card on."]
	end
	return #lines > 0 and table.concat(lines, "\n") or nil
end

local function StepsLeft()
	local last = LastResult()
	local steps = GuideStep() and 1 or 0
	if last.state == "failed" then
		steps = steps + 1
	elseif last.state == "written" then
		steps = steps + #last.notes
	end
	return steps
end

local function SummaryTitle()
	if not applied then
		return L["Ready to apply"]
	end
	local steps = StepsLeft()
	if steps == 1 then
		return L["Applied, with one step left"]
	elseif steps > 1 then
		return string.format(L["Applied, with %d steps left"], steps)
	end
	return L["Applied"]
end

local function Refused()
	local last = LastResult()
	return applied and last.state == "failed" and last.full == true and ns.Store.Module("Setup").replaceLayout == true
end

local function Manager()
	local settings = CooldownViewerSettings
	return type(settings) == "table" and type(settings.ShowUIPanel) == "function" and settings or nil
end

local function RefreshEditMode()
	local choices, full, known = Setup.EditMode.Replacements()
	local text = EditModeText(choices, full, known)
	local last = LastResult()
	panel.editMode:SetShown(text ~= nil)
	panel.editMode:SetText(text or "")
	panel.retry:SetShown(text ~= nil and (last.state == "failed" or (last.state == "written" and #last.notes > 0)))
	panel.manager:SetShown(text ~= nil and last.state == "written" and #last.notes > 0 and Manager() ~= nil)
	panel.replace:SetOptions(choices)
	panel.replace:SetValue(Setup.Choice().replaceLayout or "", true)
	panel.replace:SetShown(full and ns.Store.Module("Setup").replaceLayout and not Setup.Choice().light and (not applied or Refused()))
	if step == STEPS then
		panel.summaryStatus.cap:SetText(SummaryTitle())
	end
end

local function Select(cards, value)
	for key, card in pairs(cards) do
		card.selected = key == value
		card:Paint()
	end
end

local FitStyles, PlaceSummary, PlaceLayouts, PlaceModules

function Setup.RestyleText(frame, skip)
	if frame == skip then return end
	if frame:GetObjectType() == "EditBox" then Widgets.StyleText(frame, "body") end
	for _, text in ipairs({ frame:GetRegions() }) do
		if text:GetObjectType() == "FontString" then Widgets.StyleText(text) end
	end
	for _, child in ipairs({ frame:GetChildren() }) do Setup.RestyleText(child, skip) end
end

local function Refresh()
	local choice = Setup.Choice()
	panel.addons:Sync()
	for name, toggle in pairs(panel.toggles) do toggle:SetValue(choice.modules[name] == true, true) end
	panel.back:SetShown(step > 1)
	panel.skip:SetShown(step == 1)
	panel.next:SetShown(step < STEPS)
	local refused = Refused()
	panel.apply:SetShown(step == STEPS and (not applied or refused))
	panel.reload:SetShown(step == STEPS and applied and not refused)
	panel.later:SetShown(step == STEPS and applied and not refused)
	Select(panel.cards, Setup.Shown(choice))
	Select(panel.styleCards, StyleOf(choice.layout))
	local arrangement = choice.arrangement or Scale.Arrangement()
	if Wide() then Select(panel.arrangeCards, arrangement) end
	local opening, leaving = laidOutStep == nil, laidOutStep ~= step and laidOutStep
	laidOutStep = step
	if opening or panel.pages[2]:IsVisible() then FitStyles() end
	if opening or leaving == 3 or panel.pages[3]:IsVisible() then
		PlaceLayouts()
		if not panel.preview.hovered then panel.preview:Draw(Setup.Shown(choice)) end
	end
	local note = choice.light and L["Light setup: only the modules you switch on here are turned on. Every other module is turned off."]
		or ns.Store.Module("Integrations").notices and L["On uses KstyleUI; Off keeps your other addon for that feature."]
		or L["Every module starts on. Turn off any you do not want."]
	if panel.moduleNote:GetText() ~= note then
		panel.moduleNote:SetText(note)
		if panel.pages[4]:IsVisible() then PlaceModules() end
	end
	if step == STEPS then
		local on, off = {}, {}
		for _, entry in ipairs(Setup.PICKER) do
			if Setup.Available(entry.name) then
				local list = choice.modules[entry.name] and on or off
				list[#list + 1] = entry.label
			end
		end
		local style, hudStyle = STYLES[1].label, StyleOf(choice.layout)
		for _, entry in ipairs(STYLES) do
			if entry.value == hudStyle then
				style = entry.label
			end
		end
		local lead = string.format(L["HUD style: %s."], style) .. "\n" .. string.format(L["Layout: %s."], Setup.LayoutLabel(Setup.Shown(choice)))
		local look = Setup.Looks.Get(choice.look or Setup.Looks.Current())
		if ns.Store.Module("Setup").looks then lead = lead .. "\n" .. string.format(L["Look: %s."], look and look.label or L["Your own"]) end
		local controls = Setup.Looks.Get(choice.controls or Setup.Looks.Controls(), Setup.Looks.CONTROLS)
		if Setup.Looks.ControlsShown() then lead = lead .. "\n" .. string.format(L["Controls: %s."], controls and controls.label or L["Your own"]) end
		local size = Setup.Looks.Get(choice.uiScale or Setup.Looks.Size(), Setup.Looks.SIZES)
		lead = lead .. "\n" .. string.format(L["Interface size: %s."], choice.light and L["100%, no automatic fit"] or size and size.label or L["Your own"])
		if Wide() then lead = lead .. "\n" .. string.format(L["Arrangement: %s."], ARRANGEMENTS[arrangement == "spread" and 2 or 1].label) end
		local head = lead .. "\n\n"
		local tail = #off > 0 and "\n" .. L["Off: "] .. table.concat(off, ", ") or ""
		local modules = string.format(L["Modules on: %d of %d."], #on, #on + #off)
		local count = head .. modules
		panel.summaryTexts = { head .. L["On: "] .. (#on > 0 and table.concat(on, ", ") or L["none"]) .. tail, count .. tail, count }
		if ns.Store.Module("Setup").readableNotes then
			panel.summaryTexts[4] = head .. modules
		end
		panel.summary:SetText(panel.summaryTexts[1])
		panel.summaryLayout.cap:SetText(string.format(L["%s layout"], Setup.LayoutLabel(Setup.Shown(choice))))
		local help = not applied and (choice.light and L["Apply switches these modules on or off and places their panels once. It leaves Edit Mode alone, then asks for a reload."]
			or L["Apply switches these modules on or off, moves every element to the layout, then asks for a reload."])
			or not refused and L["Reload the interface to finish. Modules that replace Blizzard's frames need it."] or nil
		local bars = ns.Store.Module("ActionBars")
		if bars.bindingHints ~= false then help = (help and help .. "\n" or "") .. L["Bind keys on the Action Bars page or the Layout Mode toolbar."] end
		panel.summaryHelp:SetText(help or "")
	end
	RefreshEditMode()
	if step == STEPS then
		PlaceSummary()
		panel.summaryPreview:Draw(Setup.Shown(choice))
	end
end

local function Changed()
	applied = false
	Refresh()
end

local function Redraw(frame)
	if not panel:IsVisible() then return end
	if frame == panel.pages[4] then PlaceModules() end
	Widgets.Reanchor(frame)
end

function Setup.Go(target)
	if not panel then
		return false
	end
	target = max(1, min(STEPS, target))
	reached = max(reached, target)
	for i = 1, STEPS do
		panel.steps:SetTabEnabled(i, i <= reached)
	end
	panel.steps:Select(target, true)
	local shown = target ~= step
	if shown then
		local old = panel.pages[step]
		if old then
			old:Hide()
		end
		panel.opts.height = HEIGHT
		Widgets.Size(panel, WIDTH, HEIGHT)
		step = target
		panel.pages[step]:Show()
	end
	Refresh()
	if shown then Redraw(panel.pages[step]) end
	return true
end

function Setup.Step()
	return step
end

local laterTakes = {}

local function TakeLaterRects()
	for scroll, onTaken in pairs(laterTakes) do
		laterTakes[scroll] = nil
		if scroll:IsVisible() then
			scroll:UpdateScrollChildRect()
			onTaken()
		end
	end
end

function Setup.TakeScrollRect(scroll, onTaken)
	scroll:UpdateScrollChildRect()
	onTaken()
	if not scroll:IsVisible() then return end
	if next(laterTakes) == nil then C_Timer.After(0, TakeLaterRects) end
	laterTakes[scroll] = onTaken
end

function Setup.NoteStyle(text)
	local readable = ns.Store.Module("Setup").readableNotes
	Widgets.Fitted(text, not readable and not text.bodyNote)
	text:SetWordWrap(readable or text.bodyNote == true)
	if readable then
		local path, _, flags = Tokens.Font("body")
		Widgets.ApplyFont(text, path, NOTE_SIZE * ns.Theme.FontScale(), flags)
	elseif text.bodyNote then
		Widgets.StyleText(text, "body")
	else
		Widgets.ApplyFont(text, Tokens.NoteFont())
	end
end

local function Paragraph(parent, role, color, width, small)
	local text = small and Widgets.FontString(parent) or Widgets.Text(parent, role, color)
	if small then
		text.bodyNote = small == "body"
		text.Restyle = Setup.NoteStyle
		Widgets.Track(text)
		Setup.NoteStyle(text)
		Widgets.TextColor(text, color)
	end
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetWordWrap(true)
	text:SetWidth(Widgets.Snap(parent, width))
	return text
end

local function WelcomeNote()
	local later = ns.Store.Module("Setup").closeBehaviour == "later"
	local text = later and L["Close or press Escape to set up later. Only Apply changes your interface."]
		or L["Close this window and KstyleUI applies your current picks, which start as the DPS layout with every module on. Keep my UI leaves the game's own interface as it is."]
	if later and ns.Store.Module("ProfileTools").backups then text = text .. " " .. L["A backup is saved before Apply."] end
	return text
end

local function WelcomeSteps(page)
	local addons = #Setup.Choice().addons > 0
	Widgets.SetText(page.caption, addons and L["Five steps"] or L["Four steps"])
	page.list:SetText(L["1. Pick a HUD style: Medallions or Frames."]
		.. "\n" .. L["2. Pick a layout: DPS, Tank, Healer, Birg or Light."] .. "\n" .. L["3. Choose the modules you want."]
		.. "\n" .. (addons and L["4. Choose how KstyleUI works with your addons."] .. "\n" .. L["5. Apply, then reload."] or L["4. Apply, then reload."]))
end

local function BuildClassicWelcome(page)
	local pad = gap("gapLarge")
	local logo = page:CreateTexture(nil, "ARTWORK")
	logo:SetTexture((Tokens.Texture("logoLarge")))
	logo:SetSize(Widgets.Snap(page, 128), Widgets.Snap(page, 128))
	Widgets.Point(logo, "TOPLEFT", page, "TOPLEFT", pad, -pad)
	local title = Widgets.Text(page, "display", "textEmphasis")
	Widgets.Point(title, "TOPLEFT", logo, "TOPRIGHT", gap("gapHuge") * 2, 0)
	title:SetText(L["Welcome to KstyleUI"])
	local body = Paragraph(page, "body", "text", 520)
	Widgets.Point(body, "TOPLEFT", title, "BOTTOMLEFT", 0, -gap("gapLarge"))
	body:SetText(L["This short setup picks a layout and the parts of the interface KstyleUI replaces. You can change everything later in the settings window, and move or resize any element in Layout Mode."])
	local caption = Widgets.Text(page, "caption", "text")
	Widgets.Point(caption, "TOPLEFT", body, "BOTTOMLEFT", 0, -gap("gapHuge"))
	local list = Paragraph(page, "body", "textEmphasis", 520)
	Widgets.Point(list, "TOPLEFT", caption, "BOTTOMLEFT", 0, -gap("gapSmall"))
	page.caption, page.list = caption, list
	WelcomeSteps(page)
	local note = Paragraph(page, "body", "text", 520)
	Widgets.Point(note, "TOPLEFT", list, "BOTTOMLEFT", 0, -gap("gapHuge"))
	note:SetText(L["Close this window and KstyleUI applies your current picks, which start as the DPS layout with every module on. Keep my UI leaves the game's own interface as it is."])
	return title, note
end

local function BuildBrandedWelcome(page)
	local pad, gutter = gap("gapLarge"), gap("gapSmall")
	local width = WIDTH - 2 * Widgets.WindowInset(panel)
	local hero = CreateFrame("Frame", nil, page)
	Widgets.Point(hero, "TOPLEFT", page, "TOPLEFT", 0, 0)
	Widgets.Size(hero, width, 92)
	hero.chrome = Widgets.Chrome(hero, { shape = "tile", fill = "buttonFill", shadow = false })
	local logo = hero:CreateTexture(nil, "ARTWORK")
	logo:SetTexture((Tokens.Texture("logoLarge")))
	Widgets.Size(logo, 72, 72)
	Widgets.Point(logo, "LEFT", hero, "LEFT", pad, 0)
	local title = Widgets.Text(hero, "display", "textEmphasis")
	Widgets.Point(title, "TOPLEFT", hero, "TOPLEFT", 100, -pad)
	title:SetText("KstyleUI")
	local version = Widgets.Text(hero, "caption", "text")
	Widgets.Point(version, "TOPRIGHT", hero, "TOPRIGHT", -pad, -pad)
	version:SetText(type(ns.VERSION) == "string" and not ns.VERSION:find("@", 1, true) and ns.VERSION or "")
	local body = Paragraph(hero, "body", "text", width - 112)
	Widgets.Point(body, "TOPLEFT", title, "BOTTOMLEFT", 0, -gutter)
	body:SetText(L["Dark forged chrome for the whole game."] .. "\n" .. L["Two HUD styles. One setup. Every screen."])
	local pictures = CreateFrame("Frame", nil, page)
	Widgets.Point(pictures, "TOPLEFT", hero, "BOTTOMLEFT", 0, -gutter)
	local cardWidth = (width - gutter * (#STYLES - 1)) / #STYLES
	local pictureHeight = Widgets.Snap(page, (cardWidth - 2 * pad) * STYLE_PICTURE_SHARE)
	local cardHeight = pad + pictureHeight + WELCOME_LABEL_BAND
	Widgets.Size(pictures, width, cardHeight)
	for i, style in ipairs(STYLES) do
		local card = CreateFrame("Frame", nil, pictures)
		Widgets.Size(card, cardWidth, cardHeight)
		Widgets.Point(card, "TOPLEFT", pictures, "TOPLEFT", (i - 1) * (cardWidth + gutter), 0)
		card.chrome = Widgets.Chrome(card, { shape = "tile", fill = "buttonFill", shadow = false })
		local picture = card:CreateTexture(nil, "ARTWORK")
		picture:SetTexture((Tokens.Texture(style.picture)))
		Widgets.Size(picture, cardWidth - 2 * pad, pictureHeight)
		Widgets.Point(picture, "TOP", card, "TOP", 0, -pad)
		local label = Widgets.Text(card, "caps", "capsGold")
		Widgets.CapsSize(label)
		Widgets.Point(label, "BOTTOM", card, "BOTTOM", 0, gutter)
		Widgets.SetText(label, style.label)
	end
	local features = Paragraph(page, "body", "text", width * 0.51 - pad)
	Widgets.Point(features, "TOPLEFT", pictures, "BOTTOMLEFT", pad, -gap("gapLarge"))
	features:SetText(L["Pixel-perfect from laptop to ultrawide."] .. "\n"
		.. L["DPS, Tank, Healer and Birg layouts."] .. "\n"
		.. L["Unit frames, nameplates, raids, bags, tooltips, meter and skins."] .. "\n"
		.. L["/kb: bind keys by hovering over a button."] .. "\n"
		.. L["Layout Mode and shareable profiles."] .. "\n"
		.. L["Every module optional. Make it yours."])
	features:SetSpacing(Widgets.Snap(page, 3))
	local caption = Widgets.Text(page, "caps", "capsGold")
	Widgets.CapsSize(caption)
	Widgets.Point(caption, "TOPLEFT", pictures, "BOTTOMLEFT", width * 0.53, -gap("gapLarge"))
	local list = Paragraph(page, "body", "textEmphasis", width * 0.47 - pad)
	Widgets.Point(list, "TOPLEFT", caption, "BOTTOMLEFT", 0, -gutter)
	local note = Paragraph(page, "body", "text", width - pad * 2)
	Widgets.Point(note, "BOTTOMLEFT", page, "BOTTOMLEFT", pad, gutter)
	note:SetText(L["Close this window and KstyleUI applies your current picks, which start as the DPS layout with every module on. Keep my UI leaves the game's own interface as it is."])
	page.hero, page.pictures, page.features, page.caption, page.list = hero, pictures, features, caption, list
	WelcomeSteps(page)
	page.title, page.note, page.body, page.version = title, note, body, version
	return title, note
end

local function ScrollBar(page, scroll, body)
	local bar = CreateFrame("Frame", nil, page)
	Widgets.Point(bar, "TOPLEFT", scroll, "TOPRIGHT", gap("gapTiny"), 0)
	bar:SetFrameLevel(scroll:GetFrameLevel() + 10)
	local thumb = bar:CreateTexture(nil, "OVERLAY")
	return bar, thumb, function(offset)
		local height, view = body:GetHeight(), scroll:GetHeight()
		Widgets.Size(bar, 2, view)
		Widgets.Point(thumb, "TOPLEFT", bar, "TOPLEFT", 0, -offset * view / height)
		Widgets.Size(thumb, 2, view * view / height)
		return height - view
	end
end

local function BuildWelcome(page)
	local classic = CreateFrame("Frame", nil, page)
	Widgets.Fill(classic, page, 0, 0, 0, 0)
	classic.title, classic.note = BuildClassicWelcome(classic)
	local scroll = CreateFrame("ScrollFrame", nil, page)
	Widgets.Fill(scroll, page, 0, 0, 0, 0)
	scroll:SetClipsChildren(true)
	scroll:EnableMouseWheel(true)
	local branded = CreateFrame("Frame", nil, scroll)
	Widgets.Size(branded, WIDTH - 2 * Widgets.WindowInset(panel), 400)
	scroll:SetScrollChild(branded)
	BuildBrandedWelcome(branded)
	local bar, thumb, PlaceBar = ScrollBar(page, scroll, branded)
	local function ScrollTo(offset)
		offset = Widgets.Snap(scroll, max(0, min(max(0, branded:GetHeight() - scroll:GetHeight()), offset)))
		scroll:SetVerticalScroll(offset)
		bar:SetShown(scroll:IsShown() and PlaceBar(offset) > 1)
	end
	scroll:SetScript("OnMouseWheel", function(_, delta)
		ScrollTo(scroll:GetVerticalScroll() - delta * Widgets.LineHeight(branded.features) * 3)
	end)
	function page:Restyle()
		WelcomeSteps(classic)
		WelcomeSteps(branded)
		thumb:SetColorTexture(Widgets.Rgba("accent", 0.6))
		local shown = ns.Options.Read("Widgets", "general.brandedWelcome") ~= false
		classic:SetShown(not shown)
		scroll:SetShown(shown)
		local active = shown and branded or classic
		panel.welcomeTitle, panel.welcomeNote = active.title, active.note
		classic.note:SetText(WelcomeNote())
		branded.note:SetText(WelcomeNote())
		classic.note:SetShown(self.firstRun)
		branded.note:SetShown(self.firstRun)
		local pad, gutter = gap("gapLarge"), gap("gapSmall")
		local cap = Widgets.LineHeight(branded.caption)
		Widgets.Size(branded.hero, branded.hero:GetWidth(), max(92, pad * 2 + Widgets.LineHeight(branded.title) + gutter + Widgets.WrappedHeight(branded.body, branded.body:GetWidth())))
		local lower = max(Widgets.WrappedHeight(branded.features, branded.features:GetWidth()), cap + gutter + Widgets.WrappedHeight(branded.list, branded.list:GetWidth()))
		local height = branded.hero:GetHeight() + gutter + branded.pictures:GetHeight() + pad + lower + pad
		if branded.note:IsShown() then
			height = height + Widgets.WrappedHeight(branded.note, branded.note:GetWidth()) + gutter
		end
		local rise = 2 * Widgets.Border(panel)
		if self:IsVisible() then
			panel.opts.height = HEIGHT + max(0, math.ceil((panel.opts.height + (shown and height or 0) - scroll:GetHeight() - HEIGHT) / rise - 0.01) * rise)
			Widgets.Size(panel, WIDTH, panel.opts.height)
		end
		Widgets.Size(branded, branded:GetWidth(), max(scroll:GetHeight(), height))
		scroll:UpdateScrollChildRect()
		ScrollTo(0)
	end
	page.scroll, page.branded, page.classic, page.bar, page.thumb = scroll, branded, classic, bar, thumb
	page:HookScript("OnShow", function(self)
		self.firstRun = Setup.IsFirstRun()
		self:Restyle()
	end)
	Widgets.Track(page)
	page.firstRun = Setup.IsFirstRun()
	page:Restyle()
end

local VOWELS = {}
for letter in ("aeiouyAEIOUY\195\164\195\182\195\188\195\132\195\150\195\156\195\160\195\162\195\161\195\169\195\168\195\170\195\171\195\174\195\175\195\173\195\172\195\180\195\179\195\178\195\187\195\185\195\186"):gmatch("[%z\1-\127\194-\244][\128-\191]*") do VOWELS[letter] = true end
local ONSETS = {}
for cluster in ("bl br ch ck cl cr dr fl fr gl gr gn kl kn kr pf ph pl pr qu sch schl schm schn schr schw sp spr st str th tr zw"):gmatch("%a+") do ONSETS[cluster] = true end
local SPLIT_EDGE = 3

local function Breaks(word)
	local letters, out = {}, {}
	for letter in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		if #letter > 2 or letter == "|" then return nil end
		letters[#letters + 1] = letter
	end
	for i = SPLIT_EDGE + 1, #letters - SPLIT_EDGE + 1 do
		local joint = table.concat(letters, "", 1, i - 1):match("ungs$") or table.concat(letters, "", 1, i - 1):match("[hk]eits$")
		if letters[i - 1] == "-" or joint then
			out[#out + 1] = i
		elseif not VOWELS[letters[i]] and letters[i]:match("^[%a\194-\244]") then
			local vowel = i
			while letters[vowel] and not VOWELS[letters[vowel]] do vowel = vowel + 1 end
			local last, start, seen = letters[vowel] and vowel - 1 or 0, vowel - 1, false
			while start > 1 and not VOWELS[letters[start - 1]] and ONSETS[table.concat(letters, "", start - 1, last):lower()] do start = start - 1 end
			for k = 1, i - 1 do seen = seen or VOWELS[letters[k]] == true end
			if last > 0 and start == i and seen and letters[i - 2] ~= "-" and not (letters[i] == "s" and table.concat(letters, "", 1, i):match("ungs$")) then out[#out + 1] = i end
		end
	end
	return letters, out
end

local Card = {}

function Card:Paint()
	local emphasis = self.selected and 1 or self.hoverT or 0
	self.chrome:SetEdgeRGBA(Widgets.MixTokens("edgeInner", 1, "accent", 1, self.pointed and 1 or emphasis))
	self.title:SetTextColor(Widgets.MixTokens("textEmphasis", 1, "textHover", 1, emphasis))
end

function Card:FitTitle(room)
	local title = self.title
	Widgets.Fitted(title, false)
	Widgets.CapsSize(title)
	title:SetWordWrap(false)
	title:SetWidth(0)
	if Widgets.TextWidth(title, 0) <= room then return end
	local face, size, flags = title:GetFont()
	Widgets.Fitted(title, true)
	for points = math.ceil(size) - 1, LABEL_FLOOR, -1 do
		Widgets.ApplyFont(title, face, points, flags)
		if Widgets.TextWidth(title, 0) <= room then return end
	end
	title:SetWidth(room + Widgets.TrackPad(title))
end

function Card:FitNote(room)
	local note, whole = self.note, self.whole
	local face, size, flags = note:GetFont()
	local scale = note:GetEffectiveScale()
	local fit = self.fit
	if fit and fit.room == room and fit.face == face and fit.size == size and fit.flags == flags and fit.scale == scale then return end
	self.fit = { room = room, face = face, size = size, flags = flags, scale = scale }
	local function Over(text)
		note:SetText(text)
		return Widgets.TextWidth(note, 0) > room
	end
	local fitted = whole:gsub("%S+", function(word)
		if not Over(word) then return nil end
		local letters, breaks = Breaks(word)
		if not letters then return nil end
		local function Piece(from, stop)
			return table.concat(letters, "", from, stop - 1) .. (letters[stop - 1] == "-" and "" or "-")
		end
		local parts, from = {}, 1
		while Over(table.concat(letters, "", from)) do
			local best
			for _, at in ipairs(breaks) do
				if at > from + 1 and not Over(Piece(from, at)) then best = at end
			end
			if not best then
				for at = from + 1, #letters do
					if at == from + 1 or not Over(Piece(from, at)) then best = at end
				end
			end
			if not best then break end
			parts[#parts + 1], from = Piece(from, best), best
		end
		parts[#parts + 1] = table.concat(letters, "", from)
		return table.concat(parts, " ")
	end)
	note:SetText(fitted)
end

function Card:Restyle()
	local pad = Widgets.Snap(self, Tokens.Size("gapLarge"))
	self:FitTitle(max(1, self:GetWidth() - pad * 2))
	self.title:ClearAllPoints()
	local picture = self.layout and ns.Store.Module("Setup").layoutPictures and not Big() and self.picture:GetHeight() + Widgets.Snap(self, Tokens.Size("gapSmall")) or 0
	Widgets.Point(self.title, "TOPLEFT", self, "TOPLEFT", pad, -(pad + picture))
	self.note:ClearAllPoints()
	Widgets.Point(self.note, "TOPLEFT", self.title, "BOTTOMLEFT", 0, -Widgets.Snap(self, Tokens.Size("gapSmall")))
	local room = max(1, self:GetWidth() - pad * 2)
	self:FitNote(room)
	self.note:SetWidth(room)
	self:Paint()
end

local roles
local function Roles()
	if roles then
		return roles
	end
	roles = {}
	local names = Layouts.Roles()
	local first = Layouts.Get(names[1])
	for _, element in ipairs(Layouts.ELEMENTS) do
		local key = element.key
		local a = first[key]
		for i = 2, #names do
			local b = Layouts.Get(names[i])[key]
			local w1, h1 = Layouts.Footprint(names[1], key)
			local w2, h2 = Layouts.Footprint(names[i], key)
			if a.anchor ~= b.anchor or a.x ~= b.x or a.y ~= b.y or w1 ~= w2 or h1 ~= h2 or Layouts.Shown(names[1], key) ~= Layouts.Shown(names[i], key) then
				roles[key] = true
			end
		end
	end
	return roles
end

local Preview = {}
local FitLabel

local function PlaceSlot(preview, s, line, style)
	local want = Layouts.Slot(preview.layout, nil, style)
	local l, b, r, t = Layouts.Rect(want, want, REFERENCE_WIDTH, REFERENCE_HEIGHT, style)
	local slot = preview.slot
	slot:Show()
	slot:ClearAllPoints()
	Widgets.Point(slot, "BOTTOMLEFT", preview, "BOTTOMLEFT", Widgets.Snap(preview, l * s), Widgets.Snap(preview, b * s))
	slot:SetSize(Widgets.Snap(preview, (r - l) * s), Widgets.Snap(preview, (t - b) * s))
	slot.fill:SetColorTexture(Widgets.Rgba("accent", SLOT_FILL))
	local top, bottom, left, right = slot.edges[1], slot.edges[2], slot.edges[3], slot.edges[4]
	for _, edge in ipairs(slot.edges) do
		edge:SetColorTexture(Widgets.Rgba("accent", SLOT_EDGE))
		edge:ClearAllPoints()
	end
	Widgets.Point(top, "TOPLEFT")
	Widgets.Point(top, "TOPRIGHT")
	top:SetHeight(line)
	Widgets.Point(bottom, "BOTTOMLEFT")
	Widgets.Point(bottom, "BOTTOMRIGHT")
	bottom:SetHeight(line)
	Widgets.Point(left, "TOPLEFT")
	Widgets.Point(left, "BOTTOMLEFT")
	left:SetWidth(line)
	Widgets.Point(right, "TOPRIGHT")
	Widgets.Point(right, "BOTTOMRIGHT")
	right:SetWidth(line)
	local label = slot.label
	label:ClearAllPoints()
	Widgets.Point(label, "CENTER", slot, "CENTER", 0, 0)
	label:SetJustifyH("CENTER")
	Widgets.StyleText(label, "caption")
	label:SetShown(FitLabel(label, STORY, slot:GetWidth(), slot:GetHeight()))
end

local function Widest(label, lines)
	local widest = 0
	for _, line in ipairs(lines) do
		Widgets.SetText(label, line)
		widest = max(widest, Widgets.TextWidth(label, math.huge))
	end
	return widest
end

local function Lines(text)
	local best
	for at in text:gmatch("() ") do
		if not best or math.abs(at - #text / 2) < math.abs(best - #text / 2) then
			best = at
		end
	end
	if not best then
		return nil
	end
	return { text:sub(1, best - 1), text:sub(best + 1) }
end

local function Fit(label, element, width, height)
	local texts = { element.label, element.short }
	local face, size, flags = label:GetFont()
	size = type(size) == "number" and math.floor(size) or Tokens.Size("caption")
	for points = size, LABEL_FLOOR, -1 do
		if face and points < size then
			Widgets.ApplyFont(label, face, points, flags)
		end
		local drawn = Widgets.LineHeight(label)
		for _, split in ipairs({ false, true }) do
			for _, text in ipairs(texts) do
				local lines = split and Lines(text) or (not split and { text }) or nil
				if lines and #lines * drawn <= height - LABEL_ROOM and Widest(label, lines) <= width - LABEL_ROOM then
					Widgets.SetText(label, table.concat(lines, "\n"))
					return true
				end
			end
		end
	end
	return false
end

FitLabel = Fit

local function Name(rect, width, height)
	local label, element = rect.label, rect.element
	label:ClearAllPoints()
	Widgets.Point(label, "CENTER", rect, "CENTER", 0, 0)
	label:SetJustifyH("CENTER")
	Widgets.StyleText(label, "caption")
	if Layouts.Dock(element.key) or Tokens.Size("caption") > height - LABEL_ROOM then
		label:Hide()
		return
	end
	label:SetShown(Fit(label, element, width, height))
end

local function Worn(name, section, key)
	local ok, value = pcall(ns.Options.Read, section, key)
	if not ok then value = nil end
	for _, row in ipairs(Setup.Bundle.ROWS[name] or {}) do
		if row.section == section and row.key == key then
			local fits, worn, default = Setup.Bundle.Check(row)
			if not fits and type(row.value) ~= "function" then return row.value end
			if fits and ns.Options.Equal(value, default) then return worn end
		end
	end
	return value
end

local function WornGrid(name)
	local ok, live = pcall(ns.Store.Module, "Cooldowns")
	local out = ns.Options.Copy(ok and type(live) == "table" and live or {})
	for _, row in ipairs(Setup.Bundle.ROWS[name] or {}) do
		local group, field = row.key:match("^(%a+)%.(%a+)$")
		if row.section == "Cooldowns" and group then
			out[group] = type(out[group]) == "table" and out[group] or {}
			out[group][field] = Worn(name, "Cooldowns", row.key)
		end
	end
	return out
end

local function Block(preview, rect, l, b, r, t, s, line)
	local width, height = max(line, Widgets.Snap(preview, (r - l) * s)), max(line, Widgets.Snap(preview, (t - b) * s))
	rect:ClearAllPoints()
	Widgets.Point(rect, "BOTTOMLEFT", preview, "BOTTOMLEFT", Widgets.Snap(preview, l * s), Widgets.Snap(preview, b * s))
	rect:SetSize(width, height)
	return width, height
end

local function Tint(rect, light)
	if rect.role and not light then
		rect:SetColorTexture(Widgets.Rgba("accent", ROLE_ALPHA))
	else
		rect:SetColorTexture(Widgets.Rgba("text", ELEMENT_ALPHA))
	end
end

function Preview:Draw(name)
	local light = name == Setup.LIGHT
	local layout = light and Setup.LIGHT_LAYOUT or name
	self.layout = name
	if self.nameText then
		self.nameText:SetText(string.format(L["Showing: %s"], Setup.LayoutLabel(name)))
	end
	self:Fit()
	if self:Picture(Big() and not light and BigPicture(name)) then
		return
	end
	local s = self:GetWidth() / REFERENCE_WIDTH
	local line = Widgets.Border(self)
	local positions, style = Layouts.Diagram(layout)
	local accent, grid, flank
	if style then
		accent, grid = {}, WornGrid(layout)
		for _, key in ipairs(Layouts.Accent(layout)) do accent[key] = true end
	end
	for _, rect in ipairs(self.rects) do
		local key = rect.element.key
		local w, h, offsetX, offsetY = Layouts.Footprint(layout, key, style and Layouts.ASPECTS[1], style, nil, nil, grid)
		local l, b, r, t = Layouts.Rect({ width = w, height = h, offsetX = offsetX, offsetY = style and offsetY or nil }, positions[key], REFERENCE_WIDTH, REFERENCE_HEIGHT, style)
		local shown = Layouts.Shown(layout, key) ~= false
		if accent then rect.role = accent[key] == true else rect.role = Roles()[key] == true end
		if grid and key == "cooldowns.essential" and shown then
			local _, _, _, _, centre = Layouts.CooldownGrid(key, style, grid)
			if centre > 0 then
				local fl, fr = Layouts.SplitSpan(l, r, centre, 2)
				flank = { fl, b, fr, t, role = rect.role }
				l, r = Layouts.SplitSpan(l, r, centre, 1)
			end
		end
		rect:SetShown(shown)
		local width, height = Block(self, rect, l, b, r, t, s, line)
		Tint(rect, light)
		if shown then
			Name(rect, width, height)
		else
			rect.label:Hide()
		end
	end
	self.flank:SetShown(flank ~= nil)
	if flank then
		Block(self, self.flank, flank[1], flank[2], flank[3], flank[4], s, line)
		self.flank.role = flank.role
		Tint(self.flank, light)
	end
	local orb = self.orb
	local crest = accent and accent[ORB.key] and Worn(layout, "ActionBars", "crest") ~= false
	orb:SetShown(crest == true)
	orb.label:Hide()
	if crest then
		local side = Layouts.MEDALLIONS_RING * (Worn(layout, "Crest", "look") == "minimal" and Layouts.CREST_MINIMAL or 1) + Layouts.MEDALLIONS_HUB_GAP - Layouts.MEDALLIONS_RING
		local l, b, r, t = Layouts.Rect({ width = side, height = side }, { anchor = "BOTTOM", x = 0, y = Layouts.Metric(layout, "axis") - side / 2 }, REFERENCE_WIDTH, REFERENCE_HEIGHT, style)
		local width, height = Block(self, orb, l, b, r, t, s, line)
		orb.role = true
		Tint(orb, light)
		Name(orb, width, height)
	end
	if light then
		self.slot:Hide()
	else
		PlaceSlot(self, s, line, style)
	end
end

function Preview:Picture(file, wide)
	self.picture:SetTexture(self:IsVisible() and file or nil)
	if not file then
		self.picture:Hide()
		return false
	end
	self.picture:Show()
	local inset = Widgets.Border(self)
	local band = wide and Widgets.Snap(self, (self:GetHeight() - (self:GetWidth() - 2 * inset) * 9 / 32) / 2) or inset
	Widgets.Fill(self.picture, self, inset, band, inset, band)
	for _, rect in ipairs(self.rects) do
		rect:Hide()
		rect.label:Hide()
	end
	self.flank:Hide()
	self.orb:Hide()
	self.orb.label:Hide()
	self.slot:Hide()
	return true
end

function Preview:Restyle()
	if self.layout then
		self:Draw(self.layout)
	end
end

local function NewPreview(page)
	local preview = CreateFrame("Frame", nil, page)
	for k, fn in pairs(Preview) do
		preview[k] = fn
	end
	Widgets.Track(preview)
	preview.chrome = Widgets.Chrome(preview, { shape = "tile", fill = "surface", shadow = true })
	preview.slot = CreateFrame("Frame", nil, preview)
	preview.slot.fill = preview.slot:CreateTexture(nil, "BACKGROUND")
	preview.slot.fill:SetAllPoints(preview.slot)
	preview.slot.edges = {}
	for i = 1, 4 do
		preview.slot.edges[i] = preview.slot:CreateTexture(nil, "BORDER")
	end
	preview.slot.label = Widgets.Text(preview.slot, "caption", "textEmphasis", "OVERLAY")
	preview.picture = preview:CreateTexture(nil, "ARTWORK")
	preview.picture:Hide()
	preview.rects = {}
	for _, element in ipairs(Layouts.ELEMENTS) do
		if not SKIP_IN_PREVIEW[element.key] then
			local rect = preview:CreateTexture(nil, "ARTWORK")
			rect.element, rect.isElement, rect.role = element, true, Roles()[element.key] == true
			rect.label = Widgets.Fitted(Widgets.Text(preview, "caption", "textEmphasis", "OVERLAY"))
			preview.rects[#preview.rects + 1] = rect
		end
	end
	preview.flank = preview:CreateTexture(nil, "ARTWORK")
	preview.flank.isElement = true
	preview.flank:Hide()
	preview.orb = preview:CreateTexture(nil, "ARTWORK")
	preview.orb.element, preview.orb.isElement = ORB, true
	preview.orb.label = Widgets.Fitted(Widgets.Text(preview, "caption", "textEmphasis", "OVERLAY"))
	preview.orb:Hide()
	preview.orb.label:Hide()
	return preview
end

local function NewCard(page, width, height, title, note, pick)
	local card = CreateFrame("Button", nil, page)
	for k, fn in pairs(Card) do
		card[k] = fn
	end
	Widgets.Size(card, width, height)
	card.chrome = Widgets.Chrome(card, { shape = "tile", fill = "buttonFill", shadow = false })
	card.title = Widgets.Text(card, "caps", "capsGold")
	Widgets.CapsSize(card.title)
	card.title:SetText(title)
	card.note = Paragraph(card, "body", "text", width, "body")
	card.whole = note
	card.note:SetText(note)
	card.onClick = function()
		pick()
		Changed()
	end
	Widgets.HookPointer(card)
	for script, pointed in pairs({ OnEnter = true, OnLeave = false }) do
		card:HookScript(script, function()
			card.pointed = pointed
			card:Paint()
		end)
	end
	card:Restyle()
	return Widgets.Track(card)
end

function Preview:Fit()
	if self.size then
		Widgets.Size(self, self.size[1], self.size[2])
		return
	end
	local page, width = self.page, self.pageWidth
	local spacing = gap("gapLarge")
	local top = Widgets.Snap(page, self.top or CARD_HEIGHT) + spacing
	local height = page:GetHeight()
	if type(height) ~= "number" or height <= top then
		height = top + PREVIEW_FALLBACK
	end
	local previewHeight = Widgets.Snap(page, height - top)
	local previewWidth = Widgets.Snap(page, min(width - spacing - LEGEND_WIDTH, previewHeight * REFERENCE_WIDTH / REFERENCE_HEIGHT))
	previewHeight = Widgets.Snap(page, previewWidth * REFERENCE_HEIGHT / REFERENCE_WIDTH)
	self:ClearAllPoints()
	Widgets.Point(self, "TOPLEFT", page, "TOPLEFT", 0, -top)
	Widgets.Size(self, previewWidth, previewHeight)
	if self == panel.preview and self:IsShown() then panel.layoutHint:SetWidth(width - previewWidth - spacing) end
end

local function BuildLayouts(page, width)
	local names = Layouts.Names()
	names[#names + 1] = Setup.LIGHT
	local spacing = gap("gapLarge")
	local cardWidth = math.floor((width - spacing * (#names - 1)) / #names)
	local pictureWidth = min(LAYOUT_PICTURE_WIDTH, cardWidth - 2 * gap("gapSmall"))
	panel.cards = {}
	for i, name in ipairs(names) do
		local light = name == Setup.LIGHT
		local card = NewCard(page, cardWidth, CARD_HEIGHT, Setup.LayoutLabel(name), light and LIGHT_NOTE or Layouts.Note(name), function()
			Setup.PickLight(light)
			if not light then Setup.Choice().layout = name end
		end)
		card.layout = name
		card:HookScript("OnEnter", function()
			panel.preview.hovered = true
			panel.preview:Draw(name)
		end)
		card:HookScript("OnLeave", function()
			panel.preview.hovered = false
			panel.preview:Draw(Setup.Shown(Setup.Choice()))
		end)
		Widgets.Point(card, "TOPLEFT", page, "TOPLEFT", (i - 1) * (cardWidth + spacing), 0)
		panel.cards[name] = card
		card.picture = card:CreateTexture(nil, "ARTWORK")
		Widgets.Size(card.picture, pictureWidth, pictureWidth * LAYOUT_PICTURE_HEIGHT / LAYOUT_PICTURE_WIDTH)
		Widgets.Point(card.picture, "TOP", card, "TOP", 0, -gap("gapLarge"))
		if light then
			local footprint = NewPreview(card)
			local height = card.picture:GetHeight()
			footprint.size = { Widgets.Snap(card, height * REFERENCE_WIDTH / REFERENCE_HEIGHT), height }
			Widgets.Point(footprint, "TOP", card, "TOP", 0, -gap("gapLarge"))
			footprint:Hide()
			card.footprint = footprint
		end
	end
	local preview = NewPreview(page)
	preview.page, preview.pageWidth = page, width
	panel.preview = preview
	local shown = Widgets.Text(page, "heading", "textEmphasis")
	shown:SetJustifyH("LEFT")
	shown:SetJustifyV("TOP")
	Widgets.Point(shown, "TOPLEFT", preview, "TOPRIGHT", spacing, 0)
	preview.nameText = shown
	panel.previewName = shown
	local hint = Paragraph(page, "body", "text", width / 2, "body")
	Widgets.Point(hint, "TOPLEFT", shown, "BOTTOMLEFT", 0, -gap("gapMedium"))
	panel.layoutHint = hint
	panel.arrangeCards = {}
	for _, entry in ipairs(ARRANGEMENTS) do
		local card = NewCard(page, LEGEND_WIDTH, CARD_HEIGHT, entry.label, entry.note, function()
			Setup.Choice().arrangement = entry.value
		end)
		card:HookScript("OnEnter", function()
			preview.hovered = true
			shown:SetText(string.format(L["Showing: %s with the DPS layout"], entry.label))
			preview:Picture(BigPicture(entry.picture, StyleOf(Setup.Choice().layout)), true)
		end)
		card:HookScript("OnLeave", function()
			preview.hovered = false
			preview:Draw(Setup.Shown(Setup.Choice()))
		end)
		card:Hide()
		panel.arrangeCards[entry.value] = card
	end
end

local function CaptionHeight(width)
	local text, names, captions = panel.previewName, Layouts.Names(), {}
	names[#names + 1] = Setup.LIGHT
	for _, name in ipairs(names) do captions[#captions + 1] = string.format(L["Showing: %s"], Setup.LayoutLabel(name)) end
	if Wide() then
		for _, entry in ipairs(ARRANGEMENTS) do captions[#captions + 1] = string.format(L["Showing: %s with the DPS layout"], entry.label) end
	end
	local shown, wraps, height = text:GetText(), false, 0
	for _, caption in ipairs(captions) do
		text:SetText(caption)
		wraps = wraps or Widgets.TextWidth(text, 0) > width
		height = max(height, Widgets.WrappedHeight(text, width))
	end
	text:SetText(shown or "")
	return wraps and height or Widgets.LineHeight(text), wraps
end

local function PlaceArrangements()
	local wide = Wide()
	panel.preview:Fit()
	local width = panel.preview.pageWidth - panel.preview:GetWidth() - gap("gapLarge")
	local real = panel.pages[3]:GetWidth() - panel.preview:GetWidth() - Widgets.Snap(panel.preview, gap("gapLarge"))
	local room = real > 1 and min(width, real) or width
	local caption, wraps = CaptionHeight(room)
	panel.previewName:SetWidth(wraps and room or 0)
	panel.previewName:SetHeight(wraps and caption or 0)
	for _, card in pairs(panel.arrangeCards) do card:SetShown(wide) end
	if not wide then return end
	local pad, spacing = gap("gapLarge"), gap("gapSmall")
	local height = 0
	for _, card in pairs(panel.arrangeCards) do
		Widgets.Size(card, width, card:GetHeight())
		card:Restyle()
		height = max(height, 2 * pad + Widgets.LineHeight(card.title) + spacing + Widgets.WrappedHeight(card.note, width - 2 * pad))
	end
	local rise = Widgets.Snap(panel, height) + spacing
	local above = caption + gap("gapMedium") + Widgets.WrappedHeight(panel.layoutHint, width) + spacing
	local below = -Widgets.Snap(panel, max(0, above + #ARRANGEMENTS * rise - spacing - panel.preview:GetHeight()))
	for i = #ARRANGEMENTS, 1, -1 do
		local card = panel.arrangeCards[ARRANGEMENTS[i].value]
		Widgets.Size(card, width, height)
		card:ClearAllPoints()
		Widgets.Point(card, "BOTTOMLEFT", panel.preview, "BOTTOMRIGHT", gap("gapLarge"), below)
		below = below + rise
	end
end

PlaceLayouts = function()
	local big = Big()
	local pictures = ns.Store.Module("Setup").layoutPictures and not big
	local shown = panel.pages[3]:IsVisible()
	if shown and panel.opts.height ~= HEIGHT then
		panel.opts.height = HEIGHT
		Widgets.Size(panel, WIDTH, HEIGHT)
	end
	local pad, spacing = gap("gapLarge"), gap("gapSmall")
	local height = CARD_HEIGHT
	for name, card in pairs(panel.cards) do
		local picture = pictures and name ~= Setup.LIGHT
		local room = pictures and card.picture:GetHeight() + spacing or 0
		card.picture:SetShown(picture)
		if card.footprint then
			card.footprint:SetShown(pictures)
			if pictures and card.footprint:IsVisible() then card.footprint:Draw(Setup.LIGHT) end
		end
		local style = StyleOf(name)
		card.picture:SetTexture(picture and shown and LAYOUT_PICTURE_PATH .. style:sub(1, 1):upper() .. style:sub(2) .. name .. ".tga" or nil)
		card:FitTitle(max(1, card:GetWidth() - 2 * pad))
		card:FitNote(max(1, card:GetWidth() - 2 * pad))
		card.title:ClearAllPoints()
		Widgets.Point(card.title, "TOPLEFT", card, "TOPLEFT", pad, -(pad + room))
		height = max(height, room + 2 * pad + Widgets.LineHeight(card.title) + spacing + Widgets.WrappedHeight(card.note, card:GetWidth() - 2 * pad))
	end
	for _, card in pairs(panel.cards) do Widgets.Size(card, card:GetWidth(), height) end
	panel.preview.top = not pictures and height or nil
	panel.preview:SetShown(not pictures)
	panel.previewName:SetShown(not pictures)
	panel.layoutHint:ClearAllPoints()
	PlaceArrangements()
	if not pictures then Widgets.Point(panel.layoutHint, "TOPLEFT", panel.previewName, "BOTTOMLEFT", 0, -gap("gapMedium")) end
	if big then
		panel.layoutHint:SetText(Wide() and L["Point at a layout or an arrangement to see it (Birg always uses Medallions)."]
			or L["Point at a layout to see it in your HUD style (Birg always uses Medallions). You can move and resize everything later in Layout Mode: type /kstyle layout."])
	elseif pictures then
		Widgets.Point(panel.layoutHint, "TOPLEFT", panel.pages[3], "TOPLEFT", 0, -(height + gap("gapLarge")))
		panel.layoutHint:SetWidth(panel.preview.pageWidth)
		panel.layoutHint:SetText(L["Choose DPS, Tank, Healer, Birg or Light. Each picture shows your chosen HUD style (Birg always uses Medallions); you can move and resize everything later in Layout Mode."])
	else
		panel.layoutHint:SetText(L["The bright blocks change with the layout. The outlined space is the Story rail (under the map on the right rail; top left for Birg): Apply places the quest tracker beside it through Edit Mode. Window skins put the RestedXP or Zygor guide in the top left corner."]
			.. "\n\n" .. L["Point at a layout to preview it."] .. "\n\n" .. L["You can move and resize every element later in Layout Mode: type /kstyle layout."])
	end
	if not shown then return end
	local hint, top = panel.layoutHint, panel.next:GetTop()
	local first, width = hint:GetTop(), hint:GetWidth()
	local over = first and top and top + gap("gapSmall") - (first - Widgets.WrappedHeight(hint, pictures and width or Widgets.Snap(panel, LEGEND_WIDTH)))
	if over and Wide() then
		local page, full = panel.pages[3], panel.preview.pageWidth
		local most = (full - pad - LEGEND_WIDTH) * REFERENCE_HEIGHT / REFERENCE_WIDTH
		local want, short, need = panel.preview:GetHeight(), false, 0
		for _ = 1, 4 do
			local side, stack = full - min(most, want) * REFERENCE_WIDTH / REFERENCE_HEIGHT - pad, 0
			for _, card in pairs(panel.arrangeCards) do
				card:FitNote(max(1, side - 2 * pad))
				stack = max(stack, 2 * pad + Widgets.LineHeight(card.title) + spacing + Widgets.WrappedHeight(card.note, side - 2 * pad))
			end
			need = CaptionHeight(side) + gap("gapMedium") + Widgets.WrappedHeight(hint, side) + spacing + #ARRANGEMENTS * (Widgets.Snap(panel, stack) + spacing) - spacing
			if need <= want or want >= most then break end
			want, short = min(need, most), true
		end
		if short or need > want then over = max(over, Widgets.Snap(page, panel.preview.top or CARD_HEIGHT) + pad + max(want, need) - page:GetHeight()) end
	end
	hint:SetWidth(width)
	if over and over > 0 then
		local rise = 2 * Widgets.Border(panel)
		panel.opts.height = HEIGHT + math.ceil(over / rise) * rise
		Widgets.Size(panel, WIDTH, panel.opts.height)
	end
	PlaceArrangements()
end

local function SetAll(value)
	for _, entry in ipairs(Setup.PICKER) do
		local toggle = panel.toggles[entry.name]
		if toggle:IsEnabled() ~= false then
			toggle:SetValue(value)
		end
	end
end

local function BuildModules(page, width)
	local header = Paragraph(page, "body", "text", width / 2, "body")
	Widgets.Point(header, "TOPLEFT", page, "TOPLEFT", 0, -gap("gapSmall"))
	panel.moduleNote = header
	local allOff = Widgets.Button(page, { text = L["All off"], onClick = function() SetAll(false) end })
	Widgets.Point(allOff, "TOPRIGHT", page, "TOPRIGHT", 0, 0)
	local allOn = Widgets.Button(page, { text = L["All on"], onClick = function() SetAll(true) end })
	Widgets.Point(allOn, "RIGHT", allOff, "LEFT", -gap("gapSmall"), 0)
	local top = Widgets.Snap(page, HEADER_HEIGHT) + gap("gapMedium")
	local scroll = CreateFrame("ScrollFrame", nil, page)
	Widgets.Fill(scroll, page, 0, top, 0, 0)
	scroll:SetClipsChildren(true)
	scroll:EnableMouseWheel(true)
	local body = CreateFrame("Frame", nil, scroll)
	Widgets.Size(body, width, 1)
	scroll:SetScrollChild(body)
	local bar, thumb, PlaceBar = ScrollBar(page, scroll, body)
	function bar.Place()
		thumb:SetColorTexture(Widgets.Rgba("accent", 0.6))
		bar:SetShown(PlaceBar(scroll:GetVerticalScroll() or 0) > 0)
	end
	scroll:SetScript("OnMouseWheel", function(_, delta)
		scroll:SetVerticalScroll(max(0, min(max(0, body:GetHeight() - scroll:GetHeight()), (scroll:GetVerticalScroll() or 0) - delta * ROW_HEIGHT)))
		bar.Place()
	end)
	panel.moduleScroll, panel.moduleBody, panel.moduleBar = scroll, body, bar
	panel.toggles = {}
	for _, entry in ipairs(Setup.PICKER) do
		local name = entry.name
		local toggle = Widgets.Toggle(body, {
			label = entry.label,
			onChange = function(value)
				Setup.Choice().modules[name] = value
				Changed()
			end,
		})
		local note = Widgets.FontString(body)
		note.Restyle = Setup.NoteStyle
		Widgets.Track(note)
		Setup.NoteStyle(note)
		note:SetJustifyH("LEFT")
		toggle.note = note
		panel.toggles[name] = toggle
	end
end

local function KeepModuleScroll()
	panel.moduleScroll:SetVerticalScroll(max(0, min(panel.moduleScroll:GetVerticalScroll() or 0, panel.moduleBody:GetHeight() - panel.moduleScroll:GetHeight())))
	panel.moduleBar.Place()
end

PlaceModules = function()
	local column = panel.moduleBody:GetWidth() / 2
	local top = ns.Store.Module("Setup").readableNotes and max(HEADER_HEIGHT, Widgets.WrappedHeight(panel.moduleNote, panel.moduleNote:GetWidth())) or HEADER_HEIGHT
	Widgets.Fill(panel.moduleScroll, panel.pages[4], 0, top + gap("gapMedium"), 0, 0)
	local function Place(least)
		local heights, tops = {}, { 0, 0 }
		for i, entry in ipairs(Setup.PICKER) do
			local toggle = panel.toggles[entry.name]
			Setup.NoteStyle(toggle.note)
			local indent = toggle.trackBox:GetWidth() + gap("gapMedium")
			toggle.note:ClearAllPoints()
			Widgets.Point(toggle.note, "TOPLEFT", toggle, "BOTTOMLEFT", indent, -gap("gapTiny"))
			toggle.note:SetWidth(column - indent - gap("gapLarge"))
			local height = ns.Store.Module("Setup").readableNotes and max(least, toggle:GetHeight() + gap("gapTiny") + Widgets.WrappedHeight(toggle.note, toggle.note:GetWidth()) + gap("gapSmall")) or ROW_HEIGHT
			heights[i] = Widgets.Snap(panel.moduleBody, height)
			if i > ROWS_PER_COLUMN then
				heights[i] = max(heights[i], heights[i - ROWS_PER_COLUMN])
				heights[i - ROWS_PER_COLUMN] = heights[i]
			end
		end
		for i, entry in ipairs(Setup.PICKER) do
			local col = i <= ROWS_PER_COLUMN and 1 or 2
			local toggle = panel.toggles[entry.name]
			toggle:ClearAllPoints()
			Widgets.Point(toggle, "TOPLEFT", panel.moduleBody, "TOPLEFT", (col - 1) * column, -tops[col])
			tops[col] = tops[col] + heights[i]
		end
		return max(tops[1], tops[2])
	end
	local height = Place(ROW_HEIGHT)
	if ns.Store.Module("Setup").readableNotes and height > panel.moduleScroll:GetHeight() then height = Place(0) end
	panel.moduleBody:SetHeight(height)
	Setup.TakeScrollRect(panel.moduleScroll, KeepModuleScroll)
end

local function BuildStyles(page, width)
	local spacing = gap("gapLarge")
	local cardWidth = math.floor((width - spacing * (#STYLES - 1)) / #STYLES)
	panel.styleCards = {}
	for i, entry in ipairs(STYLES) do
		local value = entry.value
		local card = NewCard(page, cardWidth, CARD_HEIGHT, entry.label, entry.note, function()
			local picked = Setup.Choice()
			picked.hudStyle = value
			if (Layouts.StyleFor(picked.layout) or value) ~= value then picked.layout = "DPS" end
		end)
		card.hudStyle = value
		card.picture = card:CreateTexture(nil, "ARTWORK")
		card.picture:SetTexture((Tokens.Texture(entry.picture)))
		Widgets.Point(card, "TOPLEFT", page, "TOPLEFT", (i - 1) * (cardWidth + spacing), 0)
		panel.styleCards[value] = card
	end
	panel.styleHint = Paragraph(page, "body", "text", width, "body")
	local function Choice(label, field)
		local caption = Widgets.Text(page, "caps", "capsGold")
		Widgets.CapsSize(caption)
		Widgets.SetText(caption, label)
		local tabs = Widgets.Tabs(page, { tabs = {}, width = cardWidth, height = STRIP_HEIGHT, onSelect = function(value)
			Setup.Choice()[field] = value
			Changed()
		end })
		return caption, tabs, Paragraph(page, "body", "text", cardWidth, "body")
	end
	panel.lookCaption, panel.lookTabs, panel.lookNote = Choice(L["Look"], "look")
	panel.padCaption, panel.padTabs, panel.padNote = Choice(L["Controls"], "controls")
	panel.sizeCaption, panel.sizeTabs, panel.sizeNote = Choice(L["Interface size"], "uiScale")
	panel.styleFit = { width = cardWidth, spacing = spacing }
end

local function Room()
	local root, point = Scale.Root(), panel:GetPoint(1)
	local top, bottom, high, low = root:GetTop(), root:GetBottom(), panel:GetTop(), panel:GetBottom()
	if not (point and top and bottom and high and low) then return nil end
	local k = root:GetEffectiveScale() / panel:GetEffectiveScale()
	top, bottom = top * k, bottom * k
	if point:find("TOP", 1, true) then return high - bottom end
	if point:find("BOTTOM", 1, true) then return top - low end
	local middle = (high + low) / 2
	return 2 * min(top - middle, middle - bottom)
end

FitStyles = function(retried)
	local fit, page = panel.styleFit, panel.pages[2]
	local pad = gap("gapLarge")
	local picture = Widgets.Snap(page, (fit.width - 2 * pad) * STYLE_PICTURE_SHARE)
	local height = 0
	for _, card in pairs(panel.styleCards) do
		local text = Widgets.LineHeight(card.title) + gap("gapSmall") + Widgets.WrappedHeight(card.note, card:GetWidth() - 2 * pad)
		height = max(height, pad + text + gap("gapMedium") + picture + pad)
	end
	for _, card in pairs(panel.styleCards) do
		Widgets.Size(card, fit.width, height)
		card.picture:SetSize(card:GetWidth() - 2 * pad, picture)
		card.picture:ClearAllPoints()
		Widgets.Point(card.picture, "BOTTOMLEFT", card, "BOTTOMLEFT", pad, pad)
	end
	local hint, layout = L["Played on Frames before? Pick it here to get it back. Change it at any time in the settings window, at the top of the General page. A change made in combat waits until combat ends."], Setup.Choice().layout
	if Layouts.StyleFor(layout) then hint = hint .. " " .. string.format(L["%s is a Medallions layout, so picking Frames returns your layout to DPS."], Setup.LayoutLabel(layout)) end
	if panel.styleHint:GetText() ~= hint then panel.styleHint:SetText(hint) end
	panel.styleHint:ClearAllPoints()
	Widgets.Point(panel.styleHint, "TOPLEFT", page, "TOPLEFT", 0, -(Widgets.Snap(page, height) + fit.spacing))
	local looks = ns.Store.Module("Setup").looks
	panel.lookCaption:SetShown(looks)
	panel.lookTabs:SetShown(looks)
	panel.lookNote:SetShown(looks)
	if looks and page:IsVisible() then
		local current, picked = Setup.Looks.Current(), Setup.Choice().look
		panel.lookTabs:SetTabs(current and Setup.Looks.STATUS or Setup.Looks.CUSTOM, picked or current or "Custom")
		local look = Setup.Looks.Get(picked or current)
		panel.lookNote:SetText(look and look.note or L["Your own settings. Apply keeps them."])
	end
	local function Place(caption, tabs, note, anchor)
		caption:ClearAllPoints()
		Widgets.Point(caption, "TOPLEFT", anchor, "BOTTOMLEFT", 0, -fit.spacing)
		tabs:ClearAllPoints()
		Widgets.Point(tabs, "TOPLEFT", caption, "BOTTOMLEFT", 0, -gap("gapSmall"))
		note:ClearAllPoints()
		Widgets.Point(note, "LEFT", tabs, "RIGHT", fit.spacing, 0)
	end
	Place(panel.lookCaption, panel.lookTabs, panel.lookNote, panel.styleHint)
	local controls = Setup.Looks.ControlsShown()
	panel.padCaption:SetShown(controls)
	panel.padTabs:SetShown(controls)
	panel.padNote:SetShown(controls)
	if controls and page:IsVisible() then
		local current, picked = Setup.Looks.Controls(), Setup.Choice().controls
		panel.padTabs:SetTabs(current and Setup.Looks.CONTROLS_STATUS or Setup.Looks.CONTROLS_CUSTOM, picked or current or "Custom")
		local set = Setup.Looks.Get(picked or current, Setup.Looks.CONTROLS)
		panel.padNote:SetText(set and set.note or L["Your own settings. Apply keeps them."])
	end
	Place(panel.padCaption, panel.padTabs, panel.padNote, looks and panel.lookTabs or panel.styleHint)
	if page:IsVisible() then
		local current, picked = Setup.Looks.Size(), Setup.Choice().uiScale
		panel.sizeTabs:SetTabs(current and Setup.Looks.SIZES_STATUS or Setup.Looks.SIZES_CUSTOM, picked or current or "Custom")
		local set = Setup.Looks.Get(picked or current, Setup.Looks.SIZES)
		panel.sizeNote:SetText(set and set.note or L["Your own settings. Apply keeps them."])
	end
	Place(panel.sizeCaption, panel.sizeTabs, panel.sizeNote, controls and panel.padTabs or looks and panel.lookTabs or panel.styleHint)
	if page:IsVisible() then
		local rise = 2 * Widgets.Border(panel)
		local row = Widgets.LineHeight(panel.padCaption) + gap("gapSmall") + STRIP_HEIGHT + fit.spacing
		local base = HEIGHT + math.ceil((controls and 2 or 1) * row / rise) * rise
		Widgets.Size(panel, WIDTH, base)
		local lowest, top = panel.styleHint:GetBottom(), panel.next:GetTop()
		for _, region in ipairs({ panel.lookTabs, panel.lookNote, panel.padTabs, panel.padNote, panel.sizeTabs, panel.sizeNote }) do
			if lowest and region:IsShown() then
				local bottom = region:GetBottom()
				lowest = bottom and min(lowest, bottom)
			end
		end
		if not (lowest and top) then
			if not retried then C_Timer.After(0, function() FitStyles(true) end) end
			return
		end
		local over = top + gap("gapSmall") - lowest
		local tall, room = base + (over > 0 and math.ceil(over / rise) * rise or 0), Room()
		if room and tall > room then
			tall = max(base + math.ceil(over / rise) * rise, base - math.floor((HEIGHT - SHORT_HEIGHT) / rise) * rise, HEIGHT + math.floor((room - HEIGHT) / rise) * rise)
		end
		panel.opts.height = tall
		Widgets.Size(panel, WIDTH, tall)
	end
end

local function SummaryCard(page, text)
	local card = CreateFrame("Frame", nil, page)
	card.chrome = Widgets.Chrome(card, { shape = "card", shadow = false })
	card.cap = Widgets.SectionCap(card, { text = text })
	return card
end

local function SizeCard(card, x, y, width, height, pad)
	card:ClearAllPoints()
	Widgets.Point(card, "TOPLEFT", card:GetParent(), "TOPLEFT", x, -y)
	Widgets.Size(card, width, height)
	card.cap.opts.width = width - 2 * pad
	card.cap:Restyle()
	card.cap:ClearAllPoints()
	Widgets.Point(card.cap, "TOPLEFT", card, "TOPLEFT", pad, -pad)
end

PlaceSummary = function()
	local page = panel.pages[STEPS]
	local width, height = page:GetWidth(), page:GetHeight()
	if type(width) ~= "number" or width <= 0 or type(height) ~= "number" or height <= 0 then
		width, height = panel.summaryWidth, PREVIEW_FALLBACK + CARD_HEIGHT
	end
	local pad, spacing, line = gap("gapHuge"), gap("gapLarge"), gap("gapMedium")
	local column = Widgets.Snap(page, (width - spacing) / 2)
	local inner, full = column - 2 * pad, width - 2 * pad
	local cap = Widgets.Snap(page, Widgets.SECTION_CAP_HEIGHT)
	local top = pad + cap + line
	local summary, editMode, help, retry = panel.summary, panel.editMode, panel.summaryHelp, panel.retry
	summary:SetWidth(inner)
	editMode:SetWidth(full)
	help:SetWidth(full)
	local y = top
	if panel.replace:IsShown() then y = y + panel.replace:GetHeight() + line end
	local editAt, retryAt
	if editMode:IsShown() then
		editAt, y = y, y + Widgets.Snap(page, Widgets.WrappedHeight(editMode, full)) + line
	end
	if retry:IsShown() then
		retryAt, y = y, y + Widgets.Snap(page, retry:GetHeight()) + line
	end
	local helpAt = y
	local status = y + Widgets.Snap(page, Widgets.WrappedHeight(help, full)) + pad
	local free = height - spacing - status
	local choices
	for _, text in ipairs(panel.summaryTexts or { summary:GetText() or "" }) do
		summary:SetText(text)
		choices = top + Widgets.WrappedHeight(summary, inner) + pad
		if choices <= free then
			break
		end
	end
	local row = Widgets.Snap(page, free)
	local left, right, low = panel.summaryChoices, panel.summaryLayout, panel.summaryStatus
	panel.replace:ClearAllPoints()
	Widgets.Point(panel.replace, "TOPLEFT", low, "TOPLEFT", pad, -top)
	SizeCard(left, 0, 0, column, row, pad)
	SizeCard(right, column + spacing, 0, column, row, pad)
	SizeCard(low, 0, row + spacing, width, max(status, height - row - spacing), pad)
	summary:ClearAllPoints()
	Widgets.Point(summary, "TOPLEFT", left, "TOPLEFT", pad, -top)
	local room = row - top - pad
	local previewWidth = Widgets.Snap(page, min(inner, room * REFERENCE_WIDTH / REFERENCE_HEIGHT))
	local previewHeight = Widgets.Snap(page, previewWidth * REFERENCE_HEIGHT / REFERENCE_WIDTH)
	local preview = panel.summaryPreview
	preview.size = { previewWidth, previewHeight }
	preview:ClearAllPoints()
	Widgets.Point(preview, "TOPLEFT", right, "TOPLEFT", Widgets.Snap(page, (column - previewWidth) / 2), -(top + Widgets.Snap(page, (room - previewHeight) / 2)))
	editMode:ClearAllPoints()
	Widgets.Point(editMode, "TOPLEFT", low, "TOPLEFT", pad, -(editAt or top))
	retry:ClearAllPoints()
	Widgets.Point(retry, "TOPLEFT", low, "TOPLEFT", pad, -(retryAt or top))
	help:ClearAllPoints()
	Widgets.Point(help, "TOPLEFT", low, "TOPLEFT", pad, -helpAt)
end

local function BuildSummary(page, width)
	local choices = SummaryCard(page, L["Your choices"])
	local layout = SummaryCard(page, L["Layout"])
	local status = SummaryCard(page, L["Ready to apply"])
	local summary = Paragraph(choices, "body", "textEmphasis", width, "body")
	local preview = NewPreview(layout)
	local editMode = Paragraph(status, "body", "text", width, true)
	editMode:Hide()
	local retry = Widgets.Button(status, {
		text = L["Try again"],
		onClick = function()
			Setup.RetryEditMode()
		end,
	})
	retry:Hide()
	local manager = Widgets.Button(page, {
		text = L["Open the Cooldown Manager"],
		onClick = function()
			local settings = Manager()
			if settings and not InCombatLockdown() then
				settings:ShowUIPanel()
			end
		end,
	})
	Widgets.Point(manager, "LEFT", retry, "RIGHT", gap("gapSmall"), 0)
	manager:Hide()
	local help = Paragraph(status, "body", "muted", width, true)
	panel.replace = Widgets.Dropdown(status, { width = 260, placeholder = L["Replace this one"], onChange = function(value)
		Setup.Choice().replaceLayout = value
		if applied then Refresh() else Changed() end
	end })
	panel.replace:Hide()
	panel.summaryChoices, panel.summaryLayout, panel.summaryStatus, panel.summaryWidth = choices, layout, status, width
	panel.summaryTitle, panel.summary, panel.summaryHelp, panel.summaryPreview = status.cap.label, summary, help, preview
	panel.editMode, panel.retry, panel.manager = editMode, retry, manager
	page.Restyle = function()
		if step == STEPS then
			PlaceSummary()
			preview:Draw(Setup.Shown(Setup.Choice()))
		end
	end
	Widgets.Track(page)
end

local function SyncChoice()
	local choice = Setup.Choice()
	for _, entry in ipairs(Setup.PICKER) do
		local toggle = panel.toggles[entry.name]
		local available = Setup.Available(entry.name)
		toggle:SetEnabled(available)
		toggle:SetValue(choice.modules[entry.name] == true, true)
		if available then
			toggle.note:SetText(Setup.Integrations.Note(entry.name, entry.note))
		else
			toggle.note:SetText(L["Not installed, or turned off in the AddOns list."])
		end
		Widgets.TextColor(toggle.note, available and "text" or "textDisabled")
	end
	PlaceModules()
end

local function OnClose()
	open = false
	for _, card in pairs(panel.cards) do card.picture:SetTexture(nil) end
	panel.preview.picture:SetTexture(nil)
	panel.summaryPreview.picture:SetTexture(nil)
	Setup.Closed(applied)
end

local function Build()
	panel = Widgets.Panel(Scale.Root(), {
		width = WIDTH,
		height = HEIGHT,
		title = L["KstyleUI setup"],
		close = true,
		escape = true,
		strata = "DIALOG",
		hidden = true,
		onClose = OnClose,
		layout = { key = WINDOW_KEY, position = WINDOW_POSITION, options = { scalable = true, window = true, label = L["First-run setup"] } },
	})
	local content = panel.content
	local width = WIDTH - 2 * Widgets.WindowInset(panel)
	local tabs = {}
	for i, label in ipairs(STEP_LABELS) do
		tabs[i] = { value = i, label = label, disabled = i > 1 }
	end
	panel.steps = Widgets.Tabs(content, {
		tabs = tabs,
		value = 1,
		width = width,
		height = STRIP_HEIGHT,
		onSelect = function(value)
			Setup.Go(value)
		end,
	})
	Widgets.Point(panel.steps, "TOPLEFT", content, "TOPLEFT", 0, 0)
	panel.pages = {}
	for i = 1, STEPS do
		local page = CreateFrame("Frame", nil, content)
		Widgets.Fill(page, content, 0, STRIP_HEIGHT + Tokens.Size("gapLarge"), 0, FOOTER_HEIGHT + Tokens.Size("gapLarge"))
		page:Hide()
		panel.pages[i] = page
	end
	BuildWelcome(panel.pages[1])
	BuildStyles(panel.pages[2], width)
	BuildLayouts(panel.pages[3], width)
	BuildModules(panel.pages[4], width)
	BuildSummary(panel.pages[5], width)
	panel.summaryPage = panel.pages[5]
	panel.addonsPage = CreateFrame("Frame", nil, content)
	Widgets.Fill(panel.addonsPage, panel.pages[4])
	panel.addonsPage:Hide()
	panel.addons = Setup.AddonsPage(panel.addonsPage, width, Changed)
	panel.addonsPage:SetScript("OnShow", function() panel.addons:Restyle() end)
	panel.back = Widgets.Button(content, { text = L["Back"], onClick = function() Setup.Go(step - 1) end })
	Widgets.Point(panel.back, "BOTTOMLEFT", content, "BOTTOMLEFT", 0, 0)
	panel.skip = Widgets.Button(content, {
		text = L["Keep my UI"],
		onClick = function()
			Setup.Keep()
			panel:Close()
		end,
	})
	Widgets.Point(panel.skip, "BOTTOMLEFT", content, "BOTTOMLEFT", 0, 0)
	panel.next = Widgets.Button(content, { text = L["Next"], primary = true, onClick = function() Setup.Go(step + 1) end })
	Widgets.Point(panel.next, "BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
	panel.apply = Widgets.Button(content, {
		text = L["Apply"],
		primary = true,
		onClick = function()
			if applied then
				Setup.RetryEditMode()
			elseif Setup.Apply(Setup.Choice()) then
				applied = true
				Refresh()
			end
		end,
	})
	Widgets.Point(panel.apply, "BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
	panel.reload = Widgets.ReloadButton(content, {})
	Widgets.Point(panel.reload, "BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
	panel.later = Widgets.Button(content, { text = L["Later"], onClick = function() panel:Close() end })
	Widgets.Point(panel.later, "RIGHT", panel.reload, "LEFT", -gap("gapSmall"), 0)
	Setup.window = panel
	Setup.EditModeChanged = function()
		if panel:IsShown() then
			Refresh()
		end
	end
end

function Setup.ShowWindow()
	if not panel then
		Build()
	end
	applied = false
	reached = 1
	for i = 1, STEPS do
		panel.pages[i]:Hide()
	end
	local addons = #Setup.Choice().addons > 0
	STEPS = addons and 6 or 5
	panel.pages[5] = addons and panel.addonsPage or panel.summaryPage
	panel.pages[6] = addons and panel.summaryPage or nil
	local tabs = {}
	for i, label in ipairs(STEP_LABELS) do
		if addons and i == 5 then tabs[#tabs + 1] = { value = 5, label = L["Your addons"], disabled = true } end
		tabs[#tabs + 1] = { value = #tabs + 1, label = label, disabled = i > 1 }
	end
	panel.steps:SetTabs(tabs, 1)
	panel.addons:Refresh()
	step, laidOutStep = 0, nil
	panel.welcomeNote:SetText(WelcomeNote())
	panel.welcomeNote:SetShown(Setup.IsFirstRun())
	SyncChoice()
	Setup.Go(1)
	if not open or not panel:IsShown() then
		open = true
		panel:Open()
	end
	Redraw(panel)
end

function Setup.IsShown()
	return open
end

ns.Callbacks.Register("SettingChanged", "SetupWindow", function(_, module, key)
	if panel and ((module == "Setup" and key ~= "light") or module == "ProfileTools" or module == "OptionsPresentation") then
		Widgets.RestyleUnder({ [panel] = true })
		panel.pages[1]:Restyle()
		FitStyles()
		PlaceLayouts()
		PlaceModules()
		panel.addons:Restyle()
		if module == "Setup" and key == "replaceLayout" and panel:IsShown() then Refresh() end
	end
end)

ns.Callbacks.Register("LayoutChanged", "SetupWindow", function(_, key)
	if panel and key == WINDOW_KEY and ns.Store.Module("Setup").readableNotes then
		Setup.RestyleText(panel)
		Widgets.RestyleUnder({ [panel] = true })
		FitStyles()
		PlaceLayouts()
		PlaceModules()
		panel.addons:Restyle()
	end
end)

ns.Callbacks.Register("ScaleChanged", "SetupWindow", function()
	if not (panel and panel:IsShown()) then return end
	panel.pages[1]:Restyle()
	Refresh()
	PlaceModules()
	panel.addons:Restyle()
end)

ns.Callbacks.Register("ThemeChanged", "SetupWindow", function()
	if panel then Refresh(); PlaceModules(); panel.addons:Restyle() end
end)
