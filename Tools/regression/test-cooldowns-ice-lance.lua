-- test-cooldowns-ice-lance.lua: a mage with Forever's Ice Lance talent sees Ice Lance where the Cooldown Manager lists Fire Blast, whose cooldown it shares, with Ice Lance's icon, tooltip, name, cooldown, usability and key, in and out of combat; Ice Lance for Fire Blast turns it off and on live; a mage without the talent, a secret answer and every other class keep Blizzard's spell.
local C = dofile("Tools/regression/cooldowns_env.lua")
local W = C.W

-- Forever 1.60.1 client data (SpellCategories, SpellCooldowns, CooldownSetSpell, TraitDefinition): every Fire Blast
-- and Ice Lance rank is in spell category 19 with an 8000 ms category cooldown; the mage's one cooldown set lists
-- Fire Blast (2136, its seven ranks linked) and no Ice Lance; Ice Lance's first rank is a Frost talent.
local E, U = C.CATEGORY.Essential, C.CATEGORY.Utility
local FIRE_BLAST, FIRE_BLAST_7, CONE, BLINK, CONFLAGRATE = 2136, 10199, 120, 1953, 17962
local ICE_LANCE_1, ICE_LANCE_6 = 1312002, 1240047
local ICE_LANCES = { [1312002] = true, [400640] = true, [1240044] = true, [1240045] = true, [1240046] = true, [1240047] = true }
local FIRE_BLAST_ID, CONE_ID, BLINK_ID = 199186, 199223, 199185

local function MageSet()
	return {
		[FIRE_BLAST_ID] = { spellID = FIRE_BLAST, category = E, linkedSpellIDs = { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }, flags = C.FLAGS.SelectHighestLevelLinkedSpell },
		[CONE_ID] = { spellID = CONE, category = E },
		[BLINK_ID] = { spellID = BLINK, category = U },
	}
end

local function New(opts)
	local known, asked = opts.known, {}
	local profile = { enabled = true, path = opts.path or "mirror", iceLance = opts.iceLance }
	local saved = { version = 42, profiles = { Default = { Cooldowns = profile } }, characters = {} }
	local env, K, ns = C.New({ saved = saved, cooldowns = opts.cooldowns or MageSet(), setup = function(e)
		C.Game(e)
		e.UnitClass = function() return "Class", opts.class or "MAGE", 8 end
		e.C_SpellBook = { IsSpellKnown = function(id)
			asked[#asked + 1] = id
			if known[id] == "secret" then return e.Secret(true) end
			return known[id] == true
		end }
		e.C_ActionBar = {
			FindSpellActionButtons = function(spell) return ({ [ICE_LANCE_6] = { 5 }, [FIRE_BLAST] = { 7 } })[spell] or {} end,
			GetActionBarPage = function() return 1 end,
			HasBonusActionBar = function() return false end,
			HasVehicleActionBar = function() return false end,
			HasOverrideActionBar = function() return false end,
			HasTempShapeshiftActionBar = function() return false end,
		}
		e.GetBindingKey = function(command) return ({ ACTIONBUTTON5 = "5", ACTIONBUTTON7 = "7" })[command] end
		e.GetBindingText = function(key) return key end
	end })
	env.RunTimers()
	local function Write(key, value)
		K.Options.Write("Cooldowns", key, value)
		env.RunTimers()
	end
	return env, K, ns, Write, asked
end

local function IconOf(ns, group, id)
	local row = ns.Mirror.Row(group)
	for i = 1, row.count do
		if row.icons[i].entry and row.icons[i].entry.cooldownID == id then return row.icons[i] end
	end
end

local function BarOf(ns, id)
	local row = ns.Mirror.Row("bars")
	for i = 1, row.count do
		if row.bars[i].entry and row.bars[i].entry.cooldownID == id then return row.bars[i] end
	end
end

local function Last(object, method)
	local call = W.LastCall(object, method)
	return call and call[1]
end

local function Fire(env, ...)
	env.FireEvent(...)
	env.RunTimers()
end

local function SettingsRow(K, key)
	for _, row in ipairs(K.Options.Get("Cooldowns")) do
		if row.key == key then return row end
	end
end

local function Shows(env, ns, id, spell, what)
	local icon = IconOf(ns, "essential", id)
	assert(icon, what .. ": the entry has an icon")
	Fire(env, "SPELL_UPDATE_COOLDOWN")
	assert(icon.icon:GetTexture() == 500000 + spell, what .. ": the icon is spell " .. spell .. "'s, got " .. tostring(icon.icon:GetTexture()))
	local duration = Last(icon.cooldown, "SetCooldownFromDurationObject")
	assert(duration == env._cdm.durations[spell], what .. ": the sweep and countdown come from spell " .. spell .. "'s cooldown, got " .. tostring(duration and duration.spell))
	W.Enter(icon)
	assert(env.GameTooltip.shown and env.GameTooltip.spell == spell, what .. ": the tooltip is spell " .. spell .. "'s, got " .. tostring(env.GameTooltip.spell))
	W.Leave(icon)
	return icon
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " raised no errors")
end

-- A mage with the Ice Lance talent: Fire Blast's place shows Ice Lance, its highest known rank, everywhere the entry shows a spell.
do
	local env, K, ns, Write = New({ known = { [ICE_LANCE_1] = true, [ICE_LANCE_6] = true, [FIRE_BLAST_7] = true } })
	local icon = Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_6, "a frost mage")
	assert(ns.Settings.current.iceLance == true, "Ice Lance for Fire Blast is on by default")
	Shows(env, ns, CONE_ID, CONE, "Cone of Cold beside it")
	local blink = IconOf(ns, "utility", BLINK_ID)
	assert(blink.icon:GetTexture() == 500000 + BLINK, "Blink keeps its own icon")

	env._cdm.usable[ICE_LANCE_6] = { usable = false, noMana = false }
	Fire(env, "SPELL_UPDATE_USABLE")
	assert(icon.usable == false, "Ice Lance's usability dims the icon")
	env._cdm.usable[ICE_LANCE_6] = nil
	env._cdm.usable[FIRE_BLAST] = { usable = false, noMana = false }
	Fire(env, "SPELL_UPDATE_USABLE")
	assert(icon.usable ~= false, "Fire Blast's usability no longer decides it")
	env._cdm.usable[FIRE_BLAST] = nil

	Write("essential.keybind", true)
	assert(icon.hotkey:GetText() == "5", "the key shown is Ice Lance's, got " .. tostring(icon.hotkey:GetText()))
	Write("essential.keybind", false)

	Write("rules.cdBars", tostring(ICE_LANCE_6))
	local bar = BarOf(ns, FIRE_BLAST_ID)
	assert(bar and bar.name:GetText() == "Spell " .. ICE_LANCE_6, "a cooldown bar for it carries Ice Lance's name, got " .. tostring(bar and bar.name:GetText()))
	Write("rules.cdBars", "")

	env.SetCombat(true)
	Write("iceLance", false)
	Shows(env, ns, FIRE_BLAST_ID, FIRE_BLAST, "switched off in combat")
	Write("iceLance", true)
	Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_6, "switched on again in combat")
	env.SetCombat(false)
	Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_6, "out of combat")

	Fire(env, "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", FIRE_BLAST, FIRE_BLAST_7)
	Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_6, "after Blizzard overrides Fire Blast's entry")

	local row = SettingsRow(K, "iceLance")
	assert(row and row.type == "toggle", "Ice Lance for Fire Blast is a switch on the Cooldowns page")
	assert(row.showWhen(ns.Settings.current), "a mage on KstyleUI icons sees the switch")
	Clean(env, K, "a frost mage")
end

-- Learning the talent swaps the icon at the spells' next change; a mage without it keeps Fire Blast.
do
	local known = { [FIRE_BLAST] = true }
	local env, K, ns, Write = New({ known = known })
	Shows(env, ns, FIRE_BLAST_ID, FIRE_BLAST, "a mage without the Ice Lance talent")
	Write("rules.cdBars", tostring(FIRE_BLAST))
	local bar = BarOf(ns, FIRE_BLAST_ID)
	assert(bar and bar.name:GetText() == "Spell " .. FIRE_BLAST, "a cooldown bar listed by Fire Blast shows Fire Blast")
	known[ICE_LANCE_1] = true
	Fire(env, "SPELLS_CHANGED")
	Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_1, "after learning the Ice Lance talent")
	bar = BarOf(ns, FIRE_BLAST_ID)
	assert(bar and bar.name:GetText() == "Spell " .. ICE_LANCE_1 and bar.icon:GetTexture() == 500000 + ICE_LANCE_1, "the same bar redraws as Ice Lance, got " .. tostring(bar and bar.name:GetText()))
	env._cdm.cooldown[ICE_LANCE_1] = { active = true }
	Fire(env, "SPELL_UPDATE_COOLDOWN")
	assert(Last(bar.timer, "SetCooldownFromDurationObject") == env._cdm.durations[ICE_LANCE_1], "and counts Ice Lance's cooldown")
	Clean(env, K, "learning the talent")
end

-- Switched off in a saved profile: Blizzard's Fire Blast, though the talent is known.
do
	local env, K, ns = New({ known = { [ICE_LANCE_6] = true }, iceLance = false })
	assert(ns.Settings.current.iceLance == false, "a saved off stays off")
	Shows(env, ns, FIRE_BLAST_ID, FIRE_BLAST, "with the switch off")
	Clean(env, K, "the switch off")
end

-- A secret answer from IsSpellKnown is never compared: the entry keeps Fire Blast.
do
	local env, K, ns = New({ known = { [ICE_LANCE_6] = "secret", [ICE_LANCE_1] = "secret" } })
	Shows(env, ns, FIRE_BLAST_ID, FIRE_BLAST, "a secret known state")
	Clean(env, K, "a secret known state")
end

-- Every other class: nothing changes, Ice Lance is never asked about and the switch is hidden.
do
	local cooldowns = { [1] = { spellID = CONFLAGRATE, category = E }, [2] = { spellID = CONE, category = E } }
	local env, K, ns, _, asked = New({ class = "WARLOCK", cooldowns = cooldowns, known = { [ICE_LANCE_6] = true } })
	Shows(env, ns, 1, CONFLAGRATE, "a warlock's Conflagrate")
	Shows(env, ns, 2, CONE, "another class's spell")
	for _, id in ipairs(asked) do
		assert(not ICE_LANCES[id], "another class never asks whether Ice Lance is known")
	end
	assert(not SettingsRow(K, "iceLance").showWhen(ns.Settings.current), "another class does not see the switch")
	Clean(env, K, "another class")
end

-- Blizzard's restyled viewer draws its own spell, so the switch is hidden there.
do
	local env, K, ns = New({ known = { [ICE_LANCE_6] = true }, path = "reskin" })
	assert(not SettingsRow(K, "iceLance").showWhen(ns.Settings.current), "on Blizzard's restyled rows the switch is hidden")
	Clean(env, K, "the restyled rows")
end

print("ok - test-cooldowns-ice-lance")
