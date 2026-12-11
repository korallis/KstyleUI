-- test-meters-part-failure.lua: a Meters part that throws while it starts is stopped again and left out, and the other
-- parts start and work. The error is still reported, theme, setting, layout and dock changes and the shared events reach
-- only the parts that started, and switching Meters off stops only those, in reverse. Turned on again, every part starts.
local M = dofile("Tools/regression/meters_env.lua")

local NAMES = { "Damage", "Damage2", "Threat", "Swing", "Timer", "History" }
local HOOKS = { "Start", "Stop", "Apply", "Resized", "OnEvent", "DamageDockChanged" }
local MOVERS = {
	Damage = { "meters.damage" }, Damage2 = { "meters.damage2" }, Threat = { "meters.threat" },
	Swing = { "meters.swing" }, Timer = { "meters.timer" }, History = { "meters.historyIcons", "meters.historyBars" },
}

local function Errors(env)
	local out = {}
	for _, err in ipairs(env._errors) do
		out[#out + 1] = tostring(err)
	end
	return table.concat(out, " | ")
end

local function Meters(fail, how)
	local env, K, ns = M.New({ game = function(e) e._group = { raid = false, size = 2 } end })
	for key, value in pairs({ ["damage2.shown"] = true, ["timer.shown"] = true, ["history.icons"] = true, ["history.bars"] = true }) do
		M.Write(env, K, key, value)
	end
	local calls, order = {}, {}
	local run = { fail = fail }
	for _, name in ipairs(NAMES) do
		local part = ns[name]
		calls[name] = {}
		for _, hook in ipairs(HOOKS) do
			local original = part[hook]
			if original then
				calls[name][hook] = 0
				part[hook] = function(self, ...)
					calls[name][hook] = calls[name][hook] + 1
					order[#order + 1] = name .. "." .. hook
					if hook == "Start" and run.fail == name and how == "early" then
						error("injected meters part failure: " .. name)
					end
					local a, b = original(self, ...)
					if hook == "Start" and run.fail == name and how == "late" then
						error("injected meters part failure: " .. name)
					end
					return a, b
				end
			end
		end
	end
	return env, K, ns, { calls = calls, order = order, run = run }
end

local function Reset(calls)
	for _, name in ipairs(NAMES) do
		for hook in pairs(calls[name]) do
			calls[name][hook] = 0
		end
	end
end

local function Clear(list)
	for i = #list, 1, -1 do
		list[i] = nil
	end
end

local function Expect(calls, hook, want, label)
	local got, expected = {}, {}
	for _, name in ipairs(NAMES) do
		if calls[name][hook] then
			got[#got + 1] = name .. "=" .. calls[name][hook]
			expected[#expected + 1] = name .. "=" .. (want[name] or 0)
		end
	end
	got, expected = table.concat(got, " "), table.concat(expected, " ")
	assert(got == expected, label .. ": " .. hook .. " calls: want " .. expected .. ", got " .. got)
end

local function Each(names, except)
	local out = {}
	for _, name in ipairs(names) do
		if name ~= except then
			out[name] = 1
		end
	end
	return out
end

local function Frame(frame)
	if not frame then
		return "none"
	end
	return frame:IsShown() and "shown" or "hidden"
end

local function Seen(ns, name)
	local part = ns[name]
	if name == "History" then
		return Frame(part.holder) .. "/" .. Frame(part.list and part.list.holder)
	end
	return Frame(part.holder)
end

local function Movers(K, failing, label)
	for _, name in ipairs(NAMES) do
		for _, key in ipairs(MOVERS[name]) do
			assert(K.Layout.Live(key) == (name ~= failing), label .. ": Layout Mode shows " .. key .. " only while its part runs")
		end
	end
end

local function View(ns)
	local out = {}
	for _, name in ipairs(NAMES) do
		out[name] = Seen(ns, name)
	end
	return out
end

local healthy
do
	local env, K, ns, probe = Meters()
	M.Enable(env, K)
	assert(#env._errors == 0, "the reference starts cleanly: " .. Errors(env))
	healthy = View(ns)
	for _, name in ipairs(NAMES) do
		assert(healthy[name]:find("^shown"), "the reference shows " .. name .. ": " .. healthy[name])
	end
	Expect(probe.calls, "Start", Each(NAMES), "reference")
	Expect(probe.calls, "Stop", {}, "reference")
	Movers(K, nil, "reference")
end

for _, failing in ipairs(NAMES) do
	for _, how in ipairs({ "late", "early" }) do
		local label = failing .. " (" .. how .. ")"
		local env, K, ns, probe = Meters(failing, how)
		local calls = probe.calls
		local function Contained(errors)
			assert(#env._errors == errors and Errors(env):find("injected meters part failure: " .. failing, 1, true),
				label .. ": the part's own error is reported, and only it: " .. Errors(env))
			assert(K.Modules.IsRunning("Meters") and not K.Modules.HasFailed("Meters"), label .. ": Meters keeps running")
			Expect(calls, "Start", Each(NAMES), label)
			Expect(calls, "Stop", { [failing] = 1 }, label .. ": the failed part is stopped again, and only it")
			local view = View(ns)
			assert(not view[failing]:find("shown", 1, true), label .. ": the failed part shows nothing: " .. view[failing])
			for _, name in ipairs(NAMES) do
				assert(name == failing or view[name] == healthy[name],
					label .. ": " .. name .. " starts and shows as it does on a clean start: " .. view[name])
			end
			Movers(K, failing, label)
		end

		M.Enable(env, K)
		Contained(1)

		Reset(calls)
		env.FireEvent("PLAYER_ENTERING_WORLD")
		env.RunTimers()
		Expect(calls, "OnEvent", Each(NAMES, failing), label .. ": a shared event reaches every running part, not the failed one")

		Reset(calls)
		K.Callbacks.Fire("ThemeChanged")
		env.RunTimers()
		Expect(calls, "Apply", Each(NAMES, failing), label .. ": a theme change reaches only the running parts")

		Reset(calls)
		M.Write(env, K, "threat.warnAt", 70)
		Expect(calls, "Apply", Each({ "Threat" }, failing), label .. ": a threat setting reaches the threat part only while it runs")
		Reset(calls)
		M.Write(env, K, "timer.decimal", true)
		Expect(calls, "Apply", Each({ "Timer" }, failing), label .. ": a timer setting reaches the timer only while it runs")

		Reset(calls)
		K.Callbacks.Fire("LayoutChanged", "meters.damage")
		Expect(calls, "Resized", Each({ "Damage", "Threat" }, failing), label .. ": resizing the damage meter resizes it and the threat card beside it")
		Reset(calls)
		K.Callbacks.Fire("LayoutChanged", "meters.swing")
		Expect(calls, "Resized", Each({ "Swing" }, failing), label .. ": resizing the swing bars reaches them only while they run")
		Reset(calls)
		K.Callbacks.Fire("DockChanged", "meters.damage")
		Expect(calls, "DamageDockChanged", Each({ "Threat" }, failing), label .. ": the threat card follows the damage meter's dock only while it runs")
		assert(#env._errors == 1, label .. ": the running parts take changes without errors: " .. Errors(env))

		Reset(calls)
		Clear(probe.order)
		M.Disable(env, K)
		local stops = {}
		for i = #NAMES, 1, -1 do
			if NAMES[i] ~= failing then
				stops[#stops + 1] = NAMES[i] .. ".Stop"
			end
		end
		assert(table.concat(probe.order, " ") == table.concat(stops, " "),
			label .. ": switching Meters off stops only the parts that started, in reverse: " .. table.concat(probe.order, " "))
		assert(not K.Modules.IsRunning("Meters") and #env._errors == 1, label .. ": Meters switches off cleanly: " .. Errors(env))

		Reset(calls)
		M.Enable(env, K)
		Contained(2)
		M.Disable(env, K)

		probe.run.fail = nil
		Reset(calls)
		M.Enable(env, K)
		assert(K.Modules.IsRunning("Meters") and #env._errors == 2, label .. ": with the failure gone, Meters starts cleanly: " .. Errors(env))
		Expect(calls, "Stop", {}, label .. ": nothing is stopped on a clean start")
		local view = View(ns)
		for _, name in ipairs(NAMES) do
			assert(view[name] == healthy[name], label .. ": " .. name .. " shows again: " .. view[name])
		end
		Movers(K, nil, label .. ", on again")
		Reset(calls)
		K.Callbacks.Fire("ThemeChanged")
		Expect(calls, "Apply", Each(NAMES), label .. ": every part takes changes again")
		M.Disable(env, K)
		assert(#env._errors == 2, label .. ": the clean run raises nothing: " .. Errors(env))
	end
end

do
	local env, K, ns, probe = Meters()
	M.Enable(env, K)
	local stop = ns.Threat.Stop
	ns.Threat.Stop = function()
		error("injected meters stop failure")
	end
	M.Disable(env, K)
	ns.Threat.Stop = stop
	assert(#env._errors == 1 and Errors(env):find("injected meters stop failure", 1, true), "the stop error is reported: " .. Errors(env))
	M.Enable(env, K)
	Reset(probe.calls)
	env.FireEvent("PLAYER_ENTERING_WORLD")
	env.RunTimers()
	Expect(probe.calls, "OnEvent", Each(NAMES), "on again after a stop that threw")
	assert(#env._errors == 1, "and nothing else throws: " .. Errors(env))
end

do
	local env, K, ns = M.New({ game = function(e) e._group = { raid = false, size = 2 } end })
	M.Enable(env, K)
	env.RunTimers()
	assert(ns.Threat.paired, "the threat card pairs beside the damage meter")
	M.Disable(env, K)
	local fit = ns.Damage.list.Fit
	ns.Damage.list.Fit = function()
		error("injected damage fit failure")
	end
	M.Enable(env, K)
	env.RunTimers()
	ns.Damage.list.Fit = fit
	assert(#env._errors == 1, "a damage meter that fails on its next start raises one error: " .. Errors(env))
	assert(not ns.Damage.holder:IsShown() and ns.Threat.list.panel:IsShown() and not ns.Threat.paired,
		"and the threat card it paired with starts alone")
end

print("meters part failure ok")
