-- bags_effect_env.lua: the shared setup of the Bags settings effect tests: a player's bags with something for every slot row to draw, the families of rows that act only under another row's switch or on a visit, the shows that make each visit as a player does, and a judge that opens the bag window at every look.
local B = dofile("Tools/regression/bags_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local Item = B.Item
local S = {}

local MODULE = "Bags"

-- Rows the window judges leave to other judges: the reagent rows and the windows that open the bags
-- (test-settings-effect-bags.lua), KstyleUI bank, which asks for a reload by design
-- (test-settings-effect-bags-bank.lua), and the rows that act only on a visit or an action (S.VISITS below).
S.ELSEWHERE = {
	enabled = true, replaceBank = true, quickActions = true, categorizeReagents = true, separateReagents = true,
	autoMerchant = true, autoMail = true, autoAuction = true, autoTrade = true, autoLoot = true, autoQuest = true,
	bankColumns = true, bankOpensBags = true, bankNestExpansion = true, sidebarTabs = true,
	warbandGold = true, warbandGoldAmount = true, warbandGoldChat = true,
	autoSellJunk = true, characterBags = true, altCounts = true, goldTooltip = true, goldCoins = true,
	sortDirection = true, sortBottom = true, rows = true, maxHeight = true, shrink = true, nearestCorner = true,
}

-- Values to try where the default pick says nothing: sizes above the screen's text floor, which raises smaller text
-- to it (Core/Scale.lua TextFloor, listed in the part report), fewer columns than the default 10, since no section here
-- is wider than that, custom names and rules that match other items, another amount of gold to keep, and a window
-- held to two rows or to the screen's smallest share.
local VALUES = {
	capSize = { 16 }, labelSize = { 20 }, listFontSize = { 16 }, columns = { 4 },
	["custom1.name"] = { "Tonics" }, ["custom1.rule"] = { "cloth" },
	["custom2.name"] = { "Silk" }, ["custom2.rule"] = { "potion" },
	["custom3.name"] = { "Hearth" }, ["custom3.rule"] = { "junk" },
	warbandGoldAmount = { "50" }, rows = { 2 }, maxHeight = { 30 },
}
local function Values(row, current, key)
	return VALUES[key] or Effect.Values(row, current)
end

local modules = {}

-- The currencies the player could track, as Forever's currency list returns them.
local CURRENCIES = {
	{ name = "Honor", currencyID = 1901, quantity = 120, iconFileID = 1455894 },
	{ name = "Arena", currencyID = 390, quantity = 7, iconFileID = 133784 },
}

-- What a visit needs besides the bags: two bank tabs with gear from two expansions, the Warband bank's gold, an empty
-- bag that makes the window tall, the character window and an alt who carries potions and gold. A visit closes the bags,
-- which clears new items, so nothing is new in a visit's load.
local BANK = {
	[6] = { size = 8, items = { Item("potion"), Item("cloth"), Item("helm", { equipLoc = "INVTYPE_HEAD", expansion = 1 }) } },
	[7] = { size = 8, items = { Item("sword", { equipLoc = "INVTYPE_WEAPON" }), Item("potion") } },
}
local ALT = { name = "Ayla", realm = "Realm", class = "MAGE", seen = 1700000000, money = 2500000, bags = { [118] = 12 }, bank = {}, items = {} }
local chat = {}
local DISENCHANT = 13262

-- Boot(saved, visits) -> env, K: a player with bound, unbound and set gear, new junk, two new potion stacks beside ones
-- they carried, stacks enough for a section to wrap, a reagent bag, a keyring, a hearthstone still cooling down from its
-- use, as the game reports it after a cast, and two currencies, one tracked; on a first load they pin a potion. With visits, also what a visit needs, and what the add-on says in chat is kept.
-- As in the game, Core's login starts the module only when the saved switch is on.
local HEARTH_SLOT = 8
-- NOW: the stub's clock (env._now) for these loads, which GetTime answers too; the hearthstone was used 100 seconds
-- before it, so its 30-minute cooldown runs at every look.
local NOW = 1700000000
local function Bags(visits)
	return {
		[0] = { size = 16, items = {
			Item("sword", { bind = 2, equipLoc = "INVTYPE_WEAPON" }),
			Item("helm", { bind = 2, bound = true, equipLoc = "INVTYPE_HEAD", expansion = 1 }),
			Item("ring", { bound = true, equipLoc = "INVTYPE_FINGER" }),
			Item("junk"), Item("greyNoValue"), Item("potion"), Item("cloth"),
			[HEARTH_SLOT] = Item("hearth", { cooldown = { NOW - 100, 1800 } }),
		} },
		[1] = { size = 8, items = { Item("potion"), Item("potion"), Item("potion"), Item("potion"), Item("potion"), Item("potion") } },
		[2] = visits and { size = 36, items = {} } or nil,
		[5] = { size = 3, items = { Item("cloth", { reagent = true }), Item("potion", { reagent = true }) } },
		[-1] = { size = 4, items = { Item("key") } },
	}
end

-- SellJunk(env): the server's junk sale takes every junk item with a price out of the bags, as Forever does.
local function SellJunk(env)
	local merchant = env.C_MerchantFrame
	local sell = merchant.SellAllJunkItems
	merchant.SellAllJunkItems = function()
		sell()
		for bag = 0, 5 do
			local c = env._bags[bag]
			for slot = 1, c and c.size or 0 do
				local it = c.items[slot]
				if it and it.quality == 0 and not it.noValue then B.Put(env, bag, slot, nil) end
			end
		end
	end
end

-- Disenchanter(env): a player who knows Disenchant, holds Alt with env._alt and reads no lock on any bag item.
local function Disenchanter(env)
	env._alt = false
	env.IsAltKeyDown = function() return env._alt end
	env.LOCKED, env.ITEM_DISENCHANT_NOT_DISENCHANTABLE = "Locked", "Cannot be disenchanted"
	env.C_SpellBook = { IsSpellKnown = function(id) return id == DISENCHANT end }
	env.C_Spell = env.C_Spell or {}
	env.C_Spell.GetSpellName = function(id) return id == DISENCHANT and "Disenchant" or nil end
	env.C_TooltipInfo = { GetBagItem = function(bag, slot)
		local item = env._bags[bag] and env._bags[bag].items[slot]
		return { lines = { { leftText = item and item.name } } }
	end }
	rawset(env.GameTooltip, "SetBagItem", function() end)
end

local function Boot(saved, visits)
	local env, K, ns = B.New({
		bank = visits and BANK or nil, warbandMoney = visits and 5000000 or nil,
		saved = saved, enable = false,
		sets = { { name = "Tank", items = { 1002 } } },
		currencies = { { name = "Honor", quantity = 120, iconFileID = 1, currencyTypesID = 43 } },
		setup = function(e)
			e.SetCallLog(false)
			e._now = NOW
			e.GetTime = function() return e._now end
			if visits then
				e.CreateFrame("Frame", "CharacterFrame", e.UIParent):Hide()
				SellJunk(e)
				Disenchanter(e)
			else
				e._new["0:4"], e._new["1:1"], e._new["1:2"] = true, true, true
			end
			local info = e.C_CurrencyInfo
			info.GetCurrencyListSize = function() return #CURRENCIES end
			info.GetCurrencyListInfo = function(i) return CURRENCIES[i] end
			info.GetCurrencyInfo = function(id)
				for _, entry in ipairs(CURRENCIES) do
					if entry.currencyID == id then return entry end
				end
			end
		end,
		bags = Bags(visits),
	})
	if K.Store.Account().bagPins == nil then
		ns.Data.TogglePin(118)
		env.RunTimers()
	end
	if visits then
		local characters = K.Store.Account().inventory.characters
		characters["Realm-Ayla"] = characters["Realm-Ayla"] or ALT
		chat[env] = {}
		K.Print = function(text) table.insert(chat[env], text) end
	end
	modules[env] = ns
	return env, K
end

local function VisitBoot(saved)
	return Boot(saved, true)
end


-- The player presses B when the window is shut; the show repeats after every write, so it never shuts it.
local function Open(env)
	if not modules[env].Inventory.IsOpen() then
		env.ToggleAllBags()
		env.RunTimers()
	end
end

local function Close(env)
	if modules[env].Inventory.IsOpen() then
		env.ToggleAllBags()
		env.RunTimers()
	end
end


-- Fresh(env) starts a show with nothing said in chat yet.
local function Fresh(env)
	chat[env] = {}
end

local GOLD, WARBAND = 1234567, 5000000

-- Lines(lines) -> each tooltip line as text.
local function Lines(lines, out, prefix)
	for _, line in ipairs(lines or {}) do
		out[#out + 1] = prefix .. tostring(line[1]) .. " | " .. tostring(line[2])
	end
	return out
end

-- What the player sees in chat and on the shown tooltip, and the direction sorting asks the game for.
local function Observe(env)
	local out = { "sort right to left=" .. tostring(env._rtl) }
	for _, text in ipairs(chat[env] or {}) do out[#out + 1] = "chat " .. text end
	if env.GameTooltip:IsShown() then Lines(env.GameTooltip._lines, out, "tooltip ") end
	return out
end

-- The player walks up to the bank with their usual gold; every visit starts the same, so each one moves the same.
local function Bank(env)
	Fresh(env)
	if env._atBank then
		env.SetBank(false)
		env.RunTimers()
	end
	Close(env)
	env._money, env._warbandMoney = GOLD, WARBAND
	env.SetBank(true)
	env.RunTimers()
end

-- The player brings junk to a merchant again.
local function Merchant(env)
	Fresh(env)
	Close(env)
	if env._merchant then
		env.MerchantFrame:Hide()
		env.CloseAllBags(env.MerchantFrame)
		env.SetMerchant(false)
		env.RunTimers()
	end
	B.Put(env, 0, 4, B.Item("junk"))
	env.RunTimers()
	env.SetMerchant(true)
	env.OpenAllBags(env.MerchantFrame)
	env.RunTimers()
end

-- The player opens the character window with the bags shut.
local function Character(env)
	Fresh(env)
	if env.CharacterFrame:IsShown() then
		env.CharacterFrame:Hide()
		env.RunTimers()
	end
	Close(env)
	env.CharacterFrame:Show()
	env.RunTimers()
end

-- The player points at the gold under the bags; with the gold list off it takes no mouse.
local function Gold(env)
	Fresh(env)
	Open(env)
	local tip = env.GameTooltip
	tip:Hide()
	tip:ClearLines()
	local hover = modules[env].Inventory.window.moneyHover
	if hover:IsMouseEnabled() then hover:GetScript("OnEnter")(hover) end
	env.RunTimers()
end

-- The player points at a potion; the tooltip is built at each hover.
local potion = setmetatable({}, { __mode = "k" })
local function Potion(env)
	Fresh(env)
	Open(env)
	potion[env] = Lines(B.ItemTooltip(env, 118), {}, "potion tooltip ")
end
local function PotionLines(env)
	local out = Observe(env)
	for _, line in ipairs(potion[env] or {}) do out[#out + 1] = line end
	return out
end

-- The player holds Alt over the uncommon sword in their backpack's first slot.
local function Quick(env)
	Fresh(env)
	Open(env)
	local ns = modules[env]
	local button = ns.Inventory.Slot(0, 1).button
	if env._alt then
		local cover = ns.Quick.button
		env._alt = false
		env.FireEvent("MODIFIER_STATE_CHANGED", "LALT", 0)
		if cover and cover._mouseOver then
			cover._mouseOver = nil
			cover:GetScript("OnLeave")(cover)
		end
		button:GetScript("OnLeave")(button)
	end
	button:GetScript("OnEnter")(button)
	env._alt = true
	env.FireEvent("MODIFIER_STATE_CHANGED", "LALT", 1)
	local cover = ns.Quick.button
	if cover and cover:IsShown() then
		cover._mouseOver = true
		button:GetScript("OnLeave")(button)
		cover:GetScript("OnEnter")(cover)
	end
	env.RunTimers()
end

-- The player presses the sort button.
local function Sort(env)
	Fresh(env)
	Open(env)
	modules[env].Inventory.Sort()
	env.RunTimers()
end

-- With the bags open, the player picks up four potions and then sells them.
local function Shrink(env)
	Fresh(env)
	Open(env)
	for slot = 3, 6 do B.Put(env, 1, slot, B.Item("potion")) end
	env.RunTimers()
	for slot = 3, 6 do B.Put(env, 1, slot, nil) end
	env.RunTimers()
end

-- The player drags the bags near the screen's top left corner.
local function Drag(env, K)
	Fresh(env)
	Open(env)
	local win = modules[env].Inventory.window
	win.panel:ClearAllPoints()
	win.panel:SetPoint("TOPLEFT", K.Scale.Root(), "TOPLEFT", 40, -40)
	win:SavePosition()
	env.RunTimers()
end

-- Held(env) -> what Observe reads, and the corner the bag window holds. Hold the nearest corner re-saves a moved window
-- at the corner nearest it with offsets that keep it where it is, so nothing moves when it is written; it shows when
-- the window next grows or shrinks toward that corner. The renderer cannot see that from one look, so the row is judged
-- by the corner it holds, which test-bags-parity.lua proves (lines 249-253: a window near the top left holds that
-- corner; lines 673-688: off gives each window its own anchor back and leaves it where it is).
local function Held(env)
	local out = Observe(env)
	local layout = modules[env] and env._addons.KstyleUI and env._addons.KstyleUI.Layout
	local held = layout and layout.Get("bags.inventory")
	out[#out + 1] = "bag window holds " .. tostring(held and held.anchor)
	return out
end

-- Visits: the families of rows that act only on a visit or an action, each with its show, in five files to keep each
-- well under its time budget. Character window opens bags starts on, so its sibling sees the bags it opens.
S.VISITS = {
	bank = {
		{ "at the bank", {}, { "bankColumns", "bankOpensBags" }, Bank },
		{ "at the bank with the category list on", { sidebar = true }, { "sidebarTabs" }, Bank },
		{ "at the bank in sections", { compactBags = true }, { "bankNestExpansion" }, Bank },
	},
	gold = {
		{ "at the bank with gold to keep set", { warbandGoldAmount = "100" }, { "warbandGold" }, Bank },
		{ "at the bank keeping gold", { warbandGold = true, warbandGoldAmount = "100" }, { "warbandGoldAmount", "warbandGoldChat" }, Bank },
	},
	away = {
		{ "the bags open", {}, { "enabled" } },
		{ "at a merchant", {}, { "autoSellJunk" }, Merchant },
		{ "opening the character window", { characterBags = true }, { "characterBags" }, Character },
	},
	hover = {
		{ "pointing at the gold", {}, { "goldTooltip", "goldCoins" }, Gold },
		{ "pointing at a potion", {}, { "altCounts" }, Potion, PotionLines },
		{ "holding Alt over an uncommon sword", {}, { "quickActions" }, Quick },
	},
	actions = {
		{ "sorting", {}, { "sortDirection", "sortBottom" }, Sort },
		{ "sections emptied while open", { compactBags = true }, { "shrink" }, Shrink },
		{ "after a drag to the top left", {}, { "nearestCorner" }, Drag, Held },
		{ "the bags open", {}, { "rows", "maxHeight" } },
	},
}

-- AtBank(saved) -> env, K: a visit's load, at the bank.
function S.AtBank(saved)
	local env, K = VisitBoot(saved)
	Bank(env)
	return env, K
end
S.Observe = Observe

-- Visit(part, label): judges one part's families under both HUD styles and fails on any problem.
function S.Visit(part, label)
	local results = {}
	for _, style in ipairs({ "medallions", "frames" }) do
		for _, visit in ipairs(S.VISITS[part]) do
			results[#results + 1] = S.Judge(visit[1], style, visit[2], { keys = visit[3], show = visit[4], observe = visit[5] or Observe, visits = true })
		end
	end
	S.Finish(results, label)
end

-- The player folds the category list with the arrow at its top, once; a fresh load opens it unfolded, so the show
-- folds it again.
local function Fold(env)
	Open(env)
	local win = modules[env].Inventory.window
	if not win.folded then
		local fold = win.list.fold
		fold:GetScript("OnClick")(fold)
		env.RunTimers()
	end
end

-- Rows that act only once another row is on, a pair is filled in or the player folds the list: each is judged in that
-- setup, in four files to keep each well under its time budget. Empty categories acts only in sections (List.lua lists
-- categories only for a grouped section), so it is judged there; the part report lists it showing for the fixed grid.
S.FAMILIES = {
	extras = {
		{ "slot labels on", { bindText = true, setNames = true }, { "labelSize" } },
		{ "a custom accent", { accentColor = { r = 0.9, g = 0.1, b = 0.1 } }, { "accentSource" } },
		{ "the custom accent picked", { accentSource = "custom" }, { "accentColor" } },
		{ "the reagent marker on", { reagentMark = true }, { "reagentMarkSize" } },
	},
	["currencies-list"] = {
		{ "tracked currencies on", { currencies = true }, { "currency1", "currency2", "currency3" } },
		{ "the category list on", { sidebar = true }, { "sidebarAdd" } },
		{ "sections with the category list on", { compactBags = true, sidebar = true }, { "sidebarEmpty", "sidebarAdd" } },
		{ "the category list folded", { sidebar = true }, { "sidebarHide" }, Fold },
	},
	["recent-pins"] = {
		{ "sections with recent items on", { compactBags = true, recentItems = true }, { "recentClear", "recentNewOnly", "recentGained" } },
		{ "pinned items in a grid", { pins = true, pinsInGrid = true }, { "pinsInGrid", "pinsDim", "pinsPerCharacter" } },
		{ "pinned items in sections", { compactBags = true, pins = true }, { "pinsOnly" } },
	},
	["custom-list"] = {
		{
			"sections with custom categories",
			{ compactBags = true, custom1 = { name = "Brews", rule = "potion" }, custom2 = { name = "Cloth", rule = "cloth" }, custom3 = { name = "Home", rule = "hearth" } },
			{ "custom1.name", "custom1.rule", "custom2.name", "custom2.rule", "custom3.name", "custom3.rule" },
		},
		{ "list view", { listView = true }, { "listRowHeight", "listFontSize", "listLeft", "listRight", "listStripes" } },
	},
}

S.FAMILY_KEYS = {}
for _, part in pairs(S.FAMILIES) do
	for _, family in ipairs(part) do
		for _, key in ipairs(family[3]) do S.FAMILY_KEYS[key] = true end
	end
end

local function Fill(label, style, bags, spec)
	local settings = { enabled = true }
	for key, value in pairs(bags) do settings[key] = value end
	spec.module, spec.label, spec.show = MODULE, "Bags under " .. style .. ", " .. label, spec.show or Open
	spec.boot = spec.visits and VisitBoot or Boot
	spec.profile, spec.values = { HudStyle = { style = style }, Bags = settings }, Values
	spec.control = spec.control or "slotSize"
	return spec
end

function S.Judge(label, style, bags, spec)
	return Effect.Judge(Fill(label, style, bags, spec))
end

-- Exact(label, style, bags, spec) -> results: Effect.Exact on the spec Judge loads, so a row the layout hides must also
-- change nothing there.
function S.Exact(label, style, bags, spec)
	return Effect.Exact(Fill(label, style, bags, spec))
end

-- Families(part, label): judges one part's families under both HUD styles and fails on any problem.
function S.Families(part, label)
	local results = {}
	for _, style in ipairs({ "medallions", "frames" }) do
		for _, family in ipairs(S.FAMILIES[part]) do
			results[#results + 1] = S.Judge(family[1], style, family[2], { keys = family[3], show = family[4] })
		end
	end
	S.Finish(results, label)
end

-- Window(style, bags) -> result: every bag window row outside the other files and the families, in one layout.
-- The hearthstone's cooldown runs, so a row that changes only a running countdown, such as Swipe-only cooldowns, is
-- judged on one; the result fails on a stub that never started it (the positive-control rule, AGENTS.md #1140).
function S.Window(label, style, bags)
	local result = S.Judge(label, style, bags, {
		match = function(key) return not S.ELSEWHERE[key] and not S.FAMILY_KEYS[key] end,
	})
	local hearth = result.env and modules[result.env].Inventory.Slot(0, HEARTH_SLOT)
	local started = hearth and rawget(hearth.cooldown, "_lastCooldown")
	if not (started and started.field == "Cooldown" and started.args[2] > 0 and hearth.cooldown:IsVisible()) then
		result.problems[#result.problems + 1] = result.label .. ": positive control: the hearthstone's cooldown does not run, so no countdown was judged"
	end
	return result
end

-- Finish(results, label, shown): prints the verdicts and fails on any problem, or on a row these judges took that never
-- showed and acted in any of them; with shown, only on a row that showed in one of them and never acted.
function S.Finish(results, label, shown)
	local keys, candidates = {}, {}
	for _, result in ipairs(results) do
		for key, verdict in pairs(result.keys) do
			if not shown or verdict.shown == "shown" then keys[key] = true end
		end
	end
	for key in pairs(keys) do candidates[#candidates + 1] = key end
	table.sort(candidates)
	Effect.Print(results)
	Effect.Assert(results, Effect.Covered(results, candidates))
	print(label .. ": " .. #candidates .. " rows")
end

S.Effect = Effect
return S
