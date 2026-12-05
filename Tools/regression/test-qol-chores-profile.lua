-- test-qol-chores-profile.lua: a profile change while a chore is part way. Each chore runs again only on its own settings, the toast and log checks included. The combat log, container opening and transforms are QoL parts of their own that start, stop and take a profile change in that order, so the log starts before a costume comes off both on start and on a profile change. The other chores load before them, so a loot toast hides before a container opens, as before the split, and a skip, rolls or listener setting reaches only its own chore. Decided by the coordinator for Lee on 2026-12-05; before, any chore setting ran the toast and log checks again and a profile change ran the transforms first. A log in its 30-second grace after leaving a dungeon keeps its first deadline when the new profile keeps the grace, and stops at once when the new profile turns automatic logging off; the stale deadline then does nothing. A container that was tried and did not open is passed over after a profile change that keeps opening on, whether its attempt is still outstanding or a bag update already passed it over, and tried again once a profile turns opening off and the next turns it back on.
local Q = dofile("Tools/regression/qol_env.lua")

local function record(env, name)
	return function(...)
		env._calls[name] = env._calls[name] or {}
		table.insert(env._calls[name], { ... })
	end
end

local function stand(env)
	local merchant = env.CreateFrame("Frame", "MerchantFrame", env.UIParent)
	env.MerchantFrame = merchant
	merchant:Hide()
	local alerts = env.CreateFrame("Frame", "AlertFrame", env.UIParent)
	env.AlertFrame = alerts
	alerts:RegisterEvent("SHOW_LOOT_TOAST")
	env._buffs, env._cancels = {}, {}
	env.C_Secrets = { ShouldAurasBeSecret = function() return false end }
	env.C_UnitAuras = { GetBuffDataByIndex = function(unit, i) if unit == "player" then return env._buffs[i] end end }
	env.CancelUnitBuff = function(_, i)
		env._cancels[#env._cancels + 1] = env._logging == true
		table.remove(env._buffs, i)
	end
	env.NUM_BAG_SLOTS = 4
	env._bags = { [0] = { { itemID = 7, hasLoot = true, stackCount = 2, isLocked = false } } }
	env.C_Item.IsItemBindToAccount = function() return false end
	env.C_Container = {
		GetContainerNumSlots = function() return 4 end,
		GetContainerItemInfo = function(bag, slot) return env._bags[bag] and env._bags[bag][slot] end,
		UseContainerItem = record(env, "UseContainerItem"),
	}
end

local function boot(settings, prepare)
	local saved = { version = 42, profiles = { Default = { QoL = settings } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
	local env, K = Q.New({ saved = saved, setup = function(env)
		stand(env)
		if prepare then prepare(env) end
	end })
	if not K.Modules.IsRunning("QoL") then Q.Enable(env, K) end
	env.RunTimers()
	env._saved = saved
	return env, K
end

local function switch(env, K, name, settings)
	local profile = {}
	for key, value in pairs(settings) do profile[key] = value end
	env._saved.profiles[name] = { QoL = profile }
	env._saved.layouts[name] = {}
	assert(K.Store.SetProfile(name))
	env.RunTimers()
	assert(K.Modules.IsRunning("QoL"), "QoL stays on in the " .. name .. " profile")
end

local function clean(env, K)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

local LOGGING = { enabled = true, autoLog = true, autoLogWhere = "party", autoLogDelay = true }

-- A log in its grace keeps its first deadline across a profile that keeps the grace.
do
	local env, K = boot(LOGGING)
	env._instance = { true, "party" }
	env.FireEvent("PLAYER_ENTERING_WORLD")
	assert(env._logging == true, "a dungeon starts the log")
	local held = #env._held
	env._instance = { false, "none" }
	env.FireEvent("ZONE_CHANGED_NEW_AREA")
	assert(env._logging == true and #env._held == held + 1, "leaving starts one 30-second grace")
	local deadline = env._held[#env._held]
	switch(env, K, "Same", LOGGING)
	assert(env._logging == true and #env._held == held + 1, "a profile that keeps the grace keeps the log and starts no second grace, " .. #env._held - held .. " waiting")
	deadline()
	env.RunTimers()
	assert(env._logging == false, "the first deadline stops the log")
	clean(env, K)
end

-- A profile that turns automatic logging off stops a log in its grace at once; the old deadline then does nothing.
do
	local env, K = boot(LOGGING)
	env._instance = { true, "party" }
	env.FireEvent("PLAYER_ENTERING_WORLD")
	env._instance = { false, "none" }
	env.FireEvent("ZONE_CHANGED_NEW_AREA")
	local deadline = env._held[#env._held]
	switch(env, K, "Off", { enabled = true, autoLog = false })
	assert(env._logging == false, "a profile with automatic logging off stops the log at once")
	env.LoggingCombat(true)
	deadline()
	env.RunTimers()
	assert(env._logging == true, "the old deadline does not stop a log the player started")
	clean(env, K)
end

-- A container that did not open stays passed over across a profile that keeps opening on.
do
	local env, K = boot({ enabled = true, autoOpen = true })
	assert(#Q.Calls(env, "UseContainerItem") == 1, "the container is tried")
	switch(env, K, "Same", { enabled = true, autoOpen = true })
	assert(#Q.Calls(env, "UseContainerItem") == 1, "a profile that keeps opening on does not try the stack again, " .. #Q.Calls(env, "UseContainerItem") .. " uses")
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(#Q.Calls(env, "UseContainerItem") == 1, "the unchanged stack stays passed over")
	clean(env, K)
end

-- A profile with opening off forgets the stack; the next profile with opening on tries it again.
do
	local env, K = boot({ enabled = true, autoOpen = true })
	switch(env, K, "Off", { enabled = true, autoOpen = false })
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(#Q.Calls(env, "UseContainerItem") == 1, "opening off tries nothing")
	switch(env, K, "On", { enabled = true, autoOpen = true })
	assert(#Q.Calls(env, "UseContainerItem") == 2, "opening on again tries the stack once more, " .. #Q.Calls(env, "UseContainerItem") .. " uses")
	clean(env, K)
end

-- A stack a bag update already passed over stays passed over across a profile that keeps opening on, and is tried again once opening goes off and on.
do
	local env, K = boot({ enabled = true, autoOpen = true })
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(#Q.Calls(env, "UseContainerItem") == 1, "the bag update passes the unchanged stack over")
	switch(env, K, "Same", { enabled = true, autoOpen = true })
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(#Q.Calls(env, "UseContainerItem") == 1, "a profile that keeps opening on keeps the stack passed over, " .. #Q.Calls(env, "UseContainerItem") .. " uses")
	switch(env, K, "Off", { enabled = true, autoOpen = false })
	switch(env, K, "On", { enabled = true, autoOpen = true })
	assert(#Q.Calls(env, "UseContainerItem") == 2, "opening off and on again tries the stack once more, " .. #Q.Calls(env, "UseContainerItem") .. " uses")
	clean(env, K)
end

local SKELETON = 24723

-- Each chore runs again only on its own settings. Container opening's setting leaves a loot toast the game registered late, and the toasts' own setting hides it. Unwrap's setting leaves the log off in a dungeon the game already reports before its zone event, and the log's own setting starts it. Unwrap's setting leaves a costume on, and the transforms' own setting takes it off.
do
	local env, K = boot({ enabled = true, hideToasts = "loot", autoLog = true, autoLogWhere = "party", hideTransforms = true })
	local alerts = env.AlertFrame
	assert(not alerts:IsEventRegistered("SHOW_LOOT_TOAST") and env._logging ~= true, "the loot toast is hidden and the log is off outside an instance")
	alerts:RegisterEvent("LOOT_ITEM_ROLL_WON")
	Q.Write(env, K, "openSkipWarbound", false)
	assert(alerts:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "container opening's setting leaves the toasts alone")
	Q.Write(env, K, "hideToasts", "both")
	assert(not alerts:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "the toasts' own setting hides a loot toast the game registered late")
	env._instance = { true, "party" }
	env._buffs = { { spellId = SKELETON, auraInstanceID = 100 } }
	Q.Write(env, K, "autoUnwrap", true)
	assert(env._logging ~= true, "Unwrap's setting leaves the log alone")
	assert(#env._cancels == 0, "Unwrap's setting leaves the costume alone")
	Q.Write(env, K, "autoLogWhere", "both")
	assert(env._logging == true, "the log's own setting checks the log again")
	Q.Write(env, K, "hideTransforms", false)
	Q.Write(env, K, "hideTransforms", true)
	assert(#env._cancels == 1, "the transforms' own setting takes the costume off")
	clean(env, K)
end

local function cinematic(env)
	local frame = env.CreateFrame("Frame", "CinematicFrame", env.UIParent)
	env.CinematicFrame = frame
	frame.closeDialog = env.CreateFrame("Frame", nil, frame)
	frame.closeDialog:Hide()
	env.CinematicFrame_CancelCinematic = record(env, "CancelCinematic")
	return frame.closeDialog
end

local function prompted(env, dialog)
	dialog:Show()
	local answered = #Q.Calls(env, "CancelCinematic")
	dialog:Hide()
	env._calls.CancelCinematic = nil
	return answered
end

-- Skip cinematics' own setting, turned on while Skip at once is off, answers a cinematic's Escape prompt from then on.
do
	local env, K = boot({ enabled = true, skipAuto = false }, cinematic)
	Q.Write(env, K, "skipCinematics", true)
	assert(prompted(env, env.CinematicFrame.closeDialog) == 1, "Skip cinematics' own setting answers the cinematic's prompt")
	clean(env, K)
end

-- A cinematic prompt the game builds after start: the loot rolls' setting leaves it alone, and Skip which or Skip after,
-- settings of the movie skip, answer it from then on.
for _, write in ipairs({ { "skipMode", "both" }, { "skipDelay", 5 } }) do
	local env, K = boot({ enabled = true, skipCinematics = true, skipAuto = false })
	local dialog = cinematic(env)
	Q.Write(env, K, "rollsClose", 5)
	assert(prompted(env, dialog) == 0, "the loot rolls' setting leaves a cinematic prompt alone")
	Q.Write(env, K, write[1], write[2])
	assert(prompted(env, dialog) == 1, write[1] .. " answers a cinematic prompt built after start")
	clean(env, K)
end

-- Skip cinematics' setting registers only the movie event and leaves a loot rolls window the game builds after start
-- alone; the rolls' own setting closes it.
do
	local env, K = boot({ enabled = true, announceReset = true, autoUnwrap = true, rollsClose = 5 })
	local rolls = env.CreateFrame("Frame", "GroupLootHistoryFrame", env.UIParent)
	env.GroupLootHistoryFrame = rolls
	rolls:Hide()
	local registered, register = {}, K.Events.Register
	K.Events.Register = function(owner, event, ...)
		if owner == "QoL.chores" then registered[#registered + 1] = event end
		return register(owner, event, ...)
	end
	Q.Write(env, K, "skipCinematics", true)
	K.Events.Register = register
	assert(table.concat(registered, " ") == "PLAY_MOVIE", "Skip cinematics' setting registers only the movie event: " .. table.concat(registered, " "))
	rolls:Show()
	env.Release()
	assert(rolls:IsShown(), "Skip cinematics' setting leaves the loot rolls window alone")
	Q.Write(env, K, "rollsClose", 10)
	env.Release()
	assert(not rolls:IsShown(), "the rolls' own setting closes the window")
	clean(env, K)
end

-- The log, container opening and transforms take a profile change, stop and start in that order: each is its own part,
-- and QoL runs its parts in load order. Their event owners show the order.
do
	local env, K = boot({ enabled = true })
	local order, seen = {}, {}
	local OWNERS = { ["QoL.combatlog"] = true, ["QoL.containers"] = true, ["QoL.transforms"] = true }
	local function note(owner)
		if OWNERS[owner] and not seen[owner] then
			seen[owner] = true
			order[#order + 1] = owner
		end
	end
	local function taken()
		local out = table.concat(order, " ")
		order, seen = {}, {}
		return out
	end
	for _, name in ipairs({ "Register", "RegisterUnit", "Unregister", "UnregisterAll" }) do
		local original = K.Events[name]
		K.Events[name] = function(owner, ...)
			note(owner)
			return original(owner, ...)
		end
	end
	local WANT = "QoL.combatlog QoL.containers QoL.transforms"
	switch(env, K, "All", { enabled = true, autoLog = true, autoOpen = true, hideTransforms = true })
	assert(taken() == WANT, "a profile change runs the log, containers and transforms in that order: " .. table.concat(order, " "))
	K.Modules.Disable("QoL")
	env.RunTimers()
	assert(taken() == WANT, "switching QoL off stops them in that order")
	K.Modules.Enable("QoL")
	env.RunTimers()
	assert(taken() == WANT, "switching QoL on starts them in that order")
	clean(env, K)
end

local BOTH = { enabled = true, hideTransforms = true, autoLog = true, autoLogWhere = "party" }

local function costumed(env)
	env._instance = { true, "party" }
	env._buffs = { { spellId = SKELETON, auraInstanceID = 100 } }
end

-- A profile that turns on both the transforms and the log in a dungeon starts the log before the costume comes off, as starting does.
do
	local env, K = boot({ enabled = true })
	costumed(env)
	switch(env, K, "Both", BOTH)
	assert(#env._cancels == 1 and env._cancels[1] == true and env._logging == true, "the log starts before the costume comes off")
	clean(env, K)
end

-- Starting with both on in a dungeon starts the log before the costume comes off.
do
	local env, K = boot(BOTH, costumed)
	assert(#env._cancels == 1 and env._cancels[1] == true and env._logging == true, "the log starts before the costume comes off")
	clean(env, K)
end

local function All()
	return { enabled = true, hideToasts = "loot", autoLog = true, autoLogWhere = "party", autoOpen = true, hideTransforms = true }
end

local function journaled(env)
	costumed(env)
	env._steps = {}
	local function note(step) env._steps[#env._steps + 1] = step end
	local alerts = env.AlertFrame
	local unregister = alerts.UnregisterEvent
	alerts.UnregisterEvent = function(self, event, ...)
		if event == "SHOW_LOOT_TOAST" then note("toast") end
		return unregister(self, event, ...)
	end
	local logging = env.LoggingCombat
	env.LoggingCombat = function(on, ...)
		if on == true then note("log") end
		return logging(on, ...)
	end
	local use = env.C_Container.UseContainerItem
	env.C_Container.UseContainerItem = function(...) note("open"); return use(...) end
	local cancel = env.CancelUnitBuff
	env.CancelUnitBuff = function(...) note("costume"); return cancel(...) end
end

local ORDER = "toast log open costume"

-- Starting with the loot toasts hidden, the log, container opening and transforms on in a dungeon: the toast hides
-- before the container opens, and the log starts, the container opens and the costume comes off in that order, once each.
do
	local env, K = boot(All(), journaled)
	assert(table.concat(env._steps, " ") == ORDER, "starting runs them in order once: " .. table.concat(env._steps, " "))
	K.Modules.Disable("QoL")
	env.RunTimers()
	assert(env._logging == false, "switching QoL off stops the log it started")
	clean(env, K)
end

-- A profile change that turns all of them on does the same.
do
	local env, K = boot({ enabled = true }, journaled)
	assert(#env._steps == 0, "nothing runs while they are off")
	switch(env, K, "All on", All())
	assert(table.concat(env._steps, " ") == ORDER, "a profile change runs them in order once: " .. table.concat(env._steps, " "))
	clean(env, K)
end

print("test-qol-chores-profile: ok")
