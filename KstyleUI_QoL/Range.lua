-- Range.lua: how far away the target is, as a band of yards ("30-35", "30+" or "30") in a Layout element, green while the longest of your spells that answers for the target reaches it and orange past it, and whether it is out of reach for the crosshair's colour. The band comes from C_Spell.IsSpellInRange on one known spell for each range, read from the spellbook when spells or talents change, learned spells only, harmful spells for an enemy and helpful ones otherwise, with Attack for melee; a spell with a minimum range answers false on both sides of its band, so its false counts only once the target is known to be past that minimum; it is read again on a target change and every POLL seconds while there is a target and a reader is on. Spells of one range are asked in turn, the smallest minimum range first, until one answers for the target. A range is unknown while it answers secret, or nil after answering this target before; one that never answered this target is left out; a new reading shows only when no range it rests on is unknown (every range, for orange), and a target change forgets them all. The reading follows the target whether or not a Layout rule shows the readout; switched off, it is cleared and its element parked, so Layout watches nothing for it; with no reading the text is hidden, so it draws nothing.
local _, ns = ...

local K, L = ns.K, ns.L
local Widgets, Tokens = K.Widgets, K.Tokens

local OWNER, KEY = "QoL.range", "qol.range"
local POLL, MELEE, ATTACK, WIDTH = 0.2, 5, 6603, 80
local FORMATS = { range = "%d-%d", plus = "%d+", min = "%d" }

local holder, ticker, scanned
local lists = { harm = {}, help = {} }
local answered = { harm = {}, help = {} }
local low, high, reach, unknown
ns.rangeOut = false

local function Scan()
	local book, spell, E = C_SpellBook, C_Spell, Enum
	local bank = E and E.SpellBookSpellBank and E.SpellBookSpellBank.Player
	local learned = E and E.SpellBookItemType and E.SpellBookItemType.Spell
	local seen = { harm = { [MELEE] = { { ATTACK, 0 } } }, help = {} }
	if book and spell and bank and type(book.GetNumSpellBookSkillLines) == "function" and type(spell.GetSpellInfo) == "function" then
		for line = 1, ns.Number(ns.Ask(book.GetNumSpellBookSkillLines)) or 0 do
			local info = ns.Ask(book.GetSpellBookSkillLineInfo, line)
			local first, count = type(info) == "table" and ns.Number(info.itemIndexOffset), type(info) == "table" and ns.Number(info.numSpellBookItems)
			for slot = (first or 0) + 1, (first or 0) + (count or 0) do
				local item = ns.Ask(book.GetSpellBookItemInfo, slot, bank)
				local id = type(item) == "table" and item.itemType == learned and not item.isPassive and ns.Number(item.spellID)
				local data = id and ns.Ask(spell.GetSpellInfo, id)
				local near = type(data) == "table" and ns.Number(data.minRange)
				local range = near and ns.Number(data.maxRange)
				local kind = range and range > 0 and (ns.Ask(spell.IsSpellHarmful, id) == true and "harm" or ns.Ask(spell.IsSpellHelpful, id) == true and "help")
				if kind then
					local probes = seen[kind][range] or {}
					seen[kind][range] = probes
					probes[#probes + 1] = { id, near }
				end
			end
		end
	end
	for kind, ranges in pairs(seen) do
		local list = {}
		for range, probes in pairs(ranges) do
			table.sort(probes, function(a, b) return a[2] < b[2] or a[2] == b[2] and a[1] < b[1] end)
			list[#list + 1] = { range, probes }
		end
		table.sort(list, function(a, b) return a[1] < b[1] end)
		lists[kind] = list
	end
	scanned = true
end

local function Answer(inRange, probes)
	local secret
	for _, probe in ipairs(probes) do
		local answer = inRange(probe[1], "target")
		if ns.IsSecret(answer) then
			secret = true
		elseif answer == true or answer == false then
			return answer, probe[2]
		end
	end
	return nil, nil, secret
end

local function Band()
	local inRange = C_Spell and C_Spell.IsSpellInRange
	low, high, reach, unknown = nil, nil, nil, false
	if ns.Ask(UnitExists, "target") ~= true or type(inRange) ~= "function" then return nil end
	local kind = ns.Ask(UnitCanAttack, "player", "target") == true and "harm" or "help"
	local list, before = lists[kind], answered[kind]
	for _, band in ipairs(list) do
		local range = band[1]
		local answer, near, secret = Answer(inRange, band[2])
		if answer ~= nil then before[range] = true end
		if answer == true then
			high = range
			break
		elseif answer == false then
			reach = range
			if near <= (low or 0) then low = range end
		elseif secret or before[range] then
			unknown = true
		end
	end
	return (low or high) and list
end

function ns.RangeText(near, far)
	local format = ns.Get("rangeFormat")
	if format == "range" and not (near and far) then format = near and "plus" or "range" end
	return string.format(FORMATS[format], near or 0, far or near or 0)
end

function ns.RangeColor(past)
	if past then return K.ColorVision.Color(3, Tokens.Color("legendary")) end
	return K.ColorVision.Color(1, Tokens.Color("friendly"))
end

function ns.PaintRange(text, box, past)
	Widgets.ApplyFont(text, (Tokens.Font("number")), ns.Get("rangeSize") * K.Theme.FontScale(), "OUTLINE")
	text:SetTextColor(ns.RangeColor(past))
	local align, h = ns.Get("rangeAlign"), Widgets.LineHeight(text)
	text:ClearAllPoints()
	Widgets.Point(text, align, box, align, 0, 0)
	text:SetJustifyH(align)
	Widgets.Size(box, WIDTH * ns.Get("rangeSize") / ns.defaults.rangeSize, h)
end

local function Wanted()
	return ns.running and (ns.Get("rangeText") or ns.Get("crosshairRange") and ns.Get("crosshair") ~= "none")
end

local function Paint()
	local value = holder.read and ns.RangeText(holder.near, holder.far) or ""
	local past = holder.read and holder.beyond or false
	if value == holder.value and past == holder.past then return end
	holder.value, holder.past = value, past
	holder.text:SetText(value)
	holder.text:SetTextColor(ns.RangeColor(past))
	holder.text:SetShown(value ~= "")
end

local function Read(near, far, beyond)
	holder.read, holder.near, holder.far, holder.beyond = near ~= nil or far ~= nil, near, far, beyond
	Paint()
end

local function Showing()
	return holder ~= nil and ns.running and ns.Get("rangeText")
end

local function Update()
	local list = Wanted() and Band()
	if Showing() then
		if ns.Ask(UnitExists, "target") ~= true then
			Read(nil, nil, false)
		elseif list and not unknown then
			Read(low, high, high == nil and low == reach)
		end
	end
	local cutoff = list and (ns.Get("crosshairMelee") and MELEE or list[#list][1]) or nil
	local out = cutoff ~= nil and low ~= nil and low >= cutoff
	if out ~= ns.rangeOut then
		ns.rangeOut = out
		local cross = ns.AidFrames()
		if cross then ns.CrossColor(cross) end
	end
end

local function Target()
	local watch = Wanted() and ns.Ask(UnitExists, "target") == true
	if watch and not ticker and C_Timer and type(C_Timer.NewTicker) == "function" then
		ticker = C_Timer.NewTicker(POLL, Update)
	elseif not watch and ticker then
		ticker:Cancel()
		ticker = nil
	end
	Update()
end

local function Forget()
	answered.harm, answered.help = {}, {}
	if holder then Read(nil, nil, false) end
end

local function NewTarget()
	Forget()
	Target()
end

local function Rescan()
	Scan()
	Update()
end

local EVENTS = { PLAYER_TARGET_CHANGED = NewTarget, SPELLS_CHANGED = Rescan, PLAYER_TALENT_UPDATE = Rescan }

local function Sync()
	local on = Wanted()
	for event, fn in pairs(EVENTS) do
		if on then K.Events.Register(OWNER, event, fn) else K.Events.Unregister(OWNER, event) end
	end
	local shown = ns.running and ns.Get("rangeText")
	if shown and not holder then
		holder = CreateFrame("Frame", nil, K.Scale.Root())
		holder:SetFrameStrata("BACKGROUND")
		holder.text = Widgets.FontString(holder, "OVERLAY")
		holder.Restyle = function(self) ns.PaintRange(self.text, self, self.past) end
		Widgets.Track(holder)
		Widgets.Place(holder, KEY, { anchor = "CENTER", x = -90, y = 0 }, { label = L["Target distance"], module = ns.MODULE, scalable = true })
	end
	if holder then
		K.Layout.SetLive(KEY, shown)
		if shown then
			holder:Show()
			K.Layout.Park(KEY, false)
			holder:Restyle()
			holder.value = nil
			Paint()
		else
			K.Layout.Park(KEY, true)
			holder:Hide()
			Forget()
		end
	end
	if on and not scanned then Scan() end
	scanned = on and scanned
	Target()
end

ns.AddPart({
	name = "range",
	Start = Sync,
	Stop = Sync,
	Setting = function(key)
		if key == nil or type(key) == "string" and (key:find("^range") or key:find("^crosshair")) then Sync() end
	end,
})
