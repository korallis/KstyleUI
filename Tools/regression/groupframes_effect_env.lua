-- groupframes_effect_env.lua: the group frames' settings effect scenarios: a fresh load from saved data with a party or a raid of mixed groups, classes and roles, and one Effect.Judge spec per family and context.
local G = dofile("Tools/regression/group_env.lua")
local A = dofile("Tools/regression/auras_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local E = { G = G, Effect = Effect, MODULE = "GroupFrames" }

local FOLDER = "KstyleUI_GroupFrames"
-- The class order group_env.lua gives CLASS_SORT_ORDER, so the default sort.class and sort.partyClass lists.
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
E.CLASSES = CLASSES
local ROLES = { WARRIOR = "TANK", PALADIN = "HEALER", PRIEST = "HEALER", SHAMAN = "HEALER", DRUID = "HEALER" }
local YOU = { name = "Tester", class = "HUNTER", role = "DAMAGER" }
E.STYLES = { "medallions", "frames" }

local function Member(i, class, group)
	return { name = "Raider" .. i, class = class, role = ROLES[class] or "DAMAGER", group = group, health = 40 + (i * 7) % 60, maxHealth = 100 }
end

-- Raid(n) -> n members dealt round all eight groups, so every group has someone from eight players up, with the nine
-- classes in turn and each class's usual role.
function E.Raid(n)
	local out = {}
	for i = 1, n do out[i] = Member(i, CLASSES[(i - 1) % #CLASSES + 1], (i - 1) % 8 + 1) end
	return out
end

-- SortRaid() -> ten players in groups 1 and 2, out of class order: group 1 holds the classes at the odd places of the
-- class order and group 2 the even ones and a second warrior, so group 2 holds the first two classes and a class
-- swapped with the first place passes someone there.
function E.SortRaid()
	local out = {}
	for i, class in ipairs({ "DRUID", "PRIEST", "WARRIOR", "MAGE", "HUNTER", "WARLOCK", "PALADIN", "SHAMAN", "WARRIOR", "ROGUE" }) do
		out[i] = Member(i, class, i <= 5 and 1 or 2)
	end
	return out
end

-- Party() -> four members besides you (a hunter), in an order no class sort keeps.
function E.Party()
	return {
		{ name = "Mirelle", class = "PRIEST", role = "HEALER", health = 70, maxHealth = 100 },
		{ name = "Thaldren", class = "WARRIOR", role = "TANK", health = 50, maxHealth = 100 },
		{ name = "Kragar", class = "SHAMAN", role = "DAMAGER", health = 90, maxHealth = 100 },
		{ name = "Sylaen", class = "DRUID", role = "HEALER", health = 80, maxHealth = 100 },
	}
end

-- Profile(style, own) -> saved sections: the HUD style and the group frames on with own's settings.
function E.Profile(style, own)
	local frames = own and G.CoreEnv.DeepCopy(own) or {}
	frames.enabled = true
	return { HudStyle = { style = style }, GroupFrames = frames }
end

-- FoughtOnce(env, K): the core's combat queue makes its event frame (Core/Combat.lua, Core/Events.lua) the first time it
-- holds work and keeps it. That frame has no size and nothing in it, so the game draws nothing for it, but the snapshot
-- counts every shown frame; after one fight every load has it, and a write in combat adds no line a fresh load lacks.
local function FoughtOnce(env, K)
	env.SetCombat(true)
	K.Combat.Queue(env.RunStateDrivers)
	env.SetCombat(false)
end

-- GameDefaultsFromBirth(env): a new frame's alpha is 1 in the game (GetAlpha) and a new status bar fills from the left
-- (SetReverseFill false), so a later SetAlpha(1) or SetReverseFill(false) draws nothing new. The stub keeps no state
-- until a setter runs, so a frame a live apply sets back to the default and a fresh load never touches (Medallions'
-- debuff clip, a health bar after Missing health is switched off) would read as a change the player cannot see. Each
-- frame starts with the state the game gives it.
local function GameDefaultsFromBirth(env)
	local create = env.CreateFrame
	env.CreateFrame = function(kind, ...)
		local frame = create(kind, ...)
		frame:SetAlpha(1)
		if kind == "StatusBar" then frame:SetReverseFill(false) end
		return frame
	end
end

-- Boot(kind, members, opts) -> boot(saved) for Effect.Judge, returning env, K and the module's ns: a fresh load from saved data with the group frames on,
-- then the roster joins, as a player who logs in and is invited, and one fight comes and goes. opts.setup adds client
-- APIs before the addon loads; opts.you is your own unit's member (a hunter by default).
function E.Boot(kind, members, opts)
	opts = opts or {}
	return function(saved)
		local env, K, ns = G.New({ saved = saved, setup = function(e)
			e.SetCallLog(false)
			GameDefaultsFromBirth(e)
			if opts.setup then opts.setup(e) end
		end })
		G.SetRoster(env, kind, G.CoreEnv.DeepCopy(members), G.CoreEnv.DeepCopy(opts.you or YOU))
		FoughtOnce(env, K)
		env.RunTimers()
		return env, K, ns
	end
end

local function Frames(env)
	local out = {}
	env._addons[FOLDER].Unit.ForEach(function(f)
		if f.unit and f:IsVisible() then out[#out + 1] = f end
	end)
	return out
end

-- Judge(spec) judges one family in one context, reading alpha and points as the game resolves them: the headers' pooled
-- buttons swap units whenever the roster or the order changes.
local function Judge(spec)
	spec.module = E.MODULE
	return Effect.Judge(spec)
end

-- Order(env) -> one line per shown group header: its members' names in the order the header lays them out, child 1
-- first. A snapshot line carries no sibling index, so a re-sort that swaps members between buttons would read as no
-- change; this is the order the player sees.
local function Order(env)
	local out = {}
	env._addons[FOLDER].Headers.All(function(header)
		if header:IsVisible() then
			local names = {}
			for i, unit in ipairs(G.Shown(header)) do names[i] = (env.UnitName(unit)) end
			out[#out + 1] = "order: " .. table.concat(names, ",")
		end
	end)
	return out
end

E.Order = Order

-- Check(results, candidates, done) prints the report lines when asked, fails on every problem and on a candidate no
-- context judged, and prints done.
function E.Check(results, candidates, done, extra)
	Effect.Print(results)
	local problems = Effect.Covered(results, candidates)
	for _, text in ipairs(extra or {}) do problems[#problems + 1] = text end
	Effect.Assert(results, problems)
	print(done)
end

-- Hidden(result, key, problems): adds a problem unless the key's row was hidden in the result's context.
function E.Hidden(result, key, problems)
	local verdict = result.keys[key]
	local shown = verdict and verdict.shown or "not judged"
	if shown ~= "hidden" then problems[#problems + 1] = result.label .. ": " .. key .. " is " .. shown .. ", but no ring can stand there" end
end

function E.Keys(prefix, from, to)
	local out = {}
	for i = from, to do out[#out + 1] = prefix .. i end
	return out
end

-- Groups(style, sortBy, label): each Show group row in a raid of ten over all eight groups. Raid spacing is the control.
function E.Groups(style, sortBy, label)
	return Judge({
		label = "raid of 10, " .. label .. ", under " .. style, boot = E.Boot("raid", E.Raid(10)),
		profile = E.Profile(style, { raid = { sortBy = sortBy } }),
		control = "raid.spacing", keys = E.Keys("groups.show", 1, 8), combat = true, observe = Order,
	})
end

E.CLASS_ROWS = E.Keys("sort.class", 1, 9)
E.PARTY_CLASS_ROWS = E.Keys("sort.partyClass", 1, 9)

local function With(list, ...)
	local out = { ... }
	for _, key in ipairs(list) do out[#out + 1] = key end
	return out
end

-- SortParty() -> four members besides you (a hunter), out of class order, with the classes at the first two places of
-- the class order among them, so a class swapped with the first place passes someone on screen.
function E.SortParty()
	return {
		{ name = "Mirelle", class = "PALADIN", role = "HEALER", health = 70, maxHealth = 100 },
		{ name = "Thaldren", class = "WARRIOR", role = "TANK", health = 50, maxHealth = 100 },
		{ name = "Kragar", class = "SHAMAN", role = "DAMAGER", health = 90, maxHealth = 100 },
		{ name = "Sylaen", class = "DRUID", role = "HEALER", health = 80, maxHealth = 100 },
	}
end

-- Swap(list) -> values for Effect.Judge: one pick per place of a class order, the class in the list's first place (the
-- second, for the first place). Picking it swaps the two places, and the rosters above hold both first classes in one
-- group, so the swap passes someone on screen; one change is enough for a list of choices, and a re-sort costs a
-- secure apply per write.
local function Swap(list)
	return function(row, current, key)
		if not key:find("^sort%.%a*[cC]lass%d$") then return Effect.Values(row, current) end
		return { key:match("(%d)$") == "1" and list[2] or list[1] }
	end
end

-- PartyClassFirst(style): class first on party frames, where it applies and the class order. Party Sort by is the
-- control.
function E.PartyClassFirst(style)
	return Judge({
		label = "party, class first, under " .. style, boot = E.Boot("party", E.SortParty()),
		profile = E.Profile(style, { sort = { classFirst = true } }),
		control = "party.sortBy", keys = With(E.CLASS_ROWS, "sort.classFirst", "sort.classFirstIn"), values = Swap(CLASSES),
		combat = true, observe = Order,
	})
end

-- PartyOwn(style): a party class order of its own, with the paladin and the warrior swapped against the shared order so
-- switching it off reorders the party, and each of its places. Party Sort by is the control.
function E.PartyOwn(style)
	local own = { "PALADIN", "WARRIOR" }
	for i = 3, #CLASSES do own[i] = CLASSES[i] end
	return Judge({
		label = "party, its own class order, under " .. style, boot = E.Boot("party", E.SortParty()),
		profile = E.Profile(style, { sort = { classFirst = true, partyOwn = true, partyClass1 = own[1], partyClass2 = own[2] } }),
		control = "party.sortBy", keys = With(E.PARTY_CLASS_ROWS, "sort.partyOwn"), values = Swap(own), combat = true, observe = Order,
	})
end

-- RaidSort(style, sortBy, keys): with groups side by side and class first on, class first itself, where it applies
-- and the class order; with Sort by Class, the class order alone. keys picks the rows one file judges. Raid Sort by is
-- the control.
function E.RaidSort(style, sortBy, keys)
	local grouped = sortBy == "GROUP"
	return Judge({
		label = "raid of 10, " .. (grouped and "groups side by side, class first" or "sorted by class") .. ", under " .. style,
		boot = E.Boot("raid", E.SortRaid()),
		profile = E.Profile(style, { raid = { sortBy = sortBy }, sort = { classFirst = grouped } }),
		control = "raid.sortBy", keys = keys, values = Swap(CLASSES), combat = true, observe = Order,
	})
end

local BRACKETS = {
	small = { members = 10, label = "raid of 10, larger frames", control = "auto.size" },
	custom = { members = 20, label = "raid of 20, own size from 15", control = "raid.width", auto = { customLeast = 15 } },
	large = { members = 30, label = "raid of 30, compact frames", control = "auto.size" },
}

-- AutoKeys(size, parts) -> the rows of one raid size: auto.<size>Width, Height, X and Y, or the parts named.
function E.AutoKeys(size, parts)
	local keys = {}
	for _, part in ipairs(parts or { "Width", "Height", "X", "Y" }) do keys[#keys + 1] = "auto." .. size .. part end
	return keys
end

-- Auto(style, size, keys): a raid in the size's bracket and that size's rows in keys. Size by raid size is the control
-- where the bracket changes the frames by itself; an own size changes nothing until a value is set, so raid frame width
-- is its control.
function E.Auto(style, size, keys)
	local bracket = BRACKETS[size]
	return Judge({
		label = bracket.label .. ", under " .. style, boot = E.Boot("raid", E.Raid(bracket.members)),
		profile = E.Profile(style, { auto = bracket.auto }), control = bracket.control, keys = keys, combat = true,
	})
end

local DEBUFF_GROUPS = { "boss", "important", "dispels", "debuffs" }

-- Debuffed(env): each member carries a debuff of each kind the row sorts (the engine files them into its groups) and a
-- harmful aura the boss glow slot takes.
local function Debuffed(env)
	for _, f in ipairs(Frames(env)) do
		local container = f.auras
		for _, key in ipairs(DEBUFF_GROUPS) do
			if container and container._groups[key] then A.Assign(env, container, key, 1) end
		end
		G.Auras(env, f.unit, { { id = 6788, icon = 135940, harmful = true } })
	end
end

-- RowOrder(env) -> one line per member: the order of the debuff row's groups that show, by the layout index the engine
-- lays them out by (AuraContainer flow layout); the stub keeps the index on the group, not as frame points. A group
-- shows only while enabled: the engine draws none of a disabled group's auras, whatever its layout.
local function RowOrder(env)
	local out = {}
	for _, f in ipairs(Frames(env)) do
		local container, shown = f.auras, {}
		for _, key in ipairs(DEBUFF_GROUPS) do
			local group = container and container._groups[key]
			if group and group.enabled and #group.active > 0 then shown[#shown + 1] = group end
		end
		table.sort(shown, function(a, b) return (a.layout and a.layout.layoutIndex or 0) < (b.layout and b.layout.layoutIndex or 0) end)
		local keys = {}
		for i, group in ipairs(shown) do keys[i] = group.key end
		out[#out + 1] = "debuff row " .. f.unit .. ": " .. table.concat(keys, ",")
	end
	return out
end

local function IsPlace(key)
	return key:find("^auras%.priority%d$") ~= nil
end

-- PrioritySpec(style, kind, own) -> the spec Priority judges, loading own as the saved group frame settings.
local function PrioritySpec(style, kind, own)
	local raid = kind == "raid"
	return {
		module = E.MODULE,
		label = (raid and "raid of 10" or "party") .. ", debuffs of every kind, under " .. style,
		boot = raid and E.Boot("raid", E.Raid(10)) or E.Boot("party", E.Party()),
		profile = E.Profile(style, own), show = Debuffed, observe = RowOrder,
		control = "auras.glow", keys = E.Keys("auras.priority", 1, 4),
		values = function(row, current, key)
			if IsPlace(key) then return {} end
			return Effect.Values(row, current)
		end,
		extra = function(key, row, current)
			if IsPlace(key) then return Effect.Values(row, current) end
		end,
	}
end

-- Priority(style, kind): the four debuff priority places on party or raid frames, with debuffs of every kind up. Every
-- other kind a player picks at a place must reorder the row: the four places list four kinds, so a pick is never a
-- repeat that changes nothing. The glow on boss and important debuffs is the control.
function E.Priority(style, kind)
	return Effect.Judge(PrioritySpec(style, kind))
end

-- PriorityIconsOff(style, kind) -> results: the same with Debuff icons off. The glow still marks boss and important
-- debuffs, but no debuff row is drawn for the places to order, so each place must not take input and must change
-- nothing (Codex round 2 #10 to #13).
function E.PriorityIconsOff(style, kind)
	local spec = PrioritySpec(style, kind, { auras = { enabled = false } })
	spec.label = spec.label .. ", Debuff icons off"
	return Effect.Exact(spec)
end

local BLESSINGS = { [19740] = "Blessing of Might", [25782] = "Greater Blessing of Might", [19742] = "Blessing of Wisdom",
	[25894] = "Greater Blessing of Wisdom", [20217] = "Blessing of Kings", [25898] = "Greater Blessing of Kings" }
local KNOWN = { [19740] = true, [19742] = true, [20217] = true }

-- Paladin(env): you know Blessing of Might, Wisdom and Kings and no other buff, nobody carries one, and the game hides
-- no aura (C_SpellBook.IsSpellKnown, C_Spell.GetSpellName and GetSpellTexture, C_UnitAuras.GetAuraDataBySpellName and
-- C_Secrets.ShouldSpellAuraBeSecret, as KstyleUI_GroupFrames/README.md cites them at the pinned commit).
local function Paladin(env)
	env.C_SpellBook = { IsSpellKnown = function(id) return KNOWN[id] == true end }
	env.C_Spell = env.C_Spell or {}
	env.C_Spell.GetSpellName = function(id) return BLESSINGS[id] end
	env.C_Spell.GetSpellTexture = function(id) return 100000 + id end
	env.C_Secrets.ShouldSpellAuraBeSecret = function() return false end
	env.C_UnitAuras = env.C_UnitAuras or {}
	env.C_UnitAuras.GetAuraDataBySpellName = function() return nil end
end

local REMINDERS = { place = "TOPRIGHT", tankBlessing = "KINGS", healerBlessing = "WISDOM", damageBlessing = "MIGHT" }
local PARTY_CLASSES = { "PALADIN", "PRIEST", "WARRIOR", "SHAMAN", "DRUID" }

-- Bless(style, kind, keys): you are a paladin with a blessing chosen for each role, and each class's own blessing row
-- on the members of that class (or the rows in keys): in a raid of ten all nine classes, in a party yours and your four
-- members'. The healers' blessing is the control: Missing buff size cannot be, as the icon never passes the health
-- bar's height, which on party frames is under its smallest size.
function E.Bless(style, kind, keys)
	local raid = kind == "raid"
	if not keys then
		keys = {}
		for _, class in ipairs(raid and CLASSES or PARTY_CLASSES) do keys[#keys + 1] = "reminders.bless" .. class end
	end
	local boot = E.Boot(kind, raid and E.Raid(10) or E.Party(), { setup = Paladin, you = { name = "Tester", class = "PALADIN", role = "HEALER" } })
	return Judge({
		label = (raid and "raid of 10" or "party") .. ", a paladin's missing blessings, under " .. style, boot = boot,
		profile = E.Profile(style, { reminders = REMINDERS }), control = "reminders.healerBlessing", keys = keys,
	})
end

local CLASS_BUFFS = { fortitude = 1243, wild = 1126, intellect = 1459, spirit = 14752, thorns = 467, salvation = 1038 }
local CLASS_BUFF_NAMES = { [1243] = "Power Word: Fortitude", [21562] = "Prayer of Fortitude", [1126] = "Mark of the Wild", [21849] = "Gift of the Wild",
	[1459] = "Arcane Intellect", [23028] = "Arcane Brilliance", [14752] = "Divine Spirit", [27681] = "Prayer of Spirit", [467] = "Thorns",
	[1038] = "Blessing of Salvation", [25895] = "Greater Blessing of Salvation" }
local NOT_MANA = { WARRIOR = { 1, "RAGE" }, ROGUE = { 3, "ENERGY" } }

-- Caster(buff) -> a setup where you know this one class buff and no other, nobody carries it, the game hides no aura, and
-- warriors and rogues are not on mana (UnitPowerType), as KstyleUI_GroupFrames/README.md cites each API at the pinned commit.
local function Caster(buff)
	local id = CLASS_BUFFS[buff]
	return function(env)
		env.C_SpellBook = { IsSpellKnown = function(spell) return spell == id end }
		env.C_Spell = env.C_Spell or {}
		env.C_Spell.GetSpellName = function(spell) return CLASS_BUFF_NAMES[spell] end
		env.C_Spell.GetSpellTexture = function(spell) return 100000 + spell end
		env.C_Secrets.ShouldSpellAuraBeSecret = function() return false end
		env.C_UnitAuras = env.C_UnitAuras or {}
		env.C_UnitAuras.GetAuraDataBySpellName = function() return nil end
		local power = env.UnitPowerType
		env.UnitPowerType = function(unit)
			local own = NOT_MANA[select(2, env.UnitClass(unit))]
			if own then return own[1], own[2] end
			return power(unit)
		end
	end
end

-- A party where every Who needs it choice picks other members: a warrior tank, a priest healer, a rogue not on mana, a mage
-- with no role, and you, a hunter.
local WHO_PARTY = {
	{ name = "Mirelle", class = "PRIEST", role = "HEALER", health = 70, maxHealth = 100 },
	{ name = "Thaldren", class = "WARRIOR", role = "TANK", health = 50, maxHealth = 100 },
	{ name = "Vexa", class = "ROGUE", role = "DAMAGER", health = 90, maxHealth = 100 },
	{ name = "Brannoc", class = "MAGE", role = "NONE", health = 80, maxHealth = 100 },
}

local function WhoSpec(style, buff, switched)
	return {
		module = E.MODULE, label = "party, " .. buff .. (switched and " missing" or " switched off") .. ", under " .. style,
		boot = E.Boot("party", WHO_PARTY, { setup = Caster(buff) }),
		profile = E.Profile(style, { reminders = { place = "TOPRIGHT", [buff] = switched } }), control = "reminders." .. buff,
		keys = { "reminders." .. buff .. "Who" },
	}
end

-- Who(style, buff): you know one class buff and nobody in the party carries it; its Who needs it row must move the missing
-- buff to other members, live and from a fresh load. Its own switch is the control.
function E.Who(style, buff)
	return Effect.Judge(WhoSpec(style, buff, true))
end

-- WhoOff(style, buff): the same with the buff's switch saved off; its Who needs it row must hide and change nothing.
function E.WhoOff(style, buff)
	return Effect.Inert(WhoSpec(style, buff, false))
end

-- Range(style, readable): party frames with Thaldren out of range of a completed range check, Readable names and numbers
-- on or off; each keeps its own Out of range opacity. Fade out of range is the control.
function E.Range(style, readable)
	local members = E.Party()
	members[2].inRange = false
	return Judge({
		label = "party, a member out of range, Readable names and numbers " .. (readable and "on" or "off") .. ", under " .. style,
		boot = E.Boot("party", members), profile = E.Profile(style, { readable = { text = readable } }), control = "range.fade",
		keys = { readable and "range.alphaReadable" or "range.alpha" },
	})
end

-- Manager(style): the game's raid manager in a raid of ten. Hide Blizzard raid frames is the control.
-- RoleRing(style, kind, portrait): Role rings on party frames with portraits saved on or off, or on a raid of ten. On
-- Frames the saved look mark says Frames turned portraits off when picked, so a load leaves the player's later choice
-- alone (Core/HudStyle.lua Look). The ring stands in the portrait's place, so it can draw only on party frames with portraits
-- on, where Class and level, shown by the same rule, is the control; frame width is the control elsewhere.
function E.RoleRing(style, kind, portrait)
	local party = kind == "party"
	local profile = E.Profile(style, party and { party = { portrait = portrait } } or nil)
	if party and style == "frames" then profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true } end
	return Judge({
		label = (party and ("party, portraits " .. (portrait and "on" or "off")) or "raid of 10") .. ", under " .. style,
		boot = party and E.Boot("party", E.Party()) or E.Boot("raid", E.Raid(10)), profile = profile,
		control = party and portrait and "party.classLine" or kind .. ".width", keys = { kind .. ".roleRing" },
	})
end

-- RingOpacity(style, portrait): Ring opacity on party frames with role rings saved on and portraits saved on or off.
-- A role ring needs the portrait's place, so off medallion discs the row can act only with portraits on.
function E.RingOpacity(style, portrait)
	local profile = E.Profile(style, { party = { portrait = portrait, roleRing = true } })
	if style == "frames" then profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true } end
	return Judge({
		label = "party with role rings, portraits " .. (portrait and "on" or "off") .. ", under " .. style,
		boot = E.Boot("party", E.Party()), profile = profile, control = "party.width", keys = { "party.portraitRingAlpha" },
	})
end

-- BlizzardRaid(env) -> whether the game's raid frames and raid manager are up. The stub makes neither's art: the
-- manager's only XML texture names no file and the container sizes to raid frames the stub does not make, so the
-- frames are judged by whether they are up, as test-groupframes-blizzard-raid.lua proves the player sees them.
local function BlizzardRaid(env)
	local out = {}
	for _, name in ipairs({ "CompactRaidFrameContainer", "CompactRaidFrameManager" }) do
		out[#out + 1] = name .. (env[name]:IsVisible() and " up" or " off screen")
	end
	return out
end

function E.Manager(style)
	return Judge({
		label = "raid of 10, the game's raid manager, under " .. style, boot = E.Boot("raid", E.Raid(10)),
		profile = E.Profile(style), control = "blizzard.raid", keys = { "blizzard.keepManager" }, observe = BlizzardRaid,
	})
end

return E
