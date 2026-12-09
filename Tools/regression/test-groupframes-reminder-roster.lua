-- test-groupframes-reminder-roster.lua: missing buffs follow the roster and each member's life (DC-20261209-1 follow-up): a druid who knows only the top ranks sees Mark of the Wild on a member who joins, with no reload, and Thorns moves to a tank who joins, with FrameSort ordering the party too; a member who dies or is a ghost shows that status and no buff, and shows the missing buff again once resurrected; switched off before a roster flush, that flush reads nothing, and switched off with an Activating check queued, that check asks nothing.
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
local HEALER, HUNTER, TANK = Member("Sylaen", "PRIEST", "HEALER"), Member("Brannoc", "HUNTER", "DAMAGER"), Member("Thaldren", "WARRIOR", "TANK")

-- Boot(more) -> env, K, ns and whether Group Frames listens for the restriction event: Emma with a healer on Birg's rows and
-- Missing buffs at Top right; more(env) adds to the setup.
local function Boot(more)
	local env, K, ns = G.New({ setup = function(e)
		H.setup(e)
		e._known = { [9885] = true, [21850] = true, [9910] = true }
		local names = e.C_Spell.GetSpellName
		e.C_Spell.GetSpellName = function(id) return TOP[id] or names(id) end
		if more then more(e) end
	end })
	local listening = H.Restricted(K)
	G.SetRoster(env, "party", { HEALER }, PLAYER)
	K.Modules.Enable(MODULE)
	env.RunTimers()
	write(env, K, "party.line", true)
	write(env, K, "reminders.place", "TOPRIGHT")
	return env, K, ns, listening
end

local env, K, ns, Listening = Boot()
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

-- Thorns on Tanks: with no tank it shows on you, and a tank who joins takes it.
write(env, K, "reminders.thornsWho", "TANK")
Buff(env, "player", { "Mark of the Wild" })
eq(Spell(me), "Thorns", "no tank: Thorns on you")
G.SetRoster(env, "party", { HEALER, HUNTER, TANK }, PLAYER)
env.RunTimers()
local tank = frame(ns, "party3")
eq(Spell(tank), "Mark of the Wild", "the tank who joins lacks Mark of the Wild")
Buff(env, "party3", { "Mark of the Wild" })
eq(Spell(tank), "Thorns", "then Thorns")
eq(Spell(me), nil, "and Thorns leaves you once the group has a tank")
write(env, K, "reminders.thornsWho", "EVERYONE")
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

-- Switched off between a roster change and the flush it queues for the next frame: that flush asks neither the spellbook nor
-- the auras, and nothing listens for the restriction event any more.
local asked = H.Count({ { env.C_SpellBook, "IsSpellKnown" }, { env.C_Secrets, "ShouldSpellAuraBeSecret" }, { env.C_UnitAuras, "GetAuraDataBySpellName" } })
eq(Listening(), true, "on, the reminders listen for the restriction event")
env.FireEvent("SPELLS_CHANGED")
G.SetRoster(env, "party", { HEALER, HUNTER }, PLAYER)
K.Modules.Disable(MODULE)
local before = asked.n
env.RunTimers()
eq(asked.n - before, 0, "reminder queries in the roster flush that runs after Group Frames is switched off")
eq(Listening(), false, "a restriction listener left once Group Frames is off")
K.Modules.Enable(MODULE)
env.RunTimers()
eq(Listening(), true, "switched on again with Missing buffs already placed, as after a reload, the reminders listen with no setting written")
noErrors(env, K)
collectgarbage()

-- Switched off with an Activating restriction's check queued for the next frame: that check asks nothing, not even whether auras
-- are secret.
do
	local aenv, aK = Boot(function(e) e.Enum.AddOnRestrictionState = H.RESTRICTION end)
	aenv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", H.ENCOUNTER, H.RESTRICTION.Activating)
	aK.Modules.Disable(MODULE)
	local late = H.Count({ { aenv.C_Secrets, "ShouldAurasBeSecret" }, { aenv.C_Secrets, "ShouldSpellAuraBeSecret" }, { aenv.C_UnitAuras, "GetAuraDataBySpellName" } })
	aenv.RunTimers()
	eq(late.n, 0, "secrecy queries after Group Frames is switched off with an Activating check queued, ShouldAurasBeSecret included")
	noErrors(aenv, aK)
end
collectgarbage()

-- With FrameSort ordering the party, a member who joins gets a frame only when FrameSort's list takes them in, on the frame after
-- the roster flush. Whether the group has a tank comes from the group itself, so a tank who joins still takes Thorns from you.
do
	local order = { "player", "party1" }
	local fenv, fK, fns = Boot(function(e)
		e.C_AddOns = e.C_AddOns or {}
		e.C_AddOns.IsAddOnLoaded = function(name) return name == "FrameSort", name == "FrameSort" end
		local function register() return true end
		e.FrameSortApi = { v3 = { Sorting = { RegisterPostSortCallback = register, GetFriendlyUnits = function() return order end },
			Options = { RegisterConfigurationChangedCallback = register } } }
	end)
	write(fenv, fK, "party.sortBy", "FRAMESORT")
	write(fenv, fK, "reminders.thornsWho", "TANK")
	Buff(fenv, "party1", BUFFED)
	Buff(fenv, "player", { "Mark of the Wild" })
	eq(Spell(frame(fns, "player")), "Thorns", "FrameSort, no tank: Thorns on you")
	order = { "party2", "player", "party1" }
	G.SetRoster(fenv, "party", { HEALER, TANK }, PLAYER)
	fenv.RunTimers()
	local you, joined = frame(fns, "player"), frame(fns, "party2")
	Buff(fenv, "party2", { "Mark of the Wild" })
	eq(Spell(joined), "Thorns", "FrameSort: Thorns on the tank who joins")
	eq(Spell(you), nil, "FrameSort: and none on you once the timers drain")
	noErrors(fenv, fK)
end

print("ok groupframes reminder roster: a member who joins, a tank who joins with and without FrameSort, death, ghost and resurrection, off before the flush")
