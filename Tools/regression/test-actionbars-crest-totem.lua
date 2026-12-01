-- test-actionbars-crest-totem.lua: the shaman's centrepiece (KstyleUI_ActionBars/SlabOrb.lua's SHAMAN row), the dark glass orb in the crest's opening, inside the vessel of the player's race and lit in each tree's colour by its own cooldown: Elemental's light, in fire's colour, empties grey as Lightning Mastery is spent and refills on its own time, and Clearcasting turns a sigil inside it while Water Shield turns one a third at a time per charge; Enhancement's, in nature's colour, follows Rage of the Farseer, with Maelstrom Weapon's sigil a fifth per stack outside the light and Improved Stormstrike's own; Restoration's, in frost's colour, follows Nature's Swiftness, turns its sigil while it waits and Water Shield's per charge. Before a tree's spell is learned the orb holds Astral Recall, else Lightning Bolt. The global cooldown alone leaves the light full and a return flares once. The rail and the cooldown row leave the orb's spell out, the Shock sweep and the storm orbs stay drawn over it, it steps aside when switched off or under Frames, where Lightning Mastery's crown and cooldown return to the rail or the cooldown row, and, switched or with the talents changed while restricted, hands over in one step once the restriction lifts; its glass sheets and the player's own vessel load only while it shows and no burst before a spell lands, secret auras raise no error, and nothing runs OnUpdate.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, New, Seated, Updating, Clean = R.AB, R.Slots, R.New, R.Seated, R.Updating, R.Clean

-- Every shaman knows Lightning Bolt, Earth Shock, Lightning Shield and Reincarnation; each tree adds its own spell and the
-- rail's spells the client marks as no talent (Fire Nova, Mana Tide Totem, Riptide), as ranged_reach.lua's attainable builds do.
local KIT = { 403, 8042, 324, 20608 }
local ELEMENTAL = { 16166, 1325256, 408345 }
local ENHANCEMENT = { 425336, 408345, 17364 }
local RESTORATION = { 16188, 1325256, 1239243 }
local MASTERY, FARSEER, SWIFT = 16166, 425336, 16188
local CLEARCASTING, GLOBES, MAELSTROM, STORMSTRIKE = 16246, 408510, 408505, 1238931

local function Known(...)
	local known = {}
	for _, list in ipairs({ KIT, ... }) do
		for _, id in ipairs(list) do known[#known + 1] = id end
	end
	return known
end

local function Shaman(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Orc", race or "Orc", 2 end
		e.UnitSex = function() return 2 end
		if before then before(e, K, ns) end
	end
	return New("SHAMAN", opts)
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

-- Colour(school) -> the colour token the SHAMAN row gives that tree, read from SlabOrb's own table so the test follows its plan.
local function Colour(ns, school)
	for _, tree in ipairs(ns.SlabOrb.CLASSES.SHAMAN.trees) do
		if tree.school == school then return tree.color end
	end
end

-- Hue(region, K, token) -> whether the region is tinted in the token's colour at some brightness: each channel the same share of it.
local function Hue(region, K, token)
	local r, g, b = K.Tokens.Color(token)
	local vr, vg, vb = region:GetVertexColor()
	local share = vr / r
	return share > 0 and math.abs(vg - g * share) + math.abs(vb - b * share) < 1e-3
end

-- Glass(region, name) -> whether the region draws that glass orb sheet.
local function Glass(region, name)
	return tostring(region:GetTexture()):find("Medallions[\\/]Glass[\\/]" .. name .. "%.png$") ~= nil
end

-- Sigils(lit) -> whether every one of a proc's effects turns the glass sigil in the tree's colour.
local function Sigils(lit, K, ns, school)
	for _, fire in ipairs(lit.fires) do
		if not (Glass(fire, "Sigil") and Hue(fire, K, Colour(ns, school))) then return false end
	end
	return #lit.fires > 0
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

local function Cast(env, id)
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-" .. id, id)
end

-- Timed(bar) -> the finish of the last duration the engine bound to a status bar.
local function Timed(bar)
	local timed = AB.W.LastCall(bar, "SetTimerDuration")
	return timed and timed[1].finish
end

-- Lit(orb) -> one digit per proc, 1 where its first effect shows.
local function Lit(orb)
	local on = {}
	for i, lit in ipairs(orb.procs) do on[i] = lit.fires[1]:IsVisible() and "1" or "0" end
	return table.concat(on)
end

-- Stacks(orb, proc) -> how many of a stacked proc's slots the engine has filled: one band of the rim per Maelstrom Weapon stack,
-- one globe per Water Shield charge.
local function Stacks(orb, proc)
	local filled = 0
	for _, slot in ipairs(orb.lits) do
		local bar = slot.bar
		if bar and slot.container == proc.container and bar:IsShown() then
			local low, high = bar:GetMinMaxValues()
			filled = filled + math.max(0, math.min(1, (bar._count - low) / (high - low)))
		end
	end
	return filled
end

local function Up(env, id, count)
	Slots.Set(env, "player", id and { { id = id, auraInstanceID = id, start = env._now, duration = 15, count = count } } or nil)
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

-- Sheets(env, pattern) -> "," joined, sorted names of every sheet matching pattern that a region of the build was given, so a
-- test sees which art a build loads: the totem's own sheets, or any race vessel.
local function Sheets(env, pattern)
	local seen, list = {}, {}
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs(frame._regions) do
			local path = region.GetTexture and tostring(region:GetTexture())
			local name = path and path:match(pattern)
			if name and not seen[name] then seen[name], list[#list + 1] = true, name end
		end
	end
	table.sort(list)
	return "," .. table.concat(list, ",") .. ","
end

-- Drawn(frame, pick) -> the highest (math.max) or lowest (math.min) frame level under frame that draws a texture.
local function Drawn(frame, pick, best)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region.GetTexture and region:GetTexture() then
			best = best and pick(best, frame:GetFrameLevel()) or frame:GetFrameLevel()
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		best = Drawn(child, pick, best)
	end
	return best
end

-- Each tree's orb holds its own spell in its own colour, in the vessel of the player's race; before the tree's spell is learned
-- it holds Astral Recall, else Lightning Bolt; the rail stands the rest.
for _, case in ipairs({
	{ known = Known(ELEMENTAL), tree = 1, race = "Troll", spell = MASTERY, school = "Elemental", gone = "mastery", seats = { "tide", "nova" } },
	{ known = Known(ENHANCEMENT), tree = 2, race = "Tauren", spell = FARSEER, school = "Enhancement", gone = "farseer", seats = { "nova", "stormstrike" } },
	{ known = Known(RESTORATION), tree = 3, race = "Orc", spell = SWIFT, school = "Restoration", gone = "swiftness", seats = { "tide", "riptide" } },
	{ known = Known({ 556, 408345 }), tree = 2, race = "Orc", spell = 556, school = "Enhancement", seats = { "nova" } },
	{ known = Known(), tree = 1, race = "Troll", spell = 403, school = "Elemental", seats = {} },
}) do
	local env, K, ns = Shaman(case.known, case.tree, case.race)
	local what = case.school .. " with " .. case.spell
	local orb = assert(Seated(ns, "crestOrb"), what .. ": a shaman's crest shows the totem")
	assert(orb.spec.spell == case.spell and orb.school == case.school, what .. ": the totem holds " .. tostring(case.spell) .. ", not " .. tostring(orb.spec.spell))
	assert(Vessel(orb) == "Vessel" .. case.race, what .. ": the vessel is the player's race, not " .. tostring(Vessel(orb)))
	assert(Glass(orb.over, "Sheen"), what .. ": the glass's sheen is drawn over the light")
	assert(not orb.glow and not orb.window, what .. ": the orb follows a cooldown, with no ready glow")
	local colour = Colour(ns, case.school)
	assert(Glass(orb.fill, "Light") and Glass(orb.core, "Core") and Glass(orb.meniscus, "Meniscus") and Hue(orb.fill, K, colour) and Hue(orb.core, K, colour),
		what .. ": the light and its core burn in the tree's own colour")
	assert(ns.SlabOrb.Held() == case.spell, what .. ": the totem holds its spell from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), what .. ": the rail leaves the totem's spell to the totem (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), what .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Lightning Mastery spent empties the storm, which refills over its own three minutes, and its return flares the totem once;
-- the global cooldown alone leaves it full.
do
	local env, K, ns = Shaman(Known(ELEMENTAL), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Lightning Mastery ready: the light is full and its core lit")
	Cooling(env, MASTERY, 180)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent), "spent: the core goes dark and the light's surface rides the fill")
	assert(Hue(orb.fill, K, "orbSpent") and Hue(orb.meniscus, K, "orbSpent"), "spent: the light turns grey")
	assert(Timed(orb.bar) == env._now + 180, "the storm refills over Lightning Mastery's own three minutes")
	orb.flare.play:Stop()
	env._now = env._now + 181
	env._spellCd[MASTERY] = nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "back: the light is full again and the orb flares")
	assert(Hue(orb.fill, K, Colour(ns, "Elemental")), "back: the light is the tree's colour again")
	orb.flare.play:Stop()
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	orb.timer:GetScript("OnCooldownDone")(orb.timer)
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "a second ready event and the completion timer after the return flare nothing more")
	env._gcd[MASTERY], env._spellCd[MASTERY] = true, { env._now, 1.5 }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the storm full")
	env._now = env._now + 2
	env._gcd[MASTERY], env._spellCd[MASTERY] = nil, nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "and its end flares nothing")
	Clean(env, K)
end

-- Elemental turns Clearcasting's sigil inside the orb and a third of Water Shield's per charge; Enhancement's buffs light
-- nothing there.
do
	local env, K, ns = Shaman(Known(ELEMENTAL), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and Sigils(orb.procs[1], K, ns, "Elemental") and Sigils(orb.procs[2], K, ns, "Elemental"), "Elemental: Clearcasting and Water Shield each turn a sigil in the tree's colour")
	assert(#orb.procs[2].fires == 3, "Water Shield's sigil has a band of its own for each of its three charges")
	assert(Lit(orb) == "00", "no buff: nothing lights inside")
	Up(env, CLEARCASTING)
	assert(Lit(orb) == "10", "Clearcasting up: its sigil turns alone (" .. Lit(orb) .. ")")
	for _, count in ipairs({ 3, 2, 1 }) do
		Up(env, GLOBES, count)
		assert(Stacks(orb, orb.procs[2]) == count, count .. " Water Shield charges light " .. count .. " bands, not " .. Stacks(orb, orb.procs[2]))
	end
	Up(env, MAELSTROM, 5)
	assert(Lit(orb) == "00", "Maelstrom Weapon lights nothing in the Elemental orb")
	Up(env, nil)
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Enhancement turns Maelstrom Weapon's sigil round the rim, a fifth per stack outside the light, and Improved Stormstrike's own.
do
	local env, K, ns = Shaman(Known(ENHANCEMENT), 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	local maelstrom = orb.procs[1]
	assert(#orb.procs == 2 and Sigils(maelstrom, K, ns, "Enhancement") and Sigils(orb.procs[2], K, ns, "Enhancement"), "Enhancement: Maelstrom Weapon and Improved Stormstrike each turn a sigil in the tree's colour")
	assert(#maelstrom.fires == 5, "Maelstrom Weapon has five stacks")
	local light = orb.fill:GetWidth()
	for n, fire in ipairs(maelstrom.fires) do
		assert(fire:GetWidth() > light, "Maelstrom Weapon's stack " .. n .. " turns on the rim, outside the light (" .. fire:GetWidth() .. " over " .. light .. ")")
	end
	for _, count in ipairs({ 1, 3, 5, 2 }) do
		Up(env, MAELSTROM, count)
		assert(Stacks(orb, maelstrom) == count, count .. " Maelstrom Weapon stacks light " .. count .. " fifths of the rim, not " .. Stacks(orb, maelstrom))
	end
	Up(env, STORMSTRIKE)
	assert(Lit(orb) == "01", "Improved Stormstrike up: its sigil turns alone (" .. Lit(orb) .. ")")
	Up(env, CLEARCASTING)
	assert(Lit(orb) == "00", "Clearcasting lights nothing in the Enhancement orb")
	Up(env, nil)
	orb.flare.play:Stop()
	Cast(env, FARSEER)
	Cooling(env, FARSEER, 180)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent) and Timed(orb.bar) == env._now + 180, "Rage of the Farseer spent: the light empties and refills over its three minutes")
	env._now = env._now + 181
	env._spellCd[FARSEER] = nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent) and orb.flare.play:IsPlaying(), "Rage of the Farseer back: the light is full and the orb flares")
	orb.flare.play:Stop()
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not orb.flare.play:IsPlaying(), "a second ready event flares nothing more")
	Clean(env, K)
end

-- Nature's Swiftness starts its cooldown only once its buff is used: while it waits the light stays full and its sigil turns
-- inside the orb; used, the light empties over its three minutes. Restoration turns Water Shield's sigil too.
do
	local env, K, ns = Shaman(Known(RESTORATION), 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and Sigils(orb.procs[1], K, ns, "Restoration") and Sigils(orb.procs[2], K, ns, "Restoration"), "Restoration: Nature's Swiftness and Water Shield each turn a sigil in the tree's colour")
	Up(env, SWIFT)
	assert(Lit(orb) == "10" and R.Showing(orb.ready) and not R.Showing(orb.spent), "Nature's Swiftness waiting: its sigil turns and the light stays full")
	assert(not orb.flare.play:IsPlaying(), "Nature's Swiftness waiting: the orb flares only when the cooldown returns")
	Up(env, nil)
	Cooling(env, SWIFT, 180)
	assert(Lit(orb) == "00" and R.Showing(orb.spent) and Timed(orb.bar) == env._now + 180, "Nature's Swiftness used: the sigil goes and the light refills over three minutes")
	Up(env, GLOBES, 2)
	assert(Stacks(orb, orb.procs[2]) == 2, "two Water Shield charges light two bands, not " .. Stacks(orb, orb.procs[2]))
	Up(env, nil)
	Clean(env, K)
end

-- The Shock sweep that dims the emblem and the storm orbs circling it stay drawn over every layer of the totem, its procs and
-- flares included.
do
	local env, K, ns = Shaman(Known(ELEMENTAL), 1)
	env.SetTarget(true)
	env.RunTimers()
	local over = Drawn(Seated(ns, "crestOrb"), math.max)
	local shock = assert(Seated(ns, "crestShock"), "the Shock sweep shows beside the totem")
	assert(shock.timer:GetFrameLevel() > over, "the Shock sweep is drawn over the totem (" .. shock.timer:GetFrameLevel() .. " over " .. over .. ")")
	local state = ns.SlabStorm.state
	assert(state.holder and #state.seats == 3, "a shaman who knows Lightning Shield gets three storm orbs")
	local under = Drawn(state.halo, math.min)
	for _, seat in ipairs(state.seats) do
		under = Drawn(seat.pin, math.min, under)
	end
	assert(under > over, "the storm orbs, studs and halo are drawn over the totem (lowest " .. under .. " over " .. over .. ")")
	Clean(env, K)
end

-- Aura data going secret with Maelstrom Weapon up raises no error and keeps the totem; once the restriction lifts the rim shows
-- the stacks read after it.
do
	local env, K, ns = Shaman(Known(ENHANCEMENT), 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Up(env, MAELSTROM, 3)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Up(env, nil)
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the totem stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	Up(env, MAELSTROM, 4)
	assert(orb and Stacks(orb, orb.procs[1]) == 4, "after the restriction the rim shows four stacks")
	Clean(env, K)
end

-- Lightning Mastery cast with the totem showing empties the storm and raises no crown on the rail; with the totem off the rail's
-- own seat cools and its buff rises to the crown, and under Frames the cooldown row drains its sigil with the buff.
do
	local env, K, ns = Shaman(Known(ELEMENTAL), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb, rail = Seated(ns, "crestOrb"), Seated(ns, "crestRail")
	Cast(env, MASTERY)
	Cooling(env, MASTERY, 180)
	Up(env, MASTERY)
	assert(R.Showing(orb.spent) and Timed(orb.bar) == env._now + 180, "totem on: Lightning Mastery cast empties the storm over three minutes")
	assert(rail.owner == nil and not rail.made.mastery, "totem on: the rail has no Lightning Mastery seat and raises no crown")
	Clean(env, K)
	env, K, ns = Shaman(Known(ELEMENTAL), 1, nil, { before = function(_, kit) kit.Options.Write("ActionBars", "crestOrb", false) end })
	env.SetTarget(true)
	env.RunTimers()
	rail = Seated(ns, "crestRail")
	local seat = assert(rail.made.mastery, "totem off: the rail seats Lightning Mastery")
	Cast(env, MASTERY)
	Cooling(env, MASTERY, 180)
	Up(env, MASTERY)
	assert(rail.owner == seat and seat.crowned:IsShown(), "totem off: Lightning Mastery's buff rises to the rail's crown")
	assert(AB.W.LastCall(seat.sweep, "SetCooldownFromDurationObject"), "totem off: the rail's Lightning Mastery seat sweeps its cooldown")
	Clean(env, K)
	env, K, ns = Shaman(Known(ELEMENTAL), 1, nil, { frames = true })
	Cast(env, MASTERY)
	Cooling(env, MASTERY, 180)
	Up(env, MASTERY)
	local sigil
	for _, p in pairs(ns.SlabTrackers.state.form.pieces) do
		for _, b in ipairs(p.spec and p.spec.key == "crestCooldowns" and p.sigils or {}) do
			if b.at and b.family.spells[1] == MASTERY then sigil = b end
		end
	end
	local drain = sigil and AB.W.LastCall(sigil.timer, "SetCooldownFromDurationObject")
	assert(drain and drain[1].finish == env._now + 15, "under Frames: the cooldown row drains Lightning Mastery's sigil with its fifteen-second buff")
	Clean(env, K)
end

-- Switched off, or under Frames, the totem steps aside and Lightning Mastery goes back to the rail.
do
	local env, K, ns = Shaman(Known(ELEMENTAL), 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",mastery,", 1, true), "switched off, no totem shows and Lightning Mastery stands on the rail (" .. Seats(ns) .. ")")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",mastery,", 1, true), "switched back on, the totem takes Lightning Mastery")
	Clean(env, K)
	env, K, ns = Shaman(Known(ELEMENTAL), 1, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no totem")
	Clean(env, K)
end

-- With the rail off the cooldown row stands what the totem does not hold; Lightning Mastery goes back to the row when the totem
-- is switched off or the style changes to Frames with the totem still switched on.
do
	local rail = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end
	local env, K, ns = Shaman(Known(ELEMENTAL, { SWIFT }), 1, nil, { before = rail })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[SWIFT] and not rim[MASTERY], "rail off: Nature's Swiftness stands on the cooldown row and the totem keeps Lightning Mastery")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[MASTERY], "totem off too: Lightning Mastery goes back to the cooldown row")
	Clean(env, K)
	env, K, ns = Shaman(Known(ELEMENTAL), 1, nil, { before = rail })
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	rim = Rim(ns)
	assert(K.Options.Read("ActionBars", "crestOrb") ~= false and not Seated(ns, "crestOrb") and rim[MASTERY], "changed to Frames: the totem leaves and the row takes Lightning Mastery")
	Clean(env, K)
end

-- Switching the totem off or on while the game holds the crest keeps one owner: the totem stays as it was until the
-- restriction lifts, then hands Lightning Mastery to the rail, or takes it back, in one step.
do
	local env, K, ns = Shaman(Known(ELEMENTAL), 1)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",mastery,", 1, true) and not Rim(ns)[MASTERY], "switched off while restricted, the totem keeps Lightning Mastery")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",mastery,", 1, true), "the restriction lifted, Lightning Mastery stands on the rail (" .. Seats(ns) .. ")")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",mastery,", 1, true), "switched on while restricted, the rail keeps Lightning Mastery and no totem shows beside it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",mastery,", 1, true), "the restriction lifted, the totem takes Lightning Mastery back")
	Clean(env, K)
end

-- A talent change while the game holds the crest keeps the totem's tree and spell with the rail's seats: the Elemental totem
-- and its seats stand until the restriction lifts, then the Restoration totem takes Nature's Swiftness off the rail in one step.
do
	local env, K, ns = Shaman(Known(ELEMENTAL, RESTORATION), 1)
	local tree = 1
	env.C_SpecializationInfo = { GetSpecialization = function() return tree end }
	env.FireEvent("ACTIVE_TALENT_GROUP_CHANGED")
	env.RunTimers()
	local orb, seats = Seated(ns, "crestOrb"), Seats(ns)
	assert(orb.school == "Elemental" and ns.SlabOrb.Held() == MASTERY and seats:find(",swiftness,", 1, true), "Elemental before the restriction: " .. seats)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	tree = 3
	env.FireEvent("ACTIVE_TALENT_GROUP_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and orb.school == "Elemental" and orb.spec.spell == MASTERY and Seats(ns) == seats,
		"restricted, the Elemental totem and its seats stand: " .. tostring(orb and orb.school) .. " | " .. Seats(ns))
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb, seats = Seated(ns, "crestOrb"), Seats(ns)
	assert(orb and orb.school == "Restoration" and orb.spec.spell == SWIFT and ns.SlabOrb.Held() == SWIFT and not seats:find(",swiftness,", 1, true),
		"released, the Restoration totem takes Nature's Swiftness: " .. tostring(orb and orb.school) .. " | " .. seats)
	Clean(env, K)
end

-- The glass sheets and the player's own race vessel load only while the orb shows: a fresh build switched off or under Frames
-- loads none, and no tree loads a school's burst before a spell of it lands. Every tree's procs flare in an aura slot, so each
-- loads the ray-free corona too, kept for Calm.
for _, case in ipairs({
	{ known = Known(ELEMENTAL), tree = 1, race = "Troll", vessels = ",VesselTroll,", sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen,Sigil," },
	{ known = Known(ENHANCEMENT), tree = 2, race = "Tauren", vessels = ",VesselTauren,", sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen,Sigil," },
	{ known = Known(RESTORATION), tree = 3, race = "Orc", vessels = ",VesselOrc,", sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen,Sigil," },
	{ known = Known(ELEMENTAL), tree = 1, race = "Troll", off = true, vessels = ",,", sheets = ",," },
	{ known = Known(ELEMENTAL), tree = 1, race = "Troll", frames = true, vessels = ",,", sheets = ",," },
}) do
	local opts = { frames = case.frames }
	if case.off then opts.before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end end
	local env, K = Shaman(case.known, case.tree, case.race, opts)
	local what = case.race .. " tree " .. case.tree .. (case.off and " switched off" or case.frames and " under Frames" or "")
	local vessels = Sheets(env, "[\\/](Vessel%w+)%.png$")
	assert(vessels == case.vessels, what .. " loads the vessels " .. vessels .. ", not " .. case.vessels)
	local sheets = Sheets(env, "Medallions[\\/]Glass[\\/](%w+)%.png$")
	assert(sheets == case.sheets, what .. " loads " .. sheets .. ", not " .. case.sheets)
	Clean(env, K)
end

print("actionbars crest totem ok")
