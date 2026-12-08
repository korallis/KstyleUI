-- Range.lua: how far away the target is, as a band of yards ("30-35", "30+" or "30") in a Layout element, green while one of your spells answers that it reaches the target and orange once the longest of them proves it is past, and whether it is out of reach for the crosshair's colour. The spells come from the spellbook when spells or talents change: learned spells only, harmful ones for an enemy and helpful ones otherwise (a spell that is both serves both), with Attack for melee, and a learned spell whose description is briefly missing keeps its last range. Each is asked with C_Spell.IsSpellInRange, nearest first, on a target change and every POLL seconds while there is a target and a reader is on. Evidence is kept per spell for the current target (DC-20261208-3 decisions, 15:55): green needs a spell that says yes, the nearest such range being the upper end; a no counts toward the lower end only from a spell whose minimum range is at or below the end already proven, since a minimum-range spell also says no inside its minimum; orange needs the longest answering spell's no to count; a secret answer, or none from a spell that answered this target before, is unknown, and while anything unknown could change the shown band the last reading of the target stays. A fresh target shows nothing until a reading is proven, a target no spell can check hides the text, and the band is rounded outward so it always holds the target. The reading follows the target whether or not a Layout rule shows the readout; switched off, it is cleared and its element parked, so Layout watches nothing for it; with no reading the text is hidden, so it draws nothing.
local _, ns = ...

local K, L = ns.K, ns.L
local Widgets, Tokens = K.Widgets, K.Tokens

local OWNER, KEY = "QoL.range", "qol.range"
local POLL, MELEE, ATTACK, WIDTH = 0.2, 5, 6603, 80
local FORMATS = { range = "%d-%d", plus = "%d+", min = "%d" }

local holder, ticker, scanned
local lists, known, seen = { harm = {}, help = {} }, {}, {}
local low, high, reach, verdict
ns.rangeOut = false

local function Probe(spell, id)
	local data = ns.Ask(spell.GetSpellInfo, id)
	if type(data) ~= "table" then return known[id] end
	local near = ns.Number(data.minRange)
	local range = near and ns.Number(data.maxRange)
	if range and range > 0 then
		return { range, near, ns.Ask(spell.IsSpellHarmful, id) == true, ns.Ask(spell.IsSpellHelpful, id) == true }
	end
end

local function Sorted(list)
	table.sort(list, function(a, b) return a[2] < b[2] or a[2] == b[2] and (a[3] < b[3] or a[3] == b[3] and a[1] < b[1]) end)
	return list
end

local function Scan()
	local book, spell, E = C_SpellBook, C_Spell, Enum
	local bank = E and E.SpellBookSpellBank and E.SpellBookSpellBank.Player
	local learned = E and E.SpellBookItemType and E.SpellBookItemType.Spell
	local found = { [ATTACK] = { MELEE, 0, true, false } }
	if book and spell and bank and type(book.GetNumSpellBookSkillLines) == "function" and type(spell.GetSpellInfo) == "function" then
		for line = 1, ns.Number(ns.Ask(book.GetNumSpellBookSkillLines)) or 0 do
			local info = ns.Ask(book.GetSpellBookSkillLineInfo, line)
			local first, count = type(info) == "table" and ns.Number(info.itemIndexOffset), type(info) == "table" and ns.Number(info.numSpellBookItems)
			for slot = (first or 0) + 1, (first or 0) + (count or 0) do
				local item = ns.Ask(book.GetSpellBookItemInfo, slot, bank)
				local id = type(item) == "table" and item.itemType == learned and not item.isPassive and ns.Number(item.spellID)
				if id then found[id] = Probe(spell, id) or found[id] end
			end
		end
	end
	known = found
	local harm, help = {}, {}
	for id, entry in pairs(known) do
		if entry[3] then harm[#harm + 1] = { id, entry[1], entry[2] } end
		if entry[4] then help[#help + 1] = { id, entry[1], entry[2] } end
	end
	lists.harm, lists.help = Sorted(harm), Sorted(help)
	scanned = true
end

local function Band()
	local inRange = C_Spell and C_Spell.IsSpellInRange
	low, high, reach, verdict = nil, nil, nil, nil
	if ns.Ask(UnitExists, "target") ~= true or type(inRange) ~= "function" then return nil end
	local list = lists[ns.Ask(UnitCanAttack, "player", "target") == true and "harm" or "help"]
	local unknown, answered
	for _, probe in ipairs(list) do
		local id, range = probe[1], probe[2]
		local answer = inRange(id, "target")
		if ns.IsSecret(answer) or answer == nil and seen[id] then
			unknown = unknown or range
		elseif answer == true then
			seen[id], answered, high = true, true, range
			break
		elseif answer == false then
			seen[id], answered, reach = true, true, range
			if probe[3] <= (low or 0) then low = range end
		end
	end
	if high then
		verdict = (unknown == nil or unknown >= high) and "near" or nil
	elseif not (answered or unknown) then
		verdict = "none"
	elseif unknown == nil and low ~= nil and low == reach then
		verdict = "far"
	end
	return (low or high) and list
end

function ns.RangeText(near, far)
	near, far = near and math.floor(near), far and math.ceil(far)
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
		if ns.Ask(UnitExists, "target") ~= true or verdict == "none" then
			Read(nil, nil, false)
		elseif verdict == "near" then
			Read(low, high, false)
		elseif verdict == "far" then
			Read(reach, nil, true)
		end
	end
	local cutoff = list and (ns.Get("crosshairMelee") and MELEE or list[#list][2]) or nil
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
	seen = {}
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
