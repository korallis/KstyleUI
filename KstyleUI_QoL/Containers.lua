-- Containers.lua: opening the containers in the bags, one at a time, out of combat and while no merchant, mail, bank, trade, auction house, guild bank or loot window is open; a container opens only when the game says it is unlocked and, while warbound ones are left, not warbound, and a stack that did not open is passed over only while it sits unchanged in its slot. It listens for bag and window changes only while the switch is on. It is a QoL part of its own: it starts and stops with QoL, after the combat log and before the transforms, and a setting change tries a container only when the setting is opening's own.
local _, ns = ...

local K = ns.K

local OWNER = "QoL.containers"
local HOLD = { "MerchantFrame", "MailFrame", "BankFrame", "TradeFrame", "AuctionHouseFrame", "GuildBankFrame", "LootFrame" }
local EVENTS = { "BAG_UPDATE_DELAYED", "LOOT_CLOSED", "MAIL_CLOSED", "MERCHANT_CLOSED", "BANKFRAME_CLOSED", "TRADE_CLOSED", "AUCTION_HOUSE_CLOSED",
	"GUILDBANKFRAME_CLOSED", "PLAYER_REGEN_ENABLED" }
local OPENING = { autoOpen = true, openSkipWarbound = true }

local stuck, opened = {}, nil

local function Warbound(id)
	return ns.Get("openSkipWarbound") and (type(C_Item) ~= "table" or ns.Ask(C_Item.IsItemBindToAccount, id) ~= false)
end

local function Holds(bags, attempt)
	local info = bags.GetContainerItemInfo(attempt.bag, attempt.slot)
	return type(info) == "table" and ns.Number(info.itemID) == attempt.id and ns.Number(info.stackCount) == attempt.count
end

local function ForgetChanged(bags)
	if opened and not Holds(bags, opened) then opened = nil end
	for _, slots in pairs(stuck) do
		for slot, attempt in pairs(slots) do
			if not Holds(bags, attempt) then slots[slot] = nil end
		end
	end
end

local function Open()
	local bags = C_Container
	if not (ns.running and ns.Get("autoOpen")) or type(bags) ~= "table" or type(bags.GetContainerItemInfo) ~= "function" or type(bags.UseContainerItem) ~= "function"
		or type(bags.GetContainerNumSlots) ~= "function" then return end
	ForgetChanged(bags)
	if ns.Ask(InCombatLockdown) ~= false then return end
	for _, name in ipairs(HOLD) do
		local frame = _G[name]
		if type(frame) == "table" and ns.True(frame:IsShown()) then return end
	end
	if opened then
		stuck[opened.bag] = stuck[opened.bag] or {}
		stuck[opened.bag][opened.slot] = opened
		opened = nil
	end
	for bag = 0, ns.Number(NUM_BAG_SLOTS) or 4 do
		for slot = 1, ns.Number(bags.GetContainerNumSlots(bag)) or 0 do
			local info = bags.GetContainerItemInfo(bag, slot)
			local id = type(info) == "table" and ns.Number(info.itemID)
			if id and not (stuck[bag] and stuck[bag][slot]) and ns.True(info.hasLoot) and not ns.IsSecret(info.isLocked) and info.isLocked == false and not Warbound(id) then
				opened = { bag = bag, slot = slot, id = id, count = ns.Number(info.stackCount) }
				bags.UseContainerItem(bag, slot)
				return
			end
		end
	end
end

local function Sync()
	local on = ns.running and ns.Get("autoOpen")
	for _, event in ipairs(EVENTS) do
		if on then K.Events.Register(OWNER, event, Open) else K.Events.Unregister(OWNER, event) end
	end
	if on then Open() else stuck, opened = {}, nil end
end

ns.AddPart({
	name = "containers",
	Start = Sync,
	Stop = Sync,
	Setting = function(key)
		if key == nil or OPENING[key] then Sync() end
	end,
})
