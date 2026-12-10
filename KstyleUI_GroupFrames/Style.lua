-- Style.lua: builds a group frame's Lumen look on any frame and lays it out from the settings: glass tile, role ring or portrait, class pill, name and class caption, and the rounded highlight rings.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Theme = K.Widgets, K.Tokens, K.Theme
local Settings, Geometry = ns.Settings, ns.Geometry

local Style = {}
ns.Style = Style

local TEXT_LEVEL = 4
local TEXT_OVER_ICONS = 40
local ABOVE_ICONS = { name = "aboveName", healthText = "aboveHealth", extra1 = "aboveExtra", extra2 = "aboveExtra" }

local function TextParent(f, key)
	local text = Settings.current.text
	return text.above and text[ABOVE_ICONS[key]] and f.textTop or f.text
end
local NAME_LINE_EXTRA = 2
Style.NAME_LINE_EXTRA = NAME_LINE_EXTRA
local ON_FILL_OUTLINE = "THICKOUTLINE"
local ON_BAR_OUTLINE = "OUTLINE"
local LEVEL_SHARE = 0.36
local BADGE = "buttonFill"
local PORTRAIT_INSET = 2
local HOVER_ALPHA = 0.6
local RING_LINES = 2
local WASH = "chamferTile"
local ROLE_RING = 24
local ROLE_LETTERS = { TANK = "T", HEALER = "H", DAMAGER = "D" }
local PILL_HEIGHT = 6
local PILL_RISE = 0
local CLASS_LINE_COLOR = "text"
local BOSS_SLOT = 16
local NAME_STEPS = 2
local NAME_FLOOR = 7
local WIDE_NAME_EM = 9
Style.BOSS_SLOT = BOSS_SLOT

function Style.NameMin(k)
	return math.max(NAME_FLOOR, k.nameSize - NAME_STEPS)
end
local RESERVE = {
	party = { DEFICIT = { "-88.8K", "-888" }, PERCENT = { "100%" } },
	raid = {
		DEFICIT = { "-88.8K", "-888" }, PERCENT = { "100%" }, CURRENT = { "88.8K" }, CURRENT_MAX = { "88.8K / 88.8K" },
		CURRENT_PERCENT = { "88.8K  100%" },
	},
}
local PIP = { party = 13, raid = 10 }
Style.ROLE_RING = ROLE_RING
Style.ROLE_LETTERS = ROLE_LETTERS
Style.PILL_HEIGHT = PILL_HEIGHT
Style.PILL_RISE = PILL_RISE

local _, LogOnce = K.Logger(Settings.MODULE)
Style.LogOnce = LogOnce

function Style.Try(key, what, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then LogOnce(key, what .. tostring(err)) end
	return ok
end

function Style.Ring(owner, layer, sublevel)
	layer, sublevel = layer or "OVERLAY", sublevel or 0
	local ring = {}
	for i = 1, RING_LINES do
		ring[i] = Widgets.NineSlice(owner, "lumenOutline", layer, sublevel)
	end
	return ring
end

function Style.LayoutRing(ring, owner, radius)
	local border = Widgets.Border(owner)
	radius = radius or Tokens.Size("radiusTile")
	for i, line in ipairs(ring) do
		Widgets.LayoutSlice(line, owner, radius, -border * (i - 1))
	end
end

function Style.ColorRing(ring, r, g, b, a)
	for _, line in ipairs(ring) do
		for _, piece in ipairs(line) do
			piece:SetVertexColor(r, g, b, a)
		end
	end
end

function Style.Pieces(ring, fn)
	for i = 1, #ring do
		for _, piece in ipairs(ring[i]) do
			fn(piece)
		end
	end
end

function Style.Wash(owner, layer, sublevel)
	return Widgets.NineSlice(owner, WASH, layer, sublevel)
end

function Style.LayoutWash(wash, owner, chamfer)
	local _, _, corner = Tokens.Texture(WASH)
	Widgets.LayoutSlice(wash, owner, chamfer or corner, 0)
end

local function Visible(f)
	local shown = f:IsVisible()
	return not Widgets.IsSecret(shown) and shown == true
end

local function DrawIfStale(f)
	if f.stale then
		f.stale = nil
		Widgets.Reanchor(f)
	end
end

function Style.Build(f, kind)
	f.kind = kind
	f:HookScript("OnShow", DrawIfStale)
	f.chrome = Widgets.Chrome(f, { shape = "tile", fill = "surface", shadow = kind == "party" })
	f.health = Widgets.UnitBar(f, { lowHealth = true, spark = false })
	f.power = Widgets.UnitBar(f, { loss = false, spark = false })
	f.portrait = f:CreateTexture(nil, "ARTWORK")
	f.portraitMask = f:CreateMaskTexture()
	f.portraitMask:SetTexture((Tokens.Texture("dot")))
	f.portraitMask:SetAllPoints(f.portrait)
	f.portrait:AddMaskTexture(f.portraitMask)
	f.ring = f:CreateTexture(nil, "OVERLAY")
	f.ring:SetTexture((Tokens.Texture("ringBevel")))
	f.text = CreateFrame("Frame", nil, f)
	f.text:SetAllPoints(f)
	f.text:SetFrameLevel(f:GetFrameLevel() + TEXT_LEVEL)
	f.badge = f.text:CreateTexture(nil, "ARTWORK")
	f.badge:SetTexture((Tokens.Texture("dot")))
	f.badgeRing = f.text:CreateTexture(nil, "ARTWORK", nil, 1)
	f.badgeRing:SetTexture((Tokens.Texture("ringBevel")))
	f.level = Widgets.FontString(f.text, "OVERLAY")
	f.roleText = Widgets.FontString(f.text, "OVERLAY")
	f.classLine = Widgets.Fitted(Widgets.FontString(f.text, "OVERLAY"))
	f.classLine:SetWordWrap(false)
	f.classLine:SetJustifyH("RIGHT")
	f.name = Widgets.Fitted(Widgets.FontString(f.text, "OVERLAY"), kind == "party")
	f.name:SetWordWrap(false)
	f.healthText = Widgets.FontString(f.text, "OVERLAY")
	f.healthText:SetWordWrap(false)
	f.target = CreateFrame("Frame", nil, f.text)
	f.target:SetAllPoints(f)
	f.targetRing = Style.Ring(f.target, "OVERLAY")
	f.target:SetAlpha(0)
	f.targetLines = RING_LINES
	return f
end

local function SetFont(text, path, size, outline, role)
	if Theme.FollowsKit(path) then path = Tokens.Font(role or "number") end
	local flags = outline == "NONE" and "" or outline
	if not Widgets.ApplyFont(text, path, size, flags) then
		local fallback = Tokens.Font("body")
		Widgets.ApplyFont(text, fallback, size, flags)
		LogOnce("font:" .. tostring(path), "the font " .. tostring(path) .. " did not load; group frames use the KstyleUI font")
	end
end
Style.SetFont = SetFont

local function Place(f, region, rect)
	region:ClearAllPoints()
	Widgets.Point(region, "TOPLEFT", f, "TOPLEFT", rect.left, -rect.top)
end

function Style.Pin(f, region, place, size, x, y)
	local inset = Widgets.Snap(f, Tokens.Size("gapTiny"))
	region:ClearAllPoints()
	if size then region:SetSize(size, size) end
	region:SetPoint(place, f.pinBox or f.health, place, (place:find("LEFT") and inset or place:find("RIGHT") and -inset or 0) + Widgets.Snap(f, x or 0),
		(place:find("TOP") and -inset or place:find("BOTTOM") and inset or 0) + Widgets.Snap(f, y or 0))
end

function Style.PinRoom(f)
	local parts = f.parts
	return parts.pinRoom or parts.health.height
end

function Style.PinSize(f, size)
	return Widgets.Snap(f, math.min(size, Style.PinRoom(f)))
end

function Style.EachShown(fn)
	local function Visit(f)
		if f.parts and f:IsVisible() then fn(f) end
	end
	ns.Unit.ForEach(Visit)
	ns.Preview.ForEachSample(Visit)
end

function Style.PinSizesVary(low, high)
	local vary = false
	Style.EachShown(function(f)
		vary = vary or Style.PinSize(f, low) ~= Style.PinSize(f, high)
	end)
	return vary
end

local pinsVary, lineFits, rulesPending = nil, nil, false
local function CheckLiveRules()
	rulesPending = false
	local pins = Settings.PIN_SIZES
	local vary, fits = Style.PinSizesVary(pins.min, pins.max), ns.Line.Fits()
	if vary ~= pinsVary or fits ~= lineFits then
		pinsVary, lineFits = vary, fits
		K.Callbacks.Fire("RowRulesChanged")
	end
end

function Style.LiveRulesMayChange()
	if rulesPending then return end
	rulesPending = true
	if C_Timer and C_Timer.After then C_Timer.After(0, CheckLiveRules) else CheckLiveRules() end
end

local function PlaceBar(f, bar, rect)
	bar.opts.width, bar.opts.height = Widgets.Snap(f, rect.width), Widgets.Snap(f, rect.height)
	Place(f, bar, rect)
	bar:Restyle()
end
Style.PlaceBar = PlaceBar

function Style.Accent()
	local accent = Settings.current.accent
	if accent.source == "custom" then
		local c = accent.color
		return c.r, c.g, c.b
	end
	return Theme.Accent()
end

function Style.MemberWidth(kind)
	if kind == "party" then
		return (ns.Headers.PartyFrameSize())
	end
	return Settings.current[kind].width
end

local function PortraitPlace(fits, k)
	if not fits then return nil end
	return k.roleRing and "ring" or "portrait"
end

function Style.PartyPortraitPlace()
	local k = Settings.current.party
	local width, height = ns.Headers.PartyFrameSize()
	return PortraitPlace(k.portrait == true and Geometry.PortraitFits(width, height), k)
end

local POWER_ROLES = { TANK = "tanks", HEALER = "healers", DAMAGER = "damagers" }
function Style.PowerShown(f)
	local power = Settings.current.power
	if not Settings.current[f.kind].power then
		return false
	elseif power.tanks and power.healers and power.damagers then
		return true
	end
	local role = f.sample and f.sample.role
	if not f.sample and f.unit and UnitGroupRolesAssigned then
		role = UnitGroupRolesAssigned(f.unit)
	end
	return (issecretvalue and issecretvalue(role)) or power[POWER_ROLES[role]] ~= false
end

function Style.Size(f)
	local k = Settings.current[f.kind]
	return f.width or Style.MemberWidth(f.kind), f.height or k.height
end

local function OnBar(outline)
	return outline == "NONE" and ON_BAR_OUTLINE or outline
end

local function LayoutTexts(f, k, parts)
	local name, healthText = f.name, f.healthText
	local cfg = Settings.current.text
	local inside = parts.nameInside
	local nameOutline = inside and OnBar(cfg.nameOutline) or cfg.nameOutline
	local namePath = cfg.nameFont
	local roleFont = Theme.RoleFont("names") ~= ""
	local follows = Theme.FollowsKit(namePath)
	f.nativeName = follows and not roleFont
	local kit = false
	if follows then
		namePath = (Tokens.Font("names"))
		for _, set in ipairs(Tokens.MediaList("fontSet")) do
			kit = kit or set.key == Theme.FontFace() and not roleFont
		end
		if kit and f.kind == "raid" and parts.name.width < WIDE_NAME_EM * Widgets.FontSize(name, Style.NameMin(k)) then
			namePath = Settings.COMPACT_NAME_FONT
			f.nativeName = false
		end
	end
	SetFont(name, namePath, k.nameSize, nameOutline)
	f.nameFit = {
		size = k.nameSize, min = Style.NameMin(k),
		path = namePath, kit = kit, native = f.nativeName,
		slack = K.Scale.Pixel(1) / Widgets.ScaleFactor(name) / 2,
		set = function(text, size, path)
			SetFont(text, path or namePath, size, nameOutline)
		end,
	}
	SetFont(healthText, cfg.healthFont, k.healthTextSize, inside and OnBar(cfg.healthOutline) or cfg.healthOutline)
	name:ClearAllPoints()
	healthText:ClearAllPoints()
	local showHealth = k.healthText ~= "NONE"
	healthText:SetShown(showHealth or f.status ~= nil)
	local spot = parts.healthText
	if not inside then
		local rect = parts.name
		local left, top = Widgets.Snap(f, rect.left), -Widgets.Snap(f, rect.top)
		name:SetJustifyH("LEFT")
		name:SetPoint("TOPLEFT", f, "TOPLEFT", left, top)
		healthText:SetWidth(0)
		return
	end
	local rect = parts.health
	local inset = Tokens.Size("gapTiny")
	local cx = Widgets.Snap(f, rect.left + rect.width / 2)
	local cy = -Widgets.Snap(f, spot.top)
	name:SetJustifyH("CENTER")
	f.nameWidth = math.max(1, Widgets.Snap(f, rect.width - 2 * inset))
	name:SetWidth(f.nameWidth)
	healthText:SetJustifyH("CENTER")
	if spot.width then
		healthText:SetWidth(math.max(1, Widgets.Snap(f, spot.width)))
	else
		healthText:SetWidth(0)
	end
	if showHealth then
		name:SetPoint("BOTTOM", f, "TOPLEFT", cx, cy)
		healthText:SetPoint("TOP", f, "TOPLEFT", Widgets.Snap(f, spot.center), cy)
	else
		name:SetPoint("CENTER", f, "TOPLEFT", cx, cy)
	end
end

local function LayoutRoleRing(f, rect)
	local size = Widgets.Snap(f, math.min(ROLE_RING, rect.width - 2 * PORTRAIT_INSET))
	local ring = f.ring
	ring:ClearAllPoints()
	ring:SetSize(size, size)
	ring:SetPoint("LEFT", f, "TOPLEFT", Widgets.Snap(f, rect.left + PORTRAIT_INSET), -Widgets.Snap(f, rect.top + rect.height / 2))
	f.roleText:ClearAllPoints()
	f.roleText:SetPoint("CENTER", ring, "CENTER", 0, 0)
	SetFont(f.roleText, Settings.current.text.healthFont, Tokens.Size("caption"), "NONE")
	f.roleText:SetTextColor(Tokens.Color("textEmphasis"))
	f.portrait:Hide()
	f.badge:Hide()
	f.badgeRing:Hide()
	f.level:Hide()
	f.ring:Show()
	f.roleText:Show()
	f.showPortrait = false
	f.showRoleRing = true
end

local function LayoutPortrait(f, parts, k)
	local rect = parts.portrait
	local place = PortraitPlace(rect ~= nil, k)
	f.showRoleRing = false
	f.roleText:Hide()
	if place == "ring" then
		LayoutRoleRing(f, rect)
		return
	end
	local shown = place == "portrait"
	f.portrait:SetShown(shown)
	f.ring:SetShown(shown)
	f.badge:SetShown(shown)
	f.badgeRing:SetShown(shown)
	f.level:SetShown(shown)
	f.showPortrait = shown
	if not shown then
		return
	end
	local inset = PORTRAIT_INSET
	local size = Widgets.Snap(f, rect.width - 2 * inset)
	f.portrait:ClearAllPoints()
	f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", Widgets.Snap(f, rect.left + inset), -Widgets.Snap(f, rect.top + inset))
	f.portrait:SetSize(size, size)
	local outset = Widgets.Snap(f, size * Widgets.RING_INSET / (1 - 2 * Widgets.RING_INSET))
	f.ring:ClearAllPoints()
	f.ring:SetPoint("TOPLEFT", f.portrait, "TOPLEFT", -outset, outset)
	f.ring:SetPoint("BOTTOMRIGHT", f.portrait, "BOTTOMRIGHT", outset, -outset)
	local badge = Widgets.Snap(f, rect.width * LEVEL_SHARE)
	f.badge:ClearAllPoints()
	f.badge:SetSize(badge, badge)
	f.badge:SetPoint("BOTTOMLEFT", f.portrait, "BOTTOMLEFT", 0, 0)
	f.badge:SetVertexColor(Tokens.Color(BADGE))
	local badgeOutset = Widgets.Snap(f, badge * Widgets.RING_INSET / (1 - 2 * Widgets.RING_INSET))
	f.badgeRing:ClearAllPoints()
	f.badgeRing:SetPoint("TOPLEFT", f.badge, "TOPLEFT", -badgeOutset, badgeOutset)
	f.badgeRing:SetPoint("BOTTOMRIGHT", f.badge, "BOTTOMRIGHT", badgeOutset, -badgeOutset)
	f.level:ClearAllPoints()
	f.level:SetPoint("CENTER", f.badge, "CENTER", 0, 0)
	SetFont(f.level, Settings.current.text.healthFont, Tokens.Size("caption"), "NONE")
	f.level:SetTextColor(Tokens.Color("textEmphasis"))
end

local function health_orientation(cfg)
	return cfg.health.orientation ~= "VERTICAL"
end

function Style.Reserve(f, k, size, lanes)
	local samples = RESERVE[lanes and "raid" or f.kind][k.healthText]
	local Names = ns.Names
	if not samples or not Names then
		return nil
	end
	local widest = 0
	for _, sample in ipairs(samples) do
		widest = math.max(widest, Names.Width(f.healthText, sample, size or k.healthTextSize))
	end
	return Widgets.Snap(f, math.ceil(widest))
end

local function ApplyName(f)
	local Names = ns.Names
	if Names then
		Names.Apply(f)
	end
end

function Style.StatusWidth(f, size)
	local Names, Unit = ns.Names, ns.Unit
	local text = f.status and Unit and Unit.STATUS_TEXT and Unit.STATUS_TEXT[f.status]
	if not text or not Names then
		return nil
	end
	return Widgets.Snap(f, math.ceil(Names.Width(f.healthText, text, size)))
end

function Style.InRow(f)
	return f.status ~= nil and Settings.current.status.place == "AUTO"
end

function Style.StatusSize(f, size)
	local own = Settings.current.status.size
	return f.status and own > 0 and own or size
end

local function RowTextSize(f, cfg, k)
	local health = k.healthText ~= "NONE" and k.healthTextSize or 0
	local status = cfg.status.place == "AUTO" and (cfg.status.size > 0 and cfg.status.size or k.healthTextSize) or 0
	local size = math.max(health, status)
	return size > 0 and math.max(size, Widgets.FontSize(f.healthText, size)) or nil
end

local function PlaceOverlay(f, k, parts)
	local cfg = Settings.current.text
	local name, healthText = f.name, f.healthText
	local rect, spot = parts.name, parts.healthText
	local status = Style.InRow(f)
	local shown = k.healthText ~= "NONE"
	local size, lane = Style.StatusSize(f, k.healthTextSize), spot.right - spot.left
	f.classLine:Hide()
	local onBar = status and lane <= 0
	local outline = onBar and cfg.healthOutline == "NONE" and ON_FILL_OUTLINE or cfg.healthOutline
	SetFont(healthText, cfg.healthFont, size, outline)
	local reserve = not status and Style.Reserve(f, k, nil, true)
	while reserve and reserve > lane and size > NAME_FLOOR do
		size = size - 1
		SetFont(healthText, cfg.healthFont, size, outline)
		reserve = Style.Reserve(f, k, size, true)
	end
	healthText:SetShown(shown or status)
	healthText:ClearAllPoints()
	local overflow = 0
	if onBar then
		healthText:SetJustifyH("CENTER")
		healthText:SetWidth(0)
		healthText:SetPoint("CENTER", f, "TOPLEFT", Widgets.Snap(f, spot.center), -Widgets.Snap(f, spot.middle))
	else
		local width = status and Style.StatusWidth(f, size) or math.max(lane, reserve or 0)
		healthText:SetJustifyH(spot.justify)
		healthText:SetWidth(Settings.current.readable.text and 0 or math.max(1, Widgets.Snap(f, width)))
		healthText:SetPoint("TOPRIGHT", f.health, "TOPRIGHT", 0, Widgets.Snap(f, parts.health.top) - Widgets.Snap(f, spot.top))
		if status then
			local free = spot.left - (rect.left + rect.width)
			overflow = math.max(0, Widgets.Snap(f, width) - Widgets.Snap(f, lane + free))
		end
	end
	local nudge = Settings.current.names
	name:ClearAllPoints()
	name:SetJustifyH("LEFT")
	name:SetPoint("TOPLEFT", f, "TOPLEFT", Widgets.Snap(f, rect.left + nudge.x), -Widgets.Snap(f, rect.top - nudge.y))
	f.nameWidth = math.max(1, Widgets.Snap(f, rect.width) - overflow)
	name:SetWidth(f.nameWidth)
	ApplyName(f)
end

local function PlaceRow(f)
	local parts = f.parts
	f.nameFloor = false
	if not parts then
		return
	end
	if parts.overlay then
		PlaceOverlay(f, Settings.current[f.kind], parts)
		return
	end
	if parts.nameInside then
		local k, cfg = Settings.current[f.kind], Settings.current.text
		SetFont(f.healthText, cfg.healthFont, Style.StatusSize(f, k.healthTextSize), OnBar(cfg.healthOutline))
		f.healthText:SetShown(k.healthText ~= "NONE" or f.status ~= nil)
		ApplyName(f)
		return
	end
	local k = Settings.current[f.kind]
	local spot, rect = parts.healthText, parts.name
	local right = f.marked and spot.markedRight or spot.right
	local nudge = Settings.current.names
	local nx, ny = Widgets.Snap(f, nudge.x), Widgets.Snap(f, nudge.y)
	local left, top = Widgets.Snap(f, rect.left), -Widgets.Snap(f, rect.top)
	local gap = Widgets.Snap(f, Tokens.Size("gapSmall"))
	local shown = k.healthText ~= "NONE"
	local status = Style.InRow(f)
	local onBar = shown and not status and k.healthTextPlace == "BAR" and not parts.line
	local inRow = status or (shown and not onBar)
	local name, healthText, classLine = f.name, f.healthText, f.classLine
	local cfg, size = Settings.current.text, Style.StatusSize(f, k.healthTextSize)
	SetFont(healthText, cfg.healthFont, size, inRow and cfg.healthOutline or OnBar(cfg.healthOutline))
	healthText:SetShown(shown or status)
	healthText:ClearAllPoints()
	local reserve = (inRow or onBar) and Style.Reserve(f, k)
	if status then
		reserve = math.max(reserve or 0, Style.StatusWidth(f, size) or 0)
	end
	healthText:SetWidth(Settings.current.readable.text and 0 or reserve or 0)
	local bar = parts.health
	local cy = -Widgets.Snap(f, bar.top + bar.height / 2)
	if inRow then
		healthText:SetJustifyH("RIGHT")
		healthText:SetPoint("TOPRIGHT", f, "TOPLEFT", Widgets.Snap(f, right), top)
	else
		healthText:SetJustifyH("CENTER")
		healthText:SetPoint("CENTER", f, "TOPLEFT", Widgets.Snap(f, bar.left + bar.width / 2), cy)
		reserve = nil
	end
	local captioned = k.classLine == true and not status
	classLine:SetShown(captioned)
	if captioned then
		classLine:ClearAllPoints()
		if inRow then
			classLine:SetPoint("TOPRIGHT", healthText, "TOPLEFT", -gap, 0)
		else
			classLine:SetPoint("TOPRIGHT", f, "TOPLEFT", Widgets.Snap(f, right), top)
		end
	end
	name:ClearAllPoints()
	name:SetPoint("TOPLEFT", f, "TOPLEFT", left + nx, top + ny)
	f.nameWidth = nil
	if captioned then
		name:SetWidth(0)
		name:SetPoint("RIGHT", classLine, "LEFT", -gap + nx, ny)
		f.nameFloor = inRow and not reserve
		local captionWidth = ns.Names and ns.Names.Width(classLine, f.classCaption or "", Tokens.Size("caption"))
		if captionWidth and (not inRow or reserve) then
			f.nameWidth = math.max(1, Widgets.Snap(f, right) - left - captionWidth - gap - (reserve and reserve + gap or 0))
		end
	elseif inRow and not reserve then
		name:SetWidth(0)
		name:SetPoint("RIGHT", healthText, "LEFT", -gap + nx, ny)
	else
		f.nameWidth = math.max(1, Widgets.Snap(f, right - rect.left - (reserve and reserve + gap or 0)))
		name:SetWidth(f.nameWidth)
	end
	if parts.tidyLanes then
		f.nameWidth = math.max(1, math.min(f.nameWidth or rect.width, Widgets.Snap(f, rect.width)))
		name:SetWidth(f.nameWidth)
	end
	ApplyName(f)
end

function Style.PinStatus(f)
	local status, parts = Settings.current.status, f.parts
	if parts and f.status and status.place ~= "AUTO" then
		local text = Settings.current.text
		SetFont(f.healthText, text.healthFont, Style.StatusSize(f, Settings.current[f.kind].healthTextSize), OnBar(text.healthOutline))
		f.healthText:SetWidth(0)
		f.healthText:SetJustifyH("CENTER")
		Style.Pin(f, f.healthText, status.place, nil, status.x, status.y)
		f.healthText:Show()
		f.statusPinned = true
	elseif f.statusPinned then
		f.statusPinned = nil
		if parts and parts.nameInside then
			LayoutTexts(f, Settings.current[f.kind], parts)
			ApplyName(f)
		end
	end
end

function Style.PlaceRowEnd(f)
	PlaceRow(f)
	local align = Settings.current.names.align
	if f.parts and not f.parts.nameInside and align ~= "AUTO" then
		f.name:SetJustifyH(align)
	end
	Style.PinStatus(f)
end

function Style.SetMarked(f, marked)
	marked = marked and true or false
	if f.marked ~= marked then
		f.marked = marked
		Style.PlaceRowEnd(f)
	end
end

local function ExtraTexts(f, k)
	for i = 1, 2 do
		local key = "extra" .. i
		f[key] = Widgets.PlaceText(f[key], k[key], TextParent(f, key), f, f.width)
	end
end

function Style.Scaled(f, size)
	local own = f.extra and Settings.current[f.extra]
	if not (own and own.icons and f.height) then return size end
	return math.max(1, math.floor(size * f.height / Settings.current.raid.height + 0.5))
end

function Style.HealsOutside(f, k, size, w, h)
	local cfg, spacing, gap = Settings.current, Widgets.Snap(f, k.auraSpacing), Tokens.Size("gapSmall")
	local room, right = ns.Auras.TimerRoom(f, size), k.buffAnchor == "RIGHT"
	if not Geometry.IsVertical(k.growth) then
		local width = math.min(Geometry.Line(k.buffCount, size, spacing), w)
		return { left = right and w - width or 0, top = -gap - room - size, width = width, height = size, side = right and "RIGHT" or "LEFT", outside = true }
	end
	size = math.max(1, math.min(size, h - room))
	local width, lane = Geometry.Line(k.buffCount, size, spacing), Geometry.AuraLane(k)
	local inner = k.auraPosition == "OUTSIDE_LEFT" and lane or 0
	local x = right and w + lane - inner + gap or -inner - gap - width
	if right and cfg.pets.enabled and cfg.pets.beside then
		x = math.max(x, ns.Extras.PetSpot(f, k) + ns.Extras.PetSize() + gap)
	elseif right and cfg.targets.enabled then
		x = math.max(x, ns.Targets.Spot(f, k) + cfg.targets.x + cfg.targets.width + gap)
	end
	return { left = x, top = Widgets.Snap(f, (h - size - room) / 2), width = width, height = size, side = right and "LEFT" or "RIGHT", outside = true }
end

local pass = 0

function Style.BeginPass()
	pass = pass + 1
end

function Style.ApplyIfMissed(f)
	if f.stylePass ~= pass then
		Style.Apply(f)
	end
end

function Style.Apply(f, width, height)
	f.stylePass = pass
	Style.LiveRulesMayChange()
	local cfg = Settings.current
	local k = cfg[f.kind]
	width = width or f.width or Widgets.Snap(f, Style.MemberWidth(f.kind))
	height = height or f.height or Widgets.Snap(f, k.height)
	f.width, f.height = width, height
	local overlay = k.textLayout == "ABOVE" and (f.kind == "raid" or not k.portrait)
	local reserve = 0
	if (overlay or K.HudStyle.Current() == "medallions" and cfg.layout.tidyLanes) and k.healthText ~= "NONE" then
		SetFont(f.healthText, cfg.text.healthFont, k.healthTextSize, cfg.text.healthOutline)
		reserve = Style.Reserve(f, k, nil, true) or 0
	end
	local place, outside = Geometry.AuraPlace(k, f.kind == "party" and Geometry.AuraLane(k) or 0)
	local aura = cfg.auras.enabled and not outside and {
		position = place, count = math.max(1, math.min(k.auraCount, k.auraColumns * k.auraRows)), columns = k.auraColumns, rows = k.auraRows,
		size = Widgets.Snap(f, Style.Scaled(f, k.auraSize)), spacing = Widgets.Snap(f, k.auraSpacing),
	} or nil
	local healRow = cfg.buffs.enabled and k.buffCount > 0 and Widgets.Snap(f, Style.Scaled(f, k.buffSize)) or nil
	local healOut = f.kind == "party" and k.buffAnchor ~= "FRAME" and healRow
	if healOut then healRow = nil end
	local nameMin = Style.NameMin(k)
	f.powerShown = Style.PowerShown(f)
	local parts = Geometry.Button(width, height, {
		portrait = f.kind == "party" and k.portrait,
		power = f.powerShown or (k.power and cfg.power.keepRoom),
		powerHeight = k.powerHeight,
		nameAbove = k.textLayout == "ABOVE",
		nameHeight = k.nameSize + NAME_LINE_EXTRA,
		nameLine = cfg.names.height > 0 and math.max(cfg.names.height, k.nameSize) or nil,
		iconSize = k.iconSize,
		role = cfg.icons.role,
		roleShapes = cfg.icons.roleShapes,
		leader = cfg.icons.leader,
		marker = cfg.icons.marker,
		pill = f.kind == "party" and health_orientation(cfg) and PILL_HEIGHT or nil,
		pillRise = PILL_RISE,
		roleRing = f.kind == "party" and k.roleRing,
		aura = aura,
		healRow = healRow,
		healCount = k.buffCount,
		healSpacing = Widgets.Snap(f, k.auraSpacing),
		overlay = overlay,
		indent = f.kind == "party",
		pip = PIP[f.kind],
		reserve = reserve,
		boss = overlay and cfg.auras.enabled and BOSS_SLOT or nil,
		laneSize = overlay and math.max(Geometry.LEGIBLE, Widgets.Snap(f, Style.Scaled(f, k.auraSize))) or nil,
		nameMin = nameMin,
		healthLine = k.healthTextSize + NAME_LINE_EXTRA,
		rowSize = RowTextSize(f, cfg, k),
		pixel = K.Scale.Pixel(1) / Widgets.ScaleFactor(f),
	})
	if cfg.names.bottom then Geometry.NamesBelow(parts, height) end
	if healOut then parts.healRow = Style.HealsOutside(f, k, healOut, width, height) end
	local bar, powerRect = parts.health, parts.power
	local behind = cfg.power.behind and powerRect ~= nil and not parts.line
	if behind then
		parts.health = { left = bar.left, top = bar.top, width = bar.width, height = powerRect.top + powerRect.height - bar.top }
	end
	if not f.powerShown then parts.power = nil end
	f.parts = parts
	local health = cfg.health
	f.health:SetBarTexture(health.texture)
	f.health:SetOrientation(health.orientation)
	PlaceBar(f, f.health, parts.health)
	f.showPower = parts.power ~= nil
	f.power:SetShown(f.showPower)
	if parts.power then
		f.power:SetBarTexture(health.texture)
		PlaceBar(f, f.power, parts.power)
	end
	f.behind = behind and f.showPower
	if f.behind or f.powerLevel then
		f.powerLevel = f.powerLevel or f.power:GetFrameLevel()
		f.power:SetFrameLevel(f.behind and f.health:GetFrameLevel() + 2 or f.powerLevel)
		if not f.behind then f.powerLevel = nil end
	end
	LayoutPortrait(f, parts, k)
	LayoutTexts(f, k, parts)
	local classLine = f.classLine
	classLine:ClearAllPoints()
	local captioned = k.classLine == true and not parts.nameInside and not parts.overlay
	classLine:SetShown(captioned)
	if captioned then
		SetFont(classLine, cfg.text.healthFont, Tokens.Size("caption"), cfg.text.healthOutline, "body")
		classLine:SetTextColor(Tokens.Color(CLASS_LINE_COLOR))
		classLine:SetHeight(Widgets.Snap(f, parts.name.height))
	end
	Style.PlaceRowEnd(f)
	Widgets.Halo(f.name, cfg.readable.text and (f.kind == "party" or parts.tile ~= nil))
	ExtraTexts(f, k)
	if f.extra1 or f.extra2 then ns.Unit.Listen(f) end
	Style.LayoutRing(f.targetRing, f.target, f.chrome:Chamfer())
	if f.targetLines ~= cfg.accent.targetLines then
		f.targetLines = cfg.accent.targetLines
		for i, line in ipairs(f.targetRing) do Widgets.ShowSlice(line, i <= f.targetLines) end
	end
	local hoverLine = cfg.accent.hover and cfg.accent.hoverLines == 2
	if hoverLine and not f.hoverLine then
		f.hoverLine = Widgets.NineSlice(f.text, "lumenOutline", "OVERLAY", 0)
	end
	if f.hoverLine then
		Widgets.LayoutSlice(f.hoverLine, f.text, f.chrome:Chamfer(), -Widgets.Border(f.text))
		Widgets.ShowSlice(f.hoverLine, hoverLine)
	end
	f.tileless = parts.overlay == true or f.showRoleRing
	if not f.chromeHooked then
		f.chromeHooked = true
		local restyle = f.chrome.Restyle
		f.chrome.Restyle = function(chrome)
			restyle(chrome)
			chrome:SetShown(not f.tileless)
		end
	end
	f.chrome:SetShadow(f.kind == "party" and not f.tileless)
	f.chrome:Restyle()
	local text = cfg.text
	local above = text.above and ((text.aboveName and "n" or "") .. (text.aboveHealth and "h" or "") .. (text.aboveExtra and "e" or ""))
	if (f.textAbove or false) ~= above then
		f.textAbove = above
		if not f.textTop then
			f.textTop = CreateFrame("Frame", nil, f)
			f.textTop:SetAllPoints(f)
			f.textTop:SetFrameLevel(f:GetFrameLevel() + TEXT_OVER_ICONS)
		end
		for key in pairs(ABOVE_ICONS) do
			if f[key] then f[key]:SetParent(TextParent(f, key)) end
		end
	end
	for i = 1, #Style.appliers do
		Style.appliers[i](f, parts, k)
	end
	Style.Paint(f)
	f.stale = not Visible(f) or nil
end

Style.appliers = {}
Style.painters = {}

Style.appliers[1] = function(f, parts)
	local cfg = Settings.current.names
	local on = cfg.divider and not parts.nameInside and not parts.line and not (parts.tile and ns.Medallions and ns.Medallions.Active())
	if not on then
		if f.nameDivider then f.nameDivider:Hide() end
		return
	end
	local line = f.nameDivider or f.text:CreateTexture(nil, "ARTWORK")
	f.nameDivider = line
	local bar, low = parts.health, parts.power or parts.health
	local y = parts.below and low.top + low.height or bar.top
	line:ClearAllPoints()
	line:SetPoint(parts.below and "TOPLEFT" or "BOTTOMLEFT", f, "TOPLEFT", Widgets.Snap(f, bar.left), -Widgets.Snap(f, y))
	line:SetSize(Widgets.Snap(f, bar.width), Widgets.Border(f))
	if cfg.dividerAccent then
		line:SetColorTexture(Style.Accent())
	else
		line:SetColorTexture(Widgets.Rgba(Widgets.Medallions() and "steel" or "capsGold", 0.5))
	end
	line:Show()
end

local function PaintEdge(f, r, g, b)
	if not r then
		r, g, b = Style.Accent()
	end
	local er, eg, eb, ea = Tokens.Color("edgeInner")
	local threat = f.threatEdge
	if threat then
		er, eg, eb, ea = threat[1], threat[2], threat[3], 1
	end
	f.chrome:SetEdgeRGBA(Widgets.Mix(er, eg, eb, ea or 1, r, g, b, HOVER_ALPHA, f.hoverT or 0))
	local line = f.hoverLine
	for i = 1, line and #line or 0 do
		line[i]:SetVertexColor(r, g, b, HOVER_ALPHA * (f.hoverT or 0))
	end
end
Style.PaintEdge = PaintEdge

local function SetHoverT(f, t)
	f.hoverT = t
	PaintEdge(f)
end

function Style.Paint(f)
	if not Settings.current.accent.hover and (f.hovered or (f.hoverT or 0) > 0) then
		f.hovered = false
		K.Motion.Tween(f, SetHoverT, 0, 0, 0)
	end
	local r, g, b = Style.Accent()
	Style.ColorRing(f.targetRing, r, g, b, 1)
	f.badgeRing:SetVertexColor(r, g, b, 1)
	PaintEdge(f, r, g, b)
	f.healthText:SetTextColor(Tokens.Color("textEmphasis"))
	local text = Settings.current.text
	if text.nameColorSource == "custom" then
		local c = text.nameColor
		f.name:SetTextColor(c.r, c.g, c.b)
	elseif text.nameColorSource == "text" then
		f.name:SetTextColor(Tokens.Color("textEmphasis"))
	end
end

function Style.SetHovered(f, hovered)
	hovered = hovered and Settings.current.accent.hover and true or false
	if not (hovered or f.hovered or (f.hoverT or 0) > 0) then
		return
	end
	f.hovered = hovered
	K.Motion.Tween(f, SetHoverT, f.hoverT or 0, f.hovered and 1 or 0, Tokens.Duration("hover"), Tokens.Easing("hover"))
end
