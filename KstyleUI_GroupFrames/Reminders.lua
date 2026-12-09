-- Reminders.lua: the missing buff on each group frame, the first buff you know any rank of that a member it is chosen for lacks, kept in one state: nothing is read unless Missing buffs has a place and the frames are active and running, reads pass a latch only a restriction event and a plain false from the game open, and the caches start fresh on each way in.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Settings, Style, Unit, Frames, Auras = ns.Settings, ns.Style, ns.Unit, ns.Frames, ns.Auras
local Plain, issecretvalue = Unit.Plain, Unit.IsSecret

local Reminders = {}
ns.Reminders = Reminders

local BUFFS = {
	{ key = "fortitude", who = "fortitudeWho", spells = { { 1243, 1244, 1245, 2791, 10937, 10938 }, { 21562, 21564 } } },
	{ key = "wild", who = "wildWho", spells = { { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, { 21849, 21850 } } },
	{ key = "intellect", who = "intellectWho", spells = { { 1459, 1460, 1461, 10156, 10157 }, { 23028 } } },
	{ key = "spirit", who = "spiritWho", spells = { { 14752, 14818, 14819, 27841 }, { 27681 } } },
	{ key = "thorns", who = "thornsWho", spells = { { 467, 782, 1075, 8914, 9756, 9910 } } },
	{ key = "salvation", who = "salvationWho", spells = { { 1038 }, { 25895 } } },
	{ key = "MIGHT", spells = { { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, { 25782, 25916 } }, blessing = true },
	{ key = "WISDOM", spells = { { 19742, 19850, 19852, 19853, 19854, 25290 }, { 25894, 25918 } }, blessing = true },
	{ key = "KINGS", spells = { { 20217 }, { 25898 } }, blessing = true },
}
local SAMPLE_HEALER_NEEDS = { EVERYONE = true, HEALER = true, MANA = true, NOT_TANK = true }
local ROLE_BLESSING = { TANK = "tankBlessing", HEALER = "healerBlessing" }
local CHOICES = { ["reminders.tankBlessing"] = true, ["reminders.healerBlessing"] = true, ["reminders.damageBlessing"] = true }
for _, buff in ipairs(BUFFS) do
	if buff.who then CHOICES["reminders." .. buff.key], CHOICES["reminders." .. buff.who] = true, true end
end
for _, class in ipairs(Settings.CLASSES) do CHOICES["reminders.bless" .. class] = true end
local FILTER = "HELPFUL"
local MANA = 0
local OWNER, RESTRICTION = Settings.MODULE .. ":reminders", "ADDON_RESTRICTION_STATE_CHANGED"
local OPEN, FROZEN = "open", "frozen"

local state = { live = false, observing = false, gate = OPEN, seen = 0, pending = false, frozenAt = 0, known = nil, readable = {}, forgetting = false }

local function Live()
	return Settings.current.reminders.place ~= "NONE" and Frames.Active() and Unit.running == true and K.Modules.IsEnabled(Settings.MODULE)
end

local function AurasReadable()
	local secrets = C_Secrets
	if not (secrets and type(secrets.ShouldAurasBeSecret) == "function") then return false end
	local ok, secret = pcall(secrets.ShouldAurasBeSecret)
	return ok and Plain(secret, "boolean") == false
end

local function KnownRank(book, buff)
	for _, ranks in ipairs(buff.spells) do
		for _, id in ipairs(ranks) do
			local ok, has = pcall(book.IsSpellKnown, id)
			if ok and Plain(has, "boolean") then return id end
		end
	end
end

local function Known()
	if state.known then return state.known end
	local known = {}
	state.known = known
	local book, spell = C_SpellBook, C_Spell
	if not (book and type(book.IsSpellKnown) == "function" and spell and type(spell.GetSpellName) == "function") then
		Style.LogOnce("reminders", "C_SpellBook.IsSpellKnown or C_Spell.GetSpellName is missing; no missing buff shows")
		return known
	end
	for _, buff in ipairs(BUFFS) do
		local id = KnownRank(book, buff)
		if id then
			local names = {}
			for _, ranks in ipairs(buff.spells) do
				names[#names + 1] = Plain(spell.GetSpellName(ranks[1]), "string")
			end
			known[#known + 1] = { buff = buff, names = #names == #buff.spells and names or nil, icon = spell.GetSpellTexture and spell.GetSpellTexture(id) }
		end
	end
	return known
end

local function Forget()
	state.forgetting = false
	for entry in pairs(state.readable) do state.readable[entry] = nil end
end

local function Reset()
	state.known = nil
	Forget()
end

local function RanksReadable(secrets, entry)
	for _, ranks in ipairs(entry.buff.spells) do
		for _, id in ipairs(ranks) do
			local ok, secret = pcall(secrets.ShouldSpellAuraBeSecret, id)
			if not ok or Plain(secret, "boolean") ~= false then return false end
		end
	end
	return true
end

local function SpellsReadable(secrets, entry)
	local answer = state.readable[entry]
	if answer ~= nil then return answer end
	answer = RanksReadable(secrets, entry)
	if C_Timer and C_Timer.After then
		state.readable[entry] = answer
		if not state.forgetting then
			state.forgetting = true
			C_Timer.After(0, Forget)
		end
	end
	return answer
end

local function Has(unit, entry)
	local api, secrets = C_UnitAuras, C_Secrets
	if not (entry.names and api and type(api.GetAuraDataBySpellName) == "function" and secrets and type(secrets.ShouldSpellAuraBeSecret) == "function") then return nil end
	if not SpellsReadable(secrets, entry) then return nil end
	for _, name in ipairs(entry.names) do
		local ok, aura = pcall(api.GetAuraDataBySpellName, unit, name, FILTER)
		if not ok or issecretvalue(aura) then return nil end
		if type(aura) == "table" then return true end
	end
	return false
end

local function Role(unit)
	return Plain(UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit), "string")
end

local function HasTank()
	local unknown = false
	for _, unit in ipairs(Unit.Members()) do
		local role = Role(unit)
		if role == "TANK" then return true end
		unknown = unknown or role == nil
	end
	if unknown then return nil end
	return false
end

local function Blessing(class, role, cfg)
	local pick = class and cfg["bless" .. class]
	if pick ~= "ROLE" then return pick end
	return role and cfg[ROLE_BLESSING[role] or "damageBlessing"]
end

local function YouWithNoTank(unit)
	return UnitIsUnit ~= nil and Plain(UnitIsUnit(unit, "player"), "boolean") == true and HasTank() == false
end

local WHO = {
	EVERYONE = function() return true end,
	TANK = function(role, unit) return role == "TANK" or role ~= nil and YouWithNoTank(unit) end,
	HEALER = function(role) return role == "HEALER" end,
	DAMAGER = function(role) return role ~= nil and role ~= "TANK" and role ~= "HEALER" end,
	MANA = function(_, unit) return UnitPowerType ~= nil and Plain(UnitPowerType(unit), "number") == MANA end,
	NOT_TANK = function(role) return role ~= nil and role ~= "TANK" end,
}

local function Wanted(buff, unit, role, cfg)
	if buff.blessing then
		return Blessing(Plain(UnitClass and select(2, UnitClass(unit)), "string"), role, cfg) == buff.key
	end
	return cfg[buff.key] and WHO[cfg[buff.who]](role, unit)
end

local function Missing(f)
	if f.sample or not f.unit or f.status then return nil end
	local cfg = Settings.current.reminders
	local role = Role(f.unit)
	for _, entry in ipairs(Known()) do
		if Wanted(entry.buff, f.unit, role, cfg) then
			local has = Has(f.unit, entry)
			if has == nil then return nil end
			if not has then return entry end
		end
	end
end

local function Decide(f)
	local tile = f.reminder
	if not tile then return end
	local entry = Missing(f)
	tile.unit = f.unit
	if tile.entry ~= entry then
		tile.entry = entry
		if entry then tile.tile.icon:SetTexture(entry.icon) end
		tile:SetShown(entry ~= nil)
	end
end

local function Clear(f)
	local tile = f.reminder
	if not tile then return end
	tile.unit, tile.entry = nil, nil
	tile:Hide()
end

local function Freeze()
	state.gate, state.frozenAt = FROZEN, state.seen
	Unit.ForEach(Clear)
end

local function Readable()
	if state.gate == FROZEN then return false end
	if AurasReadable() then return true end
	Freeze()
	return false
end

local function Update(f)
	if Live() and f.reminder and Readable() then Decide(f) end
end

local function All()
	if Live() and Readable() then Unit.ForEach(Decide) end
end
Reminders.Refresh = All

function Reminders.Decides(key)
	return CHOICES[key] == true
end

local function Unchanged(info)
	if issecretvalue(info) or type(info) ~= "table" then return false end
	local full, added, removed = info.isFullUpdate, info.addedAuras, info.removedAuraInstanceIDs
	if issecretvalue(full) or issecretvalue(added) or issecretvalue(removed) then return false end
	return full == false and added == nil and removed == nil
end

Unit.extra[#Unit.extra + 1] = function(f)
	if f.reminder and f.reminder.unit ~= f.unit then Update(f) end
end
Unit.OnStatus = Update
Unit.Chain("UNIT_DISPLAYPOWER", Update)
Unit.HANDLERS.UNIT_AURA = function(f, _, info)
	if not Unchanged(info) then Update(f) end
end

local function Listen(f, on)
	if on and f.unit and Unit.running and not f.sample then
		f:RegisterUnitEvent("UNIT_AURA", f.unit)
	elseif f.reminder then
		f:UnregisterEvent("UNIT_AURA")
	end
end
Unit.changed[#Unit.changed + 1] = function(f)
	Listen(f, Settings.current.reminders.place ~= "NONE")
end

local function Layout(f, parts)
	local cfg = Settings.current.reminders
	local on = cfg.place ~= "NONE"
	if not on and not f.reminder then return end
	if not f.reminder then
		f.reminder = CreateFrame("Frame", nil, f.text)
		f.reminder:Hide()
		f.reminder:HookScript("OnShow", Widgets.Reanchor)
		f.reminder.tile = Auras.NewTile(f.reminder)
	end
	Listen(f, on)
	if on then
		local tile, d = f.reminder.tile, Settings.current.dispel
		local size, shift = Style.PinSize(f, cfg.size), 0
		if d.icon == cfg.place then
			local gap, other = Widgets.Snap(f, Tokens.Size("gapTiny")), Style.PinSize(f, d.iconSize)
			shift = cfg.place:find("RIGHT") and -(other + gap) or cfg.place:find("LEFT") and other + gap or Widgets.Snap(f, (other + size) / 2) + gap
		end
		Style.Pin(f, f.reminder, cfg.place, size, shift + cfg.x, cfg.y)
		if cfg.glow and not f.reminder.glow then f.reminder.glow = Widgets.Glow(f.reminder, { kind = "selection", spread = Tokens.Size("gapSmall") }) end
		if f.reminder.glow then f.reminder.glow:SetIntensity(cfg.glow and 1 or 0) end
		tile.chrome:Restyle()
		tile.chrome:SetRimAccent(Style.Accent())
		Auras.PlaceIcon(tile)
		local zoom = Settings.current.auras.zoom
		tile.icon:SetTexCoord(zoom, 1 - zoom, zoom, 1 - zoom)
	end
end
Style.appliers[#Style.appliers + 1] = Layout

local function PaintSample(f, sample)
	local tile = f.reminder
	if not tile then return end
	local cfg, buff = Settings.current.reminders, nil
	for _, each in ipairs(BUFFS) do
		if each.blessing and Blessing(sample.class, sample.role or "NONE", cfg) == each.key or not each.blessing and cfg[each.key] and SAMPLE_HEALER_NEEDS[cfg[each.who]] then
			buff = each
			break
		end
	end
	local icon = buff and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(buff.spells[1][1])
	tile.tile.icon:SetTexture(icon)
	tile:SetShown(cfg.place ~= "NONE" and sample.role == "HEALER" and icon ~= nil)
end
Style.painters[#Style.painters + 1] = PaintSample

local function Activating(phase)
	local states = Enum and Enum.AddOnRestrictionState
	return states ~= nil and Plain(phase, "number") == states.Activating
end

local function Recheck()
	if AurasReadable() then
		state.gate = OPEN
		return true
	end
	Freeze()
	return false
end

local function Settle(seen)
	if seen ~= state.seen then return end
	state.pending = false
	if Live() and Recheck() then Unit.ForEach(Decide) end
end

local function OnRestriction(_, _, phase)
	local seen = state.seen + 1
	state.seen, state.pending = seen, Activating(phase)
	Reset()
	if state.pending and C_Timer and C_Timer.After then
		C_Timer.After(0, function() Settle(seen) end)
	end
	if not Live() then return end
	if state.pending then
		Freeze()
	elseif Recheck() then
		Unit.ForEach(Decide)
	end
end

local function Observe(running)
	if running == state.observing then return end
	state.observing = running
	if running then
		state.gate, state.frozenAt = OPEN, state.seen
		K.Events.Register(OWNER, RESTRICTION, OnRestriction)
	else
		K.Events.Unregister(OWNER, RESTRICTION)
	end
end

local function Start()
	Reset()
	if state.pending then
		Freeze()
	elseif state.gate == FROZEN and state.seen > state.frozenAt then
		Recheck()
	end
end

function Reminders.Sync(changed)
	Observe(Frames.running)
	local live = Live()
	if live == state.live and not (live and changed) then return end
	if live ~= state.live then
		state.live = live
		if not live then return Unit.ForEach(Clear) end
		Start()
	end
	Unit.ForEach(Layout)
	All()
end

local events = Frames.events
events[#events + 1] = { event = "PLAYER_ROLES_ASSIGNED", fn = All }
events[#events + 1] = { event = "SPELLS_CHANGED", fn = function()
	state.known = nil
	All()
end }
