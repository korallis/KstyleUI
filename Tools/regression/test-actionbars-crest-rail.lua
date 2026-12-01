-- test-actionbars-crest-rail.lua: the hunter's five-seat crest rail (KstyleUI_ActionBars/SlabRail.lua) and what every class's rail shares, as the crest plan (KSTY-60, KSTY-97) asks: the tree the game names stands its own known abilities, the trinket fifth, and a long cooldown beyond the seats stands as a round medal on a second rail; seven states driven by the game's own events at Full, Calm and Off (ready, pressed, active, about to end, ended, cooling, ready again), each ready seat burning with its animated aura; the crest's rest leaves the rail's motion alone; each seat's glint crosses its medal on the designed path, also after the crest's look re-sizes the seats; the newest running buff owns the crown; a motion change stops what is in flight; a rebuild never lights a cooling seat from the global cooldown flag; auras turning secret mid-fight raise no error; the rail holds its abilities back from the cooldown row and the trinket seat; the captain's choice moves it to its own flat row while the centred cast bars show; nothing runs OnUpdate. The mage's and warlock's rails are in test-actionbars-crest-rail-casters.lua, the warrior's, paladin's and rogue's in -melee and the priest's, druid's and shaman's in -healers, each file short enough to stay inside the runner's time limits; crest_rail_lib.lua holds the kit the four files share.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R
local Slots, Seated, Updating, Clean = R.Slots, R.Seated, R.Updating, R.Clean
local New, Rail, Keys, Spares, Motion, Awake, Cooling, Cooled, Cast = L.New, L.Rail, L.Keys, L.Spares, L.Motion, L.Awake, L.Cooling, L.Cooled, L.Cast
local Burning, Still, Auras, Sockets = L.Burning, L.Still, L.Auras, L.Sockets

local BM = { 13165, 883, 75, 19574, 3045, 19577, 14305 }
local MM = { 13165, 883, 75, 3045, 14305, 1310786, 20904 }
local SV = { 13165, 883, 75, 3045, 19263, 14305, 1317257 }
local ALL = { 13165, 883, 75, 19574, 3045, 19577, 14305, 1310786, 20904, 19263, 1317257 }

local function Under(region, frame)
	while region do
		if region == frame then return true end
		region = region:GetParent()
	end
	return false
end

local function Hunter(row)
	local own = {}
	for _, button in ipairs(row.sigils) do
		local sigil = button.family.sigil
		if button.at and (sigil == "Volley" or sigil == "Deflect" or sigil == "Paw") then own[#own + 1] = sigil end
	end
	return table.concat(own, ",")
end

for _, case in ipairs({ { 1, "wrath,rapid,intimidate,trap" }, { 2, "rapid,trap,sniper,aimed" }, { 3, "rapid,deter,trap,strider" } }) do
	local env, K, ns = New("HUNTER", { known = ALL, tree = case[1], trinket = true })
	local rail = assert(Rail(ns), "a hunter who knows a rail ability sees the rail")
	assert(Keys(rail) == case[2] .. ",trinket", "the tree the game names stands its own four abilities, then the trinket: " .. Keys(rail))
	Clean(env, K)
end

for _, case in ipairs({ { BM, "wrath,rapid,intimidate,trap" }, { MM, "rapid,trap,sniper,aimed" }, { SV, "rapid,deter,trap,strider" } }) do
	local env, K, ns = New("HUNTER", { known = case[1] })
	assert(Keys(Rail(ns)) == case[2], "with no tree from the game, the tree's signature spells choose it: " .. Keys(Rail(ns)))
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = ALL })
	local most = 3
	env.C_SpecializationInfo = { GetSpecializationInfo = function(i) return i, "tree", "", 0, "DAMAGER", nil, i == most and 31 or 5 end }
	env.FireEvent("PLAYER_TALENT_UPDATE")
	assert(Keys(Rail(ns)) == "rapid,deter,trap,strider", "with no primary tree, the tree with the most points spent is chosen: " .. Keys(Rail(ns)))
	most = 2
	env.FireEvent("PLAYER_TALENT_UPDATE")
	assert(Keys(Rail(ns)) == "rapid,trap,sniper,aimed", "respending the points re-seats the rail with the same spells known: " .. Keys(Rail(ns)))
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = ALL })
	local tree = 1
	env.C_SpecializationInfo = { GetSpecialization = function() return tree end }
	env.FireEvent("ACTIVE_TALENT_GROUP_CHANGED")
	Awake(env)
	local rail = Rail(ns)
	local wrath = rail.made.wrath
	assert(Keys(rail) == "wrath,rapid,intimidate,trap" and Burning(wrath), "Beast Mastery seats Bestial Wrath, burning")
	Cast(env, 19574)
	Slots.Set(env, "pet", { { id = 19574, auraInstanceID = 9, start = env._now, duration = 18 } })
	wrath.rise:Stop()
	assert(rail.owner == wrath, "Bestial Wrath owns the crown before the switch")
	local folded = false
	wrath.home:SetScript("OnPlay", function() folded = true end)
	tree = 2
	env.FireEvent("ACTIVE_TALENT_GROUP_CHANGED")
	assert(Keys(rail) == "rapid,trap,sniper,aimed", "switching trees re-seats the rail with the same spells known: " .. Keys(rail))
	assert(not wrath:IsShown() and not wrath.aura.loop:IsPlaying() and not wrath.breath:IsPlaying(), "the dropped seat stops its aura and breathing")
	assert(not folded and rail.owner ~= wrath, "the dropped seat gives up the crown without starting a fold home")
	wrath.ready = false
	wrath.sweep:GetScript("OnCooldownDone")(wrath.sweep)
	assert(not wrath.relight:IsPlaying() and not wrath.flare[1]:IsPlaying() and not wrath.glinting:IsPlaying(),
		"the dropped seat's own sweep ending claims no flare on the shown rail")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = { 13165, 883, 75, 19574, 3045, 14305 } })
	assert(Keys(Rail(ns)) == "wrath,rapid,trap", "an unlearned ability and an empty trinket slot leave no seat: " .. Keys(Rail(ns)))
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	local rail = Rail(ns)
	local at = {}
	for i, seat in ipairs(rail.order) do
		local _, anchor, _, x, y = seat:GetPoint(1)
		assert(anchor == rail, "each seat stands on the rail")
		at[i] = { x, y }
	end
	assert(at[3][1] == 0 and at[1][1] == -at[5][1] and at[2][1] == -at[4][1] and at[1][2] == at[5][2], "five seats stand evenly about the crest's centre line")
	assert(at[3][2] > at[2][2] and at[2][2] > at[1][2], "the seats bow down from the middle")
	assert(at[1][2] - 14 > 75, "the lowest seat clears the crest's ring, radius 75")
	local _, _, _, cx, cy = rail.crown:GetPoint(1)
	assert(cx == 0 and cy < at[3][2] - 14 and cy > 75, "the crown sits between the ring and the middle seat")
	assert(Updating(rail) == 0, "nothing on the rail runs OnUpdate")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local rapid = rail.made.rapid
	assert(rapid.lit:GetAlpha() == 1 and rapid.breath:IsPlaying() and Burning(rapid), "ready at Full: Rapid Fire's aura burns and the seat breathes")
	Cast(env, 3045)
	assert(rapid.dip:IsPlaying() and rapid.bursting:IsPlaying() and rapid.flash:IsPlaying(), "pressed at Full: the seat dips, bursts and flashes its ring")
	assert(rapid.rise:IsPlaying() and rapid.gate:GetAlpha() == 1 and rapid.burn:GetAlpha() == 1, "pressed at Full: the medal rises to the crown, its aura burning")
	Auras(env, { { 3045, 15 } })
	assert(rapid.crowned:IsShown() and rapid.crowned._cooldown == rapid.crowned.timer, "active: the crown's slot shows the aura and its ring drains from the aura's own duration")
	assert(rapid.crowned.aura.loop:IsPlaying() and rapid.hold:GetAlpha() == 1, "active: the crowned aura burns and the seat's own slot drains its ring")
	assert(R.AB.W.LastCall(rapid.crowned.timer, "SetEdgeTexture") and rapid.crowned.timer:GetHideCountdownNumbers() == false, "active: the crown's ring carries a bead and a countdown")
	Cooling(env, 3045, true)
	assert(rapid.lit:GetAlpha() == 0 and not rapid.breath:IsPlaying() and not rapid.aura.loop:IsPlaying(), "cooling: the seat goes steel, its aura out")
	assert(rapid.hair:GetAlpha() == 0.35, "cooling: the gold hairline dims to 0.35, as the approved crest plan's medals do (KSTY-507)")
	assert(R.AB.W.LastCall(rapid.sweep, "SetCooldownFromDurationObject") and R.AB.W.LastCall(rapid.refill, "SetCooldownFromDurationObject") and rapid.refill:GetReverse(),
		"cooling: the dark sweep and the refilling steel ring take the engine's duration object")
	env._now = env._now + 12
	env.C_UnitAuras = env.C_UnitAuras or {}
	env.C_UnitAuras.GetUnitAuraBySpellID = function(unit, id) return unit == "player" and id == 3045 and env._ending or nil end
	env._ending = { auraInstanceID = 1, expirationTime = env._now + 3, duration = 15, sourceUnit = "player" }
	env.FireEvent("UNIT_AURA", "player")
	local flickers = 0
	for _, e in ipairs(ns.SlabRings.state.watched) do
		flickers = flickers + ((e.piece == rapid.lift or e.piece == rapid) and e.flicker and e.flicker:IsPlaying() and 1 or 0)
	end
	assert(flickers > 0, "about to end: the last fifth flickers from the aura's own event")
	assert(rapid.cold:GetAlpha() == 1, "cooling: a steel sigil stays readable above the sweep")
	env._ending = nil
	Auras(env, {})
	assert(rapid.home:IsPlaying() and rapid.burn:GetAlpha() == 0, "ended at Full: the crowned medal cools to steel and folds home")
	env._now = env._now + 120
	assert(Cooled(env, rapid), "ready again: the sweep's own end relights the seat")
	assert(rapid.lit:GetAlpha() == 1 and rapid.relight:IsPlaying() and rapid.flare[1]:IsPlaying() and not rapid.flare[2]:IsPlaying() and rapid.glinting:IsPlaying() and Burning(rapid),
		"ready again at Full: the cooldown event that follows keeps the relight, gold starburst and glint, and the aura burns again")
	-- The approved crest plan (KSTY-507): a ready medal flashes a gold starburst for 0.5 s, and a gold hairline rims every medal, full while ready.
	local star, cells = rapid.flare[1]:GetParent(), rapid.flare[1]._anims[1]
	assert(star._state.Texture[1]:find("Auras\\RailStar.png", 1, true) and star:IsShown() and star.units == 28 * 1.8,
		"the starburst is the Blender sheet, drawn 1.8 times the 28-unit medal across so its rays reach past the rim and stop short of the cooldown row")
	assert(cells._type == "FlipBook" and cells._state.Duration[1] == 0.5 and cells._state.FlipBookFrames[1] == 16 and rapid.flare[1]._state.Looping == nil,
		"the starburst plays its 16 frames once over 0.5 s")
	assert(rapid.hair._state.Texture[1]:find("RailHairline.png", 1, true) and rapid.hair:GetAlpha() == 1, "ready: the medal's gold hairline shows full")
	assert(rapid.cold:GetAlpha() == 0, "ready again: the steel mark goes")
	Clean(env, K)
end

-- The crest's centre rest and the rail's motion are independent: out of combat with nothing targeted the centre calms while every
-- ready medal on both rails keeps burning at Full and a buffed press still burns on the crown; Calm and Off still hold the still.
-- A target, a cleared target and combat each change the rest, so each is followed back to it.
do
	local env, K, ns = New("HUNTER", { known = { 13165, 883, 75, 19574, 3045, 19263, 14305, 1317257 }, tree = 3, size = { 2560, 1440 } })
	local rail = Rail(ns)
	local seats = { rail.made.rapid, rail.made.trap, rail.spare[1] }
	assert(Spares(rail) == "wrath" and seats[1].ready and seats[2].ready and seats[3].ready and K.Store.Module("Medallions").restingCrest ~= false,
		"Rapid Fire, the trap and Bestial Wrath on the second rail are ready, and Calm crest at rest is on")
	local function Rested(step)
		assert(ns.Slab.Resting(), step .. ": the crest rests")
		assert(not ns.Slab.hub.runes.turn:IsPlaying(), step .. ": the crest's rune ring holds still")
		for _, seat in ipairs(seats) do
			assert(Burning(seat) and seat.breath:IsPlaying(), step .. ": the ready " .. seat.key .. " medal burns and breathes")
		end
	end
	Rested("logged in with no target")
	Awake(env)
	env.SetTarget(false)
	env.RunTimers()
	Rested("the target cleared")
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	Rested("out of combat again")
	Cast(env, 3045)
	assert(seats[1].rise:IsPlaying(), "pressed at rest: Rapid Fire rises to the crown")
	Auras(env, { { 3045, 15 } })
	assert(ns.Slab.Resting() and rail.owner == seats[1] and seats[1].crowned:IsShown() and seats[1].crowned.aura.loop:IsPlaying(),
		"active at rest: the crowned Rapid Fire burns while the crest still rests")
	Auras(env, {})
	for _, level in ipairs({ "calm", "off" }) do
		Motion(env, K, level)
		for _, seat in ipairs(seats) do
			assert(Still(seat), "at " .. level .. " with no target the " .. seat.key .. " medal holds its still")
		end
	end
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	Motion(env, K, "calm")
	local rail = Rail(ns)
	local rapid = rail.made.rapid
	assert(rapid.lit:GetAlpha() == 1 and Still(rapid) and not rapid.breath:IsPlaying(), "ready at Calm: the aura stands still and the seat does not breathe")
	Cast(env, 3045)
	assert(not rapid.dip:IsPlaying() and not rapid.flash:IsPlaying() and not rapid.rise:IsPlaying(), "pressed at Calm: no dip, flash or rise")
	Auras(env, { { 3045, 15 } })
	assert(rapid.gate:GetAlpha() == 1 and rapid.crowned:IsShown() and Still(rapid.crowned), "active at Calm: the crown lights in place with a still aura")
	Auras(env, {})
	assert(not rapid.home:IsPlaying(), "ended at Calm: no fold")
	Cooling(env, 3045, true)
	Cooled(env, rapid)
	assert(rapid.relight:IsPlaying() and rapid.flare[2]:IsPlaying() and not rapid.flare[1]:IsPlaying() and not rapid.glinting:IsPlaying(),
		"ready again at Calm: a relight in place and a small gold ring, with no starburst rays or glint")
	Motion(env, K, "off")
	Cooling(env, 3045, true)
	Cooled(env, rapid)
	assert(rapid.lit:GetAlpha() == 1 and not rapid.relight:IsPlaying() and Still(rapid), "ready again at Off: lit with no motion")
	Auras(env, { { 3045, 15 } })
	assert(rapid.gate:GetAlpha() == 0 and rapid.hold:GetAlpha() == 0, "active at Off: no crown and no draining seat")
	local embers = 0
	for _, gate in ipairs(ns.SlabRings.state.embers) do
		if Under(gate, rapid) then
			embers = embers + 1
			assert(Under(gate, rapid.hold) or Under(gate, rapid.gate), "active at Off: every ember on the seat sits under its hidden drain")
		end
	end
	assert(embers > 0, "the seat's embers are measured")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, hiding = true })
	Awake(env)
	local rail = Rail(ns)
	local rapid, wrath = rail.made.rapid, rail.made.wrath
	Cast(env, 3045)
	Auras(env, { { 3045, 15 } })
	Cast(env, 19574)
	assert(wrath.gate:GetAlpha() == 1 and rapid.gate:GetAlpha() == 0, "the newest press takes the crown")
	Slots.Set(env, "pet", { { id = 19574, auraInstanceID = 9, start = env._now, duration = 18 } })
	assert(wrath.gate:GetAlpha() == 1 and rapid.gate:GetAlpha() == 0 and rail.owner == wrath, "the newest running buff owns the crown")
	Slots.Set(env, "pet", nil)
	assert(rapid.gate:GetAlpha() == 1 and wrath.gate:GetAlpha() == 0 and rail.owner == rapid, "when it ends the crown goes back to the buff still running")
	assert(wrath.home:IsPlaying(), "and the ended medal folds home")
	Cast(env, 3045)
	assert(rapid.rise:IsPlaying(), "a press in flight")
	Motion(env, K, "calm")
	assert(not rapid.rise:IsPlaying() and not rapid.aura.loop:IsPlaying() and not rapid.crowned.aura.loop:IsPlaying(), "a motion change stops the rise and the burning auras at once")
	Motion(env, K, "full")
	Cast(env, 3045)
	assert(rapid.crowned.aura.loop:IsPlaying(), "the crown burns again at Full")
	K.Options.Write("ActionBars", "crestRail", false)
	assert(not rail:IsShown(), "switching the rail off hides it")
	assert(not rapid.breath:IsPlaying() and not rapid.aura.loop:IsPlaying() and not rapid.crowned.aura.loop:IsPlaying() and not rapid.rise:IsPlaying(),
		"hiding the rail stops the seat's and the crown's auras and what is in flight")
	local placed = rail.low
	K.Layout.Register(env.CreateFrame("Frame"), "unitframes.castbar.player", { anchor = "CENTER", x = 0, y = 0 })
	K.Layout.SetLive("unitframes.castbar.player", false)
	K.Layout.SetLive("unitframes.castbar.player", true)
	assert(placed == false and rail.low == placed, "the centred cast bar showing does not re-place the hidden rail")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local rapid, wrath = rail.made.rapid, rail.made.wrath
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == 3045 or spell == 19574, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == 19574, isOnGCD = false } end
	rapid.sweep:GetScript("OnCooldownDone")(rapid.sweep)
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(rapid.flare[1]:IsPlaying() and rapid.glinting:IsPlaying() and wrath.lit:GetAlpha() == 0, "a seat ready again plays its starburst while the other still cools")
	Cooled(env, wrath)
	assert(wrath.flare[1]:IsPlaying() and not rapid.flare[1]:IsPlaying() and not rapid.flare[2]:IsPlaying() and not rapid.glinting:IsPlaying(),
		"a newer ready flare stops the whole older flare: its starburst and glint")
	Cast(env, 3045)
	Cast(env, 19574)
	assert(wrath.bursting:IsPlaying() and wrath.flash:IsPlaying() and not rapid.bursting:IsPlaying() and not rapid.flash:IsPlaying(),
		"a newer press stops the older burst and its ring flash together")
	Clean(env, K)
end

-- KSTY-103: Forever documents isOnGCD as trustworthy only while answering SPELL_UPDATE_COOLDOWN
-- (SpellSharedDocumentation.lua, docs/FOREVER_API_AUDIT.md), so a rebuild must never light a cooling seat from it.
-- Each spell's cooldown is { start, duration }, read by both cooldown calls, and its flag is what the game would answer at that
-- moment; reads.rail counts the flag reads SlabRail.lua makes, and reads.secret hides the start and duration.
local function Readings(env)
	local cds, flag, reads = {}, {}, { rail = 0, secret = false }
	env._spellCd = cds
	env.C_Spell.GetSpellCooldown = function(spell)
		local c = cds[spell]
		local start, length = c and c[1] or 0, c and c[2] or 0
		if reads.secret then start, length = env.Secret(start), env.Secret(length) end
		return setmetatable({ isActive = c ~= nil, startTime = start, duration = length, isEnabled = true }, { __index = function(_, key)
			if key ~= "isOnGCD" then return nil end
			if debug.getinfo(2, "S").source == "@KstyleUI_ActionBars/SlabRail.lua" then reads.rail = reads.rail + 1 end
			return flag[spell] or false
		end })
	end
	return cds, flag, reads
end

-- The start and finish of the newest duration object the seat's sweep took after its first `since` ones.
local function Swept(seat, since)
	local calls = R.AB.W.Calls(seat.sweep, "SetCooldownFromDurationObject")
	local d = #calls > since and calls[#calls][1]
	return d and d.start, d and d.finish
end

local function Sweeps(seat)
	return #R.AB.W.Calls(seat.sweep, "SetCooldownFromDurationObject")
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local rapid, intimidate = rail.made.rapid, rail.made.intimidate
	local cds, flag, reads = Readings(env)
	local now = env._now
	cds[3045], cds[19577], flag[19577] = { now, 300 }, { now, 1.5 }, true
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(reads.rail > 0 and rapid.lit:GetAlpha() == 0 and intimidate.lit:GetAlpha() == 1,
		"the cooldown event reads the flag: Rapid Fire's 5 minutes cool and Intimidation's 1.5 s is the global cooldown")
	flag[3045], flag[19577], reads.rail = true, false, 0
	local swept = Sweeps(rapid)
	env.FireEvent("PET_BAR_UPDATE")
	assert(reads.rail == 0, "a rebuild never reads the flag")
	local start, finish = Swept(rapid, swept)
	assert(start == now and finish == now + 300, "the rebuild feeds Rapid Fire's sweep its own 5-minute cooldown")
	assert(rapid.lit:GetAlpha() == 0 and rapid.cold:GetAlpha() == 1 and not Burning(rapid), "a rebuild while the flag reads a stale true keeps Rapid Fire's cooling seat steel")
	assert(intimidate.lit:GetAlpha() == 1 and Burning(intimidate) and not intimidate.relight:IsPlaying() and not intimidate.flare[1]:IsPlaying(),
		"a rebuild in the same global cooldown keeps Intimidation gold and burning, with no flare, whatever the flag reads then")
	Clean(env, K)
end

-- While the rail is off it misses a cooldown event. When it returns, a cooldown whose start or duration differs from the kept
-- global cooldown is one the rail never classified: a later global cooldown, or Rapid Fire's own cooldown from that same start.
for _, case in ipairs({ { "a later start", 2, 1.5, true }, { "a longer duration", 0, 300, false } }) do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local rapid = rail.made.rapid
	local cds, flag = Readings(env)
	local now = env._now
	cds[3045], flag[3045] = { now, 1.5 }, true
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(rapid.lit:GetAlpha() == 1, "Rapid Fire in the global cooldown stays ready")
	K.Options.Write("ActionBars", "crestRail", false)
	cds[3045], flag[3045] = { now + case[2], case[3] }, case[4]
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	flag[3045] = true
	K.Options.Write("ActionBars", "crestRail", true)
	assert(rail.made.rapid == rapid and rapid:IsShown(), "the rail comes back with the same Rapid Fire seat")
	assert(rapid.lit:GetAlpha() == 0 and rapid.cold:GetAlpha() == 1,
		"a cooldown with " .. case[1] .. " than the kept global cooldown, missed while the rail was off, shows steel when it returns, though the flag reads true")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local intimidate = rail.made.intimidate
	local cds, flag = Readings(env)
	K.Options.Write("ActionBars", "crestRail", false)
	cds[19577], flag[19577] = { env._now, 1.5 }, true
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	K.Options.Write("ActionBars", "crestRail", true)
	assert(intimidate.lit:GetAlpha() == 0, "a rebuild in a global cooldown no event read for the rail cannot tell it from Intimidation's own, so the seat shows steel")
	flag[19577] = env.Secret(true)
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(intimidate.lit:GetAlpha() == 0, "a cooldown event whose flag is secret keeps the seat as it stood")
	flag[19577] = true
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(intimidate.lit:GetAlpha() == 1 and Burning(intimidate), "the next readable cooldown event reads only the global cooldown and lights the seat")
	assert(not intimidate.relight:IsPlaying() and not intimidate.flare[1]:IsPlaying() and not intimidate.flare[2]:IsPlaying() and not intimidate.glinting:IsPlaying(),
		"with no relight, flare or glint, as no cooldown of its own ended")
	Clean(env, K)
end

-- A cooldown the event read as Rapid Fire's own stays steel through a rebuild while its start and duration are secret, and keeps
-- its ready cue when the cooldown event that finds it ready, readable again, arrives before the sweep's own end.
do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rapid = Rail(ns).made.rapid
	local cds, flag, reads = Readings(env)
	local now = env._now
	cds[3045] = { now, 300 }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(rapid.lit:GetAlpha() == 0, "the cooldown event reads Rapid Fire's own cooldown")
	reads.secret, flag[3045] = true, true
	local swept = Sweeps(rapid)
	env.FireEvent("PET_BAR_UPDATE")
	local start, finish = Swept(rapid, swept)
	assert(start == now and finish == now + 300, "the rebuild still feeds the sweep the cooldown's duration object")
	assert(rapid.lit:GetAlpha() == 0 and rapid.cold:GetAlpha() == 1 and not Burning(rapid), "a rebuild while the cooldown's start and duration are secret keeps the seat steel")
	env._now = now + 300
	cds[3045], reads.secret = nil, false
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(rapid.lit:GetAlpha() == 1 and rapid.relight:IsPlaying() and rapid.flare[1]:IsPlaying() and rapid.glinting:IsPlaying() and Burning(rapid),
		"the cooldown event that finds it ready before the sweep ends relights it with its starburst and glint")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local rapid, wrath = rail.made.rapid, rail.made.wrath
	local readable = { [3045] = { start = env._now - 10, duration = 15 }, [19574] = { start = env._now - 2, duration = 18 } }
	env.C_UnitAuras = env.C_UnitAuras or {}
	env.C_UnitAuras.GetUnitAuraBySpellID = function(_, id)
		local a = readable[id]
		return a and { auraInstanceID = id, expirationTime = a.start + a.duration, duration = a.duration, sourceUnit = "player" } or nil
	end
	Slots.Set(env, "pet", { { id = 19574, auraInstanceID = 9, start = readable[19574].start, duration = 18 } })
	Auras(env, { { 3045, 15 } })
	assert(rail.owner == wrath and wrath.gate:GetAlpha() == 1 and rapid.gate:GetAlpha() == 0,
		"two buffs already running when the rail binds: the one the auras show began last owns the crown, whatever order the slots report")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	Awake(env)
	local trinket = Rail(ns).made.trinket
	assert(trinket.lit:GetAlpha() == 1, "the trinket seat starts ready")
	env.GetInventoryItemCooldown = function() return env._now, 1.5, 1, true end
	env.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(trinket.lit:GetAlpha() == 1 and trinket.cold:GetAlpha() == 0, "the global cooldown leaves the trinket ready")
	Cast(env, 9002)
	assert(trinket.bursting:IsPlaying() and trinket.dip:IsPlaying(), "the trinket's own use plays its press cue")
	env.GetInventoryItemCooldown = function() return env._now, 120, 1, false end
	env.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(trinket.lit:GetAlpha() == 0 and trinket.cold:GetAlpha() == 1 and R.AB.W.LastCall(trinket.sweep, "SetCooldown"), "its own cooldown turns the seat steel and sweeps")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, hiding = true })
	Awake(env)
	local rail = Rail(ns)
	local rapid, wrath = rail.made.rapid, rail.made.wrath
	Cooling(env, 3045, true)
	K.Options.Write("ActionBars", "crestRail", false)
	assert(not rail:IsVisible(), "switching the rail off hides it")
	assert(not Cooled(env, rapid) and not rapid.flare[1]:IsPlaying() and not rapid.glinting:IsPlaying() and not rapid.breath:IsPlaying() and not rapid.aura.loop:IsPlaying(),
		"a cooldown ending on the hidden rail relights the seat with no flare, breath or burning aura")
	assert(rapid.lit:GetAlpha() == 1, "and the seat is ready when the rail shows again")
	wrath.signal:Play()
	wrath.signal:Stop()
	assert(not wrath.crowned.aura.loop:IsPlaying() and not wrath.home:IsPlaying(), "a crown signal arriving after the rail hides neither burns the crown nor folds home")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	local rail = Rail(ns)
	local rapid, wrath = rail.made.rapid, rail.made.wrath
	local readable = { [3045] = { start = env._now - 2, duration = 15 }, [19574] = { start = env._now - 10, duration = 18 } }
	env.C_UnitAuras = env.C_UnitAuras or {}
	env.C_UnitAuras.GetUnitAuraBySpellID = function(_, id)
		assert(not env._aurasSecret, "the rail reads no aura while auras are secret")
		local a = readable[id]
		return a and { auraInstanceID = id, expirationTime = a.start + a.duration, duration = a.duration, sourceUnit = "player" } or nil
	end
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Auras(env, { { 3045, 15 } })
	Slots.Set(env, "pet", { { id = 19574, auraInstanceID = 9, start = readable[19574].start, duration = 18 } })
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(rail.owner == rapid and rapid.gate:GetAlpha() == 1 and wrath.gate:GetAlpha() == 0,
		"two buffs that opened unseen while auras were secret: once they read, the one that began last owns the crown")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	local rail = Rail(ns)
	env.SetCombat(true)
	K.Options.Write("ActionBars", "crestRail", false)
	assert(rail:IsShown() and Hunter(Seated(ns, "crestCooldowns")) == "" and not Seated(ns, "crestTrinkets"),
		"switched off in combat, the rail stays until the other trackers can take its cues back")
	assert(Seated(ns, "crestAutoShot"), "the Auto Shot ring shows before it is switched off")
	K.Options.Write("ActionBars", "crestAutoShot", false)
	assert(not Seated(ns, "crestAutoShot") and rail:IsShown(), "while the rail waits, every other tracker still updates")
	K.Options.Write("ActionBars", "crestAutoShot", true)
	env.SetCombat(false)
	assert(not Rail(ns) and Seated(ns, "crestTrinkets") and Hunter(Seated(ns, "crestCooldowns")) == "Volley,Paw", "out of combat the rail hands every cue back at once")
	env.SetCombat(true)
	K.Options.Write("ActionBars", "crestRail", true)
	assert(not Rail(ns) and Seated(ns, "crestTrinkets") and Hunter(Seated(ns, "crestCooldowns")) == "Volley,Paw",
		"switched on in combat, the other trackers keep their cues while the rail cannot be placed")
	env.SetCombat(false)
	assert(Rail(ns) and not Seated(ns, "crestTrinkets") and Hunter(Seated(ns, "crestCooldowns")) == "", "out of combat the rail takes them over at once")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	assert(Rail(ns) and not Seated(ns, "crestTrinkets"), "the rail stands with the trinket")
	local claim = ns.SlabSeats.Claim
	ns.SlabSeats.Claim = function(order, specs, crest)
		local kept = {}
		for _, key in ipairs(order) do
			if specs[key].key ~= "crestRail" then kept[#kept + 1] = key end
		end
		return claim(kept, specs, crest)
	end
	ns.SlabTrackers.Update()
	assert(not Rail(ns) and Seated(ns, "crestTrinkets") and Hunter(Seated(ns, "crestCooldowns")) == "Volley,Paw",
		"a rail the update cannot seat leaves the cooldown row's sigils and the crest trinket in place")
	ns.SlabSeats.Claim = claim
	Clean(env, K)
end

do
	local function Refuse(_, _, ns)
		for _, row in ipairs(ns.SlabTrackers.CLASSES.HUNTER) do
			if row.key == "crestRail" then row.build = function() error("the rail's forge is refused") end end
		end
	end
	local env, K, ns = New("HUNTER", { known = BM, trinket = true, before = Refuse })
	local gust = Seated(ns, "crestGust")
	local rapid = false
	for _, id in ipairs(gust and gust.spec.spells or {}) do rapid = rapid or id == 3045 end
	assert(not Rail(ns) and Seated(ns, "crestTrinkets") and Hunter(Seated(ns, "crestCooldowns")) == "Volley,Paw" and rapid,
		"a rail whose build fails from the start leaves the cooldown rim's sigils, Rapid Fire's gust and the crest trinket in place")
	Clean(env, K)
end

local function Railed(rail)
	for _, at in ipairs(rail.seated) do
		if at.key == "trinket" then return at.slot end
	end
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	local worn = { [13] = 5002, [14] = 5002 }
	env.GetInventoryItemID = function(_, slot) return worn[slot] end
	env.FireEvent("PLAYER_EQUIPMENT_CHANGED", 14, true)
	assert(Railed(Rail(ns)) == 13 and Sockets(ns) == "14", "with two trinkets the rail takes the first and the crest keeps the second: " .. Sockets(ns))
	worn[13] = nil
	env.FireEvent("PLAYER_EQUIPMENT_CHANGED", 13, true)
	assert(Railed(Rail(ns)) == 14 and Sockets(ns) == "", "the rail moves to the trinket left, and the crest shows no second socket for it: " .. Sockets(ns))
	worn[13] = 5002
	env.FireEvent("PLAYER_EQUIPMENT_CHANGED", 13, true)
	assert(Railed(Rail(ns)) == 13 and Sockets(ns) == "14", "the rail moves back to slot 13 and the crest takes slot 14 back: " .. Sockets(ns))
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true, secret = true })
	assert(not ns.SlabRail.Holds({ 3045 }) and not ns.SlabRail.Holds(nil, 13), "loading while restricted, before the rail can be built, takes no ability or trinket from the other trackers")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	local rail = Rail(ns)
	assert(rail and Keys(rail) == "wrath,rapid,intimidate,trap,trinket" and ns.SlabRail.Holds({ 3045 }) and not Seated(ns, "crestTrinkets"),
		"once the rail is placed it takes them over")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM })
	Awake(env)
	env.SetCombat(true)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	local rapid = Rail(ns).made.rapid
	Cast(env, 3045)
	Auras(env, { { 3045, 15 } })
	Motion(env, K, "calm")
	Auras(env, {})
	Motion(env, K, "full")
	assert(rapid.burn:GetAlpha() == 0, "under hidden values the crown still empties when the buff ends")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	assert(not Seated(ns, "crestTrinkets") and Rail(ns).made.trinket:IsShown(), "the trinket stands on the rail, not beside the crest")
	local held = Seated(ns, "crestCooldowns")
	assert(held and Hunter(held) == "", "the rail seats Rapid Fire and Bestial Wrath, so the cooldown row shows neither sigil: " .. Hunter(held))
	K.Options.Write("ActionBars", "crestRail", false)
	local row = Seated(ns, "crestCooldowns")
	assert(not Rail(ns) and Seated(ns, "crestTrinkets") and row and Hunter(row) == "Volley,Paw", "switched off, the cooldown row and the crest trinket come back")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = { 13165, 883, 75, 19574, 3045, 19263, 14305, 1317257 }, tree = 3 })
	local rail, row = Rail(ns), Seated(ns, "crestCooldowns")
	assert(rail and Keys(rail) == "rapid,deter,trap,strider" and Spares(rail) == "wrath" and not (row and Hunter(row) ~= ""),
		"a survival rail seats Rapid Fire and Deterrence, fills its free seats with a fire trap and Strider Kick and stands Bestial Wrath on the second rail, so no cooldown row is left")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, trinket = true })
	local holder = env.CreateFrame("Frame")
	K.Layout.Register(holder, "unitframes.castbar.player", { anchor = "CENTER", x = 0, y = 0 })
	local rail = Rail(ns)
	local function Row()
		local ys = {}
		for i, seat in ipairs(rail.order) do ys[i] = select(5, seat:GetPoint(1)) end
		return ys
	end
	K.Layout.SetLive("unitframes.castbar.player", false)
	local ys = Row()
	assert(ys[3] > ys[1] and ys[1] ~= 227, "with the cast bar hidden the seats bow on the arc")
	K.Layout.SetLive("unitframes.castbar.player", true)
	ys = Row()
	assert(ys[1] == 227 and ys[3] == 227 and ys[5] == 227, "with the centred cast bar showing the seats stand in a flat row between the cooldown rows")
	local _, _, _, cx, cy = rail.crown:GetPoint(1)
	assert(cy == 227 and cx < select(4, rail.order[1]:GetPoint(1)), "and the crown leads the row")
	K.Layout.SetLive("unitframes.castbar.player", false)
	ys = Row()
	assert(ys[3] > ys[1] and ys[1] ~= 227, "with the cast bar hidden the seats bow on the arc again")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = BM, frames = true })
	assert(not Rail(ns), "Frames builds no rail")
	Clean(env, K)
end

-- A ready seat's glint crosses its medal on the designed path: it starts 0.4 of the seat left and 0.2 up of the centre and
-- its two moves carry it through the centre to 0.4 right and 0.2 down, on the arc and on the second rail, and the crest's
-- look re-sizing the seats keeps it there. This is the bug where the medals' sizing re-anchored a seat's glint as a
-- socket's, 1 unit up and left of the centre, so its sweep ended off the medal.
do
	local env, K, ns = New("HUNTER", { known = ALL, tree = 1, trinket = true, sigils = true })
	env._resolveRects = true
	local rail = Rail(ns)
	assert(#rail.spare > 0, "a second-rail medal is in the walk")
	local function Crosses(what)
		for _, seat in ipairs(rail.all) do
			local s, g = seat:GetEffectiveScale(), seat.glint:GetEffectiveScale()
			local sx, sy = seat:GetCenter()
			local gx, gy = seat.glint:GetCenter()
			local x, y = (gx * g - sx * s) / s / seat.size, (gy * g - sy * s) / s / seat.size
			assert(math.abs(x + 0.4) < 1e-3 and math.abs(y - 0.2) < 1e-3,
				string.format("%s: %s's glint starts 0.4 of the seat left and 0.2 up of its centre, got %.3f, %.3f", what, seat.key, x, y))
			for order, want in ipairs({ { 0, 0 }, { 0.4, -0.2 } }) do
				for _, anim in ipairs(seat.glinting._anims) do
					if anim._type == "Translation" and anim:GetOrder() == order then
						local dx, dy = anim:GetOffset()
						x, y = x + dx / seat.size, y + dy / seat.size
					end
				end
				assert(math.abs(x - want[1]) < 1e-3 and math.abs(y - want[2]) < 1e-3,
					string.format("%s: %s's glint passes %.1f, %.1f of the seat, got %.3f, %.3f", what, seat.key, want[1], want[2], x, y))
			end
		end
	end
	Crosses("placed")
	K.Options.Write("Crest", "look", "minimal")
	env.RunTimers()
	Crosses("Minimal")
	K.Options.Write("Crest", "look", "full")
	env.RunTimers()
	Crosses("Minimal and back to Full")
	Clean(env, K)
end

print("actionbars crest rail ok")
