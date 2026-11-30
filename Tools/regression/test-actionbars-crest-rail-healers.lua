-- test-actionbars-crest-rail-healers.lua: the priest's, druid's and shaman's crest rails (KstyleUI_ActionBars/SlabRail.lua), per tree from the Forever guides read for the crest plan (KSTY-60 Part 3, KSTY-97 ledger): each tree's long cooldowns, its rotation cooldowns in any free seat and the trinket fifth, the class's other long cooldowns and the player's racial on the second rail; War Stomp kept on the second rail through the seat picks; the tree's signature spells with no tree from the game; each medal burning its own sigil's sheet; seven states on a main seat at Full, Calm and Off; a signature pop-off playing in place of the crown; each railed cooldown drawn once; and a druid's seats following its tree, not its form. test-actionbars-crest-rail.lua holds the hunter's rail and what every class's rail shares.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R
local Seated, Clean = R.Seated, R.Clean
local New, Rail, Keys, Spares, Motion, Awake, Cooling, Cooled, Cast = L.New, L.Rail, L.Keys, L.Spares, L.Motion, L.Awake, L.Cooling, L.Cooled, L.Cast
local Burning, Still, Auras, Sockets, Ending, Placed = L.Burning, L.Still, L.Auras, L.Sockets, L.Ending, L.Placed

-- The priest's, druid's and shaman's rails, per tree from the Forever guides read for the crest plan (KSTY-60 Part 3, KSTY-97
-- ledger): the tree's long cooldowns, its rotation cooldowns in any free seat, the trinket fifth, the class's other long
-- cooldowns and the player's racial on the second rail, six at most with the racial kept. The shaman knows Reincarnation,
-- which stays on the ankh perch, the only cue that greys without an Ankh in the bags, so neither rail seats it.
local HEALERS = {
	PRIEST = { 14751, 10060, 6346, 19243, 19275, 2651, 1277328, 1277640, 1277335, 1277455, 20594 },
	DRUID = { 22812, 22842, 29166, 20748, 9863, 17116, 5229, 5209, 17329, 9821, 1259799 },
	SHAMAN = { 16166, 1325256, 20608, 425336, 16188, 408345, 17364, 1239243, 20572 },
}
for _, case in ipairs({
	{ "PRIEST", 1, "focus,infusion,ward,prayer", "feedback,grace,sacrifice,contingency,chastise,stoneform" },
	{ "PRIEST", 2, "focus,ward,infusion,prayer", "feedback,grace,sacrifice,contingency,chastise,stoneform" },
	{ "PRIEST", 3, "focus,ward,infusion,prayer", "feedback,grace,sacrifice,contingency,chastise,stoneform" },
	{ "DRUID", 1, "bark,innervate,rebirth,tranquility", "grasp,dash,swiftness,eluneLight" },
	{ "DRUID", 2, "bark,frenzied,innervate,rebirth", "enrage,challenge,tranquility,grasp,dash,eluneLight" },
	{ "DRUID", 3, "swiftness,bark,innervate,rebirth", "tranquility,grasp,dash,eluneLight" },
	{ "SHAMAN", 1, "mastery,tide,nova,farseer", "swiftness,bloodFury" },
	{ "SHAMAN", 2, "farseer,nova,stormstrike,mastery", "swiftness,tide,bloodFury" },
	{ "SHAMAN", 3, "swiftness,tide,riptide,mastery", "farseer,bloodFury" },
}) do
	local env, K, ns = New(case[1], { known = HEALERS[case[1]], tree = case[2], trinket = true })
	local rail = assert(Rail(ns), case[1] .. ": a healer who knows a rail ability sees the rail")
	local at = case[1] .. " tree " .. case[2]
	assert(Keys(rail) == case[3] .. ",trinket", at .. ": the tree's seats, then the trinket: " .. Keys(rail))
	assert(Spares(rail) == case[4], at .. ": the other long cooldowns and the racial stand on the second rail: " .. Spares(rail))
	Clean(env, K)
end

-- War Stomp (20549), the tauren's racial, stands on the second rail by race like the others, as a cooldown-only medal with no
-- crown (it has no buff to time), burning its Stomp aura; a full druid rail keeps it as the sixth medal as it kept the night
-- elf's star, and a tauren shaman holds it beside Nature's Swiftness. A shaman of another race gets none.
for _, case in ipairs({
	{ "DRUID", 2, { 22812, 22842, 29166, 20748, 9863, 17116, 5229, 5209, 17329, 9821, 20549 }, "enrage,challenge,tranquility,grasp,dash,warStomp" },
	{ "SHAMAN", 1, { 16166, 1325256, 20608, 425336, 16188, 408345, 17364, 1239243, 20549 }, "swiftness,warStomp" },
	{ "SHAMAN", 1, HEALERS.SHAMAN, "swiftness,bloodFury" },
}) do
	local env, K, ns = New(case[1], { sigils = true, known = case[3], tree = case[2], trinket = true })
	Awake(env)
	local rail = Rail(ns)
	local at = case[1] .. " tree " .. case[2]
	assert(Spares(rail) == case[4], at .. ": the racial the character's race knows stands on the second rail: " .. Spares(rail))
	local stomp
	for _, seat in ipairs(rail.spare) do stomp = seat.key == "warStomp" and seat or stomp end
	assert((stomp ~= nil) == (case[4]:find("warStomp") ~= nil), at .. ": War Stomp stands only for a tauren")
	if stomp then
		assert(not stomp.crowned and not stomp.lift, at .. ": War Stomp has no buff, so it never rises to the crown")
		assert(Burning(stomp) and stomp.aura.moving._state.Texture[1]:find("Auras\\Sigils\\Stomp%.png$"), at .. ": a ready War Stomp burns its Stomp aura")
		local ready, stomped = env.C_Spell.GetSpellCooldownDuration, { start = env._now, finish = env._now + 120 }
		env.C_Spell.GetSpellCooldownDuration = function(spell, ...) if spell == 20549 then return stomped end return ready(spell, ...) end
		Cooling(env, 20549, true)
		assert(stomp.lit:GetAlpha() == 0, at .. ": a cooling War Stomp turns steel")
		for _, timer in ipairs({ stomp.sweep, stomp.refill }) do
			local fed = R.AB.W.LastCall(timer, "SetCooldownFromDurationObject")
			assert(fed and fed[1] == stomped, at .. ": War Stomp's dark sweep and steel ring count the two-minute duration the client reports")
		end
		env.C_Spell.GetSpellCooldownDuration = ready
	end
	Clean(env, K)
end

-- War Stomp stays on the second rail through the seat picks: a sparse tauren tree with a pick for another seat, or a saved pick
-- naming War Stomp itself, never seats it, and the settings list never offers it.
for _, picks in ipairs({ { crestRailSeat3 = "mastery" }, { crestRailSeat1 = "warStomp" }, { crestRailSeat1 = "warStomp", crestRailSeat2 = "mastery" } }) do
	local env, K, ns = New("SHAMAN", { known = { 16166, 408345, 20549 }, tree = 1, trinket = true })
	env.C_Spell.GetSpellName = function(id) return "spell " .. id end
	for key, value in pairs(picks) do K.Options.Write("ActionBars", key, value) end
	env.RunTimers()
	local rail = Rail(ns)
	assert(not ("," .. Keys(rail) .. ","):find(",warStomp,"), "War Stomp never takes a seat: " .. Keys(rail))
	assert(Spares(rail) == "warStomp", "War Stomp stands alone on the second rail: " .. Spares(rail))
	for _, option in ipairs(ns.SlabRail.Choices()) do assert(option.value ~= "warStomp", "the settings list never offers War Stomp") end
	Clean(env, K)
end

-- With no tree from the game, the tree's signature spells choose it.
for _, case in ipairs({
	{ "PRIEST", { 14751, 10060, 6346 }, "focus,infusion,ward" },
	{ "PRIEST", { 14751, 6346, 724 }, "focus,ward" },
	{ "DRUID", { 22812, 22842, 24858 }, "bark" },
	{ "DRUID", { 22812, 22842, 17007 }, "bark,frenzied" },
	{ "DRUID", { 22812, 22842, 18562 }, "bark" },
	{ "SHAMAN", { 16166, 425336, 16188 }, "mastery,farseer,swiftness" },
	{ "SHAMAN", { 16166, 425336, 16188, 17364 }, "farseer,stormstrike,mastery,swiftness" },
	{ "SHAMAN", { 16166, 425336, 16188, 16190 }, "swiftness,tide,mastery,farseer" },
}) do
	local env, K, ns = New(case[1], { known = case[2] })
	assert(Keys(Rail(ns)) == case[3], case[1] .. ": the signature spells choose the tree: " .. Keys(Rail(ns)))
	Clean(env, K)
end

-- A healer tree that knows fewer long cooldowns than seats fills a free seat with its rotation cooldown (Fire Nova for Elemental
-- and Enhancement, Stormstrike for Enhancement, Riptide for Restoration) before the class's other long cooldowns, the trinket
-- still fifth.
for _, case in ipairs({
	{ { 16166, 408345 }, 1, "mastery,nova", "nova" },
	{ { 425336, 17364 }, 2, "farseer,stormstrike", "stormstrike" },
	{ { 16188, 1239243 }, 3, "swiftness,riptide", "riptide" },
}) do
	local env, K, ns = New("SHAMAN", { sigils = true, known = case[1], tree = case[2], trinket = true })
	Awake(env)
	local rail = Rail(ns)
	local at = "SHAMAN tree " .. case[2]
	assert(Keys(rail) == case[3] .. ",trinket" and Spares(rail) == "", at .. ": the free seat takes the rotation cooldown: " .. Keys(rail) .. " | " .. Spares(rail))
	local _, _, _, first = rail.order[1]:GetPoint(1)
	local _, _, _, trinket = rail.order[#rail.order]:GetPoint(1)
	assert(trinket - first == 124, at .. ": the trinket keeps the fifth place: " .. (trinket - first))
	local fill = rail.made[case[4]]
	assert(fill.ability.sigil and fill.aura.loop and fill.aura.loop:IsPlaying() and #R.Icons(rail, {}) == 0, at .. ": the fill burns an aura over its sigil, no icon")
	Clean(env, K)
end

-- A low priest with only Inner Focus and Desperate Prayer fills the second seat with the class's other long cooldown, the trinket
-- still fifth.
do
	local env, K, ns = New("PRIEST", { known = { 14751, 13908 }, tree = 2, trinket = true })
	assert(Keys(Rail(ns)) == "focus,prayer,trinket" and Spares(Rail(ns)) == "", "a low Holy priest: " .. Keys(Rail(ns)))
	Clean(env, K)
end

-- Every healer rail medal draws its class's own sigil and burns the animated sheet that sigil publishes, baked in the class
-- colour, never a spell's icon and never the melee rail's own copies.
for class, known in pairs(HEALERS) do
	local env, K, ns = New(class, { sigils = true, known = known, tree = 1, trinket = true })
	Awake(env)
	local rail = Rail(ns)
	for _, list in ipairs({ rail.order, rail.spare }) do
		for _, seat in ipairs(list) do
			local sheet = seat.aura.moving and seat.aura.moving._state.Texture[1]
			assert(seat.ability.sigil and seat.aura.loop and type(sheet) == "string" and not sheet:find("\\Rail\\", 1, true),
				class .. ": " .. seat.key .. " burns a shared aura sheet over its sigil: " .. tostring(sheet))
		end
	end
	assert(#R.Icons(rail, {}) == 0, class .. ": the rail shows no spell or item icon")
	Clean(env, K)
end
for _, case in ipairs({ { "PRIEST", { 19243 }, "prayer", "Prayer" }, { "DRUID", { 20748 }, "rebirth", "Rebirth" }, { "SHAMAN", { 1325256 }, "tide", "ManaTide" } }) do
	local env, K, ns = New(case[1], { sigils = true, known = case[2], tree = 1 })
	local seat = Rail(ns).made[case[3]]
	local sheet = seat.aura.moving._state.Texture[1]
	assert(sheet:find("Auras\\Sigils\\" .. case[4] .. ".png", 1, true) and R.Tint(seat.aura.moving, K, "white"),
		case[1] .. ": " .. case[3] .. " burns its own sigil's sheet, baked in the class colour: " .. sheet)
	Clean(env, K)
end

-- Seven states on a main seat of the priest's, druid's and shaman's rails at Full, Calm and Off: ready, pressed, active, about to
-- end, ended, cooling and ready again.
for _, case in ipairs({ { "PRIEST", { 2651, 14751 }, 1, "grace", 2651 }, { "DRUID", { 22812, 29166 }, 1, "bark", 22812 },
	{ "SHAMAN", { 16166, 16188 }, 1, "mastery", 16166 } }) do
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

-- A cooldown with a signature pop-off keeps its seat but raises no crown, so the pop-off alone plays its moment: Power Infusion
-- and Inner Focus for the priest, Innervate and Nature's Swiftness for the druid, Nature's Swiftness for the shaman.
for _, case in ipairs({ { "PRIEST", { 10060, 14751 }, 1, { infusion = 10060, focus = 14751 } }, { "DRUID", { 29166, 17116 }, 3, { innervate = 29166, swiftness = 17116 } },
	{ "SHAMAN", { 16188 }, 3, { swiftness = 16188 } } }) do
	local env, K, ns = New(case[1], { known = case[2], tree = case[3] })
	Awake(env)
	local rail = Rail(ns)
	for key, id in pairs(case[4]) do
		local seat = rail.made[key]
		local at = case[1] .. " " .. key
		assert(seat and seat:IsShown(), at .. ": keeps its seat")
		Cast(env, id)
		assert(seat.dip:IsPlaying(), at .. ": the press dips its seat")
		Auras(env, { { id, 15 } })
		assert(not seat.crowned and not seat.rise and rail.owner ~= seat, at .. ": its buff raises no crown")
		Cooling(env, id, true)
		assert(seat.lit:GetAlpha() == 0 and seat.cold:GetAlpha() == 1, at .. ": its cooldown still counts on the seat")
		Auras(env, {})
		Cooling(env, id, false)
	end
	Clean(env, K)
end

-- A railed healer cooldown is drawn once: it leaves the cooldown rim and the trinket leaves the crest's socket, a druid's top gem
-- stops counting Nature's Swiftness or Innervate, and a shaman's ankh keeps Reincarnation, which no rail seats; switching the
-- rail off gives each back.
for _, case in ipairs({
	{ "PRIEST", { 10060, 6346, 19243 }, 1, "Infusion,Brave,Potion" },
	{ "DRUID", { 29166, 17116, 22812, 9821 }, 3, "Innervate,Swift,Bark,Dash,Potion" },
	{ "SHAMAN", { 16188, 20608, 16190 }, 3, "Swift,Potion" },
}) do
	local env, K, ns = New(case[1], { known = case[2], tree = case[3], trinket = true })
	local at = case[1]
	assert(Placed(ns) == "Potion" and Sockets(ns) == "", at .. ": the rail holds the railed cooldowns and the trinket; the rim keeps the potions: " .. Placed(ns) .. " / " .. Sockets(ns))
	assert(not Seated(ns, "crestSwiftmend"), at .. ": the top gem leaves a railed cooldown to the rail")
	assert((Seated(ns, "crestAnkh") ~= nil) == (case[1] == "SHAMAN"), at .. ": the ankh keeps Reincarnation beside the rail")
	if case[1] == "SHAMAN" then
		-- The ankh is still the only cue that counts the Ankhs Reincarnation spends: it greys at none and lights again on restock.
		local ankh = Seated(ns, "crestAnkh")
		for _, step in ipairs({ { 1, true }, { 0, false }, { 2, true } }) do
			env._bags[17030] = step[1]
			env.FireEvent("BAG_UPDATE_DELAYED")
			assert((ankh.lit.bar:GetAlpha() == 1) == step[2] and ankh.lit.bloom:IsShown() == step[2], at .. ": with the rail on, " .. step[1] .. " Ankhs " .. (step[2] and "light" or "grey") .. " the ankh")
		end
		env._spellCd[20608] = { 0, 3600 }
		env.FireEvent("SPELL_UPDATE_COOLDOWN")
		assert(ankh.timer and R.AB.W.LastCall(ankh.bar, "SetTimerDuration"), at .. ": with the rail on, Reincarnation's cooldown charges the ankh")
		env._spellCd[20608] = nil
		env.FireEvent("SPELL_UPDATE_COOLDOWN")
	end
	K.Options.Write("ActionBars", "crestRail", false)
	assert(Placed(ns) == case[4] and Sockets(ns) == "13", at .. ": switched off, the rim places their sigils and the crest its trinket again: " .. Placed(ns) .. " / " .. Sockets(ns))
	if case[1] == "DRUID" then
		local gem = Seated(ns, "crestSwiftmend")
		assert(gem and gem.spec.spell == 17116, "switched off, the druid's top gem counts Nature's Swiftness again")
	elseif case[1] == "SHAMAN" then
		assert(Seated(ns, "crestAnkh"), "switched off, the shaman's ankh still counts Reincarnation")
	end
	Clean(env, K)
end

-- A druid's seats follow its talent tree, not its form: entering Bear Form keeps them, and the crest's own paint and motion keep
-- running beside the rail's (a queued Maul lights its gem, Calm stills the Omen leaves as it stills the rail's auras).
do
	local env, K, ns = New("DRUID", { known = { 22812, 29166, 20748, 9881, 16864, 8983 }, tree = 2 })
	Awake(env)
	local rail = Rail(ns)
	assert(Keys(rail) == "bark,innervate,rebirth", "a Feral druid's seats in caster form: " .. Keys(rail))
	env.GetShapeshiftFormID = function() return 5 end
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
	assert(Rail(ns) == rail and Keys(rail) == "bark,innervate,rebirth" and rail:IsShown(), "Bear Form keeps the seats: " .. Keys(Rail(ns)))
	for _, list in ipairs({ rail.order, rail.spare }) do
		for _, seat in ipairs(list) do
			for _, id in ipairs(seat.ability.spells or {}) do assert(id ~= 8983, "Bash keeps its own crest piece and takes no seat") end
		end
	end
	local maul = Seated(ns, "crestSwiftmend")
	assert(maul and not maul.lit:IsShown(), "Bear Form shows the Maul gem, dark until queued")
	env.C_Spell.IsCurrentSpell = function(id) return id == 9881 end
	env.FireEvent("CURRENT_SPELL_CAST_CHANGED")
	assert(maul.lit:IsShown(), "a queued Maul still lights its gem beside the rail")
	Cast(env, 22812)
	assert(rail.made.bark.dip:IsPlaying(), "pressing Barkskin still dips its seat")
	local bloom = Seated(ns, "crestLeaves")
	Motion(env, K, "calm")
	assert(bloom and bloom.calm:GetAlpha() == 1 and bloom.moving:GetAlpha() == 0 and Still(rail.made.innervate), "Calm stills the Omen leaves and the rail's auras together")
	Clean(env, K)
end

print("actionbars crest rail healers ok")
