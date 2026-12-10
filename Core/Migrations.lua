-- Migrations.lua: the saved data's version history, Store.DB_VERSION and each Store.migrations step, which Store runs in order on the saved data at load and on an older imported profile.
local _, ns = ...

local Store = ns.Store
local L = ns.L

Store.DB_VERSION = 56
Store.migrations = {}

Store.migrations[38] = function(data)
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" then
			profile.Meters = type(profile.Meters) == "table" and profile.Meters or {}
			profile.Meters.followRole = false
		end
	end
end

Store.migrations[18] = function(data)
	for _, profile in pairs(data.profiles) do
		local appearance = type(profile) == "table" and profile.Appearance
		if type(appearance) == "table" and ns.Tokens.IsFontSet(appearance.font) then
			if appearance.typeSet == nil then
				appearance.typeSet = appearance.font
			end
			appearance.font = ""
		end
		local chat = type(profile) == "table" and profile.Chat
		if type(chat) == "table" then
			if chat.fontSize ~= nil and chat.lineSpacing == nil then
				chat.lineSpacing = 4.5
			elseif chat.lineSpacing ~= nil and chat.fontSize == nil then
				chat.fontSize = 14
			end
		end
	end
end

Store.migrations[19] = function(data)
	for _, profile in pairs(data.profiles) do
		local bars = type(profile) == "table" and profile.ActionBars
		local layout = type(profile) == "table" and profile.Layout
		if type(bars) == "table" and type(layout) == "table" and type(layout.preset) == "string" then
			for _, bar in ipairs({ "bar4", "bar5" }) do
				if type(bars[bar]) == "table" and bars[bar].showEmpty == true then
					bars[bar].showEmpty = nil
				end
			end
		end
	end
end

Store.migrations[2] = function(data)
	for _, profile in pairs(data.profiles) do
		local appearance = type(profile) == "table" and profile.Appearance
		if type(appearance) == "table" and appearance.reducedMotion ~= nil then
			if appearance.motion == nil and appearance.reducedMotion == true then
				appearance.motion = "off"
			end
			appearance.reducedMotion = nil
		end
	end
end

Store.migrations[3] = function(data)
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" then
			profile.Icons = nil
			profile.IconsColour = nil
		end
	end
end

local MENU_DEFAULTS = {
	micro = { size = 26, spacing = 4, rows = 1, backdrop = true, tint = "none", shape = "round", set = "compact" },
	bags = { size = 26, spacing = 4, rows = 1, backdrop = true, freeSlots = true, shape = "round" },
}

local function tunedMenu(bar, defaults)
	for key, default in pairs(defaults) do
		if bar[key] ~= nil and bar[key] ~= default then
			return true
		end
	end
	return false
end

Store.migrations[4] = function(data)
	for _, profile in pairs(data.profiles) do
		local databars = type(profile) == "table" and profile.DataBars
		if type(databars) == "table" then
			local free = type(databars.strip) == "table" and databars.strip.menus == false
			for id, defaults in pairs(MENU_DEFAULTS) do
				local bar = databars[id]
				if bar == nil and free then
					databars[id] = { shown = true }
				elseif type(bar) == "table" and bar.shown == nil and bar.enabled ~= false and (free or tunedMenu(bar, defaults)) then
					bar.shown = true
				end
			end
		end
	end
end

local SET_UP_MODULES = {
	"UnitFrames", "GroupFrames", "ActionBars", "Cooldowns", "Auras", "Nameplates", "CombatText",
	"Minimap", "Chat", "Bags", "Tooltips", "DataBars", "Meters", "Skins",
}

local function setUp(profile)
	for _, name in ipairs(SET_UP_MODULES) do
		local section = profile[name]
		if type(section) == "table" and section.enabled == true then
			return true
		end
	end
	return false
end

Store.migrations[5] = function(data)
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" and setUp(profile) then
			local qol = profile.QoL
			if qol == nil then
				profile.QoL = { enabled = true }
			elseif type(qol) == "table" and qol.enabled == nil then
				qol.enabled = true
			end
		end
	end
end

Store.migrations[6] = function(data)
	for _, profile in pairs(data.profiles) do
		local minimap = type(profile) == "table" and profile.Minimap
		if type(minimap) == "table" then
			minimap.compass = nil
			if type(minimap.coords) == "table" then
				minimap.coords.position = nil
			end
		end
	end
	if type(data.layouts) == "table" then
		for _, layout in pairs(data.layouts) do
			local entry = type(layout) == "table" and layout["minimap.main"]
			if type(entry) == "table" then
				entry.width, entry.height = nil, nil
			end
		end
	end
end

Store.migrations[7] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	if not (layouts and type(layouts.Upgrade) == "function") then
		return
	end
	for name, layout in pairs(data.layouts) do
		local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local section = type(profile.Layout) == "table" and profile.Layout or {}
		local appearance = type(profile.Appearance) == "table" and profile.Appearance or {}
		local size = appearance.uiScale
		if type(size) ~= "number" or size ~= size or size <= 0 then
			size = ns.Appearance.defaults.uiScale
		end
		layouts.Upgrade(layout, section.preset or "DPS", 1080 / size)
	end
end

Store.migrations[8] = function(data)
	for _, profile in pairs(data.profiles) do
		local auras = type(profile) == "table" and profile.Auras
		if type(auras) == "table" then
			auras.card = nil
			local buffs = auras.buffs
			if type(buffs) == "table" and buffs.rows == 1 then
				buffs.rows = nil
			end
			local debuffs = auras.debuffs
			if type(debuffs) == "table" then
				debuffs.dispelFirst = nil
			end
		end
	end
end

local CHAT_CARD = "chat.main"
local CHAT_V9 = {
	{ width = 372, height = 260, toWidth = 393, toHeight = 200 },
	{ width = 318, height = 260, toWidth = 318, toHeight = 200 },
}

Store.migrations[10] = function(data)
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local entry = type(layout) == "table" and layout[CHAT_CARD]
		if type(entry) == "table" then
			for _, old in ipairs(CHAT_V9) do
				if entry.width == old.width and entry.height == old.height then
					entry.width, entry.height = old.toWidth, old.toHeight
				end
			end
		end
	end
end

local RAIL_CARDS = { "meters.damage", "meters.threat" }
local RAIL_CARD_V8 = { anchor = "TOPRIGHT", x = -28, y = -236 }

Store.migrations[9] = function(data)
	for _, layout in pairs(data.layouts) do
		for _, key in ipairs(type(layout) == "table" and RAIL_CARDS or {}) do
			local entry = layout[key]
			if type(entry) == "table" and (entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil) then
				entry.anchor = entry.anchor == nil and RAIL_CARD_V8.anchor or entry.anchor
				entry.x = entry.x == nil and RAIL_CARD_V8.x or entry.x
				entry.y = entry.y == nil and RAIL_CARD_V8.y or entry.y
			end
		end
	end
end

Store.migrations[11] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	if not (layouts and layouts.UpgradeCentre) then
		return
	end
	for name, layout in pairs(data.layouts) do
		local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local appearance = type(profile.Appearance) == "table" and profile.Appearance or {}
		local size = appearance.uiScale
		if type(size) ~= "number" or size ~= size or size <= 0 then
			size = ns.Appearance.defaults.uiScale
		end
		layouts.UpgradeCentre(layout, 1080 / size)
	end
	local defaults = {
		UnitFrames = {
			player = { style = "lumen", healthColor = "class", castbarColor = "class", castbarCaps = false, powerHeight = 5 },
			target = { style = "lumen", healthColor = "reaction", castbarCaps = false, castbarIcon = true, healthOrientation = "RIGHT", powerOrientation = "RIGHT", auraSpacing = 2, auraSize = 28, auraColumns = 14, auraPosition = "CENTER" },
		},
		ActionBars = { bar1 = { size = 38, spacing = 3 }, bar2 = { enabled = false, size = 38, spacing = 3, showEmpty = false } },
		Cooldowns = { essential = { size = 38, spacing = 3, timerSize = 13, countSize = 11, readyGlow = true }, buffs = { size = 38, spacing = 3, growth = "center", timerSize = 12, countSize = 10 } },
		DataBars = { xp = { text = "percentRested", border = true } },
	}
	for _, profile in pairs(data.profiles) do
		for module, groups in pairs(defaults) do
			local section = type(profile) == "table" and profile[module]
			for group, fields in pairs(type(section) == "table" and groups or {}) do
				local values = section[group]
				if type(values) == "table" and (module ~= "UnitFrames" or values.style == nil or values.style == "lumen") then
					if module == "UnitFrames" then
						local texture = ns.Tokens.MediaList("statusbar")[1].path
						for _, key in ipairs({ "healthTexture", "powerTexture" }) do
							if values[key] == texture then
								values[key] = nil
							end
						end
						local fonts = values.fonts
						if type(fonts) == "table" then
							if type(fonts.name) == "table" and fonts.name.size == 17 then
								fonts.name.size = nil
							end
							if group == "target" and type(fonts.health) == "table" and fonts.health.size == 12 then
								fonts.health.size = nil
							end
							if group == "target" and type(fonts.cast) == "table" and fonts.cast.size == 13 then
								fonts.cast.size = nil
							end
						end
					end
					for key, value in pairs(fields) do
						if values[key] == value then
							values[key] = nil
						end
					end
				end
			end
		end
		local bars = type(profile) == "table" and profile.DataBars
		local cooldowns = type(profile) == "table" and profile.Cooldowns
		if type(cooldowns) == "table" and cooldowns.accent == "class" then
			cooldowns.accent = nil
		end
		local xp = type(bars) == "table" and bars.xp
		local color = type(xp) == "table" and xp.restedColor
		local r, g, b = ns.Tokens.Color("rare")
		if type(color) == "table" and color.r == r and color.g == g and color.b == b and color.a == 0.5 then
			xp.restedColor = nil
		end
	end
end

local RAIL_V9 = {
	["minimap.main"] = { "TOPRIGHT", -28, -28, 160, 160 },
	["auras.buffs"] = { "TOPRIGHT", -204, -28, 282, 88 },
	["auras.debuffs"] = { "TOPRIGHT", -204, -132, 282, 88 },
	["meters.damage"] = { "BOTTOMRIGHT", -28, 162, 318, 190 },
	["meters.threat"] = { "BOTTOMRIGHT", -28, 162, 318, 144 },
	["databars.strip"] = { "BOTTOMRIGHT", -28, 28, 318 },
	["databars.micro"] = { "BOTTOMRIGHT", -28, 28 },
	["databars.bags"] = { "BOTTOMRIGHT", -28, 72 },
	["actionbars.bar4"] = { "RIGHT", -362, 0 },
	["actionbars.bar5"] = { "RIGHT", -403, 0 },
	["actionbars.bar6"] = { "RIGHT", -444, 0 },
	["tooltips.anchor"] = { "BOTTOMRIGHT", -28, 360 },
}
local RAIL_V8 = { "TOPRIGHT", -28, -236 }
local RAIL_BARS = { "bar4", "bar5" }

local function near(a, b)
	return type(a) == "number" and math.abs(a - b) < 0.01
end

local function atPlace(entry, place)
	return place and entry.anchor == place[1] and near(entry.x, place[2]) and near(entry.y, place[3])
end

local function railEntry(entry, key, now, places)
	local old = places[key]
	local whole = {
		anchor = entry.anchor == nil and old[1] or entry.anchor,
		x = entry.x == nil and old[2] or entry.x,
		y = entry.y == nil and old[3] or entry.y,
	}
	local default = atPlace(whole, old) or atPlace(whole, now)
	if key == "meters.damage" or key == "meters.threat" then
		default = default or atPlace(whole, RAIL_V8)
	end
	if default then
		entry.anchor, entry.x, entry.y = nil, nil, nil
	else
		entry.anchor, entry.x, entry.y = whole.anchor, whole.x, whole.y
	end
	if old[4] and (entry.width == nil or near(entry.width, old[4])) and (entry.height == nil or old[5] == nil or near(entry.height, old[5])) then
		entry.width, entry.height = nil, nil
	end
end

Store.migrations[12] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	for name, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local section = type(profile.Layout) == "table" and profile.Layout or {}
		local preset = section.preset or "DPS"
		local current = layouts and type(layouts.Get) == "function" and layouts.Get(preset) or {}
		for key in pairs(type(layout) == "table" and RAIL_V9 or {}) do
			local entry = layout[key]
			if type(entry) == "table" and not (key == "meters.threat" and preset == "Tank") then
				local now = current[key]
				railEntry(entry, key, now and { now.anchor, now.x, now.y }, RAIL_V9)
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
	for _, profile in pairs(data.profiles) do
		local bars = type(profile) == "table" and profile.ActionBars
		for _, bar in ipairs(type(bars) == "table" and RAIL_BARS or {}) do
			if type(bars[bar]) == "table" and bars[bar].showEmpty == false then
				bars[bar].showEmpty = nil
			end
		end
	end
end

Store.migrations[13] = function(data)
	local oldWidth, oldHeight = 154, 12
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local entry = type(layout) == "table" and layout["nameplates.plate"]
		if type(entry) == "table" then
			if entry.width == oldWidth then
				entry.width = nil
			end
			if entry.height == oldHeight then
				entry.height = nil
			end
			if next(entry) == nil then
				layout["nameplates.plate"] = nil
			end
		end
	end
end

Store.migrations[14] = function(data)
	for name, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local settings = type(profile.Layout) == "table" and profile.Layout or {}
		local entry = type(layout) == "table" and layout["meters.threat"]
		if settings.preset ~= "Tank" and type(entry) == "table" then
			local anchor = entry.anchor or "BOTTOMRIGHT"
			local x = entry.x == nil and -17 or entry.x
			local y = entry.y == nil and 17 or entry.y
			local width = entry.width == nil or near(entry.width, 269)
			local height = entry.height == nil or near(entry.height, 144)
			if anchor == "BOTTOMRIGHT" and near(x, -17) and near(y, 17) and width and height then
				entry.anchor, entry.x, entry.y, entry.width, entry.height = nil, nil, nil, nil, nil
			elseif entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil or not width or not height then
				entry.anchor, entry.x, entry.y = anchor, x, y
			end
			if next(entry) == nil then
				layout["meters.threat"] = nil
			end
		end
	end
end

Store.migrations[15] = function(data)
	local paths = {}
	for _, item in ipairs(ns.Tokens.MediaList("statusbar")) do
		paths[item.key] = item.path
	end
	for _, profile in pairs(data.profiles) do
		local units = type(profile) == "table" and profile.UnitFrames
		for _, kind in ipairs(type(units) == "table" and { "player", "target" } or {}) do
			local values = units[kind]
			if type(values) == "table" then
				if values.style == nil or values.style == "column" then
					if values.castbarTexture == "Glass" or values.castbarTexture == paths.Glass then
						values.castbarTexture = paths.Flat
					end
				elseif values.castbarTexture == nil then
					values.castbarTexture = paths.Glass
				end
			end
		end
		local bars = type(profile) == "table" and profile.DataBars
		local xp = type(bars) == "table" and bars.xp
		if type(xp) == "table" and (xp.texture == "Glass" or xp.texture == paths.Glass) then
			xp.texture = paths.Flat
		end
	end
end

local RAIL_V12 = {
	["auras.buffs"] = { "TOPRIGHT", -217, -17, 307, 42 },
	["auras.debuffs"] = { "TOPRIGHT", -217, -67, 307, 42 },
	["actionbars.bar4"] = { "BOTTOMRIGHT", -17, 203 },
	["actionbars.bar5"] = { "BOTTOMRIGHT", -58, 203 },
	["actionbars.bar6"] = { "BOTTOMRIGHT", -99, 203 },
	["databars.micro"] = { "BOTTOMRIGHT", -152, 203 },
	["databars.bags"] = { "BOTTOMRIGHT", -152, 247 },
	["tooltips.anchor"] = { "BOTTOMRIGHT", -152, 295 },
	["qol.lootfeed"] = { "BOTTOMLEFT", 17, 233 },
}
local CHAT_V12 = {
	{ width = 393, height = 200, toWidth = 393, toHeight = 186 },
	{ width = 318, height = 200, toWidth = 318, toHeight = 186 },
}
local AURA_V12 = { iconSize = 28, spacing = 3 }
local BAR_V12 = { size = 37, spacing = 4 }
local RAIL_BARS_V12 = { "bar4", "bar5", "bar6" }

Store.migrations[16] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	for name, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local section = type(profile.Layout) == "table" and profile.Layout or {}
		local current = layouts and type(layouts.Get) == "function" and layouts.Get(section.preset or "DPS") or {}
		local taller = false
		local chat = type(layout) == "table" and layout[CHAT_CARD]
		if type(chat) == "table" and (chat.width ~= nil or chat.height ~= nil) then
			local old = CHAT_V12[section.preset == "Healer" and 2 or 1]
			local width, height = chat.width or old.width, chat.height or old.height
			chat.width, chat.height = width, height
			if width == old.width and height == old.height then
				chat.width, chat.height = old.toWidth, old.toHeight
			end
			taller = type(chat.height) == "number" and chat.height > old.toHeight
		end
		for key in pairs(type(layout) == "table" and RAIL_V12 or {}) do
			local entry = layout[key]
			local feed = key == "qol.lootfeed" and taller
			if feed and entry == nil then
				entry = {}
				layout[key] = entry
			end
			if type(entry) == "table" and feed then
				local old = RAIL_V12[key]
				entry.anchor, entry.x, entry.y = entry.anchor == nil and old[1] or entry.anchor, entry.x == nil and old[2] or entry.x, entry.y == nil and old[3] or entry.y
			elseif type(entry) == "table" then
				local now = current[key]
				railEntry(entry, key, now and { now.anchor, now.x, now.y }, RAIL_V12)
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
	for _, profile in pairs(data.profiles) do
		local auras = type(profile) == "table" and profile.Auras
		local bars = type(profile) == "table" and profile.ActionBars
		for _, bar in ipairs(type(bars) == "table" and RAIL_BARS_V12 or {}) do
			local values = bars[bar]
			for field, old in pairs(type(values) == "table" and BAR_V12 or {}) do
				if values[field] == old then
					values[field] = nil
				end
			end
		end
		for _, group in ipairs(type(auras) == "table" and { "buffs", "debuffs" } or {}) do
			local values = auras[group]
			for field, old in pairs(type(values) == "table" and AURA_V12 or {}) do
				if values[field] == old then
					values[field] = nil
				end
			end
		end
	end
end

Store.migrations[17] = function(data)
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local entry = type(layout) == "table" and layout["minimap.main"]
		if type(entry) == "table" then
			railEntry(entry, "minimap.main", { "TOPRIGHT", -16, -16 }, { ["minimap.main"] = { "TOPRIGHT", -17, -17 } })
			if next(entry) == nil then
				layout["minimap.main"] = nil
			end
		end
	end
end

local STORY_V18 = {
	["unitframes.boss"] = { "BOTTOMRIGHT", -530.4, 752 },
}

Store.migrations[20] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	for name, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local section = type(profile.Layout) == "table" and profile.Layout or {}
		local preset = section.preset or "DPS"
		local current = layouts and type(layouts.Get) == "function" and layouts.Get(preset) or {}
		local dps = layouts and type(layouts.Get) == "function" and layouts.Get("DPS") or {}
		for key, old in pairs(type(layout) == "table" and STORY_V18 or {}) do
			local entry = layout[key]
			if type(entry) == "table" then
				local now = current[key]
				if preset == "Healer" then
					local moved = dps[key]
					if moved and atPlace(entry, old) then
						entry.anchor, entry.x, entry.y = moved.anchor, moved.x, moved.y
					end
				else
					railEntry(entry, key, now and { now.anchor, now.x, now.y }, STORY_V18)
				end
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
end

Store.migrations[22] = function(data)
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local entry = type(layout) == "table" and layout["minimap.main"]
		if type(entry) == "table" then
			railEntry(entry, "minimap.main", { "TOPRIGHT", -16, -38 }, { ["minimap.main"] = { "TOPRIGHT", -16, -16 } })
			if next(entry) == nil then
				layout["minimap.main"] = nil
			end
		end
	end
	for _, profile in pairs(data.profiles) do
		local minimap = type(profile) == "table" and profile.Minimap
		if type(minimap) == "table" then
			if type(minimap.column) == "table" and minimap.column.hover == false then
				minimap.column.hover = true
			end
			for _, key in ipairs({ "zone", "clock", "coords" }) do
				local text = minimap[key]
				if type(text) == "table" and text.outline == "" then
					text.outline = "world"
				end
			end
		end
	end
end

Store.migrations[23] = function(data)
	for _, profile in pairs(data.profiles) do
		local chat = type(profile) == "table" and profile.Chat
		if type(chat) == "table" and chat.tabStyle == "plain" then
			chat.tabStyle = "underline"
		end
	end
end

local TRAY_GRID_V20 = {
	bar1 = { size = 36.7, spacing = 4.6 },
	bar2 = { size = 36.7, spacing = 4.6 },
	pet = { rows = 2 },
	stance = { rows = 2 },
}

local function NearColour(c, r, g, b, a)
	return type(c) == "table" and near(c.r, r) and near(c.g, g) and near(c.b, b) and near(c.a == nil and 1 or c.a, a)
end

Store.migrations[24] = function(data)
	local Tokens = ns.Tokens
	local gr, gg, gb = Tokens.Color("accentDefault")
	local er, eg, eb = Tokens.Color("epic")
	local cr, cg, cb = Tokens.Color("hudRested")
	for _, profile in pairs(data.profiles) do
		local bars = type(profile) == "table" and profile.DataBars
		local xp = type(bars) == "table" and bars.xp
		if type(xp) == "table" then
			if xp.colorSource == "gilt" and (xp.color == nil or NearColour(xp.color, gr, gg, gb, 1)) then
				xp.colorSource, xp.color = "custom", { r = er, g = eg, b = eb }
			end
			if xp.segments == 0 then
				xp.segments = 10
			end
			if xp.outline == "NONE" then
				xp.outline = "WORLD"
			end
			if NearColour(xp.restedColor, cr, cg, cb, 1) then
				xp.restedColor.a = 0.55
			end
		end
		local strip = type(bars) == "table" and bars.strip
		if type(strip) == "table" and strip.outline == "NONE" then
			strip.outline = "WORLD"
		end
	end
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local entry = type(layout) == "table" and layout["databars.xp"]
		if type(entry) == "table" and near(entry.height, 8) and (entry.width == nil or near(entry.width, 491)) then
			entry.width, entry.height = nil, nil
			if next(entry) == nil then
				layout["databars.xp"] = nil
			end
		end
	end
end

Store.migrations[26] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	local moves = layouts and type(layouts.TrayMoves) == "function"
	for name, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles) == "table" and type(data.profiles[name]) == "table" and data.profiles[name] or {}
		local section = type(profile.Layout) == "table" and profile.Layout or {}
		local old = moves and (layouts.TrayMoves(section.preset or "DPS") or layouts.TrayMoves("DPS")) or {}
		old["actionbars.bar3"] = { "BOTTOMLEFT", 17, 431.5 }
		for key in pairs(type(layout) == "table" and old or {}) do
			local entry = layout[key]
			if type(entry) == "table" then
				railEntry(entry, key, nil, old)
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
	for _, profile in pairs(type(data.profiles) == "table" and data.profiles or {}) do
		local bars = type(profile) == "table" and profile.ActionBars
		for key, fields in pairs(type(bars) == "table" and TRAY_GRID_V20 or {}) do
			local bar = bars[key]
			if type(bar) == "table" then
				for field, old in pairs(fields) do
					if near(bar[field], old) then
						bar[field] = nil
					end
				end
			end
		end
	end
end

local OLD_DEFAULT_SIZE = 16 / 19

Store.migrations[27] = function(data)
	for _, profile in pairs(type(data.profiles) == "table" and data.profiles or {}) do
		local appearance = type(profile) == "table" and profile.Appearance
		local size = type(appearance) == "table" and appearance.uiScale
		if type(size) == "number" and appearance.uiScaleAuto == nil and math.abs(size - OLD_DEFAULT_SIZE) >= 1e-6 then
			appearance.uiScaleAuto = false
		end
	end
end

local PLATE_V20 = {
	name = { size = 12 },
	level = { show = false, size = 16, outline = "OUTLINE" },
	healthText = { size = 9 },
	cast = { textSize = 10 },
	debuffs = { size = 26, growthX = "RIGHT", showTime = true, textSize = 12 },
}

Store.migrations[28] = function(data)
	for _, profile in pairs(data.profiles) do
		local plates = type(profile) == "table" and profile.Nameplates
		for group, old in pairs(type(plates) == "table" and PLATE_V20 or {}) do
			local section = plates[group]
			if type(section) == "table" then
				for key, value in pairs(old) do
					if section[key] == value then
						section[key] = nil
					end
				end
			end
		end
		local target = type(plates) == "table" and type(plates.target) == "table" and plates.target
		local color = target and target.color
		local r, g, b = ns.Tokens.Color("gilt")
		if type(color) == "table" and color.r == r and color.g == g and color.b == b then
			target.color = nil
		end
	end
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local entry = type(layout) == "table" and layout["nameplates.plate"]
		if type(entry) == "table" then
			if entry.width == 151.56 then
				entry.width = nil
			end
			if entry.height == 13.78 then
				entry.height = nil
			end
			if next(entry) == nil then
				layout["nameplates.plate"] = nil
			end
		end
	end
end

local HEALER_BOSS_AURAS = { auraPosition = { "RIGHT", "LEFT" }, auraGrowth = { "RIGHT_DOWN", "LEFT_DOWN" }, growth = { "DOWN", "UP" } }
local GROUP_ROWS = {
	party = { height = { [40] = false, [46] = 43 }, spacing = { [8] = false } },
	raid = { width = { [77] = false }, height = { [40] = false, [46] = false } },
}
Store.migrations[29] = function(data)
	for _, profile in pairs(data.profiles) do
		local group = type(profile) == "table" and profile.GroupFrames
		for kind, keys in pairs(type(group) == "table" and GROUP_ROWS or {}) do
			local saved = group[kind]
			for key, map in pairs(type(saved) == "table" and keys or {}) do
				local to = map[saved[key]]
				if to ~= nil then
					saved[key] = to or nil
				end
			end
		end
	end
	local layouts = ns.Setup and ns.Setup.Layouts
	local moves = layouts and type(layouts.HealerMoves) == "function" and layouts.HealerMoves()
	for name, layout in pairs(moves and type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles) == "table" and data.profiles[name]
		local section = type(profile) == "table" and type(profile.Layout) == "table" and profile.Layout or {}
		if section.preset == "Healer" and type(layout) == "table" then
			for key in pairs(moves) do
				local entry = layout[key]
				if type(entry) == "table" then
					railEntry(entry, key, nil, moves)
					if next(entry) == nil then
						layout[key] = nil
					end
				end
			end
			local boss = layout["unitframes.boss"]
			local frames = type(profile.UnitFrames) == "table" and profile.UnitFrames.boss
			if (type(boss) ~= "table" or boss.anchor == nil) and type(frames) == "table" then
				for field, flip in pairs(HEALER_BOSS_AURAS) do
					if frames[field] == flip[1] then
						frames[field] = flip[2]
					end
				end
			end
		end
	end
end

local PLACED = { "anchor", "x", "y" }
Store.migrations[30] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	if not (layouts and type(layouts.Get) == "function" and type(layouts.Style) == "function") then
		return
	end
	for name, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		local profile = type(data.profiles) == "table" and data.profiles[name]
		local section = type(profile) == "table" and type(profile.Layout) == "table" and profile.Layout or {}
		local preset = layouts.Get(section.preset) and section.preset or "DPS"
		local presets = layouts.Get(preset)
		for key, entry in pairs(type(layout) == "table" and layout or {}) do
			local style, element
			if type(key) == "string" then
				style, element = key:match("^(%a+):(.+)$")
			end
			local old = type(key) == "string" and type(entry) == "table" and (style and (style == "medallions" and layouts.Style(preset, element) or presets[element]) or presets[key])
			if old and (entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil) then
				for _, field in ipairs(PLACED) do
					if entry[field] == nil then
						entry[field] = old[field]
					end
				end
			end
		end
	end
end

Store.migrations[31] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	local moves = layouts and type(layouts.PlaceMoves) == "function" and layouts.PlaceMoves()
	for _, layout in pairs(moves and type(data.layouts) == "table" and data.layouts or {}) do
		for key in pairs(type(layout) == "table" and moves or {}) do
			local entry = layout[key]
			if type(entry) == "table" then
				railEntry(entry, key, nil, moves)
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
end

local CAST_HEIGHT_V30 = { ["unitframes.castbar.target"] = 24 }
Store.migrations[32] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	local moves = layouts and type(layouts.CastMoves) == "function" and layouts.CastMoves() or {}
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		for key, entry in pairs(type(layout) == "table" and layout or {}) do
			if type(entry) == "table" then
				local old = type(key) == "string" and CAST_HEIGHT_V30[key:match("^%a+:(.+)$") or key]
				if old and entry.height == old then
					entry.height = nil
				end
				if moves[key] and (entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil) then
					railEntry(entry, key, nil, moves)
				end
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
end

Store.migrations[33] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	local moves = layouts and type(layouts.SwingMoves) == "function" and layouts.SwingMoves()
	for _, layout in pairs(moves and type(data.layouts) == "table" and data.layouts or {}) do
		for key in pairs(type(layout) == "table" and moves or {}) do
			local entry = layout[key]
			if type(entry) == "table" then
				railEntry(entry, key, nil, moves)
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
end

Store.migrations[34] = function(data)
	local layouts = ns.Setup and ns.Setup.Layouts
	local moves = layouts and type(layouts.RailMoves) == "function" and layouts.RailMoves()
	for _, layout in pairs(moves and type(data.layouts) == "table" and data.layouts or {}) do
		local keys = {}
		for key in pairs(type(layout) == "table" and layout or {}) do
			keys[#keys + 1] = key
		end
		for _, key in ipairs(keys) do
			local entry = layout[key]
			if type(entry) == "table" then
				if moves.places[key] and (entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil) then
					railEntry(entry, key, nil, moves.places)
				end
				for _, size in ipairs(moves.sizes[key] or {}) do
					if near(entry.width, size[1]) and near(entry.height, size[2]) then
						entry.width, entry.height = nil, nil
					end
				end
				if next(entry) == nil then
					layout[key] = nil
				end
			end
		end
	end
end

Store.migrations[36] = function(data)
	local layouts = ns.Setup.Layouts
	for name, layout in pairs(data.layouts) do
		if type(layout) == "table" then
			local profile = type(data.profiles[name]) == "table" and data.profiles[name] or {}
			local preset = type(profile.Layout) == "table" and profile.Layout.preset or "DPS"
			if not layouts.Get(preset) then preset = "DPS" end
			for _, key in ipairs({ "cooldowns.essential", "cooldowns.utility", "cooldowns.buffs", "cooldowns.bars", "meters.swing" }) do
				for _, style in ipairs({ false, "medallions" }) do
					local stored = style and style .. ":" .. key or key
					local entry = layout[stored]
					if type(entry) == "table" then
						for _, class in ipairs(layouts.ASPECTS) do
							local old = layouts.Previous(style, preset, key, class)
							if (entry.anchor or old.anchor) == old.anchor and (entry.x == nil or near(entry.x, old.x)) and (entry.y == nil or near(entry.y, old.y)) then
								entry.anchor, entry.x, entry.y = nil, nil, nil
							end
						end
						if entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil then
							local old = layouts.Previous(style, preset, key, layouts.ASPECTS[1])
							entry.anchor, entry.x, entry.y = entry.anchor or old.anchor, entry.x or old.x, entry.y or old.y
						end
						if next(entry) == nil then layout[stored] = nil end
					end
				end
				local entry = layout[key]
				if type(entry) == "table" and layout["medallions:" .. key] == nil then
					local copy = {}
					for field, value in pairs(entry) do copy[field] = value end
					layout["medallions:" .. key] = copy
				end
			end
		end
	end
end

Store.migrations[37] = function(data)
	for _, layout in pairs(type(data.layouts) == "table" and data.layouts or {}) do
		for _, key in ipairs({ "actionbars.bar3", "medallions:actionbars.bar3" }) do
			local entry = type(layout) == "table" and layout[key]
			if type(entry) == "table" and entry.anchor == "BOTTOMLEFT" and entry.x == 17 and entry.y == 462.5 then
				entry.anchor, entry.x, entry.y = nil, nil, nil
				if next(entry) == nil then layout[key] = nil end
			end
		end
	end
end

Store.migrations[39] = function(data)
	for _, layout in pairs(data.layouts) do
		local entry = type(layout) == "table" and layout["minimap.main"]
		if type(entry) == "table" then
			railEntry(entry, "minimap.main", { "TOPRIGHT", -20, -38 }, { ["minimap.main"] = { "TOPRIGHT", -20, -38 } })
			if entry.anchor then layout["medallions:minimap.main"] = { anchor = entry.anchor, x = entry.x, y = entry.y } end
			if next(entry) == nil then layout["minimap.main"] = nil end
		end
	end
end

Store.migrations[40] = function(data)
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" then
			profile.Skins = type(profile.Skins) == "table" and profile.Skins or {}
			profile.Skins.restedXP = type(profile.Skins.restedXP) == "table" and profile.Skins.restedXP or {}
			profile.Skins.restedXP.boxes = true
		end
	end
end

Store.migrations[41] = function(data)
	local moved = false
	for name, profile in pairs(data.profiles) do
		if type(profile) == "table" then
			profile.DataBars = type(profile.DataBars) == "table" and profile.DataBars or {}
			profile.DataBars.strip = type(profile.DataBars.strip) == "table" and profile.DataBars.strip or {}
			profile.DataBars.strip.enabled = true
			profile.DataBars.strip.placement = "top"
			local layout = data.layouts[name]
			local entry = type(layout) == "table" and layout["databars.strip"]
			if type(entry) == "table" and not layout["medallions:databars.strip"] then
				layout["medallions:databars.strip"] = {}
				for field, value in pairs(entry) do layout["medallions:databars.strip"][field] = value end
			end
			local old = type(layout) == "table" and layout["databars.strip"]
			if type(old) == "table" then
				local default = ns.Setup.Layouts.Default("databars.strip")
				if (old.anchor and old.anchor ~= default.anchor) or (old.x and old.x ~= default.x) or (old.y and old.y ~= default.y) then moved = true end
				old.anchor, old.x, old.y, old.width, old.height = nil, nil, nil, nil, nil
				if next(old) == nil then layout["databars.strip"] = nil end
			end
		end
	end
	if moved then ns.Print(L["the data strip is now a top bar; move it in Layout Mode."]) end
end

Store.migrations[42] = function(data)
	for name, profile in pairs(data.profiles) do
		local layout = data.layouts[name]
		local moved = type(layout) == "table" and (layout["medallions:unitframes.crestDebuffs"] or layout["unitframes.crestDebuffs"])
		if type(profile) == "table" and type(moved) == "table" and (moved.x ~= nil or moved.y ~= nil or moved.anchor ~= nil) then
			profile.UnitFrames = type(profile.UnitFrames) == "table" and profile.UnitFrames or {}
			if profile.UnitFrames.auraLayout == nil then profile.UnitFrames.auraLayout = "fan" end
		end
	end
end

Store.migrations[43] = function(data)
	for _, profile in pairs(data.profiles) do
		local frames = type(profile) == "table" and type(profile.UnitFrames) == "table" and profile.UnitFrames or {}
		for _, kind in pairs(frames) do
			if type(kind) == "table" and type(kind.portraitZoom) == "number" and kind.classZoom == nil then kind.classZoom = kind.portraitZoom end
		end
	end
end

Store.migrations[44] = function(data)
	for _, profile in pairs(data.profiles) do
		local player = type(profile) == "table" and type(profile.UnitFrames) == "table" and profile.UnitFrames.player
		if type(player) == "table" and player.medallionsAuras == true then player.medallionsAuras = nil end
	end
end

local RETIRED = { ActionBars = { "useTray", "tray", "trayColumn" }, UnitFrames = { "orbGlass", "orbLedge", "orbCastRoom" }, CombatText = { "fieldDistance" } }
local RETIRED_UNIT = { "castbarIconRight", "castbarIconSize", "castbarIconX", "castbarIconY", "castbarInside" }

local function Table(value)
	return type(value) == "table" and value or {}
end

local function DropStyledPositions(positions)
	for key in pairs(Table(positions)) do
		if type(key) == "string" and (key:match("^orbs:") or key:match("^frames:")) then positions[key] = nil end
	end
end

Store.migrations[45] = function(data, live)
	local moved = false
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" then
			local hud = Table(profile.HudStyle).style
			local frames = hud == nil or hud == "frames"
			moved = moved or hud == "orbs"
			profile.HudStyle = frames and { style = "frames", look = {} } or nil
			for module, values in pairs(frames and ns.HudStyle.FRAMES_LOOK or {}) do
				profile[module] = Table(profile[module])
				for path, value in pairs(values) do
					local group, leaf = path:match("^(%a+)%.(%a+)$")
					local node = Table(profile[module][group])
					profile[module][group] = node
					profile.HudStyle.look[module .. "." .. path] = node[leaf] == nil
					if node[leaf] == nil then node[leaf] = value end
				end
			end
			for module, keys in pairs(RETIRED) do
				if not frames or module == "UnitFrames" then
					local section = Table(profile[module])
					for _, key in ipairs(keys) do section[key] = nil end
				end
			end
			if type(profile.Chat) == "table" and profile.Chat.framing == "auto" then profile.Chat.framing = nil end
			local strip = Table(Table(profile.DataBars).strip)
			if not frames then
				strip.modules, strip.height = nil, nil
				if strip.placement == "top" then strip.placement = "dock" end
			end
			for _, bar in pairs(Table(profile.ActionBars)) do
				if type(bar) == "table" and bar.split == "auto" then bar.split = nil end
			end
			for kind, unit in pairs(Table(profile.UnitFrames)) do
				if type(unit) == "table" and not frames then
					for _, key in ipairs(RETIRED_UNIT) do unit[key] = nil end
					local slab = (kind == "player" or kind == "target") and "column" or "lumen"
					if unit.style ~= nil and unit.style ~= "plate" and unit.style ~= slab then unit.style = nil end
				end
			end
			if not frames and Table(profile.Widgets).cardMaterial == "Glass" then
				profile.Skins = Table(profile.Skins)
				profile.Skins.contextMenus = Table(profile.Skins.contextMenus)
				profile.Skins.contextMenus.enabled = false
			end
		end
	end
	for _, layout in pairs(data.layouts) do
		DropStyledPositions(layout)
	end
	for _, positions in pairs(Table(Table(data.account).namedLayouts)) do
		DropStyledPositions(positions)
	end
	if moved and live then ns.Print(L["Orbs is gone, so your HUD moved to Medallions. Frames is still here: pick it under HUD style at the top of the settings window's General page."]) end
end

Store.migrations[46] = function(data)
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" and Table(profile.HudStyle).style ~= "frames" then
			local widgets, options = Table(profile.Widgets), Table(profile.OptionsPresentation)
			widgets.ornaments, widgets.cardMaterial, options.samples = nil, nil, nil
		end
	end
end

Store.migrations[47] = function(data)
	for _, profile in pairs(data.profiles) do
		if type(profile) == "table" then
			Table(Table(profile.Meters).threat).followGuide = nil
		end
	end
end

local AURA_BASE = {
	player = { auraPosition = "BELOW", auraGrowth = "RIGHT_DOWN", auraSize = 22, auraSpacing = 2, auraColumns = 8, auraRows = 1 },
	target = { auraPosition = "SIDE", auraGrowth = "RIGHT_DOWN", auraSize = 27.6, auraSpacing = 4, auraColumns = 4, auraRows = 1 },
}

Store.migrations[48] = function(data)
	for _, profile in pairs(data.profiles) do
		for kind, base in pairs(AURA_BASE) do
			local unit = Table(Table(Table(profile).UnitFrames)[kind])
			for key, default in pairs(base) do
				local value, name = unit[key], key:gsub("^a", "A")
				if value ~= nil and value ~= default then
					local own = kind == "target" and (key == "auraRows" and "rowsBoth" or key ~= "auraPosition" and "slab")
					for _, layout in ipairs({ "rows", own or nil }) do
						if unit[layout .. name] == nil then unit[layout .. name] = value end
					end
				end
			end
		end
	end
end

Store.migrations[49] = function(data)
	for _, profile in pairs(data.profiles) do
		local pet = type(profile) == "table" and Table(Table(profile.UnitFrames).pet)
		if pet and type(pet.happiness) == "boolean" then
			pet.happiness = pet.happiness and "always" or "off"
		end
	end
end

local BAR_SHAPES = {
	bar1 = { 12, 1, 12 }, bar2 = { 12, 1, 12 }, bar3 = { 12, 1, 12 }, bar4 = { 12, 12, 1 }, bar5 = { 12, 12, 1 }, bar6 = { 12, 12, 1 },
	pet = { 10, 0, 0 }, stance = { 10, 0, 0, fold = true }, consumables = { 12, 2, 6, 12 },
}

local function BarShape(bar, shape)
	if type(bar) ~= "table" or bar.perRow ~= nil then return end
	if shape.fold and bar.orientation == "VERTICAL" then bar.legacyLayout = true end
	local count, rows = bar.buttons, bar.rows
	if type(count) ~= "number" or count ~= count then count = shape[1] end
	if type(rows) ~= "number" or rows ~= rows then rows, bar.rows = nil, nil end
	count = math.min(shape[1], math.max(1, math.floor(count)))
	if (rows or shape[2]) == 0 then
		if rows then bar.perRow = 0 end
		return
	end
	local columns = math.ceil(count / math.min(count, math.max(1, math.floor(rows or shape[2]))))
	local lines = math.ceil(count / columns)
	if shape[4] then
		local wide = math.ceil(shape[4] / math.min(shape[4], math.max(1, math.floor(rows or shape[2]))))
		if lines > math.ceil(shape[4] / wide) then bar.legacyLayout = true end
		if bar.orientation == "VERTICAL" then columns = wide else lines = math.ceil(shape[4] / wide) end
	end
	if rows then
		bar.perRow, bar.rows = columns, lines
	elseif columns ~= shape[3] then
		bar.perRow = columns
	end
end

Store.migrations[50] = function(data)
	for _, profile in pairs(data.profiles) do
		local bars = type(profile) == "table" and type(profile.ActionBars) == "table" and profile.ActionBars
		if bars then
			for key, shape in pairs(BAR_SHAPES) do
				BarShape(bars[key], shape)
				local previous = type(bars.extraBarsPrevious) == "table" and bars.extraBarsPrevious[key]
				if type(previous) == "table" then BarShape(previous.settings, shape) end
			end
		end
	end
end

Store.migrations[51] = function(data)
	for _, profile in pairs(data.profiles) do
		local layout = type(profile) == "table" and profile.Layout
		local hud = type(profile) == "table" and profile.HudStyle
		local frames = type(hud) == "table" and hud.style == "frames"
		local bars = type(profile) == "table" and profile.ActionBars
		local consumables = type(bars) == "table" and bars.consumables
		if type(layout) == "table" and layout.preset == "Birg" and not frames and type(consumables) == "table" and consumables.enabled == false then
			consumables.enabled = true
		end
	end
end

local RANGE_PLACE, RANGE_DEFAULT = { "anchor", "x", "y", "scale" }, { anchor = "CENTER", x = -90, y = 0 }

local function RangePlace(positions)
	local entry = type(positions) == "table" and positions["qol.range"]
	if type(entry) ~= "table" then return end
	local default = true
	for field, value in pairs(RANGE_DEFAULT) do
		local saved = entry[field]
		if saved ~= nil and not (saved == value or type(saved) == "number" and type(value) == "number" and math.abs(saved - value) < 1e-6) then default = false end
	end
	local styled = type(positions["medallions:qol.range"]) == "table" and positions["medallions:qol.range"] or {}
	for _, field in ipairs(RANGE_PLACE) do
		if styled[field] == nil and not (default and RANGE_DEFAULT[field] ~= nil) then styled[field] = entry[field] end
	end
	if next(styled) ~= nil then positions["medallions:qol.range"] = styled end
end

Store.migrations[52] = function(data)
	for _, layout in pairs(data.layouts) do
		RangePlace(layout)
	end
	for _, positions in pairs(Table(Table(data.account).namedLayouts)) do
		RangePlace(positions)
	end
end

local COMBAT_TEXT_FRAMES = { size = 18, critScale = 1.6, duration = 1.2, maxPerFrame = 4 }
local COMBAT_TEXT_FRAMES_TOKENS = { damageColor = "white", critTint = "neutral" }

local function CombatTextFrames()
	local frames = {}
	for key, value in pairs(COMBAT_TEXT_FRAMES) do frames[key] = value end
	for key, token in pairs(COMBAT_TEXT_FRAMES_TOKENS) do
		local r, g, b = ns.Tokens.Color(token)
		frames[key] = { r = r, g = g, b = b }
	end
	return frames
end

local function SameValue(a, b)
	if type(a) == "table" and type(b) == "table" then
		return a.r == b.r and a.g == b.g and a.b == b.b
	end
	return a == b
end

local function Unstripped(value, default)
	if type(value) ~= "table" then return value end
	local full = {}
	if type(default) == "table" then
		for field, part in pairs(default) do full[field] = part end
	end
	for field, part in pairs(value) do full[field] = part end
	return full
end

Store.migrations[53] = function(data)
	local defaults = CombatTextFrames()
	for _, profile in pairs(data.profiles) do
		local text = type(profile) == "table" and profile.CombatText
		if type(text) == "table" then
			for key, frames in pairs(defaults) do
				local value, styled = Unstripped(text[key], frames), key .. "Medallions"
				if value ~= nil and text[styled] == nil and not SameValue(value, frames) then
					text[styled] = value
				end
			end
		end
	end
end

local GROUP_RANGE_ALPHA = 0.4

Store.migrations[54] = function(data)
	for _, profile in pairs(data.profiles) do
		local frames = type(profile) == "table" and profile.GroupFrames
		local range = type(frames) == "table" and frames.range
		if type(range) == "table" and type(range.alpha) == "number" and range.alpha ~= GROUP_RANGE_ALPHA and range.alphaReadable == nil then
			range.alphaReadable = range.alpha
		end
	end
end

Store.migrations[55] = function(data)
	for _, profile in pairs(data.profiles) do
		local frames = type(profile) == "table" and profile.GroupFrames
		local reminders = type(frames) == "table" and frames.reminders
		if type(reminders) == "table" and reminders.thornsTank ~= nil then
			if reminders.thornsTank == true then reminders.thornsWho = "TANK" end
			reminders.thornsTank = nil
		end
	end
end

Store.migrations[56] = function(data)
	for _, profile in pairs(data.profiles) do
		local minimap = type(profile) == "table" and profile.Minimap
		local column = type(minimap) == "table" and minimap.column
		if type(column) == "table" and column.side == "inside" then
			column.side = "right"
		end
	end
end
