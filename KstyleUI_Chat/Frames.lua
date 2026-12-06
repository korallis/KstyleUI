-- Frames.lua: restyles Blizzard's chat windows in place: their art, the tabs in the caps face with the selected one gilt and underlined, edit boxes, scroll bars, fonts and buttons.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Skin, Safe = K.Widgets, K.Tokens, K.Skin, K.Safe
local Format, Windows, Panel = ns.Format, ns.Windows, ns.Panel
local floor, max, min = math.floor, math.max, math.min

local Frames = {}
ns.Frames = Frames

local OUTLINES = { none = "", OUTLINE = "OUTLINE", THICKOUTLINE = "THICKOUTLINE" }
local EDIT_TEXTS = { "header", "headerSuffix", "languageHeader", "prompt", "NewcomerHint" }
local TAB_FILL_TOP, TAB_FILL_BOTTOM, TAB_FILL_PAD = 9, 1, 6
local TAB_GAP = 13.5
local UNDERLINE_UNITS = 1
local UNDERLINE_GLOW_UNITS = 5
local UNDERLINE_GLOW_ALPHA = 0.25
local CHEVRON = 8
local PROBE_SIZE = 12
local FADE_DEFAULT = 120
local WORLD_FLAGS = "OUTLINE"

local IsSecret = Format.IsSecret

local state = {
	active = false,
	settings = nil,
	watching = false,
	hooked = false,
	probe = nil,
}
local loads = {}
local styled = setmetatable({}, { __mode = "k" })
local logged = {}
local Lead

local function Log(message)
	K.DevTest.Log(ns.NAME, message)
end

local function LogOnce(key, message)
	if not logged[key] then
		logged[key] = true
		Log(message)
	end
end

local function IsText(v)
	return not IsSecret(v) and type(v) == "string"
end

local function Whole(v, low, high, fallback)
	if IsSecret(v) or type(v) ~= "number" or v ~= v then
		return fallback
	end
	return min(high, max(low, floor(v + 0.5)))
end

local function Halves(v, low, high, fallback)
	if IsSecret(v) or type(v) ~= "number" or v ~= v then
		return fallback
	end
	return min(high, max(low, floor(v * 2 + 0.5) / 2))
end

local function Verify(path)
	if not IsText(path) or path == "" then
		return false
	end
	local probe = state.probe
	if not probe then
		local holder = CreateFrame("Frame")
		holder:Hide()
		probe = Widgets.FontString(holder, "ARTWORK")
		state.probe = probe
	end
	local ok, loaded = pcall(Widgets.ApplyFont, probe, path, PROBE_SIZE, "")
	return ok and loaded ~= false
end

local function FontPath(path, role)
	if K.Theme.FollowsKit(path) then
		return (Tokens.Font(role))
	end
	if loads[path] == nil then
		loads[path] = Verify(path)
		if not loads[path] then
			LogOnce("font:" .. tostring(path), "the chat font " .. tostring(path) .. " did not load; chat uses KstyleUI's " .. role .. " font")
		end
	end
	return loads[path] and path or (Tokens.Font(role))
end

function Frames.Fonts(settings)
	local s = settings or state.settings
	local path = FontPath(s.font, "body")
	local flags = OUTLINES[s.fontOutline] or ""
	local size = Whole(ns.TextSize(s), ns.FONT_MIN, ns.FONT_MAX, Tokens.TypeDefault("chatSize"))
	local tabSize = Whole(s.tabFontSize, ns.FONT_MIN, ns.FONT_MAX, ns.defaults.tabFontSize)
	local tabPath = FontPath(s.tabFont, "caps")
	return path, size, flags, tabSize, tabPath
end

function Frames.EditFont(s, path, size)
	return s.editFont == "messages" and path or FontPath(s.editFont, "body"),
		s.editFontSize == ns.FOLLOW and size or Whole(s.editFontSize, ns.FONT_MIN, ns.FONT_MAX, size)
end

function Frames.TabGap(settings)
	return Halves(settings.tabSpacing, 0, 60, TAB_GAP)
end

function Frames.TilePad(settings)
	return min(Halves(settings.tabPadding, 0, 30, TAB_FILL_PAD), Frames.TabGap(settings) / 2)
end

function Frames.ApplyFont(object, path, size, flags)
	if type(object) ~= "table" or type(object.SetFont) ~= "function" then
		return
	end
	Widgets.ApplyFont(object, path, size, flags)
end

local function TabOf(frame)
	local name = frame:GetName()
	if not IsText(name) then
		return nil
	end
	local tab = _G[name .. "Tab"]
	if type(tab) == "table" then
		return tab
	end
	return nil
end

local function TabText(tab)
	if type(tab.Text) == "table" then
		return tab.Text
	end
	if type(tab.GetFontString) == "function" then
		return tab:GetFontString()
	end
	return nil
end

local function IsSelected(frame)
	if not frame.isDocked then
		return true
	end
	local dock = GENERAL_CHAT_DOCK
	if type(FCFDock_GetSelectedWindow) == "function" and type(dock) == "table" then
		return FCFDock_GetSelectedWindow(dock) == frame
	end
	return frame == ChatFrame1
end

local function Accent()
	local r, g, b = ns.Accent(state.settings)
	return r, g, b, 1
end

local function PaintGlow(glow, r, g, b)
	if type(glow.SetGradient) == "function" and type(CreateColor) == "function" then
		glow:SetColorTexture(Tokens.Color("white"))
		glow:SetGradient("VERTICAL", CreateColor(r, g, b, UNDERLINE_GLOW_ALPHA), CreateColor(r, g, b, 0))
	else
		glow:SetColorTexture(r, g, b, UNDERLINE_GLOW_ALPHA / 2)
	end
end

function Frames.TabLook(style, selected)
	local text
	if style == "plain" then
		text = selected and "capsGold" or (Widgets.Readability("chatTabs") and "labelMuted" or "muted")
	elseif style == "underline" then
		text = selected and "capsGold" or (Widgets.Readability("chatTabs") and "labelMuted" or "dim")
	end
	return text, selected and style == "underline", selected and style == "filled"
end

function Frames.PaintUnderline(line, glow, shown)
	local r, g, b = Widgets.LumenColor(Widgets.Medallions() and "accent" or "gilt")
	line:SetVertexColor(r, g, b, 1)
	line:SetShown(shown)
	if glow then
		PaintGlow(glow, r, g, b)
		glow:SetShown(shown)
	end
end

local function PaintTab(parts)
	local settings = state.settings
	if not settings or not parts.underline then
		return
	end
	local style = settings.tabStyle
	local selected = parts.selected == true
	if Widgets.Readability("chatTabs") then
		parts.chatPinning = true
		parts.frame:SetAlpha(selected and 1 or 0.8)
		parts.chatPinning = nil
	elseif parts.baseAlpha then
		parts.frame:SetAlpha(parts.baseAlpha)
	end
	local textColor, underlined, filled = Frames.TabLook(style, selected)
	Frames.PaintUnderline(parts.underline, parts.chatGlow, underlined)
	local fill = parts.backdrop
	if not fill and style == "filled" then
		fill = Skin.Backdrop(parts.frame, { shape = "tile", fill = "buttonFill", shadow = false, inset = {} })
	end
	if fill and style == "filled" then
		local inset, pad = fill.inset, Frames.TilePad(settings)
		inset.left, inset.right = Lead(parts.chatFrame) - pad, Frames.TabGap(settings) - pad
		inset.top, inset.bottom = TAB_FILL_TOP, TAB_FILL_BOTTOM
		fill:Restyle()
		local opacity = settings.tabOpacity ~= 1 and settings.tabOpacity or nil
		if fill.chrome and parts.chatOpacity ~= opacity then
			parts.chatOpacity = opacity
			fill.chrome:SetFill("buttonFill", opacity)
		end
	end
	if parts.wash then
		parts.wash:SetShown(filled)
		if filled and settings.tabOpacity ~= 1 then
			parts.wash:SetVertexColor(Widgets.Rgba("accent", Skin.TAB_WASH_ALPHA * settings.tabOpacity))
		end
		if fill and not parts.washFitted then
			parts.washFitted = true
			parts.wash:ClearAllPoints()
			parts.wash:SetAllPoints(fill)
		end
	end
	if fill then
		fill:SetShown(filled)
		if fill.chrome and settings.tabEdge == "panel" then
			fill.chrome:SetEdge("edgeInner")
		elseif fill.chrome then
			fill.chrome:SetEdgeRGBA(Accent())
		end
	end
	local text = parts.text
	if textColor and text and type(text.SetTextColor) == "function" then
		text:SetTextColor(Widgets.Rgba(textColor))
	end
end

local function TabCase(tab)
	local text = tab:GetText()
	if not IsText(text) or not state.settings then
		return
	end
	local side = Safe.Side(tab)
	if state.settings.tabCase == "upper" then
		local upper = text:upper()
		if upper ~= text then
			side.chatName = text
			tab:SetText(upper)
		end
	elseif side.chatName and text == side.chatName:upper() then
		tab:SetText(side.chatName)
		side.chatName = nil
	end
end

function Frames.PlaceGlow(glow, line)
	glow:ClearAllPoints()
	glow:SetPoint("BOTTOMLEFT", line, "TOPLEFT", 0, 0)
	glow:SetPoint("BOTTOMRIGHT", line, "TOPRIGHT", 0, 0)
	glow:SetHeight(Widgets.Snap(glow, UNDERLINE_GLOW_UNITS))
end

local function TabPoint(region, point, relative, relativePoint, x, y)
	if Widgets.Readability("snapEdges") then
		Widgets.Point(region, point, relative, relativePoint, x, y, true)
	else
		region:SetPoint(point, relative, relativePoint, x, y)
	end
end

local function LayoutTab(parts)
	local line, tab, glow = parts.underline, parts.frame, parts.chatGlow
	line:ClearAllPoints()
	if Widgets.Readability("chatTabs") then
		local text = parts.text or tab
		local pad = Widgets.Snap(tab, 2)
		TabPoint(line, "BOTTOMLEFT", text, "BOTTOMLEFT", -pad, -Widgets.Border(tab))
		TabPoint(line, "BOTTOMRIGHT", text, "BOTTOMRIGHT", pad, -Widgets.Border(tab))
	else
		TabPoint(line, "BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
		TabPoint(line, "BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
	end
	line:SetHeight(Widgets.Snap(line, UNDERLINE_UNITS))
	Frames.PlaceGlow(glow, line)
end

local function StyleTab(frame, tab)
	local keep = {}
	if type(tab.glow) == "table" then
		keep[tab.glow] = true
	end
	Skin.Strip(tab, { keep = keep })
	local parts = Skin.Tab(tab)
	if not parts then
		return
	end
	if not parts.chatPaint then
		local paint, layout = parts.Paint, parts.Layout
		parts.chatPaint = true
		local pinning = false
		local originalAlpha = tab:GetAlpha()
		if not IsSecret(originalAlpha) and type(originalAlpha) == "number" then parts.baseAlpha = originalAlpha end
		hooksecurefunc(tab, "SetAlpha", function(self, alpha)
			if not pinning and not parts.chatPinning and not IsSecret(alpha) and type(alpha) == "number" then parts.baseAlpha = alpha end
			if not state.active or not Widgets.Readability("chatTabs") or pinning or parts.chatPinning or IsSecret(alpha) or type(alpha) ~= "number" then
				return
			end
			local wanted = parts.selected and 1 or max(0.8, alpha)
			if alpha ~= wanted then
				pinning = true
				self:SetAlpha(wanted)
				pinning = false
			end
		end)
		parts.chatGlow = parts.underline:GetParent():CreateTexture(nil, "OVERLAY", nil, -1)
		parts.Paint = function(self)
			paint(self)
			PaintTab(self)
		end
		parts.Layout = function(self)
			layout(self)
			LayoutTab(self)
		end
		LayoutTab(parts)
	end
	parts.chatFrame = frame
	parts.selected = IsSelected(frame)
end

local function PaintEditFocus(box)
	local parts = Skin.Parts(box)
	local backdrop = parts and parts.backdrop
	if state.settings and backdrop and backdrop.chrome then
		backdrop.chrome:SetEdgeRGBA(Accent())
	end
end

local function StyleEdit(frame)
	local box = frame.editBox
	if type(box) ~= "table" or type(box.HookScript) ~= "function" then
		return
	end
	if Skin.EditBox(box, { inset = Panel.EditInsets(frame) }) then
		box:HookScript("OnEditFocusGained", PaintEditFocus)
	end
end

local function StyleBottomButton(button)
	if type(button) ~= "table" or type(button.GetRegions) ~= "function" then
		return
	end
	local keep = {}
	if type(button.Flash) == "table" then
		keep[button.Flash] = true
	end
	Skin.Strip(button, { keep = keep, watch = false })
	local overlay = CreateFrame("Frame", nil, button)
	overlay:SetAllPoints(button)
	local glyph = overlay:CreateTexture(nil, "OVERLAY")
	glyph:SetTexture((Tokens.Texture("glyphChevron")))
	glyph:SetPoint("CENTER", overlay, "CENTER")
	Widgets.Size(glyph, CHEVRON, CHEVRON)
	Widgets.Tint(glyph, "text")
end

local function Backdrop(frame)
	local parts = Skin.Parts(frame)
	local backdrop = parts and parts.backdrop
	if frame.isDocked then
		if backdrop then
			backdrop:Hide()
		end
		return
	end
	if not backdrop then
		backdrop = Skin.Backdrop(frame, { inset = Panel.UndockedInsets(frame) })
		if not backdrop then
			return
		end
		local box = frame.editBox
		if type(box) == "table" and type(box.HookScript) == "function" then
			local function Fit() if state.active then Backdrop(frame) end end
			box:HookScript("OnEditFocusGained", Fit)
			box:HookScript("OnEditFocusLost", Fit)
		end
	end
	backdrop.inset = Panel.UndockedInsets(frame)
	backdrop:Restyle()
	backdrop:Show()
	local s = state.settings
	local r, g, b = Tokens.Color("surface")
	backdrop.chrome:SetFillRGBA(r, g, b, s.panelOpacity)
	backdrop.chrome:SetShadow(s.shadow == true)
end

local function Grip(frame)
	local grip = frame.ResizeButton
	if type(grip) ~= "table" then
		return
	end
	if state.active and state.settings.lockSize == true and frame.isDocked then
		Safe.HideBlizzard(grip)
	else
		Safe.RestoreBlizzard(grip)
	end
end

local function HudSize()
	local Scale = K.Scale
	local size = Scale and type(Scale.UserScale) == "function" and Scale.UserScale()
	if type(size) ~= "number" or size <= 0 then
		return 1
	end
	return size
end

function Frames.Pitch(settings)
	local s = settings or state.settings
	local _, size = Frames.Fonts(s)
	local hud = HudSize()
	return size * hud, Halves(ns.LineSpacing(s), ns.SPACING_MIN, ns.SPACING_MAX, Tokens.TypeDefault("chatSpacing")) * hud
end

local function WorldText(frame)
	if type(frame.SetShadowOffset) ~= "function" then
		return
	end
	local offset = K.Scale.Border() / Widgets.ScaleFactor(frame)
	frame:SetShadowColor(Tokens.Color("textShadow"))
	frame:SetShadowOffset(offset, -offset)
end

local function ApplyFrame(frame)
	local s = state.settings
	local path, size, flags, tabSize, tabPath = Frames.Fonts()
	local editPath, editSize = Frames.EditFont(s, path, size)
	local hud = HudSize()
	size, tabSize, editSize = size * hud, tabSize * hud, editSize * hud
	local world = flags == "" and Panel.Bare(s)
	Frames.ApplyFont(frame, path, size, world and WORLD_FLAGS or flags)
	if world then
		WorldText(frame)
	end
	if type(frame.SetFading) == "function" then
		frame:SetFading(s.fade == true)
	end
	if type(frame.SetSpacing) == "function" then
		local _, spacing = Frames.Pitch(s)
		frame:SetSpacing(Panel.Spacing(frame) or Widgets.Snap(frame, spacing))
	end
	if s.fade == true and type(frame.SetTimeVisible) == "function" then
		frame:SetTimeVisible(Whole(s.fadeTime, 1, math.huge, FADE_DEFAULT))
	end
	local box = frame.editBox
	if type(box) == "table" then
		Frames.ApplyFont(box, editPath, editSize, flags)
		for _, key in ipairs(EDIT_TEXTS) do
			local text = box[key]
			if type(text) == "table" and type(text.GetObjectType) == "function" and text:GetObjectType() == "FontString" then
				Frames.ApplyFont(text, editPath, editSize, flags)
			end
		end
		local parts = Skin.Parts(box)
		if parts and parts.backdrop then
			parts.backdrop.inset = Panel.EditInsets(frame)
			parts.backdrop:Restyle()
		end
	end
	local tab = TabOf(frame)
	if tab then
		TabCase(tab)
		local text = TabText(tab)
		if type(text) == "table" and type(text.SetFont) == "function" then
			Widgets.SetFont(text, tabPath, Widgets.FontSize(text, tabSize), "")
			if type(text.SetShadowOffset) == "function" then
				text:SetShadowOffset(0, 0)
			end
		end
		local parts = Skin.Parts(tab)
		if parts and parts.chatPaint then
			parts:Paint()
		end
	end
	Grip(frame)
	Backdrop(frame)
end

local function Style(frame)
	if styled[frame] or not state.active then
		return
	end
	styled[frame] = true
	Skin.Strip(frame, { watch = false })
	if type(frame.buttonFrame) == "table" then
		Skin.Strip(frame.buttonFrame, { watch = false })
	end
	if type(frame.ScrollBar) == "table" and type(frame.ScrollBar.GetRegions) == "function" then
		Skin.ScrollBar(frame.ScrollBar)
	end
	StyleBottomButton(frame.ScrollToBottomButton)
	StyleEdit(frame)
	local tab = TabOf(frame)
	if tab then
		StyleTab(frame, tab)
	end
	ApplyFrame(frame)
	Panel.Sync()
end

local function ApplyAll()
	if not state.active then
		return
	end
	for _, frame in ipairs(Windows.List()) do
		if styled[frame] then
			ApplyFrame(frame)
		else
			Style(frame)
		end
	end
end

local function Buttons()
	local chat = ChatFrame1
	local column = type(chat) == "table" and chat.buttonFrame or nil
	if type(column) ~= "table" then
		return
	end
	local s = state.settings
	local icons = s and type(s.sideIcons) == "table" and s.sideIcons or {}
	local hide = state.active and s.buttons ~= true
	local frames = {
		{ column, hide }, { ChatAlertFrame, hide }, { QuickJoinToastButton, hide or (state.active and icons.friends == false) },
		{ ChatFrameMenuButton, state.active and icons.menu == false }, { ChatFrameChannelButton, state.active and icons.channels == false },
		{ ChatFrameToggleVoiceDeafenButton, state.active and icons.voice == false }, { ChatFrameToggleVoiceMuteButton, state.active and icons.voice == false },
	}
	for _, entry in ipairs(frames) do
		if type(entry[1]) == "table" then
			local action = entry[2] and Safe.HideBlizzard or Safe.RestoreBlizzard
			action(entry[1])
		end
	end
end

local function OnTabColors(tab, selected)
	local parts = Skin.Parts(tab)
	if parts and parts.chatPaint then
		parts.selected = selected and true or false
		parts:Paint()
		if Widgets.Readability("snapEdges") then LayoutTab(parts) end
	end
end

local function OnWindowName(frame)
	if type(frame) ~= "table" or not styled[frame] then
		return
	end
	local tab = TabOf(frame)
	if tab then
		Safe.Side(tab).chatName = nil
		TabCase(tab)
	end
end

function Lead(frame)
	local overhang = 0
	local bg = type(frame) == "table" and frame.Background
	if type(bg) == "table" and type(bg.GetPoint) == "function" then
		local point, _, _, x = bg:GetPoint(1)
		if not IsSecret(point) and not IsSecret(x) and point == "TOPLEFT" and type(x) == "number" then
			overhang = -x
		end
	end
	return overhang
end

function Frames.FitTabs(dock)
	local frames = type(dock) == "table" and dock.DOCKED_CHAT_FRAMES
	if type(frames) ~= "table" then
		return
	end
	for _, frame in ipairs(frames) do
		local tab = TabOf(frame)
		local text = tab and TabText(tab)
		if text and type(text.SetPoint) == "function" then
			text:ClearAllPoints()
			text:SetPoint("LEFT", tab, "LEFT", Widgets.Snap(text, Lead(frame)), -7.85)
			if type(text.SetWidth) == "function" and type(tab.SetWidth) == "function" then
				text:SetWidth(0)
				local measure = type(text.GetUnboundedStringWidth) == "function" and text.GetUnboundedStringWidth or text.GetStringWidth
				local width = type(measure) == "function" and measure(text) or nil
				if not IsSecret(width) and type(width) == "number" and width > 0 then
					text:SetWidth(width)
					tab:SetWidth(width + Widgets.Snap(tab, Frames.TabGap(state.settings or ns.defaults)))
				end
			end
			local parts = Skin.Parts(tab)
			if parts and parts.chatPaint and Widgets.Readability("snapEdges") then LayoutTab(parts) end
		end
	end
end

local function OnDocking(frame)
	if state.active and type(frame) == "table" and styled[frame] then
		ApplyFrame(frame)
		Panel.Sync()
		Panel.Schedule()
	end
end

local function ForgetWindowFonts()
	for _, frame in ipairs(Windows.List()) do
		Widgets.ForgetFont(frame)
	end
end

local pick

local function OnFontSize(button, _, size)
	if not state.active then
		return
	end
	ForgetWindowFonts()
	if size == nil and type(button) == "table" then
		size = button.value
	end
	size = Whole(size, ns.FONT_MIN, ns.FONT_MAX, nil)
	if size == nil then
		return
	end
	if pick then
		pick.size = size
		return
	end
	pick = { size = size }
	C_Timer.After(0, function()
		local done = pick
		pick = nil
		if not state.active then
			return
		end
		if done.automatic or done.size == state.settings.fontSize then
			ApplyAll()
			return
		end
		K.Options.Write(ns.NAME, "fontSize", done.size)
	end)
end

local function OnAutomaticSize()
	if pick then
		pick.automatic = true
	end
end

local function OnDockTabs(dock)
	if state.active then
		Frames.FitTabs(dock)
	end
end

local HOOKS = {
	{ "FCFDock_UpdateTabs", OnDockTabs, "a tab click puts the names back in Blizzard's fixed width" },
	{ "FCFTab_UpdateColors", OnTabColors, "the selected tab keeps the game's look until it is clicked" },
	{ "FCF_SetWindowName", OnWindowName, "renamed tabs keep the case the player typed" },
	{ "FCF_DockFrame", OnDocking, "docking a window does not update its glass" },
	{ "FCF_UnDockFrame", OnDocking, "undocking a window does not update its glass" },
	{ "FCF_SetChatWindowFontSize", OnFontSize, "a size picked from the tab menu lasts until the next reload" },
	{ "FCF_CopyChatSettings", OnAutomaticSize, "a new window's copied size could be mistaken for a pick" },
	{ "FCF_ResetChatWindow", OnAutomaticSize, "a reset window's default size could be mistaken for a pick" },
	{ "FCF_ResetChatWindows", OnAutomaticSize, "reset windows' default size could be mistaken for a pick" },
}

local function Hook()
	if state.hooked then
		return
	end
	state.hooked = true
	for _, hook in ipairs(HOOKS) do
		if type(_G[hook[1]]) == "function" then
			hooksecurefunc(hook[1], hook[2])
		else
			Log(hook[1] .. " is missing; " .. hook[3])
		end
	end
end

local function OnChatWindows()
	C_Timer.After(0, function()
		Windows.Scan()
		ForgetWindowFonts()
		ApplyAll()
	end)
end

function Frames.Start(settings)
	state.active = true
	state.settings = settings
	Hook()
	if not state.watching then
		state.watching = true
		Windows.Watch(Style)
	end
	ApplyAll()
	Buttons()
	K.Events.Register(ns.NAME, "UPDATE_CHAT_WINDOWS", OnChatWindows)
end

function Frames.Refresh(settings)
	state.settings = settings
	ApplyAll()
	Buttons()
end

function Frames.Stop()
	state.active = false
	K.Events.Unregister(ns.NAME, "UPDATE_CHAT_WINDOWS")
	Buttons()
	for _, frame in ipairs(Windows.List()) do
		Grip(frame)
	end
end
