-- Chores.lua: small switches: no screenshot notice, telling the group about an instance reset, skipping movies, hiding loot or achievement toasts, closing the loot rolls window after a delay, and unwrapping new mounts and toys; each touches the game only while its switch is on and undoes only what it did. A movie skip waits only while Shift was up at its start and no skip setting changed, and without Skip at once only Escape answers the movie's prompt. A profile change or any chore setting, the combat log's and container opening's included, runs these checks again, and ns.ChoreSetting tells CombatLog.lua the same; the combat log, containers and item transforms are their own parts: CombatLog.lua, Containers.lua and Transforms.lua.
local _, ns = ...

local K = ns.K

local OWNER = "QoL.chores"
local SHOT = "SCREENSHOT_SUCCEEDED"
local TOASTS = { loot = { "SHOW_LOOT_TOAST", "SHOW_LOOT_TOAST_UPGRADE", "SHOW_LOOT_TOAST_LEGENDARY_LOOTED", "LOOT_ITEM_ROLL_WON" }, achievements = { "ACHIEVEMENT_EARNED", "CRITERIA_EARNED" } }

local muted = false
local movieToken, rollsToken = 0, 0
local toasted, hooks = {}, {}

local function Screenshot()
	local frame = ActionStatus
	if type(frame) ~= "table" or type(frame.IsEventRegistered) ~= "function" then return end
	local want = ns.running and ns.Get("hideScreenshot")
	if want and not muted and ns.True(frame:IsEventRegistered(SHOT)) then
		frame:UnregisterEvent(SHOT)
		muted = true
	elseif not want and muted then
		frame:RegisterEvent(SHOT)
		muted = false
	end
end

local function Reset(_, text)
	if not ns.LootText.Matches("INSTANCE_RESET_SUCCESS", text) or ns.Ask(InCombatLockdown) ~= false then return end
	local channel = ns.Ask(IsInRaid) == true and "RAID" or ns.Ask(IsInGroup) == true and "PARTY"
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage
	if channel and type(send) == "function" then send(text, channel) end
end

local function Toasts()
	local frame, mode = AlertFrame, ns.running and ns.Get("hideToasts") or "none"
	if type(frame) ~= "table" or type(frame.IsEventRegistered) ~= "function" then return end
	for kind, events in pairs(TOASTS) do
		local hide = mode == kind or mode == "both"
		for _, event in ipairs(events) do
			if hide and not toasted[event] and ns.True(frame:IsEventRegistered(event)) then
				frame:UnregisterEvent(event)
				toasted[event] = true
			elseif not hide and toasted[event] then
				frame:RegisterEvent(event)
				toasted[event] = nil
			end
		end
	end
end

local function Rolls(frame)
	rollsToken = rollsToken + 1
	local delay, token = ns.running and ns.Get("rollsClose") or 0, rollsToken
	if delay == 0 or not (C_Timer and type(C_Timer.After) == "function") then return end
	C_Timer.After(delay, function()
		if token == rollsToken and ns.True(frame:IsShown()) then frame:Hide() end
	end)
end

local function Hook(name, frame, fn, script)
	if not hooks[name] and type(frame) == "table" and type(frame.HookScript) == "function" then
		hooks[name] = true
		frame:HookScript(script or "OnShow", fn)
	end
end

local function Confirm(movie)
	if not (ns.running and ns.Get("skipCinematics")) or ns.Get("skipAuto") or ns.Get("skipMode") == (movie and "cinematics" or "movies") then return end
	if movie and type(MovieFrame.FinishMovie) == "function" then MovieFrame:FinishMovie()
	elseif not movie and type(CinematicFrame_CancelCinematic) == "function" then CinematicFrame_CancelCinematic() end
end

local function Unwrap(event, id)
	local api = _G[event == "NEW_MOUNT_ADDED" and "C_MountJournal" or "C_ToyBoxInfo"]
	id = ns.Number(id)
	if id and type(api) == "table" and type(api.ClearFanfare) == "function" then api.ClearFanfare(id) end
end

local function Movie()
	movieToken = movieToken + 1
	local token = movieToken
	if not ns.Get("skipCinematics") or not ns.Get("skipAuto") or ns.Get("skipMode") == "cinematics" or ns.Ask(IsShiftKeyDown) ~= false or not (C_Timer and type(C_Timer.After) == "function") then return end
	C_Timer.After(ns.Get("skipDelay"), function()
		local frame = MovieFrame
		if token ~= movieToken or not ns.running or ns.Ask(IsShiftKeyDown) ~= false or ns.Ask(InCombatLockdown) ~= false then return end
		if type(frame) == "table" and type(frame.FinishMovie) == "function" and ns.True(frame:IsShown()) then frame:FinishMovie() end
	end)
end

local EVENTS = {
	{ "announceReset", { CHAT_MSG_SYSTEM = Reset } },
	{ "skipCinematics", { PLAY_MOVIE = Movie } },
	{ "autoUnwrap", { NEW_MOUNT_ADDED = Unwrap, NEW_TOY_ADDED = Unwrap } },
}

local function Sync()
	for _, entry in ipairs(EVENTS) do
		local on = ns.running and ns.Get(entry[1])
		for event, fn in pairs(entry[2]) do
			if on then K.Events.Register(OWNER, event, fn) else K.Events.Unregister(OWNER, event) end
		end
	end
	if muted or ns.Get("hideScreenshot") then Screenshot() end
	Toasts()
	if ns.running and ns.Get("rollsClose") > 0 then Hook("rolls", GroupLootHistoryFrame, Rolls) end
	if ns.running and ns.Get("skipCinematics") and not ns.Get("skipAuto") then
		Hook("cinematic", type(CinematicFrame) == "table" and CinematicFrame.closeDialog, function() Confirm(false) end)
		Hook("movie", MovieFrame, function(_, key) if ns.Ask(GetBindingFromClick, key) == "TOGGLEGAMEMENU" then Confirm(true) end end, "OnKeyUp")
	end
end

local KEYS = { hideScreenshot = true, announceReset = true, autoLog = true, autoLogWhere = true, skipCinematics = true, skipMode = true, skipDelay = true,
	autoLogDelay = true, skipAuto = true, hideToasts = true, rollsClose = true, autoOpen = true, openSkipWarbound = true, autoUnwrap = true }

function ns.ChoreSetting(key)
	return key == nil or KEYS[key] == true
end

ns.AddPart({
	name = "chores",
	Start = Sync,
	Stop = function() movieToken, rollsToken = movieToken + 1, rollsToken + 1; Sync() end,
	Setting = function(key)
		if key == nil or key == "skipCinematics" or key == "skipMode" or key == "skipDelay" or key == "skipAuto" then movieToken = movieToken + 1 end
		if ns.ChoreSetting(key) then Sync() end
		if key == nil or key == "rollsClose" then
			local frame = GroupLootHistoryFrame
			if hooks.rolls and ns.True(frame:IsShown()) then Rolls(frame) else rollsToken = rollsToken + 1 end
		end
	end,
})
