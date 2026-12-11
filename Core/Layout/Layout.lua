-- Layout.lua: the Layout registry: each element's per-profile position, size, scale, strata, shown rule and opacity, applied in whole pixels, the owner-off state (Park) that takes an element out of its rule, and Layout Mode sessions with undo.
local addonName, ns = ...

local Layout = ns.Layout
local G, Rules, History, Watch = Layout.Geometry, Layout.Rules, Layout.History, Layout.Watch
local Scale, Store, Combat, Motion, Tokens, L = ns.Scale, ns.Store, ns.Combat, ns.Motion, ns.Tokens, ns.L

local abs, max, min, format = math.abs, math.max, math.min, string.format

local SECTION = "Layout"
local MAX_KEY = 64
local MAX_OFFSET = 8192
local MAX_SIZE = 8192
local DEFAULT_MIN_SIZE = 8
local DEFAULT_MAX_SIZE = 4096
local DEFAULT_SIZE = 100
local SCALE_MIN, SCALE_MAX, SCALE_STEP = 0.5, 2, 0.05
local HISTORY_LIMIT = 100
local GRID_MIN, GRID_MAX, GRID_STEP = 4, 64, 4
local SNAP_MIN, SNAP_MAX, SNAP_STEP = 2, 24, 1
local DEFAULT_STRATA = "MEDIUM"
local FALLBACK_ROOT_W, FALLBACK_ROOT_H = 1920, 1080

Layout.SCALE_MIN, Layout.SCALE_MAX, Layout.SCALE_STEP = SCALE_MIN, SCALE_MAX, SCALE_STEP

local FIELDS = { "anchor", "x", "y", "width", "height", "scale", "shown", "alphaCombat", "alphaIdle", "strata", "attachTo", "side", "offset", "matchWidth", "matchHeight", "extraWidth", "extraHeight" }
local IS_FIELD = {}
for _, field in ipairs(FIELDS) do
	IS_FIELD[field] = true
end
IS_FIELD.link = true
Layout.FIELDS = FIELDS

local STYLED = { anchor = true, x = true, y = true, scale = true, width = false, height = false }
local PLACED = { "anchor", "x", "y" }
local STYLED_OPT = { scale = "scalable", width = "resizable", height = "resizable" }

local STRATA = { BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true }

Layout.SHOWN_OPTIONS = {
	{ value = "always", label = L["Always"] },
	{ value = "combat", label = L["In combat only"] },
	{ value = "noCombat", label = L["Out of combat only"] },
	{ value = "party", label = L["In a party only"] },
	{ value = "raid", label = L["In a raid only"] },
	{ value = "solo", label = L["When solo only"] },
	{ value = "noParty", label = L["Not in a party"] },
	{ value = "noRaid", label = L["Not in a raid"] },
	{ value = "noSolo", label = L["In a group only"] },
	{ value = "target", label = L["With a target"] },
	{ value = "combatTarget", label = L["In combat or with a target"] },
	{ value = "mounted", label = L["When mounted only"] },
	{ value = "noMounted", label = L["Not while mounted"] },
	{ value = "mouseover", label = L["On mouseover"] },
	{ value = "never", label = L["Never"] },
}
Layout.STRATA_OPTIONS = {
	{ value = "BACKGROUND", label = L["Background"] },
	{ value = "LOW", label = L["Low"] },
	{ value = "MEDIUM", label = L["Medium"] },
	{ value = "HIGH", label = L["High"] },
}
Layout.ANCHOR_OPTIONS = {
	{ value = "TOPLEFT", label = L["Top left"] },
	{ value = "TOP", label = L["Top"] },
	{ value = "TOPRIGHT", label = L["Top right"] },
	{ value = "LEFT", label = L["Left"] },
	{ value = "CENTER", label = L["Centre"] },
	{ value = "RIGHT", label = L["Right"] },
	{ value = "BOTTOMLEFT", label = L["Bottom left"] },
	{ value = "BOTTOM", label = L["Bottom"] },
	{ value = "BOTTOMRIGHT", label = L["Bottom right"] },
}


Layout.defaults = {
	grid = false,
	gridSize = 16,
	gridAlpha = 0.07,
	nudgeStep = 10,
	overlap = "alt",
	snap = true,
	showCoordinates = false,
	snapDistance = 8,
	calm = true,
	preset = "DPS",
	canvas = Scale.DEFAULT_CANVAS,
	arrangement = Scale.DEFAULT_ARRANGEMENT,
}

function Layout.Schema()
	Layout.schema = {
		{ type = "header", label = L["Layout Mode"] },
		{
			type = "toggle", key = "grid", label = L["Show the grid"],
			help = L["Draws a grid in Layout Mode, and elements snap to its lines."],
		},
		{
			type = "slider", key = "gridSize", label = L["Grid spacing"],
			help = L["The distance between grid lines, in interface units."],
			min = GRID_MIN, max = GRID_MAX, step = GRID_STEP,
		},
		{
			type = "toggle", key = "snap", label = L["Snap while dragging"],
			help = L["Snaps to other elements, the screen edges and the centre as you drag."],
		},
		{ type = "slider", key = "gridAlpha", label = L["Grid brightness"], min = 0, max = 0.5, step = 0.01,
			help = L["Dims or brightens grid lines; zero hides them. The centre guides stay visible."] },
		{ type = "slider", key = "nudgeStep", label = L["Shift nudge distance"], min = 1, max = 100, step = 1,
			help = L["Physical pixels moved by Shift and an arrow key; plain arrows still move one pixel."] },
		{ type = "dropdown", key = "overlap", label = L["Overlap cycling"],
			help = L["Choose how scrolling selects stacked movers; other scrolling scales the element."], options = {
			{ value = "off", label = L["Off"] }, { value = "scroll", label = L["Scroll"] },
			{ value = "shift", label = L["Shift + scroll"] }, { value = "ctrl", label = L["Ctrl + scroll"] },
			{ value = "alt", label = L["Alt + scroll"] },
		} },
		{
			type = "slider", key = "snapDistance", label = L["Snap distance"],
			help = L["How close an edge comes, in interface units, before it snaps."],
			min = SNAP_MIN, max = SNAP_MAX, step = SNAP_STEP,
		},
		{
			type = "toggle", key = "showCoordinates", label = L["Show coordinates on every plate"],
			help = L["Keeps position and size details visible on every Layout Mode plate."],
		},
		{ type = "header", label = L["Screen"] },
		{
			type = "dropdown", key = "canvas", label = L["HUD width"],
			help = L["On wider screens the HUD stays in a centred band this wide; the world still fills the screen."],
			options = {
				{ value = "21:9", label = L["21:9 (default)"] },
				{ value = "16:9", label = L["16:9"] },
				{ value = "full", label = L["Full width"] },
			},
		},
		{
			type = "dropdown", key = "arrangement", label = L["Ultrawide arrangement"],
			help = L["Wider screens: Centred keeps all in the HUD width; Spread moves the side columns to the edges."],
			options = {
				{ value = "centred", label = L["Centred (default)"] },
				{ value = "spread", label = L["Spread"] },
			},
		},
		{ type = "header", label = L["Combat"] },
		{
			type = "toggle", key = "calm", label = L["Calm the rails in combat"],
			help = L["In combat, chat, the map, the menus and the XP line fade until you point at them."],
		},
	}
	return Layout.schema
end

Store.RegisterDefaults(SECTION, Layout.defaults)
ns.Options.Register(SECTION, Layout.Schema)

local IsSecret = ns.IsSecret

local function IsFinite(v)
	return not IsSecret(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

local SETTING_VALID = {
	grid = function(v) return type(v) == "boolean" end,
	snap = function(v) return type(v) == "boolean" end,
	showCoordinates = function(v) return type(v) == "boolean" end,
	gridSize = function(v) return IsFinite(v) and v >= GRID_MIN and v <= GRID_MAX end,
	gridAlpha = function(v) return IsFinite(v) and v >= 0 and v <= 0.5 end,
	nudgeStep = function(v) return IsFinite(v) and v >= 1 and v <= 100 end,
	overlap = function(v) return not IsSecret(v) and (v == "off" or v == "scroll" or v == "shift" or v == "ctrl" or v == "alt") end,
	snapDistance = function(v) return IsFinite(v) and v >= SNAP_MIN and v <= SNAP_MAX end,
	calm = function(v) return type(v) == "boolean" end,
	canvas = function(v) return Scale.CANVAS[v] ~= nil end,
	arrangement = function(v) return Scale.ARRANGEMENT[v] == true end,
	preset = function(v)
		local setup = ns.Setup
		return type(v) == "string" and setup ~= nil and setup.Layouts ~= nil and setup.Layouts.Get(v) ~= nil
	end,
}

function Layout.Setting(key)
	local valid = SETTING_VALID[key]
	if not valid then
		error("KstyleUI.Layout.Setting: unknown setting " .. tostring(key), 2)
	end
	if Store.IsLoaded() then
		local value = Store.Module(SECTION)[key]
		if valid(value) then
			return value
		end
	end
	return Layout.defaults[key]
end

local Log, LogOnce = ns.Logger(SECTION)
local Copy, Same = ns.Options.Copy, ns.Options.Equal

local function Clamp(v, low, high)
	return min(max(v, low), high)
end

local function IsProtectedFrame(frame)
	if type(frame.IsProtected) ~= "function" then
		return false
	end
	local protected = frame:IsProtected()
	if IsSecret(protected) then
		return true
	end
	return protected == true
end

local function MayMove(frame)
	return not InCombatLockdown() or not IsProtectedFrame(frame)
end

local function FrameSize(frame)
	local w, h = frame:GetWidth(), frame:GetHeight()
	if not IsFinite(w) or w < 0 then
		w = 0
	end
	if not IsFinite(h) or h < 0 then
		h = 0
	end
	return w, h
end

local function Factor(frame)
	return ns.Widgets.ScaleFactor(frame)
end

local function Positive(a, b, c, d)
	return IsFinite(a) and IsFinite(b) and IsFinite(c) and IsFinite(d) and a > 0 and b > 0 and c > 0 and d > 0
end

function Layout.RootSize()
	local root = Scale.Root()
	local w, h = root:GetWidth(), root:GetHeight()
	if IsFinite(w) and IsFinite(h) and w > 0 and h > 0 then
		return w, h
	end
	local pw, ph = UIParent:GetWidth(), UIParent:GetHeight()
	local ps, rs = UIParent:GetEffectiveScale(), root:GetEffectiveScale()
	if Positive(pw, ph, ps, rs) then
		return pw * ps / rs, ph * ps / rs
	end
	return FALLBACK_ROOT_W, FALLBACK_ROOT_H
end

local function ModuleRunning(el)
	local module = el.module
	if module == nil or ns.Features.modules[module] == nil then
		return true
	end
	return ns.Modules.IsRunning(module)
end

local function IsLive(el)
	return el.live ~= false and ModuleRunning(el)
end

local function ModuleOff(el)
	local module = el.module
	return module ~= nil and ns.Modules.IsRegistered(module) and not ns.Modules.IsRunning(module)
end

local function DrawnFactor(el)
	local frame, scale = el.frame, el.settings.scale
	local f = Factor(frame)
	if ModuleOff(el) and el.opts.scalable and IsFinite(scale) and scale > 0 then
		local own = frame:GetScale()
		if IsFinite(own) and own > 0 then
			return f * scale / own
		end
	end
	return f
end

local elements, order = {}, {}
local links = {}
local presetLinked = {}
local RefreshLinks
local byFrame = setmetatable({}, { __mode = "k" })
local showHooked = setmetatable({}, { __mode = "k" })
local state = { active = false }
local history = History.New(HISTORY_LIMIT)
local snapshot
local RESET = {}

local function Mode(name, ...)
	local mode = Layout.Mode
	if mode and type(mode[name]) == "function" then
		ns.Call(mode[name], ...)
	end
end

local function AspectFit(el, width)
	local a, limits = el.aspect, el.limits
	local low = max(limits.minWidth, limits.minHeight * a)
	local high = max(low, min(limits.maxWidth, limits.maxHeight * a))
	local w = Clamp(width, low, high)
	return w, w / a
end

local function CheckOffset(_, v, clamp)
	if not IsFinite(v) then
		return nil, L["a number"]
	end
	if abs(v) > MAX_OFFSET then
		if not clamp then
			return nil, L["a number"]
		end
		v = v > 0 and MAX_OFFSET or -MAX_OFFSET
	end
	return v
end

local function CheckSize(low, high)
	return function(el, v, clamp)
		if not el.opts.resizable then
			return nil, L["a size this element allows; it cannot be resized"]
		end
		if not IsFinite(v) or v <= 0 or (not clamp and v > MAX_SIZE) then
			return nil, L["a size above 0"]
		end
		return Clamp(v, el.limits[low], el.limits[high])
	end
end

local function CheckAlpha(_, v)
	if IsFinite(v) and v >= 0 and v <= 1 then
		return v
	end
	return nil, L["a number from 0 to 1"]
end

local SIDES = {
	above = { "above", 0.5 }, aboveLeft = { "above", 0 }, aboveRight = { "above", 1 }, below = { "below", 0.5 }, belowLeft = { "below", 0 }, belowRight = { "below", 1 },
	left = { "left", 0.5 }, leftBottom = { "left", 0 }, leftTop = { "left", 1 }, right = { "right", 0.5 }, rightBottom = { "right", 0 }, rightTop = { "right", 1 },
}

local CHECK = {
	matchHeight = function(el, v)
		if not IsSecret(v) and type(v) == "boolean" and (not v or el.opts.resizable) then return v end
		return nil, L["a resizable element"]
	end,
	attachTo = function(el, v)
		if not IsSecret(v) and type(v) == "string" and #v <= MAX_KEY and Layout.CanAttach(el.key, v) then return v end
		return nil, L["an element without a circular link"]
	end,
	side = function(_, v)
		if not IsSecret(v) and SIDES[v] then return v end
		return nil, L["above, below, left or right"]
	end,
	offset = CheckOffset,
	extraWidth = CheckOffset,
	extraHeight = CheckOffset,
	matchWidth = function(el, v)
		if not IsSecret(v) and type(v) == "boolean" and (not v or el.opts.resizable) then return v end
		return nil, L["a resizable element"]
	end,
	link = function(el, v)
		if IsSecret(v) or type(v) ~= "table" then return nil, L["a table"] end
		local out = {}
		for field, value in pairs(v) do
			local ok
			if field == "point" or field == "target" then ok = G.IsAnchor(value)
			elseif field == "x" or field == "y" then ok = IsFinite(value) and abs(value) <= MAX_OFFSET
			elseif field == "width" or field == "height" or field == "snap" then ok = not IsSecret(value) and type(value) == "string" and #value <= MAX_KEY and value ~= el.key end
			if not ok then return nil, L["a table"] end
			out[field] = value
		end
		return next(out) and out or nil, L["a table"]
	end,
	anchor = function(_, v)
		if G.IsAnchor(v) then
			return v
		end
		return nil, L["one of the nine anchors"]
	end,
	x = CheckOffset,
	y = CheckOffset,
	width = CheckSize("minWidth", "maxWidth"),
	height = CheckSize("minHeight", "maxHeight"),
	scale = function(el, v, clamp)
		if not el.opts.scalable then
			return nil, L["1; this element cannot be scaled"]
		end
		if not IsFinite(v) then
			return nil, L["a number"]
		end
		if v < SCALE_MIN or v > SCALE_MAX then
			if not clamp then
				return nil, L["a number from 0.5 to 2"]
			end
			v = Clamp(v, SCALE_MIN, SCALE_MAX)
		end
		return v
	end,
	shown = function(_, v)
		if Rules.IsRule(v) then
			return v
		end
		return nil, L["one of the shown rules"]
	end,
	alphaCombat = CheckAlpha,
	alphaIdle = CheckAlpha,
	strata = function(el, v)
		if type(v) == "string" and (STRATA[v] or v == el.default.strata) then
			return v
		end
		return nil, L["background, low, medium or high"]
	end,
}

local namedPositions

local function SavedLayout()
	if not namedPositions then return Store.Layout() end
	local layout = Copy(Store.Layout())
	for _, entry in pairs(layout) do
		for _, field in ipairs(PLACED) do entry[field] = nil end
	end
	for key, position in pairs(namedPositions) do
		layout[key] = layout[key] or {}
		for _, field in ipairs(PLACED) do layout[key][field] = position[field] end
	end
	return layout
end

local function Entry(key)
	if not Store.IsLoaded() then
		return nil
	end
	local entry = Store.Layout()[key]
	if namedPositions then
		entry = Copy(entry) or {}
		local position = namedPositions[key] or {}
		for _, field in ipairs(PLACED) do entry[field] = position[field] end
	end
	if type(entry) == "table" then
		return entry
	end
end

local function SetEntry(key, entry)
	local layout = Store.Layout()
	if namedPositions then
		entry = Copy(entry) or {}
		local position, base = {}, layout[key] or {}
		for _, field in ipairs(PLACED) do
			position[field], entry[field] = entry[field], base[field]
		end
		namedPositions[key] = next(position) and position or nil
	end
	if entry == nil or next(entry) == nil then
		layout[key] = nil
	else
		layout[key] = entry
	end
end

function Layout.CanAttach(key, target)
	local seen = { [key] = true }
	while target and target ~= "" do
		if seen[target] then return false end
		seen[target] = true
		local entry = Entry(target)
		target = entry and entry.attachTo
		if IsSecret(target) or type(target) ~= "string" then return true end
	end
	return true
end

local function Registered(key)
	local target = elements[key]
	if target and IsLive(target) and target.settings.shown ~= "never" then
		return target
	end
end

local function LinkTarget(el, find)
	local key = el.settings.attachTo
	if key ~= "" and Layout.CanAttach(el.key, key) then
		return (find or Registered)(key)
	end
end

local sideOptions
function Layout.SideOptions()
	sideOptions = sideOptions or {
		{ value = "above", label = L["Above"] }, { value = "aboveLeft", label = L["Above, left edges lined up"] },
		{ value = "aboveRight", label = L["Above, right edges lined up"] }, { value = "below", label = L["Below"] },
		{ value = "belowLeft", label = L["Below, left edges lined up"] }, { value = "belowRight", label = L["Below, right edges lined up"] },
		{ value = "left", label = L["Left"] }, { value = "leftTop", label = L["Left, top edges lined up"] },
		{ value = "leftBottom", label = L["Left, bottom edges lined up"] }, { value = "right", label = L["Right"] },
		{ value = "rightTop", label = L["Right, top edges lined up"] }, { value = "rightBottom", label = L["Right, bottom edges lined up"] },
	}
	return sideOptions
end

local function ClearTarget(el)
	local key, own = el.clear, Entry(el.key)
	if not key or own and own.attachTo or not elements[key] then return nil end
	local saved = Entry(key)
	if el.clearLive or saved and (saved.anchor or saved.x or saved.y) then return key end
end

local function Leads(from, key, depth)
	depth = depth or 0
	if from == key or depth == 32 then return true end
	local at = elements[from]
	if not at then return false end
	local to = at.settings.attachTo
	if not IsSecret(to) and type(to) == "string" and to ~= "" and Leads(to, key, depth + 1) then return true end
	to = ClearTarget(at)
	return to ~= nil and Leads(to, key, depth + 1)
end

local function Cleared(el, left, bottom, w, h)
	local key = ClearTarget(el)
	if not key or Leads(key, el.key) then return bottom end
	local cl, cb, cw, ch = Layout.Rect(key)
	local pad = el.clearPad
	if cl and left - pad < cl + cw and cl < left + w + pad and bottom - pad < cb + ch and (el.clearLive or cb < bottom + h + pad) then
		return cb + ch + pad + el.clearGap
	end
	return bottom
end

local function LinkedRect(el, w, h, offset)
	local target = LinkTarget(el)
	if not target then return end
	local l, b, tw, th = Layout.Rect(target.key)
	local link = el.settings.link
	if link then
		l, b = l + (link.x or 0), b + (link.y or 0)
		if link.point then
			local fx, fy = G.Fraction(link.point)
			local tx, ty = G.Fraction(link.target or "CENTER")
			return l + tw * tx - w * fx, b + th * ty - h * fy, "point"
		end
	end
	local s = SIDES[el.settings.side]
	local side, along = s[1], s[2]
	offset = offset or el.settings.offset
	if side == "above" then l, b = l + (tw - w) * along, b + th + offset
	elseif side == "below" then l, b = l + (tw - w) * along, b - h - offset
	elseif side == "left" then l, b = l - w - offset, b + (th - h) * along
	else l, b = l + tw + offset, b + (th - h) * along end
	if el.clear then b = Cleared(el, l, b, w, h) end
	return l, b, side
end

local MATCH = { width = "matchWidth", height = "matchHeight" }
local function MatchTarget(el, field, find)
	local s = el.settings
	if not s[MATCH[field]] then return end
	local key = s.link and s.link[field]
	local target = key and (find or Registered)(key)
	if target and target.key ~= el.key then return target end
	return LinkTarget(el, find)
end

local function SizeSource(el, field, find)
	local target = MatchTarget(el, field, find)
	local at = target
	for _ = 1, 32 do
		if at == el then return end
		if not at then return target end
		at = MatchTarget(at, field, find)
	end
	return target
end

local function Style()
	local hud, layouts = ns.HudStyle, ns.Setup and ns.Setup.Layouts
	local style = hud and hud.Current()
	if style and style ~= "frames" and layouts and layouts.Style then
		return style, layouts
	end
end

local function Aspect(el, d, style)
	local layouts = ns.Setup and ns.Setup.Layouts
	local place = layouts and layouts.Aspect and layouts.Aspect(Scale.Aspect(), style or "frames", Layout.Setting("preset"), el.key)
	if place then
		d.anchor, d.x, d.y = place.anchor, place.x, place.y
		if style and el.opts.resizable and place.width and place.height then
			d.width, d.height = place.width, place.height
		end
	end
	return d
end

local function Band(el, d)
	local layouts = ns.Setup and ns.Setup.Layouts
	if layouts and layouts.Band then
		d.x = layouts.Band(el.key, d.anchor, d.x, Scale.Band())
	end
	return d
end

local function PresetLink(key, style, layouts)
	local entry = Entry(key)
	if entry and entry.attachTo ~= nil then return entry.attachTo end
	local over = layouts.Style(Layout.Setting("preset"), key, style)
	local place = over and over.attachTo and Entry(style .. ":" .. key)
	return over and not (place and place.anchor) and over.attachTo or nil
end

local function PresetLoops(key, target, style, layouts)
	local seen = {}
	while not IsSecret(target) and type(target) == "string" and target ~= "" and not seen[target] do
		if target == key then return true end
		seen[target] = true
		target = PresetLink(target, style, layouts)
	end
	return false
end

local function PresetSets(el, over, field)
	local opt = STYLED_OPT[field]
	return over[field] ~= nil and (not opt or el.opts[opt])
end

local function StyleDefault(el)
	local d = Copy(el.base)
	local position = el.opts.defaultPosition and el.opts.defaultPosition()
	if position then
		d.anchor, d.x, d.y = position.anchor, position.x or 0, position.y or 0
	end
	d = Aspect(el, d)
	el.frames = Band(el, Copy(d))
	local style, layouts = Style()
	local over = style and layouts.Style(Layout.Setting("preset"), el.key, style)
	if style == "medallions" and (el.key == "chat.main" or el.key == "qol.lootfeed" or el.key == "unitframes.resource") then
		local extra = layouts.ExtraBarsPlace(Scale.Aspect(), Layout.Setting("preset"), el.key)
		if extra then
			d.anchor, d.x, d.y = extra.anchor, extra.x, extra.y
			el.frames = Band(el, Copy(d))
		end
	end
	el.style = over and style or nil
	el.styled, el.presetLink, el.presetPoint, el.clear, el.clearLive = {}, nil, nil, nil, nil
	if elements[el.key] == el then
		presetLinked[el.key] = over and over.attachTo and el or nil
	end
	if over then
		for field, always in pairs(STYLED) do
			local applies = PresetSets(el, over, field)
			if applies then
				d[field] = over[field]
			end
			el.styled[field] = always or applies or nil
		end
		local saved = over.attachTo and Entry(style .. ":" .. el.key)
		el.presetLink = over.attachTo and not (saved and saved.anchor) and not PresetLoops(el.key, over.attachTo, style, layouts) or nil
		if el.presetLink then
			d.attachTo, d.side, d.offset = over.attachTo, over.side, over.offset
			local own = Entry(el.key)
			local linked = own and (own.attachTo ~= nil or own.side ~= nil or own.offset ~= nil or own.link ~= nil)
			el.presetPoint = over.link and not linked and CHECK.link(el, over.link) or nil
			el.clear, el.clearPad, el.clearGap = over.clear, over.clearPad or 0, over.clearGap or 0
		elseif over.clearLive and not over.attachTo then
			local own = Entry(style .. ":" .. el.key)
			if not (own and (own.anchor or own.x or own.y)) then
				el.clear, el.clearPad, el.clearGap, el.clearLive = over.clear, over.clearPad or 0, over.clearGap or 0, true
			end
		end
		Aspect(el, d, style)
	end
	if el.key == "databars.strip" then
		local setup = ns.Setup and ns.Setup.Layouts
		local height = setup and setup.DataBarHeight()
		local dock = setup and setup.DataBarDock()
		if dock then d.anchor, d.x, d.y, d.width, d.height = dock.anchor, dock.x, dock.y, dock.width, dock.height end
		if height then
			d.anchor, d.x, d.y, d.width, d.height = "TOP", 0, 0, Layout.RootSize(), height
			el.limits.maxWidth = math.max(el.limits.maxWidth, d.width)
		end
	end
	local setup = ns.Setup and ns.Setup.Layouts
	local lift = setup and setup.BarLift(Scale.Aspect(), el.key, nil, true) or 0
	local preset = lift ~= 0 and el.style and Layout.Setting("preset")
	local styled = preset and setup.IsOwn(preset) and setup.BarLift(Scale.Aspect(), el.key, nil, true, preset) or lift
	d.y, el.frames.y = d.y + styled, el.frames.y + lift
	el.default = Band(el, d)
end

local function StoreKey(el, field, frames)
	if el.style and not frames and el.styled[field] then
		return el.style .. ":" .. el.key
	end
	return el.key
end

local function Resolve(el)
	StyleDefault(el)
	local s, d = el.settings, el.default
	for i = 1, #FIELDS do
		s[FIELDS[i]] = d[FIELDS[i]]
	end
	s.link = el.presetPoint and Copy(el.presetPoint) or nil
	for _, key in ipairs({ el.key, el.style and StoreKey(el, "anchor") or nil }) do
		local entry = Entry(key)
		if entry and entry.link ~= nil and key == el.key then s.link = CHECK.link(el, entry.link) end
		for i = 1, entry and #FIELDS or 0 do
			local field = FIELDS[i]
			local v = entry[field]
			if v ~= nil and StoreKey(el, field) == key then
				local clean = CHECK[field](el, v, false)
				if clean ~= nil then
					s[field] = clean
				else
					LogOnce(key .. "." .. field, format("ignored the saved %s of %s, which is not allowed; using the default", field, key))
				end
			end
		end
	end
	if el.opts.resizable then
		if el.aspect then
			s.width, s.height = AspectFit(el, s.width)
		end
	elseif el.frame then
		s.width, s.height = FrameSize(el.frame)
	else
		s.width, s.height = el.base.width, el.base.height
	end
	if elements[el.key] == el then
		links[el.key] = (s.attachTo ~= "" or el.clearLive or s.link and (s.link.width or s.link.height)) and el or nil
	end
	if el.key == "databars.strip" and Store.IsLoaded() and (Store.Module("DataBars").strip or {}).enabled == false then s.shown = "never" end
	el.seated = el.style and ns.Setup.Layouts.SlabSeated(el.key) or nil
	if el.seated and ns.Setup.Layouts.SlabJoined(Store.Module("ActionBars")) then
		s.anchor, s.x, s.y = d.anchor, d.x, d.y
	end
	if el.key == "databars.strip" and ns.Setup.Layouts.DataBarDock() then
		s.anchor, s.x, s.y, s.width, s.height = d.anchor, d.x, d.y, d.width, d.height
	end
	return s
end

function Layout.Clamp(key, left, bottom, w, h)
	local el = elements[key]
	local rw, rh = Layout.RootSize()
	if el and el.opts.clamp then
		local cl, cb = el.opts.clamp(left, bottom, w, h, rw, rh)
		if cl then return cl, cb end
	end
	local layouts = ns.Setup and ns.Setup.Layouts
	local element = layouts and layouts.Element(key)
	if el and key == "databars.strip" and layouts.DataBarHeight() then
		return Clamp(left, 0, max(0, rw - w)), Clamp(bottom, 0, max(0, rh - h))
	end
	if el and element then
		local f, margin, origin = DrawnFactor(el), Tokens.Size("screenMargin"), Scale.Origin()
		local l, r, b, t = layouts.DisplayInsets(key, h / f, el.default.anchor)
		l, r, b, t = l * f, r * f, b * f, t * f
		local cl, cb = Clamp(left, margin + l - origin, max(margin + l - origin, rw + origin - margin - r - w)), Clamp(bottom, margin + b, max(margin + b, rh - margin - t - h))
		local pixel = Scale.Pixel(1)
		if cl > left then cl = math.ceil(cl / pixel) * pixel elseif cl < left then cl = math.floor(cl / pixel) * pixel end
		if cb > bottom then cb = math.ceil(cb / pixel) * pixel elseif cb < bottom then cb = math.floor(cb / pixel) * pixel end
		return cl, cb
	end
	return left, bottom
end

local function TopInsetFor(el, anchor)
	local inset = state.topInset
	if not inset or inset == 0 or el.key == "databars.strip" or not anchor:match("^TOP") then
		return 0
	end
	return inset
end


local function SavedPosition(el, left, bottom, w, h, anchor)
	local rw, rh = Layout.RootSize()
	local x, y
	anchor, x, y = G.Position(left, bottom, w, h, rw, rh, anchor)
	return anchor, x, y + TopInsetFor(el, anchor)
end

local function Place(el, anchor, x, y, w, h, f, pixel)
	local rw, rh = Layout.RootSize()
	local left, bottom = G.Rect(anchor, x, y - TopInsetFor(el, anchor), w, h, rw, rh)
	local linkedLeft, linkedBottom = LinkedRect(el, w, h)
	if el.seated then linkedLeft, linkedBottom = nil, nil end
	left, bottom = linkedLeft or left, linkedBottom or bottom
	if el.clearLive then bottom = Cleared(el, left, bottom, w, h) end
	left, bottom = Layout.Clamp(el.key, left, bottom, w, h)
	left, bottom = G.Align(left, pixel), G.Align(bottom, pixel)
	el.left, el.bottom, el.width, el.height = left, bottom, w, h
	local _, ax, ay = G.Position(left, bottom, w, h, rw, rh, anchor)
	local frame = el.frame
	frame:ClearAllPoints()
	frame:SetPoint(anchor, Scale.Root(), anchor, ax / f, ay / f)
end

local restylePending = false
local scaledRoots = {}

local function RestyleWidgets()
	restylePending = false
	local roots = {}
	for frame in pairs(scaledRoots) do
		local el = byFrame[frame]
		if not (el and ModuleOff(el)) then
			roots[frame] = true
		end
	end
	if next(roots) then
		ns.Widgets.RestyleUnder(roots)
		ns.Widgets.PlaceAgain(roots)
	end
	for frame in pairs(roots) do
		scaledRoots[frame] = nil
	end
end

local function RestyleSoon()
	if not restylePending then
		restylePending = true
		C_Timer.After(0, RestyleWidgets)
	end
end

local function Placeable(el, s)
	if not (G.IsAnchor(s.anchor) and IsFinite(s.x) and IsFinite(s.y)) then
		return false
	end
	return not el.opts.resizable or (IsFinite(s.width) and IsFinite(s.height))
end

local function KnownSize(el, frame, f, pixel, w, h)
	local fw, fh = FrameSize(frame)
	if not w then
		w = fw
		if el.snapWidth and abs(fw - el.snapWidth) * f < pixel / 1000 then
			w = el.ownWidth
		end
	end
	if not h then
		h = fh
		if el.snapHeight and abs(fh - el.snapHeight) * f < pixel / 1000 then
			h = el.ownHeight
		end
	end
	return w, h
end

local function OwnSize(el, frame, f, pixel)
	local w, h = KnownSize(el, frame, f, pixel, ns.Widgets.TakeSize(frame))
	el.ownWidth, el.ownHeight = w, h
	return w, h
end

local function ApplyStrata(el)
	local s = el.settings
	if el.strataSet or s.strata ~= el.default.strata then
		el.strataSet = true
		el.frame:SetFrameStrata(s.strata)
	end
end

local revision = 0

local function AnnounceApplied()
	ns.Callbacks.Fire("LayoutApplied")
end

local function Moved(el)
	local s, mark, live = el.settings, el.mark, IsLive(el)
	if mark and mark[1] == el.left and mark[2] == el.bottom and mark[3] == el.width and mark[4] == el.height
		and mark[5] == s.shown and mark[6] == s.alphaIdle and mark[7] == live then
		return false
	end
	mark = mark or {}
	mark[1], mark[2], mark[3], mark[4] = el.left, el.bottom, el.width, el.height
	mark[5], mark[6], mark[7] = s.shown, s.alphaIdle, live
	el.mark = mark
	return true
end

local function Applied(el)
	if el and not Moved(el) then
		return
	end
	revision = revision + 1
	ns.Callbacks.Settle(SECTION, AnnounceApplied, "state")
end

local AxisSize
local EXTRA = { width = "extraWidth", height = "extraHeight" }
local LIMIT = { width = { "minWidth", "maxWidth" }, height = { "minHeight", "maxHeight" } }

local function SourceSize(target, field, pixel, find, busy)
	if not find or elements[target.key] == target and ModuleRunning(target) then
		local _, _, w, h = Layout.Rect(target.key)
		return field == "width" and w or h
	end
	local f = target.frame and DrawnFactor(target) or target.opts.scalable and target.settings.scale or 1
	if not target.opts.resizable or busy[target] then
		return target.settings[field] * f
	end
	busy[target] = true
	local size = AxisSize(target, field, f, pixel, find, busy)
	busy[target] = nil
	return size * f
end

local function Matched(el, field, f, pixel, find, busy)
	local source = el.settings[MATCH[field]] and SizeSource(el, field, find)
	if source then
		local limits = LIMIT[field]
		return Clamp((SourceSize(source, field, pixel, find, busy) + el.settings[EXTRA[field]]) / f, el.limits[limits[1]], el.limits[limits[2]])
	end
end

AxisSize = function(el, field, f, pixel, find, busy)
	local own = Matched(el, field, f, pixel, find, busy)
	local size = own or el.settings[field]
	if el.aspect then
		local wide = field == "width" and own or Matched(el, "width", f, pixel, find, busy)
		local tall = field == "height" and own or Matched(el, "height", f, pixel, find, busy)
		if wide or tall then
			local width, height = AspectFit(el, wide or tall * el.aspect)
			size = field == "width" and width or height
		end
	end
	return G.SnapSize(size, f, pixel)
end

local function DrawnSize(el, f, pixel)
	return AxisSize(el, "width", f, pixel), AxisSize(el, "height", f, pixel)
end

local function PlaceGeometry(el, quiet)
	local frame, s = el.frame, el.settings
	if el.docked then
		ApplyStrata(el)
		return
	end
	if not Placeable(el, s) then
		LogOnce(el.key .. ":unplaceable", format("%s has no anchor, offset or size to place it by; it stays where it is", el.key))
		return
	end
	el.placing, el.preview = true, nil
	local oldWidth, oldHeight = FrameSize(frame)
	local restyle = false
	if el.opts.scalable and IsFinite(s.scale) and s.scale > 0 then
		frame:SetScale(s.scale)
		restyle = el.appliedScale ~= s.scale
		el.appliedScale = s.scale
	end
	local f = Factor(frame)
	local pixel = Scale.Pixel(1)
	local w, h
	if el.opts.resizable then
		w, h = DrawnSize(el, f, pixel)
		frame:SetSize(w, h)
		el.snapWidth, el.snapHeight = nil, nil
	else
		w, h = OwnSize(el, frame, f, pixel)
		w, h = G.SnapSize(w, f, pixel), G.SnapSize(h, f, pixel)
		frame:SetSize(w, h)
		el.snapWidth, el.snapHeight = w, h
	end
	Place(el, s.anchor, s.x, s.y, w * f, h * f, f, pixel)
	if not quiet and (restyle or oldWidth ~= w or oldHeight ~= h) then
		scaledRoots[frame] = true
		RestyleSoon()
	end
	ApplyStrata(el)
	el.placing = false
end

local function HeldSize(el)
	if el.docked or not Placeable(el, el.settings) then
		return nil, nil
	end
	local f, pixel = DrawnFactor(el), Scale.Pixel(1)
	if el.opts.resizable then
		return DrawnSize(el, f, pixel)
	end
	local w, h = KnownSize(el, el.frame, f, pixel)
	return G.SnapSize(w, f, pixel), G.SnapSize(h, f, pixel)
end

local function ApplyGeometry(el, quiet)
	if ModuleOff(el) then
		el.heldWidth, el.heldHeight = HeldSize(el)
	else
		el.heldWidth, el.heldHeight = nil, nil
		PlaceGeometry(el, quiet)
	end
	Applied(el)
end

local function LogDriver(el, driver)
	local now = "unknown"
	if type(SecureCmdOptionParse) == "function" then
		local ok, value = pcall(SecureCmdOptionParse, driver)
		now = ok and tostring(value) or "an error"
	end
	LogOnce(el.key .. ":driver:" .. driver, format("%s follows %s with the state driver %s, which reads %s now", el.key, el.settings.shown, driver, now))
end

local function ShowHidden(el)
	if el.hidden then
		el.hidden = false
		if ModuleRunning(el) then
			el.frame:Show()
		end
	end
end

local function ApplySecureVisibility(el)
	local frame = el.frame
	local driver = ModuleRunning(el) and Rules.Driver(el.settings.shown) or nil
	if driver == nil then
		ShowHidden(el)
	end
	el.hidden = false
	if driver == el.driver then
		return
	end
	if driver then
		if type(RegisterStateDriver) ~= "function" then
			LogOnce("noDriver", "RegisterStateDriver is missing; secure elements keep their own visibility")
			return
		end
		RegisterStateDriver(frame, "visibility", driver)
		el.driver = driver
		LogDriver(el, driver)
		return
	end
	if type(UnregisterStateDriver) == "function" then
		UnregisterStateDriver(frame, "visibility")
	end
	el.driver = nil
	local hidden = frame:GetAttribute("statehidden")
	if IsSecret(hidden) or hidden then
		frame:SetAttribute("statehidden", nil)
		if ModuleRunning(el) then
			frame:Show()
		end
	end
end

local function ApplyVisibility(el)
	if IsProtectedFrame(el.frame) then
		ApplySecureVisibility(el)
		return
	end
	if el.parked then
		return
	end
	if el.driver then
		if type(UnregisterStateDriver) == "function" then
			UnregisterStateDriver(el.frame, "visibility")
		end
		el.driver = nil
	end
	if Watch.Visible(el.settings.shown) then
		ShowHidden(el)
		return
	end
	local shown = el.frame:IsShown()
	if IsSecret(shown) or shown then
		el.hidden = true
		el.frame:Hide()
	end
end

local function ApplyAlpha(el, instant, duration)
	if el.parked then
		return
	end
	if ModuleOff(el) then
		el.alphaMissed = true
		return
	end
	instant, el.alphaMissed = instant or el.alphaMissed, nil
	local s = el.settings
	local alpha = Watch.Alpha(el)
	local calm, rest = Layout.Calm, Layout.Rest
	if s.shown ~= "mouseover" and s.alphaCombat == 1 and s.alphaIdle == 1 then
		alpha = alpha * (calm and calm.Level(el.key) or 1) * (rest and rest.Level(el.key) or 1)
	end
	if alpha == 1 and not el.alphaSet then
		return
	end
	if not instant and duration == nil and el.alphaTarget == alpha and Motion.IsPlaying(el.alphaTween) then
		return
	end
	el.alphaSet = true
	local frame = el.frame
	local from = frame:GetAlpha()
	if not IsSecret(from) and type(from) ~= "number" then
		from = alpha
	end
	el.alphaTarget = alpha
	el.alphaTween = Motion.Tween(frame, "SetAlpha", from, alpha, instant and 0 or (duration or Tokens.Duration("fade")), Tokens.Easing("fade"))
end

local function Queue(el)
	if not el.queued then
		el.queued = true
		Combat.Queue(el.flush)
	end
end

local function FollowSize(el, frame)
	local f = Factor(frame)
	local w, h = FrameSize(frame)
	el.width, el.height = w * f, h * f
	Applied(el)
	RefreshLinks(el.key)
	if el.opts.resizable or ModuleOff(el) then
		return
	end
	local pixel = Scale.Pixel(1)
	if w <= 0 or h <= 0 or (abs(G.SnapSize(w, f, pixel) - w) * f < pixel / 1000 and abs(G.SnapSize(h, f, pixel) - h) * f < pixel / 1000) then
		return
	end
	if InCombatLockdown() then
		Queue(el)
	else
		ApplyGeometry(el, true)
	end
end

local function OnElementSize(frame)
	local el = byFrame[frame]
	if not el or el.placing then return end
	ns.Callbacks.Change(FollowSize, el, frame)
end

local function LogPath(el)
	local rule = el.settings.shown
	if rule ~= "always" and rule ~= el.loggedRule and not IsProtectedFrame(el.frame) then
		el.loggedRule = rule
		Log(format("%s follows %s in Lua because it is not protected", el.key, rule))
	end
end

local function Apply(el, instant)
	if MayMove(el.frame) then
		ApplyGeometry(el)
		Watch.ApplyHover(el)
		ApplyVisibility(el)
		LogPath(el)
	else
		Queue(el)
		Applied(el)
	end
	ApplyAlpha(el, instant)
	RefreshLinks(el.key)
end

local refreshing = {}
function RefreshLinks(key)
	for _, el in pairs(links) do
		local s = el.settings
		if (s.attachTo == key and Layout.CanAttach(el.key, key) or el.clear == key or s.link and (s.link.width == key or s.link.height == key)) and not refreshing[el] and not ModuleOff(el) then
			refreshing[el] = true
			Apply(el)
			refreshing[el] = nil
			if state.active then Mode("Changed", el.key) end
		end
	end
end

local function ResolveAll()
	for i = 1, #order do
		Resolve(elements[order[i]])
	end
end

local function TopInset()
	local setup = ns.Setup and ns.Setup.Layouts
	return setup and setup.TopInset() or 0
end

local function ApplyEach(instant)
	Applied()
	state.topInset = TopInset()
	for i = 1, #order do
		ns.Call(Apply, elements[order[i]], instant)
	end
end

local function ApplyAll(instant)
	ns.Callbacks.Change(ApplyEach, instant)
end

local function LeaveForCombat()
	if not state.active then
		return false
	end
	Layout.Exit(false)
	ns.Print(L["Layout Mode closed because combat started, and unsaved changes were undone."])
	Log("left Layout Mode for combat and restored the saved positions")
	return true
end

Watch.Bind({
	elements = elements, order = order,
	IsRunning = ModuleRunning, IsLive = IsLive, IsProtected = IsProtectedFrame,
	ApplyVisibility = ApplyVisibility, ApplyAlpha = ApplyAlpha, LeaveForCombat = LeaveForCombat,
})

local function FollowChange(el)
	Resolve(el)
	for _, other in pairs(presetLinked) do
		local linked = other.presetLink
		if other ~= el then
			Resolve(other)
			if other.presetLink ~= linked then
				Apply(other)
				if state.active then Mode("Changed", other.key) end
			end
		end
	end
	Watch.Update()
	Apply(el)
	if el.key == "databars.strip" and TopInset() ~= state.topInset then ApplyAll() end
	ns.Callbacks.Fire("LayoutChanged", el.key)
	if state.active then
		Mode("Changed", el.key)
	end
end

local function Changed(el)
	ns.Callbacks.Change(FollowChange, el)
end

local function Record(changes, merge)
	if state.active then
		history:Push({ changes = changes, merge = merge })
		Mode("HistoryChanged")
	end
end

local function Stage(el, patch, changes, frames)
	local parts = {}
	for field, value in pairs(patch) do
		local key = StoreKey(el, field, frames)
		parts[key] = parts[key] or {}
		parts[key][field] = value
	end
	local any = false
	for key, part in pairs(parts) do
		local before = Copy(Entry(key))
		local entry = Copy(Entry(key)) or {}
		local defaults = key == el.key and el.frames or el.default
		for field, value in pairs(part) do
			if value == RESET or Same(value, defaults[field]) then
				entry[field] = nil
			else
				entry[field] = value
			end
		end
		local placed = false
		for _, field in ipairs(PLACED) do
			placed = placed or entry[field] ~= nil and not Same(entry[field], defaults[field])
		end
		for _, field in ipairs(PLACED) do
			if placed then
				entry[field] = entry[field] == nil and defaults[field] or entry[field]
			else
				entry[field] = nil
			end
		end
		SetEntry(key, entry)
		local after = Copy(Entry(key))
		if not Same(before, after) then
			changes[key] = { before = before, after = after }
			any = true
		end
	end
	return any
end

local function Write(el, patch, merge, frames)
	local changes = {}
	if Stage(el, patch, changes, frames) then
		Record(changes, merge)
	end
	Changed(el)
end

local function Owner(key)
	return elements[key] or elements[key:match("^%a+:(.+)$") or ""]
end

local function WriteEach(entries)
	local keys = {}
	for key in pairs(entries) do
		keys[#keys + 1] = key
	end
	for _, key in ipairs(keys) do
		SetEntry(key, Copy(entries[key] or nil))
		local el = Owner(key)
		if el then
			Changed(el)
		end
	end
end

local function WriteEntries(entries)
	ns.Callbacks.Change(WriteEach, entries)
end

local CLEAR = {}
for _, field in ipairs(FIELDS) do
	CLEAR[field] = RESET
end
CLEAR.link = RESET

local ELEMENT_FIELDS = {
	shown = true, anchor = true, x = true, y = true, width = true, height = true, scale = true,
	alphaCombat = true, alphaIdle = true, strata = true,
	attachTo = true, side = true, offset = true, matchWidth = true, matchHeight = true, extraWidth = true, extraHeight = true, link = true,
}
Layout.ELEMENT_FIELDS = ELEMENT_FIELDS

local OPTION_CHECK = {
	clamp = function(v) return type(v) == "function" end,
	defaultPosition = function(v) return type(v) == "function" end,
	label = function(v) return type(v) == "string" end,
	module = function(v) return type(v) == "string" end,
	resizable = function(v) return type(v) == "boolean" end,
	scalable = function(v) return type(v) == "boolean" end,
	plate = function(v) return type(v) == "boolean" end,
	window = function(v) return type(v) == "boolean" end,
	fields = function(v)
		if type(v) ~= "table" or #v == 0 then
			return false
		end
		for i = 1, #v do
			if not ELEMENT_FIELDS[v[i]] then
				return false
			end
		end
		return true
	end,
	aspect = function(v) return v == true or v == false or (IsFinite(v) and v > 0) end,
	minWidth = function(v) return IsFinite(v) and v > 0 end,
	minHeight = function(v) return IsFinite(v) and v > 0 end,
	maxWidth = function(v) return IsFinite(v) and v > 0 end,
	maxHeight = function(v) return IsFinite(v) and v > 0 end,
}

local function CheckSpec(key, position, opts)
	if type(key) ~= "string" or key == "" or #key > MAX_KEY then
		return "key must be text of 1 to 64 characters, got " .. tostring(key)
	end
	if type(position) ~= "table" or not G.IsAnchor(position.anchor) then
		return "defaultPosition.anchor must be one of the nine anchors"
	end
	for _, axis in ipairs({ "x", "y" }) do
		if position[axis] ~= nil and not IsFinite(position[axis]) then
			return "defaultPosition." .. axis .. " must be a number"
		end
	end
	if opts ~= nil and type(opts) ~= "table" then
		return "opts must be a table"
	end
	for field, value in pairs(opts or {}) do
		local check = OPTION_CHECK[field]
		if not check then
			return "unknown option " .. tostring(field)
		end
		if not check(value) then
			return "option " .. field .. " has a bad value " .. tostring(value)
		end
	end
end

local function CheckRegister(frame, key, position, opts)
	if type(frame) ~= "table" or type(frame.SetPoint) ~= "function" then
		return "frame must be a frame, got " .. type(frame)
	end
	return CheckSpec(key, position, opts)
end

local function OnShow(frame)
	local el = byFrame[frame]
	if not el then
		return
	end
	Watch.HookShown(el, frame)
	if IsProtectedFrame(frame) then
		return
	end
	if not Watch.Visible(el.settings.shown) then
		el.hidden = true
		frame:Hide()
	end
end

local function Measured(frame, width, height)
	if frame then
		return FrameSize(frame)
	end
	return IsFinite(width) and width > 0 and width or 0, IsFinite(height) and height > 0 and height or 0
end

local function Defaults(el, frame, position, opts, width, height)
	local limits = {
		minWidth = opts.minWidth or DEFAULT_MIN_SIZE,
		minHeight = opts.minHeight or DEFAULT_MIN_SIZE,
		maxWidth = opts.maxWidth or DEFAULT_MAX_SIZE,
		maxHeight = opts.maxHeight or DEFAULT_MAX_SIZE,
	}
	limits.maxWidth = max(limits.minWidth, limits.maxWidth)
	limits.maxHeight = max(limits.minHeight, limits.maxHeight)
	el.limits = limits
	local w, h = Measured(frame, width, height)
	if opts.resizable then
		w = Clamp(w > 0 and w or DEFAULT_SIZE, limits.minWidth, limits.maxWidth)
		h = Clamp(h > 0 and h or DEFAULT_SIZE, limits.minHeight, limits.maxHeight)
	end
	el.aspect = nil
	if opts.resizable and opts.aspect then
		el.aspect = opts.aspect == true and (h > 0 and w / h or 1) or opts.aspect
		w, h = AspectFit(el, w)
	end
	local scale = 1
	if opts.scalable and frame then
		local own = frame:GetScale()
		scale = IsFinite(own) and Clamp(own, SCALE_MIN, SCALE_MAX) or 1
	end
	local strata = frame and frame:GetFrameStrata()
	if IsSecret(strata) or type(strata) ~= "string" or strata == "" then
		strata = DEFAULT_STRATA
	end
	return {
		anchor = position.anchor, x = position.x or 0, y = position.y or 0,
		width = w, height = h, scale = scale,
		shown = "always", alphaCombat = 1, alphaIdle = 1, strata = strata,
		attachTo = "", side = "above", offset = 0, matchWidth = false, matchHeight = false, extraWidth = 0, extraHeight = 0,
	}
end

function Layout.Register(frame, key, defaultPosition, opts)
	local problem = CheckRegister(frame, key, defaultPosition, opts)
	if problem then
		error("KstyleUI.Layout.Register: " .. problem, 2)
	end
	opts = opts or {}
	local el = elements[key]
	if not el then
		el = { key = key, settings = {} }
		el.flush = function()
			el.queued = false
			Apply(el)
		end
		Watch.Track(el)
		elements[key] = el
		order[#order + 1] = key
	elseif el.frame ~= frame then
		if el.driver and type(UnregisterStateDriver) == "function" and MayMove(el.frame) then
			UnregisterStateDriver(el.frame, "visibility")
		end
		el.driver, el.hidden, el.alphaSet, el.strataSet, el.docked = nil, false, false, false, nil
		Watch.ResetHover(el)
		el.appliedScale, el.snapWidth, el.snapHeight = nil, nil, nil
		byFrame[el.frame] = nil
		Log(key .. " registered again with another frame")
	end
	el.frame = frame
	if not showHooked[frame] then
		showHooked[frame] = true
		frame:HookScript("OnShow", OnShow)
		frame:HookScript("OnSizeChanged", OnElementSize)
		local restyle = frame.Restyle
		if type(restyle) == "function" then
			frame.Restyle = function(self, ...)
				restyle(self, ...)
				local owner = byFrame[self]
				if owner and (owner.opts.resizable or owner.opts.scalable) and not ModuleOff(owner) and MayMove(self) then
					ApplyGeometry(owner)
					RefreshLinks(owner.key)
				end
			end
		end
	end
	el.label = opts.label or key
	el.module = opts.module
	if opts.module then
		ns.Widgets.ModuleRoot(frame, opts.module)
	end
	el.opts = Copy(opts)
	el.base = Defaults(el, frame, defaultPosition, opts)
	if el.appliedScale == nil then
		local own = frame:GetScale()
		el.appliedScale = IsFinite(own) and own or nil
	end
	Resolve(el)
	byFrame[frame] = el
	Watch.Update()
	Apply(el, true)
	if Layout.Calm then
		Layout.Calm.Update()
	end
	if state.active then
		Mode("Added", key)
	end
end

local function Unregistered(key, position, opts, width, height)
	local el = { key = key, settings = {}, opts = Copy(opts or {}) }
	el.base = Defaults(el, nil, position, el.opts, width, height)
	Resolve(el)
	return el
end

local function Configured(el, specs)
	local found, missing = { [el.key] = el }, nil
	local function find(key)
		if found[key] ~= nil then return found[key] or nil end
		local position, opts, width, height, live
		if specs then position, opts, width, height, live = specs(key) end
		if position == nil then
			if not elements[key] then
				missing = missing or key
				return nil
			end
			found[key] = Registered(key) or false
		elseif live and not CheckSpec(key, position, opts) then
			local target = elements[key] or Unregistered(key, position, opts, width, height)
			found[key] = target.settings.shown ~= "never" and target or false
		else
			found[key] = false
		end
		return found[key] or nil
	end
	local function missed()
		local key = missing
		missing = nil
		return key
	end
	return find, missed
end

function Layout.Resolved(key, defaultPosition, opts, width, height, specs)
	local el = elements[key]
	if not el then
		local problem = CheckSpec(key, defaultPosition, opts)
		if problem then
			error("KstyleUI.Layout.Resolved: " .. problem, 2)
		end
		el = Unregistered(key, defaultPosition, opts, width, height)
	end
	local w, h = el.settings.width, el.settings.height
	local unresolved
	if el.opts.resizable then
		local f, pixel = el.frame and DrawnFactor(el) or 1, Scale.Pixel(1)
		if elements[key] == el and ModuleRunning(el) then
			w, h = DrawnSize(el, f, pixel)
		else
			local find, missed = Configured(el, specs)
			local busy = { [el] = true }
			w = AxisSize(el, "width", f, pixel, find, busy)
			local wide = missed()
			h = AxisSize(el, "height", f, pixel, find, busy)
			local tall = missed()
			w, h, unresolved = not wide and w or nil, not tall and h or nil, wide or tall
		end
	end
	return Copy(el.settings), Copy(el.default), w, h, unresolved
end

function Layout.Elements()
	local out = {}
	for i, key in ipairs(order) do
		local el = elements[key]
		out[i] = { key = key, label = el.label, module = el.module, opts = Copy(el.opts), live = IsLive(el) }
	end
	return out
end

function Layout.Get(key)
	local el = elements[key]
	if el then
		return Copy(el.settings)
	end
end

function Layout.Identity()
	if not namedPositions then return "profile" end
	local stamp = ns.Profiles and ns.Profiles.LayoutStamp(namedPositions)
	return stamp and "named:" .. stamp or nil
end

function Layout.Saved(key)
	return Copy(Entry(key))
end

function Layout.Save(key, entry)
	WriteEntries({ [key] = entry or {} })
end

function Layout.Element(key)
	return elements[key]
end

function Layout.RefreshAlpha(key, duration)
	local el = elements[key]
	if not el then
		return false
	end
	ApplyAlpha(el, duration == 0, duration)
	return true
end

function Layout.Live(key)
	local el = elements[key]
	return el ~= nil and IsLive(el)
end

function Layout.ModuleOff(key)
	local el = elements[key]
	return el ~= nil and ModuleOff(el)
end

local function FollowLive(el)
	Applied(el)
	RefreshLinks(el.key)
	Watch.Update()
	if state.active then
		Mode("Changed", el.key)
	end
	ns.Callbacks.Fire("LayoutChanged", el.key)
end

function Layout.SetLive(key, live)
	local el = elements[key]
	if not el then
		return false
	end
	live = live ~= false
	if (el.live ~= false) == live then
		return true
	end
	el.live = live
	ns.Callbacks.Change(FollowLive, el)
	return true
end

function Layout.Park(key, parked)
	local el = elements[key]
	if not el then
		return false
	end
	parked = parked == true
	if (el.parked == true) == parked then
		return true
	end
	el.parked = parked or nil
	if parked then
		el.hidden = false
		Motion.Stop(el.alphaTween)
		el.alphaTween, el.alphaTarget = nil, nil
	end
	Watch.Update()
	if not parked then
		ns.Call(Apply, el, true)
	end
	return true
end

local function OnRootSize(el)
	if el.heldWidth and ModuleOff(el) then
		local f = DrawnFactor(el)
		return el.heldWidth * f, el.heldHeight * f
	end
	local w, h = FrameSize(el.frame)
	local f = Factor(el.frame)
	return w * f, h * f
end

local function Patch(el, field, value)
	local patch = {}
	if value == nil then
		patch[field] = RESET
		if el.aspect and (field == "width" or field == "height") then
			patch.width, patch.height = RESET, RESET
		end
		return patch
	end
	local clean, why = CHECK[field](el, value, true)
	if clean == nil then
		return nil, format(L["%s must be %s."], field, why)
	end
	local s = el.settings
	if field == "anchor" then
		if clean ~= s.anchor then
			local w, h = OnRootSize(el)
			local rw, rh = Layout.RootSize()
			local left, bottom = G.Rect(s.anchor, s.x, s.y - TopInsetFor(el, s.anchor), w, h, rw, rh)
			local _, x, y = SavedPosition(el, left, bottom, w, h, clean)
			patch.x, patch.y = x, y
		end
		patch.anchor = clean
	elseif el.aspect and (field == "width" or field == "height") then
		patch.width, patch.height = AspectFit(el, field == "width" and clean or clean * el.aspect)
	else
		patch[field] = clean
	end
	return patch
end

local function Ready(key, field)
	local el = elements[key]
	if not el then
		return nil, format(L["%s is not a Layout element."], tostring(key))
	end
	if field ~= nil and not IS_FIELD[field] then
		return nil, format(L["%s is not a Layout setting."], tostring(field))
	end
	if not Store.IsLoaded() then
		return nil, L["KstyleUI has not loaded its saved settings yet."]
	end
	return el
end

function Layout.Set(key, field, value)
	local el, why = Ready(key, field)
	if not el then
		return false, why
	end
	local patch
	patch, why = Patch(el, field, value)
	if not patch then
		return false, why
	end
	Write(el, patch)
	return true
end

function Layout.Update(key, values, merge, frames)
	local el, why = Ready(key)
	if not el then
		return false, why
	end
	local patch = {}
	for field, value in pairs(values) do
		if not IS_FIELD[field] then
			return false, format(L["%s is not a Layout setting."], tostring(field))
		end
		local clean
		clean, why = CHECK[field](el, value, true)
		if clean == nil then
			return false, format(L["%s must be %s."], field, why)
		end
		patch[field] = clean
	end
	if el.aspect and (patch.width or patch.height) then
		patch.width, patch.height = AspectFit(el, patch.width or patch.height * el.aspect)
	end
	if frames == true then StyleDefault(el) end
	Write(el, patch, merge, frames == true)
	return true
end

function Layout.Revision()
	return revision
end

function Layout.Rect(key)
	local el = elements[key]
	if not el then
		return nil
	end
	if el.preview then return unpack(el.preview) end
	local w, h = OnRootSize(el)
	if el.queued and el.left then return el.left, el.bottom, w, h end
	local rw, rh = Layout.RootSize()
	local pixel = Scale.Pixel(1)
	local s = el.settings
	local left, bottom = G.Rect(s.anchor, s.x, s.y - TopInsetFor(el, s.anchor), w, h, rw, rh)
	local linkedLeft, linkedBottom = LinkedRect(el, w, h)
	if el.seated then linkedLeft, linkedBottom = nil, nil end
	left, bottom = linkedLeft or left, linkedBottom or bottom
	if el.clearLive then bottom = Cleared(el, left, bottom, w, h) end
	left, bottom = Layout.Clamp(key, left, bottom, w, h)
	return G.Align(left, pixel), G.Align(bottom, pixel), w, h
end

function Layout.Movement(key, left, bottom, w, h)
	local el = elements[key]
	local l, b, side = LinkedRect(el, w, h, 0)
	if el.presetLink and not (Entry(el.key) or {}).attachTo then l, side = nil, nil end
	if side == "point" then
		local link = Copy(el.settings.link)
		link.x, link.y = (link.x or 0) + left - l, (link.y or 0) + bottom - b
		return { link = link }
	end
	if l then
		local offset = side == "above" and bottom - b or side == "below" and b - bottom or side == "left" and l - left or left - l
		return { offset = offset }
	end
	local anchor, x, y = SavedPosition(el, left, bottom, w, h, el.settings.anchor)
	return { anchor = anchor, x = x, y = y }
end

function Layout.NearestPosition(key, left, bottom, w, h)
	return SavedPosition(elements[key], left, bottom, w, h)
end

function Layout.SavedField(key, field, style)
	local el, check = elements[key], CHECK[field]
	if not (el and check) then
		return nil
	end
	local layouts = ns.Setup and ns.Setup.Layouts
	local over = style ~= "frames" and layouts and layouts.Style and layouts.Style(Layout.Setting("preset"), key, style)
	local always = STYLED[field]
	local styled = over and (always or always ~= nil and PresetSets(el, over, field))
	local entry = Entry(styled and style .. ":" .. key or key)
	local value = entry and entry[field]
	if value ~= nil then
		return (check(el, value, false))
	end
end

function Layout.SavedScale(key, base)
	local style, layouts = Style()
	local over = style and layouts.Style(Layout.Setting("preset"), key, style)
	local entry = Entry(over and style .. ":" .. key or key)
	local saved = entry and entry.scale ~= nil and CHECK.scale({ key = key, opts = { scalable = true } }, entry.scale, false)
	return saved or over and over.scale or base
end

function Layout.Preview(key, left, bottom, w, h, scale)
	local el = elements[key]
	local frame = el.frame
	if not MayMove(frame) then
		return
	end
	if scale and el.opts.scalable then
		frame:SetScale(scale)
	end
	local f = Factor(frame)
	if el.opts.resizable and w and h then
		frame:SetSize(w / f, h / f)
	end
	local rw, rh = Layout.RootSize()
	local move = Layout.Movement(key, left, bottom, w, h)
	if move.offset then left, bottom = LinkedRect(el, w, h, move.offset) end
	left, bottom = Layout.Clamp(key, left, bottom, w, h)
	local anchor, x, y = G.Position(left, bottom, w, h, rw, rh, el.settings.anchor)
	frame:ClearAllPoints()
	frame:SetPoint(anchor, Scale.Root(), anchor, x / f, y / f)
	el.preview = { left, bottom, w, h }
	RefreshLinks(key)
end

function Layout.Restore(key)
	local el = elements[key]
	if el then
		ns.Call(Apply, el, true)
	end
end

local function RefreshElement(el)
	Resolve(el)
	Watch.Update()
	ns.Call(Apply, el, true)
	ns.Callbacks.Fire("LayoutChanged", el.key)
	if state.active then
		Mode("Refresh")
	end
end

function Layout.Refresh(key)
	local el = elements[key]
	if not el then
		return false
	end
	ns.Callbacks.Change(RefreshElement, el)
	return true
end

function Layout.Remeasure(key)
	local el = elements[key]
	if not el then
		return false
	end
	Layout.Register(el.frame, key, el.base, el.opts)
	return true
end

function Layout.RemeasureAfterDefaultSizeChange(key)
	local el = elements[key]
	local default = el and el.default
	if default and el.opts.resizable and (default.width ~= el.base.width or default.height ~= el.base.height) then
		Layout.Refresh(key)
	end
	return Layout.Remeasure(key)
end

function Layout.Reset(key)
	local el = Ready(key)
	if not el then
		return false
	end
	local changes = {}
	if Stage(el, CLEAR, changes) then
		Record(changes)
		Changed(el)
	end
	return true
end

local function ChangeEach(moved)
	for _, el in ipairs(moved) do
		Changed(el)
	end
end

function Layout.ResetAll()
	if not Store.IsLoaded() then
		return false
	end
	local changes, moved = {}, {}
	for _, key in ipairs(order) do
		local el = elements[key]
		if Stage(el, CLEAR, changes) then
			moved[#moved + 1] = el
		end
	end
	if #moved > 0 then
		Record(changes)
	end
	ns.Callbacks.Change(ChangeEach, moved)
	return true
end

local function Replay(entry, field)
	local entries = {}
	for key, change in pairs(entry.changes) do
		entries[key] = change[field] or false
	end
	WriteEntries(entries)
	Mode("HistoryChanged")
end

function Layout.Undo()
	local entry = history:Undo()
	if not entry then
		return false
	end
	Replay(entry, "before")
	return true
end

function Layout.Redo()
	local entry = history:Redo()
	if not entry then
		return false
	end
	Replay(entry, "after")
	return true
end

function Layout.CanUndo()
	return history:CanUndo()
end

function Layout.CanRedo()
	return history:CanRedo()
end

function Layout.IsActive()
	return state.active
end

function Layout.Enter()
	if state.active then
		return true
	end
	if InCombatLockdown() then
		ns.Print(L["Layout Mode opens after combat."])
		return false
	end
	if not Store.IsLoaded() then
		ns.Print(L["KstyleUI has not loaded its saved settings yet."])
		return false
	end
	state.active = true
	snapshot = Copy(SavedLayout())
	history:Clear()
	Watch.Update()
	Layout.Rest.Listen()
	Layout.Dock.ChangedAll()
	Mode("Show")
	Log(format("entered Layout Mode with %d elements", #order))
	return true
end

local function Close()
	state.active = false
	history:Clear()
	Watch.Update()
	Layout.Rest.Listen()
	Mode("Hide", Watch.InCombat())
	Layout.Dock.ChangedAll()
end

function Layout.Exit(save)
	if not state.active then
		return
	end
	local restore = save == false and snapshot
	snapshot = nil
	Close()
	if restore then
		local entries = {}
		for key, entry in pairs(SavedLayout()) do
			if not Same(entry, restore[key]) then
				entries[key] = restore[key] or false
			end
		end
		for key, entry in pairs(restore) do
			if entries[key] == nil and not Same(entry, Entry(key)) then
				entries[key] = entry
			end
		end
		WriteEntries(entries)
	end
end

function Layout.Toggle()
	if state.active then
		Layout.Exit(true)
		return false
	end
	return Layout.Enter()
end

ns.Events.Register(SECTION, "ADDON_LOADED", function(_, name)
	if name == addonName and Store.IsLoaded() then
		ns.Events.Unregister(SECTION, "ADDON_LOADED")
		ResolveAll()
		Watch.Update()
		ApplyAll(true)
	end
end)

ns.Events.Register(SECTION, "PLAYER_LOGIN", function()
	ns.Events.Unregister(SECTION, "PLAYER_LOGIN")
	Watch.Sample()
	ResolveAll()
	Watch.Update()
	ApplyAll(true)
end)


local aspect, band, game = Scale.Aspect(), Scale.Band(), Scale.IsGame()

ns.Callbacks.Register("ScaleChanged", SECTION, function()
	local resolve = Scale.Aspect() ~= aspect or Scale.Band() ~= band
	local relift = not resolve and Scale.IsGame() ~= game and ns.Setup ~= nil
	aspect, band, game = Scale.Aspect(), Scale.Band(), Scale.IsGame()
	local changed = {}
	if resolve then
		Log("the " .. aspect .. " layout applies to elements at their defaults")
	elseif elements["databars.strip"] then
		Resolve(elements["databars.strip"])
	end
	if resolve or relift then
		for i = 1, #order do
			local el = elements[order[i]]
			if resolve or ns.Setup.Layouts.SlabLifts(el.key) then
				local s = el.settings
				local anchor, x, y, width, height, scale = s.anchor, s.x, s.y, s.width, s.height, s.scale
				Resolve(el)
				if s.anchor ~= anchor or s.x ~= x or s.y ~= y or s.width ~= width or s.height ~= height or s.scale ~= scale then
					changed[#changed + 1] = el.key
				end
			end
		end
		Watch.Update()
	end
	ApplyAll(true)
	for i = 1, #changed do
		ns.Callbacks.Fire("LayoutChanged", changed[i], "scale")
	end
	if state.active then
		Mode("Refresh")
	end
end)

local function Restyle()
	ResolveAll()
	Watch.Update()
	ApplyAll(true)
	for i = 1, #order do
		ns.Callbacks.Fire("LayoutChanged", order[i])
	end
end

ns.Callbacks.Register("ProfileChanged", SECTION, function()
	namedPositions = nil
	if state.active then
		snapshot = nil
		Close()
	end
	Restyle()
end)

local restyleQueued = false

local function QueuedRestyle()
	restyleQueued = false
	Restyle()
end

local function QueueRestyle()
	if restyleQueued then return end
	restyleQueued = true
	Combat.Queue(QueuedRestyle)
end

local function RestyleLifted()
	local lifted = {}
	for i = 1, #order do
		local el = elements[order[i]]
		if ns.Setup.Layouts.SlabLifts(el.key) then
			Resolve(el)
			lifted[#lifted + 1] = el
		end
	end
	Watch.Update()
	for i = 1, #lifted do
		ns.Call(Apply, lifted[i], true)
		ns.Callbacks.Fire("LayoutChanged", lifted[i].key)
	end
end

function Layout.ApplyNamed(positions, previous)
	Combat.Queue(function()
		if previous and namedPositions ~= previous or namedPositions == positions then return end
		if state.active then Layout.Exit(true) end
		namedPositions = positions
		Restyle()
	end)
end

function Layout.CapturePositions()
	local positions = {}
	for key, entry in pairs(SavedLayout()) do
		local place = {}
		for _, field in ipairs(PLACED) do place[field] = entry[field] end
		if next(place) then positions[key] = place end
	end
	for _, key in ipairs(order) do
		local el = elements[key]
		if not el.presetLink then
			positions[StoreKey(el, "anchor")] = { anchor = el.settings.anchor, x = el.settings.x, y = el.settings.y }
		end
	end
	return positions
end

ns.Callbacks.Register("ReadabilityChanged", SECTION, Restyle)

ns.Callbacks.Register("HudStyleChanged", SECTION, function()
	Restyle()
	if state.active then
		Mode("Refresh")
	end
end)

ns.Callbacks.Register("ModuleChanged", SECTION, function(_, name, on)
	if name == "DataBars" then
		if TopInset() ~= state.topInset then ApplyAll(true) end
	end
	Watch.Update()
	for i = 1, #order do
		local el = elements[order[i]]
		if el.module == name then
			ns.Call(Apply, el)
			if on and scaledRoots[el.frame] then RestyleSoon() end
			if state.active then
				Mode("Changed", el.key)
			end
		end
	end
	if name == "ActionBars" and ns.Setup then RestyleLifted() end
end)

ns.Callbacks.Register("SettingChanged", SECTION, function(_, module, key)
	if module == "ActionBars" and key == "extraBarsApplied" or key ~= "enabled" and ns.Setup and ns.Setup.Layouts.LiftSetting(module, key) then QueueRestyle() end
	local field = module == "ActionBars" and type(key) == "string" and key:match("^bar[45]%.(.+)$")
	if (field == "rows" or field == "perRow" or field == "buttons" or field == "size" or field == "spacing" or field == "split" or field == "enabled")
		and ns.Store.Module("ActionBars").extraBarsApplied ~= "off" then
		Combat.Queue(Restyle)
	end
	if module == SECTION and key == "preset" and Style() then
		if InCombatLockdown() then
			Combat.Queue(Restyle)
		else
			Restyle()
		end
	end
	if module == "DataBars" and (key == "strip.placement" or key == "strip.height" or key == "strip.enabled") then
		Restyle()
	end
	if module == SECTION and state.active then
		Mode("Refresh")
	end
end)

ns.DevTest.AddCheck("Layout", function()
	if type(RegisterStateDriver) ~= "function" or type(UnregisterStateDriver) ~= "function" then
		return false, format("%d elements; RegisterStateDriver is missing, so secure elements keep their own visibility", #order)
	end
	return true, format("%d elements registered; state drivers are available", #order)
end)
