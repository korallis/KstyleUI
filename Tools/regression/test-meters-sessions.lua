-- test-meters-sessions.lua: each damage window reads the fight its switch names: rows rank by the meter's amount, a row's breakdown on hover and the spell list a click opens read that source from the shown fight, and a fight change with either open reads the new fight; the main and the second window keep their own fights.
local M = dofile("Tools/regression/meters_env.lua")

local function Session(sources, maxAmount, total)
	return { combatSources = sources, maxAmount = maxAmount, totalAmount = total, durationSeconds = 30 }
end

local function Source(name, class, total, perSecond, guid, isLocalPlayer)
	return {
		name = name, classFilename = class, totalAmount = total, amountPerSecond = perSecond, sourceGUID = guid,
		sourceDisplayType = 1, isLocalPlayer = isLocalPlayer == true, deathRecapID = 0, deathTimeSeconds = 0,
	}
end

local function Spell(id, total, perSecond)
	return {
		spellID = id, totalAmount = total, amountPerSecond = perSecond, creatureName = "", overkillAmount = 0,
		isAvoidable = false, isDeadly = false,
		combatSpellDetails = { unitName = "", unitClassFilename = "", classification = "", isPet = false, isMob = false, amount = 0, specIconID = 0 },
	}
end

local env, K, ns = M.New({
	game = function(e)
		e._group = { raid = false, size = 3 }
		e._spells[100] = { name = "Mortal Strike", icon = "Interface\\Icons\\ability_warrior_savageblow" }
		e._spells[200] = { name = "Bite", icon = "Interface\\Icons\\ability_druid_ferociousbite" }
		e._spells[300] = { name = "Arcane Shot", icon = "Interface\\Icons\\ability_impalingbolt" }
	end,
})
-- The current fight lists its sources out of order, so the rows show the meter's ranking, not the game's.
env._session = Session({
	Source("Tester", "HUNTER", 2000, 40, "Player-2"), Source("Kragar", "WARRIOR", 3000, 25, "Player-1", true), Source("Valerin", "MAGE", 2500, 50, "Player-3"),
}, 3000, 7500)
env._available = { { sessionID = 3, name = "" }, { sessionID = 4, name = "Hogger", durationSeconds = 55 }, { sessionID = 5, name = "" } }
env._sessions[4] = Session({ Source("Kragar", "WARRIOR", 900, 9, "Player-1", true), Source("Tester", "HUNTER", 1200, 12, "Player-2") }, 1200, 2100)
env._sources["Player-1"] = { combatSpells = { Spell(100, 1800, 18), Spell(200, 1200, 12), Spell(300, 400, 4), Spell(200, 100, 1) }, maxAmount = 1800, totalAmount = 3000 }
env._sources["Player-2"] = { combatSpells = { Spell(300, 2000, 40) }, maxAmount = 2000, totalAmount = 2000 }
M.Enable(env, K)
M.Write(env, K, "threat.shown", false)
M.Write(env, K, "damage2.shown", true)
M.Write(env, K, "damage2.meter", "Dps")
env.FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", M.METER.DamageDone, 5)
env.RunTimers()
local main, second = ns.Damage.list, ns.Damage2.list
for _, list in ipairs({ main, second }) do
	list.holder:SetSize(318, 250)
end
env.FireEvent("DAMAGE_METER_CURRENT_SESSION_UPDATED")
env.RunTimers()

local function Text(fontString)
	local args = M.Last(fontString, "SetText")
	return tostring(args and args[1])
end

local function Escaped(text)
	return (text:gsub("[\128-\255]", function(byte) return "\\" .. byte:byte() end))
end

-- Snapshot(list) -> the card's title, the fight the card read last, its shown rows (name, amount, share) and, while
-- open, its breakdown's lines and note.
local function Snapshot(list)
	local lines = { "title " .. Escaped(Text(list.title)) .. " count " .. tostring(list.count) }
	for i = 1, list.count or 0 do
		local row = list.rows[i]
		lines[#lines + 1] = string.format("row %d %s|%s|%s%s", i, Escaped(Text(row.name)), Text(row.value), Text(row.percent), row.frame:IsShown() and "" or " hidden")
	end
	local split = list.split
	if split and split.frame:IsShown() then
		for i = 1, split.used do
			local line = split.lines[i]
			lines[#lines + 1] = string.format("split %d %s|%s|%s", i, Escaped(Text(line.name)), Text(line.value), Text(line.percent))
		end
		if split.noted then
			lines[#lines + 1] = "note " .. Text(split.note)
		end
	end
	return table.concat(lines, "\n")
end

-- Every Damage Meter read, in order: which call, the fight it names and the source it asks for.
local reads = {}
local meter = env.C_DamageMeter
for _, name in ipairs({ "GetCombatSessionFromType", "GetCombatSessionFromID", "GetCombatSessionSourceFromType", "GetCombatSessionSourceFromID", "GetAvailableCombatSessions" }) do
	local call = meter[name]
	meter[name] = function(...)
		local session, meterType, guid = ...
		reads[#reads + 1] = name:gsub("GetCombatSession", ""):gsub("GetAvailableCombatSessions", "Available") .. "(" .. tostring(session) .. "," .. tostring(meterType) .. "," .. tostring(guid) .. ")"
		return call(...)
	end
end

local function Read()
	return "reads " .. (#reads > 0 and table.concat(reads, " ") or "none")
end

local function Clear()
	for i = #reads, 1, -1 do
		reads[i] = nil
	end
end

local steps = {}
local function Record(what)
	steps[#steps + 1] = "== " .. what .. "\n" .. Read() .. "\n-- main\n" .. Snapshot(main) .. "\n-- second\n" .. Snapshot(second)
	Clear()
end

local function Enter(list, i)
	local row = list.rows[i].frame
	row._scripts.OnEnter(row)
	env.RunTimers()
end

local function Leave(list, i)
	local row = list.rows[i].frame
	row._scripts.OnLeave(row)
	env.RunTimers()
end

local function Click(list, i)
	local row = list.rows[i].frame
	row._scripts.OnMouseUp(row, "LeftButton")
	env.RunTimers()
end

local function Fight(key, session)
	M.Write(env, K, key, session)
	env.RunTimers()
end

Clear()
Record("at rest")
Enter(main, 1)
Record("main: a row's breakdown")
Fight("damage.session", "Previous")
Record("main: the previous fight with the breakdown open")
Leave(main, 1)
Click(main, 1)
Record("main: a click opens the spells")
Fight("damage.session", "Overall")
Record("main: overall with the spells open")
Click(main, 1)
Fight("damage.session", "Current")
Enter(second, 2)
Record("second: a row's breakdown")
Fight("damage2.session", "Previous")
Record("second: the previous fight with the breakdown open")
Leave(second, 2)
Click(second, 2)
Record("second: a click opens the spells")
Fight("damage2.session", "Current")
Record("second: back to the current fight with the spells open")

-- What staging drew and read before the fight reads moved out of Damage.lua.
local WANT = [==[
== at rest
reads none
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 KRAGAR|3K|40%
row 2 VALERIN|2.5K|33%
row 3 TESTER|2K|27%
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 VALERIN|50|33%
row 2 TESTER|40|27%
row 3 KRAGAR|25|40%
== main: a row's breakdown
reads SourceFromType(1,0,Player-1)
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 KRAGAR|3K|40%
row 2 VALERIN|2.5K|33% hidden
row 3 TESTER|2K|27% hidden
split 1 MORTAL STRIKE|1.8K|60%
split 2 BITE|1.2K|40%
split 3 ARCANE SHOT|400|13%
note Click for all 4 spells
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 VALERIN|50|33%
row 2 TESTER|40|27%
row 3 KRAGAR|25|40%
== main: the previous fight with the breakdown open
reads Available(nil,nil,nil) SourceFromID(4,0,Player-1) Available(nil,nil,nil) FromID(4,0,nil) Available(nil,nil,nil) SourceFromID(4,0,Player-2) FromType(1,1,nil)
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 2
row 1 TESTER|1.2K|57%
row 2 KRAGAR|900|43% hidden
split 1 ARCANE SHOT|2K|100%
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 VALERIN|50|33%
row 2 TESTER|40|27%
row 3 KRAGAR|25|40%
== main: a click opens the spells
reads Available(nil,nil,nil) SourceFromID(4,0,Player-2) FromID(4,0,nil)
-- main
title TESTER count 1
row 1 ARCANE SHOT|2K|100%
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 VALERIN|50|33%
row 2 TESTER|40|27%
row 3 KRAGAR|25|40%
== main: overall with the spells open
reads SourceFromType(0,0,Player-2) FromType(0,0,nil) FromType(1,1,nil)
-- main
title TESTER count 1
row 1 ARCANE SHOT|2K|100%
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 VALERIN|50|33%
row 2 TESTER|40|27%
row 3 KRAGAR|25|40%
== second: a row's breakdown
reads FromType(0,0,nil) FromType(1,0,nil) FromType(1,1,nil) SourceFromType(1,1,Player-2)
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 KRAGAR|3K|40%
row 2 VALERIN|2.5K|33%
row 3 TESTER|2K|27%
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 VALERIN|50|33%
row 2 TESTER|40|27%
row 3 KRAGAR|25|40% hidden
split 1 ARCANE SHOT|40|100%
== second: the previous fight with the breakdown open
reads FromType(1,0,nil) Available(nil,nil,nil) SourceFromID(4,1,Player-2) Available(nil,nil,nil) FromID(4,1,nil) Available(nil,nil,nil) SourceFromID(4,1,Player-1)
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 KRAGAR|3K|40%
row 2 VALERIN|2.5K|33%
row 3 TESTER|2K|27%
-- second
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 2
row 1 TESTER|12|57%
row 2 KRAGAR|9|43%
split 1 MORTAL STRIKE|18|60%
split 2 BITE|12|40%
split 3 ARCANE SHOT|4|13%
note Click for all 4 spells
== second: a click opens the spells
reads Available(nil,nil,nil) SourceFromID(4,1,Player-1) FromID(4,1,nil)
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 KRAGAR|3K|40%
row 2 VALERIN|2.5K|33%
row 3 TESTER|2K|27%
-- second
title DAMAGE count 4
row 1 MORTAL STRIKE|18|60%
row 2 BITE|12|40%
row 3 ARCANE SHOT|4|13%
row 4 BITE|1|3%
== second: back to the current fight with the spells open
reads FromType(1,0,nil) SourceFromType(1,1,Player-1) FromType(1,1,nil)
-- main
title |cffe6ecf3DAMAGE|r  |cffa9b6c2HEALING|r count 3
row 1 KRAGAR|3K|40%
row 2 VALERIN|2.5K|33%
row 3 TESTER|2K|27%
-- second
title DAMAGE count 4
row 1 MORTAL STRIKE|18|60%
row 2 BITE|12|40%
row 3 ARCANE SHOT|4|13%
row 4 BITE|1|3%]==]
local got = table.concat(steps, "\n")
if got ~= WANT then
	error("the windows read another fight:\n--- want\n" .. WANT .. "\n--- got\n" .. got)
end
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("meters sessions ok")
