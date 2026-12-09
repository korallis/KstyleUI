-- test-groupframes-reminder-who.lua: Missing buffs > Who needs it (DC-20261209-2): each class buff shows only on the members its choice names (Everyone, Tanks, Healers, Damage dealers, Mana users, Everyone but tanks), with members who have no role counted as damage dealers, in a party and a raid, on Birg's rows and the Frames style; each default keeps the members today's fixed rule picks; Mark of the Wild on Everyone and Thorns on Tanks check the tank for both and the others for Mark of the Wild only, follow a role change with no reload, and a buff on Tanks shows on you while the group has no tank; a role that reads secret decides no role choice for that member, nor whether the group has a tank; the preview's healer follows the choice; and with Missing buffs off nothing reads a role, a power type, the spellbook or an aura.
local H = dofile("Tools/regression/groupframes_r3a.lua")
local G, MODULE = H.G, H.MODULE
local write, shown, icon, noErrors = H.write, H.shown, H.icon, H.noErrors
local DeepCopy = G.CoreEnv.DeepCopy

local SOURCE = "KstyleUI_GroupFrames/Reminders.lua"

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- The six class buffs with a choice: the rank groupframes_r3a.lua names, and the choice that keeps today's fixed rule (Fortitude,
-- Mark of the Wild and Thorns on everyone, Arcane Intellect and Divine Spirit on mana users, Salvation on everyone but tanks).
local BUFFS = {
	{ key = "fortitude", id = 1243, default = "EVERYONE" },
	{ key = "wild", id = 1126, default = "EVERYONE" },
	{ key = "intellect", id = 1459, default = "MANA" },
	{ key = "spirit", id = 14752, default = "MANA" },
	{ key = "thorns", id = 467, default = "EVERYONE" },
	{ key = "salvation", id = 1038, default = "NOT_TANK" },
}
local CHOICES = { "EVERYONE", "TANK", "HEALER", "DAMAGER", "MANA", "NOT_TANK" }
local MARK, THORNS, FORTITUDE, INTELLECT = 1126, 467, 1243, 1459

-- Member(name, class, role, rage): rage marks a member not on mana (groupframes_r3a.lua's UnitPowerType answers rage for them).
local function Member(name, class, role, rage)
	return { name = name, class = class, role = role, rage = rage, health = 100, maxHealth = 100 }
end
local function You() return Member("Emma", "DRUID", "DAMAGER") end

-- A party with a rage tank, a priest healer, a rogue not on mana and a mage with no role, and you, a druid damage dealer.
local PARTY = { Member("Thaldren", "WARRIOR", "TANK", true), Member("Mirelle", "PRIEST", "HEALER"), Member("Vexa", "ROGUE", "DAMAGER", true),
	Member("Brannoc", "MAGE", "NONE") }
local PARTY_NEEDS = {
	EVERYONE = "Brannoc Emma Mirelle Thaldren Vexa",
	TANK = "Thaldren",
	HEALER = "Mirelle",
	DAMAGER = "Brannoc Emma Vexa",
	MANA = "Brannoc Emma Mirelle",
	NOT_TANK = "Brannoc Emma Mirelle Vexa",
}

-- A raid of ten, you the tenth: two warrior tanks, two healers, a rogue and a warrior not on mana, a warlock with no role.
local RAID = { Member("Thaldren", "WARRIOR", "TANK", true), Member("Gorrim", "WARRIOR", "TANK", true), Member("Mirelle", "PRIEST", "HEALER"),
	Member("Sylaen", "DRUID", "HEALER"), Member("Vexa", "ROGUE", "DAMAGER", true), Member("Brannoc", "MAGE", "DAMAGER"), Member("Ulric", "WARLOCK", "NONE"),
	Member("Kael", "HUNTER", "DAMAGER"), Member("Durn", "WARRIOR", "DAMAGER", true), You() }
local RAID_NEEDS = {
	EVERYONE = "Brannoc Durn Emma Gorrim Kael Mirelle Sylaen Thaldren Ulric Vexa",
	TANK = "Gorrim Thaldren",
	HEALER = "Mirelle Sylaen",
	DAMAGER = "Brannoc Durn Emma Kael Ulric Vexa",
	MANA = "Brannoc Emma Kael Mirelle Sylaen Ulric",
	NOT_TANK = "Brannoc Durn Emma Kael Mirelle Sylaen Ulric Vexa",
}

local STYLES = { "Birg", "Frames" }

-- Boot(kind, style, members) -> env, K, ns: you and members in a party or raid, Missing buffs at Top right, on Birg (the Medallions
-- style, with thin-line party rows) or the Frames style.
local function Boot(kind, style, members)
	local env, K, ns = G.New({ setup = H.setup })
	env.SetQuiet(true)
	local list = DeepCopy(members)
	G.SetRoster(env, kind, list, kind == "raid" and list[#list] or You())
	K.Modules.Enable(MODULE)
	env.RunTimers()
	if style == "Frames" then
		K.Options.Write("HudStyle", "style", "frames")
		env.RunTimers()
	elseif kind == "party" then
		write(env, K, "party.line", true)
		assert(H.frame(ns, "party1").parts.line, "Birg's thin-line party rows")
	end
	write(env, K, "reminders.place", "TOPRIGHT")
	return env, K, ns
end

local function Know(env, ids)
	env._known = {}
	for _, id in ipairs(ids) do env._known[id] = true end
	env.FireEvent("SPELLS_CHANGED")
end

-- Showing(env, ns, id) -> the names of the shown members whose frame shows the missing buff, sorted; each must show this buff.
local function Showing(env, ns, id)
	local names = {}
	ns.Unit.ForEach(function(f)
		if f.unit and f:IsVisible() and shown(f) then
			local name = env.UnitName(f.unit)
			eq(icon(f), 100000 + id, name .. "'s missing buff")
			names[#names + 1] = name
		end
	end)
	table.sort(names)
	return table.concat(names, " ")
end

local function Buff(env, unit, ids)
	local own = {}
	for _, id in ipairs(ids) do own[env.C_Spell.GetSpellName(id)] = true end
	env._buffs[unit] = own
	env.FireEvent("UNIT_AURA", unit)
end

-- Every choice of every buff, in a party and a raid, on Birg and Frames.
local checked = 0
for _, kind in ipairs({ "party", "raid" }) do
	for _, style in ipairs(STYLES) do
		local env, K, ns = Boot(kind, style, kind == "raid" and RAID or PARTY)
		local needs = kind == "raid" and RAID_NEEDS or PARTY_NEEDS
		for _, buff in ipairs(BUFFS) do
			local key, at = "reminders." .. buff.key .. "Who", kind .. " on " .. style .. ", " .. buff.key
			Know(env, { buff.id })
			eq(ns.Settings.Get(key), buff.default, at .. ": the default choice")
			eq(Showing(env, ns, buff.id), needs[buff.default], at .. " by default, today's members")
			for _, choice in ipairs(CHOICES) do
				write(env, K, key, choice)
				eq(Showing(env, ns, buff.id), needs[choice], at .. " on " .. choice)
				checked = checked + 1
			end
			write(env, K, key, buff.default)
		end
		noErrors(env, K)
		collectgarbage()
	end
end
eq(checked, 2 * #STYLES * #BUFFS * #CHOICES, "positive control: every choice of every buff judged")

-- With no tank in the group, a buff on Tanks shows on you alone, for each buff.
do
	local env, K, ns = Boot("party", "Birg", { Member("Mirelle", "PRIEST", "HEALER"), Member("Vexa", "ROGUE", "DAMAGER", true) })
	for _, buff in ipairs(BUFFS) do
		Know(env, { buff.id })
		write(env, K, "reminders." .. buff.key .. "Who", "TANK")
		eq(Showing(env, ns, buff.id), "Emma", buff.key .. " on Tanks with no tank in the group")
		write(env, K, "reminders." .. buff.key .. "Who", buff.default)
	end
	noErrors(env, K)
end
collectgarbage()

-- Emma's case: Mark of the Wild on Everyone and Thorns on Tanks, in a party with a tank, a healer and two damage dealers. The tank
-- is checked for both, in the order the buffs sit on the page, and the others for Mark of the Wild only; a role change moves Thorns
-- with no reload, and with no tank it is yours.
for _, style in ipairs(STYLES) do
	local env, K, ns = Boot("party", style, { Member("Thaldren", "WARRIOR", "TANK", true), Member("Mirelle", "PRIEST", "HEALER"),
		Member("Vexa", "ROGUE", "DAMAGER", true), Member("Brannoc", "MAGE", "DAMAGER") })
	local units = { "party1", "party2", "party3", "party4", "player" }
	Know(env, { MARK, THORNS })
	write(env, K, "reminders.thornsWho", "TANK")
	eq(ns.Settings.Get("reminders.wildWho"), "EVERYONE", style .. ": Mark of the Wild on Everyone")
	eq(Showing(env, ns, MARK), "Brannoc Emma Mirelle Thaldren Vexa", style .. ": everyone lacks Mark of the Wild, the tank too")
	for _, unit in ipairs(units) do Buff(env, unit, { MARK }) end
	eq(Showing(env, ns, THORNS), "Thaldren", style .. ": with Mark of the Wild on all, Thorns only on the tank")
	Buff(env, "party1", { THORNS })
	eq(Showing(env, ns, MARK), "Thaldren", style .. ": the tank with Thorns and no Mark of the Wild")
	Buff(env, "party1", { MARK, THORNS })
	eq(Showing(env, ns, THORNS), "", style .. ": the tank with both")

	env._roster.units.party1.role, env._roster.units.party3.role = "DAMAGER", "TANK"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(Showing(env, ns, THORNS), "Vexa", style .. ": the rogue made tank takes Thorns with no reload")
	env._roster.units.party3.role = "DAMAGER"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(Showing(env, ns, THORNS), "Emma", style .. ": with no tank, Thorns on you")
	env._roster.units.party1.role = "TANK"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(Showing(env, ns, THORNS), "", style .. ": the tank back, who has Thorns, and none on you")
	noErrors(env, K)
	collectgarbage()
end

-- A role that reads secret decides no role choice for that member: Mirelle's frame shows Fortitude on Everyone and Mana users, and on
-- no role choice. With no readable tank, whether the group has one is unknown, so a buff on Tanks stays off you.
do
	local env, K, ns = Boot("party", "Birg", PARTY)
	local role = env.UnitGroupRolesAssigned
	env.UnitGroupRolesAssigned = function(unit)
		if env.UnitName(unit) == "Mirelle" then return env.Secret("HEALER") end
		return role(unit)
	end
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	Know(env, { FORTITUDE })
	local unread = { EVERYONE = PARTY_NEEDS.EVERYONE, TANK = "Thaldren", HEALER = "", DAMAGER = "Brannoc Emma Vexa", MANA = PARTY_NEEDS.MANA,
		NOT_TANK = "Brannoc Emma Vexa" }
	for _, choice in ipairs(CHOICES) do
		write(env, K, "reminders.fortitudeWho", choice)
		eq(Showing(env, ns, FORTITUDE), unread[choice], "Mirelle's role secret, Fortitude on " .. choice)
	end
	env._roster.units.party1.role = "DAMAGER"
	write(env, K, "reminders.fortitudeWho", "TANK")
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(Showing(env, ns, FORTITUDE), "", "no readable tank and one role secret: Fortitude on Tanks shows nowhere, not on you")
	env.UnitGroupRolesAssigned = role
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(Showing(env, ns, FORTITUDE), "Emma", "every role readable and no tank: Fortitude on Tanks on you")
	noErrors(env, K)
end
collectgarbage()

-- The preview's healer, a druid on mana, follows the choice.
do
	local env, K = G.New({ setup = H.setup })
	local pv = H.preview(env, K)
	write(env, K, "reminders.place", "TOPLEFT")
	pv:Refresh()
	local healer = pv.partyFrames[2]
	eq(healer.sample.role, "HEALER", "the preview's second party frame")
	local function Sample() return healer.reminder:IsShown() and icon(healer) - 100000 or nil end
	eq(Sample(), FORTITUDE, "the preview's healer lacks Fortitude by default")
	for _, case in ipairs({ { "TANK", MARK }, { "DAMAGER", MARK }, { "HEALER", FORTITUDE }, { "MANA", FORTITUDE }, { "NOT_TANK", FORTITUDE } }) do
		write(env, K, "reminders.fortitudeWho", case[1])
		pv:Refresh()
		eq(Sample(), case[2], "Fortitude on " .. case[1] .. ": the preview's healer")
	end
	write(env, K, "reminders.fortitudeWho", "TANK")
	write(env, K, "reminders.wildWho", "TANK")
	pv:Refresh()
	eq(Sample(), INTELLECT, "Fortitude and Mark of the Wild on Tanks: the preview's healer, on mana, lacks Arcane Intellect")
	noErrors(env, K)
end
collectgarbage()

-- With Missing buffs off, choosing who needs each buff, a role change, a power change and an aura event read nothing: no role, no
-- power type, no spellbook, no aura. The positive control: switched on, the reminders read roles and auras.
do
	local env, K = G.New({ setup = H.setup })
	env.SetQuiet(true)
	G.SetRoster(env, "party", DeepCopy(PARTY), You())
	K.Modules.Enable(MODULE)
	env.RunTimers()
	local counts = { n = 0 }
	local function From()
		for level = 3, 20 do
			local info = debug.getinfo(level, "S")
			if not info then return false end
			if info.source == "@" .. SOURCE then return true end
		end
		return false
	end
	for _, call in ipairs({ { env, "UnitGroupRolesAssigned" }, { env, "UnitPowerType" }, { env, "UnitIsUnit" }, { env.C_SpellBook, "IsSpellKnown" },
		{ env.C_UnitAuras, "GetAuraDataBySpellName" }, { env.C_Secrets, "ShouldAurasBeSecret" } }) do
		local api, name = call[1], call[2]
		local fn = assert(api[name], name)
		api[name] = function(...)
			if From() then counts.n = counts.n + 1 end
			return fn(...)
		end
	end
	for _, buff in ipairs(BUFFS) do
		for _, choice in ipairs(CHOICES) do write(env, K, "reminders." .. buff.key .. "Who", choice) end
	end
	env._roster.units.party1.role = "DAMAGER"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	env.FireEvent("UNIT_DISPLAYPOWER", "party2")
	env.FireEvent("UNIT_AURA", "party2", { isFullUpdate = true })
	env.FireEvent("GROUP_ROSTER_UPDATE")
	env.RunTimers()
	eq(counts.n, 0, "reads by the reminders while Missing buffs is off")
	write(env, K, "reminders.place", "TOPRIGHT")
	assert(counts.n > 0, "positive control: switched on, the reminders read")
	noErrors(env, K)
end
collectgarbage()

-- Draw on first show (AGENTS.md): every tile is laid out while hidden, so a member who becomes eligible later, here a damage
-- dealer made tank with Thorns on Tanks, must draw its spell icon when the tile shows. Quiet mode is off, so the stub tracks a
-- texture anchored while hidden (stubs/wow.lua IsRectValid); the hidden tile's invalid icon is the positive control.
for _, style in ipairs(STYLES) do
	local env, K, ns = G.New({ setup = H.setup })
	G.SetRoster(env, "party", DeepCopy({ Member("Thaldren", "WARRIOR", "TANK", true), Member("Mirelle", "PRIEST", "HEALER"),
		Member("Vexa", "ROGUE", "DAMAGER", true) }), You())
	K.Modules.Enable(MODULE)
	env.RunTimers()
	if style == "Frames" then
		K.Options.Write("HudStyle", "style", "frames")
		env.RunTimers()
	else
		write(env, K, "party.line", true)
	end
	Know(env, { THORNS })
	write(env, K, "reminders.thornsWho", "TANK")
	write(env, K, "reminders.place", "TOPRIGHT")
	local tank, vexa = H.frame(ns, "party1"), H.frame(ns, "party3")
	eq(shown(tank) and tank.reminder.tile.icon:IsRectValid(), true, style .. ": the tank's Thorns icon draws once placed")
	eq(shown(vexa), false, style .. ": no Thorns tile on the rogue")
	eq(vexa.reminder.tile.icon:IsRectValid(), false, style .. ": positive control, the rogue's hidden icon was anchored while hidden")
	env._roster.units.party1.role, env._roster.units.party3.role = "DAMAGER", "TANK"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	eq(shown(vexa), true, style .. ": the rogue made tank shows Thorns")
	eq(vexa.reminder.tile.icon:IsRectValid(), true, style .. ": and its Thorns icon draws (IsRectValid), laid out again as the tile shows")
	noErrors(env, K)
	collectgarbage()
end

-- A choice is read only by the reminders' decision, so writing one lays nothing out: no secure header attribute, no tile layout and
-- no aura event registration, with Missing buffs on or off; on, the tiles still follow it. Missing buff size, a layout setting,
-- is the positive control that the counts see a layout pass.
do
	local env, K, ns = Boot("party", "Birg", PARTY)
	Know(env, { THORNS })
	local header, sets, registers = ns.Headers.party, 0, 0
	local set = header.SetAttribute
	header.SetAttribute = function(self, ...)
		sets = sets + 1
		return set(self, ...)
	end
	ns.Unit.ForEach(function(f)
		local register = f.RegisterUnitEvent
		f.RegisterUnitEvent = function(self, ...)
			registers = registers + 1
			return register(self, ...)
		end
	end)
	local function Layout(key, value)
		sets, registers = 0, 0
		write(env, K, key, value)
		return sets, registers
	end
	local headerSets, auraRegisters = Layout("reminders.size", 16)
	assert(headerSets > 0 and auraRegisters > 0, "positive control: Missing buff size lays out the headers and the tiles, got " .. headerSets .. " and " .. auraRegisters)
	headerSets, auraRegisters = Layout("reminders.thornsWho", "TANK")
	eq(headerSets .. " " .. auraRegisters, "0 0", "party header attributes set and aura events registered by a Who needs it write, Missing buffs on")
	eq(Showing(env, ns, THORNS), "Thaldren", "the tiles follow the choice")
	write(env, K, "reminders.place", "NONE")
	headerSets, auraRegisters = Layout("reminders.thornsWho", "EVERYONE")
	eq(headerSets .. " " .. auraRegisters, "0 0", "party header attributes set and aura events registered by a Who needs it write, Missing buffs off")
	write(env, K, "reminders.place", "TOPRIGHT")
	eq(Showing(env, ns, THORNS), PARTY_NEEDS.EVERYONE, "the choice written while off applies once on")
	noErrors(env, K)
end

print("ok groupframes reminder who: every choice of every buff in party and raid on Birg and Frames, defaults, no tank, Emma's tank and role change, secret roles, the preview, off, first show, a choice write lays nothing out")
