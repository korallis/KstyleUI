-- Grouping.lua: Compact Bags' grouping pass: the section each slot falls in, the empty slots packed into one tile, the stacks merged into one, and how much of a new item was picked up.
local _, ns = ...

local Data, L = ns.Data, ns.L
local max, min = math.max, math.min

local Grouping = {}
ns.Grouping = Grouping

local BIND_LABELS = { [2] = L["BoE"], [9] = L["WuE"] }
Grouping.BIND_LABELS = BIND_LABELS

local SLOT_RANK = {}
for i, loc in ipairs({
	"INVTYPE_HEAD", "INVTYPE_NECK", "INVTYPE_SHOULDER", "INVTYPE_CLOAK", "INVTYPE_CHEST", "INVTYPE_ROBE", "INVTYPE_BODY", "INVTYPE_TABARD",
	"INVTYPE_WRIST", "INVTYPE_HAND", "INVTYPE_WAIST", "INVTYPE_LEGS", "INVTYPE_FEET", "INVTYPE_FINGER", "INVTYPE_TRINKET", "INVTYPE_WEAPON",
	"INVTYPE_2HWEAPON", "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE", "INVTYPE_RANGED",
	"INVTYPE_RANGEDRIGHT", "INVTYPE_THROWN", "INVTYPE_RELIC",
}) do
	SLOT_RANK[loc] = i
end

local function Join(a, b)
	return b and (a .. " \194\183 " .. b) or a
end

local function Global(name)
	return Data.Plain(_G[name], "string")
end

function Grouping.Categories()
	local ranks, labels = {}, {}
	for i, category in ipairs(Data.Categories()) do
		ranks[category.key], labels[category.key] = i, category.label
	end
	return ranks, labels
end

function Grouping.Key(record, o, ranks, labels)
	if o.byBag then
		local key = "bag" .. record.bag
		labels[key] = labels[key] or Data.BagName(record.bag)
		return key, labels[key], record.bag
	end
	local key = Data.Category(record)
	local category = key
	if o.recent and record.isNew and not (o.carried and o.carried[record.itemID]) then
		return "recent", L["Recent items"], 0
	end
	local label, rank = labels[key] or key, ranks[key] or 0
	if record.empty or not (o.sets or o.slot or o.types or o.nest) then
		return key, label, rank, key
	end
	local info = Data.Info(record)
	local sub, subRank = nil, 0
	if key == "equipment" then
		local set = o.sets and not (record.bound == false and BIND_LABELS[info.bind]) and Data.SetName(record.itemID)
		if set then
			key, label, rank = "set:" .. set, set, rank - 0.5
		elseif o.slot and SLOT_RANK[info.equipLoc] then
			sub, subRank = Global(info.equipLoc) or info.equipLoc, SLOT_RANK[info.equipLoc]
		elseif o.types then
			sub = info.subType
		end
	elseif key == "tradeGoods" and o.types then
		sub = info.subType
	end
	local expansion = o.nest and info.expansion
	if expansion then
		label = Join(label, Global("EXPANSION_NAME" .. expansion) or tostring(expansion))
		rank = rank + (99 - min(max(expansion, 0), 99)) / 100
	end
	if sub then
		label = Join(label, sub)
		rank = rank + subRank / 10000
	end
	if expansion or sub then
		key = key .. "|" .. tostring(expansion or "") .. "|" .. (sub or "")
	end
	return key, label, rank, category
end

function Grouping.NewPass(o, packed)
	return { o = o, packed = packed, families = {}, stacks = {}, merged = {}, recent = {} }
end

function Grouping.DrawsTile(pass, slot, record, key, out)
	local o = pass.o
	local family = key == "empty" and pass.packed and (pass.families[slot.bag] or Data.BagFamily(slot.bag)) or nil
	if family then
		pass.families[slot.bag] = family
	end
	local stack = family and pass.stacks[family]
	local into = not record.empty and record.itemID and (key == "recent" and o.gained or key ~= "recent" and o.merge and Data.BuiltinCategory(record) ~= "equipment") and (key .. "#" .. record.itemID) or nil
	local first = into and pass.merged[into]
	if out then
		slot.packed = nil
		return false
	elseif stack then
		stack.packed = stack.packed + 1
		return false
	elseif first then
		if key ~= "recent" then
			first.shownCount = (first.shownCount or first.record.count or 1) + (record.count or 1)
		end
		return false
	end
	if family then
		pass.stacks[family] = slot
		slot.packed = 1
	else
		slot.packed = nil
	end
	if into then
		pass.merged[into] = slot
		if key == "recent" then
			pass.recent[record.itemID] = slot
		end
	end
	return true
end

function Grouping.TrackRecent(slots, recent, before, gained)
	local counts, new = {}, {}
	for _, slot in ipairs(slots) do
		local record, id = slot.record, slot.record.itemID
		if not record.empty and id then
			counts[id] = (counts[id] or 0) + (record.count or 1)
			if record.isNew then
				new[id] = true
			end
		end
	end
	for id in pairs(new) do
		gained[id] = before and (gained[id] or 0) + max(0, counts[id] - (before[id] or 0)) or gained[id] or counts[id]
	end
	for id, slot in pairs(recent) do
		slot.shownCount = gained[id]
	end
	return counts
end
