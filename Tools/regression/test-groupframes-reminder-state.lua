-- test-groupframes-reminder-state.lua: the missing buff reminders' one state (DC-20261209-1 round 3, the eight rules of the decision): nothing is read or probed unless Missing buffs has a place and the frames are active and running; a freeze is a latch only a restriction event and a fresh plain false open; restriction checks run in order; caches start fresh on each way in; an unreadable role or payload field decides nothing; mana-only buffs follow the power type; one global probe a refresh; and Missing buffs switched on in combat shows at the next full update.
local H = dofile("Tools/regression/groupframes_r3a.lua")
local G, MODULE, R = H.G, H.MODULE, H.RESTRICTION
local write, frame, shown, icon, noErrors = H.write, H.frame, H.shown, H.icon, H.noErrors

local SOURCE = "KstyleUI_GroupFrames/Reminders.lua"
local RESTRICTION = "ADDON_RESTRICTION_STATE_CHANGED"
local MARK, THORNS, INTELLECT, SALVATION = 9885, 9910, 10157, 1038

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- Group(more, off) -> env, K, ns, calls: Emma, a druid who knows Mark of the Wild, with a druid healer and a mage, Missing buffs at
-- Top right, and the reminders' own calls counted. The positive control: live, an aura event reads and shows the missing buff. With
-- off, Missing buffs is never switched on and nothing is counted.
local function Group(more, off)
	local env, K, ns = G.New({ setup = function(e)
		H.setup(e)
		e.Enum.AddOnRestrictionState = R
		e._known = { [MARK] = true }
		e.InputUtil = { IsGamepadUIEnabled = function() return e._gamepad == true end }
		if more then more(e) end
	end })
	env.SetQuiet(true)
	G.SetRoster(env, "party", {
		{ name = "Sylaen", class = "DRUID", role = "HEALER", health = 100, maxHealth = 100 },
		{ name = "Brannoc", class = "MAGE", role = "DAMAGER", health = 100, maxHealth = 100 },
	}, { name = "Emma", class = "DRUID", role = "DAMAGER" })
	K.Modules.Enable(MODULE)
	env.RunTimers()
	if off then return env, K, ns end
	write(env, K, "reminders.place", "TOPRIGHT")
	local calls = H.Calls(env, SOURCE)
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	assert(calls.global > 0 and calls.aura > 0 and shown(frame(ns, "party1")), "positive control: live, the reminders read party1's auras and show its missing buff")
	env.RunTimers()
	return env, K, ns, calls
end

-- Count(calls, fn) -> how many probes and aura lookups the reminders made while fn ran.
local function Count(calls, fn)
	local before = calls.global + calls.spell + calls.aura
	fn()
	return calls.global + calls.spell + calls.aura - before
end

local function Gamepad(env, on)
	env._gamepad = on
	env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", on and 1 or 0, on and 0 or 1)
end

local function Restriction(env, state)
	env.FireEvent(RESTRICTION, H.ENCOUNTER, R[state])
end

local function Any(ns)
	local any = false
	ns.Unit.ForEach(function(f) any = any or shown(f) end)
	return any
end

local failures, cases = {}, 0
local function Case(name, fn)
	cases = cases + 1
	local ok, err = pcall(fn)
	if not ok then failures[#failures + 1] = name .. ": " .. tostring(err) end
	collectgarbage()
end

-- Rule 1: one live test, at every entry point.

Case("1 the gamepad interface standing the frames down reads nothing on world entry, a theme or a scale change", function()
	local env, K, ns, calls = Group()
	Gamepad(env, true)
	env.RunTimers()
	assert(not ns.Frames.Active(), "the frames stand down")
	eq(Count(calls, function()
		env.FireEvent("PLAYER_ENTERING_WORLD")
		K.Callbacks.Fire("ThemeChanged")
		K.Callbacks.Fire("ScaleChanged")
		env.RunTimers()
	end), 0, "reminder probes and aura lookups")
	eq(Any(ns), false, "a reminder tile shown")
	noErrors(env, K)
end)

Case("1 the gamepad interface switched on in combat: a death, a resurrection, world entry and a theme change read nothing", function()
	local env, K, ns, calls = Group()
	env.SetCombat(true)
	Gamepad(env, true)
	assert(not ns.Frames.Active(), "the frames stand down")
	eq(Any(ns), false, "a reminder tile shown once the frames stand down")
	local m = env._roster.units.party1
	eq(Count(calls, function()
		m.dead, m.health = true, 0
		env.FireEvent("UNIT_HEALTH", "party1")
		m.dead, m.health = false, 40
		env.FireEvent("UNIT_HEALTH", "party1")
		env.FireEvent("PLAYER_ENTERING_WORLD")
		K.Callbacks.Fire("ThemeChanged")
	end), 0, "reminder probes and aura lookups")
	noErrors(env, K)
end)

Case("1 Missing buffs off in combat: an aura event before combat ends asks nothing, and every tile hides at once", function()
	local env, K, ns, calls = Group()
	env.SetCombat(true)
	assert(Count(calls, function() env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true }) end) > 0, "positive control: live in combat, an aura event reads")
	write(env, K, "reminders.place", "NONE")
	eq(Any(ns), false, "a reminder tile shown after Missing buffs is switched off in combat")
	eq(Count(calls, function() env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true }) end), 0, "reminder probes and aura lookups for an aura event")
	noErrors(env, K)
end)

Case("1 the gamepad interface on in combat: an aura event before combat ends asks nothing", function()
	local env, K, _, calls = Group()
	env.SetCombat(true)
	Gamepad(env, true)
	eq(Count(calls, function() env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true }) end), 0, "reminder probes and aura lookups for an aura event")
	noErrors(env, K)
end)

Case("1 Group Frames switched off in combat: a roster change and a restriction event read nothing", function()
	local env, K, _, calls = Group()
	env.SetCombat(true)
	K.Modules.Disable(MODULE)
	eq(Count(calls, function()
		env.FireEvent("GROUP_ROSTER_UPDATE")
		env.RunTimers()
		Restriction(env, "Inactive")
	end), 0, "reminder probes and aura lookups")
	noErrors(env, K)
end)

Case("1 a profile that switches Group Frames off in combat: a restriction event reads nothing", function()
	local env, K, _, calls = Group()
	local home = K.Store.ProfileName()
	assert(K.Store.CopyProfile(home, "Off"))
	assert(K.Store.SetProfile("Off"))
	K.Modules.Disable(MODULE)
	env.RunTimers()
	assert(K.Store.SetProfile(home))
	env.RunTimers()
	env.SetCombat(true)
	assert(K.Store.SetProfile("Off"))
	assert(not K.Modules.IsEnabled(MODULE), "the profile switches Group Frames off")
	eq(Count(calls, function() Restriction(env, "Inactive") end), 0, "reminder probes and aura lookups")
	noErrors(env, K)
end)

-- Rule 2: the freeze is a latch.

Case("2 a read that finds auras secret hides every member's tile", function()
	local env, K, ns = Group()
	assert(shown(frame(ns, "party2")) and shown(frame(ns, "player")), "positive control: the mage and you lack Mark of the Wild")
	env._aurasSecret = true
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	eq(Any(ns), false, "a reminder tile shown once one read finds auras secret")
	noErrors(env, K)
end)

Case("2 switching Missing buffs or the gamepad interface off and on, in combat or out, never reopens the freeze", function()
	local env, K, ns, calls = Group()
	local toggles = {
		{ "Missing buffs off and on", false, function() write(env, K, "reminders.place", "NONE") write(env, K, "reminders.place", "TOPRIGHT") end },
		{ "Missing buffs off and on in combat", true, function() write(env, K, "reminders.place", "NONE") write(env, K, "reminders.place", "TOPRIGHT") end },
		{ "the gamepad interface on and off in combat", true, function() Gamepad(env, true) Gamepad(env, false) end },
	}
	for _, toggle in ipairs(toggles) do
		env._aurasSecret = true
		env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
		env._aurasSecret = false
		env.SetCombat(toggle[2])
		eq(Count(calls, function()
			toggle[3]()
			env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
			env.FireEvent("PLAYER_REGEN_ENABLED")
			env.RunTimers()
		end), 0, toggle[1] .. ": reminder probes and aura lookups while frozen")
		eq(Any(ns), false, toggle[1] .. ": a reminder tile shown while frozen")
		Restriction(env, "Inactive")
		eq(shown(frame(ns, "party1")), true, toggle[1] .. ": the restriction event and a plain false reopen it")
		env.SetCombat(false)
		env.RunTimers()
	end
	noErrors(env, K)
end)

Case("2 a restriction that ends while the reminders are off reopens them on return, with no reads while off and no second event", function()
	local env, K, ns, calls = Group()
	local ways = {
		{ "Missing buffs off", function() write(env, K, "reminders.place", "NONE") end, function() write(env, K, "reminders.place", "TOPRIGHT") end },
		{ "the gamepad interface", function() Gamepad(env, true) env.RunTimers() end, function() Gamepad(env, false) env.RunTimers() end },
	}
	for _, way in ipairs(ways) do
		local what = way[1]
		Restriction(env, "Active")
		env._aurasSecret = true
		env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
		assert(not Any(ns), what .. ": positive control: a secret read freezes every tile")
		way[2]()
		eq(Count(calls, function()
			env._aurasSecret = false
			Restriction(env, "Inactive")
			env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
			env.RunTimers()
		end), 0, what .. ": reminder probes and aura lookups while off, the restriction's end included")
		way[3]()
		eq(shown(frame(ns, "party1")), true, what .. ": back after the restriction ended while off, the missing buff with no second event")
	end
	noErrors(env, K)
end)

Case("2 off while frozen with no restriction event, the reminders come back frozen", function()
	local env, K, ns, calls = Group()
	local ways = {
		{ "Missing buffs off", function() write(env, K, "reminders.place", "NONE") end, function() write(env, K, "reminders.place", "TOPRIGHT") end },
		{ "the gamepad interface", function() Gamepad(env, true) env.RunTimers() end, function() Gamepad(env, false) env.RunTimers() end },
	}
	for _, way in ipairs(ways) do
		local what = way[1]
		env._aurasSecret = true
		env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
		way[2]()
		env._aurasSecret = false
		env.RunTimers()
		eq(Count(calls, function()
			way[3]()
			env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
			env.RunTimers()
		end), 0, what .. ": reminder probes and aura lookups back on with no restriction event since the freeze")
		eq(Any(ns), false, what .. ": a reminder tile shown back on with no restriction event since the freeze")
		Restriction(env, "Inactive")
		eq(shown(frame(ns, "party1")), true, what .. ": positive control: the restriction event and a plain false reopen it")
	end
	noErrors(env, K)
end)

Case("2 an Activating that arrives while Missing buffs is off keeps it frozen if it comes back before the next frame", function()
	local env, K, ns, calls = Group()
	assert(shown(frame(ns, "party1")), "positive control: open, the missing buff shows")
	write(env, K, "reminders.place", "NONE")
	Restriction(env, "Activating")
	eq(Count(calls, function()
		K.Options.Write(MODULE, "reminders.place", "TOPRIGHT")
		env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	end), 0, "reminder probes and aura lookups back on before the Activating's next frame")
	eq(Any(ns), false, "a reminder tile shown back on before the Activating's next frame")
	env._aurasSecret = true
	env.RunTimers()
	eq(Any(ns), false, "a reminder tile shown once the restriction applies")
	env._aurasSecret = false
	Restriction(env, "Inactive")
	eq(shown(frame(ns, "party1")), true, "positive control: the restriction's end with a plain false reopens it")
	noErrors(env, K)
end)

Case("2 Group Frames switched off and on again starts from a fresh check", function()
	local env, K, ns = Group()
	env._aurasSecret = true
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	assert(not Any(ns), "positive control: frozen")
	K.Modules.Disable(MODULE)
	env.RunTimers()
	env._aurasSecret = false
	K.Modules.Enable(MODULE)
	env.RunTimers()
	eq(shown(frame(ns, "party1")), true, "switched on again with auras readable, the missing buff")
	noErrors(env, K)
end)

-- Rule 3: restriction checks run in order.

Case("3 Activating freezes at once: an aura event in the same frame reads nothing", function()
	local env, K, ns, calls = Group()
	Restriction(env, "Activating")
	eq(Count(calls, function() env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true }) end), 0, "reminder probes and aura lookups during Activating")
	eq(Any(ns), false, "a reminder tile shown during Activating")
	noErrors(env, K)
end)

Case("3 an Activating check queued before a newer restriction event never reopens", function()
	local env, K, ns, calls = Group()
	Restriction(env, "Activating")
	env._aurasSecret = true
	Restriction(env, "Inactive")
	env._aurasSecret = false
	eq(Count(calls, function() env.RunTimers() end), 0, "reminder probes and aura lookups from the older check")
	eq(Any(ns), false, "a reminder tile shown after the older check")
	Restriction(env, "Inactive")
	eq(shown(frame(ns, "party1")), true, "positive control: a newer event with a plain false reopens")
	noErrors(env, K)
end)

Case("3 with no timer, Activating stays frozen until the next restriction event", function()
	local env, K, ns, calls = Group()
	local after = env.C_Timer.After
	env.C_Timer.After = nil
	Restriction(env, "Activating")
	env.C_Timer.After = after
	eq(Count(calls, function()
		env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
		env.RunTimers()
	end), 0, "reminder probes and aura lookups after Activating with no timer")
	eq(Any(ns), false, "a reminder tile shown")
	Restriction(env, "Inactive")
	eq(shown(frame(ns, "party1")), true, "positive control: the next event with a plain false reopens")
	noErrors(env, K)
end)

Case("3 an Activating check queued while Missing buffs goes on and off asks nothing", function()
	local env, K, _, calls = Group()
	write(env, K, "reminders.place", "NONE")
	write(env, K, "reminders.place", "TOPRIGHT")
	Restriction(env, "Activating")
	K.Options.Write(MODULE, "reminders.place", "NONE")
	eq(Count(calls, function() env.RunTimers() end), 0, "reminder probes, the global predicate included, from the queued check")
	noErrors(env, K)
end)

-- Rule 4: caches start fresh on each way in.

Case("4 a rank answer that changed while Missing buffs was off, in the same frame, is asked again on return", function()
	local env, K, ns, calls = Group()
	env.SetCombat(true)
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	K.Options.Write(MODULE, "reminders.place", "NONE")
	local asked = 0
	env.C_Secrets.ShouldSpellAuraBeSecret = function()
		asked = asked + 1
		return true
	end
	Restriction(env, "Active")
	local aura = calls.aura
	K.Options.Write(MODULE, "reminders.place", "TOPRIGHT")
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	assert(asked > 0, "on return, each rank's secrecy is asked again")
	eq(calls.aura - aura, 0, "aura lookups on a rank answer that is now secret")
	eq(shown(frame(ns, "party1")), false, "a buff whose rank reads secret is undecided")
	noErrors(env, K)
end)

Case("4 a spell unlearned while Group Frames was off never shows on return", function()
	local env, K, ns = Group()
	K.Modules.Disable(MODULE)
	env.RunTimers()
	env._known = { [THORNS] = true }
	env.FireEvent("SPELLS_CHANGED")
	K.Modules.Enable(MODULE)
	env.RunTimers()
	local f = frame(ns, "party1")
	eq(shown(f) and icon(f), 100000 + THORNS, "on return party1 shows the buff you know now, Thorns")
	noErrors(env, K)
end)

local function TankRoster(env)
	G.SetRoster(env, "party", {
		{ name = "Thaldren", class = "WARRIOR", role = "TANK", rage = true, health = 100, maxHealth = 100 },
		{ name = "Brannoc", class = "MAGE", role = "DAMAGER", health = 100, maxHealth = 100 },
	}, env._roster.player)
end

Case("4 a tank who joined while Group Frames was off takes Thorns on return", function()
	local env, K, ns = Group()
	env._known = { [THORNS] = true }
	write(env, K, "reminders.thornsTank", true)
	env.FireEvent("SPELLS_CHANGED")
	assert(shown(frame(ns, "player")), "positive control: no tank, Thorns on you")
	K.Modules.Disable(MODULE)
	env.RunTimers()
	TankRoster(env)
	env.RunTimers()
	K.Modules.Enable(MODULE)
	env.RunTimers()
	eq(shown(frame(ns, "player")), false, "Thorns on you after a tank joined")
	eq(shown(frame(ns, "party1")) and icon(frame(ns, "party1")), 100000 + THORNS, "Thorns on the tank")
	noErrors(env, K)
end)

Case("4 with FrameSort, a tank who joins in combat takes Thorns from you before the roster flush", function()
	local env, K, ns = Group(function(e)
		e.C_AddOns = e.C_AddOns or {}
		e.C_AddOns.IsAddOnLoaded = function(name) return name == "FrameSort", name == "FrameSort" end
		local function register() return true end
		e.FrameSortApi = { v3 = { Sorting = { RegisterPostSortCallback = register, GetFriendlyUnits = function() return { "party1", "player", "party2" } end },
			Options = { RegisterConfigurationChangedCallback = register } } }
	end)
	write(env, K, "party.sortBy", "FRAMESORT")
	env._known = { [THORNS] = true }
	write(env, K, "reminders.thornsTank", true)
	env.FireEvent("SPELLS_CHANGED")
	env.RunTimers()
	assert(shown(frame(ns, "player")), "positive control: no tank, Thorns on you")
	env.SetCombat(true)
	TankRoster(env)
	eq(shown(frame(ns, "player")), false, "Thorns on you once the roster has a tank, before its flush")
	noErrors(env, K)
end)

Case("4 a member who takes a dead member's place shows alive, with their missing buff", function()
	local env, K, ns = Group()
	local f = frame(ns, "party1")
	env._roster.units.party1.dead = true
	env.FireEvent("UNIT_HEALTH", "party1")
	assert(f.status == "dead" and not shown(f), "positive control: dead, no buff")
	TankRoster(env)
	env.RunTimers()
	f = frame(ns, "party1")
	eq(f.status, nil, "the new party1's status")
	eq(shown(f), true, "the new party1's missing buff")
	noErrors(env, K)
end)

-- Rule 5: unreadable means undecided.

Case("5 a tank whose role reads secret gets no Salvation, and Thorns only on tanks stays off you", function()
	local env, K, ns = Group()
	local f, role = frame(ns, "party1"), env.UnitGroupRolesAssigned
	env._roster.units.party1.role = "TANK"
	env._known = { [SALVATION] = true }
	env.FireEvent("SPELLS_CHANGED")
	assert(not shown(f), "positive control: a readable tank gets no Salvation")
	env.UnitGroupRolesAssigned = function(unit)
		if unit == "party1" then return env.Secret("TANK") end
		return role(unit)
	end
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
	eq(shown(f), false, "Salvation on a member whose role reads secret")
	env._known = { [THORNS] = true }
	write(env, K, "reminders.thornsTank", true)
	env.FireEvent("SPELLS_CHANGED")
	eq(shown(frame(ns, "player")), false, "Thorns on you while a member's role reads secret")
	env.UnitGroupRolesAssigned = role
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(shown(frame(ns, "player")), false, "Thorns on you with a readable tank")
	noErrors(env, K)
end)

Case("5 a UNIT_AURA payload field that reads secret is never typed and refreshes the frame", function()
	local env, K, _, calls = Group()
	local marker, typed, plainType = env.Secret(nil), false, env.type
	env.type = function(value)
		if rawequal(value, marker) then typed = true end
		return plainType(value)
	end
	local aura = calls.aura
	env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = false, addedAuras = marker })
	env.type = plainType
	eq(typed, false, "type() on a secret payload field")
	assert(calls.aura > aura, "a secret payload field refreshes the frame through the gate")
	noErrors(env, K)
end)

-- Rule 6: eligibility follows its inputs.

Case("6 Arcane Intellect follows a member's power type", function()
	local env, K, ns = Group()
	env._known = { [INTELLECT] = true }
	env.FireEvent("SPELLS_CHANGED")
	local f = frame(ns, "party1")
	assert(shown(f), "positive control: a mana user lacks Arcane Intellect")
	env._roster.units.party1.rage = true
	env.FireEvent("UNIT_DISPLAYPOWER", "party1")
	eq(shown(f), false, "Arcane Intellect on a member who now uses rage")
	env._roster.units.party1.rage = false
	env.FireEvent("UNIT_DISPLAYPOWER", "party1")
	eq(shown(f), true, "Arcane Intellect on a member back on mana")
	noErrors(env, K)
end)

-- Rule 7: cost.

Case("7 forty full aura updates ask the global predicate forty times, and a setting outside reminders.* reads no auras", function()
	local env, K, ns, calls = Group()
	local raid = G.Members(40)
	G.SetRoster(env, "raid", raid)
	env.RunTimers()
	local global = calls.global
	for i = 1, #raid do env.FireEvent("UNIT_AURA", "raid" .. i, { isFullUpdate = true }) end
	eq(calls.global - global, 40, "global predicate calls for 40 full aura updates")
	env.RunTimers()
	local aura = calls.aura
	K.Options.Write(MODULE, "clickCast.hint", not ns.Settings.current.clickCast.hint)
	env.RunTimers()
	eq(calls.aura - aura, 0, "reminder aura lookups for the click-casting hint")
	noErrors(env, K)
end)

-- Rule 8: Missing buffs switched on in combat.

local function Undrawn(region, into)
	for _, each in ipairs({ region:GetRegions() }) do
		if each:IsVisible() and each:GetObjectType() == "Texture" and not each:IsRectValid() then into[#into + 1] = each end
	end
	for _, child in ipairs({ region:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

Case("8 Missing buffs switched on in combat shows the missing buff at the next full update, drawn, with no protected call", function()
	for _, first in ipairs({ false, true }) do
		local what = first and "never on before combat" or "on before, then off"
		local env, K, ns = Group(nil, first)
		if not first then write(env, K, "reminders.place", "NONE") end
		local f = frame(ns, "party1")
		eq(shown(f), false, what .. ": a tile shown while off")
		if first then eq(f.reminder, nil, what .. ": a tile made before Missing buffs is switched on") end
		env.SetCombat(true)
		write(env, K, "reminders.place", "TOPRIGHT")
		env.FireEvent("UNIT_AURA", "party1", { isFullUpdate = true })
		env.RunTimers()
		eq(shown(f), true, what .. ": the missing buff in combat")
		eq(select(1, f.reminder:GetPoint(1)), "TOPRIGHT", what .. ": the tile's place")
		eq(#Undrawn(f.reminder, {}), 0, what .. ": textures of the tile left with an invalid rect")
		eq(#env._blocked, 0, what .. ": protected calls")
		noErrors(env, K)
	end
end)

assert(#failures == 0, #failures .. " of " .. cases .. " cases fail:\n" .. table.concat(failures, "\n"))
print("ok groupframes reminder state: " .. cases .. " cases, the eight rules")
