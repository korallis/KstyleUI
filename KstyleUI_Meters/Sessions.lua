-- Sessions.lua: the damage meter's fights in C_DamageMeter: the session a window's fight switch names, that fight's sources and a source's spells, and their rank by the meter's amount.
local _, ns = ...

local Logic = ns.Logic
local Readable, PlainString = Logic.Readable, Logic.PlainString

local Sessions = {}
ns.Sessions = Sessions

local order = {}

local function SessionID(session)
	if not Readable(session) then
		return nil
	end
	return Logic.Plain(session.sessionID)
end

function Sessions.Previous(window)
	local meter = C_DamageMeter
	if type(meter.GetAvailableCombatSessions) ~= "function" or type(meter.GetCombatSessionFromID) ~= "function" then
		ns.LogOnce("noSessionList", "C_DamageMeter cannot list past fights on this client; the previous fight stays empty")
		return nil
	end
	local ok, sessions = pcall(meter.GetAvailableCombatSessions)
	if not ok or not Readable(sessions) then
		return nil
	end
	local current = window.currentID
	if current == nil then
		for i = 1, #sessions do
			local id = SessionID(sessions[i])
			if id and (current == nil or id > current) then
				current = id
			end
		end
	end
	local best, name
	for i = 1, #sessions do
		local id = SessionID(sessions[i])
		if id and current and id < current and (best == nil or id > best) then
			best, name = id, sessions[i].name
		end
	end
	return best, PlainString(name)
end

function Sessions.Fight(session, window)
	if session == "Previous" then
		local id, name = Sessions.Previous(window)
		return nil, id, name
	end
	local types = Enum and Enum.DamageMeterSessionType
	return types and types[session], nil, nil
end

function Sessions.Session(meterType, sessionType, sessionID)
	if sessionID then
		return pcall(C_DamageMeter.GetCombatSessionFromID, sessionID, meterType)
	end
	return pcall(C_DamageMeter.GetCombatSessionFromType, sessionType, meterType)
end

function Sessions.Source(meterType, sessionType, sessionID, guid, creature)
	local meter = C_DamageMeter
	if sessionID then
		return pcall(meter.GetCombatSessionSourceFromID, sessionID, meterType, guid, creature)
	end
	return pcall(meter.GetCombatSessionSourceFromType, sessionType, meterType, guid, creature)
end

local function Entries(entries)
	local n = 0
	while Readable(entries[n + 1]) do
		n = n + 1
	end
	return n
end

local function Amount(entry, info)
	if info.perSecond then
		return entry.amountPerSecond
	end
	return entry.totalAmount
end
Sessions.Amount = Amount

local function Order(entries, n, info)
	for i = 1, n do
		order[i] = i
	end
	for i = #order, n + 1, -1 do
		order[i] = nil
	end
	if info.deaths then
		return
	end
	for i = 1, n do
		if not Logic.Plain(Amount(entries[i], info)) then
			return
		end
	end
	for i = 2, n do
		local k = order[i]
		local amount = Amount(entries[k], info)
		local j = i - 1
		while j >= 1 and Amount(entries[order[j]], info) < amount do
			order[j + 1] = order[j]
			j = j - 1
		end
		order[j + 1] = k
	end
end

function Sessions.Rank(entries, info)
	local n = Entries(entries)
	Order(entries, n, info)
	return n, order
end
