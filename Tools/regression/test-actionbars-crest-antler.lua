-- test-actionbars-crest-antler.lua: the druid's glass orb (KstyleUI_ActionBars/SlabOrb.lua's DRUID row). The druid's centrepiece is the dark glass orb in the crest's opening, inside the vessel of the player's race, its light tinted in each tree's colour and lit by the tree's own stacks, charges or window: Balance's light fills a quarter per Eclipse charge; Feral's fills as Frenzied Regeneration returns, and in Cat Form with Tiger's Fury's window, while Clearcasting and, in Bear Form, Lacerate's stacks on the target (a fifth of the rim each) turn a sigil inside it; Restoration's fills as Nature's Swiftness returns, Nature's Swiftness waiting turns a sigil inside it over a full light until its spell spends it, and Clearcasting turns one too; the glass's sheen is drawn over the light. Before a tree's spell is learned the orb holds Innervate, else Wrath. The rail, the cooldown row and the top gem leave the orb's spell out, the orb steps aside when switched off or under Frames and, switched while restricted, hands over in one step once the restriction lifts; only the glass sheets load, secret auras raise no error, and nothing runs OnUpdate.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, New, Seated, Updating, Clean = R.AB, R.Slots, R.New, R.Seated, R.Updating, R.Clean

-- The antler tests' own druid kit: Wrath, Barkskin, Rebirth, Tranquility, Nature's Grasp, Dash and Innervate, with each tree's
-- own spells: Eclipse's talent and Moonkin Form; Frenzied Regeneration, Enrage, Leader of the Pack and Tiger's Fury; Nature's
-- Swiftness and Swiftmend.
local KIT = { 9912, 22812, 20748, 9863, 17329, 9821, 29166 }
local BALANCE = { 408248, 24858 }
local FERAL = { 22842, 5229, 17007, 5217 }
local RESTORATION = { 17116, 18562 }
local ECLIPSE, FURY, FRENZIED, SWIFTNESS, INNERVATE, CLEARCASTING, LACERATE = 408255, 5217, 22842, 17116, 29166, 16870, 414644
local CAT, BEAR = 1, 8

local function Known(...)
	local known = {}
	for _, list in ipairs({ KIT, ... }) do
		for _, id in ipairs(list) do known[#known + 1] = id end
	end
	return known
end

local function Druid(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before, stance = opts.before, opts.stance
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Human", race or "Human", 1 end
		e.UnitSex = function() return 2 end
		e._form = stance
		e.GetShapeshiftFormID = function() return e._form end
		if before then before(e, K, ns) end
	end
	return New("DRUID", opts)
end

local function Shift(env, stance)
	env._form = stance
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
end

local function File(region)
	return (tostring(region:GetTexture()):match("([%w]+)%.png$"))
end

-- Tinted(region, token) -> whether the region's vertex colour is the colour token at some brightness.
local function Tinted(K, region, token)
	local r, g, b = region:GetVertexColor()
	local tr, tg, tb = K.Tokens.Color(token)
	local k = (r + g + b) / (tr + tg + tb)
	return k > 0 and math.abs(r - k * tr) < 1e-4 and math.abs(g - k * tg) < 1e-4 and math.abs(b - k * tb) < 1e-4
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

-- Rim(orb, proc) -> how many of a stacked proc's bands the engine fills.
local function Rim(orb, proc)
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

-- Row(ns) -> the cooldown row's arranged families by their first spell, in whichever form shows.
local function Row(ns)
	local on = {}
	for _, p in pairs(ns.SlabTrackers.state.form.pieces) do
		for _, b in ipairs(p.spec and p.spec.key == "crestCooldowns" and p.sigils or {}) do
			if b.at then on[b.family.spells[1]] = true end
		end
	end
	return on
end

-- Sheets(env) -> "," joined, sorted names of every glass orb sheet a region of the build was given, so a test sees which
-- art a build loads.
local function Sheets(env)
	local seen, list = {}, {}
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs(frame._regions) do
			local path = region.GetTexture and tostring(region:GetTexture())
			local name = path and path:match("Medallions[\\/]Glass[\\/](%w+)%.png$")
			if name and not seen[name] then seen[name], list[#list + 1] = true, name end
		end
	end
	table.sort(list)
	return "," .. table.concat(list, ",") .. ","
end

local function Buffs(env, list)
	local auras = {}
	for _, each in ipairs(list) do
		auras[#auras + 1] = { id = each[1], auraInstanceID = each[1], start = env._now, duration = each[2], count = each[3] }
	end
	Slots.Set(env, "player", #auras > 0 and auras or nil)
end

-- Each tree's glass orb holds its own spell in its own colour, in the vessel of the player's race; Feral follows Tiger's Fury in Cat
-- Form and keeps Frenzied Regeneration off the rail in every form; before the tree's spell is learned it holds Innervate, else
-- Wrath; the rail stands the rest.
for _, case in ipairs({
	{ known = Known(BALANCE), tree = 1, race = "NightElf", spell = 408248, school = "Balance", window = true, seats = { "bark", "innervate", "rebirth", "tranquility" } },
	{ known = Known(FERAL), tree = 2, race = "Tauren", stance = BEAR, spell = FRENZIED, school = "Feral", gone = "frenzied", seats = { "bark", "innervate", "rebirth", "enrage" } },
	{ known = Known(FERAL), tree = 2, race = "Tauren", stance = CAT, spell = FURY, held = FRENZIED, school = "Feral", window = true, gone = "frenzied", seats = { "bark", "innervate", "enrage" } },
	{ known = Known(RESTORATION), tree = 3, race = "NightElf", spell = SWIFTNESS, school = "Restoration", gone = "swiftness", seats = { "bark", "innervate", "rebirth" } },
	{ known = Known(), tree = 1, race = "Tauren", spell = INNERVATE, school = "Balance", gone = "innervate", seats = { "bark", "rebirth", "tranquility" } },
	{ known = { 9912 }, tree = 1, race = "Human", spell = 9912, school = "Balance", seats = {} },
}) do
	local env, K, ns = Druid(case.known, case.tree, case.race, { stance = case.stance })
	local what = case.school .. " with " .. case.spell
	local orb = assert(Seated(ns, "crestOrb"), what .. ": a druid's crest shows the glass orb")
	local color = ns.SlabOrb.CLASSES.DRUID.trees[case.tree].color
	assert(orb.spec.spell == case.spell and orb.school == case.school, what .. ": the orb holds " .. tostring(case.spell) .. ", not " .. tostring(orb.spec.spell))
	assert(Vessel(orb) == "Vessel" .. case.race, what .. ": the vessel is the player's race, not " .. tostring(Vessel(orb)))
	assert(File(orb.over) == "Sheen" and tostring(orb.over:GetTexture()):find("Medallions[\\/]Glass[\\/]"), what .. ": the glass's sheen is drawn over the light")
	assert(File(orb.core) == "Core" and Tinted(K, orb.core, color), what .. ": the core lights in the tree's own colour (" .. tostring(File(orb.core)) .. ")")
	assert((orb.window == true) == (case.window == true), what .. ": the orb follows a window only for Eclipse and Tiger's Fury")
	assert(File(orb.fill) == "Light" and File(orb.meniscus) == "Meniscus" and Tinted(K, orb.fill, color), what .. ": the light is the tree's own colour (" .. tostring(File(orb.fill)) .. ")")
	assert(not case.window or Tinted(K, orb.meniscus, color), what .. ": a window's surface is the tree's own colour")
	local held = case.held or not case.window and case.spell or nil
	assert(ns.SlabOrb.Held() == held, what .. ": the orb holds " .. tostring(held) .. " from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), what .. ": the rail leaves the orb's spell to the orb (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), what .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Balance's moonlight is Eclipse: it fills a quarter per charge, lights the core while any charge is up, and builds no cooldown
-- timer and no proc sigil.
do
	local env, K, ns = Druid(Known(BALANCE), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(not orb.timer and #orb.procs == 0, "Balance: no cooldown timer and no proc art is built")
	assert(not orb.fill:IsVisible() and not orb.meniscus:IsVisible() and orb.over:IsVisible(), "no Eclipse: the glass stands empty in its vessel")
	for _, count in ipairs({ 1, 4, 2 }) do
		Buffs(env, { { ECLIPSE, 15, count } })
		local low, high = orb.bar:GetMinMaxValues()
		assert(low == 0 and high == 4 and orb.bar._count == count, count .. " Eclipse charges fill " .. count .. " quarters of the moonlight (" .. tostring(orb.bar._count) .. " of " .. high .. ")")
		assert(orb.fill:IsVisible() and orb.core:IsVisible(), count .. " Eclipse charges light the orb and its core")
	end
	Buffs(env, {})
	assert(not orb.fill:IsVisible(), "Eclipse gone: the moonlight is empty")
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Feral in Cat Form: the light fills with Tiger's Fury's window and runs down with its own six seconds; in Bear Form it is
-- Frenzied Regeneration's cooldown, spent and refilling over its own three minutes; the shift swaps the piece.
do
	local env, K, ns = Druid(Known(FERAL), 2, nil, { stance = CAT })
	env.SetTarget(true)
	env.RunTimers()
	local cat = Seated(ns, "crestOrb")
	assert(cat.window and not cat.fill:IsVisible(), "Cat Form, no Tiger's Fury: the glass stands empty in its vessel")
	Buffs(env, { { FURY, 6 } })
	local finish, direction = Timed(cat.bar)
	assert(cat.fill:IsVisible() and cat.core:IsVisible(), "Tiger's Fury up: the light fills and the core lights")
	assert(finish == env._now + 6 and direction == env.Enum.StatusBarTimerDirection.RemainingTime, "the light runs down with Tiger's Fury's own six seconds")
	Buffs(env, {})
	assert(not cat.fill:IsVisible(), "the window closed: the light is gone")
	Shift(env, BEAR)
	local bear = Seated(ns, "crestOrb")
	assert(bear ~= cat and not bear.window and bear.spec.spell == FRENZIED, "Bear Form: the orb follows Frenzied Regeneration")
	assert(R.Showing(bear.ready) and not R.Showing(bear.spent), "Frenzied Regeneration ready: the light is full and the core lit")
	Cooling(env, FRENZIED, 180)
	assert(not R.Showing(bear.ready) and R.Showing(bear.spent), "spent: the core goes dark and the light's surface rides the fill")
	assert(Tinted(K, bear.fill, "orbSpent"), "spent: the glass turns grey")
	assert(Timed(bear.bar) == env._now + 180, "the light refills over Frenzied Regeneration's own three minutes")
	Shift(env, CAT)
	assert(Seated(ns, "crestOrb") == cat, "back in Cat Form the Tiger's Fury piece shows again")
	assert(ns.SlabOrb.Held() == FRENZIED and not Seats(ns):find(",frenzied,", 1, true), "in Cat Form the rail still leaves Frenzied Regeneration to the orb")
	assert(Updating(cat) == 0 and Updating(bear) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Feral lights Clearcasting inside the orb and, in Bear Form, Lacerate's stacks on your target as a fifth of the rim each
-- (the orb plan's "Lacerate stacks on your target in bear form"): shifting out with stacks still up lights none, and back in
-- lights them again.
do
	local env, K, ns = Druid(Known(FERAL), 2, nil, { stance = BEAR })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and File(orb.procs[1].fires[1]) == "Sigil" and File(orb.procs[2].fires[1]) == "Sigil", "Feral: the orb holds Clearcasting's sigil and Lacerate's banded sigil")
	assert(#orb.procs[2].fires == 5, "Lacerate has five stacks")
	assert(Lit(orb) == "00", "nothing up: nothing lights inside")
	Buffs(env, { { CLEARCASTING, 15 } })
	assert(Lit(orb) == "10", "Clearcasting up: its sigil turns round the crest (" .. Lit(orb) .. ")")
	for _, count in ipairs({ 1, 3, 5, 2 }) do
		Slots.Set(env, "target", { { id = LACERATE, count = count, harmful = true } })
		assert(Rim(orb, orb.procs[2]) == count, count .. " Lacerate stacks light " .. count .. " fifths of the rim, not " .. Rim(orb, orb.procs[2]))
	end
	Slots.Set(env, "target", { { id = LACERATE, count = 3, harmful = true, mine = false } })
	assert(Rim(orb, orb.procs[2]) == 0, "another druid's Lacerate lights nothing")
	Slots.Set(env, "target", { { id = LACERATE, count = 3, harmful = true } })
	for _, stance in ipairs({ CAT, false }) do
		Shift(env, stance or nil)
		local other = Seated(ns, "crestOrb")
		assert(other ~= orb and #other.procs == 1 and #other.procs[1].fires == 1, (stance and "Cat" or "caster") .. " Form with three Lacerate stacks up: only Clearcasting's sigil is built, not Lacerate's bands")
		for _, piece in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
			for _, proc in ipairs(piece.spec.key == "crestOrb" and piece.procs or {}) do
				for n, fire in ipairs(#proc.fires == 5 and proc.fires or {}) do
					assert(not fire:IsVisible(), (stance and "Cat" or "caster") .. " Form with three Lacerate stacks up: Lacerate's bands go dark, but stack " .. n .. " still shows")
				end
			end
		end
	end
	Shift(env, BEAR)
	assert(Seated(ns, "crestOrb") == orb and Rim(orb, orb.procs[2]) == 3, "back in Bear Form the three stacks light three fifths of the rim again")
	Slots.Set(env, "target", nil)
	Buffs(env, {})
	assert(Lit(orb) == "00", "both gone: nothing lights inside")
	Clean(env, K)
end

-- A proc's fold waits one frame after its aura goes (SlabOrb.lua): a shift to another form's orb in that frame drops it,
-- as hiding the crest does, so shifting straight back plays no stale fold on the cached Bear Form orb.
do
	local env, K, ns = Druid(Known(FERAL), 2, nil, { stance = BEAR })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Buffs(env, { { CLEARCASTING, 15 } })
	Buffs(env, {})
	env._form = CAT
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(Seated(ns, "crestOrb") ~= orb, "the shift seats Cat Form's orb at once")
	env._form = BEAR
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(Seated(ns, "crestOrb") == orb, "and shifting back seats the cached Bear Form orb before the next frame")
	env.RunTimers()
	local fold = K.Safe.Side(orb.procs[1]).fold
	assert(not (fold and fold:IsShown()), "Clearcasting that left before the shift folds nothing on the returning orb")
	Buffs(env, { { CLEARCASTING, 15 } })
	Buffs(env, {})
	assert(K.Safe.Side(orb.procs[1]).settling and rawget(orb.procs[1], "settling") == nil, "the fold's one-frame wait is marked in side state, not on the game's aura slot")
	env.RunTimers()
	fold = K.Safe.Side(orb.procs[1]).fold
	assert(fold and fold:IsShown() and fold.full:IsPlaying(), "the next Clearcasting to leave folds as usual")
	assert(rawget(orb.procs[1], "fold") == nil, "and the fold itself lives in side state, not on the game's aura slot")
	Clean(env, K)
end

-- Restoration's green fills as Nature's Swiftness returns. Pressed, Nature's Swiftness waits for its spell with the green still
-- full and its sigil lit; the spell spends it and starts the cooldown, so the green empties and refills over three minutes and
-- flares once when back. The global cooldown alone neither empties nor flares it. Clearcasting lights inside too.
do
	local env, K, ns = Druid(Known(RESTORATION), 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and File(orb.procs[1].fires[1]) == "Sigil" and File(orb.procs[2].fires[1]) == "Sigil", "Restoration: the orb holds Nature's Swiftness's and Clearcasting's sigils")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Nature's Swiftness ready: the green is full and the core lit")
	Buffs(env, { { SWIFTNESS, 0 } })
	assert(Lit(orb) == "10" and R.Showing(orb.ready) and not R.Showing(orb.spent), "Nature's Swiftness waiting: its sigil turns over a full green (" .. Lit(orb) .. ")")
	Buffs(env, {})
	Cooling(env, SWIFTNESS, 180)
	assert(Lit(orb) == "00" and not R.Showing(orb.ready) and R.Showing(orb.spent) and Timed(orb.bar) == env._now + 180, "spent by the spell: the sigil goes and the light refills over Nature's Swiftness's own three minutes")
	orb.flare.play:Stop()
	env._now = env._now + 181
	env._spellCd[SWIFTNESS] = nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "back: the green is full again and the orb flares")
	orb.flare.play:Stop()
	env._gcd[SWIFTNESS], env._spellCd[SWIFTNESS] = true, { env._now, 1.5 }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the green full")
	env._now = env._now + 2
	env._gcd[SWIFTNESS], env._spellCd[SWIFTNESS] = nil, nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "and its end flares nothing")
	Buffs(env, { { CLEARCASTING, 15 } })
	assert(Lit(orb) == "01", "Clearcasting up: its sigil turns round the crest (" .. Lit(orb) .. ")")
	Buffs(env, {})
	assert(Lit(orb) == "00", "gone: nothing lights inside")
	Clean(env, K)
end

-- Aura data going secret with Eclipse up raises no error and keeps the orb; the engine keeps drawing the charges.
do
	local env, K, ns = Druid(Known(BALANCE), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Buffs(env, { { ECLIPSE, 15, 3 } })
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Slots.Engine(env, function(o) return o.fill:IsVisible() and o.bar._count == 3 end, orb) == true, "as auras go secret the three charges stay drawn")
	Buffs(env, {})
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the orb stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and not orb.fill:IsVisible(), "after the restriction the faded Eclipse shows empty")
	Clean(env, K)
end

-- Switched off, or under Frames, the orb steps aside and Nature's Swiftness goes back to the rail.
do
	local env, K, ns = Druid(Known(RESTORATION), 3, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",swiftness,", 1, true), "switched off, no orb shows and Nature's Swiftness stands on the rail (" .. Seats(ns) .. ")")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",swiftness,", 1, true), "switched back on, the orb takes Nature's Swiftness")
	Clean(env, K)
	env, K, ns = Druid(Known(RESTORATION), 3, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no orb")
	Clean(env, K)
end

-- With the rail off the cooldown row and the caster's top gem stand what the orb does not hold; Nature's Swiftness goes back to
-- both when the orb is switched off.
do
	local rail = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end
	local env, K, ns = Druid({ 9912, 22812, INNERVATE, SWIFTNESS }, 3, nil, { before = rail })
	local row = Row(ns)
	local gem = Seated(ns, "crestSwiftmend")
	assert(Seated(ns, "crestOrb") and row[INNERVATE] and not row[SWIFTNESS], "rail off: Innervate stands on the cooldown row and the orb keeps Nature's Swiftness")
	assert(gem and gem.spec.spell == INNERVATE, "the caster's top gem leaves Nature's Swiftness to the orb and shows Innervate (" .. tostring(gem and gem.spec.spell) .. ")")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	row, gem = Row(ns), Seated(ns, "crestSwiftmend")
	assert(not Seated(ns, "crestOrb") and row[SWIFTNESS], "orb off too: Nature's Swiftness goes back to the cooldown row")
	assert(gem and gem.spec.spell == SWIFTNESS, "and back to the top gem (" .. tostring(gem and gem.spec.spell) .. ")")
	Clean(env, K)
end

-- Switching the orb off or on while the game holds the crest keeps one owner: the orb stays as it was until the
-- restriction lifts, then hand Nature's Swiftness to the rail, or take it back, in one step.
do
	local env, K, ns = Druid(Known(RESTORATION), 3)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",swiftness,", 1, true) and not Row(ns)[SWIFTNESS], "switched off while restricted, the orb keeps Nature's Swiftness")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",swiftness,", 1, true), "the restriction lifted, Nature's Swiftness stands on the rail (" .. Seats(ns) .. ")")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",swiftness,", 1, true), "switched on while restricted, the rail keeps Nature's Swiftness and no orb shows beside it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",swiftness,", 1, true), "the restriction lifted, the orb takes Nature's Swiftness back")
	Clean(env, K)
end

-- Only the glass sheets the tree draws load, the proc sigil only for a tree with procs, the ray-free corona only where a flare sits in an aura slot (a proc's, or a great cooldown read from an aura) and keeps it for Calm, and only while the orb shows: a fresh
-- build switched off or under Frames loads none. Feral builds its Cat Form and Bear Form pieces out of combat from the same sheets.
for _, case in ipairs({
	{ known = Known(BALANCE), tree = 1, sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen," },
	{ known = Known(FERAL), tree = 2, stance = CAT, sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen,Sigil," },
	{ known = Known(RESTORATION), tree = 3, sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen,Sigil," },
	{ known = Known(RESTORATION), tree = 3, off = true, sheets = ",," },
	{ known = Known(RESTORATION), tree = 3, frames = true, sheets = ",," },
}) do
	local opts = { frames = case.frames, stance = case.stance }
	if case.off then opts.before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end end
	local env, K = Druid(case.known, case.tree, nil, opts)
	local sheets = Sheets(env)
	assert(sheets == case.sheets, "tree " .. case.tree .. (case.off and " switched off" or case.frames and " under Frames" or "") .. " loads " .. sheets .. ", not " .. case.sheets)
	Clean(env, K)
end

print("actionbars crest antler ok")
