-- test-groupframes-lifecycle.lua: Group Frames' enable, disable, apply, gamepad switch and roster changes reach every part in one fixed order:
-- the automatic layout reads the roster first, Medallions subscribes before the frames listen, the readouts follow each apply and
-- switch, and one roster flush feeds the readouts, the role-filtered slots, the automatic layout, the tank list and, last, once the
-- headers have given the frames their units, the missing buff reminders in that order. A combat roster change, a disable and a re-enable under
-- the gamepad interface keep that order and leave nothing listening once off. The traces were captured on staging before Frames.lua
-- called these parts itself (PIN_CAPTURE=1 prints them).
local G = dofile("Tools/regression/group_env.lua")

local MKB, GAMEPAD = 0, 1
local CAPTURE = os.getenv("PIN_CAPTURE") == "1"

local env, K, ns = G.New({
	setup = function(e)
		e._gamepad = false
		e.InputUtil = {
			IsGamepadUIEnabled = function()
				return e._gamepad
			end,
		}
	end,
})

local function handler(event, file)
	for _, entry in ipairs(ns.Frames.events) do
		if entry.event == event and debug.getinfo(entry.fn, "S").source:find(file, 1, true) then
			return entry.fn
		end
	end
	error("no " .. event .. " handler from " .. file)
end

local function upvalue(fn, wanted)
	local i, name, value = 1, debug.getupvalue(fn, 1)
	while name do
		if name == wanted then
			return value
		end
		i = i + 1
		name, value = debug.getupvalue(fn, i)
	end
	error("no upvalue " .. wanted)
end

local names = {
	[ns.Frames.Enable] = "frames.enable",
	[ns.Frames.Disable] = "frames.disable",
	[ns.Frames.Apply] = "frames.apply",
	[ns.Frames.OnTransition] = "frames.transition",
	[ns.Readouts.Refresh] = "readouts",
	[ns.AutoLayout.Check] = "auto.check",
	[upvalue(upvalue(ns.AutoLayout.Check, "Settle"), "Read")] = "auto.read",
	[handler("PLAYER_ROLES_ASSIGNED", "Slots.lua")] = "slots.roles",
	[handler("PLAYER_ROLES_ASSIGNED", "Extras.lua")] = "extras.roster",
	[handler("PLAYER_REGEN_ENABLED", "Reminders.lua")] = "reminders",
	[ns.Settings.Refresh] = "settings",
	[ns.Auras.Start] = "auras.start",
	[ns.Auras.Stop] = "auras.stop",
	[ns.Headers.Build] = "headers.build",
	[ns.Headers.Show] = "headers.show",
	[ns.Headers.Stop] = "headers.stop",
	[ns.Headers.ApplyParty] = "headers.party",
	[ns.Headers.Resort] = "headers.resort",
	[ns.Blizzard.Apply] = "blizzard",
	[ns.Unit.FlushRoster] = "unit.flush",
	[ns.Unit.RosterChanged] = "unit.roster",
	[ns.Unit.ListenAll] = "unit.listen",
	[ns.Unit.RefreshAll] = "unit.refresh",
}
local trace = {}

-- Group Frames reaches these functions through its tables, its file locals (upvalues shared by every closure of a file) and
-- Frames.events. Each reference becomes a recorder before the module starts, so every call lands in the trace however it is made.
local recorders = {}
for fn, name in pairs(names) do
	recorders[fn] = function(...)
		trace[#trace + 1] = name
		return fn(...)
	end
end
local seen = { [K] = true, [env] = true }
for _, recorder in pairs(recorders) do
	seen[recorder] = true
end
local function ours(fn)
	return debug.getinfo(fn, "S").source:find("KstyleUI_GroupFrames", 1, true) ~= nil
end
local function swap(value)
	if seen[value] then
		return
	end
	seen[value] = true
	if type(value) == "table" then
		for key, item in pairs(value) do
			if recorders[item] then
				value[key] = recorders[item]
			end
			if type(item) == "table" or type(item) == "function" then
				swap(item)
			end
		end
	elseif type(value) == "function" and ours(value) then
		local i, name, item = 1, debug.getupvalue(value, 1)
		while name do
			if recorders[item] then
				debug.setupvalue(value, i, recorders[item])
			end
			if type(item) == "table" or type(item) == "function" then
				swap(item)
			end
			i = i + 1
			name, item = debug.getupvalue(value, i)
		end
	end
end
swap(ns)

local callbacks = K.Callbacks
for sign, key in pairs({ ["+"] = "Register", ["-"] = "Unregister" }) do
	local original = callbacks[key]
	callbacks[key] = function(event, owner, ...)
		if type(owner) == "string" and owner:find("^GroupFrames") and not (sign == "-" and owner == "GroupFrames") then
			trace[#trace + 1] = sign .. event .. "@" .. owner
		end
		return original(event, owner, ...)
	end
end

local function record(fn)
	trace = {}
	fn()
	return table.concat(trace, " ")
end

local function switch(gamepad)
	env._gamepad = gamepad
	env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", gamepad and GAMEPAD or MKB, gamepad and MKB or GAMEPAD)
	env.RunTimers()
end

local function members(n)
	return G.Members(n, function(i, m)
		m.role = i == 2 and "HEALER" or (i == 1 and "TANK" or "DAMAGER")
	end)
end

local function write(key, value)
	K.Options.Write("GroupFrames", key, value)
end

write("mana.mode", "BOTH")
write("label.enabled", true)
write("tanks.enabled", true)
write("tanks.excludeSelf", true)
write("groups.hideEmpty", true)
G.SetRoster(env, "party", members(3))
env.RunTimers()

local steps = {
	{ "enable", function()
		K.Modules.Enable("GroupFrames")
		env.RunTimers()
	end },
	{ "raid roster", function()
		G.SetRoster(env, "raid", members(6))
		env.RunTimers()
	end },
	{ "own setting", function()
		write("mana.mode", "RAID")
	end },
	{ "layout setting", function()
		write("auto.customLeast", 5)
	end },
	{ "readability preset", function()
		K.Callbacks.Fire("SettingChanged", "Readability", "preset")
	end },
	{ "profile", function()
		K.Callbacks.Fire("ProfileChanged")
	end },
	{ "hud style", function()
		K.Callbacks.Fire("HudStyleChanged")
	end },
	{ "theme", function()
		K.Callbacks.Fire("ThemeChanged")
	end },
	{ "scale", function()
		K.Callbacks.Fire("ScaleChanged")
	end },
	{ "layout", function()
		K.Callbacks.Fire("LayoutChanged", "groupframes.party")
	end },
	{ "roles", function()
		env.FireEvent("PLAYER_ROLES_ASSIGNED")
		env.RunTimers()
	end },
	{ "gamepad on", function()
		switch(true)
	end },
	{ "gamepad off", function()
		switch(false)
	end },
	{ "combat roster", function()
		env.SetCombat(true)
		G.SetRoster(env, "raid", members(4))
		env.RunTimers()
	end },
	{ "disable in combat", function()
		K.Modules.Disable("GroupFrames")
		env.RunTimers()
	end },
	{ "combat ends", function()
		env.SetCombat(false)
		env.RunTimers()
	end },
	{ "gamepad while off", function()
		switch(true)
	end },
	{ "enable under gamepad", function()
		K.Modules.Enable("GroupFrames")
		env.RunTimers()
	end },
	{ "combat roster under gamepad", function()
		env.SetCombat(true)
		G.SetRoster(env, "raid", members(7))
		env.RunTimers()
		env.SetCombat(false)
		env.RunTimers()
	end },
	{ "keyboard again", function()
		switch(false)
	end },
	{ "disable", function()
		K.Modules.Disable("GroupFrames")
		env.RunTimers()
	end },
	{ "off", function()
		write("auto.customLeast", 0)
		K.Callbacks.Fire("ProfileChanged")
		K.Callbacks.Fire("HudStyleChanged")
		K.Callbacks.Fire("ThemeChanged")
		G.SetRoster(env, "raid", members(5))
		env.RunTimers()
	end },
}

local expected = {
	["enable"] = "frames.enable auto.read +HudStyleChanged@GroupFrames.Medallions +ThemeChanged@GroupFrames.Medallions auras.start +ThemeChanged@GroupFrames:auraInputs +ScaleChanged@GroupFrames:auraInputs settings blizzard headers.build unit.listen headers.show settings headers.party unit.refresh +SettingChanged@GroupFrames +ProfileChanged@GroupFrames +ThemeChanged@GroupFrames +ScaleChanged@GroupFrames +LayoutChanged@GroupFrames readouts +SettingChanged@GroupFrames.AutoLayout +ProfileChanged@GroupFrames.AutoLayout auto.check auto.read",
	["raid roster"] = "unit.roster headers.resort unit.flush readouts slots.roles auto.check auto.read frames.apply settings headers.party unit.refresh readouts extras.roster reminders",
	["own setting"] = "settings frames.apply settings headers.party unit.refresh readouts",
	["layout setting"] = "settings frames.apply settings headers.party unit.refresh readouts auto.check auto.read",
	["readability preset"] = "frames.apply settings headers.party unit.refresh readouts",
	["profile"] = "frames.apply settings headers.party unit.refresh readouts frames.apply settings headers.party unit.refresh readouts settings blizzard frames.apply settings headers.party unit.refresh readouts auto.check auto.read",
	["hud style"] = "settings unit.refresh frames.apply settings headers.party unit.refresh readouts frames.apply settings headers.party unit.refresh readouts frames.apply settings headers.party unit.refresh readouts",
	["theme"] = "settings unit.refresh",
	["scale"] = "frames.apply settings headers.party unit.refresh readouts",
	["layout"] = "frames.apply settings headers.party unit.refresh readouts",
	["roles"] = "headers.resort reminders readouts slots.roles auto.check auto.read extras.roster",
	["gamepad on"] = "frames.transition blizzard headers.build headers.stop unit.listen readouts",
	["gamepad off"] = "frames.transition blizzard headers.build unit.listen headers.show settings headers.party unit.refresh readouts",
	["combat roster"] = "reminders unit.roster headers.resort unit.flush readouts slots.roles auto.check extras.roster reminders",
	["disable in combat"] = "",
	["combat ends"] = "reminders auto.read frames.apply settings headers.party unit.refresh readouts extras.roster frames.disable -SettingChanged@GroupFrames.AutoLayout -ProfileChanged@GroupFrames.AutoLayout -HudStyleChanged@GroupFrames.Medallions -ThemeChanged@GroupFrames.Medallions blizzard headers.stop unit.listen auras.stop -ThemeChanged@GroupFrames:auraInputs -ScaleChanged@GroupFrames:auraInputs readouts",
	["gamepad while off"] = "",
	["enable under gamepad"] = "frames.enable auto.read +HudStyleChanged@GroupFrames.Medallions +ThemeChanged@GroupFrames.Medallions auras.start +ThemeChanged@GroupFrames:auraInputs +ScaleChanged@GroupFrames:auraInputs settings blizzard headers.build headers.stop unit.listen +SettingChanged@GroupFrames +ProfileChanged@GroupFrames +ThemeChanged@GroupFrames +ScaleChanged@GroupFrames +LayoutChanged@GroupFrames readouts +SettingChanged@GroupFrames.AutoLayout +ProfileChanged@GroupFrames.AutoLayout auto.check auto.read",
	["combat roster under gamepad"] = "reminders unit.roster headers.resort unit.flush readouts slots.roles auto.check extras.roster reminders reminders auto.read frames.apply readouts",
	["keyboard again"] = "frames.transition blizzard headers.build unit.listen headers.show settings headers.party unit.refresh readouts",
	["disable"] = "frames.disable -SettingChanged@GroupFrames.AutoLayout -ProfileChanged@GroupFrames.AutoLayout -HudStyleChanged@GroupFrames.Medallions -ThemeChanged@GroupFrames.Medallions blizzard headers.stop unit.listen auras.stop -ThemeChanged@GroupFrames:auraInputs -ScaleChanged@GroupFrames:auraInputs readouts",
	["off"] = "",
}

local failures = {}
for i, step in ipairs(steps) do
	local got = record(step[2])
	if CAPTURE then
		print(string.format("\t[%q] = %q,", step[1], got))
	elseif got ~= expected[step[1]] then
		failures[#failures + 1] = string.format("step %d %s:\n  want %s\n  got  %s", i, step[1], tostring(expected[step[1]]), got)
	end
end
assert(#failures == 0, table.concat(failures, "\n"))
assert(not ns.Frames.running, "the module is off at the end")
assert(#env._errors == 0, table.concat(env._errors, "\n"))
print("groupframes lifecycle ok")
