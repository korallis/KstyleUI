-- test-groupframes-reminder-ranks.lua: missing buffs count every rank Forever trains (DC-20261209-1): a player who knows any one rank of a buff, the top ranks alone included, sees it on each member who lacks it, on Birg's thin-line party rows and on the Frames style; a secret answer for any rank hides it, nothing secret is compared, aura reads open only on a plain false from ShouldAurasBeSecret (a missing predicate or a nil answer keeps them shut) and stop from a restriction until a restriction-change event finds them readable, a secret UNIT_AURA payload is never indexed, the restriction watcher follows the setting at once even in combat, each rank's secrecy is asked once a frame, and with Missing buffs off nothing asks the spellbook or the auras or listens for the restriction.
local H = dofile("Tools/regression/groupframes_r3a.lua")
local G, MODULE = H.G, H.MODULE
local write, frame, shown, icon, noErrors = H.write, H.frame, H.shown, H.icon, H.noErrors

local function Read(path)
	local file = assert(io.open(path, "rb"))
	local text = file:read("*a")
	file:close()
	return text
end

-- Every rank of each class spell in Forever's spell export (Tools/data/abilities.json, the client's tables at 1.60.1.70840),
-- keyed by class and name, lowest rank first, and the name the client gives each id.
local RANKS, NAMES = {}, {}
local EXPORT = '"id": (%d+),%s*"name": "([^"]*)",%s*"subtext": "([^"]*)",%s*"category": "[^"]*",%s*"owner": "(%u+)"'
for id, name, subtext, owner in Read("Tools/data/abilities.json"):gmatch(EXPORT) do
	id = tonumber(id)
	NAMES[id] = name
	local key = owner .. ":" .. name
	RANKS[key] = RANKS[key] or {}
	table.insert(RANKS[key], { id = id, rank = tonumber(subtext:match("^Rank (%d+)$")) or 1 })
end
for _, list in pairs(RANKS) do
	table.sort(list, function(a, b) return a.rank < b.rank end)
end

local FAMILIES = {
	{ key = "wild", class = "DRUID", spells = { "Mark of the Wild", "Gift of the Wild" } },
	{ key = "thorns", class = "DRUID", spells = { "Thorns" } },
	{ key = "fortitude", class = "PRIEST", spells = { "Power Word: Fortitude", "Prayer of Fortitude" } },
	{ key = "spirit", class = "PRIEST", spells = { "Divine Spirit", "Prayer of Spirit" }, mana = true },
	{ key = "intellect", class = "MAGE", spells = { "Arcane Intellect", "Arcane Brilliance" }, mana = true },
	{ key = "MIGHT", class = "PALADIN", spells = { "Blessing of Might", "Greater Blessing of Might" }, blessing = true },
	{ key = "WISDOM", class = "PALADIN", spells = { "Blessing of Wisdom", "Greater Blessing of Wisdom" }, blessing = true },
	{ key = "KINGS", class = "PALADIN", spells = { "Blessing of Kings", "Greater Blessing of Kings" }, blessing = true },
}

local function Ranks(family, name)
	return assert(RANKS[family.class .. ":" .. name], "the spell export lists " .. family.class .. "'s " .. name)
end

assert(#Ranks(FAMILIES[1], "Mark of the Wild") == 7 and #Ranks(FAMILIES[2], "Thorns") == 6, "the export holds Mark of the Wild's seven ranks and Thorns' six")

-- Known(families, which) -> the spellbook as a set: "top" holds each spell's highest rank alone, "every" every rank.
local function Known(families, which)
	local out = {}
	for _, family in ipairs(families) do
		for _, name in ipairs(family.spells) do
			local ranks = Ranks(family, name)
			for i, each in ipairs(ranks) do
				if which == "every" or i == #ranks then out[each.id] = true end
			end
		end
	end
	return out
end

local DRUID = { FAMILIES[1], FAMILIES[2] }
local TOP_MARK = Ranks(FAMILIES[1], "Mark of the Wild")[7].id

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- Spell(f) -> the name of the spell whose icon the frame's missing buff shows, or nil while it is hidden.
local function Spell(f)
	return shown(f) and NAMES[icon(f) - 100000] or nil
end

local STATE, COMBAT, ENCOUNTER = H.RESTRICTION, H.COMBAT, H.ENCOUNTER
local RESTRICTION = "ADDON_RESTRICTION_STATE_CHANGED"

local function setup(env)
	H.setup(env)
	env._known = {}
	local names = env.C_Spell.GetSpellName
	env.C_Spell.GetSpellName = function(id) return NAMES[id] or names(id) end
	env.Enum.AddOnRestrictionState = STATE
	env.InputUtil = { IsGamepadUIEnabled = function() return env._gamepad == true end }
end

local Count = H.Count

-- Asked(env) -> a count of the calls the reminders make into the spellbook and the auras.
local function Asked(env)
	return Count({ { env.C_SpellBook, "IsSpellKnown" }, { env.C_Secrets, "ShouldSpellAuraBeSecret" }, { env.C_UnitAuras, "GetAuraDataBySpellName" } })
end

-- Reads(env) -> a count of the aura reads: each aura's secrecy and each aura looked up by name.
local function Reads(env)
	return Count({ { env.C_Secrets, "ShouldSpellAuraBeSecret" }, { env.C_UnitAuras, "GetAuraDataBySpellName" } })
end

local UNITS = { "party1", "party2", "party3", "player" }

local function Buff(env, units, names)
	for _, unit in ipairs(units) do
		env._buffs[unit] = {}
		for _, name in ipairs(names) do env._buffs[unit][name] = true end
		env.FireEvent("UNIT_AURA", unit)
	end
end

local env, K, ns = G.New({ setup = setup })
local Listening = H.Restricted(K)
G.SetRoster(env, "party", {
	{ name = "Thaldren", class = "WARRIOR", role = "TANK", rage = true, health = 50, maxHealth = 100 },
	{ name = "Sylaen", class = "PRIEST", role = "HEALER", health = 80, maxHealth = 100 },
	{ name = "Kragar", class = "SHAMAN", role = "DAMAGER", health = 90, maxHealth = 100 },
}, { name = "Emma", class = "DRUID" })
K.Modules.Enable(MODULE)
env.RunTimers()
local tank, healer, dps, me = frame(ns, "party1"), frame(ns, "party2"), frame(ns, "party3"), frame(ns, "player")

-- Off: Birg's rows and a druid's spellbook, and nothing asks the spellbook or the auras whatever the game sends.
local asked = Asked(env)
env._known = Known(DRUID, "top")
write(env, K, "party.line", true)
assert(tank.parts.line, "Birg's thin-line party rows")
for _, event in ipairs({ "SPELLS_CHANGED", "PLAYER_ROLES_ASSIGNED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do env.FireEvent(event) end
env.FireEvent("UNIT_AURA", "party1")
env.RunTimers()
eq(asked.n, 0, "calls into the spellbook and the auras while Missing buffs is off")
eq(Listening(), false, "a Group Frames listener for the restriction event while Missing buffs is off")

-- Emma's case: a druid who knows only the top ranks, Missing buffs at Top right, on Birg's rows.
write(env, K, "reminders.place", "TOPRIGHT")
assert(asked.n > 0, "switched on, the reminders ask the spellbook, so the count above can see a call")
eq(Listening(), true, "switched on, the reminders listen for the restriction event")
for _, f in ipairs({ tank, healer, dps, me }) do
	eq(Spell(f), "Mark of the Wild", f.unit .. ": a druid who knows only the top ranks sees Mark of the Wild on a member who lacks it"
		.. " (KstyleUI_GroupFrames/Reminders.lua must count every rank in BUFFS, as Forever may answer only for the highest)")
end
Buff(env, UNITS, { "Mark of the Wild" })
for _, f in ipairs({ tank, healer, dps, me }) do
	eq(Spell(f), "Thorns", f.unit .. ": with Mark of the Wild on, Thorns")
end
Buff(env, { "party2" }, { "Gift of the Wild", "Thorns" })
eq(Spell(healer), nil, "Gift of the Wild counts, and a member with both buffs shows nothing")
write(env, K, "reminders.thornsTank", true)
eq(Spell(tank), "Thorns", "Thorns only on tanks: on the tank")
eq(Spell(dps), nil, "and nowhere else")
eq(Spell(me), nil, "not even on you while the group has a tank")

-- The same on the Frames style.
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(not tank.parts.line, "Frames rows are never lines")
eq(Spell(tank), "Thorns", "Frames: Thorns on the tank")
eq(Spell(dps), nil, "Frames: and nowhere else")
Buff(env, UNITS, {})
eq(Spell(tank), "Mark of the Wild", "Frames: the tank lacks Mark of the Wild")
eq(Spell(dps), "Mark of the Wild", "Frames: and so does the shaman")
write(env, K, "reminders.thornsTank", false)

-- A spellbook that answers for every rank reminds the same.
env._known = Known(DRUID, "every")
env.FireEvent("SPELLS_CHANGED")
eq(Spell(tank), "Mark of the Wild", "every rank known: Mark of the Wild")

-- Any one rank of any of the buff's spells, alone, makes it known: the priest's, the mage's and the paladin's too.
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
for _, family in ipairs(FAMILIES) do
	if family.blessing then write(env, K, "reminders.tankBlessing", family.key) end
	local target = family.mana and healer or tank
	for _, name in ipairs(family.spells) do
		for _, each in ipairs(Ranks(family, name)) do
			env._known = { [each.id] = true }
			env.FireEvent("SPELLS_CHANGED")
			eq(Spell(target), name, target.unit .. ": knowing only " .. name .. " rank " .. each.rank .. " (" .. each.id .. ")")
		end
	end
	if family.blessing then write(env, K, "reminders.tankBlessing", "NONE") end
end

-- Secrets: any rank's aura may be on a member, so a secret answer for any rank hides the buff rather than guess, and an answer
-- that is itself secret is never compared. Each change of answer comes on a later frame, as the game's does.
env._known = Known(DRUID, "top")
env.FireEvent("SPELLS_CHANGED")
eq(Spell(tank), "Mark of the Wild", "readable: Mark of the Wild")
local secret = env.C_Secrets.ShouldSpellAuraBeSecret
env.RunTimers()
env.C_Secrets.ShouldSpellAuraBeSecret = function(id) return id == TOP_MARK end
env.FireEvent("UNIT_AURA", "party1")
eq(Spell(tank), nil, "the top rank's aura secret hides the buff")
env.RunTimers()
env.C_Secrets.ShouldSpellAuraBeSecret = function() return env.Secret(false) end
env.FireEvent("UNIT_AURA", "party1")
eq(Spell(tank), nil, "a secret answer hides it")
env.RunTimers()
env.C_Secrets.ShouldSpellAuraBeSecret = secret
env.FireEvent("UNIT_AURA", "party1")
eq(Spell(tank), "Mark of the Wild", "readable again")

-- A boss pull: the restriction is announced as Activating while auras still read, and enforced once that event's dispatch ends.
-- From then on no aura is read, through combat's end and any aura event, until a restriction-change event and a fresh check say
-- auras are readable; that event alone brings the buff back (AGENTS.md, Secrets, in order).
local reads = Reads(env)
env.FireEvent(RESTRICTION, ENCOUNTER, STATE.Activating)
env._aurasSecret = true
env.RunTimers()
eq(Spell(tank), nil, "the restriction enforced after its Activating event hides the buff with no aura event")
env.SetCombat(true)
env.FireEvent("PLAYER_REGEN_DISABLED")
env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
env.FireEvent(RESTRICTION, COMBAT, STATE.Active)
env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
eq(Spell(tank), nil, "and it stays hidden in combat")
local frozen = reads.n
env._aurasSecret = false
env.SetCombat(false)
env.FireEvent("PLAYER_REGEN_ENABLED")
env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
env.FireEvent("UNIT_AURA", "party2", { isFullUpdate = true })
env.RunTimers()
eq(reads.n - frozen, 0, "aura reads after the game says auras are readable but before the restriction-change event")
eq(Spell(tank), nil, "the buff waits for that event")
env.FireEvent(RESTRICTION, COMBAT, STATE.Inactive)
eq(Spell(tank), "Mark of the Wild", "the restriction-change event alone brings the buff back")

-- A restriction-change event while auras are still secret reads nothing and keeps the buff hidden.
env._aurasSecret = true
env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
eq(Spell(tank), nil, "secret again: hidden")
frozen = reads.n
env.FireEvent(RESTRICTION, ENCOUNTER, STATE.Active)
eq(reads.n - frozen, 0, "aura reads on a restriction-change event while auras are secret")
eq(Spell(tank), nil, "and the buff stays hidden")
env._aurasSecret = false
env.FireEvent(RESTRICTION, ENCOUNTER, STATE.Inactive)
eq(Spell(tank), "Mark of the Wild", "back once a restriction-change event finds auras readable")

-- Reads open only on a plain false from ShouldAurasBeSecret. With the predicate missing, or answering nil, nothing is read and the
-- buff stays hidden, until a restriction-change event finds a plain false.
local predicate = env.C_Secrets.ShouldAurasBeSecret
for _, case in ipairs({ { "missing" }, { "answering nil", function() return nil end } }) do
	env.RunTimers()
	env.C_Secrets.ShouldAurasBeSecret = case[2]
	frozen = reads.n
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	eq(reads.n - frozen, 0, "aura lookups with ShouldAurasBeSecret " .. case[1])
	eq(Spell(tank), nil, "the buff with ShouldAurasBeSecret " .. case[1])
	env.C_Secrets.ShouldAurasBeSecret = predicate
	env.FireEvent(RESTRICTION, COMBAT, STATE.Inactive)
	eq(Spell(tank), "Mark of the Wild", "a plain false on the restriction-change event after ShouldAurasBeSecret " .. case[1])
end

-- A UNIT_AURA payload the game hands over as a secret is never indexed: it refreshes the frame through the gate. The tank gains
-- Mark of the Wild under a payload that, read plainly, would say nothing changed, so only a full refresh shows Thorns.
env.RunTimers()
env._buffs.party1 = { ["Mark of the Wild"] = true }
local fired, failure = pcall(env.FireEvent, "UNIT_AURA", "party1", env.Secret({ isFullUpdate = false }))
assert(fired and #env._errors == 0 and K.ErrorCount() == 0, "a secret UNIT_AURA payload raised: " .. tostring(failure or env._errors[1]))
eq(Spell(tank), "Thorns", "a secret UNIT_AURA payload refreshes the frame")
env._buffs.party1 = {}
env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
local book = env.C_SpellBook.IsSpellKnown
env.C_SpellBook.IsSpellKnown = function() return env.Secret(true) end
env.FireEvent("SPELLS_CHANGED")
eq(Spell(tank), nil, "a secret spellbook answer knows nothing")
env.C_SpellBook.IsSpellKnown = book
env.FireEvent("SPELLS_CHANGED")
eq(Spell(tank), "Mark of the Wild", "and a plain one knows again")

-- The watcher follows the setting and whether the frames are active, not the secure layout that waits for combat to end: in
-- combat, switching Missing buffs off or the gamepad interface on stops it at once, and switching back starts it at once.
env.SetCombat(true)
env.FireEvent("PLAYER_REGEN_DISABLED")
write(env, K, "reminders.place", "NONE")
eq(Listening(), false, "a restriction listener left after Missing buffs is switched off in combat")
write(env, K, "reminders.place", "TOPRIGHT")
eq(Listening(), true, "switched on again in combat, the reminders listen for the restriction event")
env._gamepad = true
env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0)
eq(Listening(), false, "a restriction listener left after the gamepad interface stands the frames down in combat")
env._gamepad = false
env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
eq(Listening(), true, "back to keyboard and mouse in combat, the reminders listen again")
env.SetCombat(false)
env.FireEvent("PLAYER_REGEN_ENABLED")
env.RunTimers()

-- Off again: every reminder hides and nothing more is asked.
write(env, K, "reminders.place", "NONE")
for _, unit in ipairs(UNITS) do eq(Spell(frame(ns, unit)), nil, unit .. ": off hides the reminder") end
local before = asked.n
env.FireEvent("SPELLS_CHANGED")
env.FireEvent("PLAYER_REGEN_ENABLED")
env.FireEvent("UNIT_AURA", "party1")
env.RunTimers()
eq(asked.n, before, "calls into the spellbook and the auras once switched off")
eq(Listening(), false, "a Group Frames listener for the restriction event once switched off")
noErrors(env, K)
collectgarbage()

-- A raid of 40 lacking Thorns: a burst of aura events in one frame asks each rank of each buff it reads once, not once for each
-- member, and a restriction-change event or the next frame asks again.
do
	local raid, ranks = {}, 0
	for i = 1, 40 do raid[i] = { name = "Member" .. i, class = "WARRIOR", role = i == 1 and "TANK" or "DAMAGER", rage = true, health = 90, maxHealth = 100 } end
	for _, family in ipairs(DRUID) do
		for _, name in ipairs(family.spells) do ranks = ranks + #Ranks(family, name) end
	end
	local renv, rK, rns = G.New({ setup = setup })
	renv._known = Known(DRUID, "top")
	G.SetRoster(renv, "raid", raid, { name = "Emma", class = "DRUID" })
	rK.Modules.Enable(MODULE)
	renv.RunTimers()
	write(renv, rK, "reminders.place", "TOPRIGHT")
	for i = 1, 40 do renv._buffs["raid" .. i] = { ["Mark of the Wild"] = true } end
	renv.RunTimers()
	local secrecy = Count({ { renv.C_Secrets, "ShouldSpellAuraBeSecret" } })
	for i = 1, 40 do renv.FireEvent("UNIT_AURA", "raid" .. i, { isFullUpdate = false, addedAuras = { {} } }) end
	eq(Spell(frame(rns, "raid40")), "Thorns", "the last member lacks Thorns")
	eq(secrecy.n, ranks, "ShouldSpellAuraBeSecret calls for a burst of 40 aura events in one frame (one per rank of Mark of the Wild, Gift of the Wild and Thorns)")
	renv.FireEvent(RESTRICTION, COMBAT, STATE.Inactive)
	local after = secrecy.n
	renv.FireEvent("UNIT_AURA", "raid2", { isFullUpdate = true })
	assert(after > ranks, "a restriction-change event asks again rather than carry the answers across it, got " .. after)
	eq(secrecy.n, after, "and the answers it gets serve the rest of the frame")
	renv.RunTimers()
	renv.FireEvent("UNIT_AURA", "raid2", { isFullUpdate = true })
	assert(secrecy.n > after, "the next frame asks again")
	noErrors(renv, rK)
end

print("ok groupframes reminder ranks: any rank known, Birg and Frames, every class's buffs, secrets and their restriction, off, one secrecy answer a frame")
