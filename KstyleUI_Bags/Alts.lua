-- Alts.lua: each character's items, scanned from the bags and the bank into KstyleUI's own account data: the counts other characters' tooltips show, and the catalogue the bag window browses read-only.
local _, ns = ...

local K = KstyleUI
local Data, Settings, L = ns.Data, ns.Settings, ns.L
local Theme, Tokens = K.Theme, K.Tokens
local format, sort, max = string.format, table.sort, math.max

local Alts = {}
ns.Alts = Alts

Alts.SECTION = "inventory"
Alts.VERSION = 3
Alts.FORGET_AFTER = 60 * 24 * 60 * 60
Alts.MAX_LINES = 8
local SCAN_DELAY = 0.5

local store
local me
local myKey
local scanQueued = false
local registered = false
local atBank = false

local Plain = Data.Plain

local function Now()
	return type(time) == "function" and Plain(time(), "number") or 0
end

local function SellValueFromCategory(characters)
	local builtin = {}
	for _, category in ipairs(Data.CATEGORIES) do
		builtin[category.key] = true
	end
	for _, character in pairs(characters) do
		local items = type(character) == "table" and character.items
		for _, item in pairs(type(items) == "table" and items or {}) do
			if type(item) == "table" then
				if Plain(item.quality, "number") == 0 and builtin[item.cat] and item.cat ~= "junk" then
					item.noValue = true
				end
			end
		end
	end
end

local function Table()
	local account = K.Store.Account()
	local saved = account[Alts.SECTION]
	if type(saved) ~= "table" then
		saved = {}
		account[Alts.SECTION] = saved
	end
	if type(saved.characters) ~= "table" then
		saved.characters = {}
	end
	if (Plain(saved.version, "number") or Alts.VERSION) < 3 then
		SellValueFromCategory(saved.characters)
	end
	saved.version = Alts.VERSION
	if type(saved.warband) ~= "table" then
		saved.warband = {}
	end
	return saved
end

local function Prune(saved)
	local now = Now()
	for key, character in pairs(saved.characters) do
		local seen = type(character) == "table" and Plain(character.seen, "number") or nil
		if type(key) ~= "string" or not seen or (now > 0 and now - seen > Alts.FORGET_AFTER) then
			saved.characters[key] = nil
		end
	end
end

local function Me(saved)
	local key = K.Store.CharacterKey()
	if not key then
		return nil
	end
	local character = saved.characters[key]
	if type(character) ~= "table" then
		character = {}
		saved.characters[key] = character
	end
	local name = type(UnitName) == "function" and Plain(UnitName("player"), "string") or nil
	local realm = type(GetRealmName) == "function" and Plain(GetRealmName(), "string") or nil
	local _, class = nil, nil
	if type(UnitClass) == "function" then
		_, class = UnitClass("player")
	end
	character.name = name or character.name or key
	character.realm = realm or character.realm
	character.class = Plain(class, "string") or character.class
	character.seen = Now()
	if type(character.bags) ~= "table" then
		character.bags = {}
	end
	if type(character.bank) ~= "table" then
		character.bank = {}
	end
	if type(character.items) ~= "table" then
		character.items = {}
	end
	if type(character.bagCopies) ~= "table" then
		character.bagCopies = {}
	end
	if type(character.bankCopies) ~= "table" then
		character.bankCopies = {}
	end
	myKey = key
	return character
end

local function Describe(items, id, record)
	if type(items) ~= "table" then
		return
	end
	local entry = items[id]
	if type(entry) ~= "table" then
		entry = {}
		items[id] = entry
	end
	entry.icon = Plain(record.icon, "number") or entry.icon
	entry.quality = Plain(record.quality, "number") or entry.quality
	entry.name = Plain(record.name, "string") or entry.name
end

local function AddCopy(copies, id, record, count)
	local facts = { noValue = record.noValue or nil, bound = record.bound or nil, new = record.isNew or nil, level = Data.ItemLevel(record) }
	local list = copies[id]
	if not list then
		list = {}
		copies[id] = list
	end
	for _, copy in ipairs(list) do
		if copy.noValue == facts.noValue and copy.bound == facts.bound and copy.new == facts.new and copy.level == facts.level then
			copy.count = copy.count + count
			return
		end
	end
	facts.count = count
	list[#list + 1] = facts
end

local function Count(bags, into, items, copies)
	for key in pairs(into) do
		into[key] = nil
	end
	for key in pairs(copies or {}) do
		copies[key] = nil
	end
	local probe = {}
	local free, total = 0, 0
	for _, bag in ipairs(bags) do
		for slot = 1, Data.NumSlots(bag) do
			total = total + 1
			local record = Data.Read(bag, slot, probe)
			local id, count = record.itemID, record.count
			if record.empty then
				free = free + 1
			elseif id and count then
				local amount = max(1, count)
				into[id] = (into[id] or 0) + amount
				Describe(items, id, record)
				if copies then
					AddCopy(copies, id, record, amount)
				end
			end
		end
	end
	return free, total
end

local function Forget(character)
	local items = character.items
	if type(items) ~= "table" then
		return
	end
	for id in pairs(items) do
		if not character.bags[id] and not character.bank[id] then
			items[id] = nil
		end
	end
end

function Alts.ScanBags()
	if not me then
		return
	end
	me.free, me.total = Count(Data.HeldBags(), me.bags, me.items, me.bagCopies)
	me.money = type(GetMoney) == "function" and Plain(GetMoney(), "number") or me.money
	Forget(me)
	me.seen = Now()
end

function Alts.ScanBank()
	local bank = ns.Bank
	if not me or not bank or type(bank.Tabs) ~= "function" then
		return
	end
	local character, account = bank.Types()
	if bank.CanView(character) then
		me.bankFree, me.bankTotal = Count(bank.Tabs(character), me.bank, me.items, me.bankCopies)
	end
	if bank.CanView(account) then
		Count(bank.Tabs(account), store.warband)
	end
	Forget(me)
	me.seen = Now()
end

local function ScanSoon()
	if scanQueued or not me then
		return
	end
	scanQueued = true
	C_Timer.After(SCAN_DELAY, function()
		scanQueued = false
		if me then
			Alts.ScanBags()
		end
	end)
end

local function BankChanged()
	if me and atBank then
		Alts.ScanBank()
	end
end

local function BankOpened()
	atBank = true
	if me then
		Alts.ScanBank()
	end
end

local function BankClosed()
	atBank = false
end

local function ItemID(data)
	local id = data.id
	if Data.IsSecret(id) then
		return nil
	end
	if type(id) ~= "number" then
		local link = data.hyperlink
		local item = C_Item
		if not Data.IsSecret(link) and type(link) == "string" and item and type(item.GetItemInfoInstant) == "function" then
			id = Plain((item.GetItemInfoInstant(link)), "number")
		end
	end
	return Plain(id, "number")
end

local function Counts(character, id, own)
	local bags = not own and Plain(character.bags and character.bags[id], "number") or 0
	local bank = Plain(character.bank and character.bank[id], "number") or 0
	if bags <= 0 and bank <= 0 then
		return nil
	end
	local parts = {}
	if bags > 0 then
		parts[#parts + 1] = format(L["%d in bags"], bags)
	end
	if bank > 0 then
		parts[#parts + 1] = format(L["%d in bank"], bank)
	end
	return table.concat(parts, ", "), bags + bank
end

function Alts.Characters()
	local list = {}
	if not store then
		return list
	end
	for key, character in pairs(store.characters) do
		if type(character) == "table" then
			list[#list + 1] = { key = key, name = character.name or key, realm = character.realm, class = character.class, own = key == myKey }
		end
	end
	local names = {}
	for _, row in ipairs(list) do names[row.name] = (names[row.name] or 0) + 1 end
	for _, row in ipairs(list) do
		if names[row.name] > 1 then row.name = row.realm and row.name .. "-" .. row.realm or row.key end
	end
	sort(list, function(a, b)
		if a.own ~= b.own then
			return a.own
		end
		return tostring(a.name) < tostring(b.name)
	end)
	return list
end

function Alts.Money()
	local list = {}
	for _, character in ipairs(Alts.Characters()) do
		local money = Plain(store.characters[character.key].money, "number")
		if character.own and type(GetMoney) == "function" then
			money = Plain(GetMoney(), "number") or money
		end
		if money then
			list[#list + 1] = { name = character.name, class = character.class, money = money }
		end
	end
	return list
end

local function SavedItem(id, count, entry, facts)
	return {
		id = id, count = count, icon = entry.icon, quality = entry.quality, name = entry.name,
		noValue = facts.noValue, bound = facts.bound, isNew = facts.new, level = facts.level,
	}
end

local function File(list, filed, item, cat, rank)
	local shared = filed[cat]
	if shared then
		shared.count = shared.count + item.count
		shared.copies[#shared.copies + 1] = item
		return
	end
	item.cat, item.rank, item.copies = cat, rank[cat], { item }
	filed[cat] = item
	list[#list + 1] = item
end

local function Entries(counts, copies, items, rank)
	local list = {}
	for id, count in pairs(counts) do
		local entry = type(items) == "table" and items[id] or nil
		local found = type(copies) == "table" and type(copies[id]) == "table" and copies[id] or nil
		if type(entry) == "table" and Plain(count, "number") and found then
			local filed = {}
			for _, facts in ipairs(found) do
				local item = SavedItem(id, Plain(facts.count, "number") or 0, entry, facts)
				File(list, filed, item, Data.Category(Data.SavedRecord(item)), rank)
			end
		elseif type(entry) == "table" and Plain(count, "number") then
			local item = SavedItem(id, count, entry, entry)
			File(list, {}, item, rank[entry.cat] and entry.cat or Data.Category(Data.SavedRecord(item)), rank)
		end
	end
	sort(list, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		if tostring(a.name) ~= tostring(b.name) then
			return tostring(a.name) < tostring(b.name)
		end
		return a.id < b.id
	end)
	return list
end

function Alts.View(key)
	local character = store and type(key) == "string" and store.characters[key] or nil
	if type(character) ~= "table" then
		return nil
	end
	local rank = {}
	for index, category in ipairs(Data.Categories()) do
		rank[category.key] = index
	end
	return {
		key = key, name = character.name or key, class = character.class, own = key == myKey,
		bags = Entries(character.bags or {}, character.bagCopies, character.items, rank),
		bank = Entries(character.bank or {}, character.bankCopies, character.items, rank),
		free = Plain(character.free, "number"), total = Plain(character.total, "number"),
		bankFree = Plain(character.bankFree, "number"), bankTotal = Plain(character.bankTotal, "number"),
		money = Plain(character.money, "number"),
	}
end

function Alts.Lines(id)
	local saved = store
	if not saved or not id then
		return {}
	end
	local lines = {}
	for _, row in ipairs(Alts.Characters()) do
		local text, total = Counts(saved.characters[row.key], id, row.own)
		if text then
			row.text, row.total = text, total
			lines[#lines + 1] = row
		end
	end
	local warband = Plain(saved.warband[id], "number")
	if warband and warband > 0 then
		lines[#lines + 1] = { name = L["Warband bank"], text = tostring(warband), total = warband }
	end
	return lines
end

local function OnTooltip(tooltip, data)
	if not store or not Settings.Get("altCounts") or type(data) ~= "table" or type(tooltip) ~= "table" or type(tooltip.AddDoubleLine) ~= "function" then
		return
	end
	local id = ItemID(data)
	if not id then
		return
	end
	local lines = Alts.Lines(id)
	local rr, rg, rb = Tokens.Color("text")
	local shown = 0
	local rest, restTotal = 0, 0
	for _, line in ipairs(lines) do
		if not line.key or shown < Alts.MAX_LINES then
			shown = shown + 1
			local lr, lg, lb
			if line.class then
				lr, lg, lb = Theme.ClassColor(line.class)
			else
				lr, lg, lb = Tokens.Color("textEmphasis")
			end
			tooltip:AddDoubleLine(line.name, line.text, lr, lg, lb, rr, rg, rb)
		else
			rest, restTotal = rest + 1, restTotal + line.total
		end
	end
	if rest > 0 then
		local mr, mg, mb = Tokens.Color("muted")
		tooltip:AddDoubleLine(rest == 1 and L["1 more character"] or format(L["%d more characters"], rest), tostring(restTotal), mr, mg, mb, rr, rg, rb)
	end
end

local function Register()
	if registered then
		return
	end
	local processor = TooltipDataProcessor
	if type(processor) ~= "table" or type(processor.AddTooltipPostCall) ~= "function" then
		ns.Log("TooltipDataProcessor is missing; the other characters' counts are saved but not shown in tooltips")
		return
	end
	local types = Enum and Enum.TooltipDataType
	local kind = type(types) == "table" and types.Item or nil
	if kind == nil then
		kind = processor.AllTypes
	end
	if kind == nil then
		ns.Log("TooltipDataProcessor has no item type; the other characters' counts are not shown in tooltips")
		return
	end
	registered = true
	processor.AddTooltipPostCall(kind, function(tooltip, data)
		K.Call(OnTooltip, tooltip, data)
	end)
end

ns.On(Alts, "BAG_UPDATE_DELAYED", ScanSoon)
ns.On(Alts, "BAG_CONTAINER_UPDATE", ScanSoon)
ns.On(Alts, "BANKFRAME_OPENED", BankOpened)
ns.On(Alts, "BANKFRAME_CLOSED", BankClosed)
ns.On(Alts, "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(_, kind)
	if Data.IsBanker(kind) and not atBank then
		BankOpened()
	end
end)
ns.On(Alts, "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(_, kind)
	if Data.IsBanker(kind) then
		BankClosed()
	end
end)
ns.On(Alts, "BANK_TABS_CHANGED", BankChanged)
ns.On(Alts, "PLAYERBANKSLOTS_CHANGED", BankChanged)
ns.On(Alts, "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED", BankChanged)
ns.On(Alts, "PLAYER_LOGOUT", function()
	if me then
		Alts.ScanBags()
	end
end)

function Alts.Enable()
	local Store = K.Store
	if not Store or not Store.IsLoaded or not Store.IsLoaded() then
		ns.Log("saved data is not loaded; the other characters' counts stay off")
		return
	end
	store = Table()
	Prune(store)
	me = Me(store)
	if not me then
		ns.Log("the character is not known yet; its counts are saved once it is")
	else
		Alts.ScanBags()
	end
	Register()
end

function Alts.Disable()
	if me then
		K.Call(Alts.ScanBags)
	end
	me = nil
	store = nil
	atBank = false
end
