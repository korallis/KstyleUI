-- test-groupframes-reminder-who-migration.lua: a player updating from saved version 54 with Thorns only on tanks on gets Thorns on Tanks, and the old switch is gone; with it off, or never saved, Thorns stays on everyone; every other saved missing buff setting and every profile without the switch is unchanged; and the druid sees Thorns where the save says.
local H = dofile("Tools/regression/groupframes_r3a.lua")
local G, MODULE = H.G, H.MODULE
local DeepCopy, DeepEqual = G.CoreEnv.DeepCopy, G.CoreEnv.DeepEqual

local THORNS = 467

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local function Describe(t)
	if type(t) ~= "table" then return tostring(t) end
	local keys, parts = {}, {}
	for key in pairs(t) do keys[#keys + 1] = tostring(key) end
	table.sort(keys)
	for i, key in ipairs(keys) do parts[i] = key .. "=" .. tostring(t[key]) end
	return "{ " .. table.concat(parts, ", ") .. " }"
end

local function Member(name, class, role, rage)
	return { name = name, class = class, role = role, rage = rage, health = 100, maxHealth = 100 }
end

-- Others: profiles besides the active one, each kept as saved but for the old switch.
local OTHERS = {
	Off = { GroupFrames = { enabled = true, reminders = { place = "TOP", thornsTank = false, wild = false } } },
	Never = { GroupFrames = { enabled = true, reminders = { place = "TOP", size = 20, thorns = false, glow = true } } },
	Bare = { GroupFrames = { enabled = true } },
	Elsewhere = { Chat = { fontSize = 12 } },
}
local MIGRATED = {
	Off = { GroupFrames = { enabled = true, reminders = { place = "TOP", wild = false } } },
	Never = OTHERS.Never,
	Bare = OTHERS.Bare,
	Elsewhere = OTHERS.Elsewhere,
}

-- Load(reminders) -> env, K, ns: saved version 54 data whose active profile has Group Frames on with these missing buff settings,
-- loaded by a druid who knows Thorns, with a tank and a healer in the party.
local function Load(reminders)
	local profiles = DeepCopy(OTHERS)
	profiles.Default = { GroupFrames = { enabled = true, reminders = DeepCopy(reminders) } }
	local saved = { version = 54, profiles = profiles, characters = {}, layouts = {}, account = { setupSeen = true } }
	local env, K, ns = G.New({ saved = saved, setup = function(e)
		H.setup(e)
		e._known = { [THORNS] = true }
	end })
	env.SetQuiet(true)
	G.SetRoster(env, "party", { Member("Thaldren", "WARRIOR", "TANK", true), Member("Mirelle", "PRIEST", "HEALER") }, Member("Emma", "DRUID", "DAMAGER"))
	K.Modules.Enable(MODULE)
	env.RunTimers()
	H.noErrors(env, K)
	eq(env.KstyleUIDB.version, K.Store.DB_VERSION, "the saved data reaches the current version")
	return env, K, ns
end

local function Showing(env, ns)
	local names = {}
	ns.Unit.ForEach(function(f)
		if f.unit and f:IsVisible() and H.shown(f) then
			eq(H.icon(f), 100000 + THORNS, "the missing buff")
			names[#names + 1] = env.UnitName(f.unit)
		end
	end)
	table.sort(names)
	return table.concat(names, " ")
end

-- The active profile is filled with the defaults on load, so it is judged by the values it saved; the others are judged whole.
local CASES = {
	{ "Thorns only on tanks on", { place = "TOPRIGHT", thornsTank = true, glow = true, wild = false }, "TANK", "Thaldren" },
	{ "Thorns only on tanks off", { place = "TOPRIGHT", thornsTank = false, size = 18 }, "EVERYONE", "Emma Mirelle Thaldren" },
	{ "Thorns only on tanks never saved", { place = "TOPRIGHT", x = 3 }, "EVERYONE", "Emma Mirelle Thaldren" },
}

local checked = 0
for _, case in ipairs(CASES) do
	local label, reminders, choice, showing = case[1], case[2], case[3], case[4]
	local env, _, ns = Load(reminders)
	local db = env.KstyleUIDB
	local got = db.profiles.Default.GroupFrames.reminders
	for key, value in pairs(reminders) do
		if key ~= "thornsTank" then eq(got[key], value, label .. ": the saved " .. key .. " in " .. Describe(got)) end
	end
	eq(got.thornsTank, nil, label .. ": the old switch is gone")
	if reminders.thornsTank then eq(got.thornsWho, "TANK", label .. ": the saved choice") end
	eq(ns.Settings.Get("reminders.thornsWho"), choice, label .. ": Thorns' choice")
	eq(Showing(env, ns), showing, label .. ": Thorns shows on")
	for name, profile in pairs(MIGRATED) do
		assert(DeepEqual(db.profiles[name], profile), label .. ": the " .. name .. " profile is unchanged but for the old switch")
	end
	checked = checked + 1
	collectgarbage()
end
eq(checked, #CASES, "positive control: every case loaded")

print("ok groupframes reminder who migration: Thorns only on tanks becomes Thorns on Tanks, off or never saved stays Everyone, nothing else changes")
