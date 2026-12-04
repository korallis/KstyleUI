-- Store.lua: SavedVariables, profiles, defaults, migrations, export and import.
local addonName, ns = ...

local Store = {}
ns.Store = Store

local L = ns.L
local Codec = ns.Codec
local format, sub, floor, huge = string.format, string.sub, math.floor, math.huge

Store.DB_VERSION = 51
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

local PREFIX = "KSUI1:"
local LUA_MAGIC = "KSL1:"
local KIND = "KstyleUI profile"
local DEFAULT_PROFILE = "Default"
local ZLIB = 1
local MAX_INPUT = 131072
local MAX_INFLATED = 2097152
local MAX_DEPTH = 12
local MAX_NODES = 20000
local MAX_STRING = 1024
local MAX_KEY = 64
local MAX_NAME = 48
local MAX_INTEGER_KEY = 2147483647
local FIELDS = { "profiles", "characters", "layouts", "account", "devlog" }
local PAYLOAD_FIELDS = { kind = true, version = true, name = true, settings = true, layout = true, namedLayouts = true, specs = true, editMode = true }
local ENCODING_FUNCTIONS = { "SerializeCBOR", "DeserializeCBOR", "CompressString", "DecompressString", "EncodeBase64", "DecodeBase64" }

local PASTE = L["Paste a KstyleUI profile string first."]
local NOT_OURS = L["This is not a KstyleUI profile string. KstyleUI profile strings start with KSUI1:."]
local NEWER = L["This profile comes from a newer version of KstyleUI. Update KstyleUI and try again."]
local DAMAGED = L["This profile string is damaged or incomplete. Copy the whole string and try again."]
local NOT_LOADED = L["KstyleUI has not loaded its saved settings yet."]

local db, active, activeName, account, charKey
local registered = {}
local sections = setmetatable({}, { __mode = "k" })
local implicit = {}
local logged = {}

local function log(message)
	local DevTest = ns.DevTest
	if DevTest and DevTest.Log then
		DevTest.Log("Store", message)
	end
end

local function logOnce(key, message)
	if not logged[key] then
		logged[key] = true
		log(message)
	end
end

local function isAtomic(t)
	return next(t) == nil or t[1] ~= nil
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = type(v) == "table" and deepCopy(v) or v
	end
	return out
end

local function deepEqual(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in pairs(a) do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function sectionDefaults(section)
	local defaults = registered[section]
	if defaults then
		return defaults
	end
	local switch = ns.Features.modules[section]
	if switch == nil then
		return nil
	end
	defaults = implicit[section]
	if not defaults then
		defaults = { enabled = switch }
		implicit[section] = defaults
	end
	return defaults
end

local function fill(dest, defaults)
	for key, default in pairs(defaults) do
		local value, kind = dest[key], type(default)
		if type(value) ~= kind then
			dest[key] = kind == "table" and deepCopy(default) or default
		elseif kind == "table" and not isAtomic(default) then
			fill(value, default)
		end
	end
end

local function strip(live, defaults)
	local out
	for key, value in pairs(live) do
		local default = defaults and defaults[key]
		local kept
		if type(value) == "table" then
			if type(default) == "table" and not isAtomic(default) then
				kept = strip(value, default)
			elseif type(default) == "table" then
				if not deepEqual(value, default) then
					kept = deepCopy(value)
				end
			elseif next(value) ~= nil then
				kept = deepCopy(value)
			end
		elseif value ~= default then
			kept = value
		end
		if kept ~= nil then
			out = out or {}
			out[key] = kept
		end
	end
	return out
end

local function stripProfile(profile)
	local out = {}
	for section, values in pairs(profile) do
		if type(values) == "table" then
			out[section] = strip(values, sectionDefaults(section))
		end
	end
	return out
end

local function fillSection(profile, section)
	local values = profile[section]
	if type(values) ~= "table" then
		values = {}
		profile[section] = values
	end
	local defaults = sectionDefaults(section)
	if defaults then
		fill(values, defaults)
	end
	return values
end

local function fillProfile(profile)
	for section in pairs(registered) do
		fillSection(profile, section)
	end
	for section in pairs(ns.Features.modules) do
		fillSection(profile, section)
	end
end

local function validName(name)
	if type(name) ~= "string" then
		return nil, L["A profile name must be text."]
	end
	local trimmed = name:match("^%s*(.-)%s*$")
	if trimmed == "" then
		return nil, L["A profile name cannot be empty."]
	end
	if #trimmed > MAX_NAME then
		return nil, format(L["A profile name must be %d characters or fewer."], MAX_NAME)
	end
	if trimmed:find("[%c|]") then
		return nil, L["A profile name cannot contain control characters or the | character."]
	end
	return trimmed
end

local function freeName(base)
	if not db.profiles[base] then
		return base
	end
	for i = 2, 999 do
		local suffix = " (" .. i .. ")"
		local name = sub(base, 1, MAX_NAME - #suffix) .. suffix
		if not db.profiles[name] then
			return name
		end
	end
	return base .. " " .. tostring(time and time() or 0)
end

local function resolveCharacter()
	local name = UnitName and UnitName("player")
	local realm = GetRealmName and GetRealmName()
	if issecretvalue and (issecretvalue(name) or issecretvalue(realm)) then
		return nil
	end
	if type(name) ~= "string" or name == "" or type(realm) ~= "string" or realm == "" then
		return nil
	end
	return realm .. "-" .. name
end

local function upgrade(data, report)
	local target = Store.DB_VERSION
	for version = data.version + 1, target do
		local step = Store.migrations[version]
		if step ~= nil then
			local ok
			if type(step) ~= "function" then
				ok = false
			elseif report then
				ok = ns.Call(step, data, true)
			else
				ok = pcall(step, data, false)
			end
			if not ok then
				return false, version
			end
		end
		data.version = version
	end
	return true
end

local function repair(data)
	for _, field in ipairs(FIELDS) do
		if type(data[field]) ~= "table" then
			if data[field] ~= nil then
				log("replaced KstyleUIDB." .. field .. ", which was a " .. type(data[field]))
			end
			data[field] = {}
		end
	end
	for name, profile in pairs(data.profiles) do
		if type(name) ~= "string" or type(profile) ~= "table" then
			data.profiles[name] = nil
			log("dropped a damaged profile " .. tostring(name))
		end
	end
	for key, name in pairs(data.characters) do
		if type(key) ~= "string" or type(name) ~= "string" then
			data.characters[key] = nil
		end
	end
	for name, layout in pairs(data.layouts) do
		if type(layout) ~= "table" then
			data.layouts[name] = nil
		end
	end
	local version = data.version
	if type(version) ~= "number" or version < 1 or version ~= floor(version) then
		data.version = 1
	end
end

local function activate(name)
	local profile = db.profiles[name]
	if type(profile) ~= "table" then
		profile = {}
		db.profiles[name] = profile
	end
	if type(db.layouts[name]) ~= "table" then
		db.layouts[name] = {}
	end
	fillProfile(profile)
	active, activeName = profile, name
	if charKey then
		db.characters[charKey] = name
	end
end

local function retargetBackup(from, to)
	if account.restoreProfile ~= from then
		return
	end
	if to == nil then
		account.restoreProfile, account.editModeBackup, account.restoreCharacters = nil, nil, nil
		return
	end
	account.restoreProfile = to
	local layouts, characters = account.editModeBackup, account.restoreCharacters
	if type(layouts) == "table" and layouts.profile == from then
		layouts.profile = to
	end
	if type(characters) == "table" and characters.profile == from then
		characters.profile = to
	end
end

local function mapRestoreChoices(map)
	local saved = account.restoreCharacters
	if type(saved) ~= "table" then
		return
	end
	if type(saved.current) == "string" then
		saved.current = map(saved.current) or false
	end
	local characters = type(saved.characters) == "table" and saved.characters or {}
	for key, name in pairs(characters) do
		if name then
			characters[key] = map(name) or false
		end
	end
	local choices = type(saved.account) == "table" and saved.account or {}
	for _, config in pairs(type(choices.specs) == "table" and choices.specs or {}) do
		local profiles = type(config) == "table" and config.profiles
		for key, name in pairs(type(profiles) == "table" and profiles or {}) do
			profiles[key] = map(name)
		end
	end
	local keys = type(choices.keys) == "table" and choices.keys or {}
	for i, name in pairs(keys) do
		keys[i] = map(name)
	end
end

local function followRestoreChoices(from, to)
	mapRestoreChoices(function(name)
		if name == from then
			return to
		end
		return name
	end)
end

local function load()
	local data = KstyleUIDB
	local fresh = type(data) ~= "table"
	if fresh then
		data = { version = Store.DB_VERSION }
		KstyleUIDB = data
	end
	repair(data)
	if data.version > Store.DB_VERSION then
		log("saved data is from a newer KstyleUI (version " .. data.version .. "); migrations skipped")
	elseif data.version < Store.DB_VERSION then
		local from = data.version
		local ok, failedAt = upgrade(data, true)
		if ok then
			log("migrated saved data from version " .. from .. " to " .. data.version)
		else
			log("migration to version " .. failedAt .. " failed; saved data stays at version " .. data.version)
		end
	end
	db = data
	account = data.account
	fill(account, ns.Features.account)
	if account.restoreProfile ~= nil and type(db.profiles[account.restoreProfile]) ~= "table" then
		retargetBackup(account.restoreProfile, nil)
	end
	mapRestoreChoices(function(name)
		if type(db.profiles[name]) == "table" then
			return name
		end
	end)
	charKey = resolveCharacter()
	local name = charKey and validName(db.characters[charKey]) or DEFAULT_PROFILE
	activate(name)
	log((fresh and "created saved data" or "loaded saved data") .. "; profile " .. name .. (charKey and "" or " (character not known yet)"))
end

local function login()
	if charKey or not db then
		return
	end
	charKey = resolveCharacter()
	if not charKey then
		log("character still unknown at PLAYER_LOGIN; profile assignment is not saved")
		return
	end
	local name = validName(db.characters[charKey])
	if name and name ~= activeName then
		Store.SetProfile(name)
	else
		db.characters[charKey] = activeName
	end
end

local function logout()
	if not db then
		return
	end
	for name, profile in pairs(db.profiles) do
		db.profiles[name] = stripProfile(profile)
	end
	db.account = strip(account, ns.Features.account) or {}
end

local function requireLoaded(fnName)
	if not db then
		error("KstyleUI.Store." .. fnName .. ": the saved settings load at ADDON_LOADED; read settings in Enable", 3)
	end
end

local function copyDefaults(value)
	local out = {}
	for key, child in pairs(value) do
		local kt, ct, problem = type(key), type(child)
		if kt ~= "string" and kt ~= "number" then
			return nil, " has a " .. kt .. " key"
		elseif ct == "table" then
			child, problem = copyDefaults(child)
		elseif ct == "number" then
			if child ~= child or child == huge or child == -huge then
				problem = " is not a finite number"
			end
		elseif ct ~= "boolean" and ct ~= "string" then
			problem = " is a " .. ct .. "; settings hold only booleans, numbers, strings and tables"
		end
		if problem then
			return nil, "." .. tostring(key) .. problem
		end
		out[key] = child
	end
	return out
end

function Store.RegisterDefaults(section, defaults)
	if type(section) ~= "string" or not section:match("^%a[%w_]*$") then
		error("KstyleUI.Store.RegisterDefaults: section must be a name, got " .. tostring(section), 2)
	end
	if registered[section] then
		error("KstyleUI.Store.RegisterDefaults: " .. section .. " is already registered", 2)
	end
	if type(defaults) ~= "table" then
		error("KstyleUI.Store.RegisterDefaults: defaults for " .. section .. " must be a table", 2)
	end
	local switch = ns.Features.modules[section]
	if switch ~= nil and defaults.enabled ~= nil and defaults.enabled ~= switch then
		error("KstyleUI.Store.RegisterDefaults: " .. section .. " defaults.enabled must be " .. tostring(switch) .. ", its switch in Features.modules", 2)
	end
	local copy, problem = copyDefaults(defaults)
	if problem then
		error("KstyleUI.Store.RegisterDefaults: " .. section .. " defaults" .. problem, 2)
	end
	if switch ~= nil then
		copy.enabled = switch
	end
	registered[section] = copy
	if active then
		fillSection(active, section)
	end
end

function Store.Defaults(section)
	return registered[section]
end

function Store.WithDefaults(section, values)
	local out = deepCopy(type(values) == "table" and values or {})
	local defaults = sectionDefaults(section)
	if defaults then
		fill(out, defaults)
	end
	return out
end

function Store.WithoutDefaults(settings)
	return stripProfile(settings)
end

function Store.IsLoaded()
	return db ~= nil
end

function Store.Data()
	return db
end

function Store.Profile()
	requireLoaded("Profile")
	return active
end

function Store.Module(name)
	local values = active and active[name]
	if sections[values] == name then
		return values
	end
	if registered[name] and type(values) == "table" then
		sections[values] = name
		return values
	end
	requireLoaded("Module")
	if not sectionDefaults(name) then
		error("KstyleUI.Store.Module: unknown settings section " .. tostring(name), 2)
	end
	return type(values) == "table" and values or fillSection(active, name)
end

function Store.Account()
	requireLoaded("Account")
	return account
end

function Store.Layout()
	requireLoaded("Layout")
	local layout = db.layouts[activeName]
	if type(layout) ~= "table" then
		layout = {}
		db.layouts[activeName] = layout
	end
	return layout
end

function Store.ProfileName()
	return activeName
end

function Store.ListProfiles()
	local names = {}
	if db then
		for name in pairs(db.profiles) do
			names[#names + 1] = name
		end
		table.sort(names)
	end
	return names
end

local function existing(name)
	local clean, err = validName(name)
	if not clean then
		return nil, err
	end
	if type(db.profiles[clean]) ~= "table" then
		return nil, format(L["There is no profile named %s."], clean)
	end
	return clean
end

function Store.SetProfile(name)
	if not db then
		return false, NOT_LOADED
	end
	local clean, err = validName(name)
	if not clean then
		return false, err
	end
	if clean == activeName then
		return true
	end
	local old = activeName
	activate(clean)
	ns.Callbacks.Fire("ProfileChanged", clean, old)
	return true
end

function Store.CreateProfile(name)
	if not db then
		return false, NOT_LOADED
	end
	local clean, err = validName(name)
	if not clean then
		return false, err
	end
	if db.profiles[clean] then
		return false, format(L["A profile named %s already exists."], clean)
	end
	db.profiles[clean] = {}
	db.layouts[clean] = {}
	return true, clean
end

function Store.CopyProfile(source, target)
	if not db then
		return false, NOT_LOADED
	end
	local from, err = existing(source)
	if not from then
		return false, err
	end
	local to
	to, err = validName(target)
	if not to then
		return false, err
	end
	if from == to then
		return true
	end
	db.profiles[to] = stripProfile(db.profiles[from])
	db.layouts[to] = deepCopy(db.layouts[from] or {})
	if to == activeName then
		activate(to)
		ns.Callbacks.Fire("ProfileChanged", to, to)
	end
	return true
end

local function reassignSpecializations(from, to, hotkey)
	local assignments = account.specializationProfiles
	for _, config in pairs(type(assignments) == "table" and assignments or {}) do
		local profiles = type(config) == "table" and config.profiles
		for key, name in pairs(type(profiles) == "table" and profiles or {}) do
			if name == from then
				profiles[key] = to
			end
		end
	end
	local keys = type(account.profileKeys) == "table" and account.profileKeys or {}
	for i, name in pairs(keys) do
		if name == from then keys[i] = hotkey end
	end
end

function Store.RenameProfile(old, new)
	if not db then
		return false, NOT_LOADED
	end
	local from, err = existing(old)
	if not from then
		return false, err
	end
	local to
	to, err = validName(new)
	if not to then
		return false, err
	end
	if from == to then
		return true
	end
	if db.profiles[to] then
		return false, format(L["A profile named %s already exists."], to)
	end
	db.profiles[to], db.profiles[from] = db.profiles[from], nil
	db.layouts[to], db.layouts[from] = db.layouts[from] or {}, nil
	reassignSpecializations(from, to, to)
	followRestoreChoices(from, to)
	retargetBackup(from, to)
	for key, name in pairs(db.characters) do
		if name == from then
			db.characters[key] = to
		end
	end
	if from == activeName then
		activeName = to
		ns.Callbacks.Fire("ProfileChanged", to, from)
	end
	return true
end

function Store.DeleteProfile(name)
	if not db then
		return false, NOT_LOADED
	end
	local clean, err = existing(name)
	if not clean then
		return false, err
	end
	if clean == activeName then
		return false, L["You cannot delete the active profile. Switch to another profile first."]
	end
	db.profiles[clean] = nil
	db.layouts[clean] = nil
	reassignSpecializations(clean, activeName)
	followRestoreChoices(clean, nil)
	retargetBackup(clean, nil)
	for key, assigned in pairs(db.characters) do
		if assigned == clean then
			db.characters[key] = nil
		end
	end
	ns.Callbacks.Fire("ProfileDeleted", clean)
	return true
end

function Store.ResetProfile(name)
	if not db then
		return false, NOT_LOADED
	end
	local clean, err = existing(name or activeName)
	if not clean then
		return false, err
	end
	db.profiles[clean] = {}
	db.layouts[clean] = {}
	if clean == activeName then
		activate(clean)
		ns.Callbacks.Fire("ProfileChanged", clean, clean)
	end
	return true
end

function Store.CharacterKey()
	return charKey
end

function Store.Characters()
	local out = {}
	if db then
		for key, name in pairs(db.characters) do
			out[key] = name
		end
	end
	return out
end

function Store.AssignCharacter(key, name)
	if not db then
		return false, NOT_LOADED
	end
	if type(key) ~= "string" or (key ~= charKey and db.characters[key] == nil) then
		return false, format(L["KstyleUI does not know a character named %s."], tostring(key))
	end
	local clean, err = existing(name)
	if not clean then
		return false, err
	end
	if key == charKey then
		return Store.SetProfile(clean)
	end
	db.characters[key] = clean
	return true
end

local function encoding()
	local api = C_EncodingUtil
	if type(api) ~= "table" then
		return nil, "C_EncodingUtil is missing"
	end
	for _, fnName in ipairs(ENCODING_FUNCTIONS) do
		if type(api[fnName]) ~= "function" then
			return nil, "C_EncodingUtil." .. fnName .. " is missing"
		end
	end
	return api
end

local function zlib()
	local methods = Enum and Enum.CompressionMethod
	return methods and methods.Zlib or ZLIB
end

local function encodeCBOR(payload)
	local api, missing = encoding()
	if not api then
		return nil, missing
	end
	local ok, cbor = pcall(api.SerializeCBOR, payload)
	if not ok or type(cbor) ~= "string" then
		return nil, "SerializeCBOR failed: " .. tostring(cbor)
	end
	local packed
	ok, packed = pcall(api.CompressString, cbor, zlib())
	if not ok or type(packed) ~= "string" then
		return nil, "CompressString failed: " .. tostring(packed)
	end
	local encoded
	ok, encoded = pcall(api.EncodeBase64, packed)
	if not ok or type(encoded) ~= "string" then
		return nil, "EncodeBase64 failed: " .. tostring(encoded)
	end
	return encoded
end

local function encodeLua(payload)
	local ok, body = pcall(Codec.Serialize, payload)
	if not ok then
		return nil, tostring(body)
	end
	return Codec.EncodeBase64(LUA_MAGIC .. #body .. ":" .. Codec.Adler32(body) .. ":" .. body)
end

function Store.Export(name)
	if not db then
		return nil, NOT_LOADED
	end
	name = name or activeName
	local profile = db.profiles[name]
	if type(profile) ~= "table" then
		return nil, format(L["There is no profile named %s."], tostring(name))
	end
	local payload = {
		kind = KIND,
		version = Store.DB_VERSION,
		name = name,
		settings = stripProfile(profile),
		layout = deepCopy(db.layouts[name] or {}),
		namedLayouts = deepCopy(account.namedLayouts),
	}
	local text, why = encodeCBOR(payload)
	local path = "C_EncodingUtil"
	if not text then
		path = "Lua"
		local err
		text, err = encodeLua(payload)
		if not text then
			log("export failed: " .. tostring(err))
			return nil, L["This profile could not be exported."]
		end
		logOnce("export:Lua", "export via the Lua serializer (" .. tostring(why) .. ")")
	else
		logOnce("export:C_EncodingUtil", "export via C_EncodingUtil (CBOR, zlib, base64)")
	end
	return PREFIX .. text, path
end

local function readLua(raw)
	local length, checksum, start = raw:match("^KSL1:(%d+):(%d+):()")
	if not length or #length > 9 or #checksum > 10 then
		return nil, DAMAGED
	end
	local body = sub(raw, start)
	if #body ~= tonumber(length) or Codec.Adler32(body) ~= tonumber(checksum) then
		return nil, DAMAGED
	end
	local value = Codec.Deserialize(body)
	if value == nil then
		return nil, DAMAGED
	end
	return value
end

local function readCBOR(raw)
	if raw:byte(1) ~= 120 then
		return nil, DAMAGED
	end
	local api = encoding()
	if not api then
		return nil, L["This profile string was made with C_EncodingUtil, which this game client does not have."]
	end
	local ok, inflated = pcall(api.DecompressString, raw, zlib())
	if not ok or type(inflated) ~= "string" then
		return nil, DAMAGED
	end
	if #inflated > MAX_INFLATED then
		return nil, L["This profile string unpacks to something too large to be a KstyleUI profile."]
	end
	local value
	ok, value = pcall(api.DeserializeCBOR, inflated)
	if not ok or value == nil then
		return nil, DAMAGED
	end
	return value
end

local function decodeBase64(body)
	local api = encoding()
	if api then
		local ok, raw = pcall(api.DecodeBase64, body)
		if ok and type(raw) == "string" then
			return raw
		end
		logOnce("decode:Lua", "C_EncodingUtil.DecodeBase64 failed; decoding with Lua instead")
	end
	return Codec.DecodeBase64(body)
end

local function walk(value, path, depth, state)
	local t = type(value)
	if t == "table" then
		if depth > MAX_DEPTH then
			return format(L["The profile is nested too deeply at %s."], path)
		end
		for key, child in pairs(value) do
			state.nodes = state.nodes + 1
			if state.nodes > MAX_NODES then
				return L["The profile has too many values."]
			end
			local kt = type(key)
			local label
			if kt == "string" then
				if #key > MAX_KEY then
					return format(L["The profile has a key that is too long at %s."], path)
				end
				if key:find("[%c|]") then
					return format(L["The profile has a key with a control character at %s."], path)
				end
				label = path .. "." .. key
			elseif kt == "number" then
				if key ~= floor(key) or key < -MAX_INTEGER_KEY or key > MAX_INTEGER_KEY then
					return format(L["The profile has a key that is not a whole number at %s."], path)
				end
				label = path .. "[" .. key .. "]"
			else
				return format(L["The profile has a key that is not text or a number at %s."], path)
			end
			local problem = walk(child, label, depth + 1, state)
			if problem then
				return problem
			end
		end
	elseif t == "string" then
		if #value > MAX_STRING then
			return format(L["The profile has text that is too long at %s."], path)
		end
		if value:find("[%z\1-\8\11-\31\127]") then
			return format(L["The profile has a control character at %s."], path)
		end
	elseif t == "number" then
		if not Codec.IsFinite(value) then
			return format(L["The profile has a number that is not finite at %s."], path)
		end
	elseif t ~= "boolean" then
		return format(L["The profile has a value of type %s at %s."], t, path)
	end
end

local function checkRow(row, value, path, default)
	if row.type == "slider" then
		if row.shown and value == default then
			return nil
		end
		if value < row.min or value > row.max then
			return format(L["%s is out of range (%s to %s)."], path, tostring(row.min), tostring(row.max))
		end
	elseif row.type == "dropdown" or row.type == "segmented" or row.type == "pictures" then
		local options = row.options
		if type(options) == "function" then
			local ok, list = pcall(options, true)
			if not ok or type(list) ~= "table" then
				return format(L["%s could not be checked against its choices."], path)
			end
			options = list
		end
		if type(options) == "table" then
			for _, option in ipairs(options) do
				if type(option) == "table" and option.value == value then
					return nil
				end
			end
			return format(L["%s is not one of its choices."], path)
		end
	end
end

local function checkValue(value, default, section, path, key)
	if default == nil then
		return format(L["%s is not a setting KstyleUI knows."], path)
	end
	local dt, vt = type(default), type(value)
	if dt == "table" then
		if vt ~= "table" then
			return format(L["%s must be a table."], path)
		end
		if isAtomic(default) then
			return nil
		end
		for k, child in pairs(value) do
			if type(k) ~= "string" then
				return format(L["%s has a key that is not text."], path)
			end
			local problem = checkValue(child, default[k], section, path .. "." .. k, key == "" and k or key .. "." .. k)
			if problem then
				return problem
			end
		end
		return nil
	end
	if vt ~= dt then
		return format(L["%s must be a %s."], path, dt)
	end
	local Options = ns.Options
	local row = Options and Options.Row and Options.Row(section, key)
	if row then
		return checkRow(row, value, path, default)
	end
end

local function checkSettings(settings)
	for section, values in pairs(settings) do
		if type(section) ~= "string" then
			return L["The profile has settings under a name that is not text."]
		end
		if not sectionDefaults(section) then
			return format(L["The profile has settings for %s, which this KstyleUI does not know."], section)
		end
		if type(values) ~= "table" then
			return format(L["%s must be a table."], section)
		end
		local problem
		if registered[section] then
			problem = checkValue(values, registered[section], section, section, "")
		elseif values.enabled ~= nil and type(values.enabled) ~= "boolean" then
			problem = format(L["%s must be a %s."], section .. ".enabled", "boolean")
		end
		if problem then
			return problem
		end
	end
end

local function checkLayout(layout)
	for key, element in pairs(layout) do
		if type(key) ~= "string" then
			return L["The profile's layout has an element name that is not text."]
		end
		if type(element) ~= "table" then
			return format(L["The profile's layout entry %s is not a table."], key)
		end
	end
end

local function checkPayload(payload)
	if type(payload) ~= "table" or payload.kind ~= KIND then
		return nil, NOT_OURS
	end
	local problem = walk(payload, "profile", 1, { nodes = 0 })
	if problem then
		return nil, problem
	end
	for key in pairs(payload) do
		if not PAYLOAD_FIELDS[key] then
			return nil, format(L["The profile has an unexpected field: %s."], tostring(key))
		end
	end
	local version = payload.version
	if type(version) ~= "number" or version < 1 or version ~= floor(version) then
		return nil, L["The profile has no valid version number."]
	end
	if version > Store.DB_VERSION then
		return nil, NEWER
	end
	local name, nameErr = validName(payload.name)
	if not name then
		return nil, L["The profile's name is not valid: "] .. nameErr
	end
	if type(payload.settings) ~= "table" then
		return nil, L["The profile has no settings table."]
	end
	local layout = payload.layout
	if layout == nil then
		layout = {}
	elseif type(layout) ~= "table" then
		return nil, L["The profile's layout is not a table."]
	end
	local named = payload.namedLayouts
	if named ~= nil then
		if type(named) ~= "table" then return nil, L["The saved layouts are not valid."] end
		for title, positions in pairs(named) do
			if not validName(title) or type(positions) ~= "table" or checkLayout(positions) then return nil, L["The saved layouts are not valid."] end
			for _, position in pairs(positions) do
				for field, value in pairs(position) do
					if field == "anchor" then
						if type(value) ~= "string" or not ns.Layout.Geometry.IsAnchor(value) then return nil, L["The saved layouts are not valid."] end
					elseif (field ~= "x" and field ~= "y") or type(value) ~= "number" or math.abs(value) > 8192 then
						return nil, L["The saved layouts are not valid."]
					end
				end
			end
		end
	end
	for field, pattern in pairs({ specs = "^%a+:%w+$", editMode = "^[^|]+$" }) do
		local list = payload[field]
		if list ~= nil and (type(list) ~= "table" or #list > 64) then return nil, L["This profile's specialization or Edit Mode part is not valid."] end
		for i, value in pairs(list or {}) do
			if type(i) ~= "number" or type(value) ~= "string" or not value:find(pattern) then return nil, L["This profile's specialization or Edit Mode part is not valid."] end
		end
	end
	local data = {
		version = version,
		profiles = { [name] = deepCopy(payload.settings) },
		layouts = { [name] = deepCopy(layout) },
		characters = {},
		account = { namedLayouts = deepCopy(named) },
		devlog = {},
	}
	if not upgrade(data, false) or type(data.profiles[name]) ~= "table" or type(data.layouts[name]) ~= "table" then
		return nil, L["This profile comes from an older KstyleUI and could not be upgraded."]
	end
	problem = checkSettings(data.profiles[name]) or checkLayout(data.layouts[name])
	if problem then
		return nil, problem
	end
	return { kind = KIND, version = Store.DB_VERSION, name = name, settings = data.profiles[name], layout = data.layouts[name], namedLayouts = data.account.namedLayouts,
		specs = deepCopy(payload.specs), editMode = deepCopy(payload.editMode) }
end

function Store.Decode(text)
	if type(text) ~= "string" then
		return nil, PASTE
	end
	if #text > MAX_INPUT then
		return nil, L["This string is too long to be a KstyleUI profile."]
	end
	local compact = text:gsub("%s+", "")
	if compact == "" then
		return nil, PASTE
	end
	if sub(compact, 1, #PREFIX) ~= PREFIX then
		local version = tonumber(compact:match("^KSUI(%d+):") or "")
		if version and version > 1 then
			return nil, NEWER
		end
		return nil, NOT_OURS
	end
	local body = sub(compact, #PREFIX + 1)
	if body == "" or not Codec.IsBase64(body) then
		return nil, DAMAGED
	end
	local raw = decodeBase64(body)
	if not raw or raw == "" then
		return nil, DAMAGED
	end
	local payload, err
	if sub(raw, 1, #LUA_MAGIC) == LUA_MAGIC then
		payload, err = readLua(raw)
	else
		payload, err = readCBOR(raw)
	end
	if payload == nil then
		return nil, err
	end
	return checkPayload(payload)
end

function Store.CheckImport(text, name)
	if not db then
		return nil, NOT_LOADED
	end
	local payload, err = Store.Decode(text)
	if not payload then
		log("import rejected: " .. err)
		return nil, err
	end
	local target = payload.name
	if name ~= nil then
		target, err = validName(name)
		if not target then
			return nil, err
		end
	end
	return payload, target
end

function Store.ApplyImport(payload, name)
	local target = Store.AddProfile(payload, name)
	Store.SetProfile(target)
	log("imported profile " .. target)
	return target
end

function Store.Import(text, name)
	local payload, target = Store.CheckImport(text, name)
	if not payload then
		return false, target
	end
	return true, Store.ApplyImport(payload, target)
end

function Store.AddProfile(payload, name)
	local target = freeName(name)
	db.profiles[target] = payload.settings
	db.layouts[target] = payload.layout
	if payload.namedLayouts then
		account.namedLayouts = account.namedLayouts or {}
		for title, positions in pairs(payload.namedLayouts) do
			local importedName, i = title, 1
			while account.namedLayouts[importedName] and not deepEqual(account.namedLayouts[importedName], positions) do
				i = i + 1
				importedName = title:sub(1, 40) .. " " .. i
			end
			account.namedLayouts[importedName] = positions
		end
	end
	return target
end

ns.Events.Register("Store", "ADDON_LOADED", function(_, name)
	if name == addonName then
		ns.Events.Unregister("Store", "ADDON_LOADED")
		load()
	end
end)
ns.Events.Register("Store", "PLAYER_LOGIN", function()
	ns.Events.Unregister("Store", "PLAYER_LOGIN")
	login()
end)
ns.Events.Register("Store", "PLAYER_LOGOUT", logout)
