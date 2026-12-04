-- Chrome.lua: KstyleUI's one glass card, buttons, scroll bars, ring checks, edit boxes, gilt titles and the Lumen cap on every RestedXP Guides window: the guide reads as one card (the cap with the guide's name and step above the active steps, the route's caption row when the guide's name runs to two lines (RestedXP's appended guide group and its version footer are hushed: the cap already names the guide), the folded list and the footer, with the quests docked under it when the story rail holds both); the active steps read as plain lines under the cap's title, in the quest lines' size, RestedXP's default colours swapped for KstyleUI's and its inline icons dropped, their check rings shown only under the pointer; while the story rail holds the guide the footer's cog and grip rest too and a right click on the cap opens RestedXP's menu; applied as RestedXP makes or first shows each window, and on RestedXP's menus only while RestedXP shows them. Under Thin-line cards (Birg's) the guide's glass gives way to the bare card's feathered backing, its cap wears the line frames' label face in capitals and its text their faces.
local _, ns = ...

local K = KstyleUI
local Skin, Tokens, Widgets = K.Skin, K.Tokens, K.Widgets
local Style, Parts, Skins, Kit, Lumen = ns.Style, ns.Parts, ns.Skins, ns.PartC, ns.Lumen

local RestedXP = ns.RestedXP
local LogOnce = RestedXP.LogOnce

local Chrome = {}
RestedXP.Chrome = Chrome

local MODULE = "Skins"
local KEY = "restedXP"
local OWNER = "Skins.RestedXP"
local RXP_ART = { "rxpBackground", "rxpBorder", "rxpShadow" }
local MENU_LEVELS = 8
local MENU_ART = { "Backdrop", "MenuBackdrop" }
local MAX_MENU_ROWS = 64
local HIGHLIGHT_ALPHA = 0.18
local STEP_LEAD = 4
local CLEANUP_BUTTON = "RXPQuestLogCleanupButton"
local IMPORT_BUTTONS = { "importButton", "importSplicedString", "purgeButton", "reloadButton", "deleteButton" }
local IMPORT_POPUPS = { "purgeConfirmation", "deleteConfirmation" }
local CONFIGURATOR_BUTTONS = { "backbutton", "resetbutton", "submitbutton" }
local BADGE = { button = 24, inset = 3, chip = "gapSmall", noteDrop = 7, v2Title = 43 }
local BANNERS = { "ZoneTextFrame", "SubZoneTextFrame" }
local OPTION_WIDGET = "RXPV2GuideConfiguratorOption"
local RXP_MARGIN = 4
local GUTTER_GAP = "gapTiny"
local HEADER_OVERLAP = 9
local LIST_LEFT, LIST_RIGHT, RXP_LIST_BOTTOM = 5, 20, 7
local RXP_LIST_TOP = 5
local FOOTER_RISE, FOOTER_CLEAR = 6, "gapSmall"
local CAP_ROW, CAP_TOP, CAP_FOOT, CAP_LEFT, CAP_RIGHT = 19, 12.5, 6, RXP_MARGIN, RXP_MARGIN
local META_ROW, META_LEFT, META_CLOSED = 18, "gapSmall", "gapSmall"
local FADE_HEIGHT = "gapXLarge"
local TITLE_AIR = "gapSmall"
local PLATE_PAD, SPLITS_SIDE, HEAD_RIM = 5, 8, 1
local TITLE_RISE = "gapMedium"
local STEP_RISE, STEP_TEXT_TOP, STEP_TEXT_RIGHT, STEP_CHECK_LEFT, STEP_CHECK_TOP = 12, 2, 5, 1, 1
local RXP_LINE_SHARE, RXP_LINE_PAD = 1.1, 1
local REST_FOOT = 12
local RXP_COLORS = { FF00FF25 = "friend", FFFF5722 = "hostile", FF00BCD4 = "magic", FFFCDC00 = "quest" }
local ICON_ESCAPE = "|T[^|]*|t%s*"
local COLOR_ESCAPE = "|c(%x%x%x%x%x%x%x%x)"

local WEAK = { __mode = "k" }
local gutters = setmetatable({}, WEAK)
local fades = setmetatable({}, WEAK)
local paths = setmetatable({}, WEAK)
local hushed = setmetatable({}, WEAK)
local readable = setmetatable({}, WEAK)
local extended = setmetatable({}, WEAK)
local captions = setmetatable({}, WEAK)
local worded = setmetatable({}, WEAK)
local rested = setmetatable({}, WEAK)
local mice = setmetatable({}, WEAK)
local peeked = setmetatable({}, WEAK)
local arrows = setmetatable({}, WEAK)
local washes = setmetatable({}, WEAK)
local queued = setmetatable({}, WEAK)
local done = setmetatable({}, WEAK)
local tips = setmetatable({}, WEAK)
local hooks = {}
local menu = { active = false, hooked = setmetatable({}, WEAK) }
local dress = { panels = setmetatable({}, WEAK), veiled = setmetatable({}, WEAK), hooked = setmetatable({}, WEAK), dropped = setmetatable({}, WEAK) }
local state = { rxp = nil, tracked = false, guide = nil, chips = setmetatable({}, WEAK) }

local function Active()
	return K.Modules.IsRunning(MODULE) and Skins.IsOn(KEY)
end

local function Run(name, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		LogOnce("fail " .. name, name .. " could not be restyled (" .. tostring(err) .. "); it keeps RestedXP's look")
	end
end

local function IsTable(value)
	return type(value) == "table"
end

local function Plain(value)
	return type(value) == "number" and not Widgets.IsSecret(value)
end

local function Shown(frame)
	local shown = frame:IsShown()
	return not Widgets.IsSecret(shown) and shown == true
end

local function IsTexture(region)
	return IsTable(region) and type(region.GetObjectType) == "function" and region:GetObjectType() == "Texture"
end

local function Find(root, path)
	local node, walked = root, nil
	for part in path:gmatch("[^%.]+") do
		walked = walked and (walked .. "." .. part) or part
		node = IsTable(node) and node[part] or nil
		if node == nil then
			LogOnce("missing " .. walked, walked .. " is missing in this RestedXP; skipped")
			return nil
		end
	end
	return node
end

local function Hook(owner, method, name, fn)
	if hooks[name] then
		return true
	end
	if not IsTable(owner) or type(owner[method]) ~= "function" then
		LogOnce("hook " .. name, name .. " is missing in this RestedXP; what it makes keeps RestedXP's look")
		return false
	end
	hooks[name] = true
	hooksecurefunc(owner, method, function(...)
		if Active() then
			Run(name, fn, ...)
		end
	end)
	return true
end

local function Profile(field)
	local rxp = state.rxp
	local profile = rxp and rxp.settings and rxp.settings.profile
	return IsTable(profile) and profile[field] or nil
end

local function Panel(frame)
	local parts = Skin.Parts(frame)
	return parts and parts.backdrop or nil
end

function Chrome.Reach(frame)
	return Lumen.Inset(frame) - RXP_MARGIN
end

local function Reach(frame)
	local reach = Chrome.Reach(frame)
	return { left = -reach, right = -reach }
end

local function Glass(frame, opts)
	if not IsTable(frame) or type(frame.GetRegions) ~= "function" then
		return nil
	end
	opts = opts or {}
	Skin.Strip(frame, { keep = opts.keep, children = RXP_ART })
	local inset = opts.reach and Reach(frame) or nil
	if inset and opts.air then
		inset.bottom = Tokens.Size(opts.air)
	end
	if opts.rise then
		inset = inset or {}
		inset.top = -Tokens.Size(opts.rise)
	end
	local ornament = opts.ornament
	local inside
	if opts.inside then
		inside = {}
		for _, region in pairs(opts.inside) do
			if IsTable(region) and type(region.GetLeft) == "function" then
				inside[#inside + 1] = region
			end
		end
	end
	local panel = Skin.Backdrop(frame, { shape = "window", fill = "surface", shadow = true, inset = inset, target = opts.target, gilt = opts.gilt, popup = opts.popup, ornament = ornament or nil, inside = inside, snapEdges = opts.target ~= nil and Skins.Setting(KEY, "rail") == true })
	if ornament == "crest" and panel and panel.chrome then
		Hook(frame, "StopMovingOrSizing", "crest drop " .. tostring(frame), function()
			panel.chrome:RestyleOrnament()
		end)
	end
	return panel
end


local function LayoutGutter(gutter)
	local line, list, bar = gutter.line, gutter.list, gutter.bar
	local gap = Widgets.Snap(line, Tokens.Size(GUTTER_GAP))
	line:ClearAllPoints()
	line:SetPoint("TOP", list, "TOP")
	line:SetPoint("BOTTOM", list, "BOTTOM")
	line:SetPoint("RIGHT", bar, "LEFT", -gap, 0)
	line:SetWidth(Widgets.Border(line))
	Widgets.Tint(line, "edgeFaint")
end

local function Gutter(glass, list, bar)
	if not glass or gutters[list] or not IsTable(bar) or type(bar.GetObjectType) ~= "function" then
		return
	end
	local line = glass:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(Tokens.Color("white"))
	local gutter = { line = line, list = list, bar = bar, Restyle = LayoutGutter }
	LayoutGutter(gutter)
	Widgets.Track(gutter)
	gutters[list] = line
end

function Chrome.Gutter(list)
	return gutters[list]
end

local function PaintFade(fade)
	local texture = fade.texture
	local r, g, b, a = Widgets.Rgba("surface")
	if type(texture.SetGradient) == "function" and type(CreateColor) == "function" then
		texture:SetColorTexture(Tokens.Color("white"))
		texture:SetGradient("VERTICAL", CreateColor(r, g, b, a), CreateColor(r, g, b, 0))
	else
		texture:SetColorTexture(r, g, b, a / 2)
	end
	texture:SetHeight(Widgets.Snap(texture, Tokens.Size(FADE_HEIGHT)))
end

local function PlaceFade(fade)
	local bar = fade.bar
	local value = bar:GetValue()
	local _, high = bar:GetMinMaxValues()
	if not (Plain(value) and Plain(high)) then
		return
	end
	fade.texture:SetShown(value < high)
end

local function Fade(list, scroll, bar)
	if fades[list] or not IsTable(scroll) or not IsTable(bar) or type(bar.GetMinMaxValues) ~= "function" then
		return
	end
	local holder = CreateFrame("Frame", nil, list)
	holder:SetAllPoints(scroll)
	holder:SetFrameLevel(scroll:GetFrameLevel() + 2)
	local texture = holder:CreateTexture(nil, "OVERLAY")
	texture:SetPoint("BOTTOMLEFT", scroll, "BOTTOMLEFT")
	texture:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT")
	local fade = { texture = texture, holder = holder, bar = bar, Restyle = PaintFade }
	PaintFade(fade)
	PlaceFade(fade)
	Hook(bar, "SetValue", "RXPFrame.ScrollBar.SetValue.fade", function()
		PlaceFade(fade)
	end)
	Hook(bar, "SetMinMaxValues", "RXPFrame.ScrollBar.SetMinMaxValues.fade", function()
		PlaceFade(fade)
	end)
	Widgets.Track(fade)
	fades[list] = texture
end

function Chrome.Fade(list)
	return fades[list]
end

local ruler

local function LineBox(path, size, flags, text)
	if not ruler then
		local holder = CreateFrame("Frame")
		holder:Hide()
		ruler = Widgets.FontString(holder, "ARTWORK")
		ruler:SetText("Ag")
	end
	ruler:SetSpacing(0)
	if type(path) ~= "string" or Widgets.IsSecret(path) or not pcall(ruler.SetFont, ruler, path, size, flags or "") then
		return (Widgets.LineHeight(text))
	end
	return Widgets.TextHeight(ruler, (Widgets.LineHeight(text)))
end

local function PaintReadable(text, entry)
	if entry.busy then
		return
	end
	entry.busy = true
	local minimum = Lumen.Size(text:GetParent(), entry.units or Tokens.Size(entry.role))
	pcall(Style.ApplyFont, text, entry.role, math.max(entry.size, minimum))
	if entry.outline then
		local path, size = text:GetFont()
		text:SetFont(path, size, "OUTLINE")
	end
	if entry.lead and type(text.SetSpacing) == "function" then
		local path, size, flags = text:GetFont()
		if type(size) == "number" and not Widgets.IsSecret(size) then
			local pitch = Widgets.Snap(text, size + Lumen.Size(text:GetParent(), entry.lead))
			text:SetSpacing(math.max(0, pitch - LineBox(path, size, flags, text)))
		end
	end
	entry.busy = false
end

local function Readable(text, role, units, lead, outline)
	if not IsTable(text) or type(text.GetFont) ~= "function" or type(text.GetParent) ~= "function" or readable[text] then
		return false
	end
	local _, size = text:GetFont()
	local entry = { role = role, units = units, lead = lead, outline = outline, size = type(size) == "number" and not Widgets.IsSecret(size) and size or 0 }
	readable[text] = entry
	hooksecurefunc(text, "SetFont", function(_, _, requested)
		if Active() and not entry.busy and type(requested) == "number" and not Widgets.IsSecret(requested) then
			entry.size = requested
			PaintReadable(text, entry)
		end
	end)
	if type(text.SetFontObject) == "function" then
		hooksecurefunc(text, "SetFontObject", function()
			if Active() and not entry.busy then
				local _, given = text:GetFont()
				if Plain(given) then
					entry.size = given
				end
				PaintReadable(text, entry)
			end
		end)
	end
	PaintReadable(text, entry)
	return true
end

local function Measure(f, steps, rows)
	local current, list = f.CurrentStepFrame, f.BottomFrame
	if steps and IsTable(current) and type(current.UpdateText) == "function" then
		Run("guide steps measure", current.UpdateText)
	end
	if rows and IsTable(list) and type(list.UpdateFrame) == "function" then
		Run("guide list measure", list.UpdateFrame)
	end
end

local function GuideRows(f)
	local child = f.ScrollChild
	local changed = false
	for _, row in pairs(IsTable(child) and IsTable(child.framePool) and child.framePool or {}) do
		if IsTable(row) then
			changed = Readable(row.text, "body") or changed
			if IsTable(row.number) then
				Readable(row.number.text, "caption")
			end
		end
	end
	if changed then
		Measure(f, false, true)
	end
end

local function Reword(value)
	value = value:gsub(ICON_ESCAPE, "")
	return (value:gsub(COLOR_ESCAPE, function(hex)
		local token = RXP_COLORS[hex:upper()]
		if not token then
			return nil
		end
		local r, g, b = Tokens.Color(token)
		return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
	end))
end

local function Worded(text, reword)
	if not IsTable(text) or type(text.SetText) ~= "function" or type(text.GetText) ~= "function" or worded[text] then
		return
	end
	local entry = { busy = false }
	worded[text] = entry
	local function apply(value)
		if entry.busy or not Active() or Widgets.IsSecret(value) or type(value) ~= "string" then
			return
		end
		local out = reword(value)
		if out ~= value then
			entry.busy = true
			text:SetText(out)
			entry.busy = false
		end
	end
	hooksecurefunc(text, "SetText", function(_, value)
		apply(value)
	end)
	apply(text:GetText())
end

local function RestAlpha(region, on)
	if not IsTable(region) or type(region.SetAlpha) ~= "function" or type(region.GetAlpha) ~= "function" then
		return
	end
	local entry = rested[region]
	if not entry then
		if not on then
			return
		end
		entry = { on = false, busy = false, wanted = region:GetAlpha() }
		rested[region] = entry
		hooksecurefunc(region, "SetAlpha", function(_, alpha)
			if entry.busy then
				return
			end
			entry.wanted = alpha
			if entry.on and not (Plain(alpha) and alpha == 0) then
				entry.busy = true
				region:SetAlpha(0)
				entry.busy = false
			end
		end)
	end
	if entry.on == on then
		return
	end
	entry.on = on
	entry.busy = true
	region:SetAlpha(on and 0 or (Plain(entry.wanted) and entry.wanted or 1))
	entry.busy = false
end

local function RestMouse(frame, on)
	if not IsTable(frame) or type(frame.EnableMouse) ~= "function" or type(frame.IsMouseEnabled) ~= "function" then
		return
	end
	if on and mice[frame] == nil then
		mice[frame] = frame:IsMouseEnabled() == true
		frame:EnableMouse(false)
	elseif not on and mice[frame] ~= nil then
		frame:EnableMouse(mice[frame])
		mice[frame] = nil
	end
end

local function Rehush(text)
	local entry, alpha = hushed[text], text:GetAlpha()
	if entry and not entry.busy and not (Plain(alpha) and alpha == 0) then
		entry.busy = true
		text:SetAlpha(0)
		entry.busy = false
	end
end

local function HushText(text)
	if hushed[text] then
		return
	end
	hushed[text] = { busy = false }
	text:SetAlpha(0)
	hooksecurefunc(text, "SetAlpha", Rehush)
	if IsTexture(text) then
		hooksecurefunc(text, "SetColorTexture", Rehush)
	end
end

local function PlainText(value)
	if Widgets.IsSecret(value) or type(value) ~= "string" then
		return ""
	end
	return value
end

local function CaptionRoom(text, own)
	if type(text.GetStringHeight) ~= "function" or type(text.GetNumPoints) ~= "function" or text:GetNumPoints() == 0 then
		return nil
	end
	local line = text:GetStringHeight()
	local point, _, _, _, y = text:GetPoint(1)
	if not Plain(line) or line <= 0 or not Plain(y) or y > 0 or type(point) ~= "string" or Widgets.IsSecret(point) or not point:find("TOP", 1, true) then
		return nil
	end
	return own * (line - y - HEAD_RIM) / line
end

local function PaintCaption(text, entry)
	local caption = entry.caption
	local headings = Widgets.Readability("sectionHeadings")
	local size = Lumen.Size(caption:GetParent(), headings and 10 * K.Theme.FontScale() or Lumen.CAP_SIZE)
	if entry.own then
		Widgets.Fitted(caption, entry.room ~= nil and entry.room < size)
		size = math.max(entry.own, math.min(size, entry.room or size))
	end
	Style.ApplyFont(caption, "caps", size)
	Widgets.TextColor(caption, "capsGold")
	if headings then caption:SetTextColor(Tokens.Color("capsGold")) end
	if entry.busy then
		return
	end
	local path, drawn, flags = caption:GetFont()
	if type(path) == "string" and Plain(drawn) then
		entry.busy = true
		pcall(text.SetFont, text, path, entry.own or drawn, flags)
		entry.busy = false
	end
	if entry.own then
		local room = CaptionRoom(text, entry.own)
		if room ~= entry.room then
			entry.room = room
			PaintCaption(text, entry)
		end
	end
	local heading = Parts.HeadingOf(caption)
	if entry.row then entry.row:SetHeight(Widgets.Snap(entry.row, Tokens.Size("gapXLarge"))) end
	if heading then heading:Restyle() end
end

local function HangsLeft(title)
	local point, _, _, x = nil, nil, nil, nil
	if type(title.GetPoint) == "function" and type(title.GetNumPoints) == "function" and title:GetNumPoints() > 0 then
		point, _, _, x = title:GetPoint(1)
	end
	if type(point) ~= "string" or Widgets.IsSecret(point) or not point:find("LEFT", 1, true) or not Plain(x) then
		return nil
	end
	return x
end

local function CaptionFor(text, title, sized, heading)
	if not IsTable(text) or type(text.GetText) ~= "function" or type(text.SetText) ~= "function" or type(text.SetFont) ~= "function" or type(text.GetParent) ~= "function" or captions[text] then
		return
	end
	local holder = CreateFrame("Frame", nil, sized and heading and heading.panel or title or text:GetParent())
	holder:SetAllPoints(title or text)
	local caption = Widgets.FontString(holder, "OVERLAY")
	local entry = { caption = caption, busy = false }
	if sized then
		if heading then
			holder:ClearAllPoints()
			holder:SetPoint("TOPLEFT", heading.panel, "TOPLEFT")
			holder:SetPoint("TOPRIGHT", heading.panel, "TOPRIGHT")
			entry.row = holder
		end
		caption:SetPoint("BOTTOMLEFT", text, "BOTTOMLEFT", 0, 0)
		caption:SetPoint("BOTTOMRIGHT", text, "BOTTOMRIGHT", 0, 0)
		caption:SetJustifyH("LEFT")
		local _, own = text:GetFont()
		entry.own = Plain(own) and own or nil
	elseif title and HangsLeft(title) then
		caption:SetPoint("LEFT", title, "LEFT", PLATE_PAD, 0)
	else
		caption:SetPoint("CENTER", text, "CENTER", 0, 0)
	end
	caption:SetWordWrap(false)
	captions[text] = entry
	HushText(text)
	Worded(text, K.Locale.Upper)
	hooksecurefunc(text, "SetFont", function(_, _, requested)
		if sized and not entry.busy and Plain(requested) then
			entry.own = requested
		end
		if Active() then
			PaintCaption(text, entry)
		end
	end)
	PaintCaption(text, entry)
	local function word(value)
		caption:SetText(K.Locale.Upper(PlainText(value)))
	end
	hooksecurefunc(text, "SetText", function(_, value)
		word(value)
		if sized and Active() then
			PaintCaption(text, entry)
		end
	end)
	word(text:GetText())
	if heading and heading.panel then
		Parts.Heading(heading.panel, caption, { row = entry.row or text, close = heading.close, inset = heading.inset })
	end
end

function Chrome.Caption(text)
	return captions[text] and captions[text].caption
end

local function ChipIcons(f)
	local l, r, t, b
	local title = RestedXP.Widget(f).title
	for _, child in ipairs({ f:GetChildren() }) do
		if child ~= title and child:GetObjectType() == "Button" and Shown(child) then
			local cl, cr, ct, cb = child:GetLeft(), child:GetRight(), child:GetTop(), child:GetBottom()
			if Plain(cl) and Plain(cr) and Plain(ct) and Plain(cb) then
				l, r, t, b = math.min(l or cl, cl), math.max(r or cr, cr), math.max(t or ct, ct), math.min(b or cb, cb)
			end
		end
	end
	return l, r, t, b
end

function Chrome.ChipWidth(f)
	local l, r = ChipIcons(f)
	local fl = f:GetLeft()
	if l and Plain(fl) then return r - l + 2 * Tokens.Size(BADGE.chip), r - fl + l - fl end
end

function Chrome.Chip(f, on)
	local title = RestedXP.Widget(f).title
	title = IsTable(title) and type(title.IsShown) == "function" and title
	local shown = title and title:IsShown()
	if title and (Widgets.IsSecret(shown) or shown == on) then title:SetShown(not on) end
	if (state.chips[f] == true) == on then
		return
	end
	state.chips[f] = on or nil
	local heading = title and IsTable(title.text) and Parts.HeadingOf(Chrome.Caption(title.text))
	if heading then heading.holder:SetShown(not on) end
	Chrome.IconInset(f)
end

local function IsTip(step)
	return IsTable(step.step) and step.step.tip and true or false
end

local function Trail(f)
	local steps = IsTable(f) and f.CurrentStepFrame
	local pool = IsTable(steps) and steps.framePool
	if not IsTable(pool) or not steps:IsShown() then
		return ""
	end
	for _, step in ipairs(pool) do
		local plate = IsTable(step) and step.number
		local rail = RestedXP.Rail
		local cut = rail and rail.Cut(step)
		if IsTable(plate) and IsTable(plate.text) and not IsTip(step) and step:IsShown() and not Widgets.IsSecret(step:GetAlpha()) and (cut or step:GetAlpha() > 0) then
			local value = PlainText(plate.text:GetText())
			if value ~= "" then
				return value
			end
		end
	end
	return ""
end

local function StepsAbove(f)
	local steps = IsTable(f) and f.CurrentStepFrame
	return IsTable(steps) and steps:IsShown() and steps.anchor ~= "BOTTOM" and steps or nil
end

local function StepsBelow(f)
	local steps = IsTable(f) and f.CurrentStepFrame
	return IsTable(steps) and steps:IsShown() and steps.anchor == "BOTTOM" and steps or nil
end

local function PlaceCard(path, resize)
	local f, card = path.frame, path.card
	local below = StepsBelow(f)
	local bottom = below or f
	local offset = 0
	if path.rest and not below then
		offset = Widgets.Snap(card, REST_FOOT)
	end
	local height = RestedXP.Rail.CardHeight(path, resize)
	height = height and Widgets.Snap(card, height)
	if path.cardBottom == bottom and path.cardOffset == offset and path.cardHeight == height then
		return
	end
	path.cardBottom, path.cardOffset, path.cardHeight = bottom, offset, height
	card:ClearAllPoints()
	card:SetPoint("TOPLEFT", path.holder, "TOPLEFT")
	card:SetPoint("TOPRIGHT", path.holder, "TOPRIGHT")
	if height then
		card:SetHeight(height)
	else
		card:SetPoint("BOTTOM", bottom, "BOTTOM", 0, offset)
	end
end

local function Root(frame, units)
	return Widgets.Snap(frame, units / Widgets.ScaleFactor(frame))
end

local function PlaceHead(path)
	local f, holder, header = path.frame, path.holder, path.header
	local steps = StepsAbove(f)
	local first = steps and IsTable(steps.framePool) and steps.framePool[1]
	local rise = IsTable(first) and first:IsShown() and STEP_RISE or 0
	local full = Root(holder, CAP_TOP) + Root(holder, CAP_ROW) + Root(holder, CAP_FOOT)
	local anchor = steps or header
	rise = Widgets.Snap(holder, rise)
	path.capHeight = full - rise
	local snap = Skins.Setting(KEY, "rail") and Widgets.Readability("snapEdges")
	local left, right, top = Widgets.Edges(anchor)
	local key = Plain(left) and Plain(right) and Plain(top) and table.concat({ tostring(anchor), left, right, top, rise, full, tostring(snap) }, " ")
	if not key or path.headKey ~= key then
		path.headKey = key
		holder:ClearAllPoints()
		holder:SetHeight(full)
		if snap then
			Widgets.Point(holder, "BOTTOMLEFT", anchor, "TOPLEFT", 0, -rise, true)
			Widgets.Point(holder, "BOTTOMRIGHT", anchor, "TOPRIGHT", 0, -rise, true)
		else
			holder:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, -rise)
			holder:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, -rise)
		end
	end
	PlaceCard(path)
	if path.OnHead then
		path.OnHead(path)
	end
end

local function HeadKey(path, count, value, shown)
	local tall = path.header:GetHeight()
	return Plain(tall) and table.concat({ path.titleValue, count, value, tostring(shown), tall }, "\n") or nil
end

local function FitHead(path)
	local count, value = Trail(path.frame), path.metaValue
	local shown = value ~= "" and not path.metaHushed
	local key = HeadKey(path, count, value, shown)
	if not key or path.fitKey ~= key then
		path.cap:SetText(path.titleValue)
		path.cap:SetCount(count)
		path.meta:SetText(value)
		path.meta:SetShown(shown)
		path.metaShown = shown
		path.height = shown and META_ROW or Tokens.Size(META_CLOSED)
		path.header:SetHeight(Widgets.Snap(path.header, path.height))
		path.fitKey = HeadKey(path, count, value, shown)
	end
	PlaceHead(path)
end

local function Subgroup()
	local guide = IsTable(state.rxp) and state.rxp.currentGuide
	return IsTable(guide) and PlainText(guide.subgroup) or ""
end

local function SetHeading(path, value)
	value = PlainText(value)
	local first, rest = value:match("^([^\n]*)\n?(.*)$")
	path.titleValue = (first or value):gsub("^%s+", ""):gsub("%s+$", "")
	path.metaValue = (rest or ""):gsub("%s*\n%s*", " "):gsub("^%s+", ""):gsub("%s+$", "")
	local subgroup = Subgroup()
	path.metaHushed = subgroup ~= "" and path.metaValue == subgroup
	FitHead(path)
end

local function RestylePath(path)
	local cap, meta, header = path.cap, path.meta, path.header
	cap:SetLine(Style.InLine(cap))
	local air = Root(cap, CAP_TOP)
	cap:ClearAllPoints()
	cap:SetPoint("TOPLEFT", path.holder, "TOPLEFT", Widgets.Snap(cap, CAP_LEFT), -air)
	cap:SetPoint("TOPRIGHT", path.holder, "TOPRIGHT", -Widgets.Snap(cap, CAP_RIGHT), -air)
	cap:SetHeight(Root(cap, CAP_ROW))
	header:SetHeight(Widgets.Snap(header, path.height))
	Style.Text(meta, "caption", "text")
	meta:ClearAllPoints()
	meta:SetPoint("LEFT", header, "LEFT", Widgets.Snap(meta, Tokens.Size(META_LEFT)), 0)
	meta:SetPoint("RIGHT", header, "RIGHT", -Widgets.Snap(meta, Tokens.Size(META_LEFT)), 0)
	meta:SetJustifyH("LEFT")
	meta:SetWordWrap(false)
	path.fitKey, path.headKey = nil, nil
	FitHead(path)
end

local function Path(f)
	local header = IsTable(f) and f.GuideName
	local text = IsTable(header) and header.text
	if not IsTable(text) or type(text.GetText) ~= "function" or type(text.SetAlpha) ~= "function" then
		return nil
	end
	local path = paths[header]
	if path then
		return path
	end
	HushText(text)
	local holder = CreateFrame("Frame", nil, f)
	holder:SetFrameLevel(header:GetFrameLevel() + 1)
	holder:EnableMouse(true)
	holder:SetScript("OnMouseUp", function(_, button)
		local open = button == "RightButton" and Active() and type(header.GetScript) == "function" and header:GetScript("OnMouseDown")
		if type(open) == "function" then
			Run("guide menu", open, header, button)
		end
	end)
	local card = CreateFrame("Frame", nil, f)
	local cap = Lumen.SectionCap(holder)
	local meta = Widgets.FontString(header, "OVERLAY")
	path = { frame = f, header = header, holder = holder, card = card, cap = cap, meta = meta, titleValue = "", metaValue = "", capHeight = CAP_ROW, height = META_ROW, headerHeight = header:GetHeight(), Restyle = RestylePath }
	RestylePath(path)
	SetHeading(path, text:GetText())
	hooksecurefunc(text, "SetText", function(_, value)
		SetHeading(path, value)
	end)
	Style.Track(path)
	Widgets.Track(path)
	paths[header] = path
	return path
end

function Chrome.Path(f)
	return IsTable(f) and paths[f.GuideName] or nil
end

function Chrome.Card(f)
	local path = Chrome.Path(f)
	return path and path.card or nil
end

function Chrome.Refit(f)
	local path = Chrome.Path(f)
	if path then
		FitHead(path)
	end
end

function Chrome.Rest(f, on, folded)
	local footer = IsTable(f) and f.Footer
	if not IsTable(footer) then
		return
	end
	on = on == true
	local gutter = gutters[f.BottomFrame]
	if gutter then gutter:SetShown(not (on and folded)) end
	for _, button in ipairs({ footer.cog, footer.icon }) do
		RestAlpha(button, on)
		RestMouse(button, on)
	end
	RestMouse(footer, on)
	RestMouse(f, on)
	local path = Chrome.Path(f)
	if path and (ns.Skins.Setting("restedXP", "compose") or path.rest ~= (on and folded == true)) then
		path.rest = on and folded == true
		PlaceCard(path, true)
	end
end

function Chrome.Resting(region)
	local entry = rested[region]
	return entry ~= nil and entry.on
end

local function Button(button)
	if IsTable(button) and type(button.GetRegions) == "function" and not Skin.IsSkinned(button, "Button") then
		Skin.Strip(button, { children = RXP_ART })
		Kit.Button(button)
	end
end

local function ScrollBar(bar)
	if IsTable(bar) and type(bar.GetRegions) == "function" and not Skin.IsSkinned(bar, "ScrollBar") then
		Kit.ScrollBar(bar)
	end
end

local function CloseButton(button)
	if not IsTable(button) or type(button.GetRegions) ~= "function" or Skin.IsSkinned(button, "CloseButton") then
		return
	end
	Skin.CloseButton(button)
	local window = button:GetParent()
	local point, _, _, x, y = nil, nil, nil, nil, nil
	if type(button.GetNumPoints) == "function" and button:GetNumPoints() > 0 then
		point, _, _, x, y = button:GetPoint(1)
	end
	if point == "TOPRIGHT" and IsTable(window) and Plain(x) and Plain(y) and (x > 0 or y > 0) then
		button:ClearAllPoints()
		button:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	end
end

local function PaintArrow(arrow)
	local texture = arrow.texture
	if not IsTexture(texture) or type(arrow.CreateMaskTexture) ~= "function" then
		return
	end
	local entry = arrows[arrow]
	if not entry then
		entry = { masks = {} }
		arrows[arrow] = entry
		for i = 1, 2 do
			local layer = arrow:CreateTexture(nil, i == 1 and "BACKGROUND" or "ARTWORK", nil, i == 1 and 0 or 1)
			local mask = arrow:CreateMaskTexture()
			mask:SetAllPoints(layer)
			layer:AddMaskTexture(mask)
			entry[i], entry.masks[i] = layer, mask
		end
		hooksecurefunc(texture, "SetTexture", function(_, ...)
			for _, mask in ipairs(entry.masks) do mask:SetTexture(...) end
			for _, layer in ipairs(entry) do layer:SetShown(Active()) end
		end)
		for _, method in ipairs({ "SetRotation", "SetTexCoord" }) do
			hooksecurefunc(texture, method, function(_, ...)
				for _, mask in ipairs(entry.masks) do mask[method](mask, ...) end
			end)
		end
	end
	local pad = Widgets.Snap(arrow, 2)
	Widgets.Fill(entry[1], texture, -pad, -pad, -pad, -pad)
	local r, g, b = Tokens.Color("shadow")
	entry[1]:SetColorTexture(r, g, b, 1)
	Widgets.Fill(entry[2], texture)
	entry[2]:SetColorTexture(Tokens.Color("textEmphasis"))
	local rotation = texture:GetRotation()
	local coords = { texture:GetTexCoord() }
	for _, mask in ipairs(entry.masks) do
		mask:SetTexture(texture:GetTexture())
		mask:SetRotation(Plain(rotation) and rotation or 0)
		if Plain(coords[1]) then mask:SetTexCoord(unpack(coords)) end
	end
	for _, layer in ipairs(entry) do layer:SetShown(Active()) end
	if Active() then
		texture:SetVertexColor(Tokens.Color("textEmphasis"))
		if IsTable(arrow.text) then
			arrow.text:SetTextColor(Tokens.Color("textEmphasis"))
			arrow.text:SetShadowColor(Tokens.Color("textShadow"))
			arrow.text:SetShadowOffset(pad / 2, -pad / 2)
		end
	end
end

local function Yield()
	local text = state.yielding and state.yielding.text
	if not IsTable(text) then return end
	local up = false
	for _, name in ipairs(BANNERS) do
		local banner = rawget(_G, name)
		up = up or IsTable(banner) and Shown(banner)
	end
	local hide = up and Active() and Skins.Setting(KEY, "arrowYields") == true
	if hide and state.alpha == nil then
		local alpha = text:GetAlpha()
		state.alpha = Plain(alpha) and alpha or 1
		text:SetAlpha(0)
	elseif not hide and state.alpha ~= nil then
		text:SetAlpha(state.alpha)
		state.alpha = nil
	end
end

function Chrome.SwitchArrow()
	for arrow in pairs(arrows) do PaintArrow(arrow) end
	Yield()
end

function Chrome.PaintBare()
	local glass = state.lineGlass
	if glass then
		Widgets.Bare(glass, glass.chrome, Style.InLine(glass))
	end
end

local function Restyle()
	Chrome.PaintBare()
	if next(readable) then
		for text, entry in pairs(readable) do
			PaintReadable(text, entry)
		end
		if state.guide then
			Measure(state.guide, true, true)
		end
	end
	for text, entry in pairs(captions) do
		PaintCaption(text, entry)
	end
	for arrow in pairs(arrows) do
		PaintArrow(arrow)
	end
	for wash in pairs(washes) do
		Style.TintAccent(wash, HIGHLIGHT_ALPHA)
	end
end

local restyler = { Restyle = Restyle }
local rescaling = false
local scales = setmetatable({}, WEAK)

local function Rescaled(frame, scale)
	if Plain(scale) and scales[frame] == scale then
		return
	end
	scales[frame] = Plain(scale) and scale or nil
	if rescaling then
		return
	end
	rescaling = true
	C_Timer.After(0, function()
		rescaling = false
		if Active() then
			Run("window scale", Style.RestyleAll)
		end
	end)
end

local function Pointed(frame)
	if not IsTable(frame) or type(frame.IsMouseOver) ~= "function" then
		return false
	end
	local ok, value = pcall(frame.IsMouseOver, frame)
	return ok and not Widgets.IsSecret(value) and value == true
end

local function Peek(step)
	local elements = IsTable(step.elements) and step.elements or {}
	local over = Pointed(step)
	for _, element in pairs(elements) do
		over = over or (IsTable(element) and Pointed(element.button))
	end
	for _, element in pairs(elements) do
		local check = IsTable(element) and element.button
		if IsTable(check) and type(check.SetAlpha) == "function" then
			check:SetAlpha(over and 1 or 0)
		end
	end
end

local function Column(region, element)
	local left, own = region:GetLeft(), element:GetLeft()
	local scale, to = region:GetEffectiveScale(), element:GetEffectiveScale()
	if not (Plain(left) and Plain(own) and Plain(scale) and Plain(to)) or to <= 0 then
		return nil
	end
	return left * scale / to - own, scale / to
end

local function Watch(step, frame)
	if not IsTable(frame) or type(frame.HookScript) ~= "function" or peeked[frame] then
		return
	end
	peeked[frame] = true
	local function update()
		if Active() then
			Run("guide step hover", Peek, step)
		end
	end
	frame:HookScript("OnEnter", update)
	frame:HookScript("OnLeave", update)
end

local TipWindow

local function AlignSteps(f)
	local current = f.CurrentStepFrame
	local pool = IsTable(current) and current.framePool
	if not IsTable(pool) or not Chrome.Path(f) then
		return
	end
	local cap = Chrome.Path(f).cap
	local gutter = Widgets.Snap(current, CAP_LEFT) + Lumen.CapColumn(current)
	local top, right = Widgets.Snap(current, STEP_TEXT_TOP), Widgets.Snap(current, STEP_TEXT_RIGHT)
	local grown = 0
	for _, step in ipairs(pool) do
		if IsTable(step) and step:IsShown() then
			local delta, first = 0, true
			local tip = IsTip(step)
			local edge = tip and Lumen.Inset(step) or right
			for _, element in ipairs(IsTable(step.elements) and step.elements or {}) do
				local text, check = IsTable(element) and element.text, IsTable(element) and element.button
				local had = IsTable(text) and element:IsShown() and element:GetHeight()
				if Plain(had) and had > RXP_LINE_PAD and type(text.GetStringHeight) == "function" then
					local left = not tip and Column(cap.label, element) or gutter
					text:ClearAllPoints()
					text:SetPoint("TOPLEFT", element, "TOPLEFT", left, -top)
					text:SetPoint("RIGHT", step, "RIGHT", -edge, 0)
					Widgets.TextColor(text, first and "textEmphasis" or "text")
					first = false
					if IsTable(check) and type(check.SetPoint) == "function" then
						local gem, share
						if not tip then
							gem, share = Column(cap.gem, element)
						end
						local ring = check:GetWidth()
						check:ClearAllPoints()
						if gem and Plain(ring) then
							check:SetPoint("TOPLEFT", element, "TOPLEFT", gem + (cap.gem:GetWidth() * share - ring) / 2, -STEP_CHECK_TOP)
						else
							check:SetPoint("TOPLEFT", element, "TOPLEFT", STEP_CHECK_LEFT, -STEP_CHECK_TOP)
						end
					end
					local height = text:GetStringHeight()
					local want = Plain(height) and height > 0 and math.ceil(height * RXP_LINE_SHARE) + RXP_LINE_PAD or had
					if want ~= had then
						element:SetHeight(want)
						delta = delta + want - had
					end
				end
			end
			local height = step:GetHeight()
			if delta ~= 0 and Plain(height) then
				step:SetHeight(height + delta)
				grown = grown + (tip and 0 or delta)
			end
			Peek(step)
		end
	end
	local height = current:GetHeight()
	if grown ~= 0 and Plain(height) then
		current:SetHeight(math.max(0, height + grown))
	end
end

Chrome.AlignSteps = AlignSteps

local function StepFrames(f)
	local pool = IsTable(f.CurrentStepFrame) and f.CurrentStepFrame.framePool
	if not IsTable(pool) then
		return false
	end
	local changed = false
	for _, step in pairs(pool) do
		if IsTable(step) then
			if not done[step] then
				done[step] = true
				Skin.Strip(step, { children = RXP_ART })
			end
			Watch(step, step)
			TipWindow(step)
			local plate = step.number
			if IsTable(plate) and not done[plate] then
				done[plate] = true
				Skin.Strip(plate, { children = RXP_ART })
				if IsTable(plate.text) then
					HushText(plate.text)
				end
			end
			for _, element in pairs(IsTable(step.elements) and step.elements or {}) do
				if IsTable(element) then
					Worded(element.text, Reword)
					changed = Readable(element.text, "body", Lumen.TEXT_SIZE, STEP_LEAD) or changed
					if IsTable(element.icon) and type(element.icon.SetAlpha) == "function" then
						HushText(element.icon)
					end
					Watch(step, element)
				end
				local check = IsTable(element) and element.button
				if IsTable(check) and type(check.GetChecked) == "function" and not Lumen.RingOf(check) then
					Lumen.RingCheck(check)
					Watch(step, check)
				end
			end
		end
	end
	return changed
end

local function NewSteps(f)
	if StepFrames(f) then
		Measure(f, true, false)
	end
	AlignSteps(f)
	Chrome.Refit(f)
end

local function PlaceGuideScroll(f)
	local scroll, list = f.ScrollFrame, f.BottomFrame
	if not IsTable(scroll) or not IsTable(list) or type(scroll.SetPoint) ~= "function" or queued[scroll] then
		return
	end
	queued[scroll] = true
	K.Combat.Queue(function()
		queued[scroll] = nil
		if not Active() then
			return
		end
		local top = HEADER_OVERLAP + Widgets.Inset(scroll, Tokens.Size("chamferWindow"))
		scroll:ClearAllPoints()
		scroll:SetPoint("TOPLEFT", list, "TOPLEFT", Widgets.Snap(scroll, LIST_LEFT), -Widgets.Snap(scroll, top))
		scroll:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -Widgets.Snap(scroll, LIST_RIGHT), Widgets.Snap(scroll, FOOTER_RISE + Tokens.Size(FOOTER_CLEAR)))
	end)
end

local function ExtendScroll(f)
	local scroll, list = f.ScrollFrame, f.BottomFrame
	local bar = IsTable(scroll) and scroll.ScrollBar
	if not IsTable(bar) or type(bar.GetMinMaxValues) ~= "function" or not IsTable(list) then
		return
	end
	local low, high = bar:GetMinMaxValues()
	local listHeight, viewHeight = list:GetHeight(), scroll:GetHeight()
	if not (Plain(low) and Plain(high) and Plain(listHeight) and Plain(viewHeight)) or high == extended[bar] then
		return
	end
	local taken = listHeight - RXP_LIST_TOP - RXP_LIST_BOTTOM - viewHeight
	if taken <= 0 then
		return
	end
	extended[bar] = high + taken
	bar:SetMinMaxValues(low, high + taken)
	local value, down = bar:GetValue(), bar.ScrollDownButton
	if Plain(value) and value < high + taken and IsTable(down) and type(down.Enable) == "function" then
		down:Enable()
	end
end

local function GuideWindow(rxp)
	local f = Find(rxp, "RXPFrame")
	if not f then
		return
	end
	local name = Find(f, "GuideName")
	local path = name and Path(f)
	if name then
		Skin.Strip(name, { children = RXP_ART })
	end
	local glass = path and Glass(f, { reach = true, target = path.card, ornament = false })
	if glass and glass.chrome then
		glass.chrome:SetHeader(nil, true)
		Style.LineRoot(f, Active)
		state.lineGlass = glass
		Chrome.PaintBare()
	end
	if path then
		path.OnHead = function()
			if state.guide then
				PlaceGuideScroll(state.guide)
			end
			if Chrome.OnHead then
				Chrome.OnHead(state.guide)
			end
		end
	end
	local list = Find(f, "BottomFrame")
	if list then
		Skin.Strip(list, { children = RXP_ART })
	end
	local footer = Find(f, "Footer")
	if footer then
		Skin.Strip(footer, { children = RXP_ART })
		if IsTable(footer.text) and type(footer.text.SetAlpha) == "function" then
			HushText(footer.text)
		end
	end
	local bar = IsTable(f.ScrollFrame) and f.ScrollFrame.ScrollBar or Find(f, "ScrollFrame.ScrollBar")
	ScrollBar(bar)
	if list and glass then
		Gutter(glass, list, bar)
		Fade(list, f.ScrollFrame, bar)
	end
	state.guide = f
	PlaceGuideScroll(f)
	Hook(f, "SetScale", "RXPFrame.SetScale", Rescaled)
	Hook(f, RestedXP.RedrawMethod(f), "RXPFrame.UpdateVisuals", function()
		PlaceGuideScroll(f)
		Chrome.Refit(f)
	end)
	if IsTable(f.ScrollFrame) and IsTable(f.ScrollFrame.ScrollBar) then
		Hook(f.ScrollFrame.ScrollBar, "SetValue", "RXPFrame.ScrollBar.SetValue", function()
			ExtendScroll(f)
		end)
	end
	if IsTable(f.CurrentStepFrame) then
		Hook(f.CurrentStepFrame, "UpdateText", "CurrentStepFrame.UpdateText", function()
			AlignSteps(f)
			Chrome.Refit(f)
		end)
	end
	NewSteps(f)
	GuideRows(f)
	Hook(rxp, "SetStep", "SetStep", function()
		NewSteps(f)
		GuideRows(f)
	end)
	Hook(rxp, "LoadGuide", "LoadGuide", function()
		GuideRows(f)
	end)
end

local function GuideWindowV2(rxp)
	local window = Find(rxp, "v2.state.guideWindow")
	if not window then
		return
	end
	local upper = Glass(window.upperFrame, { inside = { window.title, window.subtitle, window.closebutton, window.iconLogo } })
	Glass(window.guideStepsFrame, { ornament = false })
	local crest = upper and upper.chrome and upper.chrome.ornament
	if crest and IsTable(window.guideStepsFrame) then
		crest.body = window.guideStepsFrame
		upper.chrome:RestyleOrnament()
		Hook(window.frame, "StopMovingOrSizing", "guideWindow.frame.StopMovingOrSizing", function()
			upper.chrome:RestyleOrnament()
		end)
	end
	Parts.Hush(window.banner)
	CloseButton(window.closebutton)
	local scroll = IsTable(window.guideSteps) and window.guideSteps.scroll
	ScrollBar(IsTable(scroll) and scroll.scrollbar or nil)
	CaptionFor(window.title, nil, true, { panel = upper, close = window.closebutton, inset = BADGE.v2Title - Parts.CAP_PAD })
	Readable(window.subtitle, "body", 0)
	Hook(window.frame, "SetScale", "guideWindow.frame.SetScale", Rescaled)
end

local function MenuPrefix()
	return rawget(_G, "EasyMenu") ~= nil and "DropDownList" or "L_DropDownList"
end

local function RestyleDressPanel(panel)
	panel:SetFrameLevel(math.max(0, panel:GetParent():GetFrameLevel() - 1))
end

local function DressPanel(frame, rise, crest)
	local panel = dress.panels[frame]
	if not panel then
		panel = CreateFrame("Frame", nil, frame)
		panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, rise and Widgets.Snap(panel, Tokens.Size(rise)) or 0)
		panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
		panel.chrome = Widgets.Chrome(panel, { shape = "panel", fill = "surface", popup = true, ornament = crest and "crest" or nil, inside = crest and {} or nil })
		panel.Restyle = RestyleDressPanel
		RestyleDressPanel(panel)
		dress.panels[frame] = panel
	end
	panel:Show()
	return panel
end

function Chrome.DressPanel(frame)
	return dress.panels[frame]
end

Chrome.MenuPanel = Chrome.DressPanel

local function Veil(frame, region)
	if not IsTable(region) or type(region.SetAlpha) ~= "function" then
		return
	end
	local list = dress.veiled[frame] or {}
	dress.veiled[frame] = list
	if list[region] == nil then
		list[region] = region:GetAlpha()
	end
	region:SetAlpha(0)
end

local function Undress(frame)
	for region, alpha in pairs(dress.veiled[frame] or {}) do
		region:SetAlpha(alpha)
	end
	dress.veiled[frame] = nil
	local panel = dress.panels[frame]
	if panel then
		panel:Hide()
	end
end

local function UndressOnHide(frame)
	if not dress.hooked[frame] then
		dress.hooked[frame] = true
		frame:HookScript("OnHide", Undress)
	end
end

local function DressMenu(list)
	local name = list:GetName()
	if Widgets.IsSecret(name) or type(name) ~= "string" then
		name = nil
	end
	if name then
		for _, suffix in ipairs(MENU_ART) do
			Veil(list, _G[name .. suffix])
		end
	end
	for _, key in ipairs(RXP_ART) do
		Veil(list, list[key])
	end
	DressPanel(list)
	local path = Style.Font("body")
	for i = 1, MAX_MENU_ROWS do
		local text = name and _G[name .. "Button" .. i .. "NormalText"]
		if not IsTable(text) then
			break
		end
		local _, size, flags = text:GetFont()
		Widgets.ApplyFont(text, path, Plain(size) and size or Tokens.Size("body"), type(flags) == "string" and flags or "")
	end
end

local function MenuList(level)
	return rawget(_G, MenuPrefix() .. level)
end

local function HookMenuList(list, level)
	if menu.hooked[list] then
		return
	end
	menu.hooked[list] = true
	UndressOnHide(list)
	if level == 1 then
		list:HookScript("OnHide", function()
			menu.active = false
		end)
	else
		list:HookScript("OnShow", function(self)
			if menu.active then
				Run("menu", DressMenu, self)
			end
		end)
	end
end

local function Menus(rxp)
	Hook(rxp, "ShowMenu", "ShowMenu", function()
		for level = 1, MENU_LEVELS do
			local list = MenuList(level)
			if IsTable(list) and type(list.HookScript) == "function" then
				HookMenuList(list, level)
			end
		end
		local first = MenuList(1)
		if not IsTable(first) then
			LogOnce("menu", MenuPrefix() .. "1 is missing; RestedXP's menus keep their look")
			return
		end
		menu.active = first:IsShown() == true
		if menu.active then
			DressMenu(first)
		end
	end)
end

local function Arrow(rxp)
	local arrow = Find(rxp, "arrowFrame")
	if not arrow then
		return
	end
	Worded(arrow.text, Reword)
	Readable(arrow.text, "number", Tokens.Size("caption"), nil, true)
	PaintArrow(arrow)
	Hook(arrow, RestedXP.RedrawMethod(arrow), "arrowFrame.UpdateVisuals", function()
		PaintArrow(arrow)
	end)
	Hook(rxp, "SetupArrow", "SetupArrow", function()
		PaintArrow(arrow)
	end)
	if not state.yielding then
		for _, name in ipairs(BANNERS) do
			local banner = rawget(_G, name)
			if IsTable(banner) and type(banner.HookScript) == "function" then
				banner:HookScript("OnShow", Yield)
				banner:HookScript("OnHide", Yield)
			end
		end
	end
	state.yielding = arrow
	Yield()
end

local function Highlight(button)
	for _, region in ipairs({ button:GetRegions() }) do
		if IsTexture(region) and region:GetDrawLayer() == "HIGHLIGHT" then
			region:SetColorTexture(Tokens.Color("white"))
			region:SetBlendMode("BLEND")
			Style.TintAccent(region, HIGHLIGHT_ALPHA)
			washes[region] = true
		end
	end
end

local function IconButton(button, crop)
	if not IsTable(button) or type(button.GetRegions) ~= "function" or done[button] then
		return
	end
	if InCombatLockdown() then
		if not queued[button] then
			queued[button] = true
			K.Combat.Queue(function()
				queued[button] = nil
				Run("icon button", IconButton, button, crop)
			end)
		end
		return
	end
	done[button] = true
	if crop then
		Kit.Crop(button.icon)
	end
	Parts.Rim(button, { outset = Tokens.Size("gapTiny") })
	Highlight(button)
end

local function IconButtons(list, crop)
	for _, button in pairs(IsTable(list) and list or {}) do
		IconButton(button, crop)
	end
end

local function TitleRise(f, title)
	local rise = 0
	if IsTable(title) and type(title.GetNumPoints) == "function" then
		for i = 1, title:GetNumPoints() do
			local _, relative, relativePoint, _, y = title:GetPoint(i)
			if (relative == f or relative == nil) and type(relativePoint) == "string" and relativePoint:find("TOP", 1, true) and type(y) == "number" and not Widgets.IsSecret(y) then
				rise = math.max(rise, y)
			end
		end
	end
	return rise
end

TipWindow = function(step)
	local tip, entry = IsTip(step), tips[step]
	if not tip and not entry then
		return
	end
	if not entry then
		Skin.Backdrop(step, { shape = "window", fill = "surface", shadow = true, popup = true })
		local holder = CreateFrame("Frame", nil, step)
		holder:SetAllPoints(step)
		entry = { holder = holder, caption = Widgets.FontString(holder, "OVERLAY") }
		entry.caption:SetWordWrap(false)
		tips[step] = entry
		holder.Restyle = function()
			if Active() then Run("tip restyle", TipWindow, step) end
		end
		Style.Track(holder)
	end
	local glass = Panel(step)
	if glass then
		glass:SetShown(tip)
	end
	entry.holder:SetShown(tip)
	local plate = step.number
	if not tip or not IsTable(plate) or not IsTable(plate.text) then
		return
	end
	local rise = TitleRise(step, plate)
	local top = rise > 0 and -(rise + Tokens.Size(TITLE_AIR)) or nil
	if glass and (type(glass.inset) == "table" and glass.inset.top or nil) ~= top then
		glass.inset = top and { top = top } or nil
		glass:Restyle()
	end
	local caption, height = entry.caption, plate:GetHeight()
	local headings = Widgets.Readability("sectionHeadings")
	Style.ApplyFont(caption, "caps", Lumen.Size(step, headings and 10 * K.Theme.FontScale() or Lumen.CAP_SIZE))
	Widgets.TextColor(caption, "capsGold")
	if headings then caption:SetTextColor(Tokens.Color("capsGold")) end
	caption:ClearAllPoints()
	caption:SetPoint("LEFT", step, "TOPLEFT", Widgets.Snap(step, CAP_LEFT) + Lumen.CapColumn(step), Widgets.Snap(step, rise - (Plain(height) and height or 0) / 2))
	if glass and not Parts.HeadingOf(caption) then
		Parts.Heading(glass, caption, { row = plate })
	end
	caption:SetText(K.Locale.Upper(PlainText(plate.text:GetText())))
end

function Chrome.TipCaption(step)
	return tips[step] and tips[step].caption
end

local function CaptionReach(f, title)
	local caption = IsTable(title) and IsTable(title.text) and Chrome.Caption(title.text)
	local x = caption and HangsLeft(title)
	local width = f:GetWidth()
	if not x or not Plain(width) then
		return nil
	end
	local over = 2 * (x + PLATE_PAD) + Widgets.TextWidth(caption, 0) - width
	if Parts.HeadingOf(caption) then
		over = Parts.CAP_INDENT + Parts.CAP_PAD + Widgets.TextWidth(caption, 0) - width
	end
	return over > 0 and -Widgets.Snap(f, over) or nil
end

function Chrome.IconInset(f)
	local glass, title = Panel(f), RestedXP.Widget(f).title
	local want
	if state.chips[f] then
		local l, _, t, b = ChipIcons(f)
		local fl, ft, fb = f:GetLeft(), f:GetTop(), f:GetBottom()
		local m = Tokens.Size(BADGE.chip)
		if l and Plain(fl) and Plain(ft) and Plain(fb) then
			local side = Widgets.Snap(f, l - fl - m)
			want = { left = side, right = side, top = Widgets.Snap(f, ft - t - m), bottom = Widgets.Snap(f, b - fb - m) }
		end
	else
		local rise = TitleRise(f, title)
		local top = rise > 0 and -(rise + Tokens.Size(TITLE_AIR)) or nil
		local right = CaptionReach(f, title)
		want = (top or right) and { top = top, right = right } or nil
	end
	local inset, have = glass and type(glass.inset) == "table" and glass.inset or {}, want or {}
	if glass and (inset.top ~= have.top or inset.right ~= have.right or inset.left ~= have.left or inset.bottom ~= have.bottom) then
		glass.inset = want
		glass:Restyle()
	end
end

local function IconFrame(f, hide)
	local skinned = Skin.IsSkinned(f, "Backdrop")
	local title = RestedXP.Widget(f).title
	if not skinned then
		Glass(f, { inside = { title } })
	elseif not InCombatLockdown() then
		Skin.Strip(f, { children = RXP_ART })
	end
	if IsTable(title) and type(title.GetRegions) == "function" then
		if not InCombatLockdown() then
			Skin.Strip(title, { children = RXP_ART })
		end
		CaptionFor(title.text, title, nil, { panel = Panel(f) })
	end
	Chrome.IconInset(f)
	local panel = Panel(f)
	if panel then
		panel:SetShown(not Profile(hide))
	end
end

local function Items(rxp)
	local f = RestedXP.Box(rxp, "items")
	if not f then
		LogOnce("missing activeItemFrame", "activeItemFrame is missing in this RestedXP; skipped")
		return
	end
	local parts = RestedXP.Widget(f)
	local function Refresh()
		IconFrame(f, "activeItemHideBG")
		IconButtons(parts.buttonList, true)
		local first = IsTable(parts.buttonList) and parts.buttonList[1]
		if not InCombatLockdown() then
			f:SetHeight(41)
			if first then
				first:ClearAllPoints()
				first:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 3)
			end
		end
	end
	Refresh()
	Hook(parts, RestedXP.RedrawMethod(parts), "activeItemFrame.UpdateVisuals", Refresh)
	Hook(rxp, "UpdateItemFrame", "UpdateItemFrame", Refresh)
end

local function Targets(rxp)
	local targeting = Find(rxp, "targeting")
	local f = targeting and RestedXP.Box(rxp, "targets")
	if not f then
		LogOnce("missing activeTargetFrame", "activeTargetFrame is missing in this RestedXP; skipped")
		return
	end
	local parts = RestedXP.Widget(f)
	local function Refresh()
		IconFrame(f, "hideActiveTargetsBackground")
		IconButtons(parts.enemyTargetButtons, false)
		IconButtons(parts.friendlyTargetButtons, false)
	end
	Refresh()
	Hook(parts, RestedXP.RedrawMethod(parts), "activeTargetFrame.UpdateVisuals", Refresh)
	Hook(targeting, "UpdateTargetFrame", "targeting.UpdateTargetFrame", Refresh)
	Hook(targeting, "RenderTargetFrameBackground", "targeting.RenderTargetFrameBackground", Refresh)
end

local function Remeasure(widget)
	if not IsTable(widget) then
		return
	end
	if widget.type == "Label" and type(widget.SetText) == "function" and IsTable(widget.label) and type(widget.label.GetText) == "function" then
		local words = widget.label:GetText()
		if not Widgets.IsSecret(words) then
			widget:SetText(words)
		end
	end
	for _, child in ipairs(IsTable(widget.children) and widget.children or {}) do
		Remeasure(child)
	end
end

local fitting = setmetatable({}, WEAK)

local function Reflow(container)
	if not IsTable(container) or fitting[container] then
		return
	end
	fitting[container] = true
	Remeasure(container)
	if type(container.DoLayout) == "function" then
		container:DoLayout()
	end
	fitting[container] = nil
end

local function Report(tracker, labels)
	local reports = tracker.ui
	if not IsTable(reports) or not next(reports) then
		LogOnce("report", "RestedXP made no leveling report (its leveling tracker may be off); skipped")
		return
	end
	for _, ui in pairs(reports) do
		if IsTable(ui) and IsTable(ui.frame) then
			local frame = ui.frame
			Glass(frame, { rise = TITLE_RISE, inside = { ui.titletext } })
			CaptionFor(ui.titletext, nil, nil, { panel = Panel(frame) })
			local status = IsTable(ui.statustext) and ui.statustext:GetParent()
			for _, child in ipairs({ frame:GetChildren() }) do
				if child.obj == ui and child ~= status and child:GetObjectType() == "Button" then
					Button(child)
				end
			end
			ScrollBar(IsTable(ui.scrollContainer) and ui.scrollContainer.scrollbar or nil)
			Button(IsTable(ui.levelButton) and ui.levelButton.frame or nil)
			if labels then
				labels(ui.scrollContainer)
				Remeasure(ui.scrollContainer)
				if IsTable(ui.scrollContainer) and type(ui.scrollContainer.DoLayout) == "function" then
					ui.scrollContainer:DoLayout()
				end
			end
			if not done[frame] then
				done[frame] = true
				frame:HookScript("OnShow", function()
					if Active() then Run("report show", Report, tracker, labels) end
				end)
				local fit = CreateFrame("Frame", nil, frame)
				fit.Restyle = function()
					if Active() and frame:IsShown() then Run("report restyle", Report, tracker, labels) end
				end
				Style.Track(fit)
			end
		end
	end
end

local WidgetLabels

local function IconControl(button, normal)
	if not IsTable(button) or done[button] then return end
	normal = normal or (type(button.GetNormalTexture) == "function" and button:GetNormalTexture())
	if not IsTexture(normal) then return end
	done[button] = true
	local path = normal:GetTexture()
	Button(button)
	local holder = CreateFrame("Frame", nil, button)
	holder:SetAllPoints(button)
	holder:SetFrameLevel(button:GetFrameLevel() + 2)
	local icon = holder:CreateTexture(nil, "OVERLAY")
	icon:SetAllPoints(normal)
	icon:SetTexture(path)
	icon:SetDesaturated(true)
	icon:SetVertexColor(Style.Accent())
	holder.Restyle = function()
		if Active() then icon:SetVertexColor(Style.Accent()) end
	end
	Style.Track(holder)
end

local function Splits(tracker)
	local splits = tracker.levelSplits
	if not IsTable(splits) then
		return
	end
	IconFrame(splits, "hideSplitsBackground")
	for _, key in ipairs({ "history", "current", "total" }) do
		local widget = Find(splits, key)
		local text = IsTable(widget) and Find(widget, "label")
		if IsTable(text) then
			Readable(text, "body")
			Widgets.TextColor(text, "text")
		end
	end
	local title = Find(splits, "title")
	local cog = title and Find(title, "cog")
	if IsTable(cog) and not done[cog] then
		IconControl(cog)
		local height, own = title:GetHeight(), cog:GetHeight()
		if Plain(height) and Plain(own) then
			cog:ClearAllPoints()
			cog:SetPoint("TOPRIGHT", splits, "TOPRIGHT", -SPLITS_SIDE, TitleRise(splits, title) - (height - own) / 2)
		end
	end
	local panel = Panel(splits)
	local crest = panel and panel.chrome and panel.chrome.ornament
	if crest and crest.inside and #crest.inside == 0 and IsTable(title) then
		for _, region in ipairs({ title.text or false, cog or false }) do
			if IsTable(region) and type(region.GetLeft) == "function" then
				crest.inside[#crest.inside + 1] = region
			end
		end
		panel.chrome:RestyleOrnament()
	end
end

local function Tracker(rxp)
	local tracker = Find(rxp, "tracker")
	if not tracker then
		return
	end
	Report(tracker, WidgetLabels)
	Hook(tracker, "CreateGui", "tracker.CreateGui", function()
		Report(tracker, WidgetLabels)
	end)
	Splits(tracker)
	local function Refresh()
		Splits(tracker)
	end
	Hook(tracker, "CreateLevelSplits", "tracker.CreateLevelSplits", Refresh)
	Hook(tracker, "RenderSplitsBackground", "tracker.RenderSplitsBackground", Refresh)
end

local function Label(text, role, colorName)
	if IsTable(text) and type(text.SetFont) == "function" then
		Style.Text(text, role, colorName)
	end
end

local function KitButton(button)
	Button(button)
	if IsTable(button) and type(button.GetFontString) == "function" then
		Label(button:GetFontString(), "body")
		local parts = Skin.Parts(button)
		if IsTable(parts) and type(parts.Paint) == "function" then
			parts:Paint()
		end
	end
	local wash = IsTable(button) and button.configuratorBackground
	if IsTexture(wash) then
		HushText(wash)
	end
end

local temporary = setmetatable({}, WEAK)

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

local function TemporaryText(root, text, role, color, shape)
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
			Label(label, role, entry.dimmed[text] and "textDisabled" or color)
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

local function TemporaryControl(root, source, kind)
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
		for _, key in ipairs(RXP_ART) do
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
		TemporaryText(root, text, "body", "text", "button")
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

local function IconControls(frame, known)
	if not IsTable(frame) or type(frame.GetChildren) ~= "function" then
		return
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:GetObjectType() == "Button" and not (known and known[child]) then
			local normal = type(child.GetNormalTexture) == "function" and child:GetNormalTexture()
			local path = IsTexture(normal) and normal:GetTexture()
			if type(path) == "string" and not Widgets.IsSecret(path) then
				if path:find("rxp%-btn%-close") then
					CloseButton(child)
				elseif not done[child] then
					if path:find("icon%-btn%-") then
						child:SetSize(BADGE.button, BADGE.button)
					elseif path:find("rxp%-icon%-cog") then
						normal:ClearAllPoints()
						normal:SetPoint("TOPLEFT", child, "TOPLEFT", BADGE.inset, -BADGE.inset)
						normal:SetPoint("BOTTOMRIGHT", child, "BOTTOMRIGHT", -BADGE.inset, BADGE.inset)
					end
					IconControl(child, normal)
				end
			end
		end
	end
end

WidgetLabels = function(widget)
	if not IsTable(widget) then return end
	if (widget.type == "Label" or widget.type == "Heading") and IsTable(widget.frame) then
		if widget.type == "Heading" then
			TemporaryText(widget.frame, widget.label, "caps", nil, "line")
		else
			TemporaryText(widget.frame, widget.label, "body", "text")
		end
	end
	for _, child in ipairs(IsTable(widget.children) and widget.children or {}) do WidgetLabels(child) end
end

local function Option(widget)
	local row = widget.frame
	if not IsTable(row) or type(row.GetRegions) ~= "function" then
		return
	end
	if not Skin.IsSkinned(row, "Backdrop") then
		if IsTable(row.rxpBorder) and IsTexture(widget.image) then
			Skin.Strip(row.rxpBorder, { keep = { [widget.image] = true } })
		end
		Skin.Strip(row, { children = RXP_ART })
		Skin.Backdrop(row, { shape = "tile", fill = "surface", shadow = false })
	end
	local panel, back, left = Panel(row), row.configuratorBackground
	if IsTexture(back) then
		left = select(4, back:GetPoint(1))
	end
	if panel and Plain(left) and left ~= ((panel.inset and panel.inset.left) or 0) then
		panel.inset = { left = left }
		panel:Restyle()
	end
	Label(widget.text, "body", "textEmphasis")
	local note = widget.recommendation
	if IsTable(note) and type(note.SetTextColor) == "function" then
		Label(note, "caption")
		note:SetTextColor(Style.Accent())
		local _, _, _, _, y = widget.text:GetPoint(1)
		local want = Shown(note) and -BADGE.noteDrop or 0
		if Plain(y) and y ~= want then widget.text:AdjustPointsOffset(0, want - y) end
	end
	local checkbg = widget.checkbg
	if not IsTable(checkbg) or type(checkbg.GetRegions) ~= "function" then
		return
	end
	for _, texture in pairs({ row.configuratorBackground, checkbg.configuratorBackground, widget.checkShort, widget.checkLong }) do
		if IsTexture(texture) then
			HushText(texture)
		end
	end
	local previous = Lumen.RingOf(checkbg)
	if previous then
		previous:SetChecked(widget.checked)
		return
	end
	Skin.Strip(checkbg, { children = RXP_ART })
	if IsTable(widget.check) and type(widget.check.GetRegions) == "function" then
		Skin.Strip(widget.check)
	end
	local ring = Lumen.Ring(checkbg, widget.checked)
	if type(widget.SetChecked) == "function" then
		hooksecurefunc(widget, "SetChecked", function(_, checked)
			if Active() then
				ring:SetChecked(checked)
			end
		end)
	end
	if type(row.HookScript) == "function" then
		row:HookScript("OnEnter", function()
			if Active() then Widgets.Hover(ring, true) end
		end)
		row:HookScript("OnLeave", function()
			if Active() then Widgets.Hover(ring, false) end
		end)
	end
end

local function EachOption(container, fn)
	local children = IsTable(container) and container.children
	for _, child in ipairs(IsTable(children) and children or {}) do
		if IsTable(child) and child.type == OPTION_WIDGET then
			fn(child)
		elseif IsTable(child) then
			EachOption(child, fn)
		end
	end
end

local function Configurator(configurator)
	local ui = configurator.ui
	if not IsTable(ui) or not IsTable(ui.frame) then
		return
	end
	if not Skin.IsSkinned(ui.frame, "Backdrop") then
		Glass(ui.frame, { rise = TITLE_RISE, inside = { ui.titletext, ui.closebutton } })
	end
	CaptionFor(ui.titletext, nil, nil, { panel = Panel(ui.frame), close = ui.closebutton })
	Label(Find(ui, "description"), "body", "text")
	local known = {}
	for _, key in ipairs(CONFIGURATOR_BUTTONS) do
		KitButton(ui[key])
		if IsTable(ui[key]) then known[ui[key]] = true end
	end
	IconControls(ui.frame, known)
	local container = ui.scrollContainer
	local pane = IsTable(container) and container.frame
	if IsTable(pane) and type(pane.GetRegions) == "function" and not Skin.IsSkinned(pane, "Backdrop") then
		Skin.Backdrop(pane, { shape = "tile", fill = "surface", shadow = false })
	end
	ScrollBar(IsTable(container) and container.scrollbar or nil)
	WidgetLabels(container)
	EachOption(container, Option)
	Hook(container, "DoLayout", "configurator.scrollContainer.DoLayout", function()
		WidgetLabels(container)
		EachOption(container, Option)
		Reflow(container)
	end)
	Reflow(container)
	Hook(ui.frame, "SetScale", "configurator.frame.SetScale", Rescaled)
	if IsTable(container) and not done[container] then
		done[container] = true
		local fit = CreateFrame("Frame", nil, ui.frame)
		fit.Restyle = function()
			if Active() and ui.frame:IsShown() then
				WidgetLabels(container)
				Reflow(container)
			end
		end
		Style.Track(fit)
		ui.frame:HookScript("OnShow", function()
			if Active() then
				Run("configurator show", fit.Restyle)
			end
		end)
	end
end

local function Importer(importer)
	local widgets = importer.widgets
	local window = IsTable(widgets) and widgets.import
	if not IsTable(window) or not IsTable(window.frame) then
		return
	end
	if not Skin.IsSkinned(window.frame, "Backdrop") then
		Glass(window.frame, { rise = TITLE_RISE, inside = { window.title, window.closebutton } })
	end
	CloseButton(window.closebutton)
	CaptionFor(window.title, nil, nil, { panel = Panel(window.frame), close = window.closebutton })
	Label(Find(window, "description"), "body", "text")
	for _, key in ipairs(IMPORT_BUTTONS) do
		local widget = widgets[key]
		KitButton(IsTable(widget) and widget.frame or nil)
		if IsTable(widget) then Label(widget.text, "body", "textEmphasis") end
	end
	local box = widgets.importBox
	if IsTable(box) then
		if IsTable(box.background) then
			Skin.Strip(box.background, { children = RXP_ART })
		end
		if IsTable(box.editBox) and not Skin.IsSkinned(box.editBox, "EditBox") then
			Kit.EditBox(box.editBox)
		end
		Label(box.editBox, "body", "text")
	end
	for _, key in ipairs({ "importLabel", "guidesLabel", "progressLabel", "progressText", "history" }) do
		Label(Find(widgets, key), "caption", "text")
	end
	local progress = Find(widgets, "progress")
	if IsTable(progress) and type(progress.GetStatusBarTexture) == "function" then
		Kit.Bar(progress)
		Style.StatusBar(progress, { accent = true })
	end
	local dropdown = Find(widgets, "currentGuides")
	if IsTable(dropdown) then
		TemporaryControl(window.frame, Find(dropdown, "frame"), "EditBox")
		TemporaryControl(window.frame, Find(dropdown, "button"), "Button")
		TemporaryText(window.frame, Find(dropdown, "text"), "body", "text")
	end
	for _, key in ipairs(IMPORT_POPUPS) do
		local popup = widgets[key]
		if IsTable(popup) and IsTable(popup.frame) then
			if not Skin.IsSkinned(popup.frame, "Backdrop") then
				Glass(popup.frame, { popup = true, inside = { popup.title } })
			end
			CaptionFor(popup.title, nil, nil, { panel = Panel(popup.frame), close = popup.closebutton })
			Label(Find(popup, "message"), "body", "text")
			local known = {}
			for _, button in pairs(IsTable(popup.buttons) and popup.buttons or {}) do
				KitButton(button)
				Label(button.text, "body", "textEmphasis")
				known[button] = true
			end
			IconControls(popup.frame, known)
			Hook(popup, "UpdateSubTheme", "importer." .. key .. ".UpdateSubTheme", function()
				Importer(importer)
			end)
		end
	end
	Hook(window, "UpdateSubTheme", "importer.UpdateSubTheme", function()
		Importer(importer)
	end)
	if not done[window.frame] then
		done[window.frame] = true
		window.frame:HookScript("OnShow", function()
			if Active() then Run("importer show", Importer, importer) end
		end)
	end
end

local function V2Windows(rxp)
	local configurator = Find(rxp, "ui.v2.configurator")
	if configurator then
		Configurator(configurator)
		Hook(configurator, "CreateGuideConfigurator", "configurator.CreateGuideConfigurator", function()
			Configurator(configurator)
		end)
		Hook(configurator, "UpdateTheme", "configurator.UpdateTheme", function()
			Configurator(configurator)
		end)
	end
	local importer = Find(rxp, "guideImporter")
	local v2 = Find(rxp, "ui.v2")
	if importer and v2 then
		Importer(importer)
		Hook(v2, "CreateGuideImporter", "ui.v2.CreateGuideImporter", function()
			Importer(importer)
		end)
	end
end

local function DressDialog(global)
	local frame = rawget(_G, global)
	if not IsTable(frame) or type(frame.GetRegions) ~= "function" then
		LogOnce("dialog " .. global, global .. " is missing in this RestedXP; the dialog keeps RestedXP's look")
		return
	end
	if not OnScreen(frame) then
		return
	end
	for _, region in ipairs({ frame:GetRegions() }) do
		if IsTexture(region) then
			Veil(frame, region)
		end
	end
	if IsTable(frame.obj) then
		TemporaryText(frame, frame.obj.titletext, "caps", nil, "line")
		local function Children(widget)
			if not IsTable(widget) then return end
			if widget.type == "ScrollFrame" then
				TemporaryControl(frame, Find(widget, "scrollbar"), "ScrollBar")
			end
			if widget.type == "MultiLineEditBox" then
				TemporaryText(frame, Find(widget, "label"), "body", "text", "fit")
				TemporaryControl(frame, Find(widget, "editBox"), "EditBox")
				TemporaryControl(frame, Find(widget, "button"), "Button")
				TemporaryControl(frame, Find(widget, "scrollBar"), "ScrollBar")
				local background = Find(widget, "scrollBG")
				if IsTable(background) then
					for _, region in ipairs({ background:GetRegions() }) do
						if IsTexture(region) then Veil(frame, region) end
					end
				end
			end
			for _, child in ipairs(IsTable(widget.children) and widget.children or {}) do Children(child) end
		end
		Children(frame.obj)
		for _, child in ipairs({ frame:GetChildren() }) do
			if child.obj == frame.obj and child:GetObjectType() == "Button" and child ~= (IsTable(frame.obj.statustext) and frame.obj.statustext:GetParent()) then
				TemporaryControl(frame, child, "Button")
			end
		end
	end
	local panel = DressPanel(frame, TITLE_RISE)
	local titled = IsTable(frame.obj) and temporary[frame] and temporary[frame].controls[frame.obj.titletext]
	if titled and titled.label then
		Parts.Heading(panel, titled.label, { row = frame.obj.titletext })
	end
	local crest = panel.chrome.ornament
	if crest and crest.inside then
		local entry = temporary[frame]
		local holder = entry and IsTable(frame.obj) and entry.controls[frame.obj.titletext]
		for i = #crest.inside, 1, -1 do
			crest.inside[i] = nil
		end
		if holder and holder.label then
			crest.inside[1] = holder.label
		end
		if not dress.dropped[frame] then
			dress.dropped[frame] = true
			Hook(frame, "StopMovingOrSizing", "dialog drop " .. tostring(frame), function()
				local shown = dress.panels[frame]
				if shown and shown:IsShown() then
					shown.chrome:RestyleOrnament()
				end
			end)
		end
		panel.chrome:RestyleOrnament()
	end
	UndressOnHide(frame)
end

local function Dialogs(rxp)
	local comms = Find(rxp, "comms")
	if not comms then
		return
	end
	Hook(comms, "OpenBugReport", "comms.OpenBugReport", function()
		DressDialog("RESTEDXP_BUG_REPORT_WINDOW")
	end)
	Hook(comms, "OpenBrandedExport", "comms.OpenBrandedExport", function()
		DressDialog("RESTEDXP_BRANDED_EXPORT")
	end)
end

local function Cleanup()
	local button = rawget(_G, CLEANUP_BUTTON)
	if not IsTable(button) then
		return false
	end
	Button(button)
	return true
end

function Chrome.StopCleanupWatch()
	K.Events.Unregister(OWNER, "PLAYER_ENTERING_WORLD")
	K.Events.Unregister(OWNER, "ADDON_LOADED")
end

local function WatchCleanup()
	if Cleanup() then
		return
	end
	local function Try()
		if not Active() then
			return
		end
		C_Timer.After(0, function()
			if Active() and Cleanup() then
				Chrome.StopCleanupWatch()
			end
		end)
	end
	K.Events.Register(OWNER, "PLAYER_ENTERING_WORLD", Try)
	K.Events.Register(OWNER, "ADDON_LOADED", Try)
end

local SECTIONS = {
	{ "guide window", GuideWindow },
	{ "menus", Menus },
	{ "arrow", Arrow },
	{ "active items", Items },
	{ "active targets", Targets },
	{ "leveling tracker", Tracker },
	{ "guide configurator and importer", V2Windows },
	{ "feedback and export dialogs", Dialogs },
	{ "quest log button", WatchCleanup },
}

function Chrome.Start(rxp)
	state.rxp = rxp
	if not state.tracked then
		state.tracked = true
		Style.Track(restyler)
	end
	for _, section in ipairs(SECTIONS) do
		Run(section[1], section[2], rxp)
	end
	if RestedXP.V2On(rxp) then
		Run("v2 guide window", GuideWindowV2, rxp)
	end
end
