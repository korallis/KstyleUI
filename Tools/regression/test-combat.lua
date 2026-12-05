-- test-combat.lua: Combat.Queue holds protected work until combat ends, and Safe hides Blizzard frames only out of combat and Edit Mode and retries a reparent that fails.
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Raises = CoreEnv.Raises

local function listeners(env, event)
	local n = 0
	for _, frame in ipairs(env._frames) do
		if frame:IsEventRegistered(event) then
			n = n + 1
		end
	end
	return n
end

-- Combat.Queue ---------------------------------------------------------------------------------

do
	local env, K = CoreEnv.New()
	CoreEnv.Boot(env)
	K.Options.Write("Rest", "enabled", false)
	local Queue = K.Combat.Queue
	local ran = {}
	local function add(name)
		return function()
			ran[#ran + 1] = name
		end
	end

	Queue(add("now"))
	assert(ran[1] == "now", "out of combat, Queue runs the function at once")
	assert(listeners(env, "PLAYER_REGEN_ENABLED") == 1, "with nothing queued, only the Medallions rest fade listens for PLAYER_REGEN_ENABLED")

	env.SetCombat(true)
	Queue(add("a"))
	Queue(add("b"))
	Queue(function()
		error("queued failure")
	end)
	Queue(add("c"))
	assert(#ran == 1, "in combat, Queue holds the work")
	assert(listeners(env, "PLAYER_REGEN_ENABLED") == 2, "queued work listens for PLAYER_REGEN_ENABLED")
	env.SetCombat(false)
	assert(table.concat(ran, ",") == "now,a,b,c", "queued work runs in order after combat, got " .. table.concat(ran, ","))
	assert(#env._errors == 1 and tostring(env._errors[1]):find("queued failure", 1, true), "a failing entry is reported and the rest still run")
	assert(listeners(env, "PLAYER_REGEN_ENABLED") == 1, "an empty queue stops listening")

	env.SetCombat(true)
	env.SetCombat(false)
	assert(#ran == 4, "each entry runs once")

	-- Work queued while the queue runs is out of combat, so it runs at once and keeps the order.
	ran = {}
	env.SetCombat(true)
	Queue(function()
		ran[#ran + 1] = "outer"
		Queue(add("inner"))
	end)
	Queue(add("after"))
	env.SetCombat(false)
	assert(table.concat(ran, ",") == "outer,inner,after", "got " .. table.concat(ran, ","))

	Raises(function() Queue("SetBinding") end, "function", "Queue without a function")
end

-- Safe.HideBlizzard ----------------------------------------------------------------------------

local function editModeEnv()
	return CoreEnv.New({
		setup = function(env)
			env.EditModeManagerFrame = env.CreateFrame("Frame", "EditModeManagerFrame", env.UIParent)
			env.EditModeManagerFrame:Hide()
			local callbacks = {}
			env._editModeCallbacks = callbacks
			env.EventRegistry = {
				RegisterCallback = function(_, event, fn, owner)
					assert(type(event) == "string" and type(fn) == "function" and owner ~= nil)
					callbacks[event] = callbacks[event] or {}
					callbacks[event][owner] = fn
					return owner
				end,
				UnregisterCallback = function(_, event, owner)
					if callbacks[event] then
						callbacks[event][owner] = nil
					end
				end,
				TriggerEvent = function(_, event, ...)
					for owner, fn in pairs(callbacks[event] or {}) do
						fn(owner, ...)
					end
				end,
			}
		end,
	})
end

local function setParentCalls(frame)
	local n = 0
	for _, call in ipairs(frame._calls) do
		if call.method == "SetParent" then
			n = n + 1
		end
	end
	return n
end

do
	local env, K = editModeEnv()
	CoreEnv.Boot(env)
	local Safe = K.Safe
	local bar = env.CreateFrame("Frame", "MainActionBar", env.UIParent)

	Safe.HideBlizzard(bar)
	assert(bar:GetParent() == env.UIParent, "HideBlizzard defers the reparent with C_Timer.After(0)")
	env.RunTimers()
	local hidden = bar:GetParent()
	assert(hidden ~= env.UIParent and hidden:IsShown() == false, "the frame is reparented to a hidden frame")
	assert(not bar:IsVisible(), "the reparented frame is no longer visible")
	assert(hidden:GetParent() == nil or hidden:GetParent() == env.UIParent)

	-- Calling it again does nothing more.
	Safe.HideBlizzard(bar)
	env.RunTimers()
	assert(setParentCalls(bar) == 1, "a frame is reparented once")

	-- In combat the reparent waits for the combat queue.
	local frame = env.CreateFrame("Frame", "PlayerFrame", env.UIParent)
	Safe.HideBlizzard(frame)
	env.SetCombat(true)
	env.RunTimers()
	assert(frame:GetParent() == env.UIParent, "no reparent in combat")
	env.SetCombat(false)
	assert(frame:GetParent() == hidden, "the reparent runs after combat")

	-- While Edit Mode is open it waits for Edit Mode to close.
	local target = env.CreateFrame("Frame", "TargetFrame", env.UIParent)
	env.EditModeManagerFrame:Show()
	Safe.HideBlizzard(target)
	env.RunTimers()
	assert(target:GetParent() == env.UIParent, "no reparent while Edit Mode is open")
	env.EditModeManagerFrame:Hide()
	env.EventRegistry:TriggerEvent("EditMode.Exit")
	env.RunTimers()
	assert(target:GetParent() == hidden, "the reparent runs after Edit Mode closes")
	local owners = 0
	for _ in pairs(env._editModeCallbacks["EditMode.Exit"] or {}) do
		owners = owners + 1
	end
	assert(owners == 0, "the Edit Mode callback is removed once nothing waits for it")

	-- Restore puts a frame back on its own parent, out of combat.
	Safe.RestoreBlizzard(bar)
	env.RunTimers()
	assert(bar:GetParent() == env.UIParent, "RestoreBlizzard returns the frame to its first parent")
	Safe.HideBlizzard(bar)
	env.RunTimers()
	assert(bar:GetParent() == hidden, "a restored frame can be hidden again")

	-- Blizzard can put a hidden frame back on a parent of its own: Edit Mode's ApplySystemAnchor runs
	-- BreakFromFrameManager, which calls SetParent(UIParent), on every layout it applies. Hiding it again takes,
	-- and a restore then returns it to the parent Blizzard chose, not the stale first one.
	local managed = env.CreateFrame("Frame", "ObjectiveTrackerFrame", env.CreateFrame("Frame", "RightManagedFrameContainer", env.UIParent))
	Safe.HideBlizzard(managed)
	env.RunTimers()
	assert(managed:GetParent() == hidden, "the managed frame is hidden")
	managed:SetParent(env.UIParent)
	Safe.HideBlizzard(managed)
	env.RunTimers()
	assert(managed:GetParent() == hidden, "hiding a frame Blizzard reparented hides it again")
	Safe.RestoreBlizzard(managed)
	env.RunTimers()
	assert(managed:GetParent() == env.UIParent, "and a restore returns it to the parent Blizzard last gave it")
	Safe.HideBlizzard(managed)
	env.RunTimers()
	local container = env.RightManagedFrameContainer
	managed:SetParent(container)
	Safe.RestoreBlizzard(managed)
	env.RunTimers()
	assert(managed:GetParent() == container, "a restore leaves a frame Blizzard already put back where Blizzard put it")

	-- A Blizzard frame that does not exist on this client is skipped and logged, not an error.
	Safe.HideBlizzard(nil)
	env.RunTimers()
	assert(#env._errors == 0, "HideBlizzard(nil) must not error")
	local logged = false
	for _, entry in ipairs(env.KstyleUIDB.devlog) do
		logged = logged or (entry.module == "Safe" and entry.message:find("missing", 1, true) ~= nil)
	end
	assert(logged, "a missing frame is logged to the devlog")
	Raises(function() Safe.HideBlizzard("PlayerFrame") end, "frame", "HideBlizzard with a name instead of a frame")
end

-- Safe: a reparent that fails ------------------------------------------------------------------

-- refuse(frame, times, mode, onRefuse) makes the frame's next `times` SetParent calls fail: "throw" raises before the
-- move, "late" moves it and then raises (as a hook that throws does), and "ignore" leaves the parent as it was (as a
-- blocked call does). onRefuse runs at each refusal.
local function refuse(frame, times, mode, onRefuse)
	local real = frame.SetParent
	frame.SetParent = function(self, parent)
		if times <= 0 then
			return real(self, parent)
		end
		times = times - 1
		if onRefuse then
			onRefuse()
		end
		if mode == "late" then
			real(self, parent)
		end
		if mode ~= "ignore" then
			error("SetParent refused")
		end
	end
end

do
	local env, K = editModeEnv()
	CoreEnv.Boot(env)
	local Safe = K.Safe
	local function drain(what)
		local ran, err = pcall(env.RunTimers)
		assert(ran, what .. ": a failed reparent must stay inside Safe, got " .. tostring(err))
	end
	local a = env.CreateFrame("Frame", "MultiBarLeft", env.UIParent)
	local b = env.CreateFrame("Frame", "MultiBarRight", env.UIParent)
	Safe.HideBlizzard(a)
	Safe.HideBlizzard(b)
	drain("hide")
	local hidden = a:GetParent()
	assert(hidden ~= env.UIParent and b:GetParent() == hidden, "both bars are hidden")

	-- One bar's restore throws once: the error is reported, the other bar comes back, and the retry brings it back.
	refuse(a, 1, "throw")
	Safe.RestoreBlizzard(a)
	Safe.RestoreBlizzard(b)
	drain("restore that throws")
	assert(b:GetParent() == env.UIParent, "the other bar comes back")
	assert(a:GetParent() == env.UIParent and not Safe.IsHidden(a), "the retry brings the failed bar back")
	assert(#env._errors == 1 and tostring(env._errors[1]):find("SetParent refused", 1, true), "the failure is reported once")

	-- A restore the client ignores, as it does a blocked call, is tried again.
	Safe.HideBlizzard(a)
	drain("hide again")
	refuse(a, 1, "ignore")
	Safe.RestoreBlizzard(a)
	drain("ignored restore")
	assert(a:GetParent() == env.UIParent, "an ignored restore is tried again")

	-- The retry waits for combat to end.
	Safe.HideBlizzard(a)
	drain("hide before combat")
	refuse(a, 1, "throw", function()
		env.SetCombat(true)
	end)
	Safe.RestoreBlizzard(a)
	drain("restore that throws as combat starts")
	assert(a:GetParent() == hidden, "no retry in combat")
	env.SetCombat(false)
	assert(a:GetParent() == env.UIParent, "the retry runs after combat")

	-- A bar that keeps refusing is retried three times, a second apart, and then waits for the next request.
	Safe.HideBlizzard(a)
	drain("hide before refusing")
	local before = #env._errors
	local delays = {}
	local after = env.C_Timer.After
	env.C_Timer.After = function(delay, fn)
		delays[#delays + 1] = delay
		return after(delay, fn)
	end
	refuse(a, math.huge, "throw")
	Safe.RestoreBlizzard(a)
	drain("restore that keeps throwing")
	env.C_Timer.After = after
	assert(a:GetParent() == hidden and Safe.IsHidden(a), "the refused bar stays hidden")
	assert(#env._errors - before == 4, "the first try and three retries, got " .. (#env._errors - before))
	assert(table.concat(delays, ",") == "0,1,1,1", "the retries wait a second each, got " .. table.concat(delays, ","))
	a.SetParent = nil
	drain("after the retries")
	assert(a:GetParent() == hidden, "nothing retries after the third retry")
	Safe.RestoreBlizzard(a)
	drain("the next request")
	assert(a:GetParent() == env.UIParent, "the next request tries again")

	-- Two requests before the first runs are one request: the older one's try does nothing, and the newer one has the
	-- three retries, never two tries back to back.
	Safe.HideBlizzard(a)
	drain("hide before two requests")
	before = #env._errors
	delays = {}
	env.C_Timer.After = function(delay, fn)
		delays[#delays + 1] = delay
		return after(delay, fn)
	end
	refuse(a, math.huge, "throw")
	Safe.RestoreBlizzard(a)
	Safe.RestoreBlizzard(a)
	drain("two restores that keep throwing")
	env.C_Timer.After = after
	assert(#env._errors - before == 4, "the newer request tries once and retries three times, got " .. (#env._errors - before))
	assert(table.concat(delays, ",") == "0,0,1,1,1", "the older request's try does nothing, got " .. table.concat(delays, ","))
	a.SetParent = nil
	Safe.RestoreBlizzard(a)
	drain("restore after two requests")
	assert(a:GetParent() == env.UIParent, "the bar comes back")

	-- A request that waits for Edit Mode, replaced before Edit Mode closes: closing Edit Mode wakes only the older one,
	-- which does nothing, so the newer one still has one try and three retries.
	Safe.HideBlizzard(a)
	drain("hide before Edit Mode")
	before = #env._errors
	refuse(a, math.huge, "throw")
	env.EditModeManagerFrame:Show()
	Safe.RestoreBlizzard(a)
	drain("restore while Edit Mode is open")
	assert(#env._errors == before, "the restore waits for Edit Mode")
	Safe.RestoreBlizzard(a)
	env.EditModeManagerFrame:Hide()
	env.EventRegistry:TriggerEvent("EditMode.Exit")
	drain("Edit Mode closes before the newer request runs")
	assert(#env._errors - before == 4, "the newer request tries once and retries three times, got " .. (#env._errors - before))
	a.SetParent = nil
	Safe.RestoreBlizzard(a)
	drain("restore after Edit Mode")
	assert(a:GetParent() == env.UIParent, "the bar comes back")

	-- A hide that moves the bar and then throws, and a restore asked for before its retry: the bar returns to its first
	-- parent, and the hide's retry, now replaced, does nothing.
	local e = env.CreateFrame("Frame", "MultiBar5", env.UIParent)
	local held = {}
	env.C_Timer.After = function(delay, fn)
		if delay > 0 then
			held[#held + 1] = fn
			return
		end
		return after(delay, fn)
	end
	refuse(e, 1, "late")
	Safe.HideBlizzard(e)
	drain("hide that moves and throws")
	assert(e:GetParent() == hidden and #held == 1, "the hide moved the bar and waits to retry")
	Safe.RestoreBlizzard(e)
	drain("restore before the retry")
	env.C_Timer.After = after
	assert(e:GetParent() == env.UIParent and not Safe.IsHidden(e), "the restore returns the bar to its first parent")
	held[1]()
	drain("the replaced retry")
	assert(e:GetParent() == env.UIParent and not Safe.IsHidden(e), "the replaced hide's retry does nothing")

	-- A hide that throws, before or after the move, keeps the first parent for the restore.
	local c = env.CreateFrame("Frame", "StanceBar", env.UIParent)
	local d = env.CreateFrame("Frame", "PetActionBar", env.UIParent)
	refuse(c, 1, "late")
	refuse(d, 1, "throw")
	Safe.HideBlizzard(c)
	Safe.HideBlizzard(d)
	drain("hide that throws")
	assert(c:GetParent() == hidden and Safe.IsHidden(c), "a hide that moved the bar and then threw counts as hidden")
	assert(d:GetParent() == hidden and Safe.IsHidden(d), "a hide that threw first is retried")
	Safe.RestoreBlizzard(c)
	Safe.RestoreBlizzard(d)
	drain("restore after a hide that threw")
	assert(c:GetParent() == env.UIParent and d:GetParent() == env.UIParent, "both return to their first parent")

	-- A hide the client ignores is tried again.
	local f = env.CreateFrame("Frame", "MultiBar6", env.UIParent)
	refuse(f, 1, "ignore")
	Safe.HideBlizzard(f)
	drain("ignored hide")
	assert(f:GetParent() == hidden and Safe.IsHidden(f), "an ignored hide is tried again")
end

-- Safe.Side ------------------------------------------------------------------------------------

do
	local _, K = CoreEnv.New()
	local Side = K.Safe.Side
	local a, b = {}, {}
	local sa = Side(a)
	assert(type(sa) == "table" and Side(a) == sa, "Side returns the same table for the same frame")
	assert(Side(b) ~= sa, "each frame has its own side table")
	sa.restyled = true
	assert(a.restyled == nil, "side state is never written onto the frame")

	local probe = setmetatable({}, { __mode = "v" })
	do
		local frame = {}
		probe[1] = Side(frame)
	end
	collectgarbage()
	collectgarbage()
	assert(probe[1] == nil, "side tables are weak-keyed, so a collected frame frees its state")
	Raises(function() Side(nil) end, "frame", "Side(nil)")
end

print("combat ok")
