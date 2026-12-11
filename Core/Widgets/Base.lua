-- Base.lua: the widget kit's shared parts: settings, the restyle registry, text, sliced textures, motion, Escape, placement and sound.
local _, ns = ...

local Widgets = {}
ns.Widgets = Widgets

local Tokens, Scale, Motion, L = ns.Tokens, ns.Scale, ns.Motion, ns.L
local abs, ceil, floor, max, min = math.abs, math.ceil, math.floor, math.max, math.min

local SECTION = "Widgets"
local DEFAULT_CARD_MATERIAL = "ForgedBrackets"
local FALLBACK_FONT = "GameFontHighlight"
local PANEL_OPACITY_MIN, PANEL_OPACITY_MAX, PANEL_OPACITY_STEP = 0.5, 1, 0.01
local TOOLTIP_SCALE_MIN, TOOLTIP_SCALE_MAX, TOOLTIP_SCALE_STEP = 0.75, 1.5, 0.05
local RINGS = { 2, 3, 4, 5, 6, 8, 10, 12, 16, 20, 24, 32 }
local INSET_GAP = "gapSmall"
local BORDER_UNITS = 1
local LINE_HEIGHT_SHARE = 1.2
local CHAR_WIDTH_SHARE = 0.5

Widgets.TEXTURE_TEXELS = {
	forgedFrame1 = 32,
	forgedFrame2 = 64,
	forgedFrame3 = 128,
	lumenShape = 128,
	cardShape = 128,
	lumenOutline = 128,
	ringLine2 = 128,
	ringLine3 = 128,
	ringLine4 = 128,
	ringLine5 = 128,
	ringLine6 = 128,
	ringLine8 = 128,
	ringLine10 = 128,
	ringLine12 = 128,
	ringLine16 = 128,
	ringLine20 = 128,
	ringLine24 = 128,
	ringLine32 = 128,
	chamferTile = 128,
	shadow = 128,
	lumenShadow = 128,
	medActionSlab = 128,
	medUnitSlab = 128,
	medUnitSlabCap = 128,
	medCardEdge = 128,
	medAuraBorder = 64,
	medGroupTile = 64,
	medGroupTargetRing = 64,
}
local TEXELS = Widgets.TEXTURE_TEXELS

local IsSecret = ns.IsSecret
Widgets.IsSecret = IsSecret

function Widgets.WholePercent(value)
	if IsSecret(value) then return value end
	return ceil(value)
end

local function Point(breakpoint, abbreviation, significand, fraction)
	return { breakpoint = breakpoint, abbreviation = abbreviation, significandDivisor = significand, fractionDivisor = fraction, abbreviationIsGlobal = false }
end

local function Points(unit)
	return {
		Point(1000000000 * unit, "B", 100000000 * unit, 10),
		Point(1000000 * unit, "M", 100000 * unit, 10),
		Point(1000 * unit, "K", 100 * unit, 10),
		Point(1, "", unit, 1),
	}
end

local POINTS = { [1] = Points(1), [100] = Points(100) }
local PROBES = { { 0.5, "0" }, { 412.7, "412" }, { 1240, "1.2K" }, { 12400, "12.4K" }, { 1240000, "1.2M" } }
local secretOptions = {}

local function SecretOptions(unit)
	if secretOptions[unit] ~= nil then return secretOptions[unit] or nil end
	secretOptions[unit] = false
	if type(AbbreviateNumbers) ~= "function" then
		return nil
	end
	local options = { breakpointData = POINTS[unit] }
	for i = 1, #PROBES do
		local value = PROBES[i][1] * unit
		if value >= 1 then
			local ok, text = pcall(AbbreviateNumbers, value, options)
			if not ok or IsSecret(text) or text ~= PROBES[i][2] then
				return nil
			end
		end
	end
	secretOptions[unit] = options
	return options
end

function Widgets.ShortNumber(value, unit)
	unit = unit or 1
	if IsSecret(value) then
		local options = SecretOptions(unit)
		if options then
			return AbbreviateNumbers(value, options)
		end
		if unit == 1 and type(AbbreviateLargeNumbers) == "function" then
			return AbbreviateLargeNumbers(value)
		end
		return ""
	end
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return ""
	end
	local sign = value < 0 and "-" or ""
	value = abs(value)
	local points = POINTS[unit]
	for i = 1, #points do
		local point = points[i]
		if value >= point.breakpoint then
			return sign .. (floor(value / point.significandDivisor) / point.fractionDivisor) .. point.abbreviation
		end
	end
	return "0"
end

function Widgets.Restricted(region)
	if type(region.IsAnchoringRestricted) ~= "function" then
		return false
	end
	local restricted = region:IsAnchoringRestricted()
	return IsSecret(restricted) or restricted == true
end

function Widgets.Edges(region)
	if Widgets.Restricted(region) then
		return false, false, false, false
	end
	return region:GetLeft(), region:GetRight(), region:GetTop(), region:GetBottom()
end

local Log, LogOnce = ns.Logger(SECTION)
Widgets.Log, Widgets.LogOnce = Log, LogOnce

local function IsNumberIn(v, low, high)
	return not IsSecret(v) and type(v) == "number" and v == v and v >= low and v <= high
end

local function IsBoolean(v)
	return type(v) == "boolean"
end

local _, _, _, SURFACE_ALPHA = Tokens.Color("surface")

Widgets.defaults = {
	general = { brandedWelcome = true },
	cardMaterial = DEFAULT_CARD_MATERIAL,
	ornaments = "Full",
	panelOpacity = SURFACE_ALPHA,
	shadows = false,
	sounds = true,
	tooltipScale = 1,
	resizeDebounce = true,
}

local VALID = {
	ornaments = function(v)
		return not IsSecret(v) and (v == "Off" or v == "Subtle" or v == "Full")
	end,
	cardMaterial = function(v)
		return not IsSecret(v) and type(v) == "string" and Tokens.Material(v) ~= nil
	end,
	panelOpacity = function(v)
		return IsNumberIn(v, PANEL_OPACITY_MIN, PANEL_OPACITY_MAX)
	end,
	shadows = IsBoolean,
	sounds = IsBoolean,
	resizeDebounce = IsBoolean,
	tooltipScale = function(v)
		return IsNumberIn(v, TOOLTIP_SCALE_MIN, TOOLTIP_SCALE_MAX)
	end,
}

function Widgets.Setting(key)
	local valid = VALID[key]
	if not valid then
		error("KstyleUI.Widgets.Setting: unknown setting " .. tostring(key), 2)
	end
	local Store = ns.Store
	if Store.IsLoaded() then
		local value = Store.Module(SECTION)[key]
		if valid(value) then
			return value
		end
	end
	return Widgets.defaults[key]
end

function Widgets.Schema()
	local function Frames() return ns.HudStyle.Current() == "frames" end
	Widgets.schema = {
		{ type = "header", label = L["First-run setup"] },
		{ type = "toggle", key = "general.brandedWelcome", label = L["Branded welcome page"], help = L["Logo, HUD previews and highlights in setup. Turn off for the original welcome page."] },
		{ type = "header", label = L["Ornaments"], showWhen = Frames },
		{ type = "segmented", key = "ornaments", label = L["Ornaments"], help = L["Adds forged trim without changing the HUD layout or its colours."], showWhen = Frames, options = { { value = "Off", label = L["Off"] }, { value = "Subtle", label = L["Subtle"] }, { value = "Full", label = L["Full"] } } },
		{ type = "header", label = L["Card material"], showWhen = Frames },
		{
			type = "dropdown", key = "cardMaterial", label = L["Material"], showWhen = Frames,
			help = L["Choose the surface of KstyleUI's cards and windows. Glass keeps the original smoked glass."],
			options = {
				{ value = "Glass", label = L["Glass"] },
				{ value = "Flat", label = L["Flat"] },
				{ value = "Slate", label = L["Slate"] },
				{ value = "ForgedTicks", label = L["Forged iron, gilt ticks"] },
				{ value = "ForgedBrackets", label = L["Forged iron, brackets"] },
			},
		},
		{ type = "header", label = L["Panel appearance"] },
		{
			type = "slider", key = "panelOpacity", label = L["Panel opacity"],
			help = L["How solid the selected material looks. Glass keeps the original smoked-glass opacity."],
			min = PANEL_OPACITY_MIN, max = PANEL_OPACITY_MAX, step = PANEL_OPACITY_STEP,
		},
		{
			type = "toggle", key = "shadows", label = L["Panel shadows"],
			help = L["Draws a soft shadow around KstyleUI's panels, windows and tooltips."],
		},
		{ type = "header", label = L["Feedback"] },
		{
			type = "toggle", key = "sounds", label = L["Interface sounds"],
			help = L["Plays a soft click when you press KstyleUI's buttons, tabs and switches."],
		},
		{ type = "header", label = L["Tooltips"] },
		{
			type = "slider", key = "tooltipScale", label = L["Tooltip size"],
			help = L["Makes the tooltips on KstyleUI's own controls larger or smaller."],
			min = TOOLTIP_SCALE_MIN, max = TOOLTIP_SCALE_MAX, step = TOOLTIP_SCALE_STEP,
		},
		{ type = "header", label = L["Window resizing"] },
		{
			type = "toggle", key = "resizeDebounce", label = L["Wait for window resizing to stop"],
			help = L["Keeps the HUD at its previous size until 120 ms after the last window resize."],
		},
	}
	return Widgets.schema
end

ns.Store.RegisterDefaults(SECTION, Widgets.defaults)
ns.Options.Register(SECTION, Widgets.Schema)

local tracked = {}
local owners = setmetatable({}, { __mode = "k" })
local skipped = {}
local NONE = {}

function Widgets.Track(widget)
	tracked[#tracked + 1] = widget
	return widget
end

function Widgets.ModuleRoot(frame, module)
	owners[frame] = module
	return frame
end

local REGION_FIELDS = { "owner", "holder", "frame", "bar", "button", "target" }

local function Region(widget)
	if type(widget.GetParent) == "function" then
		return widget
	end
	for i = 1, #REGION_FIELDS do
		local region = widget[REGION_FIELDS[i]]
		if type(region) == "table" and type(region.GetParent) == "function" then
			return region
		end
	end
	return nil
end

local function Under(node, roots, seen)
	local start, under = node, false
	while node do
		local known = seen[node]
		if known ~= nil or roots[node] then
			under = known ~= false
			break
		end
		local ok, parent = pcall(node.GetParent, node)
		if not ok then
			break
		end
		node = parent
	end
	while start and start ~= node do
		seen[start] = under
		start = start:GetParent()
	end
	return under
end

local stopped, followLater = {}, {}

local function StoppedModule(region)
	if next(stopped) == nil then
		return nil
	end
	local node = region
	while node do
		local module = owners[node]
		if module then
			return stopped[module] and not ns.Modules.IsRunning(module) and module or nil
		end
		local ok, parent = pcall(node.GetParent, node)
		if not ok then
			return nil
		end
		node = parent
	end
	return nil
end

local function DeferModulesOff()
	local Modules, off = ns.Modules, {}
	for frame, module in pairs(owners) do
		if Modules.IsRegistered(module) and not Modules.IsRunning(module) then
			off[frame] = module
			local roots = skipped[module] or {}
			roots[frame] = true
			skipped[module] = roots
		end
	end
	return off
end

local function WidgetsUnder(roots)
	if next(roots) == nil then
		return NONE
	end
	local under, seen = {}, {}
	for i = 1, #tracked do
		local widget = tracked[i]
		local region = Region(widget)
		if region and Under(region, roots, seen) then
			under[widget] = true
		end
	end
	return under
end

local function RestyleWidgets(off)
	local skip = WidgetsUnder(off)
	for i = 1, #tracked do
		local widget = tracked[i]
		if not skip[widget] then
			ns.Call(widget.Restyle, widget)
		end
	end
end

function Widgets.RestyleAll()
	RestyleWidgets(DeferModulesOff())
end

function Widgets.RestyleUnder(roots, only)
	if next(roots) == nil then
		return
	end
	local seen = {}
	for i = 1, #tracked do
		local widget = tracked[i]
		local region = Region(widget)
		if (region == nil or Under(region, roots, seen)) and (only == nil or only(widget)) then
			ns.Call(widget.Restyle, widget)
			seen = {}
		end
	end
end

local STEEL_NAMES = { gilt = "steel", giltLit = "steelLit", giltDim = "steelDim", capsGold = "steelLit", materialGold = "steel" }
local STEEL_STANDINS = { steel = "muted", steelLit = "textEmphasis", steelDim = "dim", steelFill = "materialFlat", steelEdge = "materialFlatEdge" }
local steelKnown = {}

function Widgets.Medallions()
	return ns.HudStyle.Current() == "medallions"
end

function Widgets.ColorName(name)
	if STEEL_NAMES[name] and Widgets.Medallions() then
		name = STEEL_NAMES[name]
	end
	local standin = STEEL_STANDINS[name]
	if standin then
		local known = steelKnown[name]
		if known == nil then
			known = pcall(Tokens.Color, name)
			steelKnown[name] = known
		end
		if not known then
			return standin
		end
	end
	return name
end

local STEEL_TEXTURE_STANDINS = { medMinimapRing = "ringBevel", medMinimapMask = "orbMask" }
local STEEL_MATERIAL = { fill = "medCardFill", edge = "medRimLit" }

function Widgets.TextureName(name)
	local standin = STEEL_TEXTURE_STANDINS[name]
	if standin then
		local known = steelKnown[name]
		if known == nil then
			known = pcall(Tokens.Texture, name)
			steelKnown[name] = known
		end
		if not known then
			return standin, true
		end
	end
	return name, false
end

function Widgets.SteelMaterial()
	return STEEL_MATERIAL
end

function Widgets.Rgba(name, alphaScale)
	local r, g, b, a = Tokens.Color(Widgets.ColorName(name))
	return r, g, b, (a or 1) * (alphaScale or 1)
end

function Widgets.Tint(region, name, alphaScale)
	region:SetVertexColor(Widgets.Rgba(name, alphaScale))
end

function Widgets.Mix(r1, g1, b1, a1, r2, g2, b2, a2, t)
	return r1 + (r2 - r1) * t, g1 + (g2 - g1) * t, b1 + (b2 - b1) * t, a1 + (a2 - a1) * t
end

function Widgets.MixTokens(nameA, alphaA, nameB, alphaB, t)
	local r1, g1, b1, a1 = Widgets.Rgba(nameA, alphaA)
	local r2, g2, b2, a2 = Widgets.Rgba(nameB, alphaB)
	return Widgets.Mix(r1, g1, b1, a1, r2, g2, b2, a2, t)
end

local textRole = setmetatable({}, { __mode = "k" })
Widgets.CapsSized = setmetatable({}, { __mode = "k" })

local function TextFrame(text)
	if type(text.GetEffectiveScale) == "function" then
		return text
	end
	return nil
end

local function TextFactor(text)
	local frame = TextFrame(text)
	return frame and Widgets.ScaleFactor(frame) or 1
end

local fitted = setmetatable({}, { __mode = "k" })
local Previewed

function Widgets.Fitted(text, on)
	fitted[text] = on ~= false or nil
	return text
end

local previews = setmetatable({}, { __mode = "k" })

function Widgets.MarkPreview(frame)
	previews[frame] = true
	return frame
end

function Previewed(text)
	if next(previews) == nil then
		return false
	end
	local node = text
	while type(node) == "table" and type(node.GetParent) == "function" do
		node = node:GetParent()
		if previews[node] then
			return true
		end
	end
	return false
end

function Widgets.IsFitted(text)
	return fitted[text] == true
end

local function SnapSize(size, f, text)
	local px = Scale.Pixel(1) / f
	local snapped = floor(size / px + 0.5) * px
	local least = Scale.TextFloor() * px
	if snapped >= least then
		return snapped
	end
	if text and fitted[text] then
		return max(px, snapped)
	end
	if text and Previewed(text) then
		return max(px, floor(Scale.TextFloor() * min(1, f) + 0.5) * px, snapped)
	end
	return least
end

local function SetShadow(text, x, y, r, g, b, a)
	if r then
		local cr, cg, cb, ca = text:GetShadowColor()
		if cr ~= r or cg ~= g or cb ~= b or ca ~= a then
			text:SetShadowColor(r, g, b, a)
		end
	end
	local cx, cy = text:GetShadowOffset()
	if cx ~= x or cy ~= y then
		text:SetShadowOffset(x, y)
	end
end

local SHADOW_R, SHADOW_G, SHADOW_B, SHADOW_A = Tokens.Color("textShadow")

local function Shadow(text, flags, f, plain)
	local face = flags ~= "" or Tokens.FaceShadow((text:GetFont()))
	if not face or flags ~= "" and (plain or ns.Appearance and not ns.Appearance.Readability("softBacking")) then
		return SetShadow(text, 0, 0)
	end
	local offset = Scale.Border() / f
	if face == true then
		return SetShadow(text, offset, -offset, SHADOW_R, SHADOW_G, SHADOW_B, SHADOW_A)
	end
	return SetShadow(text, face.x * offset, -face.y * offset, SHADOW_R, SHADOW_G, SHADOW_B, face.alpha)
end

function Widgets.FontSize(text, size)
	return SnapSize(size, TextFactor(text), text)
end

function Widgets.TextShadow(text, flags)
	Shadow(text, flags or "", TextFactor(text))
end

local trackers = setmetatable({}, { __mode = "k" })

local function Side(point)
	if point:find("LEFT", 1, true) then
		return "LEFT"
	end
	if point:find("RIGHT", 1, true) then
		return "RIGHT"
	end
	return "CENTER"
end

local function TrackShift(text, state)
	local first = state.points[1]
	if state.pad == 0 or not first then
		return 0
	end
	local left, right = false, false
	for _, p in ipairs(state.points) do
		local side = Side(p.point)
		left, right = left or side == "LEFT", right or side == "RIGHT"
	end
	local side = (state.width or (left and right)) and state.justify or Side(first.point)
	local shift = (side == "RIGHT" and state.pad) or (side == "CENTER" and state.pad / 2) or 0
	local f = TextFactor(text)
	return Scale.Snap(shift * f) / f
end

local function Anchor(text, state, p, shift)
	if not p.rel then
		state.native.SetPoint(text, p.point, p.x + shift, p.y)
	elseif not p.relPoint then
		state.native.SetPoint(text, p.point, p.rel, p.x + shift, p.y)
	else
		state.native.SetPoint(text, p.point, p.rel, p.relPoint, p.x + shift, p.y)
	end
end

local function Refresh(text, state)
	local shift = TrackShift(text, state)
	if shift == state.shift then
		return false
	end
	state.shift = shift
	state.native.ClearAllPoints(text)
	for _, p in ipairs(state.points) do
		Anchor(text, state, p, shift)
	end
	return true
end

local function Tracker(text)
	local state = trackers[text]
	if state then
		return state
	end
	local native = {
		SetPoint = text.SetPoint,
		GetPoint = text.GetPoint,
		ClearAllPoints = text.ClearAllPoints,
		SetJustifyH = text.SetJustifyH,
		SetWidth = text.SetWidth,
		SetSize = text.SetSize,
	}
	state = { pad = 0, shift = 0, justify = "CENTER", points = {}, spare = {}, native = native }
	trackers[text] = state
	for i = 1, text:GetNumPoints() do
		local point, rel, relPoint, x, y = native.GetPoint(text, i)
		state.points[i] = { point = point, rel = rel or false, relPoint = relPoint or false, x = x, y = y }
	end
	function text.SetPoint(self, point, a, b, c, d)
		local points = state.points
		local at = #points + 1
		for i, existing in ipairs(points) do
			if existing.point == point then
				at = i
			end
		end
		local p = points[at]
		if not p then
			local spare = state.spare
			p = spare[#spare]
			if p then
				spare[#spare] = nil
			else
				p = { point = false, rel = false, relPoint = false, x = 0, y = 0 }
			end
			points[at] = p
		end
		p.point, p.rel, p.relPoint, p.x, p.y = point, false, false, 0, 0
		if type(a) == "number" then
			p.x, p.y = a, b or 0
		elseif type(b) == "number" then
			p.rel, p.x, p.y = a, b, c or 0
		else
			p.rel, p.relPoint, p.x, p.y = a or false, b or false, c or 0, d or 0
		end
		if not Refresh(self, state) then
			Anchor(self, state, p, state.shift)
		end
	end
	function text.GetPoint(self, i)
		local p = state.points[i or 1]
		if not p then
			return nil
		end
		local _, rel, relPoint = native.GetPoint(self, i or 1)
		return p.point, rel, relPoint, p.x, p.y
	end
	function text.ClearAllPoints(self)
		local points, spare = state.points, state.spare
		for i = #points, 1, -1 do
			spare[#spare + 1] = points[i]
			points[i] = nil
		end
		state.shift = 0
		native.ClearAllPoints(self)
	end
	function text.SetJustifyH(self, justify)
		state.justify = justify
		native.SetJustifyH(self, justify)
		Refresh(self, state)
	end
	function text.SetWidth(self, width)
		state.width = type(width) == "number" and width > 0
		native.SetWidth(self, width)
		Refresh(self, state)
	end
	function text.SetSize(self, width, height)
		state.width = type(width) == "number" and width > 0
		native.SetSize(self, width, height)
		Refresh(self, state)
	end
	return state
end

function Widgets.TrackPad(text)
	local state = trackers[text]
	return state and state.pad or 0
end

function Widgets.SyncTracking(text)
	if type(text.GetNumPoints) ~= "function" then
		return
	end
	local path, size = text:GetFont()
	local tracking = type(path) == "string" and type(size) == "number" and Tokens.FaceTracking(path) or 0
	if tracking ~= 0 or trackers[text] then
		local state = Tracker(text)
		state.pad = tracking * (type(size) == "number" and size or 0)
		Refresh(text, state)
	end
end

local unset = setmetatable({}, { __mode = "k" })
local familyOn = setmetatable({}, { __mode = "k" })
local CAN_MAKE_FAMILIES = type(CreateFontFamily) == "function"
local FAMILY_TYPES = { FontString = true, EditBox = true }

local FONT_OBJECT_LOOK = {
	{ "GetJustifyH", "SetJustifyH" },
	{ "GetJustifyV", "SetJustifyV" },
	{ "GetSpacing", "SetSpacing" },
	{ "GetIndentedWordWrap", "SetIndentedWordWrap" },
}
local lookBeforeFamily = {}

local function SetRegionFamily(region, family)
	local r, g, b, a = region:GetTextColor()
	for i, look in ipairs(FONT_OBJECT_LOOK) do
		local get = region[look[1]]
		if type(get) == "function" then
			lookBeforeFamily[i] = get(region)
		else
			lookBeforeFamily[i] = nil
		end
	end
	region:SetFontObject(family)
	if not (IsSecret(r) or IsSecret(g) or IsSecret(b) or IsSecret(a)) and type(r) == "number" then
		region:SetTextColor(r, g, b, a)
	end
	for i, look in ipairs(FONT_OBJECT_LOOK) do
		local value = lookBeforeFamily[i]
		if not IsSecret(value) and value ~= nil and type(region[look[2]]) == "function" then
			region[look[2]](region, value)
		end
	end
end

local function SetFontObjectFaces(font, path, height, flags)
	if font:SetFont(path, height, flags) == false then
		return false
	end
	for _, standIn in ipairs(ns.Locale.StandIns(path)) do
		local member = font:GetFontObjectForAlphabet(standIn.alphabet)
		if member and member ~= font then
			member:SetFont(standIn.path, height, flags)
		end
	end
	return true
end

function Widgets.SaveFontMembers(font, saved)
	if not CAN_MAKE_FAMILIES then
		return
	end
	for _, alphabet in ipairs(ns.Locale.ALPHABETS) do
		local member = font:GetFontObjectForAlphabet(alphabet)
		if member and member ~= font and not saved[member] then
			saved[member] = { member:GetFont() }
		end
	end
end

function Widgets.RestoreFontMembers(saved)
	for member, font in pairs(saved) do
		local file, height, flags = font[1], font[2], font[3]
		if not (IsSecret(file) or IsSecret(height) or IsSecret(flags)) and type(file) == "string" and type(height) == "number" then
			member:SetFont(file, height, flags or "")
		end
		saved[member] = nil
	end
end

function Widgets.SetFont(target, path, height, flags)
	if not CAN_MAKE_FAMILIES then
		return target:SetFont(path, height, flags) ~= false
	end
	local kind = target:GetObjectType()
	if kind == "Font" then
		return SetFontObjectFaces(target, path, height, flags)
	end
	local family = false
	if FAMILY_TYPES[kind] then
		family = ns.Fonts.Family(path, height, flags)
	end
	familyOn[target] = family
	if not family then
		return target:SetFont(path, height, flags) ~= false
	end
	SetRegionFamily(target, family)
	return true
end

local function KeepsFamily(text, sameFace, path, height, flags)
	local family = familyOn[text]
	if family then
		return not unset[text] and family == ns.Fonts.Family(path, height, flags) and text:GetFontObject() == family
	end
	return sameFace and (family == false or not FAMILY_TYPES[text:GetObjectType()] or ns.Fonts.Family(path, height, flags) == nil)
end

function Widgets.ApplyFont(text, path, size, flags, plain, panel)
	if IsSecret(size) or type(size) ~= "number" or size ~= size or size <= 0 or size == math.huge then
		return false
	end
	flags = flags or ""
	local f = TextFactor(text)
	if IsSecret(f) or type(f) ~= "number" or f ~= f or f <= 0 or f == math.huge then
		return false
	end
	local height = SnapSize(size, f, text)
	if IsSecret(height) or type(height) ~= "number" or height ~= height or height == math.huge or height == -math.huge then
		return false
	end
	height = max(1, height)
	local current, currentHeight, currentFlags = text:GetFont()
	local same = not unset[text] and current == path and currentHeight == height and currentFlags == flags
	local ok
	if not CAN_MAKE_FAMILIES then
		ok = same or text:SetFont(path, height, flags) ~= false
	else
		same = KeepsFamily(text, same, path, height, flags)
		ok = same or Widgets.SetFont(text, path, height, flags)
	end
	unset[text] = not ok or nil
	Shadow(text, flags, f, plain or panel)
	if not plain then
		Widgets.SyncTracking(text)
	end
	if not same then
		Widgets.Refollow(text)
	end
	return ok
end

function Widgets.StyleText(text, role)
	role = role or textRole[text] or "body"
	textRole[text] = role
	if role == "caps" and Widgets.CapsSized[text] ~= nil then
		return Widgets.CapsSize(text, Widgets.CapsSized[text])
	end
	local path, size, flags = Tokens.Font(role)
	if not Widgets.ApplyFont(text, path, size, flags) then
		text:SetFontObject(FALLBACK_FONT)
		Widgets.TextShadow(text, flags)
		Widgets.LogOnce("font:" .. path, "the font " .. path .. " did not load; text uses " .. FALLBACK_FONT)
	end
end

local styleText = Widgets.StyleText
function Widgets.SetOutline(flags)
	Widgets.StyleText = flags and function(text, role)
		role = role or textRole[text] or "body"
		textRole[text] = role
		local path, size = Tokens.Font(role)
		if role == "caps" and Widgets.CapsSized[text] ~= nil or not Widgets.ApplyFont(text, path, size, flags, nil, true) then
			return styleText(text, role)
		end
	end or styleText
end

local baseFont

function Widgets.FontString(parent, layer)
	if not baseFont and type(CreateFont) == "function" and _G[FALLBACK_FONT] then
		baseFont = CreateFont("KstyleUIBaseFont")
		baseFont:CopyFontObject(_G[FALLBACK_FONT])
		baseFont:SetShadowOffset(0, 0)
	end
	local text = parent:CreateFontString(nil, layer or "OVERLAY")
	text:SetFontObject(baseFont or FALLBACK_FONT)
	return text
end

local COVER_FOLLOW_INTERVAL = 0.1
local covers = setmetatable({}, { __mode = "k" })

local function Place(overlay, entry)
	local visual = entry.visual
	if Widgets.Restricted(visual) then
		return false
	end
	local left, bottom, width, height = visual:GetRect()
	if IsSecret(left) or IsSecret(bottom) or IsSecret(width) or IsSecret(height) then
		return false
	end
	if type(left) ~= "number" or type(bottom) ~= "number" or type(width) ~= "number" or type(height) ~= "number" then
		return false
	end
	local own, theirs = overlay:GetEffectiveScale(), visual:GetEffectiveScale()
	if IsSecret(own) or IsSecret(theirs) or type(own) ~= "number" or type(theirs) ~= "number" or own <= 0 then
		return false
	end
	local ratio = theirs / own
	local x, y, w, h = left * ratio, bottom * ratio, width * ratio, height * ratio
	if entry.x == x and entry.y == y and entry.w == w and entry.h == h then
		return true
	end
	entry.x, entry.y, entry.w, entry.h = x, y, w, h
	overlay:ClearAllPoints()
	overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
	overlay:SetSize(w, h)
	return true
end

local function StopFollowing(overlay)
	local entry = covers[overlay]
	if entry and entry.ticker then
		entry.ticker:Cancel()
		entry.ticker = nil
	end
end

local function Follow(overlay)
	local entry = covers[overlay]
	if not entry or not entry.visual or not overlay:IsShown() then
		StopFollowing(overlay)
		return
	end
	if not InCombatLockdown() then
		Place(overlay, entry)
	end
end

function Widgets.Cover(overlay, visual)
	local entry = covers[overlay]
	if not entry then
		entry = {}
		covers[overlay] = entry
		overlay:HookScript("OnHide", StopFollowing)
	end
	entry.visual = visual
	entry.x, entry.y, entry.w, entry.h = nil, nil, nil, nil
	if not Place(overlay, entry) then
		entry.visual = nil
		return false
	end
	if not entry.ticker and C_Timer and type(C_Timer.NewTicker) == "function" then
		entry.ticker = C_Timer.NewTicker(COVER_FOLLOW_INTERVAL, function()
			Follow(overlay)
		end)
	end
	return true
end

function Widgets.CoverOnce(overlay, visual)
	return Place(overlay, { visual = visual })
end

function Widgets.Text(parent, role, colorName, layer)
	local text = Widgets.FontString(parent, layer)
	Widgets.StyleText(text, role or "body")
	text:SetTextColor(Widgets.Rgba(colorName or "text"))
	return text
end

function Widgets.SetText(text, value)
	if IsSecret(value) then
		text:SetText(value)
		return
	end
	if value == nil then
		text:SetText("")
		return
	end
	local _, upper = Tokens.TextStyle(textRole[text] or "body")
	if upper and type(value) == "string" then
		value = ns.Locale.Upper(value)
	end
	text:SetText(value)
	Widgets.Refollow(text)
end

function Widgets.TextColor(text, name, alphaScale)
	text:SetTextColor(Widgets.Rgba(name, alphaScale))
end

function Widgets.TextWidth(text, fallback)
	local width = text.GetUnboundedStringWidth and text:GetUnboundedStringWidth()
	if IsSecret(width) or type(width) ~= "number" then
		return fallback
	end
	return width - Widgets.TrackPad(text)
end

function Widgets.TextHeight(text, fallback)
	local height = text:GetStringHeight()
	if IsSecret(height) or type(height) ~= "number" or height <= 0 then
		return fallback
	end
	return height
end

function Widgets.LineHeight(text)
	local _, size = text:GetFont()
	if IsSecret(size) or type(size) ~= "number" or size <= 0 then
		size = Tokens.Size("body")
	end
	return size * LINE_HEIGHT_SHARE, size
end

function Widgets.WrappedHeight(text, width)
	local line, size = Widgets.LineHeight(text)
	local value = text:GetText()
	if IsSecret(value) or type(value) ~= "string" or value == "" then
		return 0
	end
	if IsSecret(width) or type(width) ~= "number" or width <= 0 then
		return line
	end
	text:SetWidth(width)
	local height = text:GetStringHeight()
	if not IsSecret(height) and type(height) == "number" and height > 0 then
		return height
	end
	local lines = 0
	for paragraph in (value .. "\n"):gmatch("(.-)\n") do
		lines = lines + max(1, ceil(#paragraph * size * CHAR_WIDTH_SHARE / width))
	end
	return lines * line
end

local scaleGeneration, ancestryGeneration = 0, 0
local factors = setmetatable({}, { __mode = "k" })
local scaleWatched = setmetatable({}, { __mode = "k" })

local function InvalidateScale()
	scaleGeneration = scaleGeneration + 1
end

Widgets.InvalidateScale = InvalidateScale

local function OnScale(frame, value)
	local watched = scaleWatched[frame]
	if IsSecret(value) then
		watched.scale = nil
	elseif watched.scale == value then
		return
	else
		watched.scale = value
	end
	InvalidateScale()
end

local function OnParent(frame, parent)
	local watched = scaleWatched[frame]
	if watched.parent == parent then return end
	watched.parent = parent
	ancestryGeneration = ancestryGeneration + 1
	InvalidateScale()
end

local function ManagedScale(frame)
	if not frame or Widgets.Restricted(frame) then
		return false
	end
	local watched = scaleWatched[frame]
	if watched and watched.ancestry == ancestryGeneration then
		return true
	end
	if frame:GetObjectType() == "AuraButton" then
		return false
	end
	if frame ~= Scale.Root() and not ManagedScale(frame:GetParent()) then
		return false
	end
	if not watched then
		watched = { scale = frame:GetScale(), parent = frame:GetParent() }
		scaleWatched[frame] = watched
		hooksecurefunc(frame, "SetScale", OnScale)
		hooksecurefunc(frame, "SetParent", OnParent)
		if type(frame.SetIgnoreParentScale) == "function" then
			hooksecurefunc(frame, "SetIgnoreParentScale", InvalidateScale)
		end
	end
	watched.ancestry = ancestryGeneration
	return true
end

function Widgets.ScaleFactor(frame)
	local cached = factors[frame]
	if cached and cached.managed and cached.generation == scaleGeneration then
		return cached.factor
	end
	local managed
	if cached and cached.ancestry == ancestryGeneration then
		managed = cached.managed
	else
		managed = ManagedScale(frame)
	end
	local own = frame:GetEffectiveScale()
	local root = managed and Scale.Effective() or Scale.Root():GetEffectiveScale()
	if IsSecret(own) or IsSecret(root) or type(own) ~= "number" or type(root) ~= "number" or own <= 0 or root <= 0 then
		return 1
	end
	local factor = own / root
	cached = cached or {}
	cached.factor, cached.generation = factor, scaleGeneration
	cached.managed, cached.ancestry = managed, ancestryGeneration
	factors[frame] = cached
	return factor
end

local function SnapIn(units, f)
	return Scale.Snap(units * f) / f
end

function Widgets.Snap(frame, units)
	return SnapIn(units, Widgets.ScaleFactor(frame))
end

function Widgets.DotGap(fontSize, pixel, em)
	if IsSecret(fontSize) or type(fontSize) ~= "number" or fontSize ~= fontSize or fontSize <= 0 then
		fontSize = 0
	end
	if IsSecret(pixel) or type(pixel) ~= "number" or pixel ~= pixel or pixel <= 0 then
		pixel = 1
	end
	if IsSecret(em) or type(em) ~= "number" or em ~= em or em <= 0 then
		em = 0
	end
	local snapped = math.floor(em * fontSize / pixel + 0.5) * pixel
	if snapped < pixel then
		return pixel
	end
	return snapped
end

function Widgets.Border(frame)
	return Scale.Border() / Widgets.ScaleFactor(frame)
end

local POINT_SHARES = {
	TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}

local function PixelsOf(region)
	if Widgets.Restricted(region) then
		return nil
	end
	local w, h = region:GetWidth(), region:GetHeight()
	local px = Scale.Pixel(1) / Widgets.ScaleFactor(region)
	w = not IsSecret(w) and type(w) == "number" and w == w and w / px or nil
	h = not IsSecret(h) and type(h) == "number" and h == h and h / px or nil
	return w, h
end

function Widgets.Remainder(region)
	local w, h = PixelsOf(region)
	return w and floor(w + 0.5) - w or 0, h and floor(h + 0.5) - h or 0
end

local function Waits(region, fn, ...)
	if type(region.IsProtected) ~= "function" or Widgets.MayMove(region) then
		return false
	end
	local args = { n = select("#", ...), ... }
	ns.Combat.Queue(function()
		fn(unpack(args, 1, args.n))
	end)
	return true
end

local helped = setmetatable({}, { __mode = "k" })
local keptOut = setmetatable({}, { __mode = "k" })

function Widgets.KeepOut(frame)
	keptOut[frame] = true
	return frame
end

local function Inside(region)
	if next(keptOut) == nil then
		return false
	end
	local node = region
	while node do
		if keptOut[node] then
			return true
		end
		node = node:GetParent()
	end
	return false
end
local dependents = setmetatable({}, { __mode = "k" })

local function OnPixel(raw, relShare, relPx, ownShare, ownPx)
	local target = relShare * (relPx or 0) - (ownShare == 0.5 and ownPx and ownPx / 2 or 0)
	return floor(raw + target + 0.5) - target
end

local function Plain(region)
	if Widgets.Restricted(region) then
		return false
	end
	if type(region.IsAnchoringSecret) == "function" then
		local secret = region:IsAnchoringSecret()
		if IsSecret(secret) or secret == true then
			return false
		end
	end
	return true
end

local function EdgeOrigin(relative, hard)
	if not hard or not Plain(relative) then return 0, 0 end
	local left, right, top, bottom = Widgets.Edges(relative)
	if IsSecret(left) or IsSecret(top) or type(left) ~= "number" or type(top) ~= "number"
		or left ~= left or top ~= top then return 0, 0 end
	local pixel = Scale.Pixel(1) / Widgets.ScaleFactor(relative)
	local width, height
	if relative:GetObjectType() == "FontString" then
		if not IsSecret(right) and type(right) == "number" and right == right then width = (right - left) / pixel end
		if not IsSecret(bottom) and type(bottom) == "number" and bottom == bottom then height = (top - bottom) / pixel end
	end
	return left / pixel, -top / pixel, width, height
end

local function IsFrame(region)
	if type(region.IsObjectType) ~= "function" then
		return false
	end
	local frame = region:IsObjectType("Frame")
	return not IsSecret(frame) and frame == true
end

local function Record(region)
	local record = helped[region]
	if not record then
		record = { points = {} }
		helped[region] = record
	end
	return record
end

local Reown, Refollow
local keeping, mirroring, replaying, Mirror, PlaceKept = setmetatable({}, { __mode = "k" }), 0, false, nil, nil
local followed, following = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local TEXT_CHANGES = { "SetText", "SetFormattedText", "SetFont", "SetFontObject", "SetWidth" }

local function HookText(text)
	if followed[text] or type(text.IsObjectType) ~= "function" then
		return
	end
	local isText = text:IsObjectType("FontString")
	if IsSecret(isText) or isText ~= true then
		return
	end
	followed[text] = true
	for _, method in ipairs(TEXT_CHANGES) do
		hooksecurefunc(text, method, function(self)
			Refollow(self)
		end)
	end
end

local function HookFollow(frame)
	if dependents[frame] and not followed[frame] and type(frame.HookScript) == "function" and IsFrame(frame) then
		followed[frame] = frame:HookScript("OnSizeChanged", Refollow) ~= false
	end
end

function Widgets.Point(region, point, relativeTo, relativePoint, x, y, hard)
	local relative = relativeTo or region:GetParent()
	relativePoint = relativePoint or point
	local own, rel = POINT_SHARES[point], POINT_SHARES[relativePoint]
	if not (own and rel) then
		error("KstyleUI.Widgets.Point: unknown anchor point " .. tostring(own and relativePoint or point), 2)
	end
	if Waits(region, Widgets.Point, region, point, relativeTo, relativePoint, x, y, hard) then
		return
	end
	Mirror(region, Widgets.Point, region, point, relativeTo, relativePoint, x, y, hard)
	local px = Scale.Pixel(1) / Widgets.ScaleFactor(region)
	local ownW, ownH
	local kind = not Widgets.Restricted(region) and region:GetObjectType()
	if kind and not IsSecret(kind) and kind ~= "FontString" then
		ownW, ownH = PixelsOf(region)
	end
	local relW, relH
	if type(relative) == "table" and relative.GetWidth then
		relW, relH = PixelsOf(relative)
	end
	local ox, oy, edgeW, edgeH = EdgeOrigin(relative, hard)
	relW, relH = edgeW or relW, edgeH or relH
	local dx = OnPixel(ox + (x or 0) / px, rel[1], relW, own[1], ownW) - ox
	local dy = oy - OnPixel(oy - (y or 0) / px, 1 - rel[2], relH, 1 - own[2], ownH)
	region:SetPoint(point, relative, relativePoint, dx * px, dy * px)
	if Inside(region) then
		return
	end
	local record = Record(region)
	local entry = record.points[point]
	if entry then
		entry[1], entry[2], entry[3], entry[4], entry[5], entry[6], entry[7] = relative, relativePoint, x, y, dx * px, dy * px, hard
	else
		record.points[point] = { relative, relativePoint, x, y, dx * px, dy * px, hard }
	end
	if (own[1] ~= 0 or own[2] ~= 1) and not region.kstyleOwnHooked and type(region.HookScript) == "function" and IsFrame(region) then
		region.kstyleOwnHooked = region:HookScript("OnSizeChanged", Reown) ~= false
	end
	if type(relative) == "table" and (rel[1] ~= 0 or rel[2] ~= 1) then
		local set = dependents[relative]
		if not set then
			set = setmetatable({}, { __mode = "k" })
			dependents[relative] = set
		end
		set[region] = true
		HookFollow(relative)
		HookText(relative)
	end
end

local function Anchored(region, point, relative, relativePoint, x, y)
	if not Plain(region) then
		return false
	end
	for i = 1, region:GetNumPoints() do
		local own, to, toPoint, ox, oy = region:GetPoint(i)
		if IsSecret(own) or IsSecret(to) or IsSecret(toPoint) or IsSecret(ox) or IsSecret(oy) then
			return false
		end
		if own == point then
			return to == relative and toPoint == relativePoint and type(ox) == "number" and type(oy) == "number"
				and abs(ox - x) < 1e-6 and abs(oy - y) < 1e-6
		end
	end
	return false
end

local function Refill(region)
	if region.kstyleFilling then
		return
	end
	region.kstyleFilling = true
	local fill = region.kstyleFill
	pcall(Widgets.Fill, region, fill[1], fill[2], fill[3], fill[4], fill[5], fill[6])
	region.kstyleFilling = false
end

function Widgets.Fill(region, relativeTo, left, top, right, bottom, hard)
	local relative = relativeTo or region:GetParent()
	local requested = region.kstyleFill or {}
	requested[1], requested[2], requested[3], requested[4], requested[5] = relativeTo, left, top, right, bottom
	requested[6] = hard
	region.kstyleFill = requested
	if Waits(region, Widgets.Fill, region, relativeTo, left, top, right, bottom, hard) then
		return
	end
	Mirror(region, Widgets.Fill, region, relativeTo, left, top, right, bottom, hard)
	local px = Scale.Pixel(1) / Widgets.ScaleFactor(region)
	local w, h = PixelsOf(relative)
	local ox, oy = EdgeOrigin(relative, hard)
	local l, t = floor(ox + (left or 0) / px + 0.5) - ox, floor(oy + (top or 0) / px + 0.5) - oy
	local r, b = (right or 0) / px, (bottom or 0) / px
	local dx, dy = -floor(r + 0.5), floor(b + 0.5)
	if w then
		dx = floor(ox + w - r + 0.5) - ox - w
	end
	if h then
		dy = oy + h - floor(oy + h - b + 0.5)
	end
	if not (Anchored(region, "TOPLEFT", relative, "TOPLEFT", l * px, -t * px) and Anchored(region, "BOTTOMRIGHT", relative, "BOTTOMRIGHT", dx * px, dy * px) and region:GetNumPoints() == 2) then
		region:ClearAllPoints()
		region:SetPoint("TOPLEFT", relative, "TOPLEFT", l * px, -t * px)
		region:SetPoint("BOTTOMRIGHT", relative, "BOTTOMRIGHT", dx * px, dy * px)
	end
	if Inside(region) then
		return
	end
	local record = Record(region)
	local fill = record.fill
	if fill then
		fill[1], fill[2], fill[3], fill[4], fill[5], fill[6], fill[7], fill[8], fill[9] = relative, left, top, right, bottom, l * px, -t * px, dx * px, dy * px
	else
		record.fill = { relative, left, top, right, bottom, l * px, -t * px, dx * px, dy * px }
	end
	record.fill[10] = hard
	if not region.kstyleSettles and type(region.HookScript) == "function" and IsFrame(region) then
		region.kstyleSettles = region:HookScript("OnSizeChanged", Refill) ~= false
	end
	HookFollow(region)
end

local function Depth(region)
	local depth, node = 0, region:GetParent()
	while node do
		if not Plain(node) then
			return nil
		end
		depth, node = depth + 1, node:GetParent()
	end
	return depth
end

local function Replay(region, record, only)
	for point, p in pairs(record.points) do
		if (only == nil or p[1] == only) and Anchored(region, point, p[1], p[2], p[5], p[6]) then
			Widgets.Point(region, point, p[1], p[2], p[3], p[4], p[7])
		end
	end
end

function Reown(region)
	local record = helped[region]
	if not record or region.kstyleReowning then
		return
	end
	region.kstyleReowning = true
	pcall(Replay, region, record)
	region.kstyleReowning = false
end

function Refollow(frame)
	local set = dependents[frame]
	if not set or following[frame] then
		return
	end
	following[frame] = true
	for region in pairs(set) do
		local record = helped[region]
		local module = record and StoppedModule(region)
		if module then
			local regions = followLater[module] or setmetatable({}, { __mode = "k" })
			regions[region] = true
			followLater[module] = regions
		elseif record then
			pcall(Replay, region, record, frame)
		end
	end
	following[frame] = nil
end

local function FollowAgain(module)
	local regions = followLater[module]
	followLater[module] = nil
	for region in pairs(regions or NONE) do
		local record = helped[region]
		if record then
			pcall(Replay, region, record)
		end
	end
end

Widgets.Refollow = Refollow

local function AskedSide(value, set, asked)
	if not IsSecret(value) and type(value) == "number" and abs(value - set) < 1e-6 then
		return asked
	end
	return nil
end

local function Asked(region, record)
	local size = record and record.size
	if not size then
		return nil
	end
	local w, h = AskedSide(region:GetWidth(), size[3], size[1]), AskedSide(region:GetHeight(), size[4], size[2])
	if w and h then
		return w, h
	end
	return nil
end

function Widgets.TakeSize(region)
	local record = helped[region]
	local size = record and record.size
	if not size then
		return nil, nil
	end
	record.size = nil
	return AskedSide(region:GetWidth(), size[3], size[1]), AskedSide(region:GetHeight(), size[4], size[2])
end

local function PlaceRecorded(region, record)
	local aw, ah = Asked(region, record)
	if aw then
		Widgets.Size(region, aw, ah)
	end
	local fill = record.fill
	if fill and Anchored(region, "TOPLEFT", fill[1], "TOPLEFT", fill[6], fill[7]) and Anchored(region, "BOTTOMRIGHT", fill[1], "BOTTOMRIGHT", fill[8], fill[9]) then
		Widgets.Fill(region, fill[1], fill[2], fill[3], fill[4], fill[5], fill[10])
	end
	Replay(region, record)
end

function Widgets.PlaceAgain(roots, own)
	local list, depth, seen = {}, {}, type(own) == "table" and own.seen or {}
	for region in pairs(helped) do
		local d = (roots == nil or Under(region, roots, seen)) and Plain(region) and Depth(region)
		if d then
			list[#list + 1] = region
			depth[region] = d
		end
	end
	table.sort(list, function(a, b)
		return depth[a] < depth[b]
	end)
	if not own and not replaying then
		for kept in pairs(keeping) do
			PlaceKept(kept, list)
		end
	end
	mirroring = mirroring + 1
	for _, region in ipairs(list) do
		pcall(PlaceRecorded, region, helped[region])
	end
	mirroring = mirroring - 1
end

function Widgets.Size(frame, width, height)
	if type(frame.IsProtected) == "function" and not Widgets.MayMove(frame) then
		ns.Combat.Queue(function()
			Widgets.Size(frame, width, height)
		end)
		return
	end
	Mirror(frame, Widgets.Size, frame, width, height)
	local f = Widgets.ScaleFactor(frame)
	local w, h = SnapIn(width, f), SnapIn(height, f)
	frame:SetSize(w, h)
	if Inside(frame) then
		return
	end
	Refollow(frame)
	local record = Record(frame)
	local size = record.size
	if size then
		size[1], size[2], size[3], size[4] = width, height, w, h
	else
		record.size = { width, height, w, h }
	end
	HookFollow(frame)
end

function Widgets.Inset(frame, radius, gap)
	local f = frame and Widgets.ScaleFactor(frame) or 1
	return SnapIn(radius / 2 + Scale.Border() / f + Tokens.Size(gap or INSET_GAP), f)
end

function Widgets.InsetUnits(radius, gap)
	return radius / 2 + BORDER_UNITS + Tokens.Size(gap or INSET_GAP)
end

function Widgets.WindowInset(frame)
	return Widgets.Inset(frame, Tokens.Size("radius"), "gapMedium")
end

Widgets.RING_INSET = 8 / 128

function Widgets.Crisp(texture)
	if type(texture.SetSnapToPixelGrid) == "function" then
		texture:SetSnapToPixelGrid(true)
	end
	if type(texture.SetTexelSnappingBias) == "function" then
		texture:SetTexelSnappingBias(0)
	end
	return texture
end

local function Unbiased(texture)
	if type(texture.SetSnapToPixelGrid) == "function" then
		texture:SetSnapToPixelGrid(false)
	end
	if type(texture.SetTexelSnappingBias) == "function" then
		texture:SetTexelSnappingBias(0)
	end
	return texture
end

local SOFT = { lumenShadow = true, shadow = true }
local RUN_PIECES = { 2, 4, 6, 8 }
local RUNS = { lumenOutline = true }
Widgets.HOLLOW = { lumenOutline = true, lumenShadow = true, forgedFrame1 = true, forgedFrame2 = true, forgedFrame3 = true, medAuraBorder = true, medGroupTargetRing = true }
for _, lines in ipairs(RINGS) do
	RUNS["ringLine" .. lines] = true
	Widgets.HOLLOW["ringLine" .. lines] = true
end

local function SliceCoords(texture, piece, f)
	local col, row = (piece - 1) % 3, floor((piece - 1) / 3)
	local x0 = (col == 0 and 0) or (col == 1 and f) or (1 - f)
	local x1 = (col == 0 and f) or (col == 1 and 1 - f) or 1
	local y0 = (row == 0 and 0) or (row == 1 and f) or (1 - f)
	local y1 = (row == 0 and f) or (row == 1 and 1 - f) or 1
	texture:SetTexCoord(x0, x1, y0, y1)
end

local function CreateTexture(owner, layer, sublevel)
	if type(owner.AttachTexture) == "function" then
		local texture = owner:AttachTexture()
		texture:SetDrawLayer(layer, sublevel)
		return texture
	end
	return owner:CreateTexture(nil, layer, nil, sublevel)
end

local function NewTexture(owner, layer, sublevel, path)
	local texture = Unbiased(CreateTexture(owner, layer, sublevel))
	if path then
		texture:SetTexture(path)
	else
		texture:SetColorTexture(Tokens.Color("white"))
	end
	return texture
end

local MaterializeSlice

local function PaintSlice(p, name)
	local path, texels = Tokens.Texture(name)
	local f = texels / TEXELS[name]
	p.texture = name
	p.runs = RUNS[name] == true
	if p.pending then
		return
	end
	for piece = 1, 9 do
		if p.runs and piece % 2 == 0 then
			Widgets.Crisp(p[piece])
			p[piece]:SetColorTexture(Tokens.Color("white"))
		else
			p[piece]:SetTexture(path)
			SliceCoords(p[piece], piece, f)
		end
	end
	if Widgets.HOLLOW[name] then
		p[5]:Hide()
	end
end

Widgets.PaintSlice = PaintSlice

local function AnchorRuns(p, thickness)
	thickness = thickness or false
	if p.runThickness == thickness then
		return
	end
	local placed = p.runThickness ~= nil
	p.runThickness = thickness
	local run = p
	if placed then
		for _, piece in ipairs(RUN_PIECES) do
			run[piece]:ClearAllPoints()
		end
	end
	if not thickness then
		run[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT")
		run[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
		run[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT")
		run[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
		run[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT")
		run[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
		run[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT")
		run[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
		return
	end
	run[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT")
	run[2]:SetPoint("BOTTOMRIGHT", p[3], "TOPLEFT", 0, -thickness)
	run[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT")
	run[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPLEFT", thickness, 0)
	run[6]:SetPoint("TOPLEFT", p[3], "BOTTOMRIGHT", -thickness, 0)
	run[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
	run[8]:SetPoint("TOPLEFT", p[7], "BOTTOMRIGHT", 0, thickness)
	run[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
end

local SliceMeta = {
	__index = function(slice, key)
		if type(key) == "number" then
			MaterializeSlice(slice)
			return rawget(slice, key)
		end
	end,
}

local function NewSlice(owner, name, layer, sublevel, deferred, cacheColor)
	cacheColor = cacheColor ~= false
	if deferred then
		return setmetatable({ owner = owner, texture = name, runs = RUNS[name] == true, layer = layer, sublevel = sublevel, pending = true, preparing = true, cacheColor = cacheColor }, SliceMeta)
	end
	local p = { cacheColor = cacheColor }
	local soft = SOFT[name]
	for piece = 1, 9 do
		local texture = CreateTexture(owner, layer, sublevel)
		p[piece] = soft and texture or Unbiased(texture)
	end
	PaintSlice(p, name)
	if not p.runs then
		AnchorRuns(p, nil)
	end
	p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT")
	p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")
	return p
end

local function SizeCorner(corner, size)
	corner:ClearAllPoints()
	corner:SetSize(size, size)
end

local function PlaceCorners(owner, tl, tr, bl, br, size, outset, drop, outsetX, farX, farY)
	drop = drop or 0
	outsetX = outsetX or outset
	farX, farY = farX or 0, farY or 0
	SizeCorner(tl, size)
	SizeCorner(tr, size)
	SizeCorner(bl, size)
	SizeCorner(br, size)
	tl:SetPoint("TOPLEFT", owner, "TOPLEFT", -outsetX, outset - drop)
	tr:SetPoint("TOPRIGHT", owner, "TOPRIGHT", outsetX + farX, outset - drop)
	bl:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", -outsetX, -outset - drop - farY)
	br:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", outsetX + farX, -outset - drop - farY)
end

Widgets.PlaceSliceCorners = PlaceCorners

function Widgets.NineSlice(owner, name, layer, sublevel)
	if not TEXELS[name] then
		error("KstyleUI.Widgets.NineSlice: " .. tostring(name) .. " is not a sliced texture", 2)
	end
	return NewSlice(owner, name, layer or "BACKGROUND", sublevel or 0, nil, false)
end

function Widgets.LayoutSlice(slice, owner, corner, outset, drop, scaleFrame, outsetX)
	local f = Widgets.ScaleFactor(scaleFrame or owner)
	local across = outsetX and SnapIn(outsetX, f)
	local farX, farY = Widgets.Remainder(owner)
	local px = Scale.Pixel(1) / f
	if slice.layoutOwner == owner and slice.layoutFactor == f and slice.layoutPixel == px and slice.layoutCorner == corner and slice.layoutOutset == outset and slice.layoutDrop == drop and slice.layoutAcross == outsetX and slice.remainderX == farX and slice.remainderY == farY and slice.layoutRuns == slice.runs then
		return
	end
	slice.layoutOwner, slice.layoutFactor, slice.layoutCorner = owner, f, corner
	slice.layoutPixel = px
	slice.layoutOutset, slice.layoutDrop, slice.layoutAcross = outset, drop, outsetX
	slice.remainderX, slice.remainderY, slice.layoutRuns = farX, farY, slice.runs
	slice.scaleFrame = scaleFrame
	if slice.pending then
		return
	end
	PlaceCorners(owner, slice[1], slice[3], slice[7], slice[9], SnapIn(corner, f), SnapIn(outset or 0, f), SnapIn(drop or 0, f), across, farX * px, farY * px)
	AnchorRuns(slice, slice.runs and Scale.Border() / f or nil)
end

local function Copied(record)
	local out, size, fill = { points = {} }, record.size, record.fill
	for point, p in pairs(record.points) do
		out.points[point] = { p[1], p[2], p[3], p[4], p[5], p[6], p[7] }
	end
	out.size = size and { size[1], size[2], size[3], size[4] }
	out.fill = fill and { fill[1], fill[2], fill[3], fill[4], fill[5], fill[6], fill[7], fill[8], fill[9], fill[10] }
	return out
end

local SLICE_LAYOUT = { "layoutOwner", "layoutFactor", "layoutPixel", "layoutCorner", "layoutOutset", "layoutDrop", "layoutAcross", "remainderX", "remainderY", "layoutRuns", "scaleFrame", "runThickness" }
local SLICE_ASKS = { "layoutOwner", "layoutCorner", "layoutOutset", "layoutDrop", "layoutAcross", "layoutRuns", "scaleFrame" }
local SLICE_CORNERS = { 1, 3, 7, 9 }

local function KeptSlice(slice)
	if slice.pending then
		return nil
	end
	local was = { corners = {} }
	for _, key in ipairs(SLICE_LAYOUT) do
		was[key] = slice[key]
	end
	for _, i in ipairs(SLICE_CORNERS) do
		local corner = slice[i]
		local point, relative, relativePoint, x, y = corner:GetPoint(1)
		was.corners[i] = { corner:GetWidth(), corner:GetHeight(), point, relative, relativePoint, x, y }
	end
	return was
end

local function ReturnSlice(slice, was)
	if slice.pending then
		return nil
	end
	for _, key in ipairs(SLICE_ASKS) do
		if slice[key] ~= was[key] then
			return nil
		end
	end
	for _, i in ipairs(SLICE_CORNERS) do
		local corner, c = slice[i], was.corners[i]
		corner:ClearAllPoints()
		corner:SetSize(c[1], c[2])
		if c[3] then
			corner:SetPoint(c[3], c[4], c[5], c[6], c[7])
		end
	end
	AnchorRuns(slice, was.runThickness)
	for _, key in ipairs(SLICE_LAYOUT) do
		slice[key] = was[key]
	end
	return true
end

local function Capture(region, record)
	local was, fill = Copied(record), record.fill
	was.sized = Asked(region, record) ~= nil
	was.filled = fill ~= nil and Anchored(region, "TOPLEFT", fill[1], "TOPLEFT", fill[6], fill[7]) and Anchored(region, "BOTTOMRIGHT", fill[1], "BOTTOMRIGHT", fill[8], fill[9])
	was.pointed = {}
	for point, p in pairs(record.points) do
		was.pointed[point] = Anchored(region, point, p[1], p[2], p[5], p[6])
	end
	return was
end

local function Captured(roots, seen)
	local places = {}
	for region, record in pairs(helped) do
		if Under(region, roots, seen) and Plain(region) then
			places[region] = Capture(region, record)
		end
	end
	return places
end

local Keeper = {}

function Keeper.Settled(region)
	if IsFrame(region) then
		return region:GetWidth(), region:GetHeight()
	end
end

function Keeper.Held(regions, fn, ...)
	local held = {}
	for region in pairs(regions) do
		held[region] = { following[region], region.kstyleFilling or false, region.kstyleReowning or false }
		following[region], region.kstyleFilling, region.kstyleReowning = true, true, true
	end
	local ok, err = pcall(fn, ...)
	for region, was in pairs(held) do
		following[region], region.kstyleFilling, region.kstyleReowning = was[1], was[2], was[3]
	end
	if not ok then
		error(err, 0)
	end
end

function Keeper.Alone(fn, ...)
	local was = replaying
	mirroring, replaying = mirroring + 1, true
	local ok, err = pcall(fn, ...)
	mirroring, replaying = mirroring - 1, was
	if not ok then
		error(err, 0)
	end
end

function Keeper.Writable(region)
	return Plain(region) and (type(region.IsProtected) ~= "function" or Widgets.MayMove(region))
end

function Keeper.Each(items, fn)
	local problem
	for region, value in pairs(items) do
		local ok, err = pcall(fn, region, value)
		if not ok then
			problem = problem or err
		end
	end
	if problem then
		error(problem, 0)
	end
end

function Keeper.PutOne(region, was)
	local fill = was.fill
	if was.filled then
		region:SetPoint("TOPLEFT", fill[1], "TOPLEFT", fill[6], fill[7])
		region:SetPoint("BOTTOMRIGHT", fill[1], "BOTTOMRIGHT", fill[8], fill[9])
	end
	for point, p in pairs(was.points) do
		if was.pointed[point] then
			region:SetPoint(point, p[1], p[2], p[5], p[6])
		end
	end
end

function Keeper.SizeOne(region, was)
	helped[region] = Copied(was)
	if was.sized then
		region:SetSize(was.size[3], was.size[4])
	end
end

function Keeper.PutPlaces(places)
	local may = {}
	for region, was in pairs(places) do
		may[region] = Keeper.Writable(region) and was or nil
	end
	local sized, first = pcall(Keeper.Each, may, Keeper.SizeOne)
	local put, second = pcall(Keeper.Each, may, Keeper.PutOne)
	local settled, third = pcall(Keeper.Each, may, Keeper.Settled)
	if not (sized and put and settled) then
		error(first or second or third, 0)
	end
end

local function Put(places)
	Keeper.Held(places, Keeper.PutPlaces, places)
end

local function RootSizes(roots)
	local sizes = {}
	for root in pairs(roots) do
		if Plain(root) then
			sizes[root] = { root:GetWidth(), root:GetHeight() }
		end
	end
	return sizes
end

function Keeper.Open(roots)
	for root in pairs(roots) do
		if not Keeper.Writable(root) then
			return false
		end
	end
	return true
end

function Keeper.SetRoot(root, size)
	root:SetSize(size[1], size[2])
	Keeper.Settled(root)
end

function Keeper.SetRoots(sizes)
	Keeper.Each(sizes, Keeper.SetRoot)
end

function Keeper.SizeRoots(sizes)
	Keeper.Held(sizes, Keeper.SetRoots, sizes)
end

function Keeper.Sized(sizes, fn, ...)
	local back = RootSizes(sizes)
	local ok, err = pcall(Keeper.SizeRoots, sizes)
	if ok then
		ok, err = pcall(fn, ...)
	end
	local returned, problem = pcall(Keeper.SizeRoots, back)
	if not (ok and returned) then
		error(ok and problem or err, 0)
	end
end

function Keeper.ReplayKept(kept, list, now)
	local ok, err = pcall(function()
		Put(kept.places)
		for _, region in ipairs(list) do
			if now[region] then
				pcall(PlaceRecorded, region, helped[region])
			end
		end
		kept.places = Captured(kept.roots, kept.seen)
	end)
	Put(now)
	if not ok then
		error(err, 0)
	end
end

function PlaceKept(kept, list)
	if not Keeper.Open(kept.roots) then
		return
	end
	Keeper.Alone(Keeper.Sized, kept.sizes, Keeper.ReplayKept, kept, list, Captured(kept.roots, kept.seen))
end

local function Holds(was, frame, width, height)
	local size = was and was.sized and was.size
	if not size or size[1] ~= width or size[2] ~= height then
		return false
	end
	local f = Widgets.ScaleFactor(frame)
	return size[3] == SnapIn(width, f) and size[4] == SnapIn(height, f)
end

function Keeper.MirrorOne(kept, region, place, ...)
	local record = helped[region]
	local now = record and Capture(region, record)
	local ok, err = pcall(function(...)
		if kept.places[region] then
			Put({ [region] = kept.places[region] })
		end
		pcall(place, ...)
		if helped[region] then
			kept.places[region] = Capture(region, helped[region])
		end
	end, ...)
	if now then
		Put({ [region] = now })
	end
	if not ok then
		error(err, 0)
	end
end

function Mirror(region, place, ...)
	if mirroring > 0 or next(keeping) == nil then
		return
	end
	for kept in pairs(keeping) do
		if Under(region, kept.roots, kept.seen) and not (place == Widgets.Size and Holds(kept.places[region], ...)) and Plain(region) and Keeper.Open(kept.roots) then
			Keeper.Alone(Keeper.Sized, kept.sizes, Keeper.MirrorOne, kept, region, place, ...)
		end
	end
end

function Widgets.Own(fn, ...)
	mirroring = mirroring + 1
	local ok, err = pcall(fn, ...)
	mirroring = mirroring - 1
	if not ok then
		error(err, 0)
	end
end

function Widgets.Keep(roots, slices)
	local seen = setmetatable({}, { __mode = "k" })
	local kept = { roots = roots, seen = seen, sizes = RootSizes(roots), places = Captured(roots, seen), slices = {} }
	for _, slice in ipairs(slices or {}) do
		kept.slices[slice] = KeptSlice(slice)
	end
	keeping[kept] = true
	return kept
end

function Widgets.Return(kept)
	keeping[kept] = nil
	local back = {}
	for region, was in pairs(kept.places) do
		if helped[region] and Plain(region) then
			back[region] = was
		end
	end
	local ok, err = pcall(Put, back)
	for slice, was in pairs(kept.slices) do
		back[slice] = ReturnSlice(slice, was)
	end
	if not ok then
		error(err, 0)
	end
	return back
end

function Widgets.ColorSlice(slice, r, g, b, a)
	local plain = not (IsSecret(r) or IsSecret(g) or IsSecret(b) or IsSecret(a))
	if slice.pending and not plain then
		MaterializeSlice(slice)
	end
	if slice.cacheColor and plain then
		if slice.colorValid and slice.red == r and slice.green == g and slice.blue == b and slice.alpha == a then
			return
		end
		slice.red, slice.green, slice.blue, slice.alpha = r, g, b, a
	end
	slice.colorValid = plain
	if slice.pending then
		if not slice.preparing and slice.shown ~= false and (not plain or a == nil or a ~= 0) then
			MaterializeSlice(slice)
		end
		return
	end
	for i = 1, #slice do
		slice[i]:SetVertexColor(r, g, b, a)
	end
end

function Widgets.ShowSlice(slice, shown)
	if slice.pending then
		slice.shown = shown and true or false
		if slice.shown and not slice.preparing then
			MaterializeSlice(slice)
		end
		return
	end
	local hollow = Widgets.HOLLOW[slice.texture]
	for i = 1, #slice do
		slice[i]:SetShown((not hollow or i ~= 5) and shown)
	end
end

function MaterializeSlice(slice)
	if not slice.pending then
		return
	end
	slice.pending = false
	local soft = SOFT[slice.texture]
	for piece = 1, 9 do
		local texture = CreateTexture(slice.owner, slice.layer, slice.sublevel)
		slice[piece] = soft and texture or Unbiased(texture)
	end
	PaintSlice(slice, slice.texture)
	if not slice.runs then
		AnchorRuns(slice, nil)
	end
	slice[5]:SetPoint("TOPLEFT", slice[1], "BOTTOMRIGHT")
	slice[5]:SetPoint("BOTTOMRIGHT", slice[9], "TOPLEFT")
	local owner = slice.layoutOwner
	if owner then
		slice.layoutOwner = nil
		Widgets.LayoutSlice(slice, owner, slice.layoutCorner, slice.layoutOutset, slice.layoutDrop, slice.scaleFrame, slice.layoutAcross)
	end
	if slice.colorValid then
		slice.colorValid = false
		Widgets.ColorSlice(slice, slice.red, slice.green, slice.blue, slice.alpha)
	end
	Widgets.ShowSlice(slice, slice.shown ~= false)
end

local PILL_CAP = 0.25

function Widgets.Pill(box, layer, sublevel)
	local path = Tokens.Texture("pill")
	local left = NewTexture(box, layer or "ARTWORK", sublevel or 0, path)
	local middle = NewTexture(box, layer or "ARTWORK", sublevel or 0, path)
	local right = NewTexture(box, layer or "ARTWORK", sublevel or 0, path)
	left:SetTexCoord(0, PILL_CAP, 0, 1)
	middle:SetTexCoord(PILL_CAP, 1 - PILL_CAP, 0, 1)
	right:SetTexCoord(1 - PILL_CAP, 1, 0, 1)
	left:SetPoint("TOPLEFT", box, "TOPLEFT")
	left:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT")
	right:SetPoint("TOPRIGHT", box, "TOPRIGHT")
	right:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT")
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
	return { left, middle, right }
end

function Widgets.LayoutPill(pill, height)
	local cap = Widgets.Snap(pill[1], height / 2)
	pill[1]:SetWidth(cap)
	pill[3]:SetWidth(cap)
	local box = pill[1]:GetParent()
	local farX, farY = Widgets.Remainder(box)
	local px = Scale.Pixel(1) / Widgets.ScaleFactor(box)
	pill[1]:ClearAllPoints()
	pill[1]:SetPoint("TOPLEFT", box, "TOPLEFT")
	pill[1]:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, -farY * px)
	pill[3]:ClearAllPoints()
	pill[3]:SetPoint("TOPRIGHT", box, "TOPRIGHT", farX * px, 0)
	pill[3]:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", farX * px, -farY * px)
end

local function SetHover(widget, t)
	widget.hoverT = t
	widget:Paint()
end

local function SetPress(widget, t)
	widget.pressT = t
	widget:Paint()
end

function Widgets.TweenHover(widget, on)
	return Motion.Tween(widget, SetHover, widget.hoverT or 0, on and 1 or 0, Tokens.Duration("hover"), Tokens.Easing("hover"))
end

function Widgets.Hover(widget, on)
	if widget.AnimateHover then
		return widget:AnimateHover(on)
	end
	return Widgets.TweenHover(widget, on)
end

function Widgets.Press(widget, down)
	if widget.AnimatePress then
		return widget:AnimatePress(down)
	end
	local timing = widget.opts and widget.opts.inputContinuity
	if timing == nil and ns.Store.IsLoaded() and ns.Store.Defaults("ActionBars") then
		timing = ns.Store.Module("ActionBars").inputContinuity
	end
	return Motion.Tween(widget, SetPress, widget.pressT or 0, down and 1 or 0, Motion.Slides() and Tokens.Duration(timing == false and "hover" or (down and "pressIn" or "pressOut")) or 0, Tokens.Easing("move"))
end

function Widgets.PressOffset(widget)
	return Widgets.Snap(widget, Tokens.Size("pressOffset") * (widget.pressT or 0))
end

Widgets.MayMove = ns.Motion.MayMove

local anchors = {}
local function Open(object)
	local check = object.CanBeAccessedInContext
	if type(check) ~= "function" then return true end
	local ok, allowed = pcall(check, object)
	return ok and not IsSecret(allowed) and allowed ~= false
end
local function Kind(object)
	local ok, kind = pcall(object.GetObjectType, object)
	if ok and not IsSecret(kind) and type(kind) == "string" then return kind end
end
local function Shown(region)
	local shown = region:IsShown()
	return not IsSecret(shown) and shown == true
end

local function ShownTexture(region)
	return Shown(region) and Kind(region) == "Texture"
end

local function Undrawn(region)
	return ShownTexture(region) and not Widgets.Restricted(region) and not region:IsRectValid()
end

local function MaybeUndrawn(region)
	return ShownTexture(region) and (Widgets.Restricted(region) or not region:IsRectValid())
end

local function ReanchorRegion(region)
	local count = Undrawn(region) and region:GetNumPoints() or 0
	local plain = count > 0
	for i = 1, count do
		local at = (i - 1) * 5
		anchors[at + 1], anchors[at + 2], anchors[at + 3], anchors[at + 4], anchors[at + 5] = region:GetPoint(i)
		for j = at + 1, at + 5 do plain = plain and not IsSecret(anchors[j]) end
		plain = plain and anchors[at + 1] ~= nil
	end
	if plain then
		region:ClearAllPoints()
		for i = 1, count do
			local at = (i - 1) * 5
			region:SetPoint(anchors[at + 1], anchors[at + 2], anchors[at + 3], anchors[at + 4], anchors[at + 5])
		end
	end
end

Widgets.ReanchorRegion = ReanchorRegion

local SLICE_ORDER = { 1, 3, 7, 9, 2, 4, 6, 8, 5 }
function Widgets.ReanchorSlice(slice)
	if type(slice) ~= "table" or rawget(slice, "pending") then return end
	for _, i in ipairs(SLICE_ORDER) do
		local region = rawget(slice, i)
		if region then ReanchorRegion(region) end
	end
end

local function ReanchorRegions(...)
	for i = 1, select("#", ...) do
		ReanchorRegion((select(i, ...)))
	end
end

local function ReanchorChild(child)
	local kind = not keptOut[child] and Open(child) and Kind(child)
	if kind and kind ~= "AuraContainer" then
		local protected = child:IsProtected()
		if Shown(child) and not IsSecret(protected) and not protected then Widgets.Reanchor(child) end
	end
end

local function ReanchorEachChild(...)
	for i = 1, select("#", ...) do
		ReanchorChild((select(i, ...)))
	end
end

local function ReanchorChildren(frame)
	ReanchorEachChild(frame:GetChildren())
end

function Widgets.Reanchor(frame)
	ReanchorRegions(frame:GetRegions())
	ReanchorChildren(frame)
end

local reanchorQueued = setmetatable({}, { __mode = "k" })

local function ReanchorAfterCombat(frame)
	reanchorQueued[frame] = nil
	local shown = frame:IsVisible()
	if not IsSecret(shown) and shown == true then Widgets.Reanchor(frame) end
end

function Widgets.ReanchorWhenMovable(frame)
	if Widgets.MayMove(frame) then
		Widgets.Reanchor(frame)
		return
	end
	ReanchorChildren(frame)
	if not reanchorQueued[frame] then
		reanchorQueued[frame] = true
		ns.Combat.Queue(function() ReanchorAfterCombat(frame) end)
	end
end

local escapes = setmetatable({}, { __mode = "k" })
local watchingCombat = false

local function PassKeys(frame)
	if not InCombatLockdown() then
		frame:SetPropagateKeyboardInput(true)
	end
end

local function OnKeyDown(frame, key)
	if key == "ESCAPE" then
		if not InCombatLockdown() then
			frame:SetPropagateKeyboardInput(false)
		end
		local fn = escapes[frame]
		if fn then
			ns.Call(fn, frame)
		end
	else
		PassKeys(frame)
	end
end

local function WatchCombat()
	if watchingCombat then
		return
	end
	watchingCombat = true
	ns.Events.Register("Widgets.Escape", "PLAYER_REGEN_DISABLED", function()
		for frame in pairs(escapes) do
			if not StoppedModule(frame) then
				PassKeys(frame)
			end
		end
	end)
end

function Widgets.EscapeCloses(frame, fn)
	local first = escapes[frame] == nil
	escapes[frame] = fn
	if not first then
		return
	end
	frame:HookScript("OnKeyDown", OnKeyDown)
	frame:HookScript("OnHide", PassKeys)
	local function take()
		frame:SetPropagateKeyboardInput(true)
		frame:EnableKeyboard(true)
	end
	if InCombatLockdown() then
		ns.Combat.Queue(take)
	else
		take()
	end
	WatchCombat()
end

function Widgets.Place(frame, key, position, opts)
	local root = Scale.Root()
	frame:ClearAllPoints()
	frame:SetPoint(position.anchor, root, position.anchor, position.x or 0, position.y or 0)
	local Layout = ns.Layout
	if Layout and type(Layout.Register) == "function" then
		ns.Call(Layout.Register, frame, key, position, opts)
	else
		Log("Layout.Register is missing; " .. tostring(key) .. " keeps its default position")
	end
end

function Widgets.Sound(kit)
	if not Widgets.Setting("sounds") then
		return
	end
	local play, kits = PlaySound, SOUNDKIT
	if type(play) ~= "function" or type(kits) ~= "table" then
		return
	end
	local id = kits[kit]
	if id then
		pcall(play, id)
	end
end

local function RestyleTexts(off)
	local seen = {}
	for text in pairs(textRole) do
		if next(off) == nil or not Under(text, off, seen) then
			Widgets.StyleText(text)
		end
	end
end

local function RestyleRunning()
	RestyleTexts(DeferModulesOff())
	Widgets.RestyleAll()
end

local function RestyleDeferred(_, module)
	local roots = skipped[module]
	if not roots then
		return
	end
	skipped[module] = nil
	local seen = {}
	for text in pairs(textRole) do
		if Under(text, roots, seen) then
			Widgets.StyleText(text)
		end
	end
	local chosen = WidgetsUnder(roots)
	for i = 1, #tracked do
		local widget = tracked[i]
		if chosen[widget] then
			ns.Call(widget.Restyle, widget)
		end
	end
end

local styleRevision = 0

function Widgets.StyleRevision()
	return styleRevision
end

function Widgets.StyleStamp(frame)
	return styleRevision .. ":" .. tostring(frame:GetEffectiveScale())
end

ns.Callbacks.Register("ThemeChanged", SECTION, function()
	styleRevision = styleRevision + 1
	RestyleRunning()
end)
ns.Callbacks.Register("ScaleChanged", SECTION, function()
	styleRevision = styleRevision + 1
	InvalidateScale()
	RestyleRunning()
end)
ns.Callbacks.Register("ProfileChanged", SECTION, Widgets.RestyleAll)
ns.Callbacks.Register("ModuleStarting", SECTION, RestyleDeferred)

local function SettleMotion(module)
	local roots = {}
	for frame, owner in pairs(owners) do
		if owner == module then
			roots[frame] = true
		end
	end
	if next(roots) == nil then
		return
	end
	local seen = {}
	Motion.Settle(function(object)
		return type(object) == "table" and type(object.GetParent) == "function" and Under(object, roots, seen)
	end)
end

ns.Callbacks.Register("ModuleChanged", SECTION, function(_, module, on)
	if module == nil then
		return
	end
	stopped[module] = not on or nil
	if on then
		FollowAgain(module)
	else
		SettleMotion(module)
	end
end)

ns.Callbacks.Register("HudStyleChanged", SECTION, function()
	ns.Callbacks.Fire("ThemeChanged")
end)
ns.Callbacks.Register("SettingChanged", SECTION, function(_, module, key)
	if module == SECTION or (module == "Appearance" and key == "motion") then
		Widgets.RestyleAll()
	end
end)

Widgets.ChromeKit = {
	NewTexture = NewTexture,
	NewSlice = NewSlice,
	MaterializeSlice = MaterializeSlice,
	SliceCoords = SliceCoords,
	SnapIn = SnapIn,
	ReanchorRegion = ReanchorRegion,
	MaybeUndrawn = MaybeUndrawn,
	Previews = previews,
	RINGS = RINGS,
	SURFACE_ALPHA = SURFACE_ALPHA,
}
