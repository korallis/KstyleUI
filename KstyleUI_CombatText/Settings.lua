-- Settings.lua: CombatText's defaults, its settings page and the checked copy of the settings that the combat path reads.
local _, ns = ...

local K = KstyleUI
local Tokens, L = K.Tokens, K.L

local Settings = {}
ns.Settings = Settings

local MODULE = "CombatText"
local SIZE_MIN, SIZE_MAX, SIZE_STEP = 8, 40, 1
local DURATION_MIN, DURATION_MAX, DURATION_STEP = 0.6, 3, 0.1
local PER_FRAME_MIN, PER_FRAME_MAX = 1, 8
local CRIT_MIN, CRIT_MAX, CRIT_STEP = 1, 2, 0.05
local DISTANCE_MIN, DISTANCE_MAX, DISTANCE_STEP = 8, 120, 4
local MEDALLIONS_FADE = 0.3
local UNIT_KEYS = { "player", "target", "targettarget", "focus", "focustarget", "pet", "boss", "party", "raid", "nameplate" }

local function TokenColor(name)
	local r, g, b = Tokens.Color(name)
	return { r = r, g = g, b = b }
end

local defaults = {
	blizzardSelf = "hide",
	blizzardTargets = "hide",
	worldFont = true,
	worldFace = "",
	style = "rise",
	direction = "up",
	shadow = "style",
	combat = false,
	damage = true,
	heals = true,
	misses = true,
	power = false,
	format = "short",
	duration = 1.2,
	maxPerFrame = 4,
	font = "",
	size = 18,
	outline = "OUTLINE",
	colorMode = "single",
	damageColor = TokenColor("white"),
	healColor = TokenColor("friendly"),
	missColor = TokenColor("text"),
	critScale = 1.6,
	critColor = true,
	critTint = TokenColor("neutral"),
	combatColor = TokenColor("neutral"),
	powerColor = TokenColor("rare"),
	playerPlacement = "field",
	fieldDistance = 48,
	fieldDistanceMedallions = 40,
	clearLanes = true,
	clearLanesFrames = false,
	calmNumbers = true,
	framePoint = "CENTER",
	distance = 40,
	groupSize = 14,
	units = {
		player = true,
		target = true,
		targettarget = false,
		focus = true,
		focustarget = false,
		pet = true,
		boss = true,
		party = true,
		raid = false,
		nameplate = false,
	},
}
Settings.defaults = defaults

local MEDALLIONS = {
	size = 20,
	critScale = 1.4,
	duration = 0.9,
	maxPerFrame = 6,
	damageColor = { r = 0xff / 255, g = 0xd2 / 255, b = 0x3f / 255 },
	critTint = { r = 0xff / 255, g = 0xf1 / 255, b = 0xa8 / 255 },
}
for key, value in pairs(MEDALLIONS) do
	defaults[key .. "Medallions"] = value
end
Settings.UNIT_KEYS = UNIT_KEYS

local BLIZZARD_OPTIONS = {
	{ value = "hide", label = L["Hide"] },
	{ value = "keep", label = L["Keep"] },
}
local STYLE_OPTIONS = {
	{ value = "rise", label = L["Rise"] },
	{ value = "arc", label = L["Arc"] },
	{ value = "pop", label = L["Pop"] },
}
local OUTLINE_OPTIONS = {
	{ value = "NONE", label = L["Soft shadow"] },
	{ value = "OUTLINE", label = L["Thin outline"] },
	{ value = "THICKOUTLINE", label = L["Thick outline"] },
}
local FORMAT_OPTIONS = {
	{ value = "short", label = L["Short, such as 12.3K"] },
	{ value = "full", label = L["Full, such as 12,345"] },
}
local COLOR_MODE_OPTIONS = {
	{ value = "school", label = L["By spell school"] },
	{ value = "single", label = L["One colour"] },
}

local PLACEMENT_OPTIONS = {
	{ value = "field", label = L["Above your character"] },
	{ value = "frame", label = L["On your player frame"] },
}
local POINT_OPTIONS = {
	{ value = "CENTER", label = L["Centre of the frame"] },
	{ value = "TOP", label = L["Above the frame"] },
}

local function Set(options)
	local out = {}
	for _, option in ipairs(options) do
		out[option.value] = true
	end
	return out
end
local BLIZZARD, STYLES, OUTLINES, FORMATS, COLOR_MODES = Set(BLIZZARD_OPTIONS), Set(STYLE_OPTIONS), Set(OUTLINE_OPTIONS), Set(FORMAT_OPTIONS), Set(COLOR_MODE_OPTIONS)
local PLACEMENTS, POINTS = Set(PLACEMENT_OPTIONS), Set(POINT_OPTIONS)
local OUTLINE_FLAGS = { NONE = "", OUTLINE = "OUTLINE", THICKOUTLINE = "THICKOUTLINE" }

local Medallions = K.Widgets.Medallions

local function ByStyle(schema)
	local out = { preview = schema.preview }
	for _, row in ipairs(schema) do
		out[#out + 1] = row
		if MEDALLIONS[row.key] then
			local shown, styled = row.showWhen, {}
			for field, value in pairs(row) do styled[field] = value end
			styled.key = row.key .. "Medallions"
			styled.showWhen = function(settings) return Medallions() and (not shown or shown(settings)) end
			row.showWhen = function(settings) return not Medallions() and (not shown or shown(settings)) end
			out[#out + 1] = styled
		end
	end
	return out
end

function Settings.Schema()
	local function WorldFontOn(settings)
		return settings.worldFont == true
	end

	local function CritColorOn(settings)
		return settings.critColor == true
	end

	Settings.schema = {
		{ type = "header", label = L["Blizzard's combat text"] },
		{
			type = "dropdown", key = "blizzardSelf", label = L["Blizzard's text over you"],
			help = L["Hide turns off the game's scrolling combat text over your character while this module is on."],
			options = BLIZZARD_OPTIONS,
		},
		{
			type = "dropdown", key = "blizzardTargets", label = L["Blizzard's numbers over targets"],
			help = L["The game's numbers over targets show only your own hits. Hide turns them off."],
			options = BLIZZARD_OPTIONS,
		},
		{ type = "header", label = L["World numbers"] },
		{
			type = "toggle", key = "worldFont", label = L["KstyleUI font for world numbers"],
			help = L["Log out to the character screen and back in to apply this font; /reload is not enough."],
		},
		{
			type = "font", key = "worldFace", label = L["World number font"],
			options = K.Widgets.InheritedFontOptions,
			help = L["Log out to the character screen and back in to apply this font; /reload is not enough."],
			showWhen = WorldFontOn,
		},
		{ type = "header", label = L["Numbers"] },
		{ type = "toggle", key = "calmNumbers", label = L["Calmer combat numbers"],
			help = L["Five lanes, brief fades and combined nearby hits. Secret amounts always stay separate."] },
		{
			type = "toggle", key = "clearLanes", label = L["Keep combat text clear"],
			help = L["In Medallions, places your numbers above the cast bars and target numbers above the debuffs."],
			showWhen = function() return Medallions() and (ns.Anchors.BindsKeptClear() or ns.Anchors.BindsField()) end,
		},
		{
			type = "toggle", key = "clearLanesFrames", label = L["Keep combat text clear"],
			help = L["Starts numbers on the target frame above it, so they never cover its name, health or cast bar."],
			showWhen = function() return not Medallions() and ns.Anchors.BindsKeptClear() end,
		},
		{
			type = "dropdown", key = "style", label = L["Animation"],
			help = L["Numbers rise straight up, arc to one side, or pop in and drift."],
			options = STYLE_OPTIONS,
		},
		{ type = "dropdown", key = "direction", label = L["Scroll direction"], help = L["Move combat text upward or downward."], options = {
			{ value = "up", label = L["Upward"] }, { value = "down", label = L["Downward"] },
		} },
		{ type = "toggle", key = "damage", label = L["Damage"], help = L["Shows the damage you take."] },
		{ type = "toggle", key = "heals", label = L["Heals"], help = L["Shows the healing you receive, with a plus sign."] },
		{
			type = "toggle", key = "misses", label = L["Misses and absorbs"],
			help = L["Shows words such as Dodge, Parry, Absorb and Immune."],
		},
		{ type = "toggle", key = "power", label = L["Power gains"], help = L["Shows the mana, rage, energy and other power you gain, with a plus sign."] },
		{
			type = "dropdown", key = "format", label = L["Number format"],
			help = L["Short numbers such as 12.3K, or full numbers such as 12,345."],
			options = FORMAT_OPTIONS,
		},
		{
			type = "slider", key = "duration", label = L["Duration"],
			help = L["How long each number stays on screen, in seconds."],
			min = DURATION_MIN, max = DURATION_MAX, step = DURATION_STEP,
		},
		{
			type = "slider", key = "maxPerFrame", label = L["Numbers at once"],
			help = L["The most numbers one place shows at a time; the oldest makes way."],
			min = PER_FRAME_MIN, max = PER_FRAME_MAX, step = 1,
		},
		{ type = "header", label = L["Text"] },
		{ type = "font", key = "font", label = L["Font"], help = L["The typeface of the numbers."], options = K.Widgets.InheritedFontOptions },
		{
			type = "slider", key = "size", label = L["Size"],
			help = L["The text size of the numbers."],
			min = SIZE_MIN, max = SIZE_MAX, step = SIZE_STEP,
		},
		{
			type = "dropdown", key = "outline", label = L["Outline"],
			help = L["A soft shadow, or a thin or thick outline that reads well over the game world."],
			options = OUTLINE_OPTIONS,
		},
		{ type = "dropdown", key = "shadow", label = L["Text shadow"], help = L["Keep the current outline's shadow, or show or hide it explicitly."], options = {
			{ value = "style", label = L["Current style"] }, { value = "show", label = L["Show"] }, { value = "hide", label = L["Hide"] },
		} },
		{ type = "header", label = L["Colours"] },
		{
			type = "dropdown", key = "colorMode", label = L["Damage colour"],
			help = L["Colour damage by its spell school, or use one colour for all damage."],
			options = COLOR_MODE_OPTIONS,
		},
		{
			type = "color", key = "damageColor", label = L["Damage"],
			help = L["The colour of damage when it does not follow the school, or the school is hidden."],
		},
		{ type = "color", key = "healColor", label = L["Heals"], help = L["The colour of healing numbers."] },
		{ type = "color", key = "missColor", label = L["Misses"], help = L["The colour of words such as Dodge and Absorb."] },
		{
			type = "color", key = "powerColor", label = L["Power gains"], help = L["The colour of power gains."],
			showWhen = function(settings) return settings.power == true end,
		},
		{ type = "header", label = L["Critical hits"] },
		{
			type = "slider", key = "critScale", label = L["Critical size"],
			help = L["How much larger critical hits and heals appear; 1 turns the emphasis off."],
			min = CRIT_MIN, max = CRIT_MAX, step = CRIT_STEP,
		},
		{
			type = "toggle", key = "critColor", label = L["Colour critical hits"],
			help = L["Draws critical damage in its own colour."],
		},
		{
			type = "color", key = "critTint", label = L["Critical colour"],
			help = L["The colour of critical damage."],
			showWhen = CritColorOn,
		},
		{ type = "header", label = L["Where numbers show"] },
		{
			type = "toggle", key = "units.player", label = L["You"],
			help = L["Shows the damage and healing you take."],
		},
		{
			type = "dropdown", key = "playerPlacement", label = L["Your numbers"],
			help = L["In their own field above your character, or on your KstyleUI player frame."],
			options = PLACEMENT_OPTIONS,
		},
		{
			type = "slider", key = "fieldDistance", label = L["Travel above you"],
			help = L["How far your numbers move in their field above your character, up to the field's height."],
			min = DISTANCE_MIN, max = DISTANCE_MAX, step = DISTANCE_STEP, showWhen = function() return not Medallions() end,
		},
		{
			type = "slider", key = "fieldDistanceMedallions", label = L["Travel above you"],
			help = L["How far your numbers move in their field above your character, up to the field's height."],
			min = DISTANCE_MIN, max = DISTANCE_MAX, step = DISTANCE_STEP, showWhen = Medallions,
		},
		{ type = "toggle", key = "units.target", label = L["Target frame"], help = L["Shows numbers on your KstyleUI target frame."] },
		{
			type = "toggle", key = "units.targettarget", label = L["Target of target"],
			help = L["Shows numbers on your KstyleUI target-of-target frame."],
		},
		{ type = "toggle", key = "units.focus", label = L["Focus frame"], help = L["Shows numbers on your KstyleUI focus frame."] },
		{
			type = "toggle", key = "units.focustarget", label = L["Focus target"],
			help = L["Shows numbers on your KstyleUI focus-target frame."],
		},
		{ type = "toggle", key = "units.pet", label = L["Pet frame"], help = L["Shows numbers on your KstyleUI pet frame."] },
		{ type = "toggle", key = "units.boss", label = L["Boss frames"], help = L["Shows numbers on KstyleUI boss frames."] },
		{ type = "toggle", key = "units.party", label = L["Party frames"], help = L["Shows numbers on KstyleUI party frames."] },
		{ type = "toggle", key = "units.raid", label = L["Raid frames"], help = L["Shows numbers on KstyleUI raid frames."] },
		{
			type = "toggle", key = "units.nameplate", label = L["Nameplates"],
			help = L["Every hit a nameplate's unit takes, from any player. Needs KstyleUI's Nameplates."],
		},
		{
			type = "dropdown", key = "framePoint", label = L["Start point"],
			help = L["Numbers on frames start at the frame's centre, or just above it."],
			options = POINT_OPTIONS,
		},
		{
			type = "slider", key = "distance", label = L["Travel on frames"],
			help = L["How far numbers move on unit, group and nameplate frames."],
			min = DISTANCE_MIN, max = DISTANCE_MAX, step = DISTANCE_STEP,
		},
		{
			type = "slider", key = "groupSize", label = L["Size on group frames"],
			help = L["The text size of numbers on party and raid frames."],
			min = SIZE_MIN, max = SIZE_MAX, step = SIZE_STEP,
		},
	}
	Settings.schema = ByStyle(Settings.schema)
	Settings.schema.preview = ns.Preview.Build
	Settings.schema[#Settings.schema + 1] = { type = "header", label = L["Combat messages"] }
	Settings.schema[#Settings.schema + 1] = { type = "toggle", key = "combat", label = L["Show combat enter and leave"], help = L["Show a short message when you enter or leave combat."] }
	Settings.schema[#Settings.schema + 1] = { type = "color", key = "combatColor", label = L["Combat message colour"], help = L["The colour of enter and leave combat messages."], showWhen = function(settings) return settings.combat == true end }
	return Settings.schema
end

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

local function Choice(v, allowed, default)
	if not IsSecret(v) and type(v) == "string" and allowed[v] then
		return v
	end
	return default
end

local function Number(v, low, high, default, whole)
	if IsSecret(v) or type(v) ~= "number" or v ~= v or v < low or v > high then
		return default
	end
	if whole and v ~= math.floor(v) then
		return default
	end
	return v
end

local function Bool(v, default)
	if type(v) == "boolean" then
		return v
	end
	return default
end

local function FontPath(v, default)
	if not K.Theme.FollowsKit(v) and K.Theme.IsFontPath(v) then
		return v
	end
	return default
end

local function Unit(v)
	return not IsSecret(v) and type(v) == "number" and v >= 0 and v <= 1
end

local function Color(v, default)
	if type(v) == "table" and Unit(v.r) and Unit(v.g) and Unit(v.b) then
		return v.r, v.g, v.b
	end
	return default.r, default.g, default.b
end

local function Formatter(format)
	local short, full = AbbreviateNumbers, BreakUpLargeNumbers
	short = type(short) == "function" and short or nil
	full = type(full) == "function" and full or nil
	if format == "full" then
		return full or short
	end
	return short or full
end

local function Styled(key, medallions)
	return medallions and key .. "Medallions" or key
end

function Settings.Values()
	local Store = K.Store
	if Store.IsLoaded() then
		return Store.Module(MODULE)
	end
	return defaults
end

function Settings.Snapshot(values, cfg)
	cfg = cfg or {}
	values = type(values) == "table" and values or defaults
	local d = defaults
	local medallions = Medallions()
	cfg.blizzardSelf = Choice(values.blizzardSelf, BLIZZARD, d.blizzardSelf)
	cfg.blizzardTargets = Choice(values.blizzardTargets, BLIZZARD, d.blizzardTargets)
	cfg.worldFont = Bool(values.worldFont, d.worldFont)
	cfg.worldFace = FontPath(values.worldFace, (Tokens.Font("world")))
	cfg.style = Choice(values.style, STYLES, d.style)
	cfg.direction = Choice(values.direction, { up = true, down = true }, d.direction)
	cfg.combat = Bool(values.combat, d.combat)
	cfg.combatR, cfg.combatG, cfg.combatB = Color(values.combatColor, d.combatColor)
	cfg.damage = Bool(values.damage, d.damage)
	cfg.heals = Bool(values.heals, d.heals)
	cfg.misses = Bool(values.misses, d.misses)
	cfg.power = Bool(values.power, d.power)
	cfg.powerR, cfg.powerG, cfg.powerB = Color(values.powerColor, d.powerColor)
	cfg.neutral = cfg.damage or cfg.heals
	cfg.format = Choice(values.format, FORMATS, d.format)
	cfg.formatter = Formatter(cfg.format)
	local duration, perFrame = Styled("duration", medallions), Styled("maxPerFrame", medallions)
	cfg.duration = Number(values[duration], DURATION_MIN, DURATION_MAX, d[duration])
	cfg.maxPerFrame = Number(values[perFrame], PER_FRAME_MIN, PER_FRAME_MAX, d[perFrame], true)
	cfg.fontPath = FontPath(values.font, medallions and Tokens.FontPath("BarlowBold") or (Tokens.Font("number")))
	local size = Styled("size", medallions)
	cfg.size = Number(values[size], SIZE_MIN, SIZE_MAX, d[size])
	cfg.fadeTime = medallions and MEDALLIONS_FADE or nil
	local travel = medallions and "fieldDistanceMedallions" or "fieldDistance"
	cfg.rise = Number(values[travel], DISTANCE_MIN, DISTANCE_MAX, d[travel])
	local outline = Choice(values.outline, OUTLINES, d.outline)
	cfg.flags = OUTLINE_FLAGS[outline]
	cfg.shadow = outline == "NONE"
	local shadow = Choice(values.shadow, { style = true, show = true, hide = true }, d.shadow)
	if shadow ~= "style" then cfg.shadow = shadow == "show" end
	cfg.colorMode = Choice(values.colorMode, COLOR_MODES, d.colorMode)
	local damage = Styled("damageColor", medallions)
	cfg.damageR, cfg.damageG, cfg.damageB = Color(values[damage], d[damage])
	cfg.healR, cfg.healG, cfg.healB = Color(values.healColor, d.healColor)
	cfg.missR, cfg.missG, cfg.missB = Color(values.missColor, d.missColor)
	local critScale, critTint = Styled("critScale", medallions), Styled("critTint", medallions)
	cfg.critScale = Number(values[critScale], CRIT_MIN, CRIT_MAX, d[critScale])
	cfg.critColor = Bool(values.critColor, d.critColor)
	cfg.critR, cfg.critG, cfg.critB = Color(values[critTint], d[critTint])
	cfg.playerPlacement = Choice(values.playerPlacement, PLACEMENTS, d.playerPlacement)
	local clear = medallions and "clearLanes" or "clearLanesFrames"
	cfg.clearLanes = Bool(values[clear], d[clear])
	cfg.calmNumbers = Bool(values.calmNumbers, d.calmNumbers)
	cfg.framePoint = Choice(values.framePoint, POINTS, d.framePoint)
	cfg.distance = Number(values.distance, DISTANCE_MIN, DISTANCE_MAX, d.distance)
	cfg.groupSize = Number(values.groupSize, SIZE_MIN, SIZE_MAX, d.groupSize)
	local units = cfg.units or {}
	cfg.units = units
	local saved = type(values.units) == "table" and values.units or d.units
	for _, key in ipairs(UNIT_KEYS) do
		units[key] = Bool(saved[key], d.units[key])
	end
	return cfg
end
