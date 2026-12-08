-- test-settings-effect-groupframes-class-first-rows.lua: Sort by class first, Sort by class first in, the class order, Own party class order and the party class order show and take input only where they can change the frames' order, measured by live writes on a party and a raid of ten under every Sort by; Sort by class first greys only while on, so a player is never kept from switching it on.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local MODULE = "GroupFrames"
local TARGETS = { "BOTH", "PARTY", "RAID" }
local PARTY_SORTS = { INDEX = { sortBy = "INDEX" }, NAME = { sortBy = "NAME" }, ROLE = { sortBy = "ROLE" } }
local RAID_SORTS = {
	SIDE = { sortBy = "GROUP", merge = false }, MERGED = { sortBy = "GROUP", merge = true },
	ROLE = { sortBy = "ROLE", merge = false }, CLASS = { sortBy = "CLASS", merge = false },
}

local function Sorted(map)
	local out = {}
	for name in pairs(map) do out[#out + 1] = name end
	table.sort(out)
	return out
end

local function Write(env, K, key, value)
	K.Options.Write(MODULE, key, value)
	env.RunTimers()
end

local function Order(env) return table.concat(E.Order(env), "|") end

-- Changes(env, K, change) -> whether writing change's key to its value reorders a shown header; the key goes back after.
local function Changes(env, K, change)
	local before = Order(env)
	Write(env, K, change.key, change.on)
	local after = Order(env)
	Write(env, K, change.key, change.off)
	return before ~= after
end

-- Measure(env, K, kind, sorts, change) -> for each Sort by: whether change reorders the frames with class first off,
-- and, with class first in Both and in the other kind only, whether class first does and, with it on, whether change
-- does. Class first starts and ends off.
local function Measure(env, K, kind, sorts, change)
	local out = {}
	for _, name in ipairs(Sorted(sorts)) do
		for setting, value in pairs(sorts[name]) do Write(env, K, kind .. "." .. setting, value) end
		out[name] = { other = Changes(env, K, change) }
		for _, target in ipairs({ "BOTH", kind == "party" and "RAID" or "PARTY" }) do
			Write(env, K, "sort.classFirstIn", target)
			local before = Order(env)
			Write(env, K, "sort.classFirst", true)
			out[name][target] = { first = Order(env) ~= before, other = Changes(env, K, change) }
			Write(env, K, "sort.classFirst", false)
		end
	end
	return out
end

-- The party's class order starts with the druid, so class first would put Sylaen ahead of Mirelle, both healers, even
-- under Sort by Role; Own party class order keeps the warrior first.
local partyEnv, partyK = E.Boot("party", E.SortParty())(Effect.FreshSaved(E.Profile("frames", { sort = { class1 = "DRUID" } })))
local party = Measure(partyEnv, partyK, "party", PARTY_SORTS, { key = "sort.partyOwn", on = true, off = false })
-- In SortRaid every group holds classes out of class order, so class first or a new first class reorders a group.
local env, K = E.Boot("raid", E.SortRaid())(Effect.FreshSaved(E.Profile("frames")))
local raid = Measure(env, K, "raid", RAID_SORTS, { key = "sort.class1", on = "DRUID", off = "WARRIOR" })

local problems = {}
local function Expect(ok, text)
	if not ok then problems[#problems + 1] = text end
end
-- Positive controls: the measure sees class first, Own party class order and the class order act where the headers
-- sort by class.
Expect(party.INDEX.BOTH.first and party.NAME.BOTH.first, "positive control: class first reorders no party")
Expect(party.INDEX.BOTH.other, "positive control: Own party class order reorders no party")
Expect(raid.SIDE.BOTH.first and raid.SIDE.BOTH.other and raid.CLASS.other, "positive control: class first or the class order reorders no raid")

-- Sort by class first in names the kinds it sorts: a target that names the kind reads as Both did, any other as the
-- other kind did.
local function For(measured, kind, target)
	return measured[(target == "BOTH" or target == kind:upper()) and "BOTH" or (kind == "party" and "RAID" or "PARTY")]
end

-- The rows read the saved settings as the settings window does; each combination is set there and every row judged.
local saved = K.Store.Module(MODULE)
local rows = {}
for _, entry in ipairs(Effect.Rows(K, MODULE)) do rows[entry.row.key] = entry end
local function Want(key, want, context)
	local got = Effect.Shown(K, MODULE, rows[key])
	Expect(got == want, context .. ": " .. key .. " is " .. got .. ", not " .. want)
end

local checked = 0
for _, partySort in ipairs(Sorted(PARTY_SORTS)) do
	for _, raidSort in ipairs(Sorted(RAID_SORTS)) do
		local anyTarget = false
		for _, target in ipairs(TARGETS) do anyTarget = anyTarget or For(party[partySort], "party", target).first or For(raid[raidSort], "raid", target).first end
		for _, target in ipairs(TARGETS) do
			for _, first in ipairs({ false, true }) do
				for _, own in ipairs({ false, true }) do
					for name, value in pairs(PARTY_SORTS[partySort]) do saved.party[name] = value end
					for name, value in pairs(RAID_SORTS[raidSort]) do saved.raid[name] = value end
					saved.sort.classFirstIn, saved.sort.classFirst, saved.sort.partyOwn = target, first, own
					local context = ("party %s, raid %s, class first %s in %s, own party order %s"):format(partySort, raidSort, tostring(first), target, tostring(own))
					local p, r = For(party[partySort], "party", target), For(raid[raidSort], "raid", target)
					-- Greyed by what the sorts allow, never by its own value: a row that greys only in the value just written
					-- cannot be written back (Codex round 1 #22, both kinds sorted by Role).
					Want("sort.classFirst", anyTarget and "shown" or "disabled", context)
					Want("sort.classFirstIn", not first and "hidden" or anyTarget and "shown" or "disabled", context)
					local order = first and (p.first and not own or r.other) or raid[raidSort].other
					for i = 1, #E.CLASSES do Want("sort.class" .. i, order and "shown" or "hidden", context) end
					local ownActs = first and p.other
					Want("sort.partyOwn", ownActs and "shown" or "hidden", context)
					for i = 1, #E.CLASSES do Want("sort.partyClass" .. i, ownActs and own and "shown" or "hidden", context) end
					checked = checked + 1
				end
			end
		end
	end
end
assert(checked == 144, "positive control: " .. checked .. " of 144 settings checked")
local shown = {}
for i = 1, math.min(#problems, 12) do shown[i] = problems[i] end
assert(#problems == 0, #problems .. " problems, first " .. #shown .. ":\n  " .. table.concat(shown, "\n  "))
print("group frames class order rows follow what sorts ok (" .. checked .. " settings)")
