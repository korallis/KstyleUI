-- Inspect.lua: other players' item levels for unit tooltips, from the server's inspect answer: one request at a time, at most one every 1.5 seconds, out of combat and with the inspect window closed, waited on for 10 seconds; each answer kept for 5 minutes, and an older one shown while a fresher one is asked for.
local _, ns = ...

local K = KstyleUI
local Logic = ns.Logic

local Inspect = {}
ns.Inspect = Inspect

local INSPECT_GAP, INSPECT_AGE, INSPECT_WAIT = 1.5, 300, 10
local INSPECT = "TooltipsInspect"
local levels, awaited, askedAt = {}

local Plain, Yes = Logic.Plain, Logic.Yes

local function StopWaiting()
	if awaited then
		awaited = nil
		K.Events.Unregister(INSPECT, "INSPECT_READY")
	end
end
Inspect.StopWaiting = StopWaiting

local function Ready(_, guid)
	local ask = awaited
	if GetTime() - askedAt >= INSPECT_WAIT then
		StopWaiting()
		return
	end
	if not Plain(guid) or guid ~= ask.guid then
		return
	end
	StopWaiting()
	local current = type(UnitGUID) == "function" and UnitGUID(ask.unit)
	local get = C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel
	if not Plain(current) or current ~= guid or type(get) ~= "function" then
		return
	end
	local ok, level = pcall(get, ask.unit)
	if not ok or not Logic.IsNumber(level) or level <= 0 then
		return
	end
	local now = GetTime()
	for old, known in pairs(levels) do
		if now - known.time > INSPECT_AGE then levels[old] = nil end
	end
	levels[guid] = { level = level, time = now }
end

local function Ask(unit, guid)
	local now = GetTime()
	local frame = InspectFrame
	local open = type(frame) == "table" and frame:IsShown()
	if (askedAt and now - askedAt < INSPECT_GAP) or not Logic.No(InCombatLockdown) or not Plain(open) or open
		or type(NotifyInspect) ~= "function" or not Yes(CanInspect, unit) then
		return
	end
	local ask = { guid = guid, unit = unit }
	askedAt, awaited = now, ask
	K.Events.Register(INSPECT, "INSPECT_READY", Ready)
	if C_Timer and type(C_Timer.After) == "function" then
		C_Timer.After(INSPECT_WAIT, function()
			if awaited == ask then
				StopWaiting()
			end
		end)
	end
	NotifyInspect(unit)
end

function Inspect.Level(unit, guid)
	local known = levels[guid]
	local stale = known and GetTime() - known.time > INSPECT_AGE
	if not known or stale then
		Ask(unit, guid)
	end
	return known and known.level, stale
end
