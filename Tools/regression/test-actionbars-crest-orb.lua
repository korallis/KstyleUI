-- test-actionbars-crest-orb.lua: every class's crest centrepiece (KstyleUI_ActionBars/SlabOrb.lua) for the mage, hunter, rogue, warrior and paladin, and the mage's rail (SlabRail.lua). The owner asked for the crest's centrepiece to be a power orb tied to the spell effects, clearly showing procs and cooldowns without the Cooldown Manager, and the KSTY-507 plan rebuilt every class's centrepiece as one dark glass orb in the tree's colour, with no race vessel round it: the light fills as the tree's great cooldown returns (Arcane Power, Combustion, Cold Snap else Ice Block; Bestial Wrath or Rapid Fire; Cold Blood, Adrenaline Rush or Premeditation, else Vanish or Evasion; Sweeping Strikes, Death Wish or Last Stand; Divine Favor or Templar's Bulwark) and is grey glass while spent, follows a window or stacks where the tree has one (Expose Prey, Vengeance), and the tree's procs light as sigils inside it, Heating Up, Reckless Swings and Reckoning a share of the rim per stack. The bow, vial, shield and hammer named below are the hunter's, rogue's, warrior's and paladin's orbs, by the names their pieces had before the glass. The rail stands the other cooldowns and racials the owner named, the Shot timer, Stealth veil, Shield Block ward, Holy Shield and the oath stay over the orb, the orb steps aside under Frames or when switched off, secret auras raise no error, and nothing runs OnUpdate. The orb's event animations are in test-actionbars-crest-orb-events.lua.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, New, Seated, Piece, Updating, Clean = R.AB, R.Slots, R.New, R.Seated, R.Piece, R.Updating, R.Clean
local Scene = dofile("Tools/render/scene.lua")
local Png = dofile("Tools/regression/png.lua")

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local FIRE = { 168, 759, 116, 118, 11129, 11113, 12051, 1953, 122, 2136, 2139, 20572 }
local FROST = { 168, 759, 116, 118, 12472, 11426, 11958, 1953, 122, 2136, 2139, 7744 }

local function File(region)
	return (tostring(region:GetTexture()):match("([%w]+)%.png$"))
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

local function Vessel(orb)
	for _, region in ipairs(orb._regions or {}) do
		local file = region.GetTexture and File(region)
		if file and file:find("^Vessel") then return file end
	end
end

-- The KSTY-507 plan rebuilds every class's centrepiece as one dark glass orb, dark until something happens: the ready light
-- burns at 0.34 of the tree's colour, its core star at 0.25, and spent glass keeps 0.3 of orbSpent's grey (SlabOrb.lua's LIGHT,
-- STAR and ASH), which keep the orb's middle under the plan's 30% brightness at rest.
local LIGHT, STAR, ASH = 0.34, 0.25, 0.3

-- Color(ns, school) -> the colour token the orb's class table gives the tree.
local function Color(ns, school)
	for _, tree in ipairs(ns.SlabOrb.CLASSES[ns.class].trees) do
		if tree.school == school then return tree.color end
	end
end

-- Shade(region, K, token, share) -> whether the region is drawn in that share of the token's colour.
local function Shade(region, K, token, share)
	local r, g, b = K.Tokens.Color(token)
	local vr, vg, vb = region:GetVertexColor()
	return math.abs(vr - r * share) + math.abs(vg - g * share) + math.abs(vb - b * share) < 1e-3
end

-- Glass(orb, K, ns) -> nil, or what is wrong with the glass: its light, core, surface line and procs drawn from the glass
-- sheets in the tree's colour (grey while spent), the sheen over them.
local function Glass(orb, K, ns)
	local color = Color(ns, orb.school)
	if not color then return "no tree colour for " .. tostring(orb.school) end
	if not tostring(orb.fill:GetTexture()):find("Medallions[\\/]Glass[\\/]Light%.png$") then return "the light is " .. tostring(orb.fill:GetTexture()) end
	if File(orb.core) ~= "Core" or File(orb.meniscus) ~= "Meniscus" or File(orb.over) ~= "Sheen" then
		return "the core, surface and sheen are " .. tostring(File(orb.core)) .. ", " .. tostring(File(orb.meniscus)) .. ", " .. tostring(File(orb.over))
	end
	local spent = orb.state == "spent"
	if not Shade(orb.fill, K, spent and "orbSpent" or color, spent and ASH or LIGHT) then return "the light is not " .. (spent and "the spent grey" or color) end
	if not Shade(orb.core, K, color, STAR) then return "the core is not " .. color end
	if not R.Tint(orb.meniscus, K, orb.window and color or "orbSpent") then return "the surface line is not " .. (orb.window and color or "orbSpent") end
	for _, lit in ipairs(orb.procs) do
		for _, fire in ipairs(lit.fires) do
			if File(fire) ~= "Sigil" or not R.Tint(fire, K, color) then return "a proc is " .. tostring(File(fire)) .. ", not a sigil in " .. color end
		end
	end
	return nil
end

-- Spell(lit) -> the lowest spell ID the proc's aura slot takes, which names the proc now that every proc is the same sigil.
local function Spell(lit)
	for _, slot in pairs(lit.container._slots) do
		if slot.frame == lit then
			local low
			for id in pairs(slot.candidates.includeSpellIDs) do low = math.min(low or id, id) end
			return low
		end
	end
end

local function Cooling(env, id, left, quiet)
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == id, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function(spell) return spell == id and { start = env._now, finish = env._now + (left or 180) } or { start = 0, finish = 0 } end
	if not quiet then env.FireEvent("SPELL_UPDATE_COOLDOWN") end
end

local function Timed(orb)
	local timed = AB.W.LastCall(orb.bar, "SetTimerDuration")
	return timed and timed[1].finish, timed and timed[3]
end

-- Due(env, orb) -> when the orb's completion timer runs out, or nil while it is clear.
local function Due(env, orb)
	local _, left = Scene.CooldownFraction(env, orb.timer, env._now)
	return left and env._now + left
end

-- Elapse(env, orb, seconds) moves the clock on and, as the engine does, runs the completion timer's OnCooldownDone once the
-- duration it was bound to has run out.
local function Elapse(env, orb, seconds)
	local due = Due(env, orb)
	env._now = env._now + seconds
	if due and due <= env._now then orb.timer:GetScript("OnCooldownDone")(orb.timer) end
end

local function Tree(env, from, to)
	for _, id in ipairs(from) do env._known[id] = nil end
	R.Learn(env, unpack(to))
end

local function Up(env, id, count)
	Slots.Set(env, "player", id and { { id = id, auraInstanceID = id, start = env._now, duration = 15, count = count } } or nil)
end

-- Lit(orb) -> one digit per proc, 1 where its first effect shows.
local function Lit(orb)
	local on = {}
	for i, lit in ipairs(orb.procs) do on[i] = lit.fires[1]:IsVisible() and "1" or "0" end
	return table.concat(on)
end

-- Each tree's orb holds its own great cooldown in its school's light, with no race vessel; the rail stands the rest.
for _, case in ipairs({
	{ known = ARCANE, race = "Human", spell = 12042, school = "Arcane", gone = "power", seats = { "presence", "evocation", "blink", "nova", "blast" } },
	{ known = FIRE, race = "Orc", spell = 11129, school = "Fire", gone = "combustion", seats = { "blastWave", "blast", "bloodFury" } },
	{ known = FROST, race = "Scourge", spell = 12472, school = "Frost", gone = "snap", seats = { "block", "barrier", "forsaken" } },
	{ known = { 168, 116, 11426, 11958, 1953 }, race = "NightElf", spell = 11958, school = "Frost", gone = "block", seats = { "barrier", "blink" } },
}) do
	local env, K, ns = New("MAGE", { known = case.known, before = function(e) e.UnitRace = function() return case.race, case.race, 1 end; e.UnitSex = function() return 2 end end })
	local orb = assert(Seated(ns, "crestOrb"), case.school .. ": a mage's crest shows the power orb")
	assert(orb.spec.spell == case.spell, case.school .. ": the orb holds the tree's great cooldown, not " .. tostring(orb.spec.spell))
	assert(not Glass(orb, K, ns), case.school .. ": the orb is dark glass in the tree's colour (" .. tostring(Glass(orb, K, ns)) .. ")")
	assert(not Vessel(orb), case.race .. ": no race vessel")
	local seats = Seats(ns)
	assert(not seats:find("," .. case.gone .. ",", 1, true), case.school .. ": the rail leaves the orb's cooldown to the orb (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), case.school .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	Clean(env, K)
end

-- The light empties when the great cooldown is spent, fills from the game's own timer and flares when it returns.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Arcane Power ready: the orb is full, its core burning")
	assert(orb.fill.loop:IsPlaying() and orb.core.loop:IsPlaying(), "at full motion the light and the core loop their flip-books")
	Cooling(env, 12042)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent), "spent: the core goes out and the meniscus rides the light's surface")
	local finish, direction = Timed(orb)
	assert(finish == env._now + 180 and direction == env.Enum.StatusBarTimerDirection.ElapsedTime,
		"the light refills from the cooldown's own duration as it elapses, which the game advances")
	assert(Due(env, orb) == env._now + 180, "the completion timer counts the same cooldown (" .. tostring(Due(env, orb)) .. ")")
	Cooling(env, 12042, 60)
	assert(Timed(orb) == env._now + 60 and Due(env, orb) == env._now + 60 and R.Showing(orb.spent),
		"a cooldown cut short while spent moves the light and the completion timer onto the new timer (" .. tostring(Due(env, orb)) .. ")")
	orb.flare.play:Stop()
	Elapse(env, orb, 59)
	assert(R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), "a second before the shortened cooldown ends the orb is still spent")
	Elapse(env, orb, 2)
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent) and orb.flare.play:IsPlaying(), "back: the completion timer ends with the cooldown, the orb is full again and bursts")
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function() return { start = 0, finish = 0 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the cooldown event after the timer agrees the orb is full")
	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	assert(not orb.fill.loop:IsPlaying() and orb.fill:GetAlpha() == 0 and orb.fill.still:GetAlpha() == 1, "Calm holds the light on a still frame")
	K.Options.Write("Medallions", "motion", "full")
	env.RunTimers()
	assert(orb.fill.loop:IsPlaying(), "full motion plays the light again")
	-- The captain's orb plan: at rest the light keeps moving at full pace, no slowed copy of its loop.
	env.SetTarget(false)
	env.RunTimers()
	assert(ns.Slab.Resting(), "no target out of combat: the crest is at rest")
	assert(orb.fill.loop:IsPlaying() and orb.core.loop:IsPlaying() and orb.fill:GetAlpha() == 1 and orb.fill.still:GetAlpha() == 0,
		"at rest under full motion the light and core keep playing their own loops")
	for _, each in ipairs({ { orb.fill, "glassLight" }, { orb.core, "glassCore" } }) do
		local flip = each[1].loop._anims[1]._state
		local _, _, frames, seconds = K.Tokens.Flipbook(each[2])
		assert(flip.FlipBookFrames[1] == frames and flip.Duration[1] == seconds,
			"at rest " .. each[2] .. " runs its " .. frames .. " frames over " .. seconds .. " s (" .. flip.FlipBookFrames[1] .. " over " .. flip.Duration[1] .. ")")
	end
	-- The owner said the out-of-combat orb "moves very slowly" and looks like it is struggling: the nebula held each cell
	-- 0.3 s (16 over 4.8 s). It must change picture at least 10 times a second, the pace of the slowest other ambient loop.
	local nebula = orb.fill.loop._anims[1]._state
	assert(nebula.FlipBookFrames[1] / nebula.Duration[1] >= 10,
		"at rest the nebula changes cell at least 10 times a second (" .. nebula.FlipBookFrames[1] .. " over " .. nebula.Duration[1] .. " s)")
	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	assert(not orb.fill.loop:IsPlaying() and not orb.core.loop:IsPlaying() and orb.fill.still:GetAlpha() == 1, "Calm at rest holds the light still")
	K.Options.Write("Medallions", "motion", "off")
	env.RunTimers()
	assert(not orb.fill.loop:IsPlaying() and not orb.core.loop:IsPlaying(), "motion off at rest plays nothing")
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- The captain's orb plan: ready and spent cross-fade in a quarter second, the leaving layer hides when its fade ends, Off
-- cuts straight to the state, and the cooldown's return flare lasts 0.30 s. Each layer's one fade is turned round on every
-- change, so its curve must follow the crest's easing for the new direction (Core/Tokens.lua's Smoothing, which
-- test-actionbars-crest-motion.lua owns) both ways.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Cooling(env, 12042)
	local out, back = orb.ready.fade, orb.spent.fade
	local EASE = K.Tokens.Smoothing
	local function Fades(cases, when)
		for _, case in ipairs(cases) do
			local alpha = case[1]._anims[1]._state
			local want = case[3] > case[2] and EASE.enter or EASE.exit
			assert(case[1]:IsPlaying() and alpha.FromAlpha[1] == case[2] and alpha.ToAlpha[1] == case[3] and alpha.Duration[1] == 0.25
				and alpha.Smoothing[1] == want, when .. ": a layer fades " .. case[2] .. " to " .. case[3] .. " over 0.25 s, easing "
				.. want .. " (" .. tostring(alpha.Smoothing[1]) .. ")")
		end
	end
	Fades({ { out, 1, 0 }, { back, 0, 1 } }, "spent")
	assert(orb.ready:IsShown(), "the core stays drawn while it fades out")
	out:GetScript("OnFinished")(out)
	assert(not orb.ready:IsShown() and orb.spent:IsShown(), "when its fade ends the core hides, so its loop stops")
	orb.flare.play:Stop()
	Elapse(env, orb, 181)
	assert(orb.ready:IsShown(), "the cooldown's return shows the core again")
	Fades({ { out, 0, 1 }, { back, 1, 0 } }, "ready again")
	local flare, held = orb.flare.play._anims, 0
	for _, step in ipairs(flare) do
		held = held + step._state.Duration[1]
	end
	assert(orb.flare.play:IsPlaying() and math.abs(held - 0.3) < 1e-9 and orb.flare.play.held == held,
		"the return flare plays for 0.30 s and claims the crest for as long (" .. held .. ")")
	K.Options.Write("Medallions", "motion", "off")
	env.RunTimers()
	Cooling(env, 12042)
	assert(not orb.ready:IsShown() and orb.spent:IsShown() and not orb.ready.fade:IsPlaying(), "with motion off the orb cuts straight to spent")
	Clean(env, K)
end

-- The captain's orb plan: a proc enters the orb in a quarter second, growing from 0.85 as it fades in, with no overshoot,
-- played by the engine when the aura shows, on the moving copy that only full motion draws.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	local button = orb.procs[1].fires[1]:GetParent():GetParent()
	local enter = assert(button.enters and button.enters[1], "Clearcasting's light has an entrance")
	local fade, grow = enter._anims[1]._state, enter._anims[2]._state
	assert(fade.FromAlpha[1] == 0 and fade.ToAlpha[1] == 1 and fade.Duration[1] == 0.25,
		"the proc fades in over 0.25 s")
	assert(grow.ScaleFrom[1] == 0.85 and grow.ScaleTo[1] == 1 and grow.Duration[1] == 0.25,
		"and grows from 0.85 to its own size, ending there with no overshoot")
	assert(R.Shown(button, enter), "at full motion the engine plays the entrance when the aura shows")
	K.Options.Write("Medallions", "motion", "off")
	env.RunTimers()
	local lit = orb.procs[1]
	assert(lit.flames:GetAlpha() == 0 and lit.stills:GetAlpha() == 1, "with motion off the proc shows as its still copy, which has no entrance")
	Clean(env, K)
end

-- A changed tree moves the light onto its own cooldown; leaving the crest and coming back reads the cooldown again.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	Cooling(env, 12042, 180)
	Cooling(env, 11129, 45, true)
	Tree(env, ARCANE, FIRE)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(orb.school == "Fire" and R.Showing(orb.spent) and Timed(orb) == env._now + 45 and Due(env, orb) == env._now + 45,
		"a talent swap to a cooling Combustion shows the fire orb on Combustion's own timer, light and completion (" .. tostring(Timed(orb)) .. ", " .. tostring(Due(env, orb)) .. ")")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	Cooling(env, 11129, 30, true)
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.spent) and Timed(orb) == env._now + 30 and Due(env, orb) == env._now + 30,
		"coming back, the orb reads the cooldown afresh, light and completion (" .. tostring(Timed(orb)) .. ", " .. tostring(Due(env, orb)) .. ")")
	Clean(env, K)
end

-- A cooldown event that only reports the global cooldown does not empty the orb.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = true, activeCategory = 133 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the orb full")
	-- Outside the event isOnGCD means nothing (SpellSharedDocumentation.lua), so a rebuild tells the global cooldown by its
	-- recovery category and keeps the orb full.
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = false, activeCategory = 133 } end
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "rebuilt during the global cooldown alone, the orb stays full")
	Clean(env, K)
end

-- The reviewer's finding on the shared cooldown read: an active cooldown whose global cooldown marker is secret is not a
-- confirmed spend, so it neither empties the orb nor arms a flare, while the orb keeps a spend it already confirmed; a real
-- completion flares once, whether the completion timer or the cooldown event reads it over first.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = env.Secret(true), activeCategory = env.Secret(133) } end
	env.C_Spell.GetSpellCooldownDuration = function() return { start = env._now, finish = env._now + 1.5 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "a hidden global cooldown marker leaves the known-ready orb full")
	orb.flare.play:Stop()
	Elapse(env, orb, 2)
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "the global cooldown's timer running out plays no flare")
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function() return { start = 0, finish = 0 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not orb.flare.play:IsPlaying(), "the next readable event after a global cooldown alone plays no flare")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = false, activeCategory = env.Secret(133) } end
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "rebuilt while the recovery category is secret, the orb is not emptied on a guess")
	Cooling(env, 12042, 30)
	assert(R.Showing(orb.spent), "a cooldown event that reads the global cooldown flag false confirms the spend")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = env.Secret(false) } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.spent) and not R.Showing(orb.ready), "a hidden marker on a later event keeps the confirmed spend")
	orb.flare.play:Stop()
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent) and orb.flare.play:IsPlaying(), "the event that reads the cooldown over first flares the orb")
	orb.flare.play:Stop()
	Elapse(env, orb, 31)
	assert(not orb.flare.play:IsPlaying(), "and the completion timer after it does not flare a second time")
	Clean(env, K)
end

-- The reviewer's finding on the completion paths: the timer and the cooldown event settle the same ready state, so a timer-first
-- completion leaves the orb ready to take the next spend at once, and a flare armed by one spell never fires for another.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Cooling(env, 12042, 30)
	orb.flare.play:Stop()
	Elapse(env, orb, 31)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "the completion timer ends the spend first and flares the orb")
	orb.flare.play:Stop()
	Cooling(env, 12042, 30)
	assert(R.Showing(orb.spent) and not R.Showing(orb.ready), "the next confirmed spend empties the orb again with no ready event between")
	Elapse(env, orb, 31)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "and its completion flares again")
	Clean(env, K)
end

do
	local known = {}
	for _, id in ipairs(ARCANE) do if id ~= 12042 then known[#known + 1] = id end end
	local env, K, ns = New("MAGE", { known = known })
	env.SetTarget(true)
	env.RunTimers()
	Cooling(env, 12051, 480)
	local orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.spent), "without Arcane Power the orb holds a spent Evocation")
	-- The crest's rebuild stops whatever its pieces were playing, so the flare is counted where it is asked for.
	local fire, flared = ns.SlabMedals.Fire, 0
	ns.SlabMedals.Fire = function(piece)
		if piece == orb then flared = flared + 1 end
		return fire(piece)
	end
	R.Learn(env, 12042)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and orb.spec.spell == 12042, "learning Arcane Power keeps the same orb on the new spell")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "learning Arcane Power moves the orb onto its ready cooldown")
	assert(flared == 0, "the ready replacement asks for no flare that Evocation's spend armed (" .. flared .. ")")
	Cooling(env, 12042, 30)
	assert(R.Showing(orb.spent), "Arcane Power's own spend empties the orb")
	Elapse(env, orb, 31)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying() and flared == 1, "and its own completion flares it once (" .. flared .. ")")
	ns.SlabMedals.Fire = fire
	Clean(env, K)
end

-- A spent Evocation handing the orb to an Arcane Power that is cooling too re-arms the flare for Arcane Power's own completion.
do
	local known = {}
	for _, id in ipairs(ARCANE) do if id ~= 12042 then known[#known + 1] = id end end
	local env, K, ns = New("MAGE", { known = known })
	env.SetTarget(true)
	env.RunTimers()
	Cooling(env, 12051, 480)
	local orb = Seated(ns, "crestOrb")
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == 12051 or spell == 12042, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function(spell)
		return { start = env._now, finish = env._now + (spell == 12042 and 20 or spell == 12051 and 480 or 0) }
	end
	R.Learn(env, 12042)
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	env.RunTimers()
	assert(orb.spec.spell == 12042 and R.Showing(orb.spent) and Due(env, orb) == env._now + 20, "the orb takes Arcane Power's own cooldown, still spent")
	orb.flare.play:Stop()
	Elapse(env, orb, 21)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "Arcane Power's completion flares the orb")
	Clean(env, K)
end

-- The reviewer's finding on the rail settings: while the orb is due to show, the list offers no seat for the orb's cooldown,
-- and a saved pick of it waits, taking its seat again once the orb is off.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.C_Spell.GetSpellName = function(id) return "spell " .. id end
	local function Offered()
		local values = {}
		for _, option in ipairs(ns.SlabRail.Choices()) do values[#values + 1] = option.value end
		return "," .. table.concat(values, ",") .. ","
	end
	K.Options.Write("ActionBars", "crestRailSeat1", "power")
	env.SetTarget(true)
	env.RunTimers()
	assert(not Offered():find(",power,", 1, true) and Offered():find(",presence,", 1, true),
		"with the orb on, Arcane Power is not offered for a seat: " .. Offered())
	assert(not Seats(ns):find(",power,", 1, true), "the saved Arcane Power pick does not seat beside the orb: " .. Seats(ns))
	assert(K.Options.Read("ActionBars", "crestRailSeat1") == "power", "the saved pick is kept")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Offered():find(",power,", 1, true), "with the orb off, Arcane Power is offered again: " .. Offered())
	local rail = Seated(ns, "crestRail")
	assert(rail.order[1].key == "power", "and the saved pick takes the first seat again (" .. tostring(rail.order[1].key) .. ")")
	Clean(env, K)
end

-- Each tree builds only its own procs, and each lights inside the orb only while its own buff is up; Heating Up fills a third
-- of the rim per stack and Fingers of Frost has a rime per charge.
local function Heat(orb, proc)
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

for _, case in ipairs({
	{ known = ARCANE, school = "Arcane", ids = { 12536, 400589 } },
	{ known = FIRE, school = "Fire", ids = { 12536, 400589, 400625 }, heat = 3 },
	{ known = FROST, school = "Frost", ids = { 12536, 400589, 400670 }, rime = 3 },
}) do
	local env, K, ns = New("MAGE", { known = case.known })
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	local none = ("0"):rep(#case.ids)
	assert(Lit(orb) == none, case.school .. ": the orb holds the tree's " .. #case.ids .. " procs, none lit (" .. Lit(orb) .. ")")
	for i, id in ipairs(case.ids) do
		Up(env, id, 1)
		local want = none:sub(1, i - 1) .. "1" .. none:sub(i + 1)
		assert(Lit(orb) == want, case.school .. ": " .. id .. " lights its own effect alone (" .. Lit(orb) .. ", want " .. want .. ")")
	end
	Up(env, 1326083)
	assert(Lit(orb) == "01" .. none:sub(3), case.school .. ": the other Missile Barrage ID lights the bolts too (" .. Lit(orb) .. ")")
	if case.heat then
		assert(#orb.procs[case.heat].fires == 3, "Heating Up has three stacks")
		-- The owner asked for procs shown clearly: on a full Fire orb, fire drawn over the light itself was lost in its glare, so
		-- each stack burns on the glass's rim, outside the light, and its band is wide enough not to cut the ring's sides.
		local light = orb.fill:GetWidth()
		for n, fire in ipairs(orb.procs[case.heat].fires) do
			assert(fire:GetWidth() > light, "Heating Up's stack " .. n .. " burns outside the light (" .. fire:GetWidth() .. " over " .. light .. ")")
		end
		for _, slot in ipairs(orb.lits) do
			if slot.bar and slot.container == orb.procs[case.heat].container then
				assert(slot.bar._width >= orb.procs[case.heat].fires[1]:GetWidth(), "a Heating Up band spans the whole rim (its geometry reads secret inside the aura slot, so its set width)")
			end
		end
		for count = 1, 3 do
			Up(env, 400625, count)
			assert(Heat(orb, orb.procs[case.heat]) == count, count .. " Heating Up stacks fill " .. count .. " thirds of the rim, not " .. Heat(orb, orb.procs[case.heat]))
		end
	end
	if case.rime then
		assert(#orb.procs[case.rime].fires == 2, "Fingers of Frost has two charges")
		for _, count in ipairs({ 1, 2, 1 }) do
			Up(env, 400670, count)
			assert(Heat(orb, orb.procs[case.rime]) == count, count .. " Fingers of Frost charges light " .. count .. " rimes, not " .. Heat(orb, orb.procs[case.rime]))
		end
	end
	Up(env, nil)
	assert(Lit(orb) == none, case.school .. ": the procs fade when their buffs drop")
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- A talent change rebuilds the orb with the new tree's procs.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	Tree(env, ARCANE, FIRE)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(orb.school == "Fire" and #orb.procs == 3, "Arcane to Fire: the orb is the fire orb with Heating Up (" .. tostring(orb.school) .. ", " .. #orb.procs .. ")")
	Up(env, 400625, 2)
	assert(Heat(orb, orb.procs[3]) == 2, "the new orb's Heating Up takes stacks")
	Clean(env, K)
end

-- Aura data going secret before a pull, and coming back, raises no error and keeps the orb.
do
	local env, K, ns = New("MAGE", { known = ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	Up(env, 400589)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	-- The addon may not read inside the engine's aura slots while auras are secret, so the engine's own view says what shows.
	assert(Slots.Engine(env, Lit, orb) == "01", "as auras go secret the Missile Barrage already up stays lit (" .. Slots.Engine(env, Lit, orb) .. ")")
	Cooling(env, 12042)
	Up(env, 12536)
	assert(Slots.Engine(env, Lit, orb) == "10", "during the freeze the engine swaps in the Clearcasting that rose and drops the Barrage (" .. Slots.Engine(env, Lit, orb) .. ")")
	assert(Seated(ns, "crestOrb") == orb and R.Showing(orb.spent), "while auras are secret the orb stays and the cooldown still empties it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and R.Showing(orb.spent) and Lit(orb) == "10", "after the restriction the orb shows the spent cooldown and the proc that came up during it (" .. Lit(orb) .. ")")
	Clean(env, K)
end

-- Switched off, or under the Frames form, the orb steps aside and Arcane Power returns to the rail; Clearcasting keeps its
-- own ring either way, the orb adding its flood on top.
do
	local env, K, ns = New("MAGE", { known = ARCANE, before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb"), "switched off, no orb shows")
	assert(Seats(ns):find(",power,", 1, true), "switched off, Arcane Power stands on the rail (" .. Seats(ns) .. ")")
	assert(select(2, Piece(ns, "crestClearcasting")), "switched off, Clearcasting has its ring again")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",power,", 1, true) and select(2, Piece(ns, "crestClearcasting")),
		"switched back on, the orb takes Arcane Power and Clearcasting keeps its ring")
	Clean(env, K)
	env, K, ns = New("MAGE", { known = ARCANE, frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no orb")
	assert(select(2, Piece(ns, "crestClearcasting")), "under Frames, Clearcasting keeps its own row")
	Clean(env, K)
end

-- Unbuildable(env, K): the glass's refill arc is a texture only the orb asks for, so failing it fails the orb's build alone.
local function Unbuildable(_, K)
	local texture = K.Tokens.Texture
	K.Tokens.Texture = function(token, ...)
		if token == "glassArc" then error("no arc") end
		return texture(token, ...)
	end
end

-- An orb that fails to build claims nothing: Arcane Power stays on the rail.
do
	local env, K, ns = New("MAGE", { known = ARCANE, before = Unbuildable })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "no orb shows, so none is held")
	assert(Seats(ns):find(",power,", 1, true), "the rail keeps Arcane Power (" .. Seats(ns) .. ")")
	Clean(env, K)
end

-- The hunter's orb: each tree's light holds its own great cooldown, or Expose Prey's window on Survival, with no race vessel
-- (the approved crest plan); the rail stands the rest.
local BM = { 13165, 883, 75, 1130, 2643, 19574, 3045, 19577, 14305 }
local MM = { 13165, 883, 75, 1130, 2643, 3045, 14305, 1310786, 20904 }
local SV = { 13165, 883, 75, 1130, 2643, 3045, 19263, 14305, 1317257, 1310532 }

local function Hunter(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Human", race or "Human", 1 end
		e.UnitSex = function() return 2 end
		if before then before(e, K, ns) end
	end
	return New("HUNTER", opts)
end

-- Over(orb) -> the glass's sheen drawn over the light, or nil if the piece's overlay is some other sheet.
local function Over(orb)
	return orb.over and File(orb.over) == "Sheen" and orb.over or nil
end

for _, case in ipairs({
	{ known = BM, tree = 1, race = "Dwarf", spell = 19574, school = "Beast", gone = "wrath", seats = { "rapid", "intimidate", "trap" } },
	{ known = MM, tree = 2, race = "NightElf", spell = 3045, school = "Marks", gone = "rapid", seats = { "trap", "sniper", "aimed" } },
	{ known = SV, tree = 3, race = "Tauren", spell = 1310532, school = "Survival", window = true, seats = { "rapid", "deter", "trap", "strider" } },
	{ known = { 13165, 883, 75, 3045, 19263, 14305, 1317257 }, tree = 3, race = "Orc", spell = 3045, school = "Survival", gone = "rapid", seats = { "deter", "trap", "strider" } },
	{ known = { 13165, 883, 75 }, tree = 1, race = "Troll", spell = 75, school = "Beast", seats = {} },
}) do
	local env, K, ns = Hunter(case.known, case.tree, case.race)
	local orb = assert(Seated(ns, "crestOrb"), case.school .. ": a hunter's crest shows the bow")
	assert(orb.spec.spell == case.spell and orb.school == case.school, case.school .. ": the bow holds " .. case.spell .. ", not " .. tostring(orb.spec.spell))
	assert(not Glass(orb, K, ns), case.school .. ": the hunter's orb is dark glass in the tree's colour (" .. tostring(Glass(orb, K, ns)) .. ")")
	assert(not Vessel(orb), case.race .. ": no race vessel")
	assert((orb.window == true) == (case.window == true), case.school .. ": the bow follows a window only on Survival with Expose Prey")
	assert(ns.SlabOrb.Held() == (not case.window and case.spell or nil), case.school .. ": the bow holds its cooldown from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), case.school .. ": the rail leaves the bow's cooldown to the bow (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), case.school .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(Updating(orb) == 0, "nothing in the bow runs OnUpdate")
	Clean(env, K)
end

-- Bestial Wrath spent empties the wind, which refills from the game's own timer, and its return flares the bow.
do
	local env, K, ns = Hunter(BM, 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Bestial Wrath ready: the wind is full and the broadhead lit")
	Cooling(env, 19574, 120)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent), "spent: the broadhead goes dark and the gust line rides the wind")
	assert(Timed(orb) == env._now + 120 and Due(env, orb) == env._now + 120, "the wind refills over Bestial Wrath's own two minutes")
	orb.flare.play:Stop()
	Elapse(env, orb, 121)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "back: the wind is full again and the bow flares")
	Clean(env, K)
end

-- Rapid Fire spent on Marksmanship empties the wind and refills over its five minutes; the global cooldown alone leaves it
-- full, and a real return flares once, whether the cooldown event or the completion timer reads it over first.
do
	local env, K, ns = Hunter(MM, 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = true, activeCategory = 133 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the Marksmanship wind full")
	orb.flare.play:Stop()
	Cooling(env, 3045, 300)
	assert(R.Showing(orb.spent) and not R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "Rapid Fire spent: the wind empties with no flare")
	assert(Timed(orb) == env._now + 300, "the wind refills over Rapid Fire's own five minutes")
	env._now = env._now + 300
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "the event that reads Rapid Fire over flares the bow")
	orb.flare.play:Stop()
	orb.timer:GetScript("OnCooldownDone")(orb.timer)
	assert(not orb.flare.play:IsPlaying(), "and the completion timer after it does not flare a second time")
	Clean(env, K)
end

-- Quick Shots keeps its gust with the bow on, and Rapid Fire's buff joins the gust only while neither the bow nor the rail shows Rapid Fire.
do
	local function Gust(ns)
		local gust = Seated(ns, "crestGust")
		local has = {}
		for _, id in ipairs(gust and gust.spec.spells or {}) do has[id] = true end
		return gust ~= nil, has
	end
	for _, case in ipairs({ { MM, 2, "Marksmanship" }, { BM, 1, "Beast Mastery" } }) do
		local known = { 19552 }
		for _, id in ipairs(case[1]) do known[#known + 1] = id end
		local env, K, ns = Hunter(known, case[2])
		local shown, has = Gust(ns)
		assert(shown and has[6150] and not has[3045], case[3] .. ": the bow on, Quick Shots keeps its gust and Rapid Fire's buff stays out of it")
		K.Options.Write("ActionBars", "crestRail", false)
		env.RunTimers()
		shown, has = Gust(ns)
		assert(shown and has[6150] and (has[3045] == true) == (case[2] == 1), case[3] .. ": with the rail off, Rapid Fire's buff joins the gust only where the bow does not hold it")
		Clean(env, K)
	end
end

-- With the bow on, Quick Shots and either Quick Strikes buff each light the gust, and it clears when the buff falls.
do
	local known = { 19552 }
	for _, id in ipairs(MM) do known[#known + 1] = id end
	local env, K, ns = Hunter(known, 2)
	env.SetTarget(true)
	local gust = Seated(ns, "crestGust")
	assert(Seated(ns, "crestOrb") and gust and not gust.lit:IsShown(), "the bow on and no buff: the gust is dark")
	for _, id in ipairs({ 6150, 1299448, 469144 }) do
		Slots.Set(env, "player", { { id = id, auraInstanceID = 1, start = env._now, duration = 12 } })
		assert(gust.lit:IsShown() and gust.lits[#gust.lits]:IsShown(), id .. " up lights the gust beside the bow")
		Slots.Set(env, "player", nil)
		assert(not gust.lit:IsShown(), id .. " gone clears the gust")
	end
	Clean(env, K)
end

-- Survival's wind is Expose Prey's window: it fills when the buff comes up and runs down with its time, and the gust line rides it.
do
	local env, K, ns = Hunter(SV, 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(not orb.fill:IsVisible() and not orb.meniscus:IsVisible() and Over(orb):IsVisible(), "no window: the sheen stands over empty glass")
	Slots.Set(env, "player", { { id = 1310726, auraInstanceID = 1, start = env._now, duration = 10 } })
	local finish, direction = Timed(orb)
	assert(orb.fill:IsVisible() and orb.meniscus:IsVisible() and orb.core:IsVisible(), "Expose Prey up: the wind fills and the broadhead lights")
	assert(finish == env._now + 10 and direction == env.Enum.StatusBarTimerDirection.RemainingTime, "the wind runs down with the window's own ten seconds")
	Slots.Set(env, "player", nil)
	assert(not orb.fill:IsVisible(), "the window closed: the wind is gone")
	assert(Updating(orb) == 0, "nothing in the bow runs OnUpdate")
	Clean(env, K)
end

-- Rapid Killing lights spectral arrows inside the Marksmanship bow only; Beast Mastery builds no proc art.
do
	local env, K, ns = Hunter(MM, 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 1 and Spell(orb.procs[1]) == 415407, "Marksmanship: the orb holds Rapid Killing")
	assert(Lit(orb) == "0", "Rapid Killing down: no arrows")
	Up(env, 415407)
	assert(Lit(orb) == "1", "Rapid Killing up: the spectral arrows circle")
	Up(env, nil)
	assert(Lit(orb) == "0", "and fade when it drops")
	Clean(env, K)
	env, K, ns = Hunter(BM, 1)
	assert(#Seated(ns, "crestOrb").procs == 0, "Beast Mastery: no proc art is built")
	Clean(env, K)
end

-- The Shot timer, the range ring and Hunter's Mark stay drawn over the bow.
do
	local env, K, ns = Hunter(MM, 2)
	env.SetTarget(true)
	env.RunTimers()
	local over = Over(Seated(ns, "crestOrb")):GetParent():GetFrameLevel()
	for _, key in ipairs({ "crestShot", "crestRange", "crestMark" }) do
		local piece = assert(Seated(ns, key), key .. " shows beside the bow")
		assert(piece:GetFrameLevel() > over, key .. " is drawn over the bow (" .. piece:GetFrameLevel() .. " over " .. over .. ")")
	end
	Clean(env, K)
end

-- Aura data going secret mid-window raises no error and keeps the bow; the engine keeps drawing the window.
do
	local env, K, ns = Hunter(SV, 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Slots.Set(env, "player", { { id = 1310726, auraInstanceID = 1, start = env._now, duration = 10 } })
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Slots.Engine(env, function(o) return o.fill:IsVisible() end, orb) == true, "as auras go secret the open window stays drawn")
	Slots.Set(env, "player", nil)
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the bow stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and not orb.fill:IsVisible(), "after the restriction the closed window shows empty")
	Clean(env, K)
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

-- With the rail off the cooldown row stands what the bow does not hold, and takes Bestial Wrath back when the bow is switched off.
do
	local env, K, ns = Hunter(BM, 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[3045] and not rim[19574], "rail off: Rapid Fire stands on the cooldown row and the bow keeps Bestial Wrath")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[3045] and rim[19574], "bow off too: Bestial Wrath goes back to the cooldown row")
	Clean(env, K)
end

-- Changing the style to Frames with the bow still switched on takes the bow away and the row stands Bestial Wrath and Rapid Fire.
do
	local env, K, ns = Hunter(BM, 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	assert(Seated(ns, "crestOrb") and not Rim(ns)[19574], "Medallions: the bow holds Bestial Wrath")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	local rim = Rim(ns)
	assert(K.Options.Read("ActionBars", "crestOrb") ~= false and not Seated(ns, "crestOrb") and rim[19574] and rim[3045], "changed to Frames: the bow leaves and the row's cooldowns take Bestial Wrath and Rapid Fire")
	Clean(env, K)
end

-- Switching the bow off or on while the game holds the crest still keeps one owner: the bow stays as it was until the
-- restriction lifts, then hands Rapid Fire to the rail, or takes it back, in one step.
do
	local env, K, ns = Hunter(MM, 2)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",rapid,", 1, true) and not Rim(ns)[3045], "switched off while restricted, the bow keeps Rapid Fire")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",rapid,", 1, true), "the restriction lifted, Rapid Fire stands on the rail (" .. Seats(ns) .. ")")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",rapid,", 1, true), "switched on while restricted, the rail keeps Rapid Fire and no bow shows beside it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",rapid,", 1, true), "the restriction lifted, the bow takes Rapid Fire back")
	Clean(env, K)
end

-- Survival's bow holds no cooldown, yet switched off mid-window while the game holds the crest it stays, window and all,
-- until the restriction lifts.
do
	local env, K, ns = Hunter(SV, 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Slots.Set(env, "player", { { id = 1310726, auraInstanceID = 1, start = env._now, duration = 10 } })
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(orb and Seated(ns, "crestOrb") == orb and Slots.Engine(env, function(o) return o.fill:IsVisible() end, orb) == true, "switched off mid-window while restricted, the bow and its window stay")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb"), "the restriction lifted, the bow goes")
	Clean(env, K)
end

-- Switched off, or under Frames, the bow steps aside and Bestial Wrath goes back to the rail.
do
	local env, K, ns = Hunter(BM, 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",wrath,", 1, true), "switched off, no bow shows and Bestial Wrath stands on the rail (" .. Seats(ns) .. ")")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",wrath,", 1, true), "switched back on, the bow takes Bestial Wrath")
	Clean(env, K)
	env, K, ns = Hunter(BM, 1, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no bow")
	Clean(env, K)
end

-- The rogue's orb: each tree's light holds its own great cooldown (Cold Blood, Adrenaline Rush or Blade Flurry without it,
-- Premeditation), else Vanish or Evasion before the tree's spell is learned, with no race vessel (the approved crest plan); the rail
-- stands the rest.
local ASSN = { 1752, 2098, 14177, 1857, 5277, 2983, 2094, 1329328 }
local COMBAT = { 1752, 2098, 13750, 13877, 1857, 5277, 2983, 2094 }
local SUB = { 1752, 2098, 1784, 8676, 14183, 14185, 1857, 5277, 2983, 2094, 1316709 }

local function Rogue(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Human", race or "Human", 1 end
		e.UnitSex = function() return 2 end
		if before then before(e, K, ns) end
	end
	return New("ROGUE", opts)
end

-- Procs(orb) -> the spells of the orb's procs in order, comma separated.
local function Procs(orb)
	local names = {}
	for i, lit in ipairs(orb.procs) do names[i] = Spell(lit) end
	return table.concat(names, ",")
end

for _, case in ipairs({
	{ known = ASSN, tree = 1, race = "Dwarf", spell = 14177, school = "Assassination", gone = "cold", procs = "14177,1310703", seats = { "vanish", "evasion", "sprint", "blind" } },
	{ known = COMBAT, tree = 2, race = "Human", spell = 13750, school = "Combat", gone = "rush", procs = "14177", seats = { "flurry", "vanish", "evasion", "sprint", "blind" } },
	{ known = { 1752, 2098, 13877, 1857, 5277, 2983 }, tree = 2, race = "Gnome", spell = 13877, school = "Combat", gone = "flurry", procs = "14177", seats = { "vanish", "evasion", "sprint" } },
	{ known = SUB, tree = 3, race = "NightElf", spell = 14183, school = "Subtlety", gone = "premeditation", procs = "14177,14183,1316709", seats = { "preparation", "vanish", "evasion", "sprint", "blind" } },
	{ known = { 1752, 2098, 1857, 5277 }, tree = 1, race = "Orc", spell = 1857, school = "Assassination", gone = "vanish", procs = "14177,1310703", seats = { "evasion" } },
	{ known = { 1752, 2098, 5277 }, tree = 3, race = "Troll", spell = 5277, school = "Subtlety", gone = "evasion", procs = "14177,14183,1316709", seats = {} },
}) do
	local env, K, ns = Rogue(case.known, case.tree, case.race)
	local orb = assert(Seated(ns, "crestOrb"), case.school .. ": a rogue's crest shows the vial")
	assert(orb.spec.spell == case.spell and orb.school == case.school, case.school .. ": the vial holds " .. case.spell .. ", not " .. tostring(orb.spec.spell))
	assert(not Glass(orb, K, ns), case.school .. ": the rogue's orb is dark glass in the tree's colour (" .. tostring(Glass(orb, K, ns)) .. ")")
	assert(not Vessel(orb), case.race .. ": no race vessel")
	assert(Over(orb) and not orb.window, case.school .. ": the sheen is drawn over the light, and the rogue's orb follows no window")
	assert(Procs(orb) == case.procs, case.school .. ": the vial builds " .. case.procs .. ", not " .. Procs(orb))
	assert(ns.SlabOrb.Held() == case.spell, case.school .. ": the vial holds its cooldown from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not seats:find("," .. case.gone .. ",", 1, true), case.school .. ": the rail leaves the vial's cooldown to the vial (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), case.school .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(Updating(orb) == 0, "nothing in the vial runs OnUpdate")
	Clean(env, K)
end

-- Cold Blood spent empties the vial, which refills over its own three minutes from the game's timer; the global cooldown
-- alone leaves it full, and its return flares the vial once.
do
	local env, K, ns = Rogue(ASSN, 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Cold Blood ready: the vial is full and its heart glows")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = true, activeCategory = 133 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the vial full")
	orb.flare.play:Stop()
	Cooling(env, 14177, 180)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), "spent: the heart goes dark and the surface line rides the poison, with no flare")
	assert(Timed(orb) == env._now + 180 and Due(env, orb) == env._now + 180, "the vial refills over Cold Blood's own three minutes")
	Elapse(env, orb, 181)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "back: the vial is full again and flares")
	orb.flare.play:Stop()
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not orb.flare.play:IsPlaying(), "and the cooldown event after the timer does not flare a second time")
	Clean(env, K)
end

-- The rising light spans the baked glass, so it climbs through the whole cooldown rather than reading empty at first and
-- full before the flare: the fill bar, which clips the light, starts and ends where the light sheet's own pixels do, read
-- from the sheet (alpha 64 or more in any of its frames).
do
	local env, K, ns = Rogue(COMBAT, 2)
	local alpha, w, h = Png.Alpha("Media/Textures/Medallions/Glass/Light.png")
	local cell, top, bottom = h / K.Tokens.Flipbook("glassLight"), 1, 0
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			if alpha(x, y) >= 64 then
				local v = (y % cell) / cell
				top, bottom = math.min(top, v), math.max(bottom, v + 1 / cell)
				break
			end
		end
	end
	local orb = Seated(ns, "crestOrb")
	local _, centre = orb:GetCenter()
	local low, high = (0.5 - bottom) * orb.light, (0.5 - top) * orb.light
	local from, to = orb.bar:GetBottom() - centre, orb.bar:GetTop() - centre
	local slack = orb.light * 0.015
	assert(math.abs(from - low) <= slack and math.abs(to - high) <= slack,
		string.format("the light rises from %.1f to %.1f units about the centre, as the sheet's glass does (%.1f to %.1f)", from, to, low, high))
	Clean(env, K)
end

-- Each proc lights inside the vial only while its own aura is up: Cold Blood's buff on every tree, Venom on Assassination,
-- Premeditation and Death Mark on the target on Subtlety. Venom keeps its ring and Death Mark its brand on the right foot.
do
	local env, K, ns = Rogue(ASSN, 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(Lit(orb) == "00", "Assassination, no buff: nothing lights in the poison")
	Up(env, 14177)
	assert(Lit(orb) == "10", "Cold Blood's buff up: blood threads wind through the poison (" .. Lit(orb) .. ")")
	Up(env, 1310703)
	assert(Lit(orb) == "01", "Venom up: the poison boils (" .. Lit(orb) .. ")")
	local ring = assert(Seated(ns, "crestRing"), "Venom keeps its ring beside the vial")
	assert(Slots.Engine(env, function(r) return r.lit:IsVisible() end, ring) == true, "and the ring lights with it")
	Up(env, nil)
	assert(Lit(orb) == "00", "and both fade when the buff drops")
	Clean(env, K)
	env, K, ns = Rogue(SUB, 3)
	env.SetTarget(true)
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	Up(env, 14183)
	assert(Lit(orb) == "010", "Premeditation up: violet smoke circles in the vial (" .. Lit(orb) .. ")")
	Up(env, nil)
	Slots.Set(env, "target", { { id = 1316709, auraInstanceID = 7, start = env._now, duration = 15, harmful = true } })
	assert(Lit(orb) == "001", "Death Mark on the target: its brand burns in the vial (" .. Lit(orb) .. ")")
	local foot = assert(Seated(ns, "crestFootRight"), "Death Mark keeps its brand on the right foot")
	assert(foot.spec.look == "brand" and Slots.Engine(env, function(f) return f.lit:IsVisible() end, foot) == true, "and the foot's brand burns with it")
	Slots.Set(env, "target", nil)
	assert(Lit(orb) == "000", "the mark gone, the vial's brand fades")
	assert(Updating(orb) == 0, "nothing in the vial runs OnUpdate")
	Clean(env, K)
end

-- In Stealth the veil and the openers are drawn over the vial; the procs' lights sit above the veil, so Premeditation, used
-- from Stealth, still reads.
do
	local env, K, ns = Rogue(SUB, 3)
	env.GetShapeshiftFormID = function() return 30 end
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	local slice = assert(Seated(ns, "crestSlice"), "in Stealth the openers show")
	assert(slice.spec.veil, "and the Stealth veil comes with them")
	local over = Over(orb):GetParent():GetFrameLevel()
	assert(slice:GetFrameLevel() > over and slice:GetFrameLevel() > orb.ready:GetFrameLevel(),
		"the veil and openers are drawn over the vial and its heart (" .. slice:GetFrameLevel() .. " over " .. over .. ")")
	local premeditation
	for _, lit in ipairs(orb.procs) do premeditation = Spell(lit) == 14183 and lit.fires[1] or premeditation end
	local lifted = assert(premeditation, "Subtlety: the vial holds Premeditation"):GetParent():GetFrameLevel()
	assert(lifted > slice:GetFrameLevel(), "Premeditation's light is drawn over the veil (" .. lifted .. " over " .. slice:GetFrameLevel() .. ")")
	Clean(env, K)
end

-- Before the tree's spell is learned the vial holds Vanish, so in Stealth the right shoulder keeps the target's bleeds even with
-- the rail off, and counts Vanish again once the vial is switched off too.
do
	local env, K, ns = Rogue({ 1752, 2098, 1857, 1943 }, 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	env.GetShapeshiftFormID = function() return 30 end
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
	local shoulder = Seated(ns, "crestRupture")
	assert(Seated(ns, "crestOrb").spec.spell == 1857 and shoulder and shoulder.spec.feed == "aura", "the vial holds Vanish: the shoulder keeps the target's bleeds in Stealth")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	shoulder = Seated(ns, "crestRupture")
	assert(shoulder and shoulder.spec.feed == "cooldown", "the vial off too, the shoulder counts Vanish in Stealth again")
	Clean(env, K)
end

-- With the rail off, the vial holding Vanish's cast leaves the cooldown row's Vanish sigil, which burns on Vanish's buff, out
-- of the row, and the row takes it back once the vial is switched off.
do
	local env, K, ns = Rogue({ 1752, 2098, 1857, 5277 }, 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb").spec.spell == 1857 and rim[5277] and not rim[11327], "rail off: the vial holds Vanish and the row stands Evasion without Vanish's sigil")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[11327] and rim[5277], "vial off too: Vanish's sigil goes back to the cooldown row")
	Clean(env, K)
end

-- Aura data going secret with Cold Blood's buff up raises no error and keeps the vial; once the restriction lifts the vial
-- shows the spent cooldown read during it.
do
	local env, K, ns = Rogue(ASSN, 1)
	env.SetTarget(true)
	env.RunTimers()
	Up(env, 14177)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Slots.Engine(env, Lit, orb) == "10", "as auras go secret Cold Blood's buff stays lit (" .. Slots.Engine(env, Lit, orb) .. ")")
	Cooling(env, 14177)
	Up(env, nil)
	assert(Seated(ns, "crestOrb") == orb and R.Showing(orb.spent), "while auras are secret the vial stays and the cooldown still empties it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and R.Showing(orb.spent) and Lit(orb) == "00", "after the restriction the vial shows the spent cooldown and no buff (" .. Lit(orb) .. ")")
	Clean(env, K)
end

-- Switched off, under Frames, or switched either way while the game holds the crest, one owner keeps Adrenaline Rush: the
-- vial, or the rail or the cooldown row once the vial has stepped aside, and the vial takes it back when switched on again.
do
	local env, K, ns = Rogue(COMBAT, 2, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",rush,", 1, true), "switched off, no vial shows and Adrenaline Rush stands on the rail (" .. Seats(ns) .. ")")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",rush,", 1, true), "switched on while restricted, the rail keeps Adrenaline Rush and no vial shows")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",rush,", 1, true), "the restriction lifted, the vial takes Adrenaline Rush")
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",rush,", 1, true), "switched off while restricted, the vial keeps Adrenaline Rush")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",rush,", 1, true), "the restriction lifted, Adrenaline Rush goes back to the rail (" .. Seats(ns) .. ")")
	K.Options.Write("ActionBars", "crestOrb", true)
	K.Options.Write("ActionBars", "crestRail", false)
	env.RunTimers()
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[13877] and not rim[13750], "rail off: Blade Flurry stands on the cooldown row and the vial keeps Adrenaline Rush")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[13750] and rim[13877], "vial off too: Adrenaline Rush goes back to the cooldown row")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Rim(ns)[13750], "vial on again: it takes Adrenaline Rush from the row")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[13750] and rim[13877], "changed to Frames: the vial leaves and the row's cooldowns take Adrenaline Rush and Blade Flurry")
	Clean(env, K)
	env, K, ns = Rogue(COMBAT, 2, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no vial")
	Clean(env, K)
end

-- The warrior's orb (the orb plan's second piece): each tree's light holds its own great cooldown, Sweeping Strikes on
-- Arms, Death Wish on Fury and Last Stand on Protection, else Recklessness, else Heroic Strike; the rail stands the rest.
local ARMS = { 1719, 871, 2687, 20230, 12292 }
local FURY = { 1719, 871, 2687, 12328, 12319 }
local PROT = { 1719, 871, 2687, 12975, 2565, 23925 }

local function Warrior(known, tree, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return "Orc", "Orc", 2 end
		e.UnitSex = function() return 2 end
		e.GetShapeshiftFormID = function() return e._form end
		if before then before(e, K, ns) end
	end
	return New("WARRIOR", opts)
end

for _, case in ipairs({
	{ known = ARMS, tree = 1, spell = 12292, school = "Arms", gone = "sweeping", seats = { "reck", "wall", "bloodrage", "retaliation" } },
	{ known = FURY, tree = 2, spell = 12328, school = "Fury", gone = "wish", seats = { "reck", "wall", "bloodrage" } },
	{ known = PROT, tree = 3, spell = 12975, school = "Prot", gone = "stand", seats = { "reck", "wall", "bloodrage" } },
	{ known = { 1719, 871 }, tree = 3, spell = 1719, school = "Prot", gone = "reck", seats = { "wall" } },
	{ known = { 78 }, tree = 2, spell = 78, school = "Fury", seats = {} },
}) do
	local env, K, ns = Warrior(case.known, case.tree)
	local orb = assert(Seated(ns, "crestOrb"), case.school .. ": a warrior's crest shows the shield")
	assert(orb.spec.spell == case.spell and orb.school == case.school, case.school .. ": the shield holds " .. case.spell .. ", not " .. tostring(orb.spec.spell))
	assert(not Glass(orb, K, ns), case.school .. ": the warrior's orb is dark glass in the tree's colour (" .. tostring(Glass(orb, K, ns)) .. ")")
	assert(not Vessel(orb), "no race vessel")
	assert(ns.SlabOrb.Held() == case.spell, case.school .. ": the shield holds its cooldown from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), case.school .. ": the rail leaves the shield's cooldown to the shield (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), case.school .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(Updating(orb) == 0, "nothing in the shield runs OnUpdate")
	Clean(env, K)
end

-- Only the glass sheets the shown tree uses load: a fresh build of each tree, Fury with and without its
-- procs, draws exactly these centrepiece sheets anywhere on the crest, and no race vessel; a proc's sigil loads only where
-- the tree has a proc, and the ray-free corona only where a flare sits in an aura slot (a proc's, or a great cooldown read from an aura) and keeps it for Calm.
local function Sheets(frame, out)
	for _, region in ipairs(frame._regions or {}) do
		local path = region.GetTexture and region:GetTexture()
		local name = path and tostring(path):match("Medallions[\\/]([%w]+[\\/][%w]+)%.png$")
		if name and (name:find("^Glass") or name:find("^Orbs")) then out[name:gsub("\\", "/")] = true end
	end
	for _, kid in ipairs(frame._kids or {}) do Sheets(kid, out) end
	return out
end
for _, case in ipairs({
	{ known = ARMS, tree = 1, want = "Glass/Core Glass/Corona Glass/Light Glass/Meniscus Glass/Orb Glass/Sheen" },
	{ known = FURY, tree = 2, want = "Glass/Core Glass/Corona Glass/CoronaCalm Glass/Light Glass/Meniscus Glass/Orb Glass/Sheen Glass/Sigil" },
	{ known = { 1719, 871, 12328 }, tree = 2, want = "Glass/Core Glass/Corona Glass/CoronaCalm Glass/Light Glass/Meniscus Glass/Orb Glass/Sheen Glass/Sigil" },
	{ known = PROT, tree = 3, want = "Glass/Core Glass/Corona Glass/Light Glass/Meniscus Glass/Orb Glass/Sheen" },
}) do
	local env, K, ns = Warrior(case.known, case.tree)
	local list = {}
	for name in pairs(Sheets(ns.SlabTrackers.state.forms.crest.frame, {})) do list[#list + 1] = name end
	table.sort(list)
	assert(table.concat(list, " ") == case.want, "tree " .. case.tree .. " loads only its own sheets: " .. table.concat(list, " "))
	Clean(env, K)
end

-- Each tree's spell spent empties the fire, which refills over that spell's own cooldown; the global cooldown alone leaves it full,
-- and its return flares the shield once.
for _, case in ipairs({
	{ known = ARMS, tree = 1, spell = 12292, name = "Sweeping Strikes", left = 30 },
	{ known = FURY, tree = 2, spell = 12328, name = "Death Wish", left = 180 },
	{ known = PROT, tree = 3, spell = 12975, name = "Last Stand", left = 180 },
}) do
	local env, K, ns = Warrior(case.known, case.tree)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(orb.spec.spell == case.spell and R.Showing(orb.ready) and not R.Showing(orb.spent), case.name .. " ready: the fire is full and the blades lit")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = true, activeCategory = 133 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), case.name .. ": the global cooldown alone leaves the fire full")
	orb.flare.play:Stop()
	Cooling(env, case.spell, case.left)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), case.name .. " spent: the blades go dark and the fire's surface rides it down, with no flare")
	local finish, direction = Timed(orb)
	assert(finish == env._now + case.left and direction == env.Enum.StatusBarTimerDirection.ElapsedTime and Due(env, orb) == env._now + case.left,
		"the fire refills over " .. case.name .. "'s own " .. case.left .. " seconds, which the game advances")
	Elapse(env, orb, case.left - 1)
	assert(R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), "a second before " .. case.name .. " returns the shield is still spent")
	Elapse(env, orb, 2)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), case.name .. " back: the fire is full again and the shield flares")
	orb.flare.play:Stop()
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function() return { start = 0, finish = 0 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "and the cooldown event after the timer does not flare a second time")
	Clean(env, K)
end

-- Fury's shield holds Gore Drinker's trails, lit while its buff is up, and Reckless Swings' arcs, a quarter of the rim per stack, built
-- only while Flurry or Sweeping Strikes takes the hip groove where Reckless Swings would otherwise stand; Arms and Protection build none.
do
	local env, K, ns = Warrior(FURY, 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and Spell(orb.procs[1]) == 1323969 and #orb.procs[2].fires == 4 and Spell(orb.procs[2]) == 1329555,
		"Fury with Flurry: the shield holds Gore Drinker and Reckless Swings' four stacks")
	assert(Lit(orb) == "00", "nothing up: no trails, no arcs (" .. Lit(orb) .. ")")
	Up(env, 1323969)
	assert(Lit(orb) == "10", "Gore Drinker up lights its trails alone (" .. Lit(orb) .. ")")
	for _, count in ipairs({ 1, 2, 3, 4, 2 }) do
		Up(env, 1329555, count)
		assert(Heat(orb, orb.procs[2]) == count, count .. " Reckless Swings stacks fill " .. count .. " quarters of the rim, not " .. Heat(orb, orb.procs[2]))
	end
	local light = orb.fill:GetWidth()
	for n, fire in ipairs(orb.procs[2].fires) do
		assert(fire:GetWidth() > light, "Reckless Swings' stack " .. n .. " burns on the rim, outside the fire (" .. fire:GetWidth() .. " over " .. light .. ")")
	end
	Up(env, nil)
	assert(Lit(orb) == "00" and Heat(orb, orb.procs[2]) == 0, "both fade when their buffs drop")
	assert(Updating(orb) == 0, "nothing in the shield runs OnUpdate")
	Clean(env, K)
	env, K, ns = Warrior({ 1719, 871, 12328 }, 2)
	orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 1 and Spell(orb.procs[1]) == 1323969, "Fury with neither Flurry nor Sweeping Strikes: Reckless Swings keeps the hip groove and the shield builds Gore Drinker alone")
	-- Learning or unlearning Flurry without a reload moves Reckless Swings between the groove and the shield, never both or neither.
	local function Homes()
		local groove = Seated(ns, "crestHipRight")
		local rim = 0
		for _, proc in ipairs(Seated(ns, "crestOrb").procs) do
			if Spell(proc) == 1329555 then rim = rim + 1 end
		end
		local grooved = groove and groove.spec.spells and groove.spec.spells[1] == 1329555 and 1 or 0
		return rim, grooved
	end
	env._known[1329555] = true
	env.FireEvent("SPELLS_CHANGED")
	local rim, grooved = Homes()
	assert(rim == 0 and grooved == 1, "Reckless Swings known without Flurry: the hip groove shows it and the shield does not (" .. rim .. ", " .. grooved .. ")")
	R.Learn(env, 12319)
	rim, grooved = Homes()
	assert(rim == 1 and grooved == 0, "Flurry learned: the groove shows Flurry and Reckless Swings moves into the shield (" .. rim .. ", " .. grooved .. ")")
	env._known[12319] = nil
	env.FireEvent("SPELLS_CHANGED")
	rim, grooved = Homes()
	assert(rim == 0 and grooved == 1, "Flurry unlearned: Reckless Swings goes back to the groove alone (" .. rim .. ", " .. grooved .. ")")
	-- Learning Flurry while auras are secret keeps the built shield, its Death Wish and the groove's Reckless Swings until the
	-- restriction lifts, then moves them together. A fresh character, so neither new piece was built before the restriction.
	Clean(env, K)
	env, K, ns = Warrior({ 1719, 871, 12328, 1329555 }, 2)
	orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	R.Learn(env, 12319)
	-- The shield's own proc art sits inside engine aura buttons, which the addon may not read while auras are secret.
	local groove = Seated(ns, "crestHipRight")
	assert(Seated(ns, "crestOrb") == orb and orb:IsVisible() and ns.SlabOrb.Held() == 12328, "Flurry learned while restricted: the same shield stays and holds Death Wish")
	assert(groove and groove.spec.spells[1] == 1329555, "and the groove keeps Reckless Swings")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	rim, grooved = Homes()
	assert(Seated(ns, "crestOrb") and ns.SlabOrb.Held() == 12328 and rim == 1 and grooved == 0, "restriction over: the shield holds Death Wish with Reckless Swings and the groove shows Flurry (" .. rim .. ", " .. grooved .. ")")
	-- With both pieces of each display built, a restricted unlearn and relearn still moves the shield and the groove together.
	for _, step in ipairs({ { learn = false, rim = 0 }, { learn = true, rim = 1 } }) do
		orb = Seated(ns, "crestOrb")
		groove = Seated(ns, "crestHipRight")
		local before = groove.spec.spells[1]
		env._aurasSecret = true
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		env._known[12319] = step.learn or nil
		env.FireEvent("SPELLS_CHANGED")
		assert(Seated(ns, "crestOrb") == orb and orb:IsVisible() and ns.SlabOrb.Held() == 12328, "Flurry " .. (step.learn and "relearned" or "unlearned") .. " while restricted: the same shield stays and holds Death Wish")
		assert(Seated(ns, "crestHipRight").spec.spells[1] == before, "and the groove keeps what it showed (" .. Seated(ns, "crestHipRight").spec.spells[1] .. ")")
		env._aurasSecret = false
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		env.RunTimers()
		rim, grooved = Homes()
		assert(ns.SlabOrb.Held() == 12328 and rim == step.rim and grooved == 1 - step.rim, "restriction over after Flurry " .. (step.learn and "relearned" or "unlearned") .. ": Reckless Swings shows once (" .. rim .. ", " .. grooved .. ")")
	end
	Clean(env, K)
	for _, each in ipairs({ { ARMS, 1 }, { PROT, 3 } }) do
		env, K, ns = Warrior(each[1], each[2])
		assert(#Seated(ns, "crestOrb").procs == 0, "tree " .. each[2] .. ": no proc art is built")
		Clean(env, K)
	end
end

-- In Defensive Stance the Shield Block ward stays drawn over Protection's shield.
do
	local env, K, ns = Warrior(PROT, 3, { before = function(e) e._form = 18 end })
	env.SetTarget(true)
	env.RunTimers()
	local over = Over(Seated(ns, "crestOrb")):GetParent():GetFrameLevel()
	local ward
	for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
		if p.spec.key == "crestHipRight" and p:IsShown() then ward = p end
	end
	assert(ward and ward.spec.look == "ward", "Defensive Stance: Shield Block's ward shows")
	assert(ward:GetFrameLevel() > over, "the ward is drawn over the shield (" .. ward:GetFrameLevel() .. " over " .. over .. ")")
	local function Warded(p)
		for _, lit in ipairs(p.lits or {}) do
			if lit:IsShown() then return true end
		end
		return false
	end
	assert(not Warded(ward), "Shield Block down: the ward is steel")
	Slots.Set(env, "player", { { id = 2565, auraInstanceID = 2565, start = env._now, duration = 5, count = 2 } })
	assert(Warded(ward) and ward:IsVisible() and ward:GetFrameLevel() > over, "Shield Block up: the ward lights over the shield")
	assert(Seated(ns, "crestOrb"):IsVisible(), "and the shield still shows beneath it")
	Clean(env, K)
end

-- A shield that cannot build gives its spell back: Death Wish stays on the rail.
do
	local env, K, ns = Warrior(FURY, 2, { before = Unbuildable })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "no shield shows, so none is held")
	assert(Seats(ns):find(",wish,", 1, true), "the rail keeps Death Wish (" .. Seats(ns) .. ")")
	Clean(env, K)
end

-- Changing the style to Frames in combat waits for combat to end with the shield still holding Death Wish; then the crest and the
-- shield go and the cooldown row stands Death Wish, and changing back brings the shield back with it.
do
	local env, K, ns = Warrior(FURY, 2, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	assert(Seated(ns, "crestOrb") and not Rim(ns)[12328], "Medallions: the shield holds Death Wish")
	env.SetCombat(true)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and ns.SlabOrb.Held() == 12328, "changed to Frames in combat: the change waits and the shield keeps Death Wish")
	env.SetCombat(false)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held() and Rim(ns)[12328], "combat over: nothing holds Death Wish and the row stands it")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and ns.SlabOrb.Held() == 12328 and not Rim(ns)[12328], "back to Medallions: the shield takes Death Wish again")
	Clean(env, K)
end

-- With the rail off the cooldown row stands what the shield does not hold: Last Stand, cast as one spell and buffed as another,
-- stays with the shield, and goes back to the row when the shield is switched off or the style changes to Frames.
do
	local env, K, ns = Warrior(PROT, 3, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[1719] and rim[871] and not rim[12976], "rail off: Recklessness and Shield Wall stand on the cooldown row and the shield keeps Last Stand")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[12976], "shield off too: Last Stand goes back to the cooldown row")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Rim(ns)[12976], "switched back on, the shield takes Last Stand again")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Rim(ns)[12976], "changed to Frames: the shield leaves and the row stands Last Stand")
	Clean(env, K)
end

-- Switched off, or under Frames, the shield steps aside and Death Wish goes back to the rail; switched off while the game holds the
-- crest, the shield keeps Death Wish until the restriction lifts, then hands it over in one step.
do
	local env, K, ns = Warrior(FURY, 2, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held() and Seats(ns):find(",wish,", 1, true), "switched off, no shield shows and Death Wish stands on the rail (" .. Seats(ns) .. ")")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(orb and not Seats(ns):find(",wish,", 1, true), "switched back on, the shield takes Death Wish")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",wish,", 1, true), "switched off while restricted, the shield keeps Death Wish")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",wish,", 1, true), "the restriction lifted, Death Wish stands on the rail (" .. Seats(ns) .. ")")
	Clean(env, K)
	env, K, ns = Warrior(FURY, 2, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no shield")
	Clean(env, K)
end

-- Aura data going secret with Gore Drinker up raises no error and keeps the shield; after the restriction the trails show its state.
do
	local env, K, ns = Warrior(FURY, 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Up(env, 1323969)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Up(env, nil)
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the shield stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and Lit(orb) == "00", "after the restriction the dropped Gore Drinker shows dark (" .. tostring(orb and Lit(orb)) .. ")")
	Clean(env, K)
end


-- The paladin's orb (the orb plan's third piece): each tree's light holds its own great cooldown, Divine Favor on Holy and
-- Templar's Bulwark on Protection, or Vengeance's five stacks on Retribution, and falls back to Lay on Hands before the tree's
-- spell is learned; the rail stands the rest.
local HOLY = { 20154, 20271, 10310, 20216, 10333 }
local BULWARK = { 20154, 20271, 10310, 1311015, 20925, 20177, 1020 }
local RET = { 20154, 20271, 10310, 20049, 1020 }

local function Paladin(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Human", race or "Human", 1 end
		e.UnitSex = function() return 2 end
		if before then before(e, K, ns) end
	end
	return New("PALADIN", opts)
end

-- Hammer(orb) -> the glass's sheen drawn over the paladin's light, or nil if the piece's overlay is some other sheet.
local function Hammer(orb)
	return orb.over and File(orb.over) == "Sheen" and tostring(orb.over:GetTexture()):find("Medallions[\\/]Glass[\\/]") and orb.over or nil
end

for _, case in ipairs({
	{ known = HOLY, tree = 1, race = "Human", spell = 20216, school = "Holy", gone = "favor", seats = { "hands" } },
	{ known = BULWARK, tree = 2, race = "Dwarf", spell = 1311015, school = "Prot", gone = "bulwark", seats = { "shield", "hands" } },
	{ known = RET, tree = 3, race = "Scourge", spell = 20049, school = "Ret", window = true, seats = { "shield", "hands" } },
	{ known = { 20154, 20271, 10310, 1020 }, tree = 3, race = "Dwarf", spell = 10310, school = "Ret", gone = "hands", seats = { "shield" } },
	{ known = { 20154, 20271, 10310, 1020 }, tree = 1, race = "Human", spell = 10310, school = "Holy", gone = "hands", seats = { "shield" } },
	{ known = { 20154 }, tree = 2, race = "Human", spell = 20154, school = "Prot", seats = {}, rest = true },
	{ known = { 21084 }, tree = 1, race = "Human", spell = 21084, school = "Holy", seats = {}, rest = true },
}) do
	local env, K, ns = Paladin(case.known, case.tree, case.race)
	local orb = assert(Seated(ns, "crestOrb"), case.school .. ": a paladin's crest shows the hammer")
	assert(orb.spec.spell == case.spell and orb.school == case.school, case.school .. ": the hammer holds " .. tostring(case.spell) .. ", not " .. tostring(orb.spec.spell))
	assert(not Glass(orb, K, ns), case.school .. ": the paladin's orb is dark glass in the tree's colour (" .. tostring(Glass(orb, K, ns)) .. ")")
	assert(not Vessel(orb), case.race .. ": no race vessel")
	assert((orb.window == true) == (case.window == true), case.school .. ": the hammer follows stacks only on Retribution with Vengeance")
	assert(ns.SlabOrb.Held() == (not case.window and case.spell or nil), case.school .. ": the hammer holds its cooldown from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), case.school .. ": the rail leaves the hammer's cooldown to the hammer (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), case.school .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(not case.rest or (R.Showing(orb.ready) and not R.Showing(orb.spent)), case.school .. ": a starter's Seal of Righteousness holds the sunburst full at rest")
	assert(Updating(orb) == 0, "nothing in the hammer runs OnUpdate")
	Clean(env, K)
end

-- Back(env, orb, name): once the return has flared, the cooldown event that follows it agrees the hammer is full and flares
-- nothing more.
local function Back(env, orb, name)
	orb.flare.play:Stop()
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function() return { start = 0, finish = 0 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), name .. ": the cooldown event after the return keeps the hammer full and flares it only once")
end

-- Templar's Bulwark spent empties the sunburst, which refills over its own five minutes; the global cooldown alone leaves it
-- full, and its return flares the hammer once.
do
	local env, K, ns = Paladin(BULWARK, 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Templar's Bulwark ready: the sunburst is full and the sun stone lit")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = true, activeCategory = 133 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the sunburst full")
	orb.flare.play:Stop()
	Cooling(env, 1311015, 300)
	assert(R.Showing(orb.spent) and not R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "spent: the sun stone goes dark and the fill line rides the sunburst")
	assert(Timed(orb) == env._now + 300 and Due(env, orb) == env._now + 300, "the sunburst refills over Templar's Bulwark's own five minutes")
	Elapse(env, orb, 299)
	assert(R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), "a second before it returns the hammer is still spent")
	Elapse(env, orb, 2)
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "back: the sunburst is full again and the hammer flares")
	Back(env, orb, "Templar's Bulwark")
	Clean(env, K)
end

-- Divine Favor starts its cooldown only once its buff is used: while the buff waits the sunburst stays full and the favour
-- lights inside the hammer; used, the sunburst empties over its two minutes.
do
	local env, K, ns = Paladin(HOLY, 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(Lit(orb) == "00", "Holy: the hammer holds Divine Favor and Infusion of Light, none lit (" .. Lit(orb) .. ")")
	Up(env, 20216)
	assert(Lit(orb) == "10" and R.Showing(orb.ready) and not R.Showing(orb.spent), "Divine Favor waiting: its crown lights and the sunburst stays full")
	assert(not orb.flare.play:IsPlaying(), "Divine Favor waiting: the hammer flares only when the cooldown returns, not when the favour lights")
	Up(env, nil)
	Cooling(env, 20216, 120)
	assert(Lit(orb) == "00" and R.Showing(orb.spent) and Timed(orb) == env._now + 120, "Divine Favor used: the crown goes and the sunburst refills over two minutes")
	assert(not orb.flare.play:IsPlaying(), "Divine Favor used: the spend flares nothing")
	Elapse(env, orb, 119)
	assert(R.Showing(orb.spent) and not orb.flare.play:IsPlaying(), "a second before Divine Favor returns the hammer is still spent")
	Elapse(env, orb, 2)
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent) and orb.flare.play:IsPlaying(), "Divine Favor back: the sunburst is full again and the hammer flares")
	Back(env, orb, "Divine Favor")
	Clean(env, K)
end

-- Retribution's sunburst is Vengeance: it fills a fifth per stack, keeps its sun stone lit while any stack is up, and builds
-- no cooldown timer.
do
	local env, K, ns = Paladin(RET, 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(not orb.timer and #orb.procs == 0, "Retribution: no cooldown timer and no proc art is built")
	assert(not orb.fill:IsVisible() and not orb.meniscus:IsVisible() and Hammer(orb):IsVisible(), "no Vengeance: the hammer stands over an empty sunburst")
	for _, count in ipairs({ 1, 3, 5, 2 }) do
		Up(env, 20050, count)
		local low, high = orb.bar:GetMinMaxValues()
		assert(low == 0 and high == 5 and orb.bar._count == count, count .. " Vengeance stacks fill " .. count .. " fifths of the sunburst (" .. tostring(orb.bar._count) .. " of " .. high .. ")")
		assert(orb.fill:IsVisible() and orb.core:IsVisible(), count .. " Vengeance stacks light the sunburst and the sun stone")
	end
	Up(env, nil)
	assert(not orb.fill:IsVisible(), "Vengeance gone: the sunburst is empty")
	assert(Updating(orb) == 0, "nothing in the hammer runs OnUpdate")
	Clean(env, K)
end

-- Protection lights Shieldsworn inside the hammer and Reckoning's stored attacks as a quarter of the rim each.
do
	local env, K, ns = Paladin(BULWARK, 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and Spell(orb.procs[1]) == 1328544 and Spell(orb.procs[2]) == 1326084, "Protection: the orb holds Shieldsworn and Reckoning")
	assert(Lit(orb) == "00", "no buff: nothing lit")
	Up(env, 1328544)
	assert(Lit(orb) == "10", "Shieldsworn up: its ward lights alone (" .. Lit(orb) .. ")")
	assert(#orb.procs[2].fires == 4, "Reckoning has four stacks")
	for _, count in ipairs({ 1, 2, 4, 3 }) do
		Up(env, 1326084, count)
		assert(Heat(orb, orb.procs[2]) == count, count .. " Reckoning stacks light " .. count .. " quarters of the rim, not " .. Heat(orb, orb.procs[2]))
	end
	Up(env, 426065)
	assert(Lit(orb) == "00", "Infusion of Light lights nothing in the Protection hammer")
	Up(env, nil)
	Clean(env, K)
	env, K, ns = Paladin(HOLY, 1)
	env.SetTarget(true)
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	Up(env, 426065)
	assert(Lit(orb) == "01", "Holy: Infusion of Light lights its motes alone (" .. Lit(orb) .. ")")
	Up(env, 1328544)
	assert(Lit(orb) == "00", "Shieldsworn lights nothing in the Holy hammer")
	Clean(env, K)
end

-- Holy Shield's ward and the Holy oath's arcs stay drawn over the hammer, and the hammer over its tree's procs.
do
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
	for _, case in ipairs({ { BULWARK, 2, "crestRing", "Holy Shield's ward" }, { { 20154, 20271, 20216, 20473, 1328548 }, 1, "crestHipRight", "the oath" } }) do
		local env, K, ns = Paladin(case[1], case[2])
		env.SetTarget(true)
		env.RunTimers()
		local over = Drawn(Seated(ns, "crestOrb"), math.max)
		local piece = Drawn(assert(Seated(ns, case[3]), case[4] .. " shows beside the hammer"), math.min)
		assert(piece > over, case[4] .. " is drawn over every hammer layer, its procs and flares included (" .. piece .. " over " .. over .. ")")
		-- The lit orb washed out under its additive procs, so they burn beneath the sheen and only the core sits on it.
		local orb, steel = Seated(ns, "crestOrb"), Hammer(Seated(ns, "crestOrb")):GetParent():GetFrameLevel()
		for _, proc in ipairs(orb.procs) do
			for _, fire in ipairs(proc.fires) do
				local at = fire:GetParent():GetFrameLevel()
				assert(at < steel, Spell(proc) .. " lights beneath the sheen (" .. at .. " under " .. steel .. ")")
			end
		end
		assert(orb.core:GetParent():GetFrameLevel() > steel, "the lit sun stone sits on the hammer (" .. orb.core:GetParent():GetFrameLevel() .. " over " .. steel .. ")")
		Clean(env, K)
	end
end

-- While the hammer holds Divine Favor the cooldown row and the Holy groove leave it out; switched off, the row takes it back.
do
	local env, K, ns = Paladin(HOLY, 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	local groove = assert(Seated(ns, "crestHipLeft"), "Holy: the left groove shows")
	assert(Seated(ns, "crestOrb") and not Rim(ns)[20216] and groove.spec.spell ~= 20216, "rail off: the hammer keeps Divine Favor, off the row and the groove (" .. tostring(groove.spec.spell) .. ")")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and (Rim(ns)[20216] or Seated(ns, "crestHipLeft").spec.spell == 20216), "hammer off too: Divine Favor goes back to the crest")
	Clean(env, K)
end

-- With the rail off the cooldown row stands what the hammer does not hold, and Frames gives Templar's Bulwark back.
do
	local env, K, ns = Paladin(BULWARK, 2, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[642] and not rim[1311015], "rail off: Divine Shield stands on the cooldown row and the hammer keeps Templar's Bulwark")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[1311015] and rim[642], "changed to Frames: the hammer leaves and the row takes Templar's Bulwark back")
	Clean(env, K)
end

-- Aura data going secret with Vengeance up raises no error and keeps the hammer; the engine keeps drawing the stacks.
do
	local env, K, ns = Paladin(RET, 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Up(env, 20050, 3)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Slots.Engine(env, function(o) return o.fill:IsVisible() end, orb) == true, "as auras go secret the stacks stay drawn")
	Up(env, nil)
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the hammer stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and not orb.fill:IsVisible(), "after the restriction the faded Vengeance shows empty")
	Clean(env, K)
end

-- Switching the hammer off while the game holds the crest keeps Templar's Bulwark with it until the restriction lifts; then the
-- rail takes it in one step.
do
	local env, K, ns = Paladin(BULWARK, 2)
	local orb = Seated(ns, "crestOrb")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",bulwark,", 1, true), "switched off while restricted, the hammer keeps Templar's Bulwark")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",bulwark,", 1, true), "the restriction lifted, Templar's Bulwark stands on the rail (" .. Seats(ns) .. ")")
	Clean(env, K)
	env, K, ns = Paladin(BULWARK, 2, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no hammer")
	Clean(env, K)
end

print("actionbars crest orb ok")
