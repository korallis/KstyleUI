-- test-actionbars-shutdown-failure.lua: a piece of Action Bars that throws while the module switches off stops
-- nothing else. Its error is reported, Action Bars marks itself stopped, every listener is released and Blizzard's
-- bars, the shaman's totem bar among them, come back; turned on again, the bars take over as before. Source: the bars
-- tidy wave's follow-ups (Spirit Poles' Update throwing in shutdown kept Blizzard's totem bar hidden, Keybind.Disable
-- could throw before Action Bars marked itself stopped, a throw part way through Slab.Disable kept the slab's
-- listeners), decided with the chat's startup policy on 2026-12-05: one piece must never stop its module (AGENTS.md).
local AB = dofile("Tools/regression/actionbars_env.lua")

local KNOWN = { [1] = { 3599, 8190 }, [2] = { 8075 }, [3] = { 5394 }, [4] = { 8512 } }

-- A shaman who knows totems, so Spirit Poles take Blizzard's MultiCastActionBarFrame over.
local function Totems(e)
	e._known = { [66842] = true, [36936] = true }
	e.C_ActionBar.GetMultiCastBarIndex = function() return 12 end
	e.GetMultiCastTotemSpells = function(slot) return unpack(KNOWN[slot] or {}) end
	e.GetTotemInfo = function() return false, "", 0, 0, 0 end
	e.GetTotemDuration = function() return { start = 0, finish = 0 } end
	e.SetMultiCastSpell = function() end
	e.C_SpellBook = e.C_SpellBook or {}
	e.C_SpellBook.IsSpellKnown = function(id) return e._known[id] == true end
	e._game.forms[1] = { texture = 136095, isActive = false, spellID = 2645 }
	e._game.slots[133] = { texture = 135825, type = "spell", id = 3599 }
	e.CreateFrame("Frame", "MultiCastActionBarFrame", e.UIParent)
end

-- EventRegistry as Blizzard's CallbackRegistryMixin keeps it: one callback per owner and event.
local function Registry(e)
	local callbacks = {}
	e.EventRegistry = {
		RegisterCallback = function(_, event, fn, owner)
			callbacks[event] = callbacks[event] or {}
			callbacks[event][owner] = fn
		end,
		UnregisterCallback = function(_, event, owner)
			if callbacks[event] then
				callbacks[event][owner] = nil
			end
		end,
	}
	e._registry = callbacks
end

local function Follow(K, env)
	local events, callbacks = {}, {}
	local Register, RegisterUnit, Unregister, UnregisterAll = K.Events.Register, K.Events.RegisterUnit, K.Events.Unregister, K.Events.UnregisterAll
	local function Ours(owner)
		return type(owner) == "string" and owner:find("^ActionBars") ~= nil
	end
	K.Events.Register = function(owner, event, ...)
		if Ours(owner) then
			events[owner .. " " .. event] = true
		end
		return Register(owner, event, ...)
	end
	K.Events.RegisterUnit = function(owner, event, ...)
		if Ours(owner) then
			events[owner .. " " .. event] = true
		end
		return RegisterUnit(owner, event, ...)
	end
	K.Events.Unregister = function(owner, event)
		events[tostring(owner) .. " " .. tostring(event)] = nil
		return Unregister(owner, event)
	end
	K.Events.UnregisterAll = function(owner)
		for key in pairs(events) do
			if key:sub(1, #owner + 1) == owner .. " " then
				events[key] = nil
			end
		end
		return UnregisterAll(owner)
	end
	local CRegister, CUnregister, CUnregisterAll = K.Callbacks.Register, K.Callbacks.Unregister, K.Callbacks.UnregisterAll
	K.Callbacks.Register = function(event, owner, fn)
		callbacks[event .. ":" .. tostring(owner)] = owner
		return CRegister(event, owner, fn)
	end
	K.Callbacks.Unregister = function(event, owner)
		callbacks[event .. ":" .. tostring(owner)] = nil
		return CUnregister(event, owner)
	end
	K.Callbacks.UnregisterAll = function(owner)
		for key, held in pairs(callbacks) do
			if held == owner then
				callbacks[key] = nil
			end
		end
		return CUnregisterAll(owner)
	end
	return function()
		local out = {}
		for key in pairs(events) do
			out[#out + 1] = key
		end
		for key in pairs(callbacks) do
			out[#out + 1] = key
		end
		for event, owners in pairs(env._registry) do
			for owner in pairs(owners) do
				out[#out + 1] = "registry " .. event .. ":" .. (owner == env._addons.KstyleUI_ActionBars.Keybind and "Keybind" or tostring(owner))
			end
		end
		table.sort(out)
		return table.concat(out, ", ")
	end
end

local function Start(class)
	local env, K, ns = AB.New({ class = class, width = 2560, height = 1440, setup = function(e)
		Registry(e)
		if class == "SHAMAN" then
			Totems(e)
		end
	end })
	local held = Follow(K, env)
	AB.Enable(env, K)
	env.RunTimers()
	assert(#env._errors == 0, class .. " starts cleanly: " .. AB.Errors(env))
	return env, K, ns, held
end

local function Back(env, K, frame)
	return frame:GetParent() == env.UIParent and not K.Safe.IsHidden(frame)
end

-- Every Blizzard bar Action Bars took over is back, but for one the test keeps from coming back.
local function AllBack(env, K, ns, except)
	for _, name in ipairs(ns.BLIZZARD_BARS) do
		local frame = env[name]
		if frame and frame ~= except and not Back(env, K, frame) then
			return false, name
		end
	end
	return true
end

-- No KstyleUI bar is left showing.
local function BarsHidden(ns)
	for key, bar in pairs(ns.bars) do
		if bar.header:IsShown() then
			return false, key
		end
	end
	return true
end

local INJECTED = "injected action bars shutdown failure"

-- A piece's function that throws, before it does anything (early) or after it has run in full. Each check puts it in
-- place just before Action Bars switches off and takes it out before switching on again.
local function Failing(original, early)
	return function(...)
		if not early then
			original(...)
		end
		error(INJECTED)
	end
end

-- Switches Action Bars off with one piece failing, checks what must still happen, then on and off again cleanly.
local function Check(label, class, inject, extra, crestStays)
	local env, K, ns, held = Start(class)
	assert(K.Safe.IsHidden(env.MainActionBar), label .. ": Blizzard's bars are hidden while Action Bars runs")
	local restore = inject(ns, K, env)
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(#env._errors >= 1 and AB.Errors(env):find(INJECTED, 1, true), label .. ": the piece's error is reported: " .. AB.Errors(env))
	assert(not K.Modules.IsRunning("ActionBars") and not ns.running, label .. ": Action Bars marks itself stopped")
	local back, missing = AllBack(env, K, ns)
	assert(back, label .. ": Blizzard's bars come back, " .. tostring(missing) .. " too")
	local hidden, shown = BarsHidden(ns)
	assert(hidden, label .. ": no KstyleUI bar is left showing: " .. tostring(shown))
	assert(crestStays or not ns.Slab.CrestLive() and not ns.Slab.HubShown(), label .. ": the crest is switched off and hidden")
	if extra then
		extra(env, K, ns, held)
	end
	local errors = #env._errors
	restore()
	K.Modules.Enable("ActionBars")
	env.RunTimers()
	assert(K.Modules.IsRunning("ActionBars") and K.Safe.IsHidden(env.MainActionBar), label .. ": on again, Action Bars takes over")
	assert(class ~= "SHAMAN" or ns.Totems.state.shown and K.Safe.IsHidden(env.MultiCastActionBarFrame), label .. ": and Spirit Poles take the totem bar over")
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(#env._errors == errors, label .. ": the clean cycle raises nothing: " .. AB.Errors(env))
	assert(Back(env, K, env.MainActionBar) and held() == "", label .. ": and gives everything back: " .. held())
	return env, K, ns
end

-- Spirit Poles' Update throws while Action Bars switches off: Blizzard's totem bar comes back, the poles are hidden
-- and their listeners released.
for _, early in ipairs({ true, false }) do
	Check("Spirit Poles' Update" .. (early and "" or " after running"), "SHAMAN", function(ns)
		assert(ns.Totems.state.shown, "a shaman who knows totems gets Spirit Poles")
		local update = ns.Totems.Update
		ns.Totems.Update = Failing(update, early)
		return function() ns.Totems.Update = update end
	end, function(env, K, ns, held)
		assert(Back(env, K, env.MultiCastActionBarFrame), "Blizzard's totem bar comes back")
		assert(not ns.Totems.state.header:IsShown(), "Spirit Poles are hidden")
		assert(held() == "", "every listener is released: " .. held())
	end)
end

-- Leaving keybind mode throws inside Keybind.Disable: its EventRegistry callbacks are still released.
Check("Keybind's exit", "ROGUE", function(ns)
	local exit = ns.Keybind.Exit
	ns.Keybind.Exit = Failing(exit, true)
	return function() ns.Keybind.Exit = exit end
end, function(_, _, _, held)
	assert(held() == "", "every listener is released, keybind mode's included: " .. held())
end)

-- A throw part way through Slab.Disable, from its own code: the slab's listeners are still released.
for _, early in ipairs({ true, false }) do
	Check("Slab.SyncCrest" .. (early and "" or " after running"), "ROGUE", function(ns)
		local sync = ns.Slab.SyncCrest
		ns.Slab.SyncCrest = Failing(sync, early)
		return function() ns.Slab.SyncCrest = sync end
	end, function(_, _, _, held)
		assert(held() == "", "every listener is released, the slab's included: " .. held())
	end)
end

-- Each piece Action Bars switches off, thrown in turn in place of its whole stop: every other piece still stops and
-- Blizzard's bars come back. Only a slab that cannot stop at all leaves the crest up.
local PIECES = { { "Keybind", "Disable" }, { "Consumables", "Disable" }, { "Flyout", "Close" }, { "Totems", "SetEnabled" },
	{ "CrestShow", "SetEnabled" }, { "Slab", "Disable" }, { "Ranks", "Stop" } }

for _, failing in ipairs(PIECES) do
	local label = failing[1] .. "." .. failing[2]
	local stopped = {}
	Check(label, "ROGUE", function(ns)
		local undo = {}
		for _, piece in ipairs(PIECES) do
			local owner, name = ns[piece[1]], piece[2]
			local original = owner[name]
			local key = piece[1] .. "." .. name
			owner[name] = key == label and Failing(original, true) or function(...)
				stopped[key] = true
				return original(...)
			end
			undo[#undo + 1] = function() owner[name] = original end
		end
		return function()
			for _, fn in ipairs(undo) do fn() end
		end
	end, function()
		for _, piece in ipairs(PIECES) do
			local key = piece[1] .. "." .. piece[2]
			assert(key == label or stopped[key], label .. " failing: " .. key .. " still stops")
		end
	end, failing[1] == "Slab")
end

-- Bar 1's paging release throws while Action Bars switches off: it is hidden anyway, and the bars after it still drop
-- their paging driver and go off in Layout.
Check("bar1:StopPaging", "ROGUE", function(ns)
	local bar = ns.bars.bar1
	bar.StopPaging = Failing(bar.StopPaging, true)
	return function() bar.StopPaging = nil end
end, function(env, K, ns)
	for _, def in ipairs(ns.BARS) do
		local bar = ns.bars[def.key]
		if bar and def.key ~= "bar1" then
			assert(env.Driver(bar.header, "page") == nil, def.key .. " drops its paging driver")
			assert(not K.Layout.Element(def.element).live, def.key .. " goes off in Layout")
		end
	end
end)

-- Clearing the bindings throws in a vehicle: every bar is still hidden and the leave-vehicle button too.
Check("the bindings' release", "ROGUE", function(ns, _, env)
	local canExit = env.CanExitVehicle
	env.CanExitVehicle = function() return true end
	ns.Vehicle.Update()
	assert(ns.leaveButton:IsShown(), "in a vehicle, the leave-vehicle button shows")
	local apply = ns.ApplyBindings
	ns.ApplyBindings = Failing(apply, true)
	return function()
		ns.ApplyBindings = apply
		env.CanExitVehicle = canExit
	end
end, function(_, _, ns)
	assert(not ns.leaveButton:IsShown(), "the leave-vehicle button is hidden")
end)

-- Starting with bar 1's apply throwing fails Action Bars as before: the core switches it off and Blizzard's bars stay.
do
	local env, K, ns = Start("ROGUE")
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	local bar = ns.bars.bar1
	bar.Apply = Failing(bar.Apply, true)
	K.Modules.Enable("ActionBars")
	env.RunTimers()
	assert(not K.Modules.IsRunning("ActionBars"), "a start whose bar apply throws leaves Action Bars off")
	local back, missing = AllBack(env, K, ns)
	assert(back, "and Blizzard's bars in place: " .. tostring(missing))
	assert(BarsHidden(ns), "with no KstyleUI bar showing")
	bar.Apply = nil
end

-- A keybind confirmation that throws as it closes: keybind mode's panel still hides and its listeners are released.
Check("a keybind confirmation", "ROGUE", function(ns)
	assert(ns.Keybind.Enter(), "keybind mode opens")
	ns.Keybind.confirmation = { Close = Failing(function() end, true) }
	return function() end
end, function(_, _, ns, held)
	assert(not ns.Keybind.panel:IsShown(), "the keybind panel hides")
	assert(not held():find("ActionBarsKeybind", 1, true), "keybind mode's listeners are released: " .. held())
end)

-- The slab's final event release throws: its callbacks are still released and the crest hidden.
Check("the slab's event release", "ROGUE", function(_, K)
	local unregisterAll, refused = K.Events.UnregisterAll, false
	K.Events.UnregisterAll = function(owner, ...)
		if owner == "ActionBars.Slab" and not refused then
			refused = true
			error(INJECTED)
		end
		return unregisterAll(owner, ...)
	end
	return function() K.Events.UnregisterAll = unregisterAll end
end, function(_, _, _, held)
	assert(not held():find(":ActionBars.Slab,", 1, true) and not held():find(":ActionBars.Slab$"), "the slab's callbacks are released: " .. held())
end)

-- Repainting the buttons throws while keybind mode closes: its panel still hides and its listeners are released.
Check("keybind mode's repaint", "ROGUE", function(ns)
	assert(ns.Keybind.Enter(), "keybind mode opens")
	local update = ns.Button.UpdateAlpha
	ns.Button.UpdateAlpha = Failing(update, true)
	return function() ns.Button.UpdateAlpha = update end
end, function(_, _, ns, held)
	assert(not ns.Keybind.panel:IsShown(), "the keybind panel hides")
	assert(not held():find("ActionBarsKeybind", 1, true), "keybind mode's listeners are released: " .. held())
end)

-- A keybind overlay refuses to hide while keybind mode closes: the other overlays and the panel still hide and the
-- listeners are released.
do
	local refusing
	Check("a keybind overlay", "ROGUE", function(ns)
		assert(ns.Keybind.Enter(), "keybind mode opens")
		refusing = select(2, next(ns.Keybind.overlays))
		assert(refusing, "keybind mode puts an overlay on the buttons")
		refusing.Hide = Failing(refusing.Hide, true)
		return function() refusing.Hide = nil end
	end, function(_, _, ns, held)
		for _, overlay in pairs(ns.Keybind.overlays) do
			assert(overlay == refusing or not overlay:IsShown(), "every other overlay hides")
		end
		assert(not ns.Keybind.panel:IsShown(), "the keybind panel hides")
		assert(not held():find("ActionBarsKeybind", 1, true), "keybind mode's listeners are released: " .. held())
	end)
end

-- Stopping the hub's effects throws while the crest hides: the crest's travel piece still switches off.
Check("the hub's effects", "ROGUE", function(_, K)
	local stop = K.Effects.Stop
	K.Effects.Stop = function(key, ...)
		if key == "hub" then
			error(INJECTED)
		end
		return stop(key, ...)
	end
	return function() K.Effects.Stop = stop end
end, function(_, _, _, held)
	assert(held() == "", "the travel piece releases its listeners: " .. held())
end)

-- Spirit Poles' header refuses to hide: their listeners are still released and Blizzard's totem bar comes back.
Check("Spirit Poles' header", "SHAMAN", function(ns)
	local header = ns.Totems.state.header
	header.Hide = Failing(header.Hide, true)
	return function() header.Hide = nil end
end, function(env, K, _, held)
	assert(Back(env, K, env.MultiCastActionBarFrame), "Blizzard's totem bar comes back")
	assert(not held():find("ActionBars.Totems", 1, true), "Spirit Poles' listeners are released: " .. held())
end)

-- Giving Blizzard's totem bar back throws once: it is asked again and comes back.
Check("the totem bar's first restore", "SHAMAN", function(_, K, env)
	local restore, refused = K.Safe.RestoreBlizzard, false
	K.Safe.RestoreBlizzard = function(frame, ...)
		if frame == env.MultiCastActionBarFrame and not refused then
			refused = true
			error(INJECTED)
		end
		return restore(frame, ...)
	end
	return function() K.Safe.RestoreBlizzard = restore end
end, function(env, K)
	assert(Back(env, K, env.MultiCastActionBarFrame), "Blizzard's totem bar comes back")
end)

-- The reparent that gives a Blizzard bar back throws once, on Safe's later timer: the other bars still come back, and
-- Safe's retry brings that one back too.
for _, name in ipairs({ "MainActionBar", "MultiCastActionBarFrame" }) do
	Check(name .. "'s reparent", "SHAMAN", function(_, _, env)
		local frame = env[name]
		frame.SetParent = function()
			frame.SetParent = nil
			error(INJECTED)
		end
		return function() frame.SetParent = nil end
	end, function(env, K)
		assert(Back(env, K, env.MultiCastActionBarFrame), "Blizzard's totem bar comes back")
	end)
end

-- Releasing the crest's own events throws: the crest's pieces are still switched off and release theirs.
Check("the crest's event release", "ROGUE", function(_, K)
	local unregister, refused = K.Events.Unregister, false
	K.Events.Unregister = function(owner, event, ...)
		if owner == "ActionBars.Slab" and event == "PLAYER_LEVEL_UP" and not refused then
			refused = true
			error(INJECTED)
		end
		return unregister(owner, event, ...)
	end
	return function() K.Events.Unregister = unregister end
end, function(_, _, _, held)
	assert(held() == "", "every crest piece releases its listeners: " .. held())
end)

-- Spirit Poles switched off in combat: their teardown waits for combat to end, and a header that refuses to hide
-- then, or listeners that refuse to go at first, still give Blizzard's totem bar back.
for _, case in ipairs({ "header", "listeners" }) do
	local env, K, ns, held = Start("SHAMAN")
	local header = ns.Totems.state.header
	local unregisterAll, refused = K.Events.UnregisterAll, false
	if case == "header" then
		header.Hide = Failing(header.Hide, true)
	else
		K.Events.UnregisterAll = function(owner, ...)
			if owner == "ActionBars.Totems" and not refused then
				refused = true
				error(INJECTED)
			end
			return unregisterAll(owner, ...)
		end
	end
	env.SetCombat(true)
	ns.Totems.SetEnabled(false)
	assert(K.Safe.IsHidden(env.MultiCastActionBarFrame), case .. ": in combat the totem bar waits")
	env.SetCombat(false)
	env.RunTimers()
	assert(AB.Errors(env):find(INJECTED, 1, true), case .. ": the error is reported")
	assert(Back(env, K, env.MultiCastActionBarFrame), case .. ": after combat Blizzard's totem bar comes back")
	assert(not held():find("ActionBars.Totems ", 1, true), case .. ": and Spirit Poles' events are released: " .. held())
	header.Hide, K.Events.UnregisterAll = nil, unregisterAll
	K.Modules.Disable("ActionBars")
	env.RunTimers()
end

-- Spirit Poles switched off in combat, by Action Bars switching off, by their own switch or by their setting: the
-- teardown waits for combat to end, and Blizzard's totem bar comes back even if it refuses the first request then.
for _, how in ipairs({ "module", "switch", "setting" }) do
	local env, K, ns, held = Start("SHAMAN")
	local restore, refused = K.Safe.RestoreBlizzard, false
	env.SetCombat(true)
	if how == "module" then
		K.Modules.Disable("ActionBars")
	elseif how == "switch" then
		ns.Totems.SetEnabled(false)
	else
		K.Options.Write("ActionBars", "totemBar", false)
	end
	K.Safe.RestoreBlizzard = function(frame, ...)
		if frame == env.MultiCastActionBarFrame and not refused then
			refused = true
			error(INJECTED)
		end
		return restore(frame, ...)
	end
	env.SetCombat(false)
	env.RunTimers()
	assert(refused and AB.Errors(env):find(INJECTED, 1, true), how .. ": the refusal is reported")
	assert(Back(env, K, env.MultiCastActionBarFrame), how .. ": after combat Blizzard's totem bar comes back")
	assert(not held():find("ActionBars.Totems ", 1, true), how .. ": and Spirit Poles' events are released: " .. held())
	assert(how ~= "module" or not K.Modules.IsRunning("ActionBars"), how .. ": Action Bars is off")
	K.Safe.RestoreBlizzard = restore
	K.Modules.Disable("ActionBars")
	env.RunTimers()
end

-- Spirit Poles' check of the totem bar throws once on an update: a later switch-off still gives Blizzard's totem bar back.
for _, how in ipairs({ "setting", "module" }) do
	local env, K = Start("SHAMAN")
	local index = env.C_ActionBar.GetMultiCastBarIndex
	env.C_ActionBar.GetMultiCastBarIndex = function() error(INJECTED) end
	env.FireEvent("UPDATE_MULTI_CAST_ACTIONBAR")
	env.RunTimers()
	env.C_ActionBar.GetMultiCastBarIndex = index
	assert(AB.Errors(env):find(INJECTED, 1, true), how .. ": the failed check is reported")
	if how == "setting" then
		K.Options.Write("ActionBars", "totemBar", false)
	else
		K.Modules.Disable("ActionBars")
	end
	env.RunTimers()
	assert(Back(env, K, env.MultiCastActionBarFrame), how .. ": Blizzard's totem bar comes back")
	K.Modules.Disable("ActionBars")
	env.RunTimers()
end

-- One Blizzard bar refuses to come back: every other one still does.
do
	local env, K, ns = Start("ROGUE")
	local restore = K.Safe.RestoreBlizzard
	K.Safe.RestoreBlizzard = function(frame, ...)
		if frame == env.MainActionBar then
			error(INJECTED)
		end
		return restore(frame, ...)
	end
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(AB.Errors(env):find(INJECTED, 1, true) and not K.Modules.IsRunning("ActionBars"), "the refusal is reported and Action Bars stops")
	local back, missing = AllBack(env, K, ns, env.MainActionBar)
	assert(back, "every other Blizzard bar comes back: " .. tostring(missing))
	K.Safe.RestoreBlizzard = restore
end

-- A bar that throws while it is released: the bars after it are still released and Blizzard's come back.
do
	local released = {}
	Check("bar2:Release", "ROGUE", function(ns)
		local bar, button = ns.bars.bar2, ns.Button
		local release, buttonRelease = bar.Release, button.Release
		bar.Release = Failing(release, true)
		button.Release = function(b, ...)
			released[b] = true
			return buttonRelease(b, ...)
		end
		return function() bar.Release, button.Release = release, buttonRelease end
	end, function(_, _, ns)
		local after, checked = false, 0
		for _, def in ipairs(ns.BARS) do
			local bar = ns.bars[def.key]
			if after and bar then
				for _, b in ipairs(bar.buttons) do
					assert(released[b], "the bars after it are released: " .. def.key)
					checked = checked + 1
				end
			end
			after = after or def.key == "bar2"
		end
		assert(checked > 0, "a bar after bar 2 is built")
	end)
end

print("action bars shutdown failure ok")
