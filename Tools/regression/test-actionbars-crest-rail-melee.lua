-- test-actionbars-crest-rail-melee.lua: the warrior's, paladin's and rogue's crest rails (KstyleUI_ActionBars/SlabRail.lua), per tree from the Forever guides read for the crest plan (KSTY-60 Part 3, KSTY-97 ledger): each tree's long cooldowns and the trinket fifth, the class's other long cooldowns and the player's racial on the second rail; the tree's signature spells with no tree from the game; sigils burning aura sheets, never icons, in the rail's own colour; seven states on a main seat at Full, Calm and Off; a pick displacing a long cooldown; each railed ability drawn once; sparse trees filled with rotation cooldowns; Bloodrage's buff owning the crown; the rogue's daggers and Vanish shoulder; the paladin's Swift Judgement hammer; and a talent change while auras are secret. test-actionbars-crest-rail.lua holds the hunter's rail and what every class's rail shares.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R
local Seated, Clean = R.Seated, R.Clean
local New, Rail, Keys, Spares, Motion, Awake, Cooling, Cooled, Cast = L.New, L.Rail, L.Keys, L.Spares, L.Motion, L.Awake, L.Cooling, L.Cooled, L.Cast
local Auras, Sockets, Ending, Placed = L.Auras, L.Sockets, L.Ending, L.Placed

-- The warrior's, paladin's and rogue's rails, per tree from the Forever guides read for the crest plan (KSTY-60 Part 3, KSTY-97 ledger): the tree's
-- long cooldowns in the ledger's order, the trinket fifth, the class's other long cooldowns and the player's racial on the second rail, six at most with
-- the racial kept. Rallying Cry, Enraged Regeneration, Avenging Wrath and Blade Dance are known here but unconfirmed on Forever, so they take no place.
local MELEE = {
	WARRIOR = { 1719, 12328, 871, 12975, 2687, 20230, 676, 20560, 5246, 1161, 20572, 426490, 402913 },
	PALADIN = { 20216, 1311015, 642, 10310, 10278, 1310994, 5573, 19752, 20066, 10318, 1310897, 20594, 407788 },
	ROGUE = { 13750, 13877, 14177, 1856, 5277, 2983, 14183, 14185, 2094, 20554, 400012 },
}
for _, case in ipairs({
	{ "WARRIOR", 1, "reck,wall,bloodrage,retaliation", "disarm,mocking,fear,challenge,wish,bloodFury" },
	{ "WARRIOR", 2, "wish,reck,wall,bloodrage", "retaliation,disarm,mocking,fear,challenge,bloodFury" },
	{ "WARRIOR", 3, "reck,stand,wall,bloodrage", "retaliation,disarm,mocking,fear,challenge,bloodFury" },
	{ "PALADIN", 1, "favor,shield,hands,protection", "guard,intervention,wrath,voice,bulwark,stoneform" },
	{ "PALADIN", 2, "favor,bulwark,shield,hands", "protection,swift,guard,intervention,wrath,stoneform" },
	{ "PALADIN", 3, "favor,shield,hands,protection", "guard,intervention,repentance,wrath,voice,stoneform" },
	{ "ROGUE", 1, "cold,vanish,evasion,sprint", "blind,rush,flurry,premeditation,preparation,berserking" },
	{ "ROGUE", 2, "flurry,cold,rush,vanish", "evasion,sprint,blind,premeditation,preparation,berserking" },
	{ "ROGUE", 3, "premeditation,cold,preparation,vanish", "evasion,sprint,blind,rush,flurry,berserking" },
}) do
	local env, K, ns = New(case[1], { known = MELEE[case[1]], tree = case[2], trinket = true })
	local rail = assert(Rail(ns), case[1] .. ": a fighter who knows a rail ability sees the rail")
	local at = case[1] .. " tree " .. case[2]
	assert(Keys(rail) == case[3] .. ",trinket", at .. ": the tree's seats, then the trinket: " .. Keys(rail))
	assert(Spares(rail) == case[4], at .. ": the other long cooldowns and the racial stand on the second rail: " .. Spares(rail))
	Clean(env, K)
end

-- With no tree from the game, the tree's signature spells choose it.
for _, case in ipairs({
	{ "WARRIOR", { 1719, 871, 12292 }, "reck,wall,sweeping" },
	{ "WARRIOR", { 1719, 871, 12328 }, "wish,reck,wall" },
	{ "WARRIOR", { 1719, 871, 12975, 23925 }, "reck,stand,wall" },
	{ "PALADIN", { 642, 20216, 20930 }, "favor,shield" },
	{ "PALADIN", { 642, 1311015 }, "bulwark,shield" },
	{ "PALADIN", { 642, 20066, 20375 }, "shield,repentance" },
	{ "ROGUE", { 2094, 14177, 16513 }, "cold,blind" },
	{ "ROGUE", { 2094, 13877, 13750 }, "flurry,rush,blind" },
	{ "ROGUE", { 2094, 14183, 14185 }, "premeditation,preparation,blind" },
}) do
	local env, K, ns = New(case[1], { known = case[2] })
	assert(Keys(Rail(ns)) == case[3], case[1] .. ": the signature spells choose the tree: " .. Keys(Rail(ns)))
	Clean(env, K)
end

-- Every melee rail medal draws a sigil and burns an aura sheet, never a spell's icon (the armory crest shows no icons).
for class, known in pairs(MELEE) do
	local env, K, ns = New(class, { known = known, tree = 1, trinket = true })
	Awake(env)
	local rail = Rail(ns)
	for _, list in ipairs({ rail.order, rail.spare }) do
		for _, seat in ipairs(list) do
			assert(seat.ability.sigil and seat.aura.loop, class .. ": " .. seat.key .. " burns an aura sheet over a sigil")
		end
	end
	assert(#R.Icons(rail, {}) == 0, class .. ": the rail shows no spell or item icon")
	Clean(env, K)
end
do
	local env, K, ns = New("WARRIOR", { known = { 1719, 2687 }, tree = 1 })
	local fang = Rail(ns).made.bloodrage.aura.moving
	assert(fang._state.Texture[1]:find("Auras\\Rail\\Fang.png", 1, true) and R.Tint(fang, K, "white"), "Bloodrage burns the fang sheet, baked in the warrior's colour")
	Clean(env, K)
end
-- The healers' cooldown rows publish their own sheets on the sigils the melee rail borrows, and may redraw those sigils; the
-- rail keeps its own sheet and draws its steel, cooling and crown marks from its own copy of the sigil.
do
	local texture
	local env, K, ns = New("WARRIOR", { known = { 1719, 2687 }, tree = 1, before = function(_, K)
		texture = K.Tokens.Texture
		K.Tokens.Texture = function(name)
			if name == "sigilFang" then
				local file, slice, units, forged = texture(name)
				return file, slice, units, forged, "auraSigilVolley"
			end
			return texture(name)
		end
	end })
	local fang = Rail(ns).made.bloodrage.aura.moving
	assert(fang._state.Texture[1]:find("Auras\\Rail\\Fang.png", 1, true), "a sheet published on the fang sigil leaves Bloodrage's rail sheet in place")
	local own, shared = 0, 0
	local function Walk(frame)
		for _, region in ipairs(frame._regions or {}) do
			local file = region._state and region._state.Texture and region._state.Texture[1]
			if type(file) == "string" and file:find("Sigils\\Rail\\Fang.png", 1, true) then own = own + 1 end
			if type(file) == "string" and file:find("Sigils\\Fang.png", 1, true) then shared = shared + 1 end
		end
		for _, kid in ipairs(frame._kids or {}) do Walk(kid) end
	end
	Walk(Rail(ns))
	assert(own >= 2 and shared == 0, "Bloodrage's steel and cooling marks draw the rail's own fang (" .. own .. "), never the healers' (" .. shared .. ")")
	K.Tokens.Texture = texture
	Clean(env, K)
end
-- A shared sheet baked in neutral light (Sprint's, a racial's) takes the rail's colour, as the cooldown rim tints it.
do
	local env, K, ns = New("ROGUE", { known = { 14177, 2983 }, tree = 1 })
	assert(R.Tint(Rail(ns).made.sprint.aura.moving, K, "pipPriestGlow"), "Sprint's dash burns in the rogue rail's colour")
	Clean(env, K)
end

-- Seven states on a main seat of the warrior's, paladin's and rogue's rails at Full, Calm and Off: ready, pressed, active, about to
-- end, ended, cooling and ready again.
for _, case in ipairs({ { "WARRIOR", { 1719, 871 }, 1, "reck", 1719 }, { "PALADIN", { 642, 20216 }, 1, "shield", 642 },
	{ "ROGUE", { 13750, 13877 }, 2, "rush", 13750 } }) do
	for _, level in ipairs({ "full", "calm", "off" }) do
		local env, K, ns = New(case[1], { known = case[2], tree = case[3] })
		Awake(env)
		if level ~= "full" then Motion(env, K, level) end
		local seat, id, full, off = Rail(ns).made[case[4]], case[5], level == "full", level == "off"
		local at = case[1] .. " " .. case[4] .. " at " .. level
		assert(seat.aura.loop and seat.lit:GetAlpha() == 1 and seat.aura.loop:IsPlaying() == full and seat.aura.still:GetAlpha() == (full and 0 or 1)
			and seat.breath:IsPlaying() == full, at .. ": ready, lit, burning its sigil's aura and breathing only at Full, its still frame at Calm and Off")
		Cast(env, id)
		assert(seat.dip:IsPlaying() == full and seat.rise:IsPlaying() == full and (not full or seat.bursting:IsPlaying() and seat.gate:GetAlpha() == 1),
			at .. ": pressed, a dip, burst and rise to the crown only at Full")
		Auras(env, { { id, 15 } })
		assert(seat.crowned:IsShown() and seat.gate:GetAlpha() == (off and 0 or 1), at .. ": active, the crown shows the buff's own slot, hidden at Off")
		Cooling(env, id, true)
		assert(seat.lit:GetAlpha() == 0 and seat.cold:GetAlpha() == 1 and not seat.breath:IsPlaying(), at .. ": cooling, the seat goes steel under its steel mark")
		env._now = env._now + 12
		local flickers = Ending(env, ns, seat, "player", id)
		assert((flickers > 0) == full, at .. ": about to end, the last fifth flickers only at Full, where flares are allowed (" .. flickers .. ")")
		Auras(env, {})
		assert(seat.home:IsPlaying() == full, at .. ": ended, the crowned medal folds home only at Full")
		env._now = env._now + 300
		Cooled(env, seat)
		assert(seat.lit:GetAlpha() == 1 and seat.cold:GetAlpha() == 0 and seat.relight:IsPlaying() == not off and seat.flare[1]:IsPlaying() == full,
			at .. ": ready again, relit, with a flare at Full and a relight in place at Calm")
		Clean(env, K)
	end
end

-- A warrior's pick takes its seat; the displaced long cooldown moves to the second rail and the racial keeps its place there.
do
	local env, K, ns = New("WARRIOR", { known = MELEE.WARRIOR, tree = 1, trinket = true })
	K.Options.Write("ActionBars", "crestRailSeat1", "challenge")
	env.RunTimers()
	local rail = Rail(ns)
	assert(Keys(rail) == "challenge,reck,wall,bloodrage,trinket" and Spares(rail) == "retaliation,disarm,mocking,fear,wish,bloodFury",
		"Challenging Shout picked first: " .. Keys(rail) .. " | " .. Spares(rail))
	Clean(env, K)
end

-- A railed ability is drawn once: the warrior's railed cooldowns leave the cooldown rim and the trinket leaves the crest's socket,
-- and a Holy paladin's lower-left groove counts Holy Strike instead of Divine Favor; switching the rail off gives each back.
do
	local env, K, ns = New("WARRIOR", { known = { 1719, 871, 20230 }, tree = 1, trinket = true })
	assert(Placed(ns) == "Potion" and Sockets(ns) == "", "the rail holds Recklessness, Shield Wall, Retaliation and the trinket; the rim keeps the potions: " .. Placed(ns) .. " / " .. Sockets(ns))
	K.Options.Write("ActionBars", "crestRail", false)
	assert(Placed(ns) == "Crossed,Wall,Thorns,Potion" and Sockets(ns) == "13", "switched off, the rim places their sigils and the crest its trinket again: " .. Placed(ns) .. " / " .. Sockets(ns))
	Clean(env, K)
end
do
	local env, K, ns = New("PALADIN", { known = { 20216, 10333 }, tree = 1 })
	local groove = Seated(ns, "crestHipLeft")
	assert(groove and groove.spec.spell == 10333 and ns.SlabRail.Holds({ 20216 }), "with Divine Favor on the rail the Holy groove counts Holy Strike")
	K.Options.Write("ActionBars", "crestRail", false)
	groove = Seated(ns, "crestHipLeft")
	assert(groove and groove.spec.spell == 20216, "switched off, the groove counts Divine Favor again")
	Clean(env, K)
end

-- The ranged rails keep their shared sheets white (the light they were baked in): only the armory crest's rails ask for the tint.
do
	local env, K, ns = New("MAGE", { known = { 12042, 20572 }, tree = 1 })
	Awake(env)
	local fury = Rail(ns).spare[1]
	assert(fury.key == "bloodFury" and R.Tint(fury.aura.moving, K, "white"), "a mage's Blood Fury burns its axe in white")
	Clean(env, K)
end

-- A melee tree that knows fewer long cooldowns than seats fills the free seats with its confirmed rotation cooldowns (Sweeping
-- Strikes for Arms, Concussion Blow for Protection, Consecration for a paladin, Kidney Shot for a rogue), the trinket still fifth.
for _, case in ipairs({
	{ "WARRIOR", { 1719, 871, 12292 }, 1, "reck,wall,sweeping", "sweeping" },
	{ "WARRIOR", { 1719, 12975, 12809 }, 3, "reck,stand,concussion", "concussion" },
	{ "PALADIN", { 642, 26573 }, 1, "shield,consecration", "consecration" },
	{ "ROGUE", { 14177, 408 }, 1, "cold,kidney", "kidney" },
}) do
	local env, K, ns = New(case[1], { known = case[2], tree = case[3], trinket = true })
	Awake(env)
	local rail = Rail(ns)
	local at = case[1] .. " tree " .. case[3]
	assert(Keys(rail) == case[4] .. ",trinket" and Spares(rail) == "", at .. ": the free seat takes the rotation cooldown: " .. Keys(rail) .. " | " .. Spares(rail))
	local _, _, _, first = rail.order[1]:GetPoint(1)
	local _, _, _, trinket = rail.order[#rail.order]:GetPoint(1)
	assert(trinket - first == 124, at .. ": the trinket keeps the fifth place: " .. (trinket - first))
	local fill = rail.made[case[5]]
	assert(fill.ability.sigil and fill.aura.loop and fill.aura.loop:IsPlaying() and #R.Icons(rail, {}) == 0, at .. ": the fill burns an aura over its sigil, no icon")
	Clean(env, K)
end
-- Sweeping Strikes' cooldown is otherwise counted on the cooldown rim, which hands it to the rail and takes it back with the rail off.
do
	local env, K, ns = New("WARRIOR", { known = { 1719, 871, 12292 }, tree = 1 })
	assert(not Placed(ns):find("Sweep", 1, true), "Sweeping Strikes on the rail leaves the cooldown rim: " .. Placed(ns))
	K.Options.Write("ActionBars", "crestRail", false)
	assert(Placed(ns):find("Sweep", 1, true), "switched off, the rim counts Sweeping Strikes again: " .. Placed(ns))
	Clean(env, K)
end
-- With every seat held by a long cooldown, a rotation cooldown takes no place, not even on the second rail.
for _, case in ipairs({ { "WARRIOR", 12292, 1 }, { "WARRIOR", 12809, 3 }, { "PALADIN", 26573, 1 }, { "ROGUE", 408, 1 } }) do
	local class, tree = case[1], case[3]
	local known = { case[2] }
	for _, id in ipairs(MELEE[class]) do known[#known + 1] = id end
	local env, K, ns = New(class, { known = known, tree = tree, trinket = true })
	local keys = Keys(Rail(ns)) .. " | " .. Spares(Rail(ns))
	Clean(env, K)
	env, K, ns = New(class, { known = MELEE[class], tree = tree, trinket = true })
	local without = Keys(Rail(ns)) .. " | " .. Spares(Rail(ns))
	assert(keys == without, class .. " tree " .. tree .. ": a full rail leaves the rotation cooldown out: " .. keys .. " against " .. without)
	Clean(env, K)
end
-- A night elf's Elune's Light burns the Star on the second rail, so a sparse rail's stun fill must not burn the same mark beside it.
for _, case in ipairs({ { "WARRIOR", { 1719, 12975, 12809, 1259799 }, 3, "concussion" }, { "ROGUE", { 14177, 408, 1259799 }, 1, "kidney" } }) do
	local env, K, ns = New(case[1], { known = case[2], tree = case[3] })
	Awake(env)
	local rail = Rail(ns)
	local fill, elune = rail.made[case[4]], rail.spare[1]
	assert(fill and elune and Spares(rail) == "eluneLight", case[1] .. ": the fill seats and Elune's Light stands on the second rail: " .. Keys(rail) .. " | " .. Spares(rail))
	assert(fill.ability.sigil ~= elune.ability.sigil and fill.aura.loop and elune.aura.loop, case[1] .. ": the fill and Elune's Light burn different marks: " .. tostring(fill.ability.sigil))
	Clean(env, K)
end

-- A rogue's combo-point daggers fan up out of the ring and the 90-degree one reaches into the middle seat's lower rim, so every
-- rail seat draws above every frame of the crown's pieces, the dagger passing behind the medal rather than across its face.
do
	local env, K, ns = New("ROGUE", { known = { 13750, 13877, 14177, 1856, 5277, 2983 }, tree = 2 })
	local function Top(frame, level)
		level = math.max(level or 0, frame:GetFrameLevel())
		for _, child in ipairs({ frame:GetChildren() }) do level = Top(child, level) end
		return level
	end
	local pips, crown = ns.SlabCrown.state.pips, 0
	assert(pips and #pips == 5, "the rogue's crown fans five daggers")
	for _, pip in ipairs(pips) do crown = Top(pip.frame, crown) end
	for _, seat in ipairs(Rail(ns).order) do
		assert(seat:GetFrameLevel() > crown, "a rail seat draws over the daggers: seat " .. seat:GetFrameLevel() .. ", dagger " .. crown)
	end
	Clean(env, K)
end

-- Bloodrage's rage comes with its own buff (29131), so the pressed medal rises to the crown and the buff owns it, as a seat's does.
do
	local env, K, ns = New("WARRIOR", { known = { 1719, 2687 }, tree = 1 })
	Awake(env)
	local rail = Rail(ns)
	local blood = rail.made.bloodrage
	Cast(env, 2687)
	assert(blood.rise:IsPlaying() and blood.gate:GetAlpha() == 1, "pressed, Bloodrage rises to the crown")
	Auras(env, { { 29131, 10 } })
	assert(blood.crowned:IsShown() and rail.owner == blood, "its buff, by its own id, owns the crown")
	Auras(env, {})
	assert(blood.home:IsPlaying() and rail.owner ~= blood, "ended, it folds home")
	Clean(env, K)
end

-- In Stealth a rogue's right shoulder counts Vanish's cooldown; with Vanish on the rail it keeps showing Rupture or Garrote
-- on the target instead, and switching the rail off gives Vanish back.
do
	local env, K, ns = New("ROGUE", { known = { 1856, 14177, 1943 }, tree = 1 })
	env.GetShapeshiftFormID = function() return 30 end
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	local shoulder = Seated(ns, "crestRupture")
	assert(shoulder and shoulder.spec.feed == "aura" and ns.SlabRail.Holds({ 1856 }), "in Stealth with Vanish railed the shoulder keeps the target's bleeds")
	K.Options.Write("ActionBars", "crestRail", false)
	shoulder = Seated(ns, "crestRupture")
	assert(shoulder and shoulder.spec.feed == "cooldown" and shoulder.spec.spell == 1856, "switched off, the shoulder counts Vanish in Stealth again")
	Clean(env, K)
end
-- A Protection paladin's hammer counts Swift Judgement when that replaces Judgement; with Swift Judgement on the rail the hammer
-- stands down and returns with the rail off. Ordinary Judgement stays on the hammer whatever the rail holds.
do
	local env, K, ns = New("PALADIN", { known = { 642, 1310994 }, tree = 2 })
	assert(ns.SlabRail.Holds({ 1310994 }) and not Seated(ns, "crestJudgement"), "Swift Judgement on the rail: the hammer stands down")
	K.Options.Write("ActionBars", "crestRail", false)
	local hammer = Seated(ns, "crestJudgement")
	assert(hammer and hammer.spec.spell == 1310994, "switched off, the hammer counts Swift Judgement again")
	Clean(env, K)
	env, K, ns = New("PALADIN", { known = { 642, 20271, 1310994 }, tree = 2 })
	hammer = Seated(ns, "crestJudgement")
	assert(hammer and hammer.spec.spell == 20271 and ns.SlabRail.Holds({ 1310994 }), "with Judgement known the hammer keeps it beside a railed Swift Judgement")
	Clean(env, K)
end

-- A talent change while auras are secret leaves the seats as they stood; the new tree's seats arrive once the restriction lifts.
do
	local env, K, ns = New("WARRIOR", { known = MELEE.WARRIOR, trinket = true })
	local tree = 1
	env.C_SpecializationInfo = { GetSpecialization = function() return tree end }
	env.FireEvent("ACTIVE_TALENT_GROUP_CHANGED")
	local rail = Rail(ns)
	assert(Keys(rail) == "reck,wall,bloodrage,retaliation,trinket", "Arms before the restriction: " .. Keys(rail))
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	tree = 2
	env.FireEvent("ACTIVE_TALENT_GROUP_CHANGED")
	assert(Keys(rail) == "reck,wall,bloodrage,retaliation,trinket" and Spares(rail) == "disarm,mocking,fear,challenge,wish,bloodFury",
		"restricted, the seats stand: " .. Keys(rail) .. " | " .. Spares(rail))
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Keys(rail) == "wish,reck,wall,bloodrage,trinket" and Spares(rail) == "retaliation,disarm,mocking,fear,challenge,bloodFury",
		"released, Fury's seats arrive: " .. Keys(rail) .. " | " .. Spares(rail))
	Clean(env, K)
end

print("actionbars crest rail melee ok")
