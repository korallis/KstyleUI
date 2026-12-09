-- test-groupframes-reminder-roster.lua: missing buffs follow the roster and each member's life (DC-20261209-1 follow-up): a druid who knows only the top ranks sees Mark of the Wild on a member who joins, with no reload, and Thorns moves to a tank who joins; a member who dies or is a ghost shows that status and no buff, and shows the missing buff again once resurrected.
local H = dofile("Tools/regression/groupframes_r3a.lua")
local G, MODULE = H.G, H.MODULE
local write, frame, shown, icon, noErrors, text = H.write, H.frame, H.shown, H.icon, H.noErrors, H.text

-- The top ranks of Mark of the Wild, Gift of the Wild and Thorns (Tools/data/abilities.json): a levelled druid's spellbook if
-- the game answers only for the highest rank learned.
local TOP = { [9885] = "Mark of the Wild", [21850] = "Gift of the Wild", [9910] = "Thorns" }
local BUFFED = { "Mark of the Wild", "Thorns" }

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local function Spell(f)
	return shown(f) and TOP[icon(f) - 100000] or nil
end

local function Buff(env, unit, names)
	env._buffs[unit] = {}
	for _, name in ipairs(names) do env._buffs[unit][name] = true end
	env.FireEvent("UNIT_AURA", unit)
end

local PLAYER = { name = "Emma", class = "DRUID", role = "DAMAGER" }
local function Member(name, class, role)
	return { name = name, class = class, role = role, rage = role == "TANK" or nil, health = 100, maxHealth = 100 }
end
local HEALER, HUNTER = Member("Sylaen", "PRIEST", "HEALER"), Member("Brannoc", "HUNTER", "DAMAGER")

local env, K, ns = G.New({ setup = function(e)
	H.setup(e)
	e._known = { [9885] = true, [21850] = true, [9910] = true }
	local names = e.C_Spell.GetSpellName
	e.C_Spell.GetSpellName = function(id) return TOP[id] or names(id) end
end })
G.SetRoster(env, "party", { HEALER }, PLAYER)
K.Modules.Enable(MODULE)
env.RunTimers()
write(env, K, "party.line", true)
write(env, K, "reminders.place", "TOPRIGHT")
local healer, me = frame(ns, "party1"), frame(ns, "player")
assert(healer.parts.line, "Birg's thin-line party rows")
Buff(env, "party1", BUFFED)
Buff(env, "player", BUFFED)
eq(Spell(healer), nil, "a buffed healer shows nothing")
eq(Spell(me), nil, "nor do you")

-- A member who joins shows the buff they lack at once, and their frame follows their auras from then on.
G.SetRoster(env, "party", { HEALER, HUNTER }, PLAYER)
env.RunTimers()
local hunter = frame(ns, "party2")
eq(Spell(hunter), "Mark of the Wild", "a member who joins shows their missing buff with no reload")
assert(hunter:IsEventRegistered("UNIT_AURA"), "and follows their auras")
Buff(env, "party2", { "Mark of the Wild" })
eq(Spell(hunter), "Thorns", "buffed with Mark of the Wild, they lack Thorns")
Buff(env, "party2", BUFFED)
eq(Spell(hunter), nil, "and with both, nothing")

-- Thorns only on tanks: with no tank it shows on you, and a tank who joins takes it.
write(env, K, "reminders.thornsTank", true)
Buff(env, "player", { "Mark of the Wild" })
eq(Spell(me), "Thorns", "no tank: Thorns on you")
local TANK = Member("Thaldren", "WARRIOR", "TANK")
G.SetRoster(env, "party", { HEALER, HUNTER, TANK }, PLAYER)
env.RunTimers()
local tank = frame(ns, "party3")
eq(Spell(tank), "Mark of the Wild", "the tank who joins lacks Mark of the Wild")
Buff(env, "party3", { "Mark of the Wild" })
eq(Spell(tank), "Thorns", "then Thorns")
eq(Spell(me), nil, "and Thorns leaves you once the group has a tank")
write(env, K, "reminders.thornsTank", false)
Buff(env, "player", BUFFED)
Buff(env, "party3", BUFFED)

-- A member who dies loses their buffs and shows Dead, then Ghost, never a buff; resurrected and alive, the missing buff returns.
local m = env._roster.units.party1
m.dead, m.health = true, 0
Buff(env, "party1", {})
env.FireEvent("UNIT_HEALTH", "party1")
eq(Spell(healer), nil, "dead: no buff")
eq(text(env, healer.healthText), "Dead", "dead: the frame shows Dead")
m.dead, m.ghost = false, true
env.FireEvent("UNIT_FLAGS", "party1")
env.FireEvent("UNIT_AURA", "party1")
eq(Spell(healer), nil, "a ghost: no buff")
eq(text(env, healer.healthText), "Ghost", "a ghost: the frame shows Ghost")
m.ghost, m.health = false, 30
env.FireEvent("UNIT_HEALTH", "party1")
eq(Spell(healer), "Mark of the Wild", "resurrected and alive, with no aura event, the missing buff returns")
local last = healer.healthText._lastText
assert(last ~= "Ghost" and last ~= "Dead", "and the frame no longer shows the status, got " .. tostring(last))
Buff(env, "party1", BUFFED)
eq(Spell(healer), nil, "rebuffed, nothing")

-- Dying and being resurrected straight from the corpse, the aura event coming before the status.
Buff(env, "party1", {})
m.dead, m.health = true, 0
env.FireEvent("UNIT_HEALTH", "party1")
eq(Spell(healer), nil, "dead again: no buff, though the aura event came first")
m.dead, m.health = false, 40
env.FireEvent("UNIT_HEALTH", "party1")
eq(Spell(healer), "Mark of the Wild", "resurrected: the missing buff")

noErrors(env, K)
print("ok groupframes reminder roster: a member who joins, a tank who joins, death, ghost and resurrection")
