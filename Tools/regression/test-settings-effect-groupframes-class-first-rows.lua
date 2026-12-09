-- test-settings-effect-groupframes-class-first-rows.lua: Sort by class first, Sort by class first in, the class order, Own party class order and the party class order show and take input only where they can change the frames' order, measured by live writes on a party and a raid of ten under every Sort by and scope; Sort by class first greys, in either value, unless Sort by class first in names a kind that would sort, and the scope row shows while that alone greys it, so a player can pick a scope that sorts and then switch class first on (Codex round 2 #9). A Sort by saved as FrameSort while FrameSort is not loaded sorts by its fallback, and the rows follow that fallback (round 4 G1).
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
					-- Greyed unless switching it on reorders a kind the saved scope names, never by its own value: a row that
					-- greys only in the value just written cannot be written back (Codex round 1 #22), and one that a scope
					-- leaving out every kind that can sort lets switch on sorts nothing (Codex round 2 #9).
					Want("sort.classFirst", (p.first or r.first) and "shown" or "disabled", context)
					-- The scope shows while class first is on, and while the scope alone greys class first, so a scope that
					-- sorts can be picked; it greys while no scope sorts.
					local scoped = first or not (p.first or r.first) and anyTarget
					Want("sort.classFirstIn", not scoped and "hidden" or anyTarget and "shown" or "disabled", context)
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

-- Through the settings control, with each kind able to sort on its own: a scope naming only the other kind greys class
-- first and leaves the scope row to pick, picking the kind's own scope lets class first switch on, which reorders that
-- kind, and switching it off restores the order (Codex round 2 #9).
local function Journey(load, kit, kind, own, other)
	local entries = {}
	for _, entry in ipairs(Effect.Rows(kit, MODULE)) do entries[entry.row.key] = entry end
	local function State(key) return Effect.Shown(kit, MODULE, entries[key]) end
	Write(load, kit, own[1], own[2])
	Write(load, kit, other[1], other[2])
	Write(load, kit, "sort.classFirst", false)
	local elsewhere = kind == "party" and "RAID" or "PARTY"
	Write(load, kit, "sort.classFirstIn", elsewhere)
	local context = kind .. " alone can sort, scope " .. elsewhere .. ": "
	Expect(State("sort.classFirst") == "disabled", context .. "class first is " .. State("sort.classFirst") .. ", not greyed")
	Expect(State("sort.classFirstIn") == "shown", context .. "the scope row is " .. State("sort.classFirstIn") .. ", not shown to pick")
	Write(load, kit, "sort.classFirstIn", kind:upper())
	Expect(State("sort.classFirst") == "shown", kind .. " picked: class first is " .. State("sort.classFirst") .. ", not shown")
	local before = Order(load)
	Write(load, kit, "sort.classFirst", true)
	Expect(Order(load) ~= before, kind .. " picked: class first switched on leaves the " .. kind .. " order as it was")
	Write(load, kit, "sort.classFirst", false)
	Expect(Order(load) == before, kind .. " picked: class first switched off does not restore the order")
end
Journey(partyEnv, partyK, "party", { "party.sortBy", "INDEX" }, { "raid.sortBy", "ROLE" })
Journey(env, K, "raid", { "raid.sortBy", "GROUP" }, { "party.sortBy", "ROLE" })

-- SavedFrameSort(load, kit, kind, setup, change): with FrameSort not loaded, a Sort by saved as FrameSort sorts by its
-- fallback, the value Settings.Get reads (group order for the party, groups side by side for the raid), so class first
-- sorts that kind. With the scope naming only this kind and the other kind on Role, Sort by class first shows and
-- switching it on reorders the kind; then the scope, Class 1 and change's row show and change reorders it (round 4 G1).
local function SavedFrameSort(load, kit, kind, setup, change)
	local entries = {}
	for _, entry in ipairs(Effect.Rows(kit, MODULE)) do entries[entry.row.key] = entry end
	local function State(key) return Effect.Shown(kit, MODULE, entries[key]) end
	for _, write in ipairs(setup) do Write(load, kit, write[1], write[2]) end
	Write(load, kit, "sort.classFirst", false)
	Write(load, kit, "sort.classFirstIn", kind:upper())
	Write(load, kit, change.key, change.off)
	Write(load, kit, kind .. ".sortBy", "FRAMESORT")
	local context = kind .. " saved as FrameSort without FrameSort: "
	Expect(State("sort.classFirst") == "shown", context .. "Sort by class first is " .. State("sort.classFirst") .. ", not shown")
	local before = Order(load)
	Write(load, kit, "sort.classFirst", true)
	Expect(Order(load) ~= before, context .. "positive control: class first switched on leaves the order as it was")
	local acting = { "sort.classFirstIn", "sort.class1" }
	if change.key ~= acting[2] then acting[3] = change.key end
	for _, key in ipairs(acting) do
		Expect(State(key) == "shown", context .. "with class first on, " .. key .. " is " .. State(key) .. ", not shown")
	end
	Expect(Changes(load, kit, change), context .. "positive control: " .. change.key .. " leaves the order as it was")
	Write(load, kit, "sort.classFirst", false)
	Expect(Order(load) == before, context .. "class first switched off does not restore the order")
end
SavedFrameSort(partyEnv, partyK, "party", { { "raid.sortBy", "ROLE" } }, { key = "sort.partyOwn", on = true, off = false })
SavedFrameSort(env, K, "raid", { { "party.sortBy", "ROLE" }, { "raid.merge", false } }, { key = "sort.class1", on = "DRUID", off = "WARRIOR" })
local shown = {}
for i = 1, math.min(#problems, 12) do shown[i] = problems[i] end
assert(#problems == 0, #problems .. " problems, first " .. #shown .. ":\n  " .. table.concat(shown, "\n  "))
print("group frames class order rows follow what sorts ok (" .. checked .. " settings)")
