-- Layouts.lua: the element keys modules register with Layout, the Lumen DPS, Tank and Healer layouts and the Birg layout (its own places under Medallions) the first-run setup writes: positions, footprints, the bars and meters each switches on, the story slot on the right rail under the map, which stays free yet still sets how large the automatic size may grow, with the quest card in the column beside it, the guide card (RestedXP or Zygor) in the top left corner above the party frames, a place it shares with the raid frames, each layout class's own places, and QoL's target distance just above the target frame under Medallions, linked to it, over the target's disc on Birg's thin line by a point link to the frame's right end.
local _, ns = ...

local Setup = ns.Setup or {}
ns.Setup = Setup

local Layouts = {}
Setup.Layouts = Layouts

local L = ns.L

local BUTTON, SMALL_BUTTON, PITCH = 38, 30, 3
local CENTRE_BUTTON, CENTRE_GAP, COLUMN = 36.7, 4.6, 491
local RAIL_BUTTON, RAIL_PITCH = CENTRE_BUTTON, CENTRE_GAP
local MOCK_PX = 1 / ns.Scale.DEFAULT_USER_SCALE
local TRAY_BUTTON, TRAY_GAP, TRAY_PAD, TRAY_BOTTOM = 38 * MOCK_PX, 3 * MOCK_PX, 9 * MOCK_PX, 40 * MOCK_PX + 4
local TRAY_WIDTH = 12 * TRAY_BUTTON + 11 * TRAY_GAP + 2 * TRAY_PAD
local TRAY_BAR1_Y = TRAY_BOTTOM + TRAY_PAD
local TRAY_BAR2_Y = TRAY_BAR1_Y + TRAY_BUTTON + TRAY_GAP
local TRAY_TOP = TRAY_BAR2_Y + TRAY_BUTTON + TRAY_PAD
local TRAY_STRIP_GAP = 9 * MOCK_PX
local XP_H = 7 * MOCK_PX
local LIFT = math.ceil(TRAY_TOP - 132)
local PLAYER_CAST_Y = 385.5 + LIFT
local COMBAT_TEXT_H = 180
local GRIDS = {
	["actionbars.bar1"] = { buttons = 12, rows = 1, size = TRAY_BUTTON, spacing = TRAY_GAP },
	["actionbars.bar2"] = { buttons = 12, rows = 1, size = TRAY_BUTTON, spacing = TRAY_GAP },
	["actionbars.bar3"] = { buttons = 12, rows = 1, size = BUTTON },
	["actionbars.bar4"] = { buttons = 12, rows = 12, size = RAIL_BUTTON, spacing = RAIL_PITCH, growth = "RIGHTUP" },
	["actionbars.bar5"] = { buttons = 12, rows = 12, size = RAIL_BUTTON, spacing = RAIL_PITCH, growth = "RIGHTUP" },
	["actionbars.bar6"] = { buttons = 12, rows = 12, size = RAIL_BUTTON, spacing = RAIL_PITCH, growth = "RIGHTUP" },
	["actionbars.pet"] = { buttons = 10, rows = 3, size = SMALL_BUTTON },
	["actionbars.stance"] = { buttons = 10, rows = 3, size = SMALL_BUTTON, growth = "RIGHTUP" },
}

local function GridSize(key)
	local grid = GRIDS[key]
	local columns = math.ceil(grid.buttons / grid.rows)
	local gap = grid.spacing or PITCH
	return columns * grid.size + (columns - 1) * gap, grid.rows * grid.size + (grid.rows - 1) * gap
end

local function Row(icons)
	return icons * BUTTON + (icons - 1) * PITCH
end
local ESSENTIAL, UTILITY, TRACKED = Row(6), Row(4), Row(6)

local EDGE = ns.Tokens.Size("screenMargin")
local RAIL_EDGE = EDGE + 1.4
local MAP, MAP_HEADING, MAP_CAPTION, MAP_FRAME = 208, 22, 14, 3
local AURA_ICON, AURA_GAP, AURA_COLUMNS, AURA_TIMER, AURA_ROW_GAP, AURA_MAP_GAP = 27.6, 3.5, 10, 14, 12, 11.9
local AURA_W, AURA_H = AURA_COLUMNS * AURA_ICON + (AURA_COLUMNS - 1) * AURA_GAP, AURA_ICON + AURA_TIMER
local STORY_W = 278
local DAMAGE_W, DAMAGE_H = 250, 158
local THREAT_W, THREAT_H = DAMAGE_W, 112
local READOUT_H, READOUT_GAP, RAIL_BARS_GAP = 12, 6, 10

local PARTY = { width = 259, height = 5 * 39 + 4 * 13, healer = 5 * 43 + 4 * 13, top = 465, scale = 1.25 }
local RAID_CARD = { units = 5, groups = 5, across = 4, width = 116, healer = 20, tall = 44, preset = 128, spacing = 9, groupSpacing = 13, pad = 20, gap = 8, tie = 1e-6 }

local FEED_LINES, FEED_PAD = 4, ns.Tokens.Size("radius") + ns.Tokens.Size("gapSmall")
local FEED_ROW, FEED_GAP = ns.Tokens.Size("lootTile"), ns.Tokens.Size("gapSmall")

local ELEMENTS = {
	{ key = "unitframes.player", module = "UnitFrames", label = L["Player frame"], short = L["Player"], width = COLUMN, height = 77.5, reserve = { 586.5, 77.5, -47.75 } },
	{ key = "unitframes.target", module = "UnitFrames", label = L["Target frame"], short = L["Target"], width = COLUMN, height = 102.5, reserve = { 737.4, 102.5, 123.2 } },
	{ key = "unitframes.targettarget", module = "UnitFrames", label = L["Target of target"], width = 120, height = 22 },
	{ key = "unitframes.focus", module = "UnitFrames", label = L["Focus frame"], short = L["Focus"], width = 200, height = 90, reserve = { 200, 112 } },
	{ key = "unitframes.focustarget", module = "UnitFrames", label = L["Focus target"], width = 120, height = 22 },
	{ key = "unitframes.pet", module = "UnitFrames", label = L["Pet frame"], width = 120, height = 22 },
	{ key = "unitframes.boss", module = "UnitFrames", label = L["Boss frames"], short = L["Boss"], width = 222, height = 334, reserve = { 318, 334 } },
	{ key = "unitframes.castbar.player", module = "UnitFrames", label = L["Player cast bar"], width = 347, height = 30 },
	{ key = "unitframes.castbar.target", module = "UnitFrames", label = L["Target cast bar"], width = 220, height = 32 },
	{ key = "unitframes.resource", module = "UnitFrames", label = L["Class resource"], width = 120, height = 14 },
	{ key = "groupframes.party", module = "GroupFrames", label = L["Party frames"], short = L["Party"], width = PARTY.width, height = PARTY.height },
	{ key = "groupframes.raid", module = "GroupFrames", label = L["Raid frames"], short = L["Raid"], width = 543, height = 401 },
	{ key = "actionbars.bar1", module = "ActionBars", label = L["Action bar 1"], short = L["Bar 1"], grid = true },
	{ key = "actionbars.bar2", module = "ActionBars", label = L["Action bar 2"], short = L["Bar 2"], grid = true },
	{ key = "actionbars.bar3", module = "ActionBars", label = L["Action bar 3"], grid = true },
	{ key = "actionbars.bar4", module = "ActionBars", label = L["Action bar 4"], grid = true },
	{ key = "actionbars.bar5", module = "ActionBars", label = L["Action bar 5"], grid = true },
	{ key = "actionbars.bar6", module = "ActionBars", label = L["Action bar 6"], grid = true },
	{ key = "actionbars.pet", module = "ActionBars", label = L["Pet bar"], grid = true },
	{ key = "actionbars.stance", module = "ActionBars", label = L["Stance bar"], grid = true },
	{ key = "consumables.bar", module = "ActionBars", label = L["Consumables bar"], width = 243, height = 79 },
	{ key = "actionbars.possess", module = "ActionBars", label = L["Possess"], width = 64, height = 30 },
	{ key = "cooldowns.essential", module = "Cooldowns", label = L["Essential cooldowns"], short = L["Cooldowns"], width = 6 * CENTRE_BUTTON + 5 * CENTRE_GAP, height = CENTRE_BUTTON },
	{ key = "cooldowns.utility", module = "Cooldowns", label = L["Utility cooldowns"], width = UTILITY, height = BUTTON },
	{ key = "cooldowns.buffs", module = "Cooldowns", label = L["Tracked buff icons"], width = 182.6, height = 41.6 },
	{ key = "cooldowns.bars", module = "Cooldowns", label = L["Tracked buff bars"], width = TRACKED, height = 2 * ns.Tokens.Size("barHeight") + PITCH },
	{ key = "auras.buffs", module = "Auras", label = L["Buffs"], short = L["Auras"], width = AURA_W, height = AURA_H },
	{ key = "auras.debuffs", module = "Auras", label = L["Debuffs"], width = AURA_W, height = AURA_H },
	{ key = "auras.extraBuffs", module = "Auras", label = L["Extra buff row"], width = 6 * 36 + 5 * AURA_GAP, height = 36 + AURA_TIMER },
	{ key = "auras.extraDebuffs", module = "Auras", label = L["Extra debuff row"], width = 6 * 36 + 5 * AURA_GAP, height = 36 + AURA_TIMER },
	{ key = "minimap.main", module = "Minimap", label = L["Minimap"], short = L["Map"], width = MAP, height = MAP, reserve = { MAP, MAP + MAP_CAPTION } },
	{ key = "chat.main", module = "Chat", label = L["Chat"], short = L["Chat"], width = 442, height = 186 },
	{ key = "qol.lootfeed", module = "QoL", label = L["Loot feed"], short = L["Loot"], width = ns.Tokens.Size("railWidth"), height = FEED_LINES * FEED_ROW + (FEED_LINES - 1) * FEED_GAP + 2 * FEED_PAD },
	{ key = "databars.xp", module = "DataBars", label = L["Experience bar"], width = COLUMN, height = XP_H, insets = { 0, 0, 24, 0 } },
	{ key = "databars.rep", module = "DataBars", label = L["Reputation bar"], width = 162, height = 5, insets = { 0, 0, 24, 0 } },
	{ key = "databars.honor", module = "DataBars", label = L["Honour bar"], width = 162, height = 5, insets = { 0, 0, 24, 0 } },
	{ key = "databars.strip", module = "DataBars", label = L["Data strip"], short = L["Readout"], width = STORY_W, height = READOUT_H },
	{ key = "databars.strip2", module = "DataBars", label = L["Second data bar"], width = STORY_W, height = READOUT_H },
	{ key = "databars.micro", module = "DataBars", label = L["Micro menu"], width = 318, height = 44 },
	{ key = "databars.bags", module = "DataBars", label = L["Bag bar"], width = 212, height = 32 },
	{ key = "meters.damage", module = "Meters", label = L["Damage meter"], short = L["Damage"], width = DAMAGE_W, height = DAMAGE_H },
	{ key = "meters.threat", module = "Meters", label = L["Threat meter"], short = L["Threat"], width = THREAT_W, height = THREAT_H },
	{ key = "meters.swing", module = "Meters", label = L["Swing timer"], width = 260, height = 8 },
	{ key = "combattext.player", module = "CombatText", label = L["Your combat text"], short = L["Combat text"], width = 160, height = COMBAT_TEXT_H - LIFT + 4 },
	{ key = "tooltips.anchor", module = "Tooltips", label = L["Tooltip anchor"], width = 180, height = 24 },
}

for _, element in ipairs(ELEMENTS) do
	if element.module == "UnitFrames" then element.insets = { 2, 2, 2, 2 } end
	if element.grid then
		element.width, element.height = GridSize(element.key)
		element.grid = nil
	end
end

local HEIGHT = 1080 / ns.Scale.DEFAULT_USER_SCALE
local MARGIN, RAIL, GAP, TIGHT = ns.Tokens.Size("screenMargin"), 318, 16, 4
local NEAR = ns.Tokens.Size("gapLarge")
local ENDS = TRAY_WIDTH / 2 + NEAR + GridSize("actionbars.pet") / 2
local STRIP_ENDS = (12 * BUTTON + 11 * PITCH) / 2 + NEAR + (5 * SMALL_BUTTON + 4 * PITCH) / 2
local BAR = BUTTON + PITCH
local BAR1_Y = 68 + LIFT
local SPARE_TOP = BAR1_Y + 3 * BAR - PITCH
local VITALS_Y = SPARE_TOP + 12
local VITALS_TOP = VITALS_Y + 80
local RESOURCE_Y = VITALS_TOP + 6
local COOLDOWN_Y = RESOURCE_Y + 14 + 8
local TRACKED_Y = COOLDOWN_Y + BUTTON + 8
local HANDS_TOP = TRACKED_Y + 43
local CLUSTER_TOP = HANDS_TOP + 7 + 136
local UTILITY_X = ESSENTIAL / 2 + GAP + UTILITY / 2
local SIDE = 490 / 2 + NEAR
local FOCUS_X = -(SIDE + 200 / 2)
local TOT_X = SIDE + 120 / 2
local SIGIL_CLEAR = GAP
local STACK = CLUSTER_TOP + SIGIL_CLEAR
local CAST_HALF = 272 / 2
local HEALER_X, HEALER_Y = -(CAST_HALF + GAP + RAIL / 2), CLUSTER_TOP + GAP
local TEXT_TOP = CLUSTER_TOP - LIFT + GAP + COMBAT_TEXT_H + 4
local BOSS_X = -(EDGE + 2 * STORY_W + 2 * GAP)
local function ElementSize(key)
	for _, element in ipairs(ELEMENTS) do
		if element.key == key then
			return element.width, element.height
		end
	end
end
local _, CHAT_H = ElementSize("chat.main")
local AURAS_X = EDGE + MAP_FRAME + MAP + AURA_MAP_GAP
local DEBUFFS_Y = RAIL_EDGE + AURA_H + AURA_ROW_GAP
local STORY_TOP = math.max(EDGE + MAP_HEADING + MAP + MAP_CAPTION, DEBUFFS_Y + AURA_H) + GAP + 10
local READOUT_Y = EDGE + DAMAGE_H + READOUT_GAP
local RAIL_BARS_Y = READOUT_Y + READOUT_H + RAIL_BARS_GAP
local RAIL_COLUMN = RAIL_BUTTON + RAIL_PITCH
local _, RAIL_BARS_H = GridSize("actionbars.bar4")
local STORY_BOTTOM = RAIL_BARS_Y + RAIL_BARS_H + NEAR + 1
local STORY_FLOOR = 72
local STORY_KEYS = { guide = "skins.guide", quests = "skins.quests" }
local SPARE_X = RAIL_EDGE + 3 * RAIL_COLUMN - RAIL_PITCH + GAP
local _, MICRO_H = ElementSize("databars.micro")
local _, BAGS_H = ElementSize("databars.bags")
local TIP_Y = RAIL_BARS_Y + MICRO_H + BAGS_H + GAP

local DPS = {
	["groupframes.party"] = { anchor = "LEFT", x = MARGIN, y = HEIGHT / 2 - PARTY.top - PARTY.height / 2 },
	["groupframes.raid"] = { anchor = "TOPLEFT", x = MARGIN, y = -MARGIN },
	["chat.main"] = { anchor = "BOTTOMLEFT", x = MARGIN, y = MARGIN },
	["qol.lootfeed"] = { anchor = "BOTTOMLEFT", x = MARGIN, y = MARGIN + CHAT_H + GAP },
	["minimap.main"] = { anchor = "TOPRIGHT", x = -(EDGE + MAP_FRAME + 4), y = -(EDGE + 10 + MAP_HEADING) },
	["auras.buffs"] = { anchor = "TOPRIGHT", x = -AURAS_X, y = -RAIL_EDGE },
	["auras.debuffs"] = { anchor = "TOPRIGHT", x = -AURAS_X, y = -DEBUFFS_Y },
	["auras.extraBuffs"] = { anchor = "TOPRIGHT", x = -AURAS_X, y = -(DEBUFFS_Y + AURA_H + AURA_ROW_GAP) },
	["auras.extraDebuffs"] = { anchor = "TOPRIGHT", x = -AURAS_X, y = -(DEBUFFS_Y + AURA_H + 36 + AURA_TIMER + 2 * AURA_ROW_GAP) },
	["meters.damage"] = { anchor = "BOTTOMRIGHT", x = -EDGE, y = EDGE },
	["meters.threat"] = { anchor = "BOTTOMRIGHT", x = -263, y = 217.5 + LIFT + 102.5 + GAP },
	["databars.strip"] = { anchor = "BOTTOMRIGHT", x = -EDGE, y = READOUT_Y },
	["databars.strip2"] = { anchor = "BOTTOMRIGHT", x = -SPARE_X, y = TIP_Y + select(2, ElementSize("tooltips.anchor")) + GAP },
	["databars.micro"] = { anchor = "BOTTOMRIGHT", x = -SPARE_X, y = RAIL_BARS_Y },
	["databars.bags"] = { anchor = "BOTTOMRIGHT", x = -SPARE_X, y = RAIL_BARS_Y + MICRO_H },
	["databars.xp"] = { anchor = "BOTTOM", x = 0, y = TRAY_BOTTOM - TRAY_STRIP_GAP - XP_H + 9 },
	["databars.rep"] = { anchor = "BOTTOM", x = -STRIP_ENDS, y = TRAY_BOTTOM - TRAY_STRIP_GAP - 1 },
	["databars.honor"] = { anchor = "BOTTOM", x = STRIP_ENDS, y = TRAY_BOTTOM - TRAY_STRIP_GAP - 1 },
	["actionbars.bar1"] = { anchor = "BOTTOM", x = 0, y = TRAY_BAR1_Y },
	["actionbars.bar2"] = { anchor = "BOTTOM", x = 0, y = TRAY_BAR2_Y },
	["actionbars.bar3"] = { anchor = "BOTTOM", x = -460, y = 640 },
	["actionbars.pet"] = { anchor = "BOTTOM", x = -ENDS, y = TRAY_BOTTOM },
	["actionbars.stance"] = { anchor = "BOTTOM", x = ENDS, y = TRAY_BOTTOM },
	["actionbars.possess"] = { anchor = "TOPLEFT", x = MARGIN + 623 + GAP, y = -MARGIN },
	["consumables.bar"] = { anchor = "BOTTOM", x = -506.5, y = 219 },
	["unitframes.player"] = { anchor = "BOTTOM", x = 0, y = 138 + LIFT },
	["unitframes.pet"] = { anchor = "BOTTOM", x = -317, y = VITALS_TOP - 22 },
	["unitframes.resource"] = { anchor = "BOTTOM", x = 0, y = 421 + LIFT },
	["cooldowns.essential"] = { anchor = "BOTTOM", x = 0, y = 335.3 + LIFT },
	["cooldowns.utility"] = { anchor = "BOTTOM", x = UTILITY_X, y = 335.3 + LIFT },
	["cooldowns.buffs"] = { anchor = "BOTTOM", x = -((6 * CENTRE_BUTTON + 5 * CENTRE_GAP) / 2 + GAP + 182.6 / 2), y = 335.3 + LIFT },
	["cooldowns.bars"] = { anchor = "BOTTOM", x = -(347 / 2 + GAP + 6 * 28.5 + 5 * 3 + GAP + TRACKED / 2), y = 340 + LIFT },
	["meters.swing"] = { anchor = "BOTTOM", x = 0, y = 421 + 14 + 8 + LIFT },
	["unitframes.target"] = { anchor = "BOTTOM", x = 0, y = 217.5 + LIFT },
	["unitframes.focus"] = { anchor = "BOTTOM", x = FOCUS_X, y = CLUSTER_TOP - 112 },
	["unitframes.focustarget"] = { anchor = "BOTTOM", x = FOCUS_X - (200 - 120) / 2, y = CLUSTER_TOP - 112 - TIGHT - 22 },
	["unitframes.targettarget"] = { anchor = "BOTTOM", x = TOT_X, y = CLUSTER_TOP - 22 },
	["unitframes.castbar.player"] = { anchor = "BOTTOM", x = 0, y = PLAYER_CAST_Y },
	["unitframes.castbar.target"] = { anchor = "BOTTOM", x = 0, y = STACK + 38 + 8 + 30 - TIGHT },
	["unitframes.boss"] = { anchor = "BOTTOMRIGHT", x = BOSS_X, y = TEXT_TOP + GAP },
	["combattext.player"] = { anchor = "BOTTOM", x = SIDE - 80 - GAP, y = 421 + 14 + 8 + LIFT + 8 + GAP },
	["actionbars.bar4"] = { anchor = "BOTTOMRIGHT", x = -RAIL_EDGE, y = RAIL_BARS_Y },
	["actionbars.bar5"] = { anchor = "BOTTOMRIGHT", x = -(RAIL_EDGE + RAIL_COLUMN), y = RAIL_BARS_Y },
	["actionbars.bar6"] = { anchor = "BOTTOMRIGHT", x = -(RAIL_EDGE + 2 * RAIL_COLUMN), y = RAIL_BARS_Y },
	["tooltips.anchor"] = { anchor = "BOTTOMRIGHT", x = -SPARE_X, y = TIP_Y },
}

local CHANGES = {
	DPS = {},
	Tank = {},
	Healer = {},
	Birg = {},
}

local SIZES = {
	DPS = {
		["meters.damage"] = { DAMAGE_W, DAMAGE_H },
		["meters.threat"] = { THREAT_W, THREAT_H },
	},
	Tank = {
		["meters.damage"] = { DAMAGE_W, DAMAGE_H },
		["meters.threat"] = { THREAT_W, THREAT_H },
	},
	Healer = {
		["groupframes.party"] = { PARTY.width, PARTY.healer },
		["groupframes.raid"] = { 623, 401 },
		["meters.damage"] = { DAMAGE_W, DAMAGE_H },
		["meters.threat"] = { THREAT_W, THREAT_H },
		["chat.main"] = { RAIL, 186 },
	},
	Birg = {
		["meters.damage"] = { DAMAGE_W, DAMAGE_H },
		["meters.threat"] = { THREAT_W, THREAT_H },
	},
}
local APPLIED = { ["meters.damage"] = true, ["meters.threat"] = true, ["chat.main"] = true }

local DOCKS = {
	["databars.micro"] = "databars.strip",
	["databars.bags"] = "databars.strip",
}

local SWITCHES = {
	{ key = "actionbars.bar1", module = "ActionBars", setting = "bar1.enabled" },
	{ key = "actionbars.bar2", module = "ActionBars", setting = "bar2.enabled" },
	{ key = "actionbars.bar3", module = "ActionBars", setting = "bar3.enabled" },
	{ key = "actionbars.bar4", module = "ActionBars", setting = "bar4.enabled" },
	{ key = "actionbars.bar5", module = "ActionBars", setting = "bar5.enabled" },
	{ key = "actionbars.bar6", module = "ActionBars", setting = "bar6.enabled" },
	{ key = "actionbars.pet", module = "ActionBars", setting = "pet.enabled" },
	{ key = "actionbars.stance", module = "ActionBars", setting = "stance.enabled" },
	{ key = "consumables.bar", module = "ActionBars", setting = "consumables.enabled" },
	{ key = "meters.threat", module = "Meters", setting = "threat.shown" },
	{ key = "auras.extraBuffs", module = "Auras", setting = "extraBuffs.enabled" },
	{ key = "auras.extraDebuffs", module = "Auras", setting = "extraDebuffs.enabled" },
	{ key = "databars.strip2", module = "DataBars", setting = "strip.second" },
}

local BARS_OFF = {
	"actionbars.bar3", "actionbars.bar6",
	"unitframes.castbar.target", "auras.extraBuffs", "auras.extraDebuffs", "databars.strip2",
}
local OFF = {
	DPS = { "meters.threat" },
	Tank = {},
	Healer = { "meters.threat" },
	Birg = { "meters.threat", "actionbars.bar4", "actionbars.bar5" },
}

local SHARED_SETTINGS = {
	{ module = "ActionBars", key = "bar1.showEmpty", value = true },
	{ module = "ActionBars", key = "bar2.showEmpty", value = true },
	{ module = "ActionBars", key = "bar3.showEmpty", value = false },
	{ module = "ActionBars", key = "bar4.showEmpty", value = false },
	{ module = "ActionBars", key = "bar5.showEmpty", value = false },
	{ module = "ActionBars", key = "bar6.showEmpty", value = false },
	{ module = "DataBars", key = "strip.menus", value = true },
	{ module = "GroupFrames", key = "raid.groupsPerRow", value = RAID_CARD.across },
}
local GRID_ORDER = { "bar1", "bar2", "bar3", "bar4", "bar5", "bar6", "pet", "stance" }
for i = #GRID_ORDER, 1, -1 do
	local bar = GRID_ORDER[i]
	local grid = GRIDS["actionbars." .. bar]
	if grid.growth then
		table.insert(SHARED_SETTINGS, 1, { module = "ActionBars", key = bar .. ".growth", value = grid.growth })
	end
	local side = bar == "pet" or bar == "stance"
	table.insert(SHARED_SETTINGS, 1, { module = "ActionBars", key = bar .. ".perRow", value = side and 0 or math.ceil(grid.buttons / grid.rows) })
	table.insert(SHARED_SETTINGS, 1, { module = "ActionBars", key = bar .. ".rows", value = side and 0 or grid.rows })
end

local BOSS_LEFT = {
	{ module = "UnitFrames", key = "boss.auraPosition", value = "LEFT" },
	{ module = "UnitFrames", key = "boss.auraGrowth", value = "LEFT_DOWN" },
	{ module = "UnitFrames", key = "boss.growth", value = "UP" },
}
local EXTRA = {
	DPS = BOSS_LEFT,
	Tank = BOSS_LEFT,
	Healer = {
		{ module = "GroupFrames", key = "party.auraDispelCount", value = 2 },
		{ module = "GroupFrames", key = "raid.auraDispelCount", value = 2 },
		{ module = "UnitFrames", key = "boss.auraPosition", value = "LEFT" },
		{ module = "UnitFrames", key = "boss.auraGrowth", value = "LEFT_DOWN" },
		{ module = "UnitFrames", key = "boss.growth", value = "UP" },
	},
	Birg = BOSS_LEFT,
}
local ROWS = {
	DPS = { party = 39, raid = 36 },
	Tank = { party = 39, raid = 36 },
	Healer = { party = 43, raid = 36 },
	Birg = { party = 39, raid = 36 },
}


local NAMES = { "DPS", "Tank", "Healer", "Birg" }
local LABELS = { DPS = L["DPS"], Tank = L["Tank"], Healer = L["Healer"], Birg = L["Birg"] }
local NOTES = {
	DPS = L["Party and chat on the left rail; the map, buffs, quests and damage meter on the right; your target, its target and your focus sit right over your hands."],
	Tank = L["The DPS layout with the threat meter on the right, under the quest card, where it reads who holds aggro without covering the enemies' nameplates."],
	Healer = L["The DPS layout with taller party rows and raid rows wide enough for three of your heals, dispellable debuffs first."],
	Birg = L["One line across the middle: you, a power orb and your target. Bars hide until pointed at; cooldowns wait in a tray below."],
}

local OFFSETS = {
	TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 },
	LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}

local byKey = {}
for _, element in ipairs(ELEMENTS) do
	byKey[element.key] = element
end

local function copy(position)
	return { anchor = position.anchor, x = position.x, y = position.y }
end

local layouts, shown, settings, slots = {}, {}, {}, {}
for _, name in ipairs(NAMES) do
	local layout = {}
	for key, position in pairs(DPS) do
		layout[key] = copy(CHANGES[name][key] or position)
	end
	layouts[name] = layout
	local off = {}
	for _, key in ipairs(BARS_OFF) do
		off[key] = true
	end
	for _, key in ipairs(OFF[name]) do
		off[key] = true
	end
	shown[name] = off
	local list = {}
	for _, switch in ipairs(SWITCHES) do
		list[#list + 1] = { module = switch.module, key = switch.setting, value = not off[switch.key] }
	end
	for _, entry in ipairs(SHARED_SETTINGS) do
		list[#list + 1] = { module = entry.module, key = entry.key, value = entry.value }
	end
	list[#list + 1] = { module = "GroupFrames", key = "party.height", value = ROWS[name].party }
	list[#list + 1] = { module = "GroupFrames", key = "raid.height", value = ROWS[name].raid }
	for _, entry in ipairs(EXTRA[name]) do
		list[#list + 1] = { module = entry.module, key = entry.key, value = entry.value }
	end
	settings[name] = list
	slots[name] = {
		key = "story",
		anchor = "TOPRIGHT", x = -EDGE, y = -STORY_TOP,
		width = STORY_W, height = HEIGHT - STORY_TOP - STORY_BOTTOM,
		label = L["Story rail"],
		hint = L["Apply places the quest tracker beside this space through Edit Mode."],
	}
end

local STYLES = { medallions = {} }

local OWN, OWN_KIT, Owned, Own = {}, {}
do
	local BIRG = { axis = 410, edge = EDGE, flank = 164, disc = 70, mini = 45, medal = 32 }
	local OWN_SIZES = {
		line = { 224, 36 }, small = { 102, 12 }, map = 218, meter = 128, cast = { 376, 42 }, castY = 240, bars = 150, third = 106, tray = 42, clear = 4,
		unsplit = 494, unsplitText = 580, zone = 24, caption = 22, gap = 2, lane = 250, quests = 34, guide = 748,
	}
	OWN.Birg = {
		style = "medallions", metrics = BIRG, places = {}, slabs = {}, target = 15 / 16, medals = {},
		accent = { "unitframes.player", "unitframes.target", "actionbars.crest", "cooldowns.utility", "auras.buffs" },
		slot = {
			key = "story", anchor = "TOPLEFT", x = EDGE, y = -OWN_SIZES.quests, width = STORY_W,
			label = L["Story rail"], hint = L["Apply places the quest tracker in this space through Edit Mode."],
		},
	}
	local OWN_UNITS = { ["unitframes.player"] = true, ["unitframes.target"] = true, ["unitframes.pet"] = true, ["unitframes.targettarget"] = true }

	function Owned(name, style)
		local own = OWN[name]
		if not own then return nil end
		return (style or ns.HudStyle.Current()) == own.style and own or nil
	end

	local function Lined(key)
		local section = ns.Store.IsLoaded() and ns.Store.Profile().UnitFrames
		if type(section) ~= "table" or section.lineFrames ~= true then return false end
		local unit = section[key:match("^unitframes%.(.+)$")]
		return not (type(unit) == "table" and unit.style == "plate")
	end

	function OWN_KIT.Square()
		local section = ns.Store.IsLoaded() and ns.Store.Profile().Minimap
		if type(section) ~= "table" or section.enabled ~= true then return nil end
		local frame = section.frame
		if issecretvalue and issecretvalue(frame) or frame ~= "square" then return nil end
		return section
	end

	local function Outside(section, name)
		local cfg = section[name]
		if type(cfg) ~= "table" then return true end
		return cfg.shown ~= false and (cfg.position == nil or cfg.position == "")
	end

	local function LineLift(name)
		local hang, line = Layouts.DockHang(), OWN[name].places["databars.xp"]
		if hang <= 0 or not line or not Layouts.StripDocked("medallions") then return 0 end
		local pixel = ns.Scale.Pixel(1)
		return math.max(0, math.ceil((EDGE + Layouts.DOCK_DROP + hang) / pixel - 1e-6) * pixel - line.y)
	end

	local function TrayLift(name, class)
		local _, height, _, offsetY = Layouts.Footprint(name, "cooldowns.utility", class, "medallions")
		return math.max(0, OWN_SIZES.tray + LineLift(name) + (offsetY or 0) + (height or 0) + OWN_SIZES.clear - OWN_SIZES.third)
	end

	local function ThirdLift(name, class)
		local tray, framed = Layouts.COOLDOWN_TRAY, select(6, Layouts.CooldownGrid("cooldowns.utility", "medallions"))
		local cap = framed and OWN_SIZES.tray + LineLift(name) + tray.cap - tray.drop - tray.padY + OWN_SIZES.clear - OWN_SIZES.third or 0
		return math.max(TrayLift(name, class), cap)
	end

	local function ThirdTop(name, class, saved)
		if (saved.bar3 or {}).enabled == false or not Layouts.ThirdBarFinished() then return 0 end
		local _, height = Layouts.ActionBarFootprint(class, "actionbars.bar3", "medallions")
		return OWN_SIZES.third + ThirdLift(name, class) + (height or 0) + OWN_SIZES.gap
	end

	function OWN_KIT.Stack(name, class)
		local saved = ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
		local kind = Layouts.EXTRA_BAR_KINDS[saved.extraBarsApplied] and saved.extraBarsApplied
		local _, _, _, gap = Layouts.ActionBarGrid(class, "actionbars.bar1", nil, "medallions")
		local pad = kind == "beside" and Layouts.MEDALLIONS_SLAB.pad or 0
		local _, left = Layouts.ActionBarFootprint(class, "actionbars.bar1", "medallions")
		local _, right = Layouts.ActionBarFootprint(class, "actionbars.bar2", "medallions")
		local tall, upper = math.max(left or 0, right or 0), 0
		if kind then
			for _, bar in ipairs({ "bar4", "bar5" }) do
				if (saved[bar] or {}).enabled ~= false then
					local _, height = Layouts.ActionBarFootprint(class, "actionbars." .. bar, "medallions")
					upper = math.max(upper, gap + 2 * pad + (height or 0))
				end
			end
		end
		local base = math.max(OWN_SIZES.bars + TrayLift(name, class), ThirdTop(name, class, saved))
		local top = base + tall + upper
		local wide = top > OWN_SIZES.castY
		return wide and OWN_SIZES.cast[1] / 2 + OWN_SIZES.clear or Layouts.MEDALLIONS_HUB_GAP / 2, top, wide, gap + pad, base
	end

	local function Span(class, key)
		local width = Layouts.ActionBarFootprint(class, key, "medallions") or 0
		local saved = ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
		local upper = key == "actionbars.bar1" and "bar4" or "bar5"
		if not Layouts.EXTRA_BAR_KINDS[saved.extraBarsApplied] or (saved[upper] or {}).enabled == false then return width end
		return math.max(width, Layouts.ActionBarFootprint(class, "actionbars." .. upper, "medallions") or 0)
	end

	local function MeterDrop(own)
		if Layouts.MinimapCrest() then
			return -(EDGE + MAP + Layouts.CREST_GROW + 40 + OWN_SIZES.gap) - own.places["meters.damage"].y
		end
		local square = OWN_KIT.Square()
		if not square then
			local map = STYLES.medallions.Birg["minimap.main"]
			return map.y - MAP - MAP_CAPTION - OWN_SIZES.gap - own.places["meters.damage"].y
		end
		local drop = Outside(square, "zone") and -OWN_SIZES.zone or 0
		if Outside(square, "clock") or Outside(square, "coords") then drop = drop - OWN_SIZES.caption end
		return drop
	end

	local function OwnPlace(name, class, key, style)
		local own = Owned(name, style)
		if not own then return nil end
		if key == "minimap.main" and not OWN_KIT.Square() then return nil end
		if key == "databars.strip" and Layouts.DataBarDock(name, class, own.style) then return nil end
		local place = own.places[key]
		if place and OWN_UNITS[key] and not Lined(key) then place = own.slabs[key] end
		return place, own
	end

	function Own(name, class, key, style)
		local place, own = OwnPlace(name, class, key, style)
		if not place then return nil end
		style = own.style
		local out = { anchor = place.anchor, x = place.x, y = place.y, width = place.width, height = place.height, insets = place.insets }
		if key == "actionbars.bar1" or key == "actionbars.bar2" then
			local inner, _, _, _, base = OWN_KIT.Stack(name, class)
			out.x, out.y = (key == "actionbars.bar1" and -1 or 1) * (inner + Span(class, key) / 2), base
		elseif key == "actionbars.pet" or key == "actionbars.stance" then
			local inner, top, wide, _, base = OWN_KIT.Stack(name, class)
			local span = Span(class, key == "actionbars.pet" and "actionbars.bar1" or "actionbars.bar2")
			local width, tall = Layouts.ActionBarFootprint(class, key, style)
			local under = wide and base + (tall or 0) <= OWN_SIZES.castY
			local reach = under and inner - OWN_SIZES.clear - width / 2 or inner + span - width / 2 - Layouts.MEDALLIONS_SIDE.pad
			out.x = key == "actionbars.pet" and -reach or reach
			out.y = under and base or top + Layouts.MEDALLIONS_SLAB.pad + Layouts.MEDALLIONS_SIDE.clear
		elseif key == "actionbars.bar3" then
			out.y = out.y + ThirdLift(name, class)
		elseif key == "databars.xp" or key == "cooldowns.utility" then
			out.y = out.y + LineLift(name)
		elseif key == "consumables.bar" then
			out.x = -(OWN_SIZES.lane + (Layouts.ConsumableFootprint(class, style) or 0) / 2)
		elseif key == "cooldowns.essential" or key == "combattext.player" then
			if select(5, Layouts.CooldownGrid("cooldowns.essential", style)) == 0 then
				out.y = key == "cooldowns.essential" and OWN_SIZES.unsplit or OWN_SIZES.unsplitText
			end
		elseif key == "meters.damage" or key == "meters.threat" then
			out.y = out.y + MeterDrop(own)
		elseif key == "minimap.main" and Outside(OWN_KIT.Square(), "zone") then
			out.y = out.y - OWN_SIZES.zone
		end
		return out
	end

	function OWN_KIT.Build()
		local units, gap = Layouts.MEDALLIONS_UNITS, ns.Tokens.Size("gapMedium")
		local b, size = BIRG, OWN_SIZES
		local focus, mini = { 220 * MOCK_PX, 64 * MOCK_PX }, units.mini
		local FOCUS_LINE_CAST = 5
		local TRACKED_LINE_BAR = 22
		local lineX, smallX, smallY = b.flank + 2 + size.line[1] / 2, 302, 329.5
		local rise, smallRise = (b.disc - size.line[2]) / 2, (b.mini - size.small[2]) / 2
		local threatX = EDGE + size.map + GAP
		local BOSS_TOP, BOSS_RIGHT = 12, 40
		local _, feedH = ElementSize("qol.lootfeed")
		local function At(anchor, x, y, width, height, insets)
			return { anchor = anchor, x = x, y = y, width = width, height = height, insets = insets }
		end
		local places = {
			["unitframes.player"] = At("BOTTOM", -lineX, b.axis - size.line[2] / 2, size.line[1], size.line[2], { b.disc / 2, 2, rise, rise }),
			["unitframes.target"] = At("BOTTOM", lineX, b.axis - size.line[2] / 2, size.line[1], size.line[2], { 2, b.disc / 2, rise, rise }),
			["unitframes.pet"] = At("BOTTOM", -smallX, smallY, size.small[1], size.small[2], { b.mini / 2, 2, smallRise, smallRise }),
			["unitframes.targettarget"] = At("BOTTOM", smallX, smallY, size.small[1], size.small[2], { 2, b.mini / 2, smallRise, smallRise }),
			["unitframes.focus"] = At("BOTTOM", 435, 537, focus[1], focus[2] + FOCUS_LINE_CAST),
			["unitframes.focustarget"] = At("BOTTOM", 435 - (focus[1] - mini[1]) / 2, 496, mini[1], mini[2]),
			["unitframes.boss"] = At("TOPRIGHT", -(threatX + Layouts.METER_SLOT + GAP + BOSS_RIGHT), -(EDGE + BOSS_TOP), 280 * MOCK_PX, (5 * 60 + 24) * MOCK_PX, { 2, BOSS_RIGHT, 12, BOSS_TOP }),
			["unitframes.castbar.player"] = At("BOTTOM", 0, size.castY, size.cast[1], size.cast[2]),
			["unitframes.castbar.target"] = At("BOTTOM", 252, 367, 168, 21),
			["unitframes.resource"] = At("BOTTOM", 0, 318, 120, 14),
			["meters.swing"] = At("BOTTOM", 0, 296, 220, 14),
			["cooldowns.essential"] = At("BOTTOM", 0, b.axis - b.medal / 2),
			["cooldowns.utility"] = At("BOTTOM", 0, size.tray),
			["cooldowns.buffs"] = At("BOTTOM", -(109 + 182.6 / 2), 439),
			["cooldowns.bars"] = At("BOTTOM", 97 + TRACKED / 2, 443, TRACKED, 2 * TRACKED_LINE_BAR + PITCH),
			["auras.buffs"] = At("BOTTOMRIGHT", -EDGE, EDGE, 526, 66),
			["auras.debuffs"] = At("BOTTOM", -(113.6 + 134 / 2), 320, 134, 62),
			["auras.extraBuffs"] = At("BOTTOMRIGHT", -SPARE_X, RAIL_BARS_Y),
			["auras.extraDebuffs"] = At("BOTTOMRIGHT", -SPARE_X, RAIL_BARS_Y + 36 + AURA_TIMER + AURA_ROW_GAP),
			["databars.micro"] = At("BOTTOMRIGHT", -EDGE, 91),
			["databars.bags"] = At("BOTTOMRIGHT", -EDGE, 91 + MICRO_H + TIGHT),
			["tooltips.anchor"] = At("BOTTOMRIGHT", -EDGE, 91 + MICRO_H + BAGS_H + 2 * TIGHT),
			["databars.strip"] = At("BOTTOMRIGHT", -(EDGE + RAIL + GAP), 91, STORY_W, READOUT_H),
			["databars.strip2"] = At("BOTTOMRIGHT", -(EDGE + RAIL + GAP), 91 + READOUT_H + TIGHT),
			["databars.xp"] = At("BOTTOM", 0, 34, 317, 4, { 0, 0, EDGE, 0 }),
			["databars.rep"] = At("BOTTOM", -327.5, size.tray),
			["databars.honor"] = At("BOTTOM", 327.5, size.tray),
			["actionbars.bar1"] = At("BOTTOM", 0, size.bars),
			["actionbars.bar2"] = At("BOTTOM", 0, size.bars),
			["actionbars.pet"] = At("BOTTOM", 0, size.bars),
			["actionbars.stance"] = At("BOTTOM", 0, size.bars),
			["actionbars.bar3"] = At("BOTTOM", 0, size.third),
			["actionbars.possess"] = At("TOPLEFT", EDGE + STORY_W + GAP + 623 + GAP, -EDGE),
			["consumables.bar"] = At("BOTTOM", 0, 55),
			["combattext.player"] = At("BOTTOM", -190, 523, 160, 80),
			["groupframes.party"] = At("BOTTOM", -402.8, 491),
			["groupframes.raid"] = At("TOPLEFT", EDGE + STORY_W + GAP, -EDGE),
			["chat.main"] = At("BOTTOMLEFT", EDGE, EDGE, 370, 130),
			["qol.lootfeed"] = At("BOTTOMLEFT", EDGE, EDGE + 130 + GAP),
			["minimap.main"] = At("TOPRIGHT", -EDGE, -EDGE, size.map, size.map),
			["meters.damage"] = At("TOPRIGHT", -EDGE, -(EDGE + size.map + size.gap), size.map, size.meter),
			["meters.threat"] = At("TOPRIGHT", -threatX, -(EDGE + size.map + size.gap), Layouts.METER_SLOT, size.meter),
			[STORY_KEYS.quests] = At("TOPLEFT", EDGE, -size.quests),
		}
		local slabs = {}
		for key in pairs(OWN_UNITS) do
			local line, small = places[key], key == "unitframes.pet" or key == "unitframes.targettarget"
			local frame, medal = small and units.mini or units.frame, Layouts.MEDALLIONS_MEDALS[key]
			local insets = medal and { medal.side < 0 and medal.d + gap or 2, medal.side > 0 and medal.d + gap or 2, units.powerReserve, (medal.d - frame[2]) / 2 + gap } or nil
			slabs[key] = At(line.anchor, line.x, line.y + (line.height - frame[2]) / 2, frame[1], frame[2], insets)
		end
		local own = OWN.Birg
		own.places, own.slabs = places, slabs
		own.slot.height = HEIGHT - size.quests - (EDGE + 130 + GAP + feedH + GAP)
		own.guide = { x = EDGE + STORY_W + GAP, foot = size.guide }
	end

	local OWN_MOVES = {
		ActionBars = { "^consumables%.", "^bar3%.finished$" },
		Cooldowns = { "^attached$", "^essential%.centreGap$", "^essential%.vertical$", "^utility%.columns$", "^utility%.rows$", "^utility%.size$", "^utility%.spacing$", "^utility%.frame$", "^utility%.vertical$" },
		UnitFrames = { "^lineFrames$", "^player%.style$", "^target%.style$", "^pet%.style$", "^targettarget%.style$" },
		Minimap = { "^frame$", "^zone%.shown$", "^zone%.position$", "^clock%.shown$", "^clock%.position$", "^coords%.shown$", "^coords%.position$" },
	}
	for _, bar in ipairs({ "pet", "stance", "bar3", "bar4", "bar5" }) do
		for _, field in ipairs({ "rows", "perRow", "orientation", "buttons", "size", "spacing", "split", "enabled" }) do
			table.insert(OWN_MOVES.ActionBars, "^" .. bar .. "%." .. field .. "$")
		end
	end

	function OWN_KIT.Moves(module, key)
		local patterns = OWN_MOVES[module]
		if not (patterns and type(key) == "string") then return false end
		local section = ns.Store.IsLoaded() and ns.Store.Profile().Layout
		local preset = type(section) == "table" and section.preset
		if not (OWN[preset] and Owned(preset)) then return false end
		for _, pattern in ipairs(patterns) do
			if key:match(pattern) then return true end
		end
		return false
	end

	OWN_KIT.Lined = Lined
	OWN_KIT.LineLift = LineLift
	local DISCS = { { "unitframes.player", -1, "disc" }, { "unitframes.target", 1, "disc" }, { "unitframes.pet", -1, "mini" }, { "unitframes.targettarget", 1, "mini" } }
	local CAPTIONS = { "zone", "clock", "coords" }

	local function LineMask()
		local mask = ""
		for _, disc in ipairs(DISCS) do mask = mask .. (Lined(disc[1]) and "1" or "0") end
		return mask
	end

	function Layouts.Medals(name, style)
		style = style or ns.HudStyle.Current()
		if style ~= "medallions" then return nil end
		local own = OWN[name] and Owned(name, style)
		if not own then return Layouts.MEDALLIONS_MEDALS end
		local mask = LineMask()
		local medals = own.medals[mask]
		if medals then return medals end
		medals = {}
		for i, disc in ipairs(DISCS) do
			local key = disc[1]
			local role = Layouts.MEDALLIONS_MEDALS[key]
			if mask:sub(i, i) == "1" then
				medals[key] = { side = disc[2], d = own.metrics[disc[3]] }
			elseif role then
				medals[key] = { side = role.side, d = role.d }
			end
		end
		own.medals[mask] = medals
		return medals
	end

	function Layouts.AutoTarget(name, style)
		local own = type(name) == "string" and OWN[name] and Owned(name, style)
		return own and own.target or nil
	end

	local function Digest(parts)
		local a, b = 5381, 0
		for _, part in ipairs(parts) do
			for i = 1, #part do
				local byte = part:byte(i)
				a, b = (a * 33 + byte) % 4294967296, (b * 65599 + byte) % 4294967296
			end
		end
		return tostring(a) .. "." .. tostring(b)
	end

	function Layouts.OwnSignature(name, style, width, height)
		if name == nil then
			local section = ns.Store.IsLoaded() and ns.Store.Profile().Layout
			name = type(section) == "table" and section.preset
		end
		local own = type(name) == "string" and OWN[name] and Owned(name, style)
		if not own then return "" end
		local out = { ":own/", name, "/", LineMask(), "/", TrayLift(name, ns.Scale.ASPECTS[1]) }
		local trayW, trayH = Layouts.Footprint(name, "cooldowns.utility", ns.Scale.ASPECTS[1], own.style)
		out[#out + 1] = "/" .. tostring(trayW) .. "x" .. tostring(trayH)
		local square = OWN_KIT.Square()
		if square then
			out[#out + 1] = "/"
			for _, part in ipairs(CAPTIONS) do out[#out + 1] = Outside(square, part) and "1" or "0" end
		end
		local class = ns.Scale.AspectClass(width, height)
		local parts = {}
		for _, element in ipairs(ELEMENTS) do
			local key = element.key
			if key ~= "consumables.bar" then
				local w, h, x, y = Layouts.Footprint(name, key, class, own.style, width, height)
				local place = Layouts.Place(name, own.style, class, key)
				parts[#parts + 1] = table.concat({ key, tostring(w), tostring(h), tostring(x), tostring(y), place and place.anchor or "-", place and tostring(place.x) or "-", place and tostring(place.y) or "-" }, ",")
			end
		end
		out[#out + 1] = "/#" .. Digest(parts)
		return table.concat(out)
	end
end

function Layouts.Roles()
	local out = {}
	for _, name in ipairs(NAMES) do
		if not OWN[name] then out[#out + 1] = name end
	end
	return out
end

function Layouts.IsOwn(name)
	return type(name) == "string" and OWN[name] ~= nil
end

function Layouts.StyleFor(name)
	local own = type(name) == "string" and OWN[name]
	return own and own.style or nil
end

function Layouts.Metric(name, id)
	local own = type(name) == "string" and OWN[name]
	return own and own.metrics[id] or nil
end

function Layouts.Accent(name)
	local own = type(name) == "string" and OWN[name]
	if not own then return nil end
	local out = {}
	for i, key in ipairs(own.accent) do out[i] = key end
	return out
end

Layouts.ELEMENTS = ELEMENTS
Layouts.FEED_LINES = FEED_LINES
Layouts.FEED_PAD = FEED_PAD
Layouts.SIGIL_CLEAR = SIGIL_CLEAR
Layouts.BUTTON = BUTTON
Layouts.TRAY_TOP = TRAY_TOP
Layouts.TRAY_BOTTOM = TRAY_BOTTOM
Layouts.TRAY_WIDTH = TRAY_WIDTH
Layouts.TRAY_PAD = TRAY_PAD
Layouts.TRAY_GAP = TRAY_GAP
Layouts.TRAY_LIFT = LIFT
Layouts.HEIGHT = HEIGHT
Layouts.STORY_KEYS = STORY_KEYS
Layouts.STORY_GAP = GAP
Layouts.STORY_FLOOR = STORY_FLOOR

function Layouts.Names()
	local out = {}
	for i, name in ipairs(NAMES) do
		out[i] = name
	end
	return out
end

function Layouts.Label(name)
	return LABELS[name]
end

function Layouts.Note(name)
	return NOTES[name]
end

function Layouts.Element(key)
	return byKey[key]
end

function Layouts.Grid(key)
	local grid = GRIDS[key]
	if not grid then
		return nil
	end
	return { buttons = grid.buttons, rows = grid.rows, growth = grid.growth, size = grid.size, spacing = grid.spacing }
end

function Layouts.BarShape(count, perRow, rows, orientation)
	count = math.max(1, math.floor(count or 1))
	if orientation == "VERTICAL" then
		rows = math.min(count, math.max(1, math.floor(rows or 1)))
		return math.ceil(count / rows), rows
	end
	local columns = math.min(count, math.max(1, math.floor(perRow or count)))
	return columns, math.ceil(count / columns)
end

local function RowsPerRow(count, rows)
	return math.ceil(count / math.min(count, math.max(1, math.floor(rows))))
end

local function Untouched(cfg, grid, side)
	return (cfg.buttons == nil or cfg.buttons == grid.buttons) and (cfg.rows == nil or cfg.rows == (side and 0 or grid.rows))
		and (cfg.perRow == nil or cfg.perRow == (side and 0 or math.ceil(grid.buttons / grid.rows))) and (cfg.size == nil or cfg.size == grid.size)
		and (cfg.spacing == nil or cfg.spacing == (side and -1 or grid.spacing or PITCH))
end

function Layouts.SlabJoined(saved)
	local applied = saved.slabApplied
	if applied == "joined" or applied == "detached" then return applied == "joined" end
	return saved.slab ~= false
end

local function BarOn(bar)
	return type(bar) ~= "table" or bar.enabled ~= false
end

function Layouts.CrestFlanked(saved)
	return BarOn(saved.bar1) or BarOn(saved.bar2)
end

function Layouts.CrestBuilt(saved)
	return saved.crest ~= false and Layouts.CrestFlanked(saved)
end

function Layouts.CrestFree(saved)
	if not (ns.Store.IsLoaded() and ns.Store.Defaults("Crest")) then return false end
	saved = saved or ns.Store.Defaults("ActionBars") and ns.Store.Module("ActionBars") or {}
	return ns.Store.Module("Crest").placement == "free" and Layouts.CrestBuilt(saved) and Layouts.SlabJoined(saved)
end

local COMPACT = { minimal = true, light = true }

function Layouts.CrestLook(saved)
	local loaded = ns.Store.IsLoaded()
	saved = saved or loaded and ns.Store.Module("ActionBars") or {}
	if saved.crest == false then return "off" end
	local look = loaded and ns.Store.Defaults("Crest") and ns.Store.Module("Crest").look
	if COMPACT[look] then return look end
	return "full"
end

function Layouts.CrestCompact(look)
	return COMPACT[look] == true
end

function Layouts.CrestScale(saved)
	return COMPACT[Layouts.CrestLook(saved)] and Layouts.CREST_MINIMAL or 1
end

function Layouts.CrestSide(saved)
	return Layouts.MEDALLIONS_RING * Layouts.CrestScale(saved) + Layouts.MEDALLIONS_HUB_GAP - Layouts.MEDALLIONS_RING
end

function Layouts.HubGap(class, saved)
	saved = saved or ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	if not Layouts.SlabJoined(saved) then return Layouts.MEDALLIONS_HUB_GAP end
	if Layouts.CrestFree(saved) or not Layouts.CrestBuilt(saved) then
		return select(4, Layouts.ActionBarGrid(class, "actionbars.bar1", nil, "medallions"))
	end
	return Layouts.CrestSide(saved)
end

local SEAT_PLACE, SEAT_LINK = { "anchor", "x", "y" }, { "attachTo", "side", "offset", "link" }

local function Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do
		if not Same(v, b[k]) then return false end
	end
	for k in pairs(b) do
		if a[k] == nil then return false end
	end
	return true
end

function Layouts.SlabSeat(bar)
	local styled, plain, out = ns.Layout.Saved("medallions:actionbars." .. bar) or {}, ns.Layout.Saved("actionbars." .. bar) or {}, {}
	for _, field in ipairs(SEAT_PLACE) do out[field] = styled[field] end
	for _, field in ipairs(SEAT_LINK) do out[field] = plain[field] end
	return out
end

function Layouts.SlabSeated(key, anyStyle)
	if key ~= "actionbars.bar1" and key ~= "actionbars.bar2" or not ns.Store.IsLoaded() then return false end
	local bars = ns.Store.Module("ActionBars")
	local seat = bars.slabSeat
	if type(seat) ~= "table" or seat.layout == nil or not anyStyle and ns.HudStyle.Current() ~= "medallions" then return false end
	if seat.layout ~= ns.Layout.Identity() then return false end
	local bar = key:match("%.(.+)$")
	return seat[bar] ~= nil and Same(Layouts.SlabSeat(bar), seat[bar])
end

local function Grouped(saved, key, style)
	return style == "medallions" and Layouts.SlabJoined(saved) and (key == "actionbars.bar1" or key == "actionbars.bar2")
end

local function Sized(saved, cfg, grid, key, style)
	return Grouped(saved, key, style) or style == "medallions" and (key == "actionbars.bar1" or key == "actionbars.bar2") and Untouched(cfg, grid, false)
		and (cfg.split == nil or cfg.split == "off") and (cfg.orientation == nil or cfg.orientation == "HORIZONTAL") and (cfg.growth == nil or cfg.growth == (grid.growth or "RIGHTDOWN"))
end

function Layouts.ActionBarGrid(class, key, cfg, style)
	style = style or ns.HudStyle.Current()
	local grid = GRIDS[key]
	if not grid then return end
	local saved = ns.Store and ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	cfg = cfg or saved[key:match("%.(.+)$")] or {}
	local side = key == "actionbars.pet" or key == "actionbars.stance"
	local count = cfg.buttons or grid.buttons
	if count ~= grid.buttons then count = math.min(grid.buttons, math.max(1, math.floor(count))) end
	local rows = cfg.rows or (side and 0 or grid.rows)
	local perRow = cfg.perRow or (rows == 0 and 0 or RowsPerRow(count, rows))
	local size, gap = cfg.size or grid.size, cfg.spacing or (side and -1 or grid.spacing or PITCH)
	if rows == 0 or perRow == 0 then
		perRow = RowsPerRow(count, style == "medallions" and side and Layouts.MEDALLIONS_SIDE.rows or grid.rows)
		rows = math.ceil(count / perRow)
	end
	if gap < 0 then gap = style == "medallions" and side and Layouts.MEDALLIONS_SIDE.gap * size / grid.size or PITCH end
	if Sized(saved, cfg, grid, key, style) then
		local _, _, _, _, cell, spacing = Layouts.MedallionsGroup(class)
		size = Layouts.SlabJoined(saved) and saved.bar1 and saved.bar1.size or size
		rows, perRow, gap, size = 1, count, spacing * size / grid.size, cell * size / grid.size
	elseif saved.extraBarsApplied == "fives" and (key == "actionbars.bar1" or key == "actionbars.bar2") and (style ~= "medallions" or saved.slabApplied ~= "detached") then
		local _, _, _, _, cell, spacing = Layouts.MedallionsGroup(class)
		if cfg.spacing == nil then gap = spacing * size / grid.size end
		size = cell * size / grid.size
	end
	return count, rows, size, gap, saved, cfg, grid, side, perRow
end

function Layouts.ActionBarFootprint(class, key, style)
	style = style or ns.HudStyle.Current()
	local count, rows, size, gap, saved, cfg, grid, side, perRow = Layouts.ActionBarGrid(class, key, nil, style)
	if not count then return end
	if Untouched(cfg, grid, side) and (cfg.split == nil or cfg.split == "off") then
		if style == "medallions" then
			if Sized(saved, cfg, grid, key, style) then
				local _, _, width, height = Layouts.MedallionsGroup(class)
				return width, height
			end
			if side then return select(2, Layouts.MedallionsSide(class, key)) end
		end
		return byKey[key].width, byKey[key].height
	end
	local grouped = Grouped(saved, key, style)
	local columns
	columns, rows = Layouts.BarShape(count, perRow, rows, not grouped and cfg.orientation or nil)
	local height = rows * size + (rows - 1) * gap
	if style == "frames" and saved.useTray ~= false and saved.trayColumn ~= false and (key == "actionbars.bar1" or key == "actionbars.bar2") then
		size, gap = size * 37.6 / grid.size, gap * 3.6 / grid.spacing
	end
	local width = columns * size + (columns - 1) * gap
	if not grouped and columns > 1 and cfg.split == "on" then width = width + Layouts.SPLIT_GAP end
	return width, height
end

local function FittedPlate(cfg)
	cfg = cfg or {}
	return cfg.panel ~= "free" and cfg.panel ~= "none" and not cfg.backing
end

function Layouts.ActionBarSignature(style)
	local saved = ns.Store and ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	local out = { tostring(Layouts.SlabJoined(saved)), Layouts.CrestLook(saved), tostring(Layouts.CrestFree(saved)), tostring(saved.useTray ~= false), tostring(saved.trayColumn ~= false), saved.extraBarsApplied or "off", tostring(FittedPlate(saved.bar4)) }
	local strip = ns.Store and ns.Store.IsLoaded() and ns.Store.Module("DataBars").strip or {}
	out[#out + 1] = strip.placement or "rail"
	local height = Layouts.DataBarHeight(style)
	if height then
		local bar = Layouts.DataBarPosition(style)
		out[#out + 1] = table.concat({ height, bar.anchor, bar.x, bar.y, bar.width or 0, bar.height or 0, bar.shown or "always" }, "/")
	end
	for _, key in ipairs(GRID_ORDER) do
		local grid, cfg = GRIDS["actionbars." .. key], saved[key] or {}
		local side = key == "pet" or key == "stance"
		out[#out + 1] = table.concat({ cfg.buttons or grid.buttons, cfg.rows or (side and 0 or grid.rows), cfg.perRow or "", cfg.orientation or "", cfg.size or grid.size, cfg.spacing or (side and -1 or grid.spacing or PITCH), cfg.split or (key == "bar2" and "auto" or "off") }, "/")
	end
	return table.concat(out, ":") .. Layouts.CooldownSignature(style)
end

local function Lift(rootHeight)
	if type(rootHeight) == "number" and rootHeight > 0 then
		return HEIGHT - rootHeight
	end
	return 0
end

function Layouts.Get(name)
	local layout = layouts[name]
	if not layout then
		return nil
	end
	local out = {}
	for key, position in pairs(layout) do
		out[key] = { anchor = position.anchor, x = position.x, y = position.y }
	end
	return out
end

function Layouts.CooldownGrid(key, style, saved)
	style = style or ns.HudStyle.Current()
	local group = key == "cooldowns.essential" and "essential" or key == "cooldowns.utility" and "utility"
	if not group then return end
	saved = saved or ns.Store and ns.Store.IsLoaded() and ns.Store.Module("Cooldowns") or {}
	local cfg = type(saved[group]) == "table" and saved[group] or {}
	local attached, essential = saved.attached ~= false, group == "essential"
	local stacked = attached and style ~= "frames"
	local function Number(value, low, high, step, fallback)
		if type(value) ~= "number" or issecretvalue and issecretvalue(value) or value ~= value then return fallback end
		if fallback == 0 and value == 0 then return 0 end
		return math.floor(math.min(high, math.max(low, value)) / step + 0.5) / (1 / step)
	end
	local columns = Number(cfg.columns, 1, 12, 1, 0)
	local rows = Number(cfg.rows, 1, 4, 1, 0)
	if columns == 0 then columns = stacked and 6 or (essential and (attached and 12 or 6) or 4) end
	if rows == 0 then rows = stacked and 2 or (essential and 1 or (attached and 3 or 1)) end
	local medallions = style == "medallions"
	local across = medallions and cfg.vertical ~= true
	local centre = essential and across and Number(cfg.centreGap, 0, 400, 1, 0) or 0
	return Number(cfg.size, 16, 64, 0.1, essential and CENTRE_BUTTON or BUTTON), Number(cfg.spacing, 0, 12, 0.1, essential and CENTRE_GAP or PITCH), columns, rows, centre, not essential and across and cfg.frame == true
end

Layouts.COOLDOWN_TRAY = { padX = 10, padY = 2, cap = 76, overlap = 10, drop = 10, text = 20 }

function Layouts.TrayOffsets(anchor)
	local tray, point = Layouts.COOLDOWN_TRAY, OFFSETS[anchor] or OFFSETS.CENTER
	return 2 * (tray.padX + tray.cap - tray.overlap) * (point[1] - 0.5), (2 * tray.padY + tray.text) * point[2] - tray.padY
end

function Layouts.SplitSpan(left, right, gap, part)
	local side = math.max(0, (right - left - gap) / 2)
	if part == 2 then return right - side, right end
	return left, left + side
end

function Layouts.CooldownSignature(style)
	local size, gap, columns, rows, centre = Layouts.CooldownGrid("cooldowns.essential", style)
	local tsize, tgap, tcolumns, trows, _, framed = Layouts.CooldownGrid("cooldowns.utility", style)
	if centre == 0 and not framed then return "" end
	local out = ":cooldowns/" .. centre .. "/" .. tostring(framed)
	if centre > 0 then out = out .. "/" .. table.concat({ size, gap, columns, rows }, "x") end
	if framed then out = out .. "/" .. table.concat({ tsize, tgap, tcolumns, trows }, "x") end
	return out
end

Layouts.CREST_GROW = MAP * (150 / 118 - 1)

function Layouts.CrestKey()
	local crest = Layouts.MinimapCrest()
	if not crest and OWN_KIT.Square() then return "square" end
	return tostring(crest and ns.Store.Module("Minimap").frame)
end

function Layouts.MinimapCrest()
	local section = ns.Store.IsLoaded() and ns.Store.Profile().Minimap
	if type(section) ~= "table" or section.enabled ~= true then return false end
	local frame = section.frame
	return not (issecretvalue and issecretvalue(frame)) and (frame == nil or frame == "medallion" or frame == "ring")
end

function Layouts.ConsumableGrid(class, style)
	style = style or ns.HudStyle.Current()
	local cfg = ns.Store.IsLoaded() and ns.Store.Module("ActionBars").consumables or {}
	local size = (cfg.size or 26) * (style == "medallions" and (Layouts.MEDALLIONS_SLOT[class or ns.Scale.Aspect()] or Layouts.MEDALLIONS_SLOT.size) / BUTTON or 1)
	local gap = (cfg.spacing or 0) < 0 and (style == "medallions" and Layouts.MEDALLIONS_SLOT.gap * size / Layouts.MEDALLIONS_SLOT.size or PITCH * size / BUTTON) or cfg.spacing or 0
	local rows = math.min(12, math.max(1, math.floor(cfg.rows or 2)))
	return rows, size, gap, cfg.perRow or RowsPerRow(cfg.buttons or 12, rows), cfg.orientation
end

function Layouts.ConsumableFootprint(class, style, docked)
	local rows, size, gap, perRow, orientation = Layouts.ConsumableGrid(class, style)
	local cfg = ns.Store.IsLoaded() and ns.Store.Module("ActionBars").consumables or {}
	local columns, used = Layouts.BarShape(cfg.buttons or 12, perRow, rows, orientation)
	local wide, tall = Layouts.BarShape(12, perRow, rows, orientation ~= "VERTICAL" and "VERTICAL" or nil)
	if docked and cfg.legacyLayout then return wide * (size + gap) - gap, tall * (size + gap) - gap end
	return math.max(columns, wide) * (size + gap) - gap, math.max(used, tall) * (size + gap) - gap
end

function Layouts.PartyScale(width, height, name, style)
	local loaded = ns.Store.IsLoaded()
	local saved = loaded and ns.Store.Profile().GroupFrames
	local readable, party = type(saved) == "table" and saved.readable, type(saved) == "table" and saved.party
	local preset = loaded and ns.Store.Module("Layout").preset
	local rows = ROWS[preset] or ROWS.DPS
	name = name or preset
	if OWN[name] and Owned(name, style) then return 1 end
	if type(readable) == "table" and readable.size == false then return 1 end
	if type(party) == "table" and ((party.width or PARTY.width) ~= PARTY.width or (party.height or rows.party) ~= rows.party) then return 1 end
	return (width and height and ns.Scale.AspectClass(width, height) or ns.Scale.Aspect()) ~= "16:9" and PARTY.scale or 1
end

function Layouts.RaidCard(name)
	local loaded = ns.Store.IsLoaded()
	local saved = loaded and ns.Store.Profile().GroupFrames
	local auto, presets = type(saved) == "table" and saved.auto, type(saved) == "table" and saved.presets
	if type(presets) == "table" and presets.raid == "Healer" then
		return RAID_CARD.preset, RAID_CARD.tall
	end
	local height = (ROWS[name] or ROWS.DPS).raid
	if loaded and ns.Store.Module("Readability").preset == "Readable" then
		height = math.max(RAID_CARD.tall, height)
	end
	local role = type(UnitGroupRolesAssigned) == "function" and UnitGroupRolesAssigned("player")
	if type(auto) == "table" and auto.role == false or issecretvalue and issecretvalue(role) or role ~= "HEALER" then
		return RAID_CARD.width, height
	end
	return RAID_CARD.width + RAID_CARD.healer, height
end

function Layouts.Footprint(name, key, class, style, width, height, cooldowns)
	local element = byKey[key]
	if not element or not layouts[name] then
		return nil
	end
	style = style or (ns.HudStyle and ns.HudStyle.Current() or "frames")
	if style == "medallions" and key == "minimap.main" and Layouts.MinimapCrest() then
		local overhang = Layouts.CREST_GROW / 2
		return MAP + 2 * overhang, MAP + 2 * overhang + 40, overhang, overhang + 20
	end
	if key == "consumables.bar" then return Layouts.ConsumableFootprint(class, style) end
	if GRIDS[key] then return Layouts.ActionBarFootprint(class or ns.Scale.Aspect(), key, style) end
	local size, gap, columns, rows, centre, framed = Layouts.CooldownGrid(key, style, cooldowns)
	if size then
		local w, h = columns * size + (columns - 1) * gap, rows * size + (rows - 1) * gap
		if centre > 0 then
			local half = math.ceil(columns / 2)
			w = 2 * (half * size + (half - 1) * gap) + centre
		end
		if framed then
			local tray = Layouts.COOLDOWN_TRAY
			return w + 2 * (tray.padX + tray.cap - tray.overlap), h + 2 * tray.padY + tray.text, Layouts.TrayOffsets("BOTTOM")
		end
		return w, h
	end
	if OWN[name] then
		local own = Own(name, class or ns.Scale.Aspect(), key, style)
		if own and own.width then return own.width, own.height end
	end
	local place = Layouts.Attached(name, key, ns.Scale.Aspect(), style)
	if place and place.width then return place.width, place.height end
	local reserve = SIZES[name][key] or element.reserve
	if key == "groupframes.party" then
		local scale = Layouts.PartyScale(width, height, name, style)
		return (reserve and reserve[1] or element.width) * scale, (reserve and reserve[2] or element.height) * scale
	end
	if reserve then
		return reserve[1], reserve[2], reserve[3], reserve[4]
	end
	return element.width, element.height
end

function Layouts.Sizes(name)
	if not layouts[name] then
		return nil
	end
	local out = {}
	for key, size in pairs(SIZES[name]) do
		if APPLIED[key] then
			out[key] = { width = size[1], height = size[2] }
		end
	end
	return out
end

function Layouts.Dock(key)
	return DOCKS[key]
end

function Layouts.Reserves()
	local out = {}
	for _, element in ipairs(ELEMENTS) do
		local reserve = element.reserve
		if reserve then
			out[#out + 1] = { key = element.key, width = reserve[1], height = reserve[2], offsetX = reserve[3], offsetY = reserve[4] }
		end
	end
	return out
end

function Layouts.Shown(name, key)
	if key == "actionbars.possess" then return PossessActionBar ~= nil and PossessActionBar:IsShown() end
	local off = shown[name]
	if not off or not byKey[key] then
		return nil
	end
	return not off[key]
end

function Layouts.Settings(name)
	local list = settings[name]
	if not list then
		return nil
	end
	local out = {}
	for i, entry in ipairs(list) do
		out[i] = { module = entry.module, key = entry.key, value = entry.value }
	end
	return out
end

function Layouts.Slot(name, rootHeight, style)
	local slot = slots[name]
	if not slot then
		return nil
	end
	local own = OWN[name] and Owned(name, style)
	if own then slot = own.slot end
	local out = {}
	for k, v in pairs(slot) do
		out[k] = v
	end
	out.height = slot.height - Lift(rootHeight) - Layouts.TopInset(style)
	return out
end

do
local function Card(out, key, anchor, x, y, width, height)
	out = out or {}
	out.key, out.anchor, out.x, out.y, out.width, out.height = key, anchor, x, y, width, height
	return out
end

function Layouts.Story(name, rootHeight, guide, rootWidth, out, targetWidth, crest, inset, style)
	local slot = slots[name]
	if not slot then
		return nil
	end
	style = style or ns.HudStyle.Current()
	if OWN[name] and Owned(name, style) then
		local own = OWN[name]
		inset = inset or Layouts.TopInset(style)
		out = out or {}
		out.slot = own.slot.height - Lift(rootHeight) - inset
		out.quests = Card(out.quests, STORY_KEYS.quests, own.slot.anchor, own.slot.x, own.slot.y, own.slot.width, out.slot)
		out.guide = guide and Card(out.guide, STORY_KEYS.guide, "TOPLEFT", own.guide.x, -EDGE, STORY_W, HEIGHT - Lift(rootHeight) - EDGE - own.guide.foot - inset) or nil
		return out
	end
	crest = style == "medallions" and (crest or crest == nil and Layouts.MinimapCrest()) and (ns.Store.Module("Minimap").frame == "ring" and 36 or 26) or 0
	local offset = style == "medallions" and GAP + crest or 0
	inset = offset + (inset or Layouts.TopInset(style))
	local rh, party, size = HEIGHT - Lift(rootHeight), layouts[name]["groupframes.party"], SIZES[name]["groupframes.party"]
	local partyTop = rh / 2 + party.y + (size and size[2] or PARTY.height) * Layouts.PartyScale(rootWidth, rootHeight, name, style) / 2
	out = out or {}
	out.guide = guide and Card(out.guide, STORY_KEYS.guide, "TOPLEFT", MARGIN, -MARGIN, STORY_W, rh - MARGIN - GAP - partyTop) or nil
	out.slot = slot.height - Lift(rootHeight) - inset
	if style ~= "medallions" then
		out.quests = Card(out.quests, STORY_KEYS.quests, slot.anchor, slot.x, slot.y, slot.width, out.slot)
		return out
	end
	local x, foot = slot.x - slot.width - GAP, CLUSTER_TOP
	local tot = rootWidth and layouts[name]["unitframes.targettarget"]
	if tot then
		local w = targetWidth or Layouts.Footprint(name, "unitframes.targettarget")
		local point = OFFSETS[tot.anchor] or OFFSETS.CENTER
		local right = rootWidth * point[1] + tot.x - w * point[1] + 0 + w
		if rootWidth + x - slot.width >= right + TIGHT then
			foot = DPS["meters.threat"].y + THREAT_H
		end
	end
	out.quests = Card(out.quests, STORY_KEYS.quests, slot.anchor, x, slot.y - offset, slot.width, math.max(0, rh - STORY_TOP - foot - GAP - inset))
	return out
end
end

local LIFTED = {
	"unitframes.player", "unitframes.pet", "unitframes.target", "unitframes.focus", "unitframes.focustarget",
	"unitframes.targettarget", "unitframes.castbar.player", "cooldowns.essential", "cooldowns.utility",
	"cooldowns.buffs", "cooldowns.bars", "meters.threat", "combattext.player", "actionbars.bar3",
}
local LIFTED_IN = {
	DPS = {},
	Tank = {},
	Healer = { "groupframes.party", "groupframes.raid" },
	Birg = {},
}
local OLD_ENDS = STRIP_ENDS
local TRAY_OLD = {
	["actionbars.bar1"] = { "BOTTOM", 0, 54 },
	["actionbars.bar2"] = { "BOTTOM", 0, 95.3 },
	["actionbars.pet"] = { "BOTTOM", -OLD_ENDS, 68 },
	["actionbars.stance"] = { "BOTTOM", OLD_ENDS, 68 },
	["databars.xp"] = { "BOTTOM", 0, 36.5 },
	["databars.rep"] = { "BOTTOM", -OLD_ENDS, 52 },
	["databars.honor"] = { "BOTTOM", OLD_ENDS, 52 },
	["unitframes.resource"] = { "BOTTOM", 0, 420 },
	["unitframes.castbar.target"] = { "BOTTOM", 0, STACK + 38 + 8 + 30 + 8 - LIFT },
	["meters.swing"] = { "BOTTOM", 0, 376.5 },
}

local CAST_OLD = {
	["unitframes.resource"] = { "BOTTOM", 0, 420 + LIFT },
	["unitframes.castbar.target"] = { "BOTTOM", 0, STACK + 38 + 8 + 30 + 8 },
}

function Layouts.CastMoves()
	local out = {}
	for key, place in pairs(CAST_OLD) do
		out[key] = { place[1], place[2], place[3] }
	end
	return out
end

local HEALER_OLD = {
	["groupframes.party"] = { "BOTTOM", HEALER_X, HEALER_Y },
	["groupframes.raid"] = { "BOTTOM", HEALER_X, HEALER_Y },
	["unitframes.boss"] = { "TOPLEFT", MARGIN, -MARGIN },
	["combattext.player"] = { "BOTTOM", CAST_HALF + GAP + 160 / 2, CLUSTER_TOP + GAP },
}

do
local PLACES_V30 = {
	["groupframes.party"] = { "TOPLEFT", MARGIN, -MARGIN },
	["minimap.main"] = { "TOPRIGHT", -(EDGE - 1), -(EDGE - 1 + MAP_HEADING) },
	["auras.buffs"] = { "TOPRIGHT", -(EDGE + 188 + 10.9), -RAIL_EDGE },
	["auras.debuffs"] = { "TOPRIGHT", -(EDGE + 188 + 10.9), -67.9 },
	["databars.xp"] = { "BOTTOM", 0, 40 * MOCK_PX - TRAY_STRIP_GAP - 5, COLUMN, 5 },
}

function Layouts.PlaceMoves()
	local out = {}
	for key, place in pairs(PLACES_V30) do
		out[key] = { place[1], place[2], place[3], place[4], place[5] }
	end
	return out
end
end

do
	local RAILS_V33 = {
		places = {
			["meters.threat"] = { "BOTTOM", 357, 433 },
			["cooldowns.buffs"] = { "BOTTOM", -442.8, 186.9 },
			["combattext.player"] = { "BOTTOM", 376, 587 },
			["cooldowns.bars"] = { "BOTTOM", -480, 371 },
			["auras.buffs"] = { "TOPRIGHT", -219.9, -18.4 },
			["auras.debuffs"] = { "TOPRIGHT", -219.9, -67.9 },
		},
		sizes = {
			["chat.main"] = { { 393, 186 } },
		},
	}

	function Layouts.RailMoves()
		local out = { places = {}, sizes = {} }
		for key, place in pairs(RAILS_V33.places) do
			out.places[key] = { place[1], place[2], place[3] }
		end
		for key, list in pairs(RAILS_V33.sizes) do
			out.sizes[key] = {}
			for i, size in ipairs(list) do
				out.sizes[key][i] = { size[1], size[2] }
			end
		end
		return out
	end
end

function Layouts.HealerMoves()
	local out = {}
	for key, place in pairs(HEALER_OLD) do
		out[key] = { place[1], place[2], place[3] }
	end
	return out
end

function Layouts.SwingMoves()
	return { ["meters.swing"] = { "BOTTOM", 0, 376.5 + LIFT } }
end

function Layouts.TrayMoves(name)
	local layout = layouts[name]
	if not layout then
		return nil
	end
	local out = {}
	for key, place in pairs(TRAY_OLD) do
		out[key] = { place[1], place[2], place[3] }
	end
	local moved = Layouts.RailMoves().places
	local function lift(key)
		local now = layout[key]
		local was = moved[key]
		if was then
			out[key] = { was[1], was[2], was[3] - math.ceil(TRAY_TOP - TIGHT - 132) }
		elseif now then
			out[key] = { now.anchor, now.x, now.y - LIFT }
		end
	end
	for _, key in ipairs(LIFTED) do
		lift(key)
	end
	for _, key in ipairs(LIFTED_IN[name] or {}) do
		lift(key)
	end
	return out
end

function Layouts.ThirdBarFinished()
	if not ns.Store or not ns.Store.IsLoaded() then return true end
	local cfg = ns.Store.Module("ActionBars").bar3
	return type(cfg) ~= "table" or cfg.finished ~= false
end

function Layouts.LegacyThirdBar()
	return { anchor = "BOTTOMLEFT", x = 17, y = 462.5 }
end

function Layouts.Default(key)
	if key == "actionbars.bar3" and not Layouts.ThirdBarFinished() then return Layouts.LegacyThirdBar() end
	local position = layouts.DPS[key]
	if not position then
		error("KstyleUI.Setup.Layouts.Default: unknown element key " .. tostring(key), 2)
	end
	return copy(position)
end

Layouts.MAP_FRAME = MAP_FRAME
Layouts.GAP = GAP
Layouts.METER_SLOT = 180
Layouts.BOSS_AURAS = byKey["unitframes.boss"].reserve[1] - byKey["unitframes.boss"].width
Layouts.SPLIT_GAP = 198.55

function Layouts.DataBarBelowDock(name, key, class, style)
	style = style or ns.HudStyle.Current()
	return style == "medallions" and (key == "databars.rep" or key == "databars.honor") and Layouts.DataBarDock(name, class, style)
end

local DOCK_BAND, dockReach, dockHang = 15, 0, 0
local hangLift, hangFrom, hangQueued = 0, 0, false
Layouts.DOCK_DROP = 15
local HUNG = { "databars.xp", "databars.strip", "cooldowns.utility", "actionbars.bar3", "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance", "actionbars.bar4", "actionbars.bar5" }

function Layouts.DockBand()
	return DOCK_BAND + dockReach
end

function Layouts.DockReach()
	return dockReach
end

function Layouts.SetDockReach(units)
	if type(units) ~= "number" or units ~= units or units < 0 or units == dockReach then return end
	dockReach = units
	ns.Layout.Refresh("databars.rep")
	ns.Layout.Refresh("databars.honor")
end

function Layouts.DockHang()
	return dockHang
end

do
	local barClock, announced = false, false
	local function Announce()
		if barClock == announced then return end
		announced = barClock
		ns.Callbacks.Fire("BarClockChanged", barClock)
	end

	function Layouts.BarClock()
		return announced
	end

	function Layouts.SetBarClock(onBar)
		onBar = onBar == true
		if onBar == barClock then return end
		barClock = onBar
		ns.Callbacks.Settle(Announce, Announce, "state")
	end
end

do
	local trayFramed = false

	function Layouts.TrayFramed()
		return trayFramed
	end

	function Layouts.SetTrayFramed(framed)
		framed = framed == true
		if framed == trayFramed then return end
		trayFramed = framed
		ns.Callbacks.Fire("TrayChanged", framed)
	end
end

local function Rehang()
	hangQueued = false
	local name = ns.Layout.Setting("preset")
	if not Layouts.IsOwn(name) then return end
	local lift = OWN_KIT.LineLift(name)
	if lift == hangFrom and lift == hangLift then return end
	hangLift = lift
	for _, key in ipairs(HUNG) do ns.Layout.Refresh(key) end
	if Setup.RestyleOwn then Setup.RestyleOwn() end
end

function Layouts.SetDockHang(units)
	if type(units) ~= "number" or units ~= units or units < 0 or units == dockHang then return end
	local name = ns.Layout.Setting("preset")
	local rehang = not hangQueued and Layouts.IsOwn(name)
	if rehang then
		hangQueued, hangFrom = true, OWN_KIT.LineLift(name)
	end
	dockHang = units
	if rehang then
		ns.Callbacks.Settle(Rehang, Rehang, "layout")
	end
end

local SLAB_PLACED = { ["actionbars.bar1"] = true, ["actionbars.bar2"] = true, ["databars.xp"] = true, ["actionbars.pet"] = true, ["actionbars.stance"] = true }

function Layouts.CrestMapPlace(pixel)
	local overhang = Layouts.CREST_GROW / 2 + pixel
	return { anchor = "TOPRIGHT", x = -(EDGE + overhang), y = -(EDGE + overhang + 20) }
end

function Layouts.TargetDistance(name, style)
	if style ~= "medallions" or not layouts[name] then return nil end
	local key, class, gap = "unitframes.target", ns.Scale.Aspect(), ns.Tokens.Size("gapSmall")
	local target = Layouts.Aspect(class, style, name, key) or Layouts.Style(name, key, style)
	local y = target.y + Layouts.BarLift(class, key, style, true, name)
	local disc = OWN[name] and OWN_KIT.Lined(key) and OWN[name].metrics.disc
	if disc then
		local lift = disc / 2 + gap
		return { anchor = target.anchor, x = target.x + target.width / 2, y = y + target.height / 2 + lift, attachTo = key, side = "above", offset = gap, link = { point = "BOTTOM", target = "RIGHT", y = lift } }
	end
	return { anchor = target.anchor, x = target.x, y = y + target.height + gap, attachTo = key, side = "above", offset = gap }
end

function Layouts.Style(name, key, style)
	style = style or ns.HudStyle.Current()
	if key == "qol.range" then return Layouts.TargetDistance(name, style) end
	if OWN[name] then
		local own = Own(name, ns.Scale.Aspect(), key, style)
		if own then return own end
	end
	if style == "medallions" and (key == "meters.damage" or key == "meters.threat") and ns.Store.IsLoaded() and ns.Store.Layout()["medallions:" .. key] then
		return layouts[name] and layouts[name][key]
	end
	if style == "medallions" and key == "minimap.main" and Layouts.MinimapCrest() then
		return Layouts.CrestMapPlace(ns.Scale.Pixel(1))
	end
	local extra = style == "medallions" and key ~= "chat.main" and key ~= "qol.lootfeed" and key ~= "unitframes.resource" and Layouts.ExtraBarsPlace(ns.Scale.Aspect(), name, key)
	if extra then return extra end
	if key == "databars.strip" and style == "medallions" then
		local dock = Layouts.DataBarDock(name, ns.Scale.Aspect(), style)
		if dock then return dock end
		local position = layouts[name][key]
		return { anchor = position.anchor, x = position.x, y = position.y, width = STORY_W, height = READOUT_H }
	end
	local bar = SLAB_PLACED[key] and Layouts.ActionBarPlace(ns.Scale.Aspect(), name, key, style)
	if bar then return bar end
	if style == "medallions" and key == "combattext.player" and ns.Store.IsLoaded() and ns.Store.Defaults("CombatText")
		and ns.Store.Module("CombatText").clearLanes == false then
		return
	end
	if key == "actionbars.bar3" and not Layouts.ThirdBarFinished() then return Layouts.LegacyThirdBar() end
	if not STYLES[style] then return nil end
	local attached = Layouts.Attached(name, key, ns.Scale.Aspect(), style)
	if attached then
		return attached
	end
	local set = STYLES[style][name]
	local position = set and set[key]
	if position then
		local drop = Layouts.DataBarBelowDock(name, key, nil, style) and Layouts.DockBand() or 0
		return { anchor = position.anchor, x = position.x, y = position.y - drop, scale = position.scale, width = position.width, height = position.height }
	end
end

local ASPECTS = ns.Scale.ASPECTS
local PLACES = {}
for _, class in ipairs(ASPECTS) do
	PLACES[class] = { frames = {}, medallions = {} }
end
Layouts.ASPECTS, Layouts.PLACES = ASPECTS, PLACES

Layouts.MEDALLIONS_RING, Layouts.MEDALLIONS_HUB_GAP, Layouts.CREST_MINIMAL = 150, 158, 0.6
Layouts.MEDALLIONS_SLOT = { size = 42, gap = 5, narrowGap = 3.5, floor = 33, [ASPECTS[1]] = 33.5 }
Layouts.MEDALLIONS_SIDE = { rows = 2, gap = 4, pad = 6, clear = 8 }
Layouts.MEDALLIONS_SLAB = { pad = 9, stripGap = 7, strip = 3, bottom = 3 }
Layouts.MEDALLIONS_UNITS = { frame = { 300, 58 }, mini = { 170, 34 }, cast = { 300, 20 }, lift = 26, reach = 12, medal = 86 + GAP, outboard = 12, stack = 46, castGap = 27, castStack = 9, powerReserve = 22, barClear = 1, clearFrom = 59 }
Layouts.MEDALLIONS_MEDALS = { ["unitframes.player"] = { side = -1, d = 86 }, ["unitframes.target"] = { side = 1, d = 86 }, ["unitframes.pet"] = { side = -1, d = 56 } }

function Layouts.MedallionsGroup(class)
	local slot = Layouts.MEDALLIONS_SLOT
	local size = slot[class] or slot.size
	local gap, columns = (slot[class] and slot.narrowGap or slot.gap) * size / slot.size, GRIDS["actionbars.bar1"].buttons
	return columns, 1, columns * size + (columns - 1) * gap, size, size, gap
end

Layouts.EXTRA_BAR_KINDS = { rows = true, beside = true, fives = true }
Layouts.FIVES_SIZE = { [ASPECTS[1]] = 64, wide = 50 }

local function FivesSocket(class)
	local _, _, _, _, cell, spacing = Layouts.MedallionsGroup(class)
	local button = GRIDS["actionbars.bar1"].size
	local size = Layouts.FIVES_SIZE[class] or Layouts.FIVES_SIZE.wide
	return size, cell * size / button, spacing * size / button
end

function Layouts.ExtraBarsMain(kind, class)
	if kind ~= "fives" then return end
	return { buttons = 5, rows = 1, perRow = 5, size = (FivesSocket(class)) }
end

function Layouts.ExtraBarsPreset(kind, class)
	if not Layouts.EXTRA_BAR_KINDS[kind] then return end
	if kind == "fives" then
		local _, size, gap = FivesSocket(class)
		return { enabled = true, buttons = 10, rows = 2, perRow = 5, size = size, spacing = gap, orientation = "HORIZONTAL", growth = "RIGHTUP", split = "off", showEmpty = true, backing = false }
	end
	local _, _, size, gap = Layouts.ActionBarGrid(class, "actionbars.bar1", nil, "medallions")
	if kind == "beside" then size, gap = size * 0.75, gap * 0.75 end
	return { enabled = true, buttons = kind == "rows" and 12 or 8, rows = kind == "rows" and 1 or 2, perRow = kind == "rows" and 12 or 4,
		size = size, spacing = gap, orientation = "HORIZONTAL", growth = "RIGHTDOWN", split = "off", showEmpty = true, backing = false }
end

Layouts.EXTRA_BAR_GROUPS = {
	["actionbars.bar4"] = "bars", ["actionbars.bar5"] = "bars",
	["unitframes.player"] = "units", ["unitframes.target"] = "units", ["unitframes.pet"] = "units",
	["unitframes.targettarget"] = "units", ["unitframes.focus"] = "units", ["unitframes.focustarget"] = "units",
	["unitframes.castbar.player"] = "casts", ["unitframes.castbar.target"] = "casts", ["combattext.player"] = "casts", ["unitframes.resource"] = "casts",
	["actionbars.pet"] = "sides", ["actionbars.stance"] = "sides", ["actionbars.bar3"] = "third", ["chat.main"] = "chat", ["qol.lootfeed"] = "chat",
}

local ROWS_LIFT_KEPT = { ["combattext.player"] = true, ["unitframes.focus"] = true, ["unitframes.focustarget"] = true }
local ROWS_TALLER = { ["unitframes.target"] = true, ["unitframes.targettarget"] = true, ["unitframes.castbar.player"] = true, ["unitframes.castbar.target"] = true }

function Layouts.ExtraBarsPlace(class, name, key)
	local group = Layouts.EXTRA_BAR_GROUPS[key]
	if not group then return end
	local kind = ns.Store.IsLoaded() and (ns.Store.Profile().ActionBars or {}).extraBarsApplied
	if not Layouts.EXTRA_BAR_KINDS[kind] then return end
	local fives = kind == "fives"
	if fives then kind = "rows" end
	if OWN[name] and Owned(name, "medallions") then
		if group ~= "bars" then return end
		local lower = key == "actionbars.bar4" and "actionbars.bar1" or "actionbars.bar2"
		local parent = Own(name, class, lower, "medallions")
		local _, tall = Layouts.ActionBarFootprint(class, lower, "medallions")
		local _, _, _, offset = OWN_KIT.Stack(name, class)
		return { anchor = "BOTTOM", x = parent.x, y = parent.y + tall + offset, attachTo = lower, side = "above", offset = offset }
	end
	if group == "third" then
		if kind == "beside" and class == ASPECTS[1] then return { anchor = "BOTTOM", x = -800, y = 470 } end
		return
	end
	local places = PLACES[class] and PLACES[class].medallions or {}
	local function Base(id) return places[id] or STYLES.medallions[name][id] or layouts[name][id] end
	local left, right = Base("actionbars.bar1"), Base("actionbars.bar2")
	local _, height = Layouts.ActionBarFootprint(class, "actionbars.bar1", "medallions")
	local _, _, _, gap = Layouts.ActionBarGrid(class, "actionbars.bar1", nil, "medallions")
	local slab, side = Layouts.MEDALLIONS_SLAB, Layouts.MEDALLIONS_SIDE
	if group == "bars" then
		local lower = key == "actionbars.bar4" and "actionbars.bar1" or "actionbars.bar2"
		local moved = Layouts.ActionBarPlace(class, name, lower, "medallions")
		local parent = moved or (key == "actionbars.bar4" and left or right)
		if fives then
			local saved = ns.Store.IsLoaded() and ns.Store.Layout()["medallions:" .. lower]
			local offset = gap * (type(saved) == "table" and tonumber(saved.scale) or 1)
			return { anchor = "BOTTOM", x = parent.x, y = parent.y + height + offset, attachTo = lower, side = "above", offset = offset }
		end
		local reach, tall = Layouts.ActionBarFootprint(class, lower, "medallions")
		local w, h = Layouts.ActionBarFootprint(class, key, "medallions")
		local sign = key == "actionbars.bar4" and -1 or 1
		if kind == "rows" and not moved and w <= reach then
			return { anchor = "BOTTOM", x = parent.x, y = parent.y + tall + gap, attachTo = lower, side = "above", offset = gap }
		end
		if kind == "rows" then
			local place = { anchor = "BOTTOM", x = parent.x - sign * (reach - w) / 2, y = parent.y + tall + gap, attachTo = lower, side = sign < 0 and "aboveRight" or "aboveLeft", offset = gap }
			if sign < 0 and w > reach then place.clear, place.clearPad, place.clearGap = "chat.main", slab.pad, gap end
			return place
		end
		local offset = 2 * slab.pad + gap
		local place = { anchor = "BOTTOM", x = parent.x + sign * (reach / 2 + offset + w / 2), y = parent.y + tall - h, attachTo = lower, side = sign < 0 and "leftTop" or "rightTop", offset = offset }
		if sign < 0 then place.clear, place.clearPad, place.clearGap = "chat.main", slab.pad, gap end
		return place
	end
	local base = Base(key)
	if fives then
		if key == "combattext.player" then return end
		local _, upper = Layouts.ActionBarFootprint(class, "actionbars.bar4", "medallions")
		local _, _, _, usual = Layouts.MedallionsGroup(class)
		height = upper + math.max(0, height - usual)
	elseif kind == "rows" and (group == "units" or group == "casts") and not ROWS_LIFT_KEPT[key] then
		local _, upper = Layouts.ActionBarFootprint(class, "actionbars.bar4", "medallions")
		local _, _, _, usual = Layouts.MedallionsGroup(class)
		height = height + math.max(0, upper - usual)
		if ROWS_TALLER[key] then
			local _, lowerRight = Layouts.ActionBarFootprint(class, "actionbars.bar2", "medallions")
			local _, upperRight = Layouts.ActionBarFootprint(class, "actionbars.bar5", "medallions")
			height = math.max(height, lowerRight + math.max(0, upperRight - usual))
		end
	end
	if kind == "rows" and group == "units" then
		return { anchor = base.anchor, x = base.x, y = base.y + height + gap + 2, width = base.width, height = base.height }
	elseif kind == "rows" and group == "casts" then
		return { anchor = base.anchor, x = base.x, y = base.y + height + gap, width = base.width, height = base.height }
	elseif kind == "rows" and not fives and group == "sides" and class ~= ASPECTS[1] then
		local w, h = Layouts.ActionBarFootprint(class, "actionbars.bar4", "medallions")
		if (ns.Store.Module("ActionBars").bar4 or {}).enabled == false or w <= (Layouts.ActionBarFootprint(class, "actionbars.bar1", "medallions")) then return end
		local lift = math.max(0, left.y + height + gap + h + slab.pad + side.clear + side.pad - Base("actionbars.pet").y)
		local moved = Layouts.ActionBarPlace(class, name, key, "medallions") or base
		local below = key == "actionbars.pet" and "actionbars.bar4" or "actionbars.pet"
		local pad = key == "actionbars.pet" and slab.pad + side.clear + side.pad or 2 * side.pad + side.clear
		return { anchor = base.anchor, x = moved.x, y = base.y + lift, clear = below, clearPad = pad, clearLive = true }
	elseif kind == "beside" and group == "sides" then
		local _, h = Layouts.ActionBarFootprint(class, "actionbars.bar5", "medallions")
		if class == ASPECTS[1] then
			local lift = math.max(h + side.pad, left.y + height + slab.pad + gap - layouts[name]["chat.main"].y)
			return { anchor = base.anchor, x = base.x - 12, y = base.y + lift }
		end
		local _, _, _, usual = Layouts.MedallionsGroup(class)
		local moved = Layouts.ActionBarPlace(class, name, key, "medallions") or base
		return { anchor = base.anchor, x = moved.x, y = base.y + h + side.pad + math.max(0, height - usual) }
	elseif kind == "beside" and class == ASPECTS[1] and group == "chat" then
		local chat = layouts[name]["chat.main"]
		local lift = math.max(0, left.y + height + slab.pad + gap - chat.y)
		return { anchor = base.anchor, x = base.x, y = base.y + lift }
	end
end

function Layouts.MedallionsSide(_, key)
	local grid, side = GRIDS[key], Layouts.MEDALLIONS_SIDE
	local columns = math.ceil(grid.buttons / side.rows)
	return side.rows, columns * grid.size + (columns - 1) * side.gap, side.rows * grid.size + (side.rows - 1) * side.gap
end

function Layouts.ActionBarPlace(class, name, key, style)
	style = style or ns.HudStyle.Current()
	local side = key == "actionbars.pet" or key == "actionbars.stance"
	if style ~= "medallions" or not SLAB_PLACED[key] or side and class == ASPECTS[1] or OWN[name] and Owned(name, style) then return end
	local bars = ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	local joined = Layouts.SlabJoined(bars)
	if not joined and key == "databars.xp" then return end
	local leftBar, rightBar = bars.bar1 or {}, bars.bar2 or {}
	local hub = Layouts.HubGap(class, bars)
	local close = (Layouts.MEDALLIONS_HUB_GAP - hub) / 2
	if joined and close == 0 and (leftBar.buttons or 12) == 12 and (rightBar.buttons or 12) == 12 and (leftBar.size or TRAY_BUTTON) == TRAY_BUTTON then return end
	local place = PLACES[class] and PLACES[class].medallions[key] or STYLES[style][name] and STYLES[style][name][key]
	if not place then return end
	local left = Layouts.ActionBarFootprint(class, "actionbars.bar1", style)
	local right = Layouts.ActionBarFootprint(class, "actionbars.bar2", style)
	local _, _, usual = Layouts.MedallionsGroup(class)
	if side then
		if left <= usual then return end
		return { anchor = place.anchor, x = place.x - (left - usual), y = place.y }
	end
	if not joined and (key == "actionbars.bar1" and left or right) <= usual then return end
	local x = key == "actionbars.bar1" and -(hub + left) / 2 or (hub + right) / 2
	if key == "databars.xp" then return { anchor = place.anchor, x = (right - left) / 2, y = place.y, width = left + right + hub, height = place.height } end
	return { anchor = place.anchor, x = x, y = place.y }
end

function Layouts.CrestRise(class, saved)
	saved = saved or ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	if saved.extraBarsApplied ~= "rows" and saved.extraBarsApplied ~= "fives" then return 0 end
	local _, _, _, gap = Layouts.ActionBarGrid(class, "actionbars.bar1", nil, "medallions")
	local rise = 0
	for _, key in ipairs({ "bar4", "bar5" }) do
		if (saved[key] or {}).enabled ~= false then
			local _, height = Layouts.ActionBarFootprint(class, "actionbars." .. key, "medallions")
			rise = math.max(rise, (height or 0) + gap)
		end
	end
	return rise
end

function Layouts.CrestPlace(class, name, saved)
	local own = OWN[name] and Owned(name)
	if own then return { anchor = "BOTTOM", x = 0, y = own.metrics.axis - Layouts.CrestSide(saved) / 2 } end
	local bar = Layouts.Place(layouts[name] and not OWN[name] and name or "DPS", "medallions", class, "actionbars.bar1")
	if Layouts.CrestFree(saved) then
		local _, tall = Layouts.ActionBarFootprint(class, "actionbars.bar1", "medallions")
		local margin = (Layouts.MEDALLIONS_HUB_GAP - Layouts.MEDALLIONS_RING) / 2
		return { anchor = "BOTTOM", x = 0, y = bar.y + tall + Layouts.CrestRise(class, saved) + Layouts.MEDALLIONS_SLAB.pad - margin }
	end
	local _, _, _, height = Layouts.MedallionsGroup(class)
	return { anchor = "BOTTOM", x = 0, y = bar.y + height - Layouts.CrestSide(saved) / 2 }
end

function Layouts.StyleSize(class, key, style)
	if key == "consumables.bar" then return Layouts.ConsumableFootprint(class, style) end
	if GRIDS[key] then return Layouts.ActionBarFootprint(class, key, style) end
end

function Layouts.BuildMedallions()
	Layouts.MEDALLIONS_UNITS.castGap = ns.Appearance.Readability("readableBars") and 27 or 22
	Layouts.MEDALLIONS_UNITS.castStack = ns.Appearance.Readability("readableBars") and 9 or 6
	local hub, slab = Layouts.MEDALLIONS_HUB_GAP, Layouts.MEDALLIONS_SLAB
	local unit = Layouts.MEDALLIONS_UNITS
	local sets = {}
	for _, class in ipairs(ASPECTS) do
		local _, _, width, height = Layouts.MedallionsGroup(class)
		local baseline = math.max(TRAY_BAR1_Y, EDGE + Layouts.MEDALLIONS_RING / 2 + 6 - height)
		local top, strip = baseline + height, baseline - slab.stripGap - slab.strip
		local side = Layouts.MEDALLIONS_SIDE
		local ends = hub / 2 + width + slab.pad + side.clear + side.pad
		local _, petW, petH = Layouts.MedallionsSide(class, "actionbars.pet")
		local sideY = strip - slab.bottom + side.pad - 2 * TIGHT
		if class == ASPECTS[1] then sideY = DPS["meters.damage"].y + DAMAGE_H + GAP + 3 * side.pad end
		local petBar = { anchor = "BOTTOM", x = -(ends + petW / 2 - (class == ASPECTS[1] and petH - GAP - TIGHT + side.pad + 1 or 0)), y = sideY }
		local stanceBar = { anchor = "BOTTOM", x = petBar.x, y = sideY + petH + 2 * side.pad + side.clear }
		local frame, tot, pet, cast = unit.frame, unit.mini, unit.mini, unit.cast
		local focus, boss = layouts.DPS["unitframes.focus"], layouts.DPS["unitframes.boss"]
		local focusSize = { 220 * MOCK_PX, 64 * MOCK_PX }
		local focusY = math.max(focus.y, layouts.DPS["cooldowns.bars"].y + math.max(select(2, ElementSize("cooldowns.bars")), select(2, ElementSize("cooldowns.buffs"))) + NEAR + 3 * TIGHT + tot[2])
		local row, reach = top + slab.pad + unit.lift, Layouts.MEDALLIONS_RING / 2 + unit.reach
		local castY = top + Layouts.MEDALLIONS_RING / 2 + unit.castGap
		local petX, miniY = reach + frame[1] + unit.medal + unit.outboard + pet[1] / 2, row + (frame[2] - pet[2]) / 2 + 2 * TIGHT
		if class == ASPECTS[1] then
			petX, miniY = reach + frame[1] - pet[1] / 2, row + frame[2] + unit.stack + 96
		end
		petX = math.min(petX, -stanceBar.x - petW / 2 - side.pad - GAP - pet[1] / 2 - Layouts.MEDALLIONS_MEDALS["unitframes.pet"].d / 2)
		local totX = petX
		local function At(anchor, x, y, size)
			return { anchor = anchor, x = x, y = y, width = size[1], height = size[2] }
		end
		sets[class] = {
			["minimap.main"] = { anchor = "TOPRIGHT", x = -(EDGE + 10), y = -(EDGE + 30) },
			["auras.buffs"] = { anchor = "TOPRIGHT", x = -(AURAS_X + 16), y = -RAIL_EDGE },
			["auras.debuffs"] = { anchor = "TOPRIGHT", x = -(AURAS_X + 16), y = -DEBUFFS_Y },
			["auras.extraBuffs"] = { anchor = "TOPRIGHT", x = -(AURAS_X + 16), y = DPS["auras.extraBuffs"].y },
			["auras.extraDebuffs"] = { anchor = "TOPRIGHT", x = -(AURAS_X + 16), y = DPS["auras.extraDebuffs"].y },
			["actionbars.bar3"] = { anchor = "BOTTOM", x = -(0.2 * HEIGHT * (ns.Scale.CANVAS[class] or class:match("%d+") / 9) + GridSize("actionbars.bar3") / 2 + slab.pad + side.clear), y = 378 + side.clear },
			["actionbars.bar1"] = { anchor = "BOTTOM", x = -(hub / 2 + width / 2), y = baseline },
			["actionbars.bar2"] = { anchor = "BOTTOM", x = hub / 2 + width / 2, y = baseline },
			["actionbars.pet"] = petBar,
			["actionbars.stance"] = stanceBar,
			["databars.xp"] = At("BOTTOM", 0, strip, { 2 * width + hub, slab.strip }),
			["databars.rep"] = { anchor = "BOTTOM", x = -220, y = DPS["databars.rep"].y },
			["databars.honor"] = { anchor = "BOTTOM", x = 220, y = DPS["databars.honor"].y },
			["unitframes.player"] = At("BOTTOM", -(reach + frame[1] / 2), row, frame),
			["unitframes.target"] = At("BOTTOM", reach + frame[1] / 2, row, frame),
			["unitframes.targettarget"] = At("BOTTOM", totX, miniY, tot),
			["unitframes.resource"] = At("BOTTOM", 0, castY - 22, { 120, 14 }),
			["unitframes.castbar.player"] = At("BOTTOM", 0, castY, cast),
			["unitframes.castbar.target"] = At("BOTTOM", 0, castY + cast[2] + unit.castStack, cast),
			["combattext.player"] = At("BOTTOM", 0, castY + 410, { 160, 80 }),
			["unitframes.pet"] = At("BOTTOM", -petX, miniY, pet),
			["unitframes.focus"] = At(focus.anchor, focus.x, focusY, focusSize),
			["unitframes.focustarget"] = At(focus.anchor, focus.x - (focusSize[1] - tot[1]) / 2, focusY - TIGHT - tot[2], tot),
			["unitframes.boss"] = At(boss.anchor, boss.x - 2 * GAP, boss.y - 24, { 280 * MOCK_PX, (5 * 60 + 24) * MOCK_PX }),
		}
		for key, medal in pairs(Layouts.MEDALLIONS_MEDALS) do
			local place = sets[class][key]
			place.insets = { medal.side < 0 and medal.d + ns.Tokens.Size("gapMedium") or 2, medal.side > 0 and medal.d + ns.Tokens.Size("gapMedium") or 2, unit.powerReserve, (medal.d - place.height) / 2 + ns.Tokens.Size("gapMedium") }
		end
		sets[class]["unitframes.boss"].insets = { 2, 40, 12, 12 }
	end
	for _, name in ipairs(NAMES) do
		STYLES.medallions[name] = {}
		for key, place in pairs(sets[ASPECTS[1]]) do
			if key ~= "unitframes.resource" then STYLES.medallions[name][key] = place end
		end
	end
	for _, class in ipairs(ASPECTS) do
		for key, place in pairs(sets[class]) do
			if class ~= ASPECTS[1] or key == "unitframes.resource" then PLACES[class].medallions[key] = place end
		end
	end
	OWN_KIT.Build()
end
Layouts.BuildMedallions()

function Layouts.DisplayInsets(key, height, anchor)
	local element = byKey[key]
	local style, name, class = ns.HudStyle.Current(), ns.Layout.Setting("preset"), ns.Scale.Aspect()
	local place = OWN[name] and Own(name, class, key, style) or PLACES[class] and PLACES[class][style] and PLACES[class][style][key]
	place = place or STYLES[style] and STYLES[style][name] and STYLES[style][name][key]
	local inset = place and place.insets or element.insets
	local l, r, b, t = inset and inset[1] or 0, inset and inset[2] or 0, inset and inset[3] or 0, inset and inset[4] or 0
	if Layouts.DataBarBelowDock(name, key, class, style) then b = math.max(0, b - Layouts.DockBand()) end
	if place and place.height then t = math.max(0, t + (place.height - height) / 2) end
	local reserve = not (place and place.width) and element.reserve
	if reserve then
		local fx, fy = ns.Layout.Geometry.Fraction(anchor)
		local ew, eh = math.max(0, reserve[1] - element.width), math.max(0, reserve[2] - element.height)
		l, r = math.max(l, ew * fx - (reserve[3] or 0)), math.max(r, ew * (1 - fx) + (reserve[3] or 0))
		b, t = math.max(b, eh * fy - (reserve[4] or 0)), math.max(t, eh * (1 - fy) + (reserve[4] or 0))
	end
	return l, r, b, t
end

function Layouts.RailStack(class, name, key)
	local bars = ns.Store.IsLoaded() and ns.Store.Module("ActionBars")
	local base = layouts[name] and layouts[name]["actionbars.bar4"]
	if not (bars and base) or not Layouts.EXTRA_BAR_KINDS[bars.extraBarsApplied] then return end
	local w4, h4 = Layouts.ActionBarFootprint(class, "actionbars.bar4", "frames")
	local w5, h5 = Layouts.ActionBarFootprint(class, "actionbars.bar5", "frames")
	if bars.bar4.enabled == false then w4, h4 = 0, -RAIL_PITCH end
	local y = base.y
	if math.max(w4, w5) > 3 * RAIL_COLUMN - RAIL_PITCH then y = math.max(y, y + RAIL_BARS_H - h4 - RAIL_PITCH - h5) end
	if key == "actionbars.bar5" then y = y + h4 + RAIL_PITCH end
	return { anchor = base.anchor, x = base.x, y = y }
end

function Layouts.TraySides(class, name, key)
	local bars = ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	local base = layouts[name] and layouts[name][key]
	if not base then return end
	local width = 0
	for _, bar in ipairs({ "bar1", "bar2" }) do
		if (bars[bar] or {}).enabled ~= false then width = math.max(width, (Layouts.ActionBarFootprint(class, "actionbars." .. bar, "frames"))) end
	end
	local push = width / 2 + (bars.useTray ~= false and TRAY_PAD or 0) - TRAY_WIDTH / 2
	if push <= 0 then return end
	return { anchor = base.anchor, x = base.x + (base.x < 0 and -push or push), y = base.y }
end

function Layouts.Aspect(class, style, name, key)
	if OWN[name] then
		local own = Own(name, class, key, style)
		if own then return own end
	end
	if key == "unitframes.resource" and (style == "medallions" or style == "frames" and ns.HudStyle.Current() == "medallions") then
		return Layouts.ExtraBarsPlace(class, name, key) or PLACES[class].medallions[key] or STYLES.medallions[name][key]
	end
	if key == STORY_KEYS.quests and (style == "medallions" or style == "frames" and ns.HudStyle and ns.HudStyle.Current() == "medallions") then
		local slot = slots[name]
		return { anchor = slot.anchor, x = slot.x - slot.width - GAP, y = slot.y - GAP - (Layouts.MinimapCrest() and (ns.Store.Module("Minimap").frame == "ring" and 36 or 26) or 0) }
	end
	if (key == "minimap.main" or key:match("^auras%."))
		and (style == "medallions" or style == "frames" and ns.HudStyle and ns.HudStyle.Current() == "medallions") and Layouts.MinimapCrest() then
		if style == "medallions" and key == "minimap.main" then return Layouts.Style(name, key, style) end
		local base = key:match("^auras%.") and layouts[name][key]
		if base then
			return { anchor = base.anchor, x = base.x - math.ceil(Layouts.CREST_GROW - AURA_MAP_GAP), y = base.y }
		end
	end
	local extra = style == "medallions" and Layouts.ExtraBarsPlace(class, name, key)
	if extra then return extra end
	if style == "frames" and (key == "actionbars.bar4" or key == "actionbars.bar5") then
		local stacked = Layouts.RailStack(class, name, key)
		if stacked then return stacked end
	end
	local sides = style == "frames" and (key == "actionbars.pet" or key == "actionbars.stance") and Layouts.TraySides(class, name, key)
	if sides then return sides end
	local bar = SLAB_PLACED[key] and Layouts.ActionBarPlace(class, name, key, style)
	if bar then return bar end
	if key == "actionbars.bar3" and not Layouts.ThirdBarFinished() then return Layouts.LegacyThirdBar() end
	local attached = Layouts.Attached(name, key, class, style)
	if attached then
		return attached
	end
	local styled = style ~= "frames" and Layouts.Style(name, key, style) ~= nil
	local set = PLACES[class] and PLACES[class][styled and style or "frames"]
	local position = set and set[key]
	if position and position.anchor and position.x and position.y then
		local place = copy(position)
		place.width, place.height = position.width, position.height
		if Layouts.DataBarBelowDock(name, key, class, style) then place.y = place.y - Layouts.DockBand() end
		return place
	end
end

local function AttachedOn(cooldown)
	local store = ns.Store
	local on = not (store and store.IsLoaded()) or store.Module(cooldown and "Cooldowns" or "Meters")[cooldown and "attached" or "swing"]
	if not cooldown and type(on) == "table" then on = on.attached end
	return on ~= false
end

function Layouts.Attached(name, key, class, style)
	style = style or ns.HudStyle.Current()
	if not layouts[name] or not byKey[key] or not (style == "frames" or STYLES[style]) then return nil end
	if OWN[name] then
		local own = Own(name, class, key, style)
		if own then return own end
	end
	if key == "consumables.bar" then
		local w, h = Layouts.ConsumableFootprint(class, style, true)
		local player = Layouts.Aspect(class, style, name, "unitframes.player") or Layouts.Style(name, "unitframes.player", style) or layouts[name]["unitframes.player"]
		local pw, ph = player.width or COLUMN, player.height or 77.5
		local reserve = style == "medallions" and 43 or 131.5
		local x, y = player.x - pw / 2 - reserve - 8 - w / 2, math.max(219, player.y + (ph - h) / 2)
		if style == "medallions" then
			y = player.y + ph + Layouts.MEDALLIONS_UNITS.stack + Layouts.MEDALLIONS_UNITS.mini[2] + (class == "16:9" and 158 or 22) - h
			if class ~= "16:9" then
				if ns.Store.IsLoaded() and ns.Store.Module("ActionBars").extraBarsApplied == "beside" then y = y + 72 end
			else
				local third = ns.Store.IsLoaded() and ns.Store.Module("ActionBars").bar3
				if third and third.enabled then x, y = -480, player.y + 447 end
			end
		end
		w, h = Layouts.ConsumableFootprint(class, style)
		return { anchor = "BOTTOM", x = x, y = y, width = w, height = h }
	end
	local cooldown = key:match("^cooldowns%.") ~= nil
	local swing = key == "meters.swing"
	if not (cooldown or swing) then return nil end
	if not AttachedOn(cooldown) then
		local old = Layouts.Previous(style, name, key, class)
		return { anchor = old.anchor, x = old.x, y = old.y, width = swing and 260 or nil, height = swing and 8 or nil }
	end
	local places = STYLES[style] and STYLES[style][name] or layouts[name]
	local cast = PLACES[class] and PLACES[class][style] and PLACES[class][style]["unitframes.castbar.player"] or places["unitframes.castbar.player"]
	local x, y = 0
	if style == "medallions" then
		local player = Layouts.ExtraBarsPlace(class, name, "unitframes.player") or PLACES[class] and PLACES[class][style]["unitframes.player"] or places["unitframes.player"]
		local base = player.y + player.height + Layouts.MEDALLIONS_UNITS.stack + Layouts.MEDALLIONS_UNITS.mini[2] + 24
		cast = Layouts.ExtraBarsPlace(class, name, "unitframes.castbar.player") or cast
		y = cast.y + 2 * (cast.height or Layouts.MEDALLIONS_UNITS.cast[2]) + Layouts.MEDALLIONS_UNITS.castStack + 8 + (key == "cooldowns.buffs" and 192 or key == "cooldowns.utility" and 96 or 0)
		if key == "cooldowns.bars" then x, y = 300, base + 2 * (CENTRE_BUTTON + CENTRE_GAP) + 8 end
		if swing then
			y = base + 4
			x = -((cast.width or 300) / 2 + 220 / 2 + 8)
		end
	else
		y = cast.y - CENTRE_BUTTON - 12
		if key == "cooldowns.utility" then x = (12 * CENTRE_BUTTON + 11 * CENTRE_GAP + UTILITY) / 2 + 8 end
		if key == "cooldowns.buffs" then x = -(12 * CENTRE_BUTTON + 11 * CENTRE_GAP + 182.6) / 2 - 8 end
		if key == "cooldowns.bars" then x = -(12 * CENTRE_BUTTON + 11 * CENTRE_GAP + TRACKED) / 2 - 182.6 - 64 end
		if swing then
			y = layouts[name]["unitframes.resource"].y + 14 + 8
		end
	end
	local width, height
	if swing then
		width, height = style == "medallions" and 220 or 260, 14
	end
	return { anchor = "BOTTOM", x = x, y = y, width = width, height = height }
end

function Layouts.Previous(style, name, key, class)
	local specific = PLACES[class] and PLACES[class][style] and PLACES[class][style][key]
	local themed = STYLES[style] and STYLES[style][name] and STYLES[style][name][key]
	local place = specific or themed or layouts[name][key]
	return { anchor = place.anchor, x = place.x, y = place.y, width = place.width, height = place.height }
end

OWN_KIT.mapKeys = { "minimap.main", "auras.buffs", "auras.debuffs", "auras.extraBuffs", "auras.extraDebuffs", STORY_KEYS.quests }
OWN_KIT.ownMapKeys = { "minimap.main", "auras.buffs", "auras.debuffs", "auras.extraBuffs", "auras.extraDebuffs", STORY_KEYS.quests, "meters.damage", "meters.threat" }

ns.Callbacks.Register("SettingChanged", "AttachedHUD", function(_, module, key)
	if not (module == "Cooldowns" and key == "attached" or module == "Meters" and key == "swing.attached" or module == "Minimap" and (key == "frame" or key == "enabled")) then return end
	local at = Setup.EditMode and Setup.EditMode.Epoch()
	ns.Combat.Queue(function()
		for _, element in ipairs(ELEMENTS) do
			if element.key:match("^cooldowns%.") or element.key == "meters.swing" then
				ns.Layout.Remeasure(element.key)
			end
		end
		local name = ns.Layout.Setting("preset")
		if module == "Minimap" then
			KstyleUIDB.scaleCache = nil
			local own = OWN[name] and Owned(name)
			for _, affected in ipairs(own and OWN_KIT.ownMapKeys or OWN_KIT.mapKeys) do
				if own then
					ns.Layout.Refresh(affected)
				else
					ns.Layout.RemeasureAfterDefaultSizeChange(affected)
				end
			end
			ns.Widgets.RestyleAll()
		end
		if at and Setup.EditMode.Epoch() == at and Setup.EditMode.ActiveName() == name then
			Setup.EditMode.Restyle(name, Setup.Story(name, Setup.GuideLoaded()))
		end
	end)
end)

do
local BANDED = { ["groupframes.party"] = true, ["groupframes.raid"] = true, ["unitframes.boss"] = true, ["actionbars.possess"] = true, [STORY_KEYS.guide] = true }
local SIDES = { TOPLEFT = 1, LEFT = 1, BOTTOMLEFT = 1, TOPRIGHT = -1, RIGHT = -1, BOTTOMRIGHT = -1 }

function Layouts.Band(key, anchor, x, band)
	if not BANDED[key] or type(band) ~= "number" or type(x) ~= "number" then
		return x
	end
	return x + (SIDES[anchor] or 0) * band
end
end

function Layouts.SlabLifts(key)
	local group, cooldown = Layouts.EXTRA_BAR_GROUPS[key], key:match("^cooldowns%.") ~= nil
	return (group == "units" or group == "casts") and not ROWS_LIFT_KEPT[key] or (cooldown or key == "meters.swing") and AttachedOn(cooldown)
end

local drawn = {}
local CREST_COLUMN = { ["unitframes.resource"] = true, ["unitframes.castbar.player"] = true, ["unitframes.castbar.target"] = true, ["cooldowns.essential"] = true, ["cooldowns.utility"] = true, ["cooldowns.buffs"] = true }

local function SlabReach(class, key, live)
	if not Layouts.SlabLifts(key) then return 0 end
	local slab, units = Layouts.MEDALLIONS_SLAB, Layouts.MEDALLIONS_UNITS
	local held = live and InCombatLockdown()
	local size, on, game = drawn.size, drawn.on, drawn.game
	if not (held and size) then
		local _, _, _, _, saved, cfg, grid = Layouts.ActionBarGrid(class, "actionbars.bar1", nil, "medallions")
		size = cfg.size or grid.size
		on = saved.enabled == true and Layouts.SlabJoined(saved) and saved.extraBarsApplied ~= "rows" and saved.extraBarsApplied ~= "fives" and not (cfg.enabled == false and (saved.bar2 or {}).enabled == false)
		game = ns.Scale.IsGame()
		if live then drawn.size, drawn.on, drawn.game = size, on, game end
	end
	if not on then return 0 end
	local _, _, _, usual, cell = Layouts.MedallionsGroup(class)
	local grow = cell * size / GRIDS["actionbars.bar1"].size - usual
	if CREST_COLUMN[key] then return math.max(0, grow) end
	if size <= units.clearFrom and not game then return 0 end
	local over = grow - (slab.pad + units.lift - units.powerReserve)
	return over > -units.barClear and over + units.barClear or 0
end

function Layouts.BarLift(class, key, style, live, name)
	style = style or ns.HudStyle.Current()
	if OWN[name] and Owned(name, style) then return 0 end
	local above = key ~= "unitframes.boss" and (key:match("^unitframes%.") or key:match("^cooldowns%.") or key == "meters.swing" or key == "combattext.player")
	if not (above or key == "actionbars.bar2" and style ~= "medallions") then return 0 end
	local grow = style ~= "medallions" and ns.HudStyle.Current() ~= "medallions" and key ~= "unitframes.focus" and key ~= "unitframes.focustarget"
	local function Extra(bar)
		local count, rows, size, gap, saved, cfg, grid, _, perRow = Layouts.ActionBarGrid(class, bar, nil, style)
		if cfg.enabled == false then return 0 end
		local grouped = style == "medallions" and Layouts.SlabJoined(saved)
		rows = select(2, Layouts.BarShape(count, perRow, rows, not grouped and cfg.orientation or nil))
		return (rows - 1) * (size + gap) + (grow and math.max(0, size - grid.size) or 0)
	end
	local first, second = Extra("actionbars.bar1"), Extra("actionbars.bar2")
	if style == "medallions" then
		local free, rise = drawn.free, drawn.rise
		if not (live and InCombatLockdown() and free ~= nil) then
			local upper = ns.Store.IsLoaded() and (ns.Store.Module("ActionBars") or {}).extraBarsApplied
			local _, tall = Layouts.ActionBarFootprint(class, "actionbars.bar1", style)
			free = Layouts.CrestFree()
			rise = free and upper ~= "rows" and upper ~= "fives" and (tall or 0) - select(4, Layouts.MedallionsGroup(class)) or 0
			if live then drawn.free, drawn.rise = free, rise end
		end
		local crest, reach = Layouts.CrestLift(key, free), SlabReach(class, key, live)
		if crest > 0 then reach = math.max(reach, rise) end
		return math.max(first, second, reach) + crest
	end
	return above and first + second or first
end

local FREE_COLUMN = { ["unitframes.castbar.player"] = true, ["unitframes.castbar.target"] = true, ["unitframes.resource"] = true,
	["cooldowns.essential"] = true, ["cooldowns.utility"] = true, ["cooldowns.buffs"] = true, ["cooldowns.bars"] = true, ["meters.swing"] = true }

function Layouts.CrestLift(key, free)
	local fives = key == "combattext.player" and ns.Store.IsLoaded() and (ns.Store.Module("ActionBars") or {}).extraBarsApplied == "fives"
	if free == nil then free = Layouts.CrestFree() end
	if not ((FREE_COLUMN[key] or fives) and free) then return 0 end
	return Layouts.MEDALLIONS_RING / 2 + Layouts.MEDALLIONS_SLAB.pad
end

function Layouts.LiftSetting(module, key)
	local field = module == "ActionBars" and key:match("^bar[12]%.(.+)$")
	if module == "Crest" then return key == "placement" or key == "look" end
	return module == "ActionBars" and (key == "enabled" or key == "crest" or key == "slabApplied" or key == "useTray" or key == "trayColumn" or field == "rows" or field == "perRow" or field == "orientation" or field == "buttons" or field == "size" or field == "spacing" or field == "split" or field == "enabled") or OWN_KIT.Moves(module, key)
end

function Layouts.Place(name, style, class, key, band, lift)
	local base = layouts[name] and layouts[name][key]
	if not base then
		return nil
	end
	local place = Layouts.Aspect(class, style, name, key) or Layouts.Style(name, key, style) or base
	return { anchor = place.anchor, x = Layouts.Band(key, place.anchor, place.x, band), y = place.y + Layouts.BarLift(class, key, lift or style, nil, style ~= "frames" and name or nil) }
end

function Layouts.Positions(name, style, class, band, lift)
	local out = Layouts.Get(name)
	for key, position in pairs(out or {}) do
		local place = Layouts.Place(name, style, class, key, band, lift)
		position.anchor, position.x, position.y = place.anchor, place.x, place.y
	end
	if out and Layouts.DataBarHeight(style) then out["databars.strip"] = { anchor = "TOP", x = 0, y = 0 } end
	local dock = out and Layouts.DataBarDock(name, class, style)
	if dock then out["databars.strip"] = dock end
	return out
end

function Layouts.Diagram(name)
	local own = type(name) == "string" and OWN[name]
	if not own then return Layouts.Get(name), nil end
	return Layouts.Positions(name, own.style, ASPECTS[1]), own.style
end

function Layouts.StyleKeys(name, style)
	style = style or ns.HudStyle.Current()
	local out = {}
	for key in pairs(STYLES[style] and STYLES[style][name] or {}) do
		out[#out + 1] = key
	end
	table.sort(out)
	return out
end

local LEGACY = {
	DPS = {
		["unitframes.player"] = { "BOTTOM", 0, 118 },
		["unitframes.pet"] = { "BOTTOM", -317, 176 },
		["unitframes.resource"] = { "BOTTOM", 0, 204 },
		["cooldowns.essential"] = { "BOTTOM", 0, 226 },
		["cooldowns.utility"] = { "BOTTOM", 248, 226 },
		["cooldowns.buffs"] = { "BOTTOM", -260.5, 226 },
		["cooldowns.bars"] = { "BOTTOM", -260.5, 264 },
		["meters.swing"] = { "BOTTOM", 0, 276 },
		["unitframes.target"] = { "TOP", 0, -630 },
		["unitframes.focus"] = { "BOTTOM", -357, 338 },
		["unitframes.focustarget"] = { "BOTTOM", -397, 312 },
		["unitframes.targettarget"] = { "BOTTOM", 317, 428 },
		["unitframes.castbar.player"] = { "BOTTOM", 0, 512 },
		["unitframes.castbar.target"] = { "BOTTOM", 0, 550 },
		["unitframes.boss"] = { "BOTTOMRIGHT", -362, 662 },
		["combattext.player"] = { "BOTTOM", 376, 466 },
		["actionbars.bar2"] = { "TOPLEFT", 362, -28 },
		["actionbars.bar5"] = { "TOPLEFT", 403, -28 },
		["actionbars.bar6"] = { "TOPLEFT", 444, -28 },
		["actionbars.bar3"] = { "TOPLEFT", 485, -28 },
		["actionbars.bar4"] = { "TOPLEFT", 526, -28 },
	},
	Tank = {
		["meters.threat"] = { "BOTTOM", 357, 312 },
	},
	Healer = {
		["groupframes.party"] = { "BOTTOM", -311, 466 },
		["groupframes.raid"] = { "BOTTOM", -311, 466 },
		["combattext.player"] = { "BOTTOM", 232, 466 },
		["unitframes.boss"] = { "TOPLEFT", 28, -28 },
		["actionbars.bar2"] = { "TOPRIGHT", -362, -533 },
		["actionbars.bar3"] = { "TOPRIGHT", -362, -28 },
		["actionbars.bar4"] = { "TOPRIGHT", -403, -28 },
		["actionbars.bar5"] = { "TOPRIGHT", -444, -28 },
		["actionbars.bar6"] = { "TOPRIGHT", -485, -28 },
	},
	Birg = {},
}

local function Legacy(name, key)
	return LEGACY[name][key] or LEGACY.DPS[key]
end

local function At(entry, place)
	return entry.anchor == place[1] and type(entry.x) == "number" and type(entry.y) == "number"
		and math.abs(entry.x - place[2]) < 0.01 and math.abs(entry.y - place[3]) < 0.01
end

local function Whole(key, entry)
	local old = LEGACY.DPS[key]
	if not old then
		local now = layouts.DPS[key]
		old = { now.anchor, now.x, now.y }
	end
	local x, y = entry.x, entry.y
	if x == nil then
		x = old[2]
	end
	if y == nil then
		y = old[3]
	end
	return { anchor = entry.anchor or old[1], x = x, y = y }
end

function Layouts.Upgrade(saved, preset, rootHeight)
	if type(saved) ~= "table" then
		return 0
	end
	local order = { "DPS", "Tank", "Healer" }
	if layouts[preset] then
		table.insert(order, 1, preset)
	end
	local moved = 0
	for key, entry in pairs(saved) do
		if type(entry) == "table" and layouts.DPS[key] then
			local whole = Whole(key, entry)
			for _, name in ipairs(order) do
				local place = Legacy(name, key)
				if place and At(whole, place) then
					local now = Layouts.Get(name, rootHeight)[key]
					entry.anchor, entry.x, entry.y = now.anchor, now.x, now.y
					moved = moved + 1
					break
				end
			end
		end
	end
	return moved
end

local CENTRE_V9 = {
	["unitframes.player"] = { "BOTTOM", 0, 200, 490, 80 },
	["unitframes.target"] = { "TOP", 0, -742.5, 490, 84 },
	["unitframes.resource"] = { "BOTTOM", 0, 286, 120, 14 },
	["unitframes.castbar.player"] = { "BOTTOM", 0, 602, 272, 30 },
	["cooldowns.essential"] = { "BOTTOM", 0, 308, 243, 38 },
	["cooldowns.utility"] = { "BOTTOM", 218, 308, 161, 38 },
	["cooldowns.buffs"] = { "BOTTOM", -259, 308, 243, 38 },
	["cooldowns.bars"] = { "BOTTOM", -259, 354, 243, 43 },
	["meters.swing"] = { "BOTTOM", 0, 352, 260, 8 },
	["actionbars.bar1"] = { "BOTTOM", 0, 68, 489, 38 },
	["actionbars.bar2"] = { "BOTTOM", 0, 109, 489, 38 },
	["actionbars.bar3"] = { "BOTTOM", 0, 150, 489, 38 },
	["databars.xp"] = { "BOTTOM", 0, 52, 489, 4 },
}

function Layouts.UpgradeCentre(saved, rootHeight)
	if type(saved) ~= "table" then
		return
	end
	for key, old in pairs(CENTRE_V9) do
		local entry = saved[key]
		if type(entry) == "table" then
			local y = old[3] + (key == "unitframes.target" and Lift(rootHeight) or 0)
			local anchor = entry.anchor or old[1]
			local x = entry.x == nil and old[2] or entry.x
			local ey = entry.y == nil and y or entry.y
			if anchor == old[1] and type(x) == "number" and type(ey) == "number"
				and math.abs(x - old[2]) < 0.01 and math.abs(ey - y) < 0.01 then
				local now = layouts.DPS[key]
				entry.anchor, entry.x, entry.y = now.anchor, now.x, now.y
			elseif entry.anchor ~= nil or entry.x ~= nil or entry.y ~= nil then
				entry.anchor, entry.x, entry.y = anchor, x, ey
			end
			if entry.width == old[4] then
				entry.width = nil
			end
			if entry.height == old[5] then
				entry.height = nil
			end
		end
	end
end

function Layouts.StripDocked(style)
	local strip = ns.Store.IsLoaded() and ns.Store.Module("DataBars").strip
	if not strip or strip.enabled == false then return false end
	return strip.placement == "dock" or style == "medallions" and strip.placement == "top"
end

function Layouts.DataBarDock(name, class, style)
	style = style or (ns.HudStyle and ns.HudStyle.Current() or "frames")
	if not Layouts.StripDocked(style) then return nil end
	name = name or ns.Layout.Setting("preset")
	local xp = Layouts.Aspect(class or ns.Scale.Aspect(), style, name, "databars.xp") or Layouts.Style(name, "databars.xp", style) or layouts[name]["databars.xp"]
	return { anchor = xp.anchor, x = xp.x, y = xp.y - Layouts.DOCK_DROP, width = xp.width or COLUMN, height = 12 }
end

local function StripField(field, style)
	return ns.Layout.SavedField("databars.strip", field, style)
end

local function Offset(value)
	return value and math.abs(value) >= 1e-6 and value or 0
end

function Layouts.DataBarHeight(style)
	style = style or (ns.HudStyle and ns.HudStyle.Current() or "frames")
	if style == "medallions" then return nil end
	local bars = ns.Store.IsLoaded() and ns.Store.Module("DataBars") or {}
	local strip = bars.strip or {}
	if strip.placement == "rail" or strip.placement == "dock" then return nil end
	local height = strip.height
	if type(height) ~= "number" or height ~= height then height = 14 end
	return math.max(12, math.min(32, height))
end

function Layouts.DataBarPosition(style)
	style = style or (ns.HudStyle and ns.HudStyle.Current() or "frames")
	return {
		anchor = StripField("anchor", style) or "TOP",
		x = Offset(StripField("x", style)), y = Offset(StripField("y", style)),
		width = StripField("width", style), height = StripField("height", style), shown = StripField("shown", style),
	}
end

function Layouts.TopInset(style, enabled, position)
	local height = Layouts.DataBarHeight(style)
	if not height then return 0 end
	local bars = ns.Store.IsLoaded() and ns.Store.Module("DataBars") or {}
	if enabled then
		if enabled["databars.strip"] == false then return 0 end
	elseif bars.enabled ~= true or (bars.strip or {}).enabled == false then
		return 0
	end
	position = position or Layouts.DataBarPosition(style)
	if position.anchor ~= "TOP" or math.abs(position.x) >= 1e-6 or math.abs(position.y) >= 1e-6 or position.shown == "never" then return 0 end
	height = position.height or height
	return height <= 14 and 0 or math.max(0, height + 6 - 16)
end

function Layouts.Rect(element, position, rootWidth, rootHeight, style)
	local point = OFFSETS[position.anchor] or OFFSETS.CENTER
	local fx, fy = point[1], point[2]
	local width, height = element.width, element.height
	if element.key == "databars.strip" then
		local dock = Layouts.DataBarDock(nil, nil, style)
		if dock then width, height = position.width or dock.width, position.height or dock.height end
	end
	if element.key == "databars.strip" and Layouts.DataBarHeight(style) then
		width, height = position.width or rootWidth, position.height or Layouts.DataBarHeight(style)
	end
	local left = rootWidth * fx + position.x - width * fx + (element.offsetX or 0)
	local inset = element.key ~= "databars.strip" and position.anchor:match("^TOP") and Layouts.TopInset(style) or 0
	local bottom = rootHeight * fy + position.y - inset - height * fy + (element.offsetY or 0)
	return left, bottom, left + width, bottom + height
end

local function Positive(value)
	if issecretvalue and issecretvalue(value) then
		return false
	end
	return type(value) == "number" and value == value and value > 0 and value < math.huge
end

function Layouts.Enabled(name, profile)
	local enabled = {}
	for _, element in ipairs(ELEMENTS) do
		local key = element.key
		local on = Layouts.Shown(name, key) ~= false
		local section = profile and profile[element.module]
		if profile then
			on = type(section) == "table" and section.enabled == true
			if on then
				local id = key:match("^[^.]+%.(.+)$")
				local cast = id:match("^castbar%.(.+)$")
				local entry = section[key == "consumables.bar" and "consumables" or cast or id]
				if element.module == "Meters" and (id == "damage" or id == "threat") and section.followRole then
					local role = ns.Specialization.Role()
					local choice = section.roles and section.roles[role] or (role == "TANK" and "threat" or "damage")
					on = choice == "both" or choice == id
				elseif key == "databars.strip2" then
					on = type(section.strip) == "table" and section.strip.second == true
				elseif cast then
					on = type(entry) == "table" and entry.castbar ~= false
					if on and entry.enabled ~= false then
						on = entry.style == "plate" or (cast == "player" and entry.style == "column")
					end
				elseif type(entry) == "table" then
					on = entry.enabled ~= false and entry.shown ~= false
				elseif key == "qol.lootfeed" then
					on = section.lootFeed ~= false
				else
					on = Layouts.Shown(name, key) ~= false
				end
				if element.module == "Meters" and id == "damage" and type(entry) == "table" and entry.mode == "skin" then on = false end
			end
		end
		enabled[key] = on
	end
	local meters = profile and profile.Meters
	enabled["meters.damage2"] = type(meters) == "table" and type(meters.damage2) == "table" and meters.damage2.shown == true or nil
	return enabled
end

local function Apart(a, b)
	local other = a == "groupframes.raid" and b or b == "groupframes.raid" and a
	if other == "groupframes.party" or other == STORY_KEYS.guide then
		return false
	end
	if DOCKS[a] == b or DOCKS[b] == a then
		return false
	end
	return true
end

local function Joined(state, enabled, style)
	return style == "medallions" and state.slab and enabled["actionbars.bar1"] ~= false and enabled["actionbars.bar2"] ~= false
end

local function Round(v)
	return math.floor(v + 0.5)
end

local function Exact(v)
	return v
end

local EXACT_SLACK = 1e-6

local function Place(state, story, i, medal, snap, cut, physicalWidth, physicalHeight, pixelScale, part)
	local key, width, height, position, offsetX, offsetY, point, cells, raid
	if i <= #ELEMENTS then
		local size = state.sizes[i]
		width, height, offsetX, offsetY, point, key, cells, raid = size[1], size[2], size[3], size[4], size[5], size[6], size[7], size[8]
		position = state.positions[key]
	else
		position = i == #ELEMENTS + 1 and story.guide or story.quests
		key, width, height = position.key, position.width, position.height
		point = OFFSETS[position.anchor] or OFFSETS.CENTER
	end
	local w, h
	if cells then
		local cell, gap = snap(cells[3] * pixelScale), snap(cells[4] * pixelScale)
		w, h = cells[1] * cell + (cells[1] - 1) * gap, cells[2] * cell + (cells[2] - 1) * gap
	elseif raid then
		local tie = snap == Round and RAID_CARD.tie or 0
		local lines = math.ceil(RAID_CARD.groups / RAID_CARD.across)
		local group = RAID_CARD.units * snap(raid[2] * pixelScale + tie) + (RAID_CARD.units - 1) * snap(RAID_CARD.spacing * pixelScale + tie)
		local groupSpacing = snap(RAID_CARD.groupSpacing * pixelScale + tie)
		w = RAID_CARD.across * snap(raid[1] * pixelScale + tie) + (RAID_CARD.across - 1) * groupSpacing + snap(2 * RAID_CARD.pad * pixelScale + tie)
		h = lines * group + (lines - 1) * groupSpacing + snap(raid[3] * pixelScale + tie)
	else
		w, h = snap(width * pixelScale), snap(height * pixelScale)
	end
	if w < 1 then w = 1 end
	if h < 1 then h = 1 end
	local x, y = position.x, position.y
	if state.map and key == "minimap.main" then
		x, y = state.map[1] - 1 / pixelScale, state.map[2] - 1 / pixelScale
	end
	local left = snap(physicalWidth * point[1] + x * pixelScale - w * point[1]) + (offsetX or 0) * pixelScale
	local bottom = snap(physicalHeight * point[2] + y * pixelScale - h * point[2]) + (offsetY or 0) * pixelScale
	if state.stripHeight and key ~= "databars.strip" and bottom + h <= physicalHeight then
		bottom = math.min(bottom, cut(physicalHeight - EDGE * pixelScale) - h)
	end
	if part then
		local l, r = Layouts.SplitSpan(left, left + w, cut(state.sizes[i][9] * pixelScale), part)
		return l, bottom, r, bottom + h
	end
	if not medal then
		return left, bottom, left + w, bottom + h
	end
	local d = snap(medal.d * pixelScale)
	local cx = medal.side < 0 and left + 2 * pixelScale or left + w - 2 * pixelScale
	local cy = bottom + h / 2 - (offsetY or 0) * pixelScale / 2
	return snap(cx - d / 2), snap(cy - d / 2), snap(cx - d / 2) + d, snap(cy - d / 2) + d
end

local function Unrounded(state, story, i, medal, rect, physicalWidth, physicalHeight, pixelScale, part)
	local l, b, r, t = Place(state, story, i, medal, Exact, Exact, physicalWidth, physicalHeight, pixelScale, part)
	local l2, b2, r2, t2 = Place(state, story, rect.index, rect.medal, Exact, Exact, physicalWidth, physicalHeight, pixelScale, rect.part)
	return b < t2 - EXACT_SLACK and b2 < t - EXACT_SLACK and l < r2 - EXACT_SLACK and l2 < r - EXACT_SLACK
end

local ANCHORED = "anchored"

local function Kept(kept, pair, apart)
	if not kept then return false end
	if kept[1] then
		if kept[1] ~= ANCHORED or not apart then kept[pair] = true end
		return true
	end
	return kept[pair] == true
end

do
function Layouts.PrepareFits(name, physicalWidth, physicalHeight, enabled, positions, search, style)
	style = style or ns.HudStyle.Current()
	local class = ns.Scale.AspectClass(physicalWidth, physicalHeight)
	local layout = positions or Layouts.Positions(name, style, class)
	if not positions and layout and Layouts.DataBarHeight(style) then layout["databars.strip"] = Layouts.DataBarPosition(style) end
	if not layout then
		return nil
	end
	local paired = enabled["meters.damage"] ~= false and enabled["meters.threat"] ~= false and not enabled["meters.damage2"]
	local meterW, meterH = DAMAGE_W, DAMAGE_H
	local own = OWN[name] and Owned(name, style)
	if own then meterW, meterH = Layouts.Footprint(name, "meters.damage", class, style) end
	if paired then
		local damage = layout["meters.damage"]
		layout["meters.threat"] = { anchor = damage.anchor, x = damage.x - meterW - GAP, y = damage.y }
	end
	local state = { layout = layout, sizes = {}, positions = layout, rects = {}, story = { value = { guide = {}, quests = {} } }, span = HEIGHT }
	state.inset = Layouts.TopInset(style, enabled, layout["databars.strip"])
	state.stripHeight = enabled["databars.strip"] ~= false and Layouts.DataBarHeight(style) or nil
	if state.inset ~= 0 then
		state.positions = {}
		for key, position in pairs(layout) do
			state.positions[key] = position
			if key ~= "databars.strip" and position.anchor:match("^TOP") then
				state.positions[key] = { anchor = position.anchor, x = position.x, y = position.y - state.inset }
			end
		end
	end
	state.crest = style == "medallions" and Layouts.MinimapCrest()
	local map, declared = layout["minimap.main"], state.crest and Layouts.CrestMapPlace(ns.Scale.Pixel(1))
	if declared and map and map.anchor == declared.anchor and map.x == declared.x and map.y == declared.y then
		local base = Layouts.CrestMapPlace(0)
		state.map = { base.x, base.y - state.inset }
	end
	local bars = ns.Store.IsLoaded() and ns.Store.Module("ActionBars") or {}
	local splits = 0
	local medals = Layouts.Medals(name, style)
	local reserve = not (own and OWN_KIT.Lined("unitframes.player"))
	for i, element in ipairs(ELEMENTS) do
		local key = element.key
		if state.stripHeight and key == "databars.strip" then state.stripIndex = i end
		local width, height, offsetX, offsetY = Layouts.Footprint(name, key, class, style, physicalWidth, physicalHeight)
		if search and key ~= "consumables.bar" then
			local position = layout[key]
			state.span = math.max(state.span, math.abs(position.x) + width, math.abs(position.y) + height)
		end
		if key == "actionbars.bar1" then
			state.barWidth, state.barHeight = width, height
		elseif key == "unitframes.targettarget" then
			state.targetWidth = width
		end
		local styled = not GRIDS[key] and style and (Layouts.Aspect(class, style, name, key) or Layouts.Style(name, key, style))
		if styled and styled.width then
			width, height, offsetX, offsetY = styled.width + (key == "unitframes.boss" and Layouts.BOSS_AURAS or 0), styled.height, nil, nil
		end
		if key == "databars.strip" then
			local dock = Layouts.DataBarDock(name, class, style)
			if dock then width, height = dock.width, dock.height end
		end
		if style == "medallions" and key == "unitframes.player" and reserve then
			height, offsetY = height + Layouts.MEDALLIONS_UNITS.powerReserve, -Layouts.MEDALLIONS_UNITS.powerReserve
		end
		if style == "medallions" and bars.extraBarsApplied == "beside" and (key == "actionbars.bar4" or key == "actionbars.bar5") then
			local pad, point = Layouts.MEDALLIONS_SLAB.pad, OFFSETS[layout[key].anchor]
			width, height, offsetX, offsetY = width + 2 * pad, height + 2 * pad, (2 * point[1] - 1) * pad, (2 * point[2] - 1) * pad
		elseif style == "medallions" and (key == "actionbars.pet" or key == "actionbars.stance") and (Layouts.SlabJoined(bars) or Layouts.ActionBarPlace(class, name, key, style)) then
			width, offsetX = width + 2 * Layouts.MEDALLIONS_SIDE.pad, (2 * OFFSETS[layout[key].anchor][1] - 1) * Layouts.MEDALLIONS_SIDE.pad
		elseif style == "medallions" and (key == "actionbars.bar1" or key == "actionbars.bar2") then
			local pad, point = Layouts.MEDALLIONS_SLAB.pad, OFFSETS[layout[key].anchor][1]
			width, offsetX = width + pad, (offsetX or 0) + (key == "actionbars.bar1" and point - 1 or point) * pad
		elseif style == "medallions" and bars.extraBarsApplied == "rows" and key == "actionbars.bar4" and FittedPlate(bars.bar4) and width > (Layouts.ActionBarFootprint(class, "actionbars.bar1", style)) then
			local pad = Layouts.MEDALLIONS_SLAB.pad
			width, offsetX = width + pad, (OFFSETS[layout[key].anchor][1] - 1) * pad
		end
		if key == "meters.threat" and paired then width, height = Layouts.METER_SLOT, meterH end
		local cells
		if style == "frames" and (key == "actionbars.pet" or key == "actionbars.stance") then
			local count, rows, size, gap, _, cfg, _, _, perRow = Layouts.ActionBarGrid(class, key, nil, style)
			if count then
				local columns, lines = Layouts.BarShape(count, perRow, rows, cfg.orientation)
				cells = { columns, lines, size, gap }
			end
		end
		local raid = style == "frames" and key == "groupframes.raid" and { Layouts.RaidCard(name) } or nil
		if raid then raid[3] = 2 * RAID_CARD.pad + ns.Widgets.SECTION_CAP_HEIGHT + RAID_CARD.gap end
		local _, _, _, _, centre, framed = Layouts.CooldownGrid(key, style)
		if styled and styled.width then
			centre = nil
		elseif framed then
			offsetX, offsetY = Layouts.TrayOffsets(layout[key].anchor)
		end
		if centre and centre > 0 then splits = splits + 1 else centre = nil end
		state.sizes[i] = { width, height, offsetX, offsetY, OFFSETS[layout[key].anchor] or OFFSETS.CENTER, key, cells, raid, centre }
	end
	local rectCount = #ELEMENTS + 2 + splits
	for _ in pairs(medals or Layouts.MEDALLIONS_MEDALS) do
		rectCount = rectCount + 1
	end
	state.medals = medals
	for i = 1, rectCount do
		state.rects[i] = {}
	end
	local _, groupHeight = Layouts.ActionBarFootprint(class, "actionbars.bar1", "medallions")
	state.hubLift = 0
	if style == "medallions" and (bars.extraBarsApplied == "rows" or bars.extraBarsApplied == "fives") then
		local _, _, _, gap = Layouts.ActionBarGrid(class, "actionbars.bar1", nil, style)
		for _, key in ipairs({ "actionbars.bar4", "actionbars.bar5" }) do
			local base, extra = layout[key == "actionbars.bar4" and "actionbars.bar1" or "actionbars.bar2"], layout[key]
			local w, h = Layouts.ActionBarFootprint(class, key, style)
			local bw = Layouts.ActionBarFootprint(class, key == "actionbars.bar4" and "actionbars.bar1" or "actionbars.bar2", style)
			if enabled[key] ~= false and extra.anchor == "BOTTOM" and base.anchor == "BOTTOM" and math.abs(extra.x - base.x) < 2 and math.abs(w - bw) < 2 and math.abs(extra.y - base.y - groupHeight - gap) < 2 then
				state.hubLift = math.max(state.hubLift, (extra.y + h - base.y) / 2 - groupHeight)
			end
		end
	end
	state.groupHeight = groupHeight + state.hubLift
	state.slab = Layouts.SlabJoined(bars)
	state.hub = Layouts.CrestBuilt(bars)
	state.free = Layouts.CrestFree(bars)
	state.ring = Layouts.MEDALLIONS_RING * Layouts.CrestScale(bars)
	state.crestY = Layouts.CrestPlace(class, name, bars).y + Layouts.CrestSide(bars) / 2
	return state
end

function Layouts.FitStory(state, name, physicalWidth, physicalHeight, user, style)
	local rootHeight = 1080 / user
	local rootWidth = physicalWidth / (physicalHeight / rootHeight)
	local memo = state.story
	if memo.rootHeight ~= rootHeight or memo.rootWidth ~= rootWidth then
		memo.value = Layouts.Story(name, rootHeight, true, rootWidth, memo.value, state.targetWidth, state.crest, state.inset, style)
		if state.inset ~= 0 then
			for _, card in pairs(memo.value) do
				if type(card) == "table" and card.anchor:match("^TOP") then card.y = card.y - state.inset end
			end
		end
		memo.rootHeight, memo.rootWidth = rootHeight, rootWidth
	end
	return memo.value
end

function Layouts.Fits(name, physicalWidth, physicalHeight, user, enabled, positions, state, style)
	style = style or ns.HudStyle.Current()
	if not Positive(physicalWidth) or not Positive(physicalHeight) or not Positive(user) then
		return false
	end
	local floor, max, min = math.floor, math.max, math.min
	local rootHeight = 1080 / user
	enabled = enabled or Layouts.Enabled(name)
	state = state or Layouts.PrepareFits(name, physicalWidth, physicalHeight, enabled, positions, nil, style)
	if not state then
		return false
	end
	local layout = state.positions
	local pixelScale = physicalHeight / rootHeight
	local snap, cut, slack = Round, floor, 0
	if state.exact then
		snap, cut, slack = Exact, Exact, EXACT_SLACK
	end
	if state.stripHeight then
		local size, position = state.sizes[state.stripIndex], layout["databars.strip"]
		size[1], size[2] = position.width or physicalWidth / pixelScale, position.height or state.stripHeight
	end
	local rects, count = state.rects, 0
	local elements = #ELEMENTS
	local medals = style == "medallions" and (state.medals or Layouts.MEDALLIONS_MEDALS)
	local story = Layouts.FitStory(state, name, physicalWidth, physicalHeight, user, style)
	local joined = Joined(state, enabled, style)
	for i = 1, 2 do
		local card = i == 1 and story.guide or story.quests
		if enabled[card.key] ~= false and (card.width <= 0 or card.height < STORY_FLOOR or i == 1 and story.slot < STORY_FLOOR) then
			return false
		end
	end
	for i = 1, elements + 2 do
		local key, width, height, position
		if i <= elements then
			local size = state.sizes[i]
			key, width, height = size[6], size[1], size[2]
			position = layout[key]
		else
			position = i == elements + 1 and story.guide or story.quests
			key, width, height = position.key, position.width, position.height
		end
		if enabled[key] ~= false then
			if width <= 0 or height < STORY_FLOOR and position.key or height <= 0 then
				return false
			end
			local medal = medals and medals[key]
			if medal and snap(medal.d * pixelScale) <= 0 then
				return false
			end
			local neighbours = count
			local centre = i <= elements and state.sizes[i][9]
			for j = 1, (medal or centre) and 2 or 1 do
				local disc = j == 2 and medal
				local part = centre and j or nil
				local l, b, r, t = Place(state, story, i, disc, snap, cut, physicalWidth, physicalHeight, pixelScale, part)
				if l < -slack or b < -slack or r > physicalWidth + slack or t > physicalHeight + slack then
					return false
				end
				for index = 1, neighbours do
					local rect = rects[index]
					if b < rect[4] - slack and rect[2] < t - slack and l < rect[3] - slack and rect[1] < r - slack and Apart(key, rect.key) then
						local dockBoundary = (key == "databars.micro" and rect.key == "databars.bags") or (key == "databars.bags" and rect.key == "databars.micro")
						local barOnPlayer = joined and ((key == "actionbars.bar1" and rect.key == "unitframes.player") or (key == "unitframes.player" and rect.key == "actionbars.bar1"))
						if (not dockBoundary or min(t, rect[4]) - max(b, rect[2]) > 1) and not Kept(state.kept, key .. rect.key, position.anchor ~= rect.anchor)
							and (not barOnPlayer or state.exact or min(min(r, rect[3]) - max(l, rect[1]), min(t, rect[4]) - max(b, rect[2])) > 1 - EXACT_SLACK
								or Unrounded(state, story, i, disc, rect, physicalWidth, physicalHeight, pixelScale, part)) then
							return false
						end
					end
				end
				count = count + 1
				local rect = rects[count]
				rect[1], rect[2], rect[3], rect[4], rect.key, rect.index, rect.medal, rect.anchor, rect.part = l, b, r, t, key, i, disc, position.anchor, part
			end
		end
	end
	local split = not joined
	if style == "medallions" and layout["actionbars.bar1"] and (enabled["actionbars.bar1"] ~= false or enabled["actionbars.bar2"] ~= false) and state.hub then
		local centre = (split or state.free) and state.crestY or layout["actionbars.bar1"].y + state.groupHeight
		local ring = max(1, snap(state.ring * pixelScale))
		local left = snap(physicalWidth / 2 - ring / 2)
		local bottom = snap(centre * pixelScale - ring / 2)
		if left < -slack or bottom < -slack or bottom + ring > physicalHeight + slack then
			return false
		end
		for index = 1, count do
			local rect = rects[index]
			local dock = rect.key == "databars.strip" and Layouts.DataBarDock(name, ns.Scale.AspectClass(physicalWidth, physicalHeight), style)
			local position = layout[rect.key]
			local docked = dock and position.anchor == dock.anchor and position.x == dock.x and position.y == dock.y
			local own = split and (rect.key == "actionbars.bar1" or rect.key == "actionbars.bar2")
			if rect.key ~= "databars.xp" and not docked and not own and left < rect[3] - slack and rect[1] < left + ring - slack and bottom < rect[4] - slack and rect[2] < bottom + ring - slack and (split or not Kept(state.kept, "crest:" .. rect.key, rect.anchor ~= layout["actionbars.bar1"].anchor)) then
				return false
			end
		end
	end
	return true
end

local limits = {}

function Layouts.ScaleLimit(physicalWidth, physicalHeight, preset, enabled, style)
	local low, high = ns.Scale.MIN_USER_SCALE, ns.Scale.MAX_USER_SCALE
	if not Positive(physicalWidth) or not Positive(physicalHeight) then
		return ns.Scale.DEFAULT_USER_SCALE
	end
	preset = layouts[preset] and preset or "DPS"
	enabled = enabled or Layouts.Enabled(preset)
	local flags = {}
	for i, element in ipairs(ELEMENTS) do
		flags[i] = element.key ~= "consumables.bar" and enabled[element.key] ~= false and "1" or "0"
	end
	style = STYLES[style] and style or style == nil and ns.HudStyle.Current() or "frames"
	local signature = style .. (Layouts.ThirdBarFinished() and "finished" or "legacy") .. table.concat(flags) .. (enabled["meters.damage2"] and "2" or "") .. Layouts.ActionBarSignature(style)
		.. (style == "medallions" and Layouts.CrestKey() or "raid" .. table.concat({ Layouts.RaidCard(preset) }, "x")) .. Layouts.PartyScale(physicalWidth, physicalHeight) .. Layouts.OwnSignature(preset, style, physicalWidth, physicalHeight)
	local cached = limits[preset]
	if cached and cached.width == physicalWidth and cached.height == physicalHeight and cached.signature == signature then
		return cached.scale, cached.fits
	end
	local free = {}
	for key, value in pairs(enabled) do free[key] = value end
	free["consumables.bar"], enabled = false, free
	local positions = Layouts.Positions(preset, style, ns.Scale.AspectClass(physicalWidth, physicalHeight))
	if Layouts.DataBarHeight(style) then positions["databars.strip"] = Layouts.DataBarPosition(style) end
	local state = Layouts.PrepareFits(preset, physicalWidth, physicalHeight, enabled, positions, true, style)
	local function fits(size)
		return Layouts.Fits(preset, physicalWidth, physicalHeight, size, enabled, positions, state, style)
	end
	local fit = fits(high)
	if not fit then
		if not fits(low) and not fits(low / 2) then
			state.kept = { true }
			fits(low / 2)
			if Joined(state, enabled, style) then
				state.kept[1] = ANCHORED
				fits(low)
			end
			state.kept[1] = false
		end
		local fixed = {}
		for key, value in pairs(enabled) do fixed[key] = value end
		fixed[STORY_KEYS.guide], fixed[STORY_KEYS.quests] = false, false
		state.kept = state.kept or {}
		state.kept[1], state.exact = true, true
		Layouts.Fits(preset, physicalWidth, physicalHeight, low / 2, fixed, positions, state, style)
		state.kept[1], state.exact = false, false
		fit = fits(high)
	end
	if fit then
		limits[preset] = { width = physicalWidth, height = physicalHeight, signature = signature, scale = high, fits = fits }
		return high, fits
	end
	if not fits(low) and fits(low / 2) then low = low / 2 end
	local step = 1080 / (physicalHeight * 2 * state.span)
	while high > low do
		local candidate = math.max(low, high - step)
		if candidate == high then
			break
		end
		if fits(candidate) then
			low = candidate
			break
		end
		high = candidate
	end
	for _ = 1, 32 do
		local candidate = (low + high) / 2
		if fits(candidate) then
			low = candidate
		else
			high = candidate
		end
	end
	limits[preset] = { width = physicalWidth, height = physicalHeight, signature = signature, scale = low, fits = fits }
	return low, fits
end
end
