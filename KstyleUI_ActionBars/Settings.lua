-- Settings.lua: the action bars' defaults and the schema the settings window builds the Action Bars page from.
local _, ns = ...

local K = KstyleUI
local L, Tokens = K.L, K.Tokens

local SIZE_MIN, SIZE_MAX = 16, 64
local SPACING_MAX = 16
local FADE_STEP = 0.05
local FONT_MIN, FONT_MAX = 6, 24
local HOTKEY_TEXT, COOLDOWN_TEXT = 12, 19
local PAGING_LETTERS = 255
local ON_BY_DEFAULT = { bar1 = true, bar2 = true, bar4 = true, bar5 = true, pet = true, stance = true }

ns.TEXTS = {
	{ key = "hotkey", role = "number", label = L["Keybind text"] },
	{ key = "count", role = "number", label = L["Count text"] },
	{ key = "macro", role = "caption", label = L["Macro name text"] },
	{ key = "cooldown", role = "number", label = L["Cooldown numbers"] },
}

local function Color(name)
	local r, g, b = Tokens.Color(name)
	return { r = r, g = g, b = b }
end

local function TextDefaults(out)
	out.desaturateCooldown, out.swipeOpacity, out.rarityBorder, out.moverOptions = false, ns.Socket.SWIPE_ALPHA, true, true
	out.placement = {}
	for _, spec in ipairs(ns.TEXTS) do out.placement[spec.key] = { anchor = "", x = 0, y = 0 } end
	return out
end

local function BarDefaults(def)
	local action = def.kind == "action"
	local grid = K.Setup.Layouts.Grid(def.element) or {}
	local out = {
		enabled = ON_BY_DEFAULT[def.key] == true,
		buttons = def.max,
		rows = action and (grid.rows or 1) or 0,
		perRow = action and math.ceil(def.max / (grid.rows or 1)) or 0,
		orientation = "HORIZONTAL",
		growth = grid.growth or "RIGHTDOWN",
		size = grid.size,
		spacing = action and (grid.spacing or Tokens.Size("actionGap")) or -1,
		fade = false,
		fadeAlpha = 0,
		visibility = "",
		visibilityBuilder = ns.VisibilityDefaults(),
		clickThrough = false,
		reverse = false,
		hotkey = true,
		cooldown = true,
		backing = false,
		panel = "",
	}
	if def.kind ~= "stance" then
		out.showEmpty = def.key ~= "bar4" and def.key ~= "bar5"
	end
	if action then
		out.count = true
		out.macro = false
		out.paging = ""
		out.split = "off"
	end
	if def.paged then
		out.pageForms = true
		out.pageStealth = true
		out.pagePossess = true
		out.pageKeys = true
	end
	return TextDefaults(out)
end

local defaults = {
	overlapBindings = false,
	safeDragging = true,
	hubNumber = true,
	hubBadge = true,
	editBar = "bar1",
	bindingHints = true,
	padGlyphs = true,
	accent = "quiet",
	accentColor = Color("accentDefault"),
	rangeColor = Color("hostile"),
	powerColor = Color(ns.Socket.TOKENS.cool),
	tooltips = "always",
	ranks = "ask",
	newSpells = "ask",
	tray = true,
	useTray = true,
	slab = true,
	slabApplied = "unset",
	slabPrevious = {},
	slabSeat = {},
	crest = true,
	extraBarsLayout = "off",
	extraBarsApplied = "off",
	extraBarsPrevious = {},
	trayColumn = true,
	quietSockets = true,
	backdropAlpha = 1,
	quietCooldown = true,
	readableCountdown = true,
	seatedCrest = true,
	crestTravel = true,
	crestJewels = true,
	crestJewelGlow = true,
	crestTide = true,
	crestMantle = true,
	crestPower = false,
	crestEnergy = false,
	crestHawks = true,
	totemBar = true,
	crestStorm = true,
	crestShout = true,
	crestOpening = true,
	crestEnrage = true,
	crestSeal = true,
	crestJudgement = true,
	crestJudged = true,
	crestVengeance = true,
	crestSlice = true,
	crestRupture = true,
	crestPoisons = true,
	crestCooldowns = true,
	crestTrinkets = true,
	crestUnleashed = true,
	crestPopoffs = true,
	crestHeat = true,
	crestThreat = true,
	crestHipLeft = true,
	crestHipRight = true,
	crestFootLeft = true,
	crestFootRight = true,
	crestRing = true,
	crestFire = true,
	crestFiveSecond = true,
	crestTankGlow = true,
	crestAspect = true,
	crestPet = true,
	crestTrueshot = true,
	crestTracking = true,
	crestRange = true,
	crestPetAbility = true,
	crestOrders = true,
	crestPotion = true,
	crestTranq = true,
	crestMark = true,
	crestSting = true,
	crestGust = true,
	crestRail = true,
	crestRailIcons = true,
	crestRailSeat1 = "",
	crestRailSeat2 = "",
	crestRailSeat3 = "",
	crestRailSeat4 = "",
	crestOrb = true,
	crestArmor = true,
	crestManaGem = true,
	crestShot = true,
	crestAutoShot = true,
	crestCounterspell = true,
	crestSchool = true,
	crestFrozen = true,
	crestYourSpell = true,
	crestCurse = true,
	crestConflagrate = true,
	crestStone = true,
	crestSpellLock = true,
	crestWard = true,
	crestClearcasting = true,
	crestTorments = true,
	crestWisps = true,
	crestDemon = true,
	crestHealthstone = true,
	crestTrance = true,
	crestInnerFire = true,
	crestPenance = true,
	crestShadowfiend = true,
	crestPain = true,
	crestSeeds = true,
	crestLeaves = true,
	crestSwiftmend = true,
	crestImbues = true,
	crestShock = true,
	crestAnkh = true,
	crestMend = true,
	crestPlague = true,
	crestDeath = true,
	crestSilence = true,
	crestOil = true,
	crestThird = true,
	crestGrowl = true,
	crestCharge = true,
	crestBite = true,
	crestBash = true,
	crestFlameShock = true,
	crestKill = true,
	crestLock = true,
	crestEmber = true,
	crestCast = true,
	crestSwing = true,
	crestGcdSpark = false,
	procTransitions = true,
	inputContinuity = true,
	bezelModels = true,
	text = {
		hotkey = { font = "", size = HOTKEY_TEXT, outline = "NONE" },
		count = { font = "", size = Tokens.Size("number"), outline = "NONE" },
		macro = { font = "", size = Tokens.Size("caption"), outline = "NONE" },
		cooldown = { font = "", size = COOLDOWN_TEXT, outline = "NONE" },
	},
}
for _, def in ipairs(ns.BARS) do
	defaults[def.key] = BarDefaults(def)
	if def.key == "bar3" then defaults[def.key].finished = true end
end
defaults.consumables = { enabled = true, attached = true, buttons = 12, visibility = "", rows = 2, size = 26, orientation = "HORIZONTAL", growth = "LEFTUP", spacing = 0, fade = false, fadeAlpha = 0, count = true, hotkey = false, cooldown = true, combat = true, idle = true, hideEmpty = true, other = true, backing = true, panel = "" }
defaults.consumables.perRow = math.ceil(defaults.consumables.buttons / defaults.consumables.rows)
defaults.consumables.visibilityBuilder = ns.VisibilityDefaults()
defaults.consumables.clickThrough, defaults.consumables.reverse = false, false
TextDefaults(defaults.consumables)
for _, kind in ipairs(ns.Consumables.kinds) do defaults.consumables[kind.key] = true end
ns.defaults = defaults
ns.CREST_PIECES = {
	"crestJewels", "crestHawks", "crestStorm", "crestShout", "crestOpening", "crestEnrage", "crestSeal", "crestJudgement", "crestJudged",
	"crestSlice", "crestRupture", "crestPoisons", "crestCooldowns", "crestTrinkets", "crestUnleashed", "crestPopoffs", "crestHeat",
	"crestThreat", "crestHipLeft", "crestHipRight", "crestFootLeft", "crestFootRight", "crestFiveSecond", "crestTankGlow", "crestRing",
	"crestFire", "crestAspect", "crestPet", "crestTrueshot", "crestTracking", "crestRange", "crestPetAbility", "crestOrders", "crestPotion",
	"crestTranq", "crestMark", "crestSting", "crestGust", "crestRail", "crestOrb", "crestArmor", "crestManaGem", "crestShot", "crestAutoShot",
	"crestCounterspell", "crestSchool", "crestFrozen", "crestYourSpell", "crestCurse", "crestConflagrate", "crestStone", "crestSpellLock",
	"crestWard", "crestClearcasting", "crestTorments", "crestWisps", "crestDemon", "crestHealthstone", "crestTrance", "crestImbues",
	"crestShock", "crestAnkh", "crestInnerFire", "crestPenance", "crestShadowfiend", "crestPain", "crestSeeds", "crestLeaves",
	"crestSwiftmend", "crestMend", "crestPlague", "crestDeath", "crestSilence", "crestOil", "crestThird", "crestGrowl", "crestCharge",
	"crestBite", "crestBash", "crestFlameShock", "crestKill", "crestTide", "crestMantle", "crestPower", "crestEnergy", "hubNumber", "hubBadge", "crestLock", "crestCast", "crestSwing",
	"crestGcdSpark",
}

function ns.BackdropAlpha()
	local alpha = K.Store.Module("ActionBars").backdropAlpha
	if ns.IsSecret(alpha) or type(alpha) ~= "number" then
		return 1
	end
	return math.max(0, math.min(1, alpha))
end

local function Copy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for key, child in pairs(value) do out[key] = Copy(child) end
	return out
end

local JOIN_FIELDS = { "size", "spacing", "rows", "perRow", "orientation", "growth", "split", "reverse", "showEmpty" }
local PLACE_FIELDS = { "anchor", "x", "y" }
local PLACE_SLACK = 0.01
local PAIR = { "bar1", "bar2" }

local function KeepPlace(entry)
	local out = {}
	for _, field in ipairs(PLACE_FIELDS) do out[field] = entry and entry[field] end
	return out
end

local function Fields(cfg)
	local out = {}
	for _, field in ipairs(JOIN_FIELDS) do out[field] = Copy(cfg[field]) end
	return out
end

local function Put(cfg, values)
	for _, field in ipairs(JOIN_FIELDS) do cfg[field] = Copy(values[field]) end
end

local function Swap(settings, medallions)
	local moved = false
	for _, key in ipairs(PAIR) do
		local kept, cfg = settings.slabPrevious[key], settings[key]
		if kept and medallions and kept.own then
			kept.settings = Fields(cfg)
			Put(cfg, kept.own)
			kept.own = nil
			moved = true
		elseif kept and not medallions and not kept.own then
			kept.own = Fields(cfg)
			Put(cfg, kept.settings)
			kept.settings = nil
			moved = true
		end
	end
	return moved
end

local function Detached(cfg, share, buttons, legacy)
	local _, _, _, _, cell, gap = K.Setup.Layouts.MedallionsGroup(K.Scale.Aspect())
	cfg.size, cfg.spacing = cell * share, gap * share
	if legacy then return end
	cfg.rows, cfg.perRow, cfg.orientation, cfg.growth, cfg.split = 1, buttons, "HORIZONTAL", "RIGHTDOWN", "off"
	cfg.reverse, cfg.showEmpty = false, true
end

local function ClearPlace(key)
	local styled = "medallions:actionbars." .. key
	local entry = K.Layout.Saved(styled)
	if entry and entry.anchor then
		for _, field in ipairs(PLACE_FIELDS) do entry[field] = nil end
		K.Layout.Save(styled, entry)
	end
end

local function ClearPlaces()
	for _, key in ipairs(PAIR) do ClearPlace(key) end
end

local function Unplace(settings, key)
	local kept = settings.slabPrevious
	local wrote = type(kept[key]) == "table" and kept[key].wrote
	if type(wrote) ~= "table" or kept.layout ~= K.Layout.Identity() then return end
	local entry = K.Layout.Saved("medallions:actionbars." .. key)
	for _, field in ipairs(PLACE_FIELDS) do
		if not entry or entry[field] ~= wrote[field] then return end
	end
	if K.Setup.Layouts.SlabSeated("actionbars." .. key, true) then
		local seat = settings.slabSeat[key]
		for _, field in ipairs(PLACE_FIELDS) do seat[field] = nil end
	end
	ClearPlace(key)
	kept[key].wrote = nil
end

local function Finite(value)
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function Release(settings, key)
	local layouts, class = K.Setup.Layouts, K.Scale.Aspect()
	local kept = settings.slabPrevious[key]
	local wrote = type(kept) == "table" and kept.wrote
	if type(wrote) ~= "table" or wrote.anchor ~= "BOTTOM" or not Finite(wrote.x) or not Finite(wrote.y) then return end
	if type(kept.place) ~= "table" or kept.place.anchor ~= nil then return end
	local element = "actionbars." .. key
	local link = K.Layout.Saved(element)
	if link and link.attachTo ~= nil and link.attachTo ~= "" then return end
	local at = K.Layout.Get(element)
	local width = layouts.ActionBarFootprint(class, element, "medallions")
	if not width or not at or not Finite(at.scale) or at.scale <= 0 then return end
	if math.abs(wrote.x) - width * at.scale / 2 >= layouts.MEDALLIONS_HUB_GAP / 2 - PLACE_SLACK then return end
	Unplace(settings, key)
end

function ns.ReleasePlaces()
	local settings = K.Store.Module("ActionBars")
	if settings.slabApplied ~= "detached" or settings.slab ~= false or K.HudStyle.Current() ~= "medallions" then return end
	if InCombatLockdown() then
		ns.settlePending = true
		ns.QueueApply()
		return
	end
	for _, key in ipairs(PAIR) do Release(settings, key) end
end

local EXTRA_BARS = { "bar1", "bar2", "bar4", "bar5" }

function ns.ApplyExtraBars()
	local settings = K.Store.Module("ActionBars")
	local wanted = settings.extraBarsLayout
	if wanted == settings.extraBarsApplied then return false end
	if InCombatLockdown() then
		ns.QueueApply()
		return false
	end
	local layouts, aspect = K.Setup.Layouts, K.Scale.Aspect()
	if wanted ~= "off" and not layouts.EXTRA_BAR_KINDS[wanted] then return false end
	local main, preset = layouts.ExtraBarsMain(wanted, aspect)
	local positions = K.Store.Layout()
	local previous = settings.extraBarsPrevious
	local fresh, reshaped = settings.extraBarsApplied == "off", main ~= nil
	local held = {}
	for _, key in ipairs(EXTRA_BARS) do
		local element = "actionbars." .. key
		local upper = key == "bar4" or key == "bar5"
		if key == "bar4" then preset = layouts.ExtraBarsPreset(wanted, aspect) end
		local fields = upper and preset or not upper and main
		local kept = not upper and (fields or previous[key]) and settings.slabPrevious[key]
		if kept then
			local now = kept.own
			if kept.settings then
				now = Fields(settings[key])
				Put(settings[key], kept.settings)
			end
			held[key] = { kept = kept, detached = now, earlier = previous[key] and previous[key].detached }
		end
		if fields then
			if fresh or not previous[key] then
				previous[key] = { settings = Copy(settings[key]), detached = held[key] and Copy(held[key].detached) }
				if upper then previous[key].position, previous[key].styled = Copy(positions[element]), Copy(positions["medallions:" .. element]) end
			end
			for field, value in pairs(fields) do settings[key][field] = value end
			if upper then positions["medallions:" .. element] = nil end
		elseif previous[key] then
			settings[key] = Copy(previous[key].settings)
			for field, value in pairs(defaults[key]) do if settings[key][field] == nil then settings[key][field] = Copy(value) end end
			if upper then
				positions[element] = Copy(previous[key].position)
				positions["medallions:" .. element] = Copy(previous[key].styled)
			else
				reshaped = true
			end
			previous[key] = nil
		end
	end
	local grid = layouts.Grid("actionbars.bar1")
	local share = (settings.bar1.size or grid.size) / grid.size
	for _, key in ipairs(PAIR) do
		local hold = held[key]
		if hold then
			local cfg, detached = settings[key], hold.earlier
			if main or not detached then
				detached = Fields(cfg)
				Detached(detached, share, cfg.buttons)
				if not main then Unplace(settings, key) end
			end
			if hold.kept.settings then
				hold.kept.settings = Fields(cfg)
				Put(cfg, detached)
			else
				hold.kept.own = detached
			end
		end
	end
	local was = settings.extraBarsApplied
	settings.extraBarsApplied = wanted
	if preset and reshaped then
		for _, key in ipairs({ "bar1", "bar2" }) do
			if ns.bars[key] then ns.bars[key]:Apply(true) end
		end
	end
	if wanted == "rows" or wanted == "fives" then
		for i, key in ipairs({ "bar4", "bar5" }) do
			local parent = i == 1 and "actionbars.bar1" or "actionbars.bar2"
			local lower = wanted == "fives" and positions["medallions:" .. parent] or wanted == "rows" and K.Layout.Get(parent)
			local scale = type(lower) == "table" and lower.scale
			positions["medallions:actionbars." .. key] = scale and { scale = scale } or nil
		end
	end
	if not preset then settings.extraBarsPrevious = {} end
	K.Callbacks.Fire("SettingChanged", "ActionBars", "extraBarsApplied", wanted, was)
	return wanted
end

function ns.ApplyJoin(legacy)
	local settings = K.Store.Module("ActionBars")
	local layouts = K.Setup.Layouts
	local medallions = K.HudStyle.Current() == "medallions"
	local joined, applied = settings.slab ~= false, layouts.SlabJoined(settings)
	local due = medallions and (legacy or joined ~= applied)
	if InCombatLockdown() then
		if due or next(settings.slabPrevious) then ns.QueueApply() return nil end
		return false
	end
	local moved = Swap(settings, medallions)
	if not due then
		if moved then K.Callbacks.Fire("SettingChanged", "ActionBars", "slabApplied", applied) end
		return false
	end
	local previous, places = settings.slabPrevious, {}
	local layout = K.Layout.Identity()
	local restore = joined and layout ~= nil and previous.layout == layout
	local grid = layouts.Grid("actionbars.bar1")
	local share = legacy and 1 or (settings.bar1.size or grid.size) / grid.size
	if not joined and not legacy then
		for _, key in ipairs(PAIR) do
			if ns.bars[key] then ns.bars[key]:Apply(true) end
		end
		previous.crest = ns.Slab.KeepCrest()
	end
	local seated = {}
	if not joined then
		for _, key in ipairs(PAIR) do seated[key] = layouts.SlabSeated("actionbars." .. key) or nil end
		previous.layout, settings.slabSeat = layout, {}
	end
	for _, key in ipairs(PAIR) do
		local cfg, styled = settings[key], "medallions:actionbars." .. key
		local kept = previous[key]
		if joined and kept then
			Put(cfg, kept.settings)
			if restore then
				local entry = K.Layout.Saved(styled) or {}
				for _, field in ipairs(PLACE_FIELDS) do entry[field] = kept.place[field] end
				K.Layout.Save(styled, entry)
			end
		elseif not joined then
			previous[key] = { settings = Fields(cfg), place = KeepPlace(K.Layout.Saved(styled)) }
			Detached(cfg, share, cfg.buttons, legacy)
			if not legacy then places[key] = KeepPlace(K.Layout.Get("actionbars." .. key)) end
		end
	end
	if joined then
		settings.slabPrevious = {}
		for _, key in ipairs(PAIR) do
			local extra = settings.extraBarsPrevious[key]
			if extra then extra.detached = nil end
		end
	end
	settings.slabApplied = joined and "joined" or "detached"
	K.Callbacks.Fire("SettingChanged", "ActionBars", "slabApplied", joined)
	for key, place in pairs(places) do
		local element = "actionbars." .. key
		local now = K.Layout.Get(element)
		if place.anchor and now and (now.anchor ~= place.anchor or math.abs(now.x - place.x) > PLACE_SLACK or math.abs(now.y - place.y) > PLACE_SLACK) then
			K.Layout.Update(element, place)
			previous[key].wrote = place
		end
	end
	if next(seated) then
		local kept = { layout = layout }
		for key in pairs(seated) do kept[key] = layouts.SlabSeat(key) end
		settings.slabSeat = kept
		K.Callbacks.Fire("SettingChanged", "ActionBars", "slabApplied", false)
	end
	return true, joined and (restore and "restored" or "other")
end

function ns.SettleJoin(seat)
	if not ns.running then return end
	if InCombatLockdown() then
		if not seat then
			ns.settlePending = true
			ns.QueueApply()
		end
		return
	end
	if not seat then ns.settlePending = nil end
	if K.HudStyle.Current() ~= "medallions" then return end
	local settings = K.Store.Module("ActionBars")
	if seat then
		if ns.Slab.Lined() == false then
			if seat == "restored" then ClearPlaces() end
			local attached = false
			for _, key in ipairs(PAIR) do
				local to = K.Setup.Layouts.SlabSeat(key).attachTo
				attached = attached or to ~= nil and to ~= ""
			end
			if seat ~= "restored" or attached then
				local kept = { layout = K.Layout.Identity() }
				for _, key in ipairs(PAIR) do kept[key] = K.Setup.Layouts.SlabSeat(key) end
				settings.slabSeat = kept
			end
			K.Callbacks.Fire("SettingChanged", "ActionBars", "slabApplied", true)
		end
		return
	end
	if settings.slabApplied == "detached" and settings.slab == false then
		for _, key in ipairs(PAIR) do Release(settings, key) end
	end
	if settings.slabApplied ~= "unset" or settings.slab ~= false then return end
	local covered = ns.Slab.Covered()
	if covered == true then
		ns.ApplyJoin(true)
		return true
	elseif covered == false then
		settings.slabApplied = "detached"
	end
end

local function Label(def)
	local element = K.Setup and K.Setup.Layouts and K.Setup.Layouts.Element(def.element)
	return element and element.label or def.key
end
ns.Label = Label

local function FontOptions()
	local out = { { value = "", label = L["Interface font"] } }
	local media = K.Widgets.MediaOptions and K.Widgets.MediaOptions("font") or {}
	for _, option in ipairs(media) do
		out[#out + 1] = option
	end
	return out
end

local OUTLINE_OPTIONS = {
	{ value = "NONE", label = L["Soft shadow"] },
	{ value = "OUTLINE", label = L["Thin outline"] },
	{ value = "THICK", label = L["Thick outline"] },
}
local ORIENTATION_OPTIONS = {
	{ value = "HORIZONTAL", label = L["Along rows first"] },
	{ value = "VERTICAL", label = L["Down columns first"] },
}
local SPLIT_OPTIONS = {
	{ value = "on", label = L["Always"] },
	{ value = "off", label = L["Never"] },
}
local GROWTH_OPTIONS = {
	{ value = "RIGHTDOWN", label = L["Right, then down"] },
	{ value = "RIGHTUP", label = L["Right, then up"] },
	{ value = "LEFTDOWN", label = L["Left, then down"] },
	{ value = "LEFTUP", label = L["Left, then up"] },
}

local TEXT_ANCHORS = {
	{ value = "", label = L["Current style"] },
	{ value = "TOPLEFT", label = L["Top left"] }, { value = "TOP", label = L["Top centre"] }, { value = "TOPRIGHT", label = L["Top right"] },
	{ value = "LEFT", label = L["Left centre"] }, { value = "CENTER", label = L["Centre"] }, { value = "RIGHT", label = L["Right centre"] },
	{ value = "BOTTOMLEFT", label = L["Bottom left"] }, { value = "BOTTOM", label = L["Bottom centre"] }, { value = "BOTTOMRIGHT", label = L["Bottom right"] },
}

local function Editing(key)
	return function(settings)
		return settings.editBar == key
	end
end

local function VisibilityRows(add, key)
	local function Advanced(settings) return ns.ParseVisibility(settings[key].visibility) == nil end
	add({ type = "header", label = L["Visibility conditions"] })
	add({ type = "note", label = L["Any ticked condition matches. The builder writes Custom visibility below. Clear an advanced macro to use it."] })
	add({ type = "dropdown", key = key .. ".visibilityBuilder.mode", label = L["When a condition matches"],
		help = L["Show or hide this bar when any ticked condition matches."], disableWhen = Advanced,
		options = { { value = "show", label = L["Show"] }, { value = "hide", label = L["Hide"] } } })
	for _, condition in ipairs(ns.VISIBILITY_CONDITIONS) do
		add({ type = "toggle", key = key .. ".visibilityBuilder." .. condition[1], label = condition[3],
			help = L["Adds this condition to Custom visibility."], disableWhen = Advanced })
	end
	add({ type = "text", key = key .. ".visibility", label = L["Custom visibility"], help = L["Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules."], maxLetters = PAGING_LETTERS })
	add({ type = "note", label = L["Bind Toggle Action Bar in Blizzard's Key Bindings under KstyleUI."] })
end

local function Shape(key, part)
	return function(value)
		local cfg = value ~= 0 and K.Store.IsLoaded() and ns.Config(key)
		if type(cfg) ~= "table" or cfg.perRow == 0 or cfg.rows == 0 then return value end
		local perRow, rows = cfg.perRow, cfg.rows
		if part == 1 then perRow = value else rows = value end
		return (select(part, K.Setup.Layouts.BarShape(cfg.buttons, perRow, rows, cfg.orientation)))
	end
end

local function BarRows(schema, def)
	local key = def.key
	local editing = Editing(key)
	local scope = { key = "editBar", value = key }
	local function add(row)
		row.showWhen = row.showWhen or editing
		local shown = row.showWhen
		if row.type ~= "header" and row.key ~= key .. ".enabled" then
			row.showWhen = function(settings) return shown(settings) and settings[key].enabled end
		end
		if key == "bar1" or key == "bar2" then
			local field = row.key and row.key:match("%.(.+)$")
			if field == "perRow" or field == "rows" or field == "orientation" or field == "growth" or field == "spacing" or field == "split" or field == "showEmpty" or field == "backing" or field == "reverse" then
				row.showWhen = function(settings) return editing(settings) and settings[key].enabled and not (K.HudStyle.Current() == "medallions" and settings.slab ~= false) end
			end
		end
		if key == "consumables" and row.key and row.key:find(".placement.", 1, true) then
			row.disableWhen = function()
				local _, size = K.Setup.Layouts.ConsumableGrid()
				return size < 30
			end
		end
		row.scope = scope
		schema[#schema + 1] = row
	end
	add({ type = "header", label = Label(def) })
	local help = key == "bar3" and L["Turns this bar on or off. Beside the party frames it lowers the largest HUD size."] or L["Turns this bar on or off."]
	add({ type = "toggle", key = key .. ".enabled", label = L["Show this bar"], help = help })
	if key == "bar3" then add({ type = "toggle", key = "bar3.finished", label = L["Finished third bar"], help = L["Seats bar 3 clear of the HUD, with a Medallions slab. Off restores its old place and finish."] }) end
	if key == "bar1" or key == "bar2" then
		add({ type = "note", label = L["The slab joins bars 1 and 2 into one row each, with fixed spacing and backing. Turn off Join bars 1 and 2 in the slab above to unlock buttons per row, rows, spacing, growth and split. Button size scales both sides."], showWhen = function(settings) return editing(settings) and K.HudStyle.Current() == "medallions" and settings.slab ~= false end })
		add({ type = "note", label = L["The slab fixes button order. Turn it off above to reverse these bars."], showWhen = function(settings) return editing(settings) and K.HudStyle.Current() == "medallions" and settings.slab ~= false end })
	end
	add({ type = "slider", key = key .. ".buttons", label = L["Buttons"], help = L["How many buttons the bar shows."], min = 1, max = def.max, step = 1 })
	local fixed = def.kind == "action" or def.kind == "consumable"
	add({ type = "slider", key = key .. ".perRow", label = L["Buttons per row"], help = fixed and L["How many buttons each row holds. A shorter last row takes the rest."] or L["How many buttons each row holds. 0 keeps the HUD style's default."], min = fixed and 1 or 0, max = def.max, step = 1, shown = Shape(key, 1) })
	add({ type = "slider", key = key .. ".rows", label = L["Rows"], help = fixed and L["Follows Buttons per row. Drag it to pick a row count."] or L["Follows Buttons per row. Drag it to pick a row count. 0 keeps the HUD style's default."], min = fixed and 1 or 0, max = def.max, step = 1, shown = Shape(key, 2) })
	add({ type = "dropdown", key = key .. ".orientation", label = L["Fill order"], help = L["Whether buttons fill each row or each column first."], options = ORIENTATION_OPTIONS })
	add({ type = "dropdown", key = key .. ".growth", label = L["Growth"], help = L["The direction the buttons grow from the first one."], options = GROWTH_OPTIONS })
	add({ type = "toggle", key = key .. ".reverse", label = L["Reverse button order"], help = L["Places the first slot at the other end. Each key stays bound to its original slot."] })
	add({ type = "slider", key = key .. ".size", label = L["Button size"], help = L["The size of each button."], min = SIZE_MIN, max = SIZE_MAX, step = 0.1 })
	add({ type = "slider", key = key .. ".spacing", label = L["Spacing"], help = def.kind == "action" and L["The gap between buttons."] or L["The gap between buttons. -1 keeps the HUD style's default spacing."], min = def.kind == "action" and 0 or -1, max = SPACING_MAX, step = 0.1 })
	if def.kind == "action" then
		add({ type = "dropdown", key = key .. ".split", label = L["Split in two"], help = L["Parts each row into two halves with a gap between them."], options = SPLIT_OPTIONS })
	end
	if def.kind ~= "stance" and def.kind ~= "consumable" then
		add({ type = "toggle", key = key .. ".showEmpty", label = L["Show empty buttons"], help = L["Shows slots with no action as empty tiles."] })
	end
	add({ type = "toggle", key = key .. ".backing", label = L["Backing strip"], help = L["Draws a strip of smoked glass behind the bar's buttons."] })
	do
		add({ type = "dropdown", key = key .. ".panel", label = L["Panel"], help = L["The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode."],
			showWhen = function(settings)
				return editing(settings) and K.HudStyle.Current() == "medallions" and not ((key == "bar1" or key == "bar2") and K.Setup.Layouts.SlabJoined(settings))
			end,
			options = function(all)
				local out = { { value = "fit", label = L["Fits the buttons"] }, { value = "free", label = L["Free size"] }, { value = "none", label = L["None"] } }
				local cfg = K.Store.IsLoaded() and K.Store.Module("ActionBars")
				if all then
					out[4] = { value = "", label = L["Fits the buttons"] }
				elseif cfg and cfg[key].panel == "" then
					local default = ns.Slab.PanelDefault(key, cfg)
					for _, option in ipairs(out) do
						if option.value == default then option.value = "" end
					end
				end
				return out
			end })
	end
	add({ type = "toggle", key = key .. ".clickThrough", label = L["Click through"], help = L["Ignores the mouse while keys still work. Move the bar with its Layout Mode handle."] })
	add({ type = "toggle", key = key .. ".fade", label = L["Fade until hovered"], help = L["Fades the bar until the pointer is over it."] })
	add({
		type = "slider", key = key .. ".fadeAlpha", label = L["Faded opacity"], help = L["How visible the bar stays while faded."],
		min = 0, max = 1, step = FADE_STEP,
		showWhen = function(settings)
			return settings.editBar == key and settings[key].fade
		end,
	})
	add({ type = "toggle", key = key .. ".hotkey", label = L["Keybind text"], help = def.kind == "consumable" and L["Shows the bound key. Below 30 units, it shows only when Count text is off."] or L["Shows the key bound to each button."] })
	if def.kind == "action" or def.kind == "consumable" then
		add({ type = "toggle", key = key .. ".count", label = L["Count text"], help = L["Shows item counts and spell charges."] })
		if def.kind == "action" then add({ type = "toggle", key = key .. ".macro", label = L["Macro names"], help = L["Shows the name of each macro."] }) end
	end
	add({ type = "toggle", key = key .. ".cooldown", label = L["Cooldown numbers"], help = L["Shows the time left on each cooldown."] })
	add({ type = "toggle", key = key .. ".desaturateCooldown", label = L["Desaturate on cooldown"], help = L["Greys icons during real cooldowns, keeping the global cooldown in colour."] })
	add({ type = "slider", key = key .. ".swipeOpacity", label = L["Swipe opacity"], help = L["Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer."], min = 0, max = 1, step = FADE_STEP })
	if def.kind == "action" then
		add({ type = "toggle", key = key .. ".rarityBorder", label = L["Item quality borders"], help = L["Colours the border of buttons holding an uncommon or better item."] })
	end
	add({ type = "toggle", key = key .. ".moverOptions", label = L["Double-click mover for settings"], help = L["Opens this bar in Options from Layout Mode. Click selects; right-click resets."] })
	if def.kind == "consumable" then add({ type = "note", label = L["Below 30 units, consumables keep count and cooldown apart."], showWhen = function(settings) return editing(settings) and settings[key].enabled and select(2, K.Setup.Layouts.ConsumableGrid()) < 30 end }) end
	for _, spec in ipairs(ns.TEXTS) do
		if spec.key == "hotkey" or spec.key == "cooldown" or spec.key == "count" and (def.kind == "action" or def.kind == "consumable") or spec.key == "macro" and def.kind == "action" then
			local path = key .. ".placement." .. spec.key
			add({ type = "header", label = spec.label })
			add({ type = "dropdown", key = path .. ".anchor", label = L["Text position"], help = L["Current style keeps the usual position. Offsets move text within the button."], options = TEXT_ANCHORS })
			add({ type = "slider", key = path .. ".x", label = L["Horizontal offset"], help = L["Moves the text horizontally."], min = -12, max = 12, step = 1 })
			add({ type = "slider", key = path .. ".y", label = L["Vertical offset"], help = L["Moves the text vertically."], min = -12, max = 12, step = 1 })
		end
	end
	if def.kind == "consumable" then
		for _, option in ipairs({ { "attached", L["Attach to the player frame"] }, { "combat", L["Show in combat"] }, { "idle", L["Show out of combat"] }, { "hideEmpty", L["Hide when empty"] }, { "other", L["Other usable consumables"] } }) do
			add({ type = "toggle", key = key .. "." .. option[1], label = option[2], help = L["Controls when and where consumables appear."],
				disableWhen = (option[1] == "combat" or option[1] == "idle") and function(settings) return settings[key].visibility ~= "" end or nil })
		end
		for _, kind in ipairs(ns.Consumables.kinds) do add({ type = "toggle", key = key .. "." .. kind.key, label = kind.label, help = L["Shows the best carried item of this kind."] }) end
	end
	VisibilityRows(add, key)
	if def.paged then
		local function Custom(settings)
			return settings[key].paging ~= ""
		end
		add({ type = "header", label = L["Paging"] })
		add({ type = "toggle", key = key .. ".pageForms", label = L["Stances and forms"], help = L["Swaps the bar when you change stance or form."], disableWhen = Custom })
		add({ type = "toggle", key = key .. ".pageStealth", label = L["Stealth"], help = L["Swaps the bar while you are stealthed or prowling."], disableWhen = Custom })
		add({ type = "toggle", key = key .. ".pagePossess", label = L["Possess and vehicles"], help = L["Shows possess, vehicle and override actions on this bar."], disableWhen = Custom })
		add({ type = "toggle", key = key .. ".pageKeys", label = L["Page keys"], help = L["Follows the keys that change the action page."], disableWhen = Custom })
	end
	if def.kind == "action" then
		add({
			type = "text", key = key .. ".paging", label = L["Custom paging"], maxLetters = PAGING_LETTERS,
			help = L["Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above."],
		})
	end
end

local function CrestBuilt(settings)
	return ns.Slab.Builds(settings)
end

local function Seated(settings)
	return ns.Slab.Pieces(settings) or CrestBuilt(settings) and settings.crestTravel ~= false
end

local function JewelsBuilt(settings)
	return ns.Slab.Pieces(settings) and ns.SlabJewels.Jeweled(ns.class)
end

local function Crest(key, label, help)
	return { type = "toggle", key = key, label = label, help = help, showWhen = function() return ns.SlabTrackers.Has(key) end }
end

function ns.CrestPieceRows()
	return {
			{ type = "toggle", key = "crestJewels", label = L["Crest resource jewels"], help = L["Lights combo points, holy power or soul shards as jewels on the Medallions crest ring."], showWhen = JewelsBuilt },
			{ type = "toggle", key = "crestHawks", label = L["Hawk perches"], help = L["Shows each Summon Hawk hawk and its time left as a perch on the Medallions crest ring."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "crestStorm", label = L["Lightning Shield on the crest"], help = L["Shows each Lightning Shield charge as a storm orb circling the Medallions crest."], showWhen = function() return ns.class == "SHAMAN" and K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "crestShout", label = L["Battle Shout on the crest"], help = L["Shows Battle Shout and its time left as a medal on the crest's left shoulder."], showWhen = function() return ns.class == "WARRIOR" end },
			{ type = "toggle", key = "crestOpening", label = L["Openings on the crest"], help = L["Lights the crest's right shoulder while Execute, Overpower, Revenge or Victory Rush is usable."], showWhen = function() return ns.class == "WARRIOR" end },
			{ type = "toggle", key = "crestEnrage", label = L["Enrage on the crest"], help = L["Burns the crest's inner rim while Enrage, Bloodrage or Berserker Rage is up."], showWhen = function() return ns.class == "WARRIOR" end },
			{ type = "toggle", key = "crestSeal", label = L["Seal on the crest"], help = L["Shows your Seal and its time left in a medal above the crest."], showWhen = function() return ns.class == "PALADIN" end },
			{ type = "toggle", key = "crestJudgement", label = L["Judgement on the crest"], help = L["Shows Judgement's cooldown as a medal on the crest's left shoulder."], showWhen = function() return ns.class == "PALADIN" end },
			{ type = "toggle", key = "crestJudged", label = L["Judged target on the crest"], help = L["Shows your Judgement on the target and its time left on the crest's right shoulder."], showWhen = function() return ns.class == "PALADIN" end },
			{ type = "toggle", key = "crestSlice", label = L["Slice and Dice on the crest"], help = L["Shows Slice and Dice and its time left as a medal on the crest's left shoulder."], showWhen = function() return ns.class == "ROGUE" end },
			{ type = "toggle", key = "crestRupture", label = L["Rupture on the crest"], help = L["Shows your Rupture or Garrote on the target and its time left on the crest's right shoulder."], showWhen = function() return ns.class == "ROGUE" end },
			{ type = "toggle", key = "crestPoisons", label = L["Poison vials"], help = L["Shows a vial per weapon on the crest's lower ring that drains with its poison."], showWhen = function() return ns.class == "ROGUE" end },
			{ type = "toggle", key = "crestCooldowns", label = L["Cooldowns on the crest"], help = L["Burns your newest major cooldown round the crest's rim and shows each one running as an icon."], showWhen = function() return ns.SlabTrackers.Has("crestCooldowns") end },
			{ type = "toggle", key = "crestTrinkets", label = L["Trinkets on the crest"], help = L["Shows each equipped trinket with a use effect beside the crest's cooldowns, its cooldown draining."], showWhen = function() return ns.SlabTrackers.Has("crestTrinkets") end },
			{ type = "toggle", key = "crestUnleashed", label = L["Unleashed"], help = L["Sets the crest ablaze while a major cooldown burns: fire round the ring and blazing runes."], showWhen = function(settings) return settings.crestCooldowns ~= false and ns.SlabTrackers.Has("crestCooldowns") end },
			Crest("crestPopoffs", L["Signature pop-offs"], L["Raises your signature moments, such as Power Infusion or Stealth, off the crest while they last."]),
			{ type = "toggle", key = "crestHeat", label = L["Rising heat"], help = L["Warms a halo on the crest, or the glow under your pips, a step with each point or stack."], showWhen = function() return ns.class ~= "PALADIN" and ns.class ~= "WARLOCK" end },
			{ type = "toggle", key = "crestThreat", label = L["Threat on the crest"], help = L["Lights a gem on the crest's top band while you hold the target's threat; its fill is your threat."], showWhen = function() return ns.SlabTrackers.Has("crestThreat") end },
			{ type = "toggle", key = "crestHipLeft", label = L["Crest left hip"], help = L["Your main strike's cooldown, or anyone's Thunder Clap in Defensive Stance, on the crest's left."], showWhen = function() return ns.SlabTrackers.Has("crestHipLeft") end },
			{ type = "toggle", key = "crestHipRight", label = L["Crest right hip"], help = L["Your stance's or spec's key buff or strike, such as Flurry or Shield Block, on the crest's right."], showWhen = function() return ns.SlabTrackers.Has("crestHipRight") end },
			{ type = "toggle", key = "crestFootLeft", label = L["Crest left foot"], help = L["Shows your interrupt's cooldown beside the crest's level badge, on the left."], showWhen = function() return ns.SlabTrackers.Has("crestFootLeft") end },
			{ type = "toggle", key = "crestFootRight", label = L["Crest right foot"], help = L["Shows your charge, taunt, threat or spec piece beside the crest's level badge, on the right."], showWhen = function() return ns.SlabTrackers.Has("crestFootRight") end },
			{ type = "toggle", key = "crestFiveSecond", label = L["Five-second rule on the crest"], help = L["After a mana spell, a ring round the crest's level badge counts down the five seconds."], showWhen = function() return ns.SlabTrackers.Has("crestFiveSecond") end },
			{ type = "toggle", key = "crestTankGlow", label = L["Tank glow on the crest"], help = L["Lights the crest in gold while you hold the target's threat as a tank."], showWhen = function() return ns.SlabTrackers.Has("crestTankGlow") end },
			{ type = "toggle", key = "crestRing", label = L["Crest inner ring"], help = L["Shows your spec's timer round the crest's inner rim, such as Holy Shield, Vengeance or Venom."], showWhen = function() return ns.SlabTrackers.Has("crestRing") end },
			{ type = "toggle", key = "crestFire", label = L["Empowered strike fire"], help = L["Burns the crest's inner rim while Remorseless, Ghostly Strike's opener or Poised is up."], showWhen = function() return ns.SlabTrackers.Has("crestFire") end },
			{ type = "toggle", key = "crestAspect", label = L["Aspect sigil"], help = L["Shows your Aspect, grey steel when none is up; Raptor Strike's cooldown before you learn one."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestPet", label = L["Pet light"], help = L["Your pet's health and focus; a haunch asks for food, a hound to be called. Arcane Shot first."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestTrueshot", label = L["Trueshot Aura sigil"], help = L["Shows Trueshot Aura on the crest's upper left, gold while it is up and grey steel when it is not."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestTracking", label = L["Tracking compass"], help = L["With Improved Tracking, lights a compass gold when your tracking matches a hostile target's type."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestRange", label = L["Range ring"], help = L["Rings the crest's emblem gilt when only melee reaches the target, red when nothing does."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestPetAbility", label = L["Pet ability perch"], help = L["Your pet's family ability cooling down, ringed while its debuff or Furious Howl runs."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestOrders", label = L["Pet orders"], help = L["Lights Growl red when its autocast is wrong for solo or group, or the pet hits another target."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestPotion", label = L["Potion pendant"], help = L["Hangs your best healing or mana potion on the crest, dim while potions cool down."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestTranq", label = L["Tranquilizing Shot"], help = L["Sits Tranquilizing Shot at the crest's lower left, lit gold when ready and dim while it cools."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestMark", label = L["Hunter's Mark reticle"], help = L["Closes a red reticle on the crest's left band while your target carries Hunter's Mark."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestSting", label = L["Sting fuse"], help = L["Burns your Sting's own mark down over its time while your target carries it."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestGust", label = L["Quick Shots gust"], help = L["Sends a gust round the crest while Quick Shots lasts, or Rapid Fire when the rail does not seat it."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestRail", label = L["Cooldown rail"], help = L["Your tree's major abilities and trinket over the crest, others beside; a buff rises to the crown."], showWhen = function() return ns.SlabRail.data ~= nil end },
			{ type = "toggle", key = "crestOrb", label = L["Power orb"], help = ({ HUNTER = L["Fills as your great cooldown returns or with Expose Prey's window, and lights your procs inside."],
				ROGUE = L["Fills a poison vial as your tree's great cooldown returns, and lights your procs inside it."],
				PALADIN = L["Fills as your great cooldown returns or with your Vengeance stacks, and lights your procs inside."],
				WARLOCK = L["Fills as Amplify Curse returns or with Decimation, Flame and Shadow, and lights your procs inside."],
				DRUID = L["Fills with Eclipse's charges, Tiger's Fury or your great cooldown, and lights your procs inside."],
				PRIEST = L["Fills a halo as your great cooldown returns or with Shadow Weaving, and lights Holy's procs inside."] })[ns.class or select(2, UnitClass("player"))]
				or L["Fills the crest's opening as your tree's great cooldown returns, and lights your procs inside it."], showWhen = function() return ns.SlabOrb.CLASSES[ns.class] ~= nil end },
			{ type = "toggle", key = "crestArmor", label = L["Armor mist"], help = L["Shows your Frost, Ice or Mage Armor and its time left on the crest, grey steel when none is up."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestManaGem", label = L["Hanging mana gem"], help = L["Shows your mana gem lit, cooling or gone; Arcane Intellect and its time before you conjure one."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestShot", label = L["Ready shots"], help = L["Lights Counterattack or Mongoose Bite when usable, else Aimed Shot or Multi-Shot when ready."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestAutoShot", label = L["Auto Shot ring"], help = L["Drains a ring round the crest over each Auto Shot or swing, amber on low ammo, red when out."], showWhen = function() return ns.class == "HUNTER" end },
			{ type = "toggle", key = "crestCounterspell", label = L["Counterspell blade"], help = L["Charges Counterspell's blade and flares it when ready; Fire Blast's orb before you learn it."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestSchool", label = L["School light"], help = L["Times Fire Vulnerability or Winter's Chill as your talents use, else Arcane Wrath's cooldown."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestFrozen", label = L["Frost on the ring"], help = L["Times your Frost Nova or Frostbite on the target; your Frostbolt's chill before Frost Nova."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestYourSpell", label = L["Spell fuse"], help = L["Times your fire damage, your chill or your Polymorph on the target, as your talents use."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestCurse", label = L["Curse fuse"], help = L["Burns your Curse's own mark down over its time on the target."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestConflagrate", label = L["Conflagrate jewel"], help = L["Refills a jewel over Conflagrate's cooldown and flares when it is ready."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestStone", label = L["Weapon stone jewel"], help = L["Drains a jewel with the Spellstone or Firestone on your weapon; dark when it is missing."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestSpellLock", label = L["Spell Lock blade"], help = L["Lights your Felhunter's Spell Lock when ready; Death Coil's cooldown without one."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestWard", label = L["Ward ring"], help = L["Drains a frost ring round the crest over Ice Barrier, Mana Shield or a ward."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestClearcasting", label = L["Clearcasting blaze"], help = L["Blazes the crest's bezel until your free spell is cast."], showWhen = function() return ns.class == "MAGE" end },
			{ type = "toggle", key = "crestTorments", label = L["Torment spires"], help = L["Burns a spire down over each of your Corruption, Bane, Immolate and Siphon Life on the target."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestWisps", label = L["Soul wisps"], help = L["Circles one wisp round the crest emblem for each Soul Shard in your bags, up to five."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestDemon", label = L["Demon light"], help = L["Lights your demon's health and sigil or your Demonic Sacrifice; with no demon, your armor."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestHealthstone", label = L["Hanging Healthstone"], help = L["Shows your Healthstone lit, cooling or gone; Demon Skin and its time before you make one."], showWhen = function() return ns.class == "WARLOCK" end },
			{ type = "toggle", key = "crestTrance", label = L["Shadow Trance blaze"], help = L["Burns the crest's ring violet until your instant Shadow Bolt is cast."], showWhen = function() return ns.class == "WARLOCK" end },
			Crest("crestImbues", L["Weapon imbues on the crest"], L["Shows each weapon's imbue as a rune stone in the crest ring, lit in its element's colour."]),
			Crest("crestShock", L["Shock cooldown on the crest"], L["Dims the crest emblem under a sweep while your shocks cool down, then sparks."]),
			Crest("crestAnkh", L["Reincarnation on the crest"], L["Shows Reincarnation cooling down and ready on the crest's right foot, greyed without an Ankh."]),
			Crest("crestInnerFire", L["Inner Fire on the crest"], L["Shows Inner Fire's charges as four flames and a halo inside the crest ring."]),
			Crest("crestPenance", L["Penance on the crest"], L["Shows Penance, or Mind Blast, charging and ready as a figure on the crest's left shoulder."]),
			Crest("crestShadowfiend", L["Shadowfiend and Shadowform on the crest"], L["Shows Shadowfiend's cooldown, Shadowform until you wear it, then your Vampiric Embrace."]),
			Crest("crestPain", L["Shadow Word: Pain gem on the crest"], L["Shows your Shadow Word: Pain on your target, or a healer's Prayer of Mending ready, as a top gem."]),
			Crest("crestSeeds", L["Your effects on the crest"], L["Shows your damage and healing over time on your target as figures on and over the crest."]),
			Crest("crestLeaves", L["Clearcasting on the crest"], L["Blooms leaves round the inside of the crest ring while Clearcasting is up."]),
			Crest("crestSwiftmend", L["Swiftmend and Maul on the crest"], L["Shows Swiftmend, Nature's Swiftness or Innervate ready, or Maul queued in Bear Form, as a gem."]),
			Crest("crestMend", L["Your heals on the crest"], L["Shows your shield as a dome over the crest, and Renew and Prayer of Mending at its feet."]),
			Crest("crestPlague", L["Devouring Plague on the crest"], L["Shows your Devouring Plague on your target on the crest's left foot."]),
			Crest("crestDeath", L["Shadow Word: Death on the crest"], L["Shows Shadow Word: Death cooling down and ready on the crest's right foot."]),
			Crest("crestSilence", L["Silence on the crest"], L["Shows Silence cooling down and ready in a socket on the crest ring."]),
			Crest("crestOil", L["Weapon oil on the crest"], L["Shows your main-hand oil in a socket on the crest ring while you carry or use one."]),
			Crest("crestThird", L["Faerie Fire and Wild Growth on the crest"], L["Shows your Faerie Fire or Wild Growth above the crest, Faerie Fire in a Cat Form socket."]),
			Crest("crestGrowl", L["Growl on the crest"], L["Shows Growl cooling down and ready on the crest's left foot in Bear Form."]),
			Crest("crestCharge", L["Feral Charge on the crest"], L["Shows Feral Charge cooling down and ready on the crest's right foot in Bear Form."]),
			Crest("crestBite", L["Primal Bite on the crest"], L["Shows Primal Bite cooling down and ready in a socket on the crest ring in Bear Form."]),
			Crest("crestBash", L["Bash on the crest"], L["Shows Bash cooling down and ready in a socket on the crest ring in Bear Form."]),
			Crest("crestFlameShock", L["Flame Shock and Riptide on the crest"], L["Shows your Flame Shock or Stormstrike on an enemy, or Riptide on a friend, on the crest's foot."]),
			Crest("crestKill", L["Kill window"], L["Burns the foot of the crest's inner rim red while your target is in your execute range."]),
			{ type = "toggle", key = "crestTide", label = L["Glyph tide"], help = L["Lights the bezel's ticks from the foot upward as your rage, energy, focus or mana fills."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "crestMantle", label = L["Stance mantle"], help = L["Tints the crest's runes and halo by stance or form; under Frames, the active stance button's rim."], showWhen = function() return ns.SlabGlyphs.CLASSES[ns.class] == true end },
			{ type = "toggle", key = "crestPower", label = L["Power readout on the crest"], help = L["Your mana, rage or energy as a number in the crest and a thin line round it."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "crestEnergy", label = L["Class energy round the crest"],
				help = L["Light in your tree's colour round the crest: quiet at rest, lively in combat, flaring on procs."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "hubBadge", label = L["Level badge"],
				help = L["Shows your level on the badge at the foot of the crest."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "hubNumber", label = L["Clear hub level"],
				help = L["Use the number face on a larger Medallions level badge. Off restores the original badge."], showWhen = function(settings) return K.HudStyle.Current() == "medallions" and settings.hubBadge ~= false end },
			{ type = "toggle", key = "crestLock", label = L["Target lock"], help = L["Closes gilt claws round the crest on a new enemy target and lights the top gem in its rank."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			{ type = "toggle", key = "crestCast", label = L["Cast ring"], help = L["Draws your cast round the crest's edge; it flashes when the cast lands and shakes red when stopped."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
			Crest("crestSwing", L["Swing ring"], L["Drains a steel ring inside the crest over each main-hand swing, with a white tick at the hit."]),
			{ type = "toggle", key = "crestGcdSpark", label = L["Global cooldown spark"], help = L["Runs a small spark once round the crest's edge for each global cooldown."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
	}
end

local ConsumablesDraw = {
	cooldown = function(cfg) return cfg.cooldown == true end,
	hotkey = function(cfg) return ns.ShowsKeyLabels("consumables", cfg, select(2, K.Setup.Layouts.ConsumableGrid())) end,
}

local function TextSized(key)
	local draws = ConsumablesDraw[key]
	return function(settings)
		local cfg = settings.consumables
		return not ns.Slab.Fixes(key) or cfg.enabled == true and draws(cfg)
	end
end

local function TextOutlined(key)
	return function() return not ns.Slab.Fixes(key) end
end

local function RailShown(settings)
	return settings.crestRail ~= false and ns.SlabRail.data ~= nil and ns.Slab.Pieces(settings)
end

local function EditOptions()
	local out = {}
	local labels = { L["Bar 1"], L["Bar 2"], L["Bar 3"], L["Bar 4"], L["Bar 5"], L["Bar 6"] }
	for i, def in ipairs(ns.BARS) do
		out[i] = { value = def.key, label = labels[i] or Label(def) }
	end
	out[#out + 1] = { value = "consumables", label = L["Consumables bar"] }
	return out
end

function ns.Schema()
	ns.SyncVisibilities()
	K.Callbacks.Register("SettingChanged", "ActionBarsVisibility", ns.VisibilityChanged)
	K.Callbacks.Register("ProfileChanged", "ActionBarsVisibility", ns.SyncVisibilities)
	local schema = {
		{ type = "segmented", key = "editBar", pin = true, label = L["Bar to edit"], help = L["Choose the bar the settings below change."], options = EditOptions() },
		{ type = "toggle", key = "slab", label = L["Join bars 1 and 2 in the slab"], help = L["Off gives each bar its own panel and every arrangement option; the crest stays."], showWhen = function(settings) return (settings.editBar == "bar1" or settings.editBar == "bar2") and K.HudStyle.Current() == "medallions" end },
		{ type = "toggle", key = "crest", label = L["Show the crest"], help = L["Shows the crest between bars 1 and 2. Off builds none; once shown, a reload frees it."], showWhen = function(settings) return (settings.editBar == "bar1" or settings.editBar == "bar2") and K.HudStyle.Current() == "medallions" and settings.slab ~= false and K.Setup.Layouts.CrestFlanked(settings) end },
	}
	for _, def in ipairs(ns.BARS) do BarRows(schema, def) end
	BarRows(schema, ns.Consumables.def)
	local shared = {
		{ type = "header", label = L["Slab and cooldowns"] },
		{ type = "dropdown", key = "extraBarsLayout", label = L["Extra bars layout"], help = L["Places bars 4 and 5 once; Three rows of five also sets bars 1 and 2. Off restores the bars it set."],
			showWhen = function(settings) return K.HudStyle.Current() == "medallions" or settings.extraBarsApplied ~= "off" end,
			options = function()
				local applied, out = K.Store.Module("ActionBars").extraBarsApplied, { { value = "off", label = L["Off"] } }
				for _, option in ipairs({ { value = "rows", label = L["Two rows on the slab"] }, { value = "beside", label = L["Beside the slab"] }, { value = "fives", label = L["Three rows of five"] } }) do
					if K.HudStyle.Current() == "medallions" or option.value == applied then out[#out + 1] = option end
				end
				return out
			end },
		{ type = "toggle", key = "quietSockets", label = L["Quiet empty sockets"], help = L["Dims empty Medallions buttons until you drag an action, bind keys or enter Layout Mode."], showWhen = function() return K.HudStyle.Current() == "medallions" end },
		{ type = "toggle", key = "quietCooldown", label = L["Quieter cooldowns"], help = L["Removes the bright edge from the global cooldown and keeps cooling icons readable."] },
		{ type = "toggle", key = "readableCountdown", label = L["Readable countdowns"], help = L["Centres outlined timers and dims larger key labels during real cooldowns."] },
		{ type = "toggle", key = "seatedCrest", label = L["Seat the crest"], help = L["Fits the Medallions crest inside its opening with a small metal lip. Off restores the larger crest."], showWhen = Seated },
		{ type = "toggle", key = "crestTravel", label = L["Crest travel clicks"], help = L["Left click the crest to hearth; right click for your travel spells, items and mounts."], showWhen = CrestBuilt },
		{ type = "toggle", key = "crestJewelGlow", label = L["Glow at max"], help = L["Lights the whole crest ring in the resource's colour while the jewels are full."], showWhen = function(settings) return settings.crestJewels ~= false and JewelsBuilt(settings) end },
		{ type = "toggle", key = "totemBar", label = L["Shaman totem bar"], help = L["Replaces Blizzard's totem bar: element sockets, spires timing each totem, Ghost Wolf and Call."], showWhen = function() return ns.class == "SHAMAN" end },
		{ type = "toggle", key = "crestVengeance", label = L["Vengeance jewels"], help = L["Lights the crest's jewels with Vengeance stacks, or Holy Shield charges."], showWhen = function(settings) return ns.class == "PALADIN" and settings.crestJewels ~= false and JewelsBuilt(settings) end },
		{ type = "toggle", key = "crestRailIcons", label = L["Spell icons on the rail"], help = L["Each medal shows its spell's icon in a ring of light and its tooltip on hover; off shows symbols."],
			showWhen = RailShown },
		{ type = "dropdown", key = "crestRailSeat1", label = string.format(L["Rail seat %d"], 1), help = L["The known ability this seat of the cooldown rail shows; Tree's choice follows your talents."],
			showWhen = RailShown, options = function() return ns.SlabRail.Choices() end },
		{ type = "dropdown", key = "crestRailSeat2", label = string.format(L["Rail seat %d"], 2), help = L["The known ability this seat of the cooldown rail shows; Tree's choice follows your talents."],
			showWhen = RailShown, options = function() return ns.SlabRail.Choices() end },
		{ type = "dropdown", key = "crestRailSeat3", label = string.format(L["Rail seat %d"], 3), help = L["The known ability this seat of the cooldown rail shows; Tree's choice follows your talents."],
			showWhen = RailShown, options = function() return ns.SlabRail.Choices() end },
		{ type = "dropdown", key = "crestRailSeat4", label = string.format(L["Rail seat %d"], 4), help = L["The known ability this seat of the cooldown rail shows; Tree's choice follows your talents."],
			showWhen = RailShown, options = function() return ns.SlabRail.Choices() end },
		{ type = "toggle", key = "crestEmber", label = L["Expiring ember"], help = L["Turns the last fifth of the crest's timer rings and cooldown sigils amber and the last twelfth red."],
			showWhen = function(settings) return ns.Slab.Pieces(settings) or ns.SlabTrackers.Row() end },
		{ type = "note", label = L["Type /kb to hover a button and press a key to bind it. Save for your account or this character, or Discard your changes."] },
		{ type = "header", label = L["Tray"], showWhen = function() return K.HudStyle.Current() ~= "medallions" end },
		{ type = "toggle", key = "useTray", label = L["Use the tray"], help = L["Frames bars 1 and 2 in their HUD tray. Off frees the bars and removes the tray's button sizing."], showWhen = function() return K.HudStyle.Current() ~= "medallions" end },
		{ type = "toggle", key = "tray", label = L["Tray card"], help = L["Frames bar 1 and bar 2 in one card while bar 2 stands straight above bar 1."], showWhen = function(settings) return settings.useTray ~= false and K.HudStyle.Current() == "frames" end },
		{ type = "toggle", key = "trayColumn", label = L["Tray on the centre column"], help = L["Frames: bars 1 and 2 shrink so their buttons line up with the unit bars above."], showWhen = function(settings) return settings.useTray ~= false and K.HudStyle.Current() == "frames" end },
		{ type = "header", label = L["Bars"] },
		{ type = "slider", key = "backdropAlpha", label = L["Backdrop opacity"], help = L["How visible the slab, panels, backing strips and tray card are. At 0 only the buttons show."], min = 0, max = 1, step = FADE_STEP },
		{ type = "toggle", key = "safeDragging", label = L["Safe dragging"], help = L["Clicks cast on release; keys keep their timing. Off makes clicks follow the key setting."] },
		{ type = "toggle", key = "bindingHints", label = L["Binding helpers"], help = L["Shows Bind keys buttons and a dash on unbound actions. Off keeps the usual binding display."] },
		{ type = "toggle", key = "padGlyphs", label = L["Controller button icons"], help = L["While a gamepad is active, keybinds show its button icons. Off shows key names."] },
	}
	for _, row in ipairs(shared) do schema[#schema + 1] = row end
	schema[#schema + 1] = { type = "header", label = L["Text"] }
	for _, text in ipairs(ns.TEXTS) do
		local base = "text." .. text.key
		local fixable = ConsumablesDraw[text.key] ~= nil
		schema[#schema + 1] = { type = "dropdown", key = base .. ".font", label = text.label .. ": " .. L["font"], help = L["The font of this text on every bar."], options = FontOptions }
		schema[#schema + 1] = { type = "slider", key = base .. ".size", label = text.label .. ": " .. L["size"], help = L["The size of this text, before the interface text size."], min = FONT_MIN, max = FONT_MAX, step = 1, showWhen = fixable and TextSized(text.key) or nil }
		schema[#schema + 1] = { type = "dropdown", key = base .. ".outline", label = text.label .. ": " .. L["outline"], help = L["A soft shadow, or an outline for busy scenes."], options = OUTLINE_OPTIONS, showWhen = fixable and TextOutlined(text.key) or nil }
	end
	local function NotCustom(settings)
		return settings.accent ~= "custom"
	end
	local list = {
		{ type = "header", label = L["Motion"] },
		{ type = "toggle", key = "procTransitions", label = L["Soft proc and ready glow"], help = L["Fade and soften proc glows and ready flashes. Turn off for the previous glow."] },
		{ type = "toggle", key = "inputContinuity", label = L["Smooth hover and held press"], help = L["Finish hover fades and light held buttons. Turn off for the previous response."] },
		{ type = "toggle", key = "bezelModels", label = L["Models behind the crest"], help = L["Space 3D flashes behind the crest and fade replacements. Turn off for the previous effects."] },
		{ type = "header", label = L["Colours"] },
		{
			type = "dropdown", key = "accent", label = L["Accent"], help = L["The colour of the button edges and proc glows."],
			options = {
				{ value = "quiet", label = L["Quiet rim"] },
				{ value = "theme", label = L["Interface accent"] },
				{ value = "class", label = L["Class colour"] },
				{ value = "custom", label = L["Custom colour"] },
			},
		},
		{ type = "color", key = "accentColor", label = L["Custom accent"], help = L["The accent used when Accent is set to custom."], disableWhen = NotCustom },
		{ type = "color", key = "rangeColor", label = L["Out of range"], help = L["Tints an action whose target is out of range."] },
		{ type = "color", key = "powerColor", label = L["Not enough power"], help = L["Tints an action you lack the mana, rage or energy for."] },
		{ type = "header", label = L["Tooltips"] },
		{
			type = "dropdown", key = "tooltips", label = L["Action tooltips"], help = L["When hovering a button shows its tooltip."],
			options = {
				{ value = "always", label = L["Always"] },
				{ value = "noCombat", label = L["Out of combat only"] },
				{ value = "never", label = L["Never"] },
			},
		},
		{ type = "header", label = L["Spell ranks"] },
		{
			type = "dropdown", key = "ranks", label = L["New spell ranks"], help = L["What happens when you learn a higher rank of a spell on your bars."],
			options = {
				{ value = "ask", label = L["Ask"] },
				{ value = "auto", label = L["Update automatically"] },
				{ value = "off", label = L["Off"] },
			},
		},
		{
			type = "dropdown", key = "newSpells", label = L["New spells"], help = L["What happens when you learn an active spell that is not on your bars."],
			options = {
				{ value = "ask", label = L["Ask"] },
				{ value = "auto", label = L["Always add"] },
				{ value = "off", label = L["Never"] },
			},
		},
	}
	for _, row in ipairs(list) do
		schema[#schema + 1] = row
	end
	return schema
end
