-- test-databars-part-failure.lua: a Data Bars part that throws while it switches on is switched off again and left
-- out, and the later parts still draw and handle their events. The error is still reported, setting and refresh
-- changes reach only the parts that started, and switching Data Bars off stops only those, in reverse, leaving
-- nothing registered. Turned on again, every part starts. Decided by Lee on 2026-12-05 with the chat's startup
-- policy: one piece must never stop its module (AGENTS.md). Before, the core turned Data Bars off when any part threw.
local D = dofile("Tools/regression/databars_env.lua")

local NAMES = { "Bars", "Blizzard", "Strip", "Menus" }
local HOOKS = { "Enable", "Disable", "Setting", "Refresh" }

local function Sorted(set)
	local out = {}
	for key, count in pairs(set) do
		out[#out + 1] = key .. "=" .. tostring(count)
	end
	table.sort(out)
	return table.concat(out, " ")
end

-- Core events have no public listing either: the test follows the module's own event owners (named DataBars...).
local function FollowEvents(K)
	local live = {}
	local Register, RegisterUnit, Unregister, UnregisterAll = K.Events.Register, K.Events.RegisterUnit, K.Events.Unregister, K.Events.UnregisterAll
	local function Ours(owner)
		return type(owner) == "string" and owner:find("^DataBars") ~= nil
	end
	K.Events.Register = function(owner, event, ...)
		if Ours(owner) then
			live[owner .. " " .. event] = true
		end
		return Register(owner, event, ...)
	end
	K.Events.RegisterUnit = function(owner, event, ...)
		if Ours(owner) then
			live[owner .. " " .. event] = true
		end
		return RegisterUnit(owner, event, ...)
	end
	K.Events.Unregister = function(owner, event)
		live[tostring(owner) .. " " .. tostring(event)] = nil
		return Unregister(owner, event)
	end
	K.Events.UnregisterAll = function(owner)
		for key in pairs(live) do
			if key:sub(1, #owner + 1) == owner .. " " then
				live[key] = nil
			end
		end
		return UnregisterAll(owner)
	end
	return live
end

local function FollowCallbacks(K)
	local live = {}
	local Register, Unregister, UnregisterAll = K.Callbacks.Register, K.Callbacks.Unregister, K.Callbacks.UnregisterAll
	K.Callbacks.Register = function(event, owner, fn)
		live[event .. ":" .. tostring(owner)] = owner
		return Register(event, owner, fn)
	end
	K.Callbacks.Unregister = function(event, owner)
		live[event .. ":" .. tostring(owner)] = nil
		return Unregister(event, owner)
	end
	K.Callbacks.UnregisterAll = function(owner)
		for key, held in pairs(live) do
			if held == owner then
				live[key] = nil
			end
		end
		return UnregisterAll(owner)
	end
	return live
end

-- What Data Bars holds and shows: its events, core callbacks, its bars, strip and menus, and Blizzard's fade.
local function State(ns, probe)
	local events, live, shown = {}, {}, {}
	for key in pairs(probe.events) do
		events[key] = 1
	end
	for key in pairs(probe.callbacks) do
		live[key] = 1
	end
	for _, def in ipairs(ns.Bars.DEFS) do
		local view = ns.Bars.views[def.id]
		shown["bar." .. def.id] = tostring(view ~= nil and view.holder:IsShown())
	end
	shown.strip = tostring(ns.Strip.view ~= nil and ns.Strip.view.frame:IsShown())
	for _, id in ipairs({ "micro", "bags" }) do
		local holder = ns.Menus.Holder(id)
		shown["menu." .. id] = tostring(holder ~= nil and holder:IsShown())
	end
	shown.blizzardFaded = tostring(ns.Blizzard.IsFaded())
	return table.concat({ "events " .. Sorted(events), "callbacks " .. Sorted(live), "shown " .. Sorted(shown) }, "\n")
end

-- Data Bars with every part's hooks counted. fail names a part and how its Enable throws: "late" after it ran in
-- full, "early" before it did anything. absent names a part whose Enable and Disable do nothing.
local function DataBars(fail, how, absent)
	local env, K, ns, game = D.New({ enable = false })
	local events, callbacks = FollowEvents(K), FollowCallbacks(K)
	assert(#ns.parts == #NAMES and ns.parts[1].Enable == ns.Bars.Enable and ns.parts[3].Enable == ns.Strip.Enable
		and ns.parts[4].Enable == ns.Menus.Enable, "the parts are Bars, Blizzard, Strip, Menus")
	local calls, order = {}, {}
	local run = { fail = fail }
	for i, name in ipairs(NAMES) do
		local part = ns.parts[i]
		calls[name] = {}
		for _, hook in ipairs(HOOKS) do
			calls[name][hook] = 0
			local original = part[hook]
			if absent == name and (hook == "Enable" or hook == "Disable") then
				original = function() end
			end
			part[hook] = function(...)
				calls[name][hook] = calls[name][hook] + 1
				order[#order + 1] = name .. "." .. hook
				if hook == "Enable" and run.fail == name and how == "early" then
					error("injected data bars part failure: " .. name)
				end
				local a, b = original(...)
				if hook == "Enable" and run.fail == name and how == "late" then
					error("injected data bars part failure: " .. name)
				end
				return a, b
			end
		end
	end
	return env, K, ns, game, { calls = calls, order = order, run = run, events = events, callbacks = callbacks }
end

local function Errors(env)
	local out = {}
	for _, err in ipairs(env._errors) do
		out[#out + 1] = tostring(err)
	end
	return table.concat(out, " | ")
end

local function Expect(calls, hook, want)
	local got, expected = {}, {}
	for _, name in ipairs(NAMES) do
		got[#got + 1] = name .. "=" .. calls[name][hook]
		expected[#expected + 1] = name .. "=" .. (want[name] or 0)
	end
	got, expected = table.concat(got, " "), table.concat(expected, " ")
	assert(got == expected, hook .. " calls: want " .. expected .. ", got " .. got)
end

local function Each(value, except)
	local out = {}
	for _, name in ipairs(NAMES) do
		out[name] = name ~= except and value or 0
	end
	return out
end

local function Clear(list)
	for i = #list, 1, -1 do
		list[i] = nil
	end
end

-- Whether the strip hangs under the experience bar as its slab, and whether it is its own element in the layout.
local function Dock(K, ns)
	local view = ns.Strip.view
	return "docked=" .. tostring(view ~= nil and view.slab ~= nil) .. " live=" .. tostring(K.Layout.Live("databars.strip"))
end

local function Reference(absent)
	local env, K, ns, _, probe = DataBars(nil, nil, absent)
	K.Modules.Enable("DataBars")
	env.RunTimers()
	assert(#env._errors == 0, "the reference starts cleanly: " .. Errors(env))
	return State(ns, probe), Dock(K, ns)
end

local healthy, healthyDock = Reference()
assert(healthyDock == "docked=true live=false" and healthy:find("blizzardFaded=true", 1, true),
	"by default the strip docks under the experience bar and Blizzard's bars fade")

-- Without the bars there is no slab to dock under and nothing to stand in for Blizzard's bars: the strip stands on its
-- own and Blizzard's bars stay as they are.
local noBars, noBarsDock = Reference("Bars")
assert(noBarsDock == "docked=false live=true" and noBars:find("blizzardFaded=false", 1, true),
	"without the bars the strip stands alone and Blizzard's bars stay")

for _, failing in ipairs(NAMES) do
	local without, withoutDock = Reference(failing)
	for _, how in ipairs({ "late", "early" }) do
		local label = failing .. " (" .. how .. ")"
		local env, K, ns, _, probe = DataBars(failing, how)
		local calls = probe.calls
		local before = State(ns, probe)
		K.Modules.Enable("DataBars")
		env.RunTimers()

		assert(#env._errors == 1 and Errors(env):find("injected data bars part failure: " .. failing, 1, true),
			label .. ": the part's own error is reported, and only it: " .. Errors(env))
		assert(K.Modules.IsRunning("DataBars") and not K.Modules.HasFailed("DataBars"), label .. ": Data Bars keeps running")
		Expect(calls, "Enable", Each(1))
		Expect(calls, "Disable", { [failing] = 1 })
		local got = State(ns, probe)
		assert(got == without, label .. ": the failed part holds and shows nothing, the others as they do without it\nwant:\n"
			.. without .. "\ngot:\n" .. got)
		assert(failing == "Strip" or Dock(K, ns) == withoutDock, label .. ": the strip docks as it does without the part: " .. Dock(K, ns))

		for _, name in ipairs(NAMES) do
			calls[name].Setting, calls[name].Refresh = 0, 0
		end
		K.Options.Write("DataBars", "strip.valueCustom", { r = 1, g = 1, b = 1 })
		K.Callbacks.Fire("ThemeChanged")
		env.RunTimers()
		Expect(calls, "Setting", Each(1, failing))
		Expect(calls, "Refresh", Each(1, failing))
		assert(#env._errors == 1, label .. ": the running parts take changes without errors: " .. Errors(env))

		Clear(probe.order)
		K.Modules.Disable("DataBars")
		env.RunTimers()
		assert(not K.Modules.IsRunning("DataBars") and #env._errors == 1, label .. ": Data Bars switches off cleanly: " .. Errors(env))
		local reverse = {}
		for i = #NAMES, 1, -1 do
			if NAMES[i] ~= failing then
				reverse[#reverse + 1] = NAMES[i] .. ".Disable"
			end
		end
		assert(table.concat(probe.order, " ") == table.concat(reverse, " "),
			label .. ": only the parts that started switch off, in reverse: " .. table.concat(probe.order, " "))
		local off = State(ns, probe)
		assert(off == before, label .. ": switched off, Data Bars holds and shows what it did before it first ran\nwant:\n"
			.. before .. "\ngot:\n" .. off)

		K.Modules.Enable("DataBars")
		env.RunTimers()
		assert(K.Modules.IsRunning("DataBars") and #env._errors == 2, label .. ": on again with the failure still there, Data Bars runs")
		assert(State(ns, probe) == without, label .. ": on again, the failed part still holds and shows nothing")
		K.Modules.Disable("DataBars")
		env.RunTimers()

		probe.run.fail = nil
		K.Modules.Enable("DataBars")
		env.RunTimers()
		assert(K.Modules.IsRunning("DataBars") and #env._errors == 2, label .. ": with the failure gone, Data Bars starts cleanly")
		got = State(ns, probe)
		assert(got == healthy, label .. ": every part runs again, as on a clean start\nwant:\n" .. healthy .. "\ngot:\n" .. got)
		assert(Dock(K, ns) == healthyDock, label .. ": and the strip docks again: " .. Dock(K, ns))
		for _, name in ipairs(NAMES) do
			calls[name].Setting, calls[name].Disable = 0, 0
		end
		K.Options.Write("DataBars", "strip.valueCustom", { r = 0, g = 1, b = 1 })
		Expect(calls, "Setting", Each(1))
		K.Modules.Disable("DataBars")
		env.RunTimers()
		Expect(calls, "Disable", Each(1))
		assert(#env._errors == 2, label .. ": the clean run raises nothing: " .. Errors(env))
	end
end

-- Under the Frames HUD both strips stand on their own, each a live element in the layout. A strip that throws while it
-- switches on, before or after a first clean run, leaves neither live while Data Bars runs, so Layout no longer treats
-- the hidden strips as on screen. With the failure gone both are live again.
for _, how in ipairs({ "late", "early" }) do
	local label = "Strip under Frames (" .. how .. ")"
	local env, K, ns, _, probe = DataBars(nil, how)
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("DataBars", "strip.second", true)
	local function Live()
		return "strip=" .. tostring(K.Layout.Live("databars.strip")) .. " second=" .. tostring(K.Layout.Live("databars.strip2"))
	end
	K.Modules.Enable("DataBars")
	env.RunTimers()
	assert(#env._errors == 0 and Live() == "strip=true second=true", label .. ": both strips start live: " .. Live() .. " " .. Errors(env))
	K.Modules.Disable("DataBars")
	env.RunTimers()

	probe.run.fail = "Strip"
	K.Modules.Enable("DataBars")
	env.RunTimers()
	assert(#env._errors == 1 and K.Modules.IsRunning("DataBars"), label .. ": the error is reported and Data Bars runs: " .. Errors(env))
	assert(not ns.Strip.view.frame:IsShown() and not ns.Strip.second.frame:IsShown(), label .. ": both strips are hidden")
	assert(Live() == "strip=false second=false", label .. ": and neither is live: " .. Live())
	K.Modules.Disable("DataBars")
	env.RunTimers()

	probe.run.fail = nil
	K.Modules.Enable("DataBars")
	env.RunTimers()
	assert(#env._errors == 1 and Live() == "strip=true second=true", label .. ": with the failure gone both are live again: " .. Live())
	K.Modules.Disable("DataBars")
	env.RunTimers()
end

-- Lockdown already on at login, the fixture the reload-in-combat tests hold (the client's order is not yet checked on
-- Forever; see test-unitframes-castbar-combat-reload.lua): Data Bars starts inside the lockdown, where a strip that throws
-- cannot be hidden. Standing on its own under Frames, it stays live exactly while it shows, and when the fight ends it is
-- hidden and leaves the layout. Data Bars runs on.
for _, how in ipairs({ "late", "early" }) do
	local label = "Strip at a login in combat (" .. how .. ")"
	local saved = { version = 51, account = { setupSeen = true }, profiles = { Default = {
		HudStyle = { style = "frames" }, DataBars = { enabled = true },
	} } }
	local env, K, ns = D.New({ enable = false, saved = saved, setup = function(e)
		-- Made before any addon's frame, so it sees PLAYER_LOGIN first: the part is wrapped and the fight on before Modules starts Data Bars.
		local first = e.CreateFrame("Frame")
		first:RegisterEvent("PLAYER_LOGIN")
		first:SetScript("OnEvent", function()
			local part = e._addons.KstyleUI_DataBars.parts[3]
			local enable = part.Enable
			part.Enable = function(...)
				if how == "early" then
					error("injected data bars part failure: Strip")
				end
				enable(...)
				error("injected data bars part failure: Strip")
			end
			e.SetCombat(true)
		end)
	end })
	local function Shown()
		return ns.Strip.view ~= nil and ns.Strip.view.frame:IsShown()
	end
	env.RunTimers()
	assert(env.InCombatLockdown() and K.Modules.IsRunning("DataBars"), label .. ": Data Bars starts in the fight")
	assert(#env._errors == 1 and Errors(env):find("injected data bars part failure: Strip", 1, true), label .. ": the error is reported: " .. Errors(env))
	assert(Shown() == (how == "late") and K.Layout.Live("databars.strip") == Shown(), label .. ": in the fight the strip is live exactly while it shows")
	env.SetCombat(false)
	env.RunTimers()
	assert(not Shown() and K.Layout.Live("databars.strip") == false, label .. ": after the fight the strip is hidden and not live")
	assert(K.Modules.IsRunning("DataBars") and #env._errors == 1, label .. ": Data Bars runs on: " .. Errors(env))
end

-- The plan's case: the bars register their quest experience events, then throw. Those events are released, the bars
-- stay hidden through their own events, and the strip after them still draws and updates its gold on a money event.
do
	local env, K, ns, game, probe = DataBars("Bars", "late")
	K.Store.Module("DataBars").xp.questXP = true
	local function Listening(event)
		local n = 0
		for _, frame in ipairs(env._frames) do
			if frame:IsEventRegistered(event) then
				n = n + 1
			end
		end
		return n
	end
	local quests = Listening("QUEST_LOG_UPDATE")
	K.Modules.Enable("DataBars")
	env.RunTimers()
	assert(Errors(env):find("injected data bars part failure: Bars", 1, true) and #env._errors == 1, "the error is reported")
	assert(K.Modules.IsRunning("DataBars"), "Data Bars keeps running")
	assert(Listening("QUEST_LOG_UPDATE") == quests, "the bars' quest experience events are released")
	assert(ns.Strip.view.frame:IsShown(), "the strip draws")
	game.money = 2000000
	env.FireEvent("PLAYER_MONEY")
	env.RunTimers()
	assert(ns.Strip.view.items.gold.value:GetText() == "200g 0s 0c", "the strip handles its events: " .. tostring(ns.Strip.view.items.gold.value:GetText()))
	game.xp = 20000
	env.FireEvent("PLAYER_XP_UPDATE")
	env.FireEvent("QUEST_LOG_UPDATE")
	env.RunTimers()
	assert(not ns.Bars.views.xp.holder:IsShown(), "the failed bars stay hidden through their own events")
	assert(#env._errors == 1, "and nothing else throws: " .. Errors(env))
	Expect(probe.calls, "Disable", { Bars = 1 })
end

print("data bars part failure ok")
