-- CombatLog.lua: the combat log inside chosen instances: on in a matching instance and off on leaving it, after a 30-second grace while the delay is on; a hook on LoggingCombat hands the log back to the player once anyone else starts or stops it, a log the player stops inside an instance while the switch is on stays off until they leave it or the switch is turned on again, and the log's grace keeps its first deadline. It listens for instance changes only while the switch is on. It is a QoL part of its own: it starts and stops with QoL, before container opening and the transforms, and a setting change checks the log again only when the setting is the log's own.
local _, ns = ...

local K, L = ns.K, ns.L

local OWNER = "QoL.combatlog"
local EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }
local LOG_GRACE = 30
local KEYS = { autoLog = true, autoLogWhere = true, autoLogDelay = true }

local logging, hooked = false, false
local visit, declined
local logToken, waiting = 0

local function Visit(inside)
	if not ns.True(inside) then return nil end
	local id = type(GetInstanceInfo) == "function" and ns.Number((select(8, GetInstanceInfo())))
	return id or true
end

local function Moved(from, to)
	return to == nil or from ~= true and to ~= true and from ~= to
end

local function HandBack(on)
	if on == nil then return end
	logging = false
	declined = on == false and ns.running and ns.Get("autoLog") and visit or nil
end

local function Check(now)
	if type(LoggingCombat) ~= "function" or type(IsInInstance) ~= "function" then return end
	if not hooked then
		hooked = true
		hooksecurefunc("LoggingCombat", HandBack)
	end
	local inside, kind = IsInInstance()
	visit = Visit(inside)
	if declined and (Moved(declined, visit) or not (ns.running and ns.Get("autoLog"))) then
		declined = nil
	elseif declined == true then
		declined = visit
	end
	local where = ns.Get("autoLogWhere")
	local want = ns.running and ns.Get("autoLog") and ns.True(inside) and not ns.IsSecret(kind) and (where == "all" or kind == where or where == "both" and (kind == "raid" or kind == "party"))
	if want then logToken = logToken + 1 end
	if want and not logging and not declined and not ns.True(LoggingCombat()) then
		LoggingCombat(true)
		logging = true
		if ns.Get("autoLogNotice") then K.Print(L["Combat log started."]) end
	elseif not want and logging then
		if now ~= true and ns.running and ns.Get("autoLog") and ns.Get("autoLogDelay") and C_Timer and type(C_Timer.After) == "function" then
			if waiting ~= logToken then
				waiting = logToken
				local token = logToken
				C_Timer.After(LOG_GRACE, function() if token == logToken then Check(true) end end)
			end
			return
		end
		logToken = logToken + 1
		LoggingCombat(false)
		logging, declined = false, nil
		if ns.Get("autoLogNotice") then K.Print(L["Combat log stopped."]) end
	end
end

local function Sync()
	local on = ns.running and ns.Get("autoLog")
	for _, event in ipairs(EVENTS) do
		if on then K.Events.Register(OWNER, event, Check) else K.Events.Unregister(OWNER, event) end
	end
	if logging or declined or ns.Get("autoLog") then Check() end
end

ns.AddPart({
	name = "combatlog",
	Start = Sync,
	Stop = Sync,
	Setting = function(key)
		if key == nil or KEYS[key] then Sync() end
	end,
})
