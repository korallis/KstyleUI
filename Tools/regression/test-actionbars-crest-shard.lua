-- test-actionbars-crest-shard.lua: the warlock's soul shard (KstyleUI_ActionBars/SlabOrb.lua's WARLOCK row). The orb plan's fifth piece gives the warlock its own centrepiece in the crest's opening, as detailed as the mage's orb, lit by each tree's own stacks, charges or window: Affliction's fire fills as Amplify Curse returns, and Amplify Curse waiting and Shadow Trance light inside it; Demonology's fills with Decimation's window; Destruction's two halves fill with Apocalypse's Flame and Shadow, each on its own time. Before a tree's spell is learned the shard holds Death Coil, else Shadow Bolt. The global cooldown alone leaves the fire full and a return flares once. The rail and the cooldown row leave the shard's spell out and no crown rises for it, the shard steps aside when switched off or under Frames and, switched while restricted, hands over in one step once the restriction lifts; only the current tree's sheets load, secret auras raise no error, and nothing runs OnUpdate.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, New, Seated, Updating, Clean = R.AB, R.Slots, R.New, R.Seated, R.Updating, R.Clean

-- The rail test's warlock kit (test-actionbars-crest-rail-casters.lua), with each tree's own spell: Amplify Curse, Decimation's
-- talent or Apocalypse's; Affliction knows Nightfall, whose Shadow Trance keeps its rim ring.
local KIT = { 172, 686, 603, 6789, 18708, 6353, 1122, 17877 }
local AFFLICTION = { 18288, 18094 }
local DEMONOLOGY = { 440870 }
local DESTRUCTION = { 18096 }
local FLAME, SHADOW, DECIMATION, AMPLIFY, TRANCE = 426311, 1293816, 440873, 18288, 17941

-- Light(school) -> the fire's sheet: Affliction's violet is the mage's LightArcane, shared by colour, as the orb plan's table asks.
local function Light(school)
	return school == "Affliction" and "LightArcane" or "Light" .. school
end

local function Known(...)
	local known = {}
	for _, list in ipairs({ KIT, ... }) do
		for _, id in ipairs(list) do known[#known + 1] = id end
	end
	return known
end

local function Warlock(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Human", race or "Human", 1 end
		e.UnitSex = function() return 2 end
		if before then before(e, K, ns) end
	end
	return New("WARLOCK", opts)
end

local function File(region)
	return (tostring(region:GetTexture()):match("([%w]+)%.png$"))
end

local function Vessel(orb)
	for _, region in ipairs(orb._regions or {}) do
		local file = region.GetTexture and File(region)
		if file and file:find("^Vessel") then return file end
	end
end

local function Seats(ns)
	local keys = {}
	local rail = Seated(ns, "crestRail")
	for _, list in ipairs({ rail and rail.order or {}, rail and rail.spare or {} }) do
		for _, seat in ipairs(list) do
			if seat:IsShown() then keys[#keys + 1] = seat.key end
		end
	end
	return "," .. table.concat(keys, ",") .. ","
end

local function Cooling(env, id, left)
	env._spellCd[id] = { env._now, left }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end

-- Timed(bar) -> the finish and direction of the last duration the engine bound to a status bar.
local function Timed(bar)
	local timed = AB.W.LastCall(bar, "SetTimerDuration")
	return timed and timed[1].finish, timed and timed[3]
end

-- Lit(orb) -> one digit per proc, 1 where its first effect shows.
local function Lit(orb)
	local on = {}
	for i, lit in ipairs(orb.procs) do on[i] = lit.fires[1]:IsVisible() and "1" or "0" end
	return table.concat(on)
end

-- Rim(ns) -> the cooldown row's arranged families by their first spell, in whichever form shows.
local function Rim(ns)
	local on = {}
	for _, p in pairs(ns.SlabTrackers.state.form.pieces) do
		for _, b in ipairs(p.spec and p.spec.key == "crestCooldowns" and p.sigils or {}) do
			if b.at then on[b.family.spells[1]] = true end
		end
	end
	return on
end

-- Sheets(env) -> "," joined, sorted names of every soul shard sheet a region of the build was given, and the mage's violet fill
-- when the shard takes it, so a test sees which art a build loads.
local function Sheets(env)
	local seen, list = {}, {}
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs(frame._regions) do
			local path = region.GetTexture and tostring(region:GetTexture())
			local name = path and (path:match("Medallions[\\/]Shard[\\/](%w+)%.png$") or path:match("Medallions[\\/]Orbs[\\/](LightArcane)%.png$"))
			if name and not seen[name] then seen[name], list[#list + 1] = true, name end
		end
	end
	table.sort(list)
	return "," .. table.concat(list, ",") .. ","
end

local function Buffs(env, list)
	local auras = {}
	for _, each in ipairs(list) do
		auras[#auras + 1] = { id = each[1], auraInstanceID = each[1], start = env._now, duration = each[2] }
	end
	Slots.Set(env, "player", #auras > 0 and auras or nil)
end

-- Each tree's shard holds its own spell in its own fire, in the vessel of the player's race; before the tree's spell is learned
-- it holds Death Coil, else Shadow Bolt; the rail stands the rest.
for _, case in ipairs({
	{ known = Known(AFFLICTION), tree = 1, race = "Human", spell = AMPLIFY, school = "Affliction", gone = "amplify", seats = { "coil", "inferno", "domination", "soulfire" } },
	{ known = Known(DEMONOLOGY), tree = 2, race = "Orc", spell = 440870, school = "Demonology", window = true, seats = { "coil", "inferno", "domination", "soulfire" } },
	{ known = Known(DESTRUCTION), tree = 3, race = "Gnome", spell = 18096, school = "Destruction", window = true, steps = { "Destruction", "Affliction" }, seats = { "coil", "inferno" } },
	{ known = Known(), tree = 3, race = "Scourge", spell = 6789, school = "Destruction", gone = "coil", seats = { "inferno", "domination" } },
	{ known = { 172, 686 }, tree = 1, race = "Human", spell = 686, school = "Affliction", seats = {} },
}) do
	local env, K, ns = Warlock(case.known, case.tree, case.race)
	local what = case.school .. " with " .. case.spell
	local orb = assert(Seated(ns, "crestOrb"), what .. ": a warlock's crest shows the soul shard")
	assert(orb.spec.spell == case.spell and orb.school == case.school, what .. ": the shard holds " .. tostring(case.spell) .. ", not " .. tostring(orb.spec.spell))
	assert(Vessel(orb) == "Vessel" .. case.race, what .. ": the vessel is the player's race, not " .. tostring(Vessel(orb)))
	assert(File(orb.over) == "Frame" and tostring(orb.over:GetTexture()):find("Medallions[\\/]Shard[\\/]"), what .. ": the shard and its briars are drawn over the fire")
	assert(File(orb.core) == "Core" .. case.school, what .. ": the shard's fault lines light in the tree's own fire (" .. tostring(File(orb.core)) .. ")")
	assert((orb.window == true) == (case.window == true), what .. ": the shard follows a window only on Demonology and Destruction with their talent")
	if case.steps then
		assert(not orb.fill and #orb.steps == #case.steps, what .. ": the fire is one half per buff")
		for n, school in ipairs(case.steps) do
			assert(File(orb.steps[n].fill) == Light(school) and File(orb.steps[n].meniscus) == "Meniscus" .. school, what .. ": half " .. n .. " burns in " .. school .. "'s fire")
		end
	else
		assert(File(orb.fill) == Light(case.school) and File(orb.meniscus) == "Meniscus" .. case.school, what .. ": the fire is the tree's own")
	end
	assert(ns.SlabOrb.Held() == (not case.window and case.spell or nil), what .. ": the shard holds its spell from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), what .. ": the rail leaves the shard's spell to the shard (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), what .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(Updating(orb) == 0, "nothing in the shard runs OnUpdate")
	Clean(env, K)
end

-- Amplify Curse spent empties the fire, which refills over its own three minutes, and its return flares the shard.
do
	local env, K, ns = Warlock(Known(AFFLICTION), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(orb.ready:IsShown() and not orb.spent:IsShown(), "Amplify Curse ready: the fire is full and the fault lines lit")
	Cooling(env, AMPLIFY, 180)
	assert(not orb.ready:IsShown() and orb.spent:IsShown(), "spent: the fault lines go dark and the fire's surface rides the fill")
	assert(Timed(orb.bar) == env._now + 180, "the fire refills over Amplify Curse's own three minutes")
	orb.flare.play:Stop()
	env._now = env._now + 181
	env._spellCd[AMPLIFY] = nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(orb.ready:IsShown() and orb.flare.play:IsPlaying(), "back: the fire is full again and the shard flares")
	orb.flare.play:Stop()
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	orb.timer:GetScript("OnCooldownDone")(orb.timer)
	assert(orb.ready:IsShown() and not orb.flare.play:IsPlaying(), "a second ready event and the completion timer after the return flare nothing more")
	env._gcd[AMPLIFY], env._spellCd[AMPLIFY] = true, { env._now, 1.5 }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(orb.ready:IsShown() and not orb.spent:IsShown(), "the global cooldown alone leaves the fire full")
	env._now = env._now + 2
	env._gcd[AMPLIFY], env._spellCd[AMPLIFY] = nil, nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(orb.ready:IsShown() and not orb.flare.play:IsPlaying(), "and its end flares nothing")
	Clean(env, K)
end

-- Amplify Curse waiting for the next curse lights its runes inside the shard until spent, and Shadow Trance lights its wisps
-- while its own rim ring stays.
do
	local env, K, ns = Warlock(Known(AFFLICTION), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and File(orb.procs[1].fires[1]) == "Amplify" and File(orb.procs[2].fires[1]) == "Trance", "Affliction: the shard holds Amplify Curse's runes and Shadow Trance's wisps")
	assert(Lit(orb) == "00", "neither buff: nothing lights inside")
	Buffs(env, { { AMPLIFY, 30 } })
	assert(Lit(orb) == "10", "Amplify Curse waiting: its runes circle the shard")
	Buffs(env, { { TRANCE, 10 } })
	assert(Lit(orb) == "01", "Amplify Curse spent, Shadow Trance up: the runes go and the wisps wind round the shard")
	local ring = assert(Seated(ns, "crestTrance"), "and Shadow Trance keeps its own ring on the rim")
	assert(ring.lit:IsShown(), "which lights with the buff")
	Buffs(env, {})
	assert(Lit(orb) == "00", "both gone: nothing lights inside")
	Clean(env, K)
	env, K, ns = Warlock(Known(DEMONOLOGY), 2)
	assert(#Seated(ns, "crestOrb").procs == 0, "Demonology: no proc art is built")
	Clean(env, K)
end

-- Demonology's fire is Decimation's window: it fills when the buff comes up and runs down with its own ten seconds.
do
	local env, K, ns = Warlock(Known(DEMONOLOGY), 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(not orb.fill:IsVisible() and orb.over:IsVisible(), "no window: the shard stands over an empty vessel")
	Buffs(env, { { DECIMATION, 10 } })
	local finish, direction = Timed(orb.bar)
	assert(orb.fill:IsVisible() and orb.meniscus:IsVisible() and orb.core:IsVisible(), "Decimation up: the fire fills and the fault lines light")
	assert(finish == env._now + 10 and direction == env.Enum.StatusBarTimerDirection.RemainingTime, "the fire runs down with Decimation's own ten seconds")
	Buffs(env, {})
	assert(not orb.fill:IsVisible(), "the window closed: the fire is gone")
	Clean(env, K)
end

-- Destruction's two halves: Flame fills the lower half and Shadow the upper, each from its own aura slot and each running down
-- with its own time, so one buff alone lights one half.
do
	local env, K, ns = Warlock(Known(DESTRUCTION), 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	local flame, shadow = orb.steps[1], orb.steps[2]
	assert(flame.bar:GetBottom() < shadow.bar:GetBottom(), "Flame is the lower half and Shadow the upper")
	assert(not orb.core:IsVisible() and not flame:IsShown() and not shadow:IsShown(), "neither buff: both halves empty")
	Buffs(env, { { FLAME, 20 } })
	assert(orb.core:IsVisible() and flame:IsShown() and not shadow:IsShown(), "Flame alone: the lower half burns and the fault lines light")
	assert(Timed(flame.bar) == env._now + 20 and Timed(shadow.bar) == 0, "the lower half runs down with Flame's own twenty seconds, the upper stays empty")
	local at = env._now
	env._now = env._now + 6
	Buffs(env, { { SHADOW, 20 } })
	assert(not flame:IsShown() and shadow:IsShown() and Timed(shadow.bar) == env._now + 20, "Shadow alone: the upper half burns on its own time")
	Slots.Set(env, "player", { { id = FLAME, auraInstanceID = 1, start = at, duration = 20 }, { id = SHADOW, auraInstanceID = 2, start = env._now, duration = 20 } })
	assert(flame:IsShown() and shadow:IsShown() and Timed(flame.bar) == at + 20, "both up: each half keeps its own time")
	assert(Updating(orb) == 0, "nothing in the shard runs OnUpdate")
	Clean(env, K)
end

-- Aura data going secret mid-window raises no error and keeps the shard; the engine keeps drawing the burning half.
do
	local env, K, ns = Warlock(Known(DESTRUCTION), 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Buffs(env, { { FLAME, 20 } })
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Slots.Engine(env, function(o) return o.steps[1]:IsShown() and not o.steps[2]:IsShown() end, orb) == true, "as auras go secret the burning half stays drawn")
	Buffs(env, {})
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the shard stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and not orb.steps[1]:IsShown(), "after the restriction the spent half shows empty")
	Clean(env, K)
end

-- Switched off, or under Frames, the shard steps aside and Amplify Curse goes back to the rail.
do
	local env, K, ns = Warlock(Known(AFFLICTION), 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",amplify,", 1, true), "switched off, no shard shows and Amplify Curse stands on the rail (" .. Seats(ns) .. ")")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",amplify,", 1, true), "switched back on, the shard takes Amplify Curse")
	Clean(env, K)
	env, K, ns = Warlock(Known(AFFLICTION), 1, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no shard")
	Clean(env, K)
end

-- With the rail off the cooldown row stands what the shard does not hold; Amplify Curse goes back to the row when the shard
-- is switched off or the style changes to Frames with the shard still switched on.
do
	local rail = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end
	local env, K, ns = Warlock(Known(AFFLICTION), 1, nil, { before = rail })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[18708] and not rim[AMPLIFY], "rail off: Fel Domination stands on the cooldown row and the shard keeps Amplify Curse")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[AMPLIFY], "shard off too: Amplify Curse goes back to the cooldown row")
	Clean(env, K)
	env, K, ns = Warlock(Known(AFFLICTION), 1, nil, { before = rail })
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	rim = Rim(ns)
	assert(K.Options.Read("ActionBars", "crestOrb") ~= false and not Seated(ns, "crestOrb") and rim[AMPLIFY], "changed to Frames: the shard leaves and the row takes Amplify Curse")
	Clean(env, K)
end

-- With the shard on, a running Amplify Curse raises no crown on the rail: the rail has no Amplify Curse seat to crown.
do
	local env, K, ns = Warlock(Known(AFFLICTION), 1)
	env.SetTarget(true)
	env.RunTimers()
	local rail = assert(Seated(ns, "crestRail"), "the rail is seated")
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-" .. AMPLIFY, AMPLIFY)
	Buffs(env, { { AMPLIFY, 30 } })
	env.RunTimers()
	assert(not rail.made.amplify and (rail.owner == nil or rail.owner.key ~= "amplify"), "Amplify Curse running: no rail seat crowns it while the shard holds it")
	Clean(env, K)
end

-- Switching the shard off or on while the game holds the crest keeps one owner: the shard stays as it was until the
-- restriction lifts, then hands Amplify Curse to the rail, or takes it back, in one step.
do
	local env, K, ns = Warlock(Known(AFFLICTION), 1)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",amplify,", 1, true) and not Rim(ns)[AMPLIFY], "switched off while restricted, the shard keeps Amplify Curse")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",amplify,", 1, true), "the restriction lifted, Amplify Curse stands on the rail (" .. Seats(ns) .. ")")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",amplify,", 1, true), "switched on while restricted, the rail keeps Amplify Curse and no shard shows beside it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",amplify,", 1, true), "the restriction lifted, the shard takes Amplify Curse back")
	Clean(env, K)
end

-- Only the current tree's sheets load, and only while the shard shows: a fresh build switched off or under Frames loads none.
-- Affliction's fire is the mage's violet sheet, shared by colour; Destruction's Shadow half burns in it too.
for _, case in ipairs({
	{ known = Known(AFFLICTION), tree = 1, sheets = ",Amplify,CoreAffliction,Frame,LightArcane,MeniscusAffliction,Trance," },
	{ known = Known(DEMONOLOGY), tree = 2, sheets = ",CoreDemonology,Frame,LightDemonology,MeniscusDemonology," },
	{ known = Known(DESTRUCTION), tree = 3, sheets = ",CoreDestruction,Frame,LightArcane,LightDestruction,MeniscusAffliction,MeniscusDestruction," },
	{ known = Known(AFFLICTION), tree = 1, off = true, sheets = ",," },
	{ known = Known(AFFLICTION), tree = 1, frames = true, sheets = ",," },
}) do
	local opts = { frames = case.frames }
	if case.off then opts.before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end end
	local env, K = Warlock(case.known, case.tree, nil, opts)
	local sheets = Sheets(env)
	assert(sheets == case.sheets, "tree " .. case.tree .. (case.off and " switched off" or case.frames and " under Frames" or "") .. " loads " .. sheets .. ", not " .. case.sheets)
	Clean(env, K)
end

print("actionbars crest shard ok")
