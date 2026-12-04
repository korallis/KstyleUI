-- test-qol-chores-profile.lua: a profile change while a chore is part way. A log in its 30-second grace after leaving a dungeon keeps its first deadline when the new profile keeps the grace, and stops at once when the new profile turns automatic logging off; the stale deadline then does nothing. A container that was tried and did not open is passed over after a profile change that keeps opening on, and tried again once a profile turns opening off and the next turns it back on.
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
	env.NUM_BAG_SLOTS = 4
	env._bags = { [0] = { { itemID = 7, hasLoot = true, stackCount = 2, isLocked = false } } }
	env.C_Item.IsItemBindToAccount = function() return false end
	env.C_Container = {
		GetContainerNumSlots = function() return 4 end,
		GetContainerItemInfo = function(bag, slot) return env._bags[bag] and env._bags[bag][slot] end,
		UseContainerItem = record(env, "UseContainerItem"),
	}
end

local function boot(settings)
	local saved = { version = 42, profiles = { Default = { QoL = settings } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
	local env, K = Q.New({ saved = saved, setup = stand })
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

print("test-qol-chores-profile: ok")
