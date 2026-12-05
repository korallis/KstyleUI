-- AuraGate.lua: a unit's readable helpful auras and the mount they show, for unit tooltips, read only while the gate is open: shut as a restriction starts until its own check a frame later, and shut while the game says auras are secret until a restriction ends (without that answer, until combat ends); it listens, under the owner the buff icons name, only while Player buffs or Mount line is on, and asks them to recheck at each change.
local _, ns = ...

local K = KstyleUI
local Logic = ns.Logic

local AuraGate = {}
ns.AuraGate = AuraGate

local MAX_AURAS = 40
local EVENTS = { "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
local gated, holding, latched = false, nil, false
local recheck

local Plain = Logic.Plain

local function AuraPredicate()
	local predicate = C_Secrets and C_Secrets.ShouldAurasBeSecret
	return type(predicate) == "function" and predicate or nil
end

local function AurasReadable()
	local predicate = AuraPredicate()
	if predicate then
		local ok, secret = pcall(predicate)
		return ok and Plain(secret) and secret == false
	end
	return Logic.No(InCombatLockdown)
end

local function ReadsOpen()
	if holding or latched then
		return false
	end
	latched = not AurasReadable()
	return not latched
end

function AuraGate.Helpful(unit, limit)
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if type(get) ~= "function" or not ReadsOpen() then
		return nil
	end
	local index = 0
	return function()
		index = index + 1
		if index > limit then
			return nil
		end
		local ok, aura = pcall(get, unit, index, "HELPFUL")
		if ok and Plain(aura) and type(aura) == "table" then
			return index, aura
		end
	end
end

function AuraGate.Mount(unit, Show, tooltip)
	local auras, journal = C_UnitAuras, C_MountJournal
	if not (auras and journal and type(auras.GetAuraDataByIndex) == "function" and type(journal.GetMountFromSpell) == "function" and type(journal.GetMountInfoByID) == "function") or not ReadsOpen() then
		return
	end
	for i = 1, MAX_AURAS do
		local ok, aura = pcall(auras.GetAuraDataByIndex, unit, i, "HELPFUL")
		if not ok or not Plain(aura) or type(aura) ~= "table" or not Plain(aura.spellId) then
			return
		end
		local mount = journal.GetMountFromSpell(aura.spellId)
		if Plain(mount) then
			Show(tooltip, journal, mount)
			return
		end
	end
end

local function Activating(state)
	local states = Enum and Enum.AddOnRestrictionState
	return type(states) == "table" and Plain(state) and state == states.Activating
end

local function ReleaseHold(activation)
	if holding == activation then
		holding, latched = nil, latched or not AurasReadable()
		recheck()
	end
end

local function Hold()
	if C_Timer and type(C_Timer.After) == "function" then
		local activation = {}
		holding = activation
		C_Timer.After(0, function() ReleaseHold(activation) end)
	else
		latched = true
	end
	recheck()
end

local function ReleaseLatch()
	latched = not AurasReadable()
	recheck()
end

local function OnGate(event, _, state)
	local restriction = event == "ADDON_RESTRICTION_STATE_CHANGED"
	if restriction and Activating(state) then
		Hold()
	elseif restriction or event == "PLAYER_REGEN_ENABLED" and not AuraPredicate() then
		ReleaseLatch()
	else
		recheck()
	end
end

function AuraGate.Watch(owner, open, onChange)
	recheck = onChange
	if open == gated then
		return
	end
	gated, holding, latched = open, nil, false
	for _, event in ipairs(EVENTS) do
		if open then
			K.Events.Register(owner, event, OnGate)
		else
			K.Events.Unregister(owner, event)
		end
	end
end
