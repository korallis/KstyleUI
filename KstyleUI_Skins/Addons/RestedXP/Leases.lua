-- Leases.lua: the look KstyleUI lends, for one showing, to frames and widgets RestedXP shows but does not own (a menu library's lists, AceGUI's pooled windows and widgets, a dropdown library's list): a glass panel under the frame with its own art veiled, a label of KstyleUI's own over a widget's hushed text, a kit control over its control and the widget's font swapped for the one drawn, all given back when the frame hides.
local _, ns = ...

local K = KstyleUI
local Skin, Tokens, Widgets = K.Skin, K.Tokens, K.Widgets
local Style, Skins, Kit, Lumen = ns.Style, ns.Skins, ns.PartC, ns.Lumen

local RestedXP = ns.RestedXP

local Leases = {}
RestedXP.Leases = Leases

local MODULE = "Skins"
local KEY = "restedXP"

local WEAK = { __mode = "k" }
local panels = setmetatable({}, WEAK)
local veiled = setmetatable({}, WEAK)
local hooked = setmetatable({}, WEAK)
local temporary = setmetatable({}, WEAK)

local function Active()
	return K.Modules.IsRunning(MODULE) and Skins.IsOn(KEY)
end

local function IsTable(value)
	return type(value) == "table"
end

local function Plain(value)
	return type(value) == "number" and not Widgets.IsSecret(value)
end

local function IsTexture(region)
	return IsTable(region) and type(region.GetObjectType) == "function" and region:GetObjectType() == "Texture"
end

local function PlainText(value)
	if Widgets.IsSecret(value) or type(value) ~= "string" then
		return ""
	end
	return value
end

Leases.IsTable, Leases.Plain, Leases.IsTexture, Leases.PlainText = IsTable, Plain, IsTexture, PlainText

local function RestyleDressPanel(panel)
	panel:SetFrameLevel(math.max(0, panel:GetParent():GetFrameLevel() - 1))
end

function Leases.Dress(frame, rise)
	local panel = panels[frame]
	if not panel then
		panel = CreateFrame("Frame", nil, frame)
		panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, rise and Widgets.Snap(panel, Tokens.Size(rise)) or 0)
		panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
		panel.chrome = Widgets.Chrome(panel, { shape = "panel", fill = "surface", popup = true })
		panel.Restyle = RestyleDressPanel
		RestyleDressPanel(panel)
		panels[frame] = panel
	end
	panel:Show()
	return panel
end

function Leases.Panel(frame)
	return panels[frame]
end

local function Veil(frame, region)
	if not IsTable(region) or type(region.SetAlpha) ~= "function" then
		return
	end
	local list = veiled[frame] or {}
	veiled[frame] = list
	if list[region] == nil then
		list[region] = region:GetAlpha()
	end
	region:SetAlpha(0)
end

Leases.Veil = Veil

local function Undress(frame)
	for region, alpha in pairs(veiled[frame] or {}) do
		region:SetAlpha(alpha)
	end
	veiled[frame] = nil
	local panel = panels[frame]
	if panel then
		panel:Hide()
	end
end

local function UndressOnHide(frame)
	if not hooked[frame] then
		hooked[frame] = true
		frame:HookScript("OnHide", Undress)
	end
end

Leases.UndressOnHide = UndressOnHide

local function OnScreen(frame)
	while IsTable(frame) and type(frame.IsShown) == "function" do
		local shown = frame:IsShown()
		if Widgets.IsSecret(shown) or not shown then
			return false
		end
		frame = type(frame.GetParent) == "function" and frame:GetParent() or nil
	end
	return true
end

Leases.OnScreen = OnScreen

local function Temporary(root)
	if not OnScreen(root) then
		return nil
	end
	local entry = temporary[root]
	if not entry then
		entry = { active = false, controls = {}, fonts = {}, art = {}, dimmed = {}, heights = {} }
		temporary[root] = entry
		root:HookScript("OnHide", function()
			entry.active = false
			for _, control in pairs(entry.controls) do
				control:Hide()
				control.leased = nil
			end
			for text, font in pairs(entry.fonts) do
				if font.object and type(text.SetFontObject) == "function" then
					text:SetFontObject(font.object)
				end
				local path, size = text:GetFont()
				if not Plain(size) or Widgets.IsSecret(path) or path ~= font[1] or size ~= font[2] then
					text:SetFont(font[1], font[2], font[3])
				end
			end
			entry.fonts = {}
			for text, height in pairs(entry.heights) do
				text:SetHeight(height)
			end
			entry.heights = {}
		end)
	end
	entry.active = true
	UndressOnHide(root)
	return entry
end

local function Text(root, text, role, color, shape)
	if not IsTable(text) or type(text.GetText) ~= "function" then
		return
	end
	local entry = Temporary(root)
	if not entry then
		return
	end
	local holder = entry.controls[text]
	local caps = role == "caps"
	local function Word(value)
		holder.label:SetText(caps and K.Locale.Upper(PlainText(value)) or value)
	end
	local function Seen()
		local shown = type(text.IsShown) ~= "function" or text:IsShown()
		holder:SetShown(Widgets.IsSecret(shown) or shown ~= false)
	end
	local function Fit()
		if shape ~= "fit" or type(text.SetHeight) ~= "function" or type(text.GetHeight) ~= "function" then
			return
		end
		local own = entry.heights[text]
		if own == nil then
			own = text:GetHeight()
			if not Plain(own) then
				return
			end
			entry.heights[text] = own
		end
		local needed = holder.label:GetStringHeight()
		text:SetHeight(Plain(needed) and needed > own and needed or own)
	end
	local function Own(given)
		local path, size, flags = given:GetFont()
		if type(path) ~= "string" or Widgets.IsSecret(path) or not Plain(size) then
			return false
		end
		entry.fonts[given] = { path, size, flags, object = type(given.GetFontObject) == "function" and given:GetFontObject() or nil }
		return true
	end
	local function Lease()
		local label = holder.label
		if caps then
			local headings = Widgets.Readability("sectionHeadings")
			Style.ApplyFont(label, "caps", Lumen.Size(holder, headings and 10 * K.Theme.FontScale() or Lumen.CAP_SIZE))
			Widgets.TextColor(label, "capsGold")
			if headings then label:SetTextColor(Tokens.Color("capsGold")) end
		else
			Style.Text(label, role, entry.dimmed[text] and "textDisabled" or color)
		end
		if shape == "button" or type(text.GetFont) ~= "function" or type(text.SetFont) ~= "function" then
			return
		end
		if entry.fonts[text] == nil and not Own(text) then
			return
		end
		local path, size, flags = label:GetFont()
		if type(path) == "string" and Plain(size) then
			holder.busy = true
			pcall(text.SetFont, text, path, size, flags)
			holder.busy = false
		end
	end
	if not holder then
		holder = CreateFrame("Frame", nil, text:GetParent())
		holder:SetAllPoints(text)
		local label = Widgets.FontString(holder, "OVERLAY")
		if shape == "fit" then
			label:SetPoint("TOPLEFT", text, "TOPLEFT", 0, 0)
			label:SetPoint("TOPRIGHT", text, "TOPRIGHT", 0, 0)
			label:SetJustifyH(text:GetJustifyH())
			label:SetJustifyV("TOP")
		elseif shape then
			local side = text:GetJustifyH()
			side = (side == "LEFT" or side == "RIGHT") and side or "CENTER"
			label:SetPoint(side, text, side, 0, 0)
			label:SetWordWrap(false)
		else
			label:SetAllPoints(text)
			label:SetJustifyH(text:GetJustifyH())
			label:SetJustifyV(text:GetJustifyV())
		end
		holder.label = label
		holder.busy = false
		holder.Restyle = function()
			if Active() and entry.active and holder.leased then
				Lease()
				Fit()
			end
		end
		if shape == "fit" then
			holder:SetScript("OnSizeChanged", function()
				if Active() and entry.active and holder.leased then Fit() end
			end)
		end
		Style.Track(holder)
		entry.controls[text] = holder
		hooksecurefunc(text, "SetText", function(_, value)
			if Active() and entry.active and holder.leased then
				Word(value)
				Fit()
			end
		end)
		for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
			if type(text[method]) == "function" then
				hooksecurefunc(text, method, function()
					if Active() and entry.active and holder.leased then Seen() end
				end)
			end
		end
		for _, method in ipairs({ "SetFont", "SetFontObject" }) do
			if type(text[method]) == "function" then
				hooksecurefunc(text, method, function()
					if Active() and entry.active and holder.leased and not holder.busy and entry.fonts[text] and Own(text) then
						Lease()
						Fit()
					end
				end)
			end
		end
	end
	holder.leased = true
	Veil(root, text)
	Lease()
	Word(text:GetText())
	Seen()
	Fit()
end

Leases.Text = Text

function Leases.Control(root, source, kind)
	if not IsTable(source) or type(source.GetRegions) ~= "function" then
		return
	end
	local entry = Temporary(root)
	if not entry then
		return
	end
	local control = entry.controls[source]
	if not control then
		local art = {}
		entry.art[source] = art
		for _, region in ipairs({ source:GetRegions() }) do
			if IsTexture(region) then art[#art + 1] = region end
		end
		for _, key in ipairs(RestedXP.ART) do
			if IsTable(source[key]) then art[#art + 1] = source[key] end
		end
		control = CreateFrame(kind == "Button" and "Button" or kind == "ScrollBar" and "Slider" or "EditBox", nil, source)
		control:SetAllPoints(source)
		control:SetFrameLevel(source:GetFrameLevel() + 1)
		control:EnableMouse(false)
		if kind == "Button" then
			Kit.Button(control)
			local normal = type(source.GetNormalTexture) == "function" and source:GetNormalTexture()
			if IsTexture(normal) then
				local holder = CreateFrame("Frame", nil, control)
				holder:SetAllPoints(control)
				local icon = holder:CreateTexture(nil, "OVERLAY")
				icon:SetAllPoints(normal)
				icon:SetTexture(normal:GetTexture())
				icon:SetDesaturated(true)
				icon:SetVertexColor(Style.Accent())
				control.Restyle = function()
					if Active() and entry.active and control.leased then icon:SetVertexColor(Style.Accent()) end
				end
				Style.Track(control)
			end
		elseif kind == "EditBox" then
			control:SetAutoFocus(false)
			Skin.EditBox(control)
		else
			local thumb = type(source.GetThumbTexture) == "function" and source:GetThumbTexture()
			if IsTable(thumb) then
				local texture = control:CreateTexture(nil, "OVERLAY")
				texture:SetAllPoints(thumb)
				control.Thumb = texture
				art[#art + 1] = thumb
			end
			for _, key in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
				local button = source[key]
				if IsTable(button) then
					for _, region in ipairs({ button:GetRegions() }) do
						if IsTexture(region) then art[#art + 1] = region end
					end
					local proxy = CreateFrame("Button", nil, control)
					proxy:SetAllPoints(button)
					proxy:EnableMouse(false)
					control[key] = proxy
				end
			end
			Kit.ScrollBar(control)
		end
		entry.controls[source] = control
	end
	for _, region in ipairs(entry.art[source] or {}) do Veil(root, region) end
	control:Show()
	control.leased = true
	if kind == "Button" and type(source.GetFontString) == "function" then
		local text = source:GetFontString()
		Text(root, text, "body", "text", "button")
		if not control.state then
			control.state = function()
				if not (Active() and entry.active and control.leased) then
					return
				end
				local on = type(source.IsEnabled) ~= "function" or source:IsEnabled()
				local enabled = Widgets.IsSecret(on) or on ~= false
				if enabled then control:Enable() else control:Disable() end
				local holder = IsTable(text) and entry.controls[text]
				if holder then
					entry.dimmed[text] = not enabled or nil
					holder.Restyle()
				end
			end
			source:HookScript("OnEnable", control.state)
			source:HookScript("OnDisable", control.state)
		end
		control.state()
	elseif kind == "EditBox" and type(source.GetFont) == "function" then
		if not entry.fonts[source] then entry.fonts[source] = { source:GetFont() } end
		source:SetFont(Style.Font("body"))
		if not control.face then
			control.face = CreateFrame("Frame", nil, control)
			control.face.Restyle = function()
				if Active() and entry.active and control.leased and entry.fonts[source] then source:SetFont(Style.Font("body")) end
			end
			Style.Track(control.face)
		end
	end
end

function Leases.Holder(root, text)
	local entry = temporary[root]
	return entry and entry.controls[text]
end
