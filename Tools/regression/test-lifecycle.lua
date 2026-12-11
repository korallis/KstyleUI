-- test-lifecycle.lua: Callbacks, Events and the module lifecycle: registered at load, started at PLAYER_LOGIN, events only while on.
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Raises, Module, Count = CoreEnv.Raises, CoreEnv.Module, CoreEnv.Count

-- Callbacks ------------------------------------------------------------------------------------

do
	local env, K = CoreEnv.New()
	local C = K.Callbacks
	local got = {}
	local a, b = {}, {}
	C.Register("ThemeChanged", a, function(owner, x, y)
		got[#got + 1] = { "a", owner, x, y }
	end)
	C.Register("ThemeChanged", b, function(owner, x)
		got[#got + 1] = { "b", owner, x }
	end)
	C.Fire("ThemeChanged", 1, 2)
	assert(#got == 2 and got[1][1] == "a" and got[2][1] == "b", "subscribers run in the order they registered")
	assert(got[1][2] == a and got[1][3] == 1 and got[1][4] == 2, "a subscriber gets its owner, then the fired arguments")

	-- Registering again with the same owner replaces the function; it does not add a second one.
	got = {}
	C.Register("ThemeChanged", a, function()
		got[#got + 1] = "a2"
	end)
	C.Fire("ThemeChanged")
	assert(#got == 2 and got[1] == "a2", "re-registering an owner replaces its function in place")

	-- Owner-based unregister: one event, or every event the owner holds.
	got = {}
	C.Register("ScaleChanged", a, function()
		got[#got + 1] = "scale-a"
	end)
	C.Unregister("ThemeChanged", b)
	C.Fire("ThemeChanged")
	assert(#got == 1 and got[1] == "a2", "Unregister removes only that owner from that event")
	C.UnregisterAll(a)
	got = {}
	C.Fire("ThemeChanged")
	C.Fire("ScaleChanged")
	assert(#got == 0, "UnregisterAll removes the owner from every event")

	-- Names are strict, so a typo fails at once instead of never firing.
	Raises(function() C.Register("ThemeChange", a, function() end) end, "unknown callback ThemeChange", "Register")
	Raises(function() C.Fire("ProfileChange") end, "unknown callback ProfileChange", "Fire")
	Raises(function() C.Register("ThemeChanged", nil, function() end) end, "owner", "Register without an owner")
	Raises(function() C.Register("ThemeChanged", a, "Restyle") end, "function", "Register without a function")
	for _, name in ipairs({ "ThemeChanged", "ClassChanged", "ScaleChanged", "ProfileChanged", "SettingChanged", "ReloadNeeded" }) do
		C.Fire(name)
	end

	-- A subscriber that errors is reported to the error handler, and the others still run.
	got = {}
	C.Register("ClassChanged", "bad", function()
		error("boom")
	end)
	C.Register("ClassChanged", "good", function()
		got[#got + 1] = "good"
	end)
	C.Fire("ClassChanged")
	assert(#got == 1, "a failing subscriber must not stop the next one")
	assert(#env._errors == 1 and tostring(env._errors[1]):find("boom", 1, true), "the error goes to the game's error handler")
	assert(K.ErrorCount() == 1, "KstyleUI counts the errors it caught")

	-- Unregistering during a Fire skips the removed subscriber and still calls each other one once;
	-- a subscriber added during a Fire runs from the next Fire.
	C.UnregisterAll("bad")
	C.UnregisterAll("good")
	local order = {}
	C.Register("ScaleChanged", "first", function()
		order[#order + 1] = "first"
		C.Unregister("ScaleChanged", "second")
		C.Register("ScaleChanged", "late", function()
			order[#order + 1] = "late"
		end)
	end)
	C.Register("ScaleChanged", "second", function()
		order[#order + 1] = "second"
	end)
	C.Register("ScaleChanged", "third", function()
		order[#order + 1] = "third"
	end)
	C.Fire("ScaleChanged")
	assert(table.concat(order, ",") == "first,third", "got " .. table.concat(order, ","))
	order = {}
	C.Fire("ScaleChanged")
	assert(table.concat(order, ",") == "first,third,late", "got " .. table.concat(order, ","))
end

-- Settle and Change: work asked for during a change runs once when the change returns, by phase and then in the order
-- first asked, and at once outside a change. A change is the outermost Fire, or a Change block.
do
	local env, K = CoreEnv.New()
	local C = K.Callbacks
	local ran = {}
	local function Note(name)
		return function(owner) ran[#ran + 1] = name .. ":" .. tostring(owner) end
	end
	C.Settle("now", Note("now"))
	assert(table.concat(ran, ",") == "now:now", "outside a change, settled work runs at once")

	ran = {}
	C.Register("ThemeChanged", "outer", function()
		C.Settle("a", Note("a"))
		C.Fire("ScaleChanged")
		C.Settle("a", Note("a2"))
		assert(#ran == 0, "nothing settles while the change runs, nested dispatches included")
	end)
	C.Register("ScaleChanged", "inner", function()
		C.Settle("b", Note("b"))
	end)
	C.Fire("ThemeChanged")
	assert(table.concat(ran, ",") == "a2:a,b:b", "each owner's work runs once as the outermost dispatch returns, in the order first asked, with its last function: " .. table.concat(ran, ","))

	-- Work asked for while settling runs in the same settle, once per owner.
	ran = {}
	C.Change(function()
		C.Settle("first", function()
			ran[#ran + 1] = "first"
			C.Fire("ScaleChanged")
			C.Settle("first", Note("again"))
		end)
	end)
	assert(table.concat(ran, ",") == "first,b:b,again:first", "work asked for while settling runs before the settle ends: " .. table.concat(ran, ","))

	-- Change returns the block's results; a failing block still settles what it asked for, and its error reaches the caller.
	ran = {}
	local sum, word = C.Change(function(p, q)
		C.Settle("c", Note("c"))
		return p + q, "done"
	end, 1, 2)
	assert(sum == 3 and word == "done" and table.concat(ran, ",") == "c:c", "Change returns the block's results and settles after it")
	ran = {}
	Raises(function()
		C.Change(function()
			C.Settle("d", Note("d"))
			error("bad block")
		end)
	end, "bad block", "a failing Change")
	assert(table.concat(ran, ",") == "d:d", "work asked for before the block failed still settles")
	C.Settle("after", Note("after"))
	assert(ran[#ran] == "after:after", "after a failing Change, settled work runs at once again")

	-- A failing settled function goes to the error handler, and the next one still runs.
	ran = {}
	local errors = #env._errors
	C.Change(function()
		C.Settle("bad", function() error("settle boom") end)
		C.Settle("good", Note("good"))
	end)
	assert(table.concat(ran, ",") == "good:good", "the work after a failing one runs")
	assert(#env._errors == errors + 1 and tostring(env._errors[#env._errors]):find("settle boom", 1, true), "the failure goes to the error handler")

	-- Work that keeps asking for itself is stopped and reported, so a settle always ends.
	local passes = 0
	local function Again(owner)
		passes = passes + 1
		C.Settle(owner, Again)
	end
	errors = #env._errors
	C.Change(function() C.Settle("loop", Again) end)
	assert(passes > 1 and passes <= 20, "a settle ends after a bounded number of passes, ran " .. passes)
	assert(#env._errors == errors + 1 and tostring(env._errors[#env._errors]):find("loop", 1, true), "the owner that kept asking is reported")
	C.Settle("later", Note("later"))
	assert(ran[#ran] == "later:later", "after the stopped settle, settled work runs at once again")

	-- Outside a change, settled work runs at once through the same settle as a change's: what it asks for runs after it,
	-- not inside it, and work that keeps asking for itself is stopped and reported there too.
	ran = {}
	C.Settle("p", function()
		ran[#ran + 1] = "p"
		C.Settle("q", Note("q"))
		ran[#ran + 1] = "p done"
	end)
	assert(table.concat(ran, ",") == "p,p done,q:q", "work asked for by work settled outside a change runs after it: " .. table.concat(ran, ","))
	passes, errors = 0, #env._errors
	C.Settle("direct loop", Again)
	assert(passes > 1 and passes <= 20, "a settle outside a change ends after a bounded number of passes, ran " .. passes)
	assert(#env._errors == errors + 1 and tostring(env._errors[#env._errors]):find("direct loop", 1, true), "the owner that kept asking outside a change is reported")

	-- The settle stops only the owner that keeps asking: work it asks other owners for still runs, the last pass
	-- included, and only the owner that kept asking is reported.
	ran = {}
	local greedy = 0
	local function Greedy(owner)
		greedy = greedy + 1
		C.Settle("innocent " .. greedy, Note("innocent"))
		C.Settle(owner, Greedy)
	end
	errors = #env._errors
	C.Change(function() C.Settle("greedy", Greedy) end)
	assert(greedy > 1 and greedy <= 20, "the owner that keeps asking is stopped, ran " .. greedy)
	assert(#ran == greedy, "each owner it asked for once runs, the last included: " .. #ran .. " of " .. greedy)
	local report = tostring(env._errors[#env._errors])
	assert(#env._errors == errors + 1 and report:find("greedy", 1, true) and not report:find("innocent", 1, true), "only the owner that kept asking is reported: " .. report)

	-- An owner the report cannot name still ends the settle with a report, and the next change settles.
	local nameless = setmetatable({}, { __tostring = function() error("no name") end })
	local function Spin(owner) C.Settle(owner, Spin) end
	errors = #env._errors
	assert(pcall(C.Change, function() C.Settle(nameless, Spin) end), "a change whose settle stops a nameless owner returns")
	assert(#env._errors == errors + 1, "the nameless owner that kept asking is reported")
	C.Change(function() C.Settle("next", Note("next")) end)
	assert(ran[#ran] == "next:next", "the next change settles its work")

	-- Work runs by phase, then in the order asked: what others read settles before what reads it, whoever asked first,
	-- and work an earlier phase asks for while the settle runs goes ahead of later work already waiting.
	ran = {}
	C.Change(function()
		C.Settle("view", Note("view"), "window")
		C.Settle("map", Note("map"), "draw")
		C.Settle("pane", Note("pane"), "preview")
		C.Settle("clock", Note("clock"))
		C.Settle("dock", Note("dock"), "layout")
	end)
	assert(table.concat(ran, ",") == "dock:dock,clock:clock,view:view,pane:pane,map:map", "each phase settles before the next, whoever asked first: " .. table.concat(ran, ","))
	ran = {}
	C.Change(function()
		C.Settle("A", function()
			ran[#ran + 1] = "A"
			C.Settle("C", Note("C"), "layout")
		end)
		C.Settle("B", Note("B"))
	end)
	assert(table.concat(ran, ",") == "A,C:C,B:B", "work an earlier phase asks for during the settle runs ahead of later work already waiting: " .. table.concat(ran, ","))
	ran = {}
	C.Change(function()
		C.Settle("pane", function()
			ran[#ran + 1] = "pane"
			C.Settle("clock", Note("clock"))
			C.Settle("pane", Note("pane again"), "preview")
		end, "preview")
	end)
	assert(table.concat(ran, ",") == "pane,clock:clock,pane again:pane", "state a view changes settles before the view looks again: " .. table.concat(ran, ","))

	-- A chain that keeps asking new owners is stopped by the settle's own bound, reported, and the next change settles.
	local chain = 0
	local function Chain()
		chain = chain + 1
		C.Settle("link " .. chain, Chain)
	end
	errors = #env._errors
	assert(pcall(C.Change, function() C.Settle("link 0", Chain) end), "a change whose settle stops a chain of new owners returns")
	assert(chain > 20 and chain <= 1000, "a chain of new owners is stopped after a bounded number of runs, ran " .. chain)
	assert(#env._errors == errors + 1 and tostring(env._errors[#env._errors]):find("link", 1, true), "the stopped chain is reported: " .. tostring(env._errors[#env._errors]))
	C.Change(function() C.Settle("after chain", Note("after chain")) end)
	assert(ran[#ran] == "after chain:after chain", "the next change settles its work after a stopped chain")

	-- Naming an owner for a report runs none of its code, so a name that asks for more work cannot carry a chain past
	-- the settle's bound.
	local links, named = 0, 0
	local function Link()
		links = links + 1
		C.Settle(setmetatable({}, { __tostring = function()
			named = named + 1
			C.Settle("asked by a name " .. named, Note("asked by a name"))
			return "named link"
		end }), Link)
	end
	errors = #env._errors
	ran = {}
	assert(pcall(C.Change, function() C.Settle("first link", Link) end), "a change whose settle stops a chain of named owners returns")
	assert(links == 200, "a chain of named owners stops at the settle's bound of 200 runs, ran " .. links)
	assert(named == 0 and #ran == 0, "the report names no owner by running its code: " .. named .. " names asked, " .. #ran .. " runs from them")
	assert(#env._errors == errors + 1, "the stopped chain of named owners is reported")
	C.Change(function() C.Settle("after names", Note("after names")) end)
	assert(ran[#ran] == "after names:after names", "the next change settles its work after a stopped chain of named owners")

	-- An owner no table can hold is refused at the call and leaves nothing behind: the next work still settles.
	Raises(function() C.Settle(0 / 0, Note("x")) end, "an owner is required", "Settle with a NaN owner")
	C.Settle("after NaN", Note("after NaN"))
	assert(ran[#ran] == "after NaN:after NaN", "work asked for after a refused NaN owner runs")
	Raises(function() C.Settle("x", Note("x"), "soon") end, "phase must be one of", "Settle with an unknown phase")
	Raises(function() C.Settle("x", Note("x"), false) end, "phase must be one of", "Settle with a false phase")
	C.Settle("after phase", Note("after phase"))
	assert(ran[#ran] == "after phase:after phase", "work asked for after a refused phase runs")

	Raises(function() C.Settle(false, Note("x")) end, "an owner is required", "Settle with a false owner")
	Raises(function() C.Settle(nil, Note("x")) end, "an owner is required", "Settle without an owner")
	Raises(function() C.Settle("x", 1) end, "fn must be a function", "Settle without a function")
	Raises(function() C.Change(1) end, "fn must be a function", "Change without a function")
end

-- Events ---------------------------------------------------------------------------------------

do
	local env, K = CoreEnv.New()
	local E = K.Events
	CoreEnv.Boot(env)

	-- A core service may register at any time. Its frame appears only when it first registers.
	local frames = #env._frames
	local got = {}
	E.Register("TestService", "BAG_UPDATE", function(event, bag)
		got[#got + 1] = event .. ":" .. tostring(bag)
	end)
	assert(#env._frames == frames + 1, "the first Register creates the owner's one event frame")
	E.Register("TestService", "BAG_UPDATE_DELAYED", function(event)
		got[#got + 1] = event
	end)
	assert(#env._frames == frames + 1, "an owner keeps one frame for all its events")
	env.FireEvent("BAG_UPDATE", 3)
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(got[1] == "BAG_UPDATE:3" and got[2] == "BAG_UPDATE_DELAYED", "handlers get the event name and payload")

	E.Unregister("TestService", "BAG_UPDATE")
	env.FireEvent("BAG_UPDATE", 4)
	assert(#got == 2, "Unregister stops one event")
	E.UnregisterAll("TestService")
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(#got == 2, "UnregisterAll stops every event of the owner")

	-- Unit events honour their unit filter.
	E.RegisterUnit("TestService", "UNIT_HEALTH", function(_, unit)
		got[#got + 1] = unit
	end, "player", "target")
	env.FireEvent("UNIT_HEALTH", "focus")
	env.FireEvent("UNIT_HEALTH", "target")
	assert(got[#got] == "target" and #got == 3, "RegisterUnit passes its units to the frame")

	-- A handler that errors is reported and counted, so /kstyle test sees it, and other frames still get the event.
	local errorsBefore = K.ErrorCount()
	local seen = 0
	E.Register("FailingService", "PLAYER_FLAGS_CHANGED", function()
		error("handler broke")
	end)
	E.Register("TestService", "PLAYER_FLAGS_CHANGED", function(_, unit)
		seen = seen + 1
		assert(unit == "player", "arguments still reach the handler")
	end)
	env.FireEvent("PLAYER_FLAGS_CHANGED", "player")
	assert(seen == 1, "the next frame still gets the event")
	assert(K.ErrorCount() == errorsBefore + 1, "an event handler error is counted")
	assert(tostring(env._errors[#env._errors]):find("handler broke", 1, true), "an event handler error goes to the error handler")

	-- A module may register only while it is on.
	Raises(function()
		E.Register("UnitFrames", "PLAYER_TARGET_CHANGED", function() end)
	end, "UnitFrames is off", "Register for a module that is off")
	Raises(function() E.Register("TestService", "BAG_UPDATE", nil) end, "function", "Register without a function")
end

-- Modules: registration --------------------------------------------------------------------------

do
	local _, K = CoreEnv.New()
	local M = K.Modules
	Raises(function() M.Register(Module("NotAModule")) end, "unknown key NotAModule", "an unknown module name")
	Raises(function() M.Register({ name = "UnitFrames", Disable = function() end }) end, "Enable", "a module without Enable")
	Raises(function() M.Register({ name = "UnitFrames", Enable = function() end }) end, "Disable", "a module without Disable")
	Raises(function()
		M.Register(Module("UnitFrames", { defaults = { enabled = true } }))
	end, "defaults.enabled", "a module whose default switch differs from Features")
	M.Register(Module("UnitFrames"))
	Raises(function() M.Register(Module("UnitFrames")) end, "already registered", "a second registration")
	assert(M.IsEnabled("UnitFrames") == false, "a module is off before the saved data loads")
	Raises(function() M.IsEnabled("Nope") end, "unknown key Nope", "IsEnabled on an unknown module")
end

-- Modules: off by default, free while off ---------------------------------------------------------

do
	local env, K = CoreEnv.New()
	local def = Module("UnitFrames", { defaults = { width = 220 } })
	K.Modules.Register(def)
	CoreEnv.Boot(env)
	assert(#def.calls == 0, "code defaults leave every module off, so Enable never runs")
	assert(K.Modules.IsEnabled("UnitFrames") == false and K.Modules.IsRunning("UnitFrames") == false)
	local core = CoreEnv.New()
	CoreEnv.Boot(core)
	assert(#env._frames == #core._frames, "a module that is off costs no frames beyond the core's enabled features")
	assert(K.Store.Module("UnitFrames").width == 220, "its defaults are still readable")
end

-- Modules: a saved switch starts the module at PLAYER_LOGIN, even in combat ----------------------

do
	local saved = { version = 1, profiles = { Default = { UnitFrames = { enabled = true } } }, characters = {} }
	local env, K = CoreEnv.New({ saved = saved })
	local events = {}
	local def = Module("UnitFrames", {
		onEnable = function()
			K.Events.Register("UnitFrames", "PLAYER_TARGET_CHANGED", function(event)
				events[#events + 1] = event
			end)
			K.Callbacks.Register("ThemeChanged", "UnitFrames", function()
				events[#events + 1] = "ThemeChanged"
			end)
		end,
	})
	local other = Module("ActionBars")
	K.Modules.Register(def)
	K.Modules.Register(other)
	CoreEnv.LoadSaved(env)
	assert(#def.calls == 0, "modules do not start at ADDON_LOADED")
	env._combat = true
	CoreEnv.Login(env)
	assert(def.calls[1] == "Enable" and #def.calls == 1, "an enabled module starts at PLAYER_LOGIN, even in combat")
	assert(#other.calls == 0, "a module that is off stays off")
	assert(K.Modules.IsEnabled("UnitFrames") and K.Modules.IsRunning("UnitFrames"))
	env._combat = false

	env.FireEvent("PLAYER_TARGET_CHANGED")
	K.Callbacks.Fire("ThemeChanged")
	assert(#events == 2, "a running module gets its events and callbacks")

	-- Disable unregisters the module's events and its callbacks, even ones the module forgot.
	K.Modules.Disable("UnitFrames")
	assert(def.calls[2] == "Disable", "Disable runs the module's Disable")
	env.FireEvent("PLAYER_TARGET_CHANGED")
	K.Callbacks.Fire("ThemeChanged")
	assert(#events == 2, "a disabled module gets no events and no callbacks")
	assert(K.Modules.IsEnabled("UnitFrames") == false and K.Store.Module("UnitFrames").enabled == false)
	assert(not CoreEnv.Printed(env, "reload"), "a replace module needs no reload")

	-- Enable out of combat runs now; in combat it waits for PLAYER_REGEN_ENABLED.
	K.Modules.Enable("UnitFrames")
	assert(def.calls[3] == "Enable", "Enable out of combat runs at once")
	env.SetCombat(true)
	K.Modules.Disable("UnitFrames")
	assert(#def.calls == 3, "Disable in combat waits")
	assert(K.Modules.IsEnabled("UnitFrames") == false, "the switch changes at once")
	K.Modules.Enable("UnitFrames")
	env.SetCombat(false)
	assert(#def.calls == 3, "a switch that ends where it started does nothing after combat")
	env.SetCombat(true)
	K.Modules.Disable("UnitFrames")
	env.SetCombat(false)
	assert(def.calls[4] == "Disable" and #def.calls == 4, "the queued change runs after combat")
end

-- Modules: the game's real order: module addons load after the core's ADDON_LOADED ----------------

do
	local saved = { version = 1, profiles = { Default = { UnitFrames = { enabled = true } } } }
	local env, K = CoreEnv.New({ saved = saved })
	CoreEnv.LoadSaved(env)
	local def = Module("UnitFrames")
	K.Modules.Register(def)
	local other = Module("ActionBars")
	K.Modules.Register(other)
	K.Modules.Enable("ActionBars")
	assert(#def.calls == 0 and #other.calls == 0, "a module that registers or is switched on before PLAYER_LOGIN waits for it")
	CoreEnv.Login(env)
	assert(def.calls[1] == "Enable" and other.calls[1] == "Enable", "both start at PLAYER_LOGIN")
	assert(#def.calls == 1 and #other.calls == 1, "each starts once")
end

-- Modules: a reskin module asks for a reload when it is turned off -------------------------------

do
	local saved = { version = 1, profiles = { Default = { Skins = { enabled = true } } } }
	local env, K = CoreEnv.New({ saved = saved })
	local def = Module("Skins", { reskin = true })
	K.Modules.Register(def)
	local asked
	K.Callbacks.Register("ReloadNeeded", "test", function(_, name)
		asked = name
	end)
	CoreEnv.Boot(env)
	assert(K.Modules.NeedsReload() == false)
	K.Modules.Disable("Skins")
	assert(def.calls[2] == "Disable", "a reskin module still runs Disable")
	assert(K.Modules.NeedsReload() == true and asked == "Skins", "turning off a reskin module asks for a reload")
	assert(CoreEnv.Printed(env, "/reload"), "the player is told to type /reload")
end

-- Modules: a failing Enable is reported and does not stop the others ------------------------------

do
	local saved = { version = 1, profiles = { Default = { UnitFrames = { enabled = true }, ActionBars = { enabled = true } } } }
	local env, K = CoreEnv.New({ saved = saved })
	local bad = Module("UnitFrames", {
		onEnable = function()
			K.Events.Register("UnitFrames", "PLAYER_TARGET_CHANGED", function() end)
			error("enable failed")
		end,
	})
	local good = Module("ActionBars")
	K.Modules.Register(bad)
	K.Modules.Register(good)
	CoreEnv.Boot(env)
	assert(#env._errors == 1 and tostring(env._errors[1]):find("enable failed", 1, true), "the error is reported")
	assert(good.calls[1] == "Enable", "the next module still starts")
	assert(K.Modules.IsRunning("UnitFrames") == false, "a module whose Enable failed is not running")
	assert(Count(bad.calls, "Disable") == 1, "a failed Enable is cleaned up with Disable")
	K.Options.Write("Rest", "enabled", false)
	for _, frame in ipairs(env._frames) do
		assert(not frame:IsEventRegistered("PLAYER_TARGET_CHANGED"), "a failed module keeps no events")
	end
end

-- Modules: Disable runs with the module already off and its listeners released ---------------------
-- So what a module's Disable sets off, such as Bags' LayoutChanged, reaches none of its own listeners, and Layout and the
-- widget kit treat its frames as off. The cleanup after a failed Enable runs the same way (DC-20261211-6).

do
	local saved = { version = 1, profiles = { Default = { UnitFrames = { enabled = true }, ActionBars = { enabled = true } } } }
	local env, K = CoreEnv.New({ saved = saved })
	local heard, running = {}, {}
	local function Stopping(name, fail)
		return Module(name, {
			onEnable = function()
				K.Callbacks.Register("LayoutChanged", name, function() heard[#heard + 1] = name end)
				if fail then error("enable failed") end
			end,
			onDisable = function()
				running[name] = K.Modules.IsRunning(name)
				K.Callbacks.Fire("LayoutChanged", name)
			end,
		})
	end
	local good, bad = Stopping("UnitFrames"), Stopping("ActionBars", true)
	K.Modules.Register(good)
	K.Modules.Register(bad)
	CoreEnv.Boot(env)
	assert(Count(bad.calls, "Disable") == 1, "a failed Enable is cleaned up with Disable")
	assert(running.ActionBars == false, "the cleanup after a failed Enable runs with the module off")
	assert(#heard == 1 and heard[1] == "UnitFrames", "it reaches none of the failed module's listeners: " .. table.concat(heard, ", "))
	K.Callbacks.Fire("LayoutChanged", "x")
	assert(#heard == 2 and heard[2] == "UnitFrames", "a running module hears its callbacks")
	K.Modules.Disable("UnitFrames")
	assert(good.calls[2] == "Disable" and running.UnitFrames == false, "Disable runs with the module off")
	assert(#heard == 2, "what Disable fires reaches none of the module's own listeners: " .. table.concat(heard, ", "))
end

-- Modules: a module that registers after login, and profile changes ------------------------------

do
	local saved = { version = 1, profiles = { Default = {}, Raid = { ActionBars = { enabled = true } } } }
	local env, K = CoreEnv.New({ saved = saved })
	CoreEnv.Boot(env)
	local def = Module("ActionBars")
	K.Modules.Register(def)
	assert(#def.calls == 0, "a module that registers after login stays off when its switch is off")
	K.Store.SetProfile("Raid")
	assert(def.calls[1] == "Enable", "switching to a profile that turns a module on starts it")
	K.Store.SetProfile("Default")
	assert(def.calls[2] == "Disable", "switching back stops it")
	K.Store.SetProfile("Raid")
	local late = Module("Chat")
	K.Store.Profile().Chat.enabled = true
	K.Modules.Register(late)
	assert(late.calls[1] == "Enable", "a module that registers after login starts at once when its switch is on")
	local names = K.Modules.List()
	-- The core registers no module of its own: the icon module went with the loose-file icon pack.
	assert(names[1] == "ActionBars" and names[2] == "Chat" and #names == 2, "List gives the registered modules in order")
end

print("lifecycle ok")
