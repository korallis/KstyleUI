-- test-cooldowns-ice-lance.lua: a mage with Forever's Ice Lance talent sees Ice Lance where the Cooldown Manager lists Fire Blast, whose cooldown it shares, with Ice Lance's icon, tooltip, name, cooldown, usability, key, range tint, proc glow and press, in and out of combat, starting the shared 8 s countdown after either cast and clearing at expiry; learning the talent or flipping Ice Lance for Fire Blast keeps the icon, key and tooltip together, also while Blizzard's layout data is dirty and after it turns readable; Ice Lance's own range check is enabled while a row shows it with a range tint and released after; a rule that names Fire Blast's override keeps matching; a mage without the talent, a secret answer and every other class keep Blizzard's spell.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Duration = dofile("Tools/regression/duration_fixture.lua")
local W = C.W

-- Forever 1.60.1 client data (SpellCategories, SpellCooldowns, CooldownSetSpell, TraitDefinition): every Fire Blast
-- and Ice Lance rank is in spell category 19 with an 8000 ms category cooldown; the mage's one cooldown set lists
-- Fire Blast (2136, its seven ranks linked) and no Ice Lance; Ice Lance's first rank is a Frost talent.
local E, U = C.CATEGORY.Essential, C.CATEGORY.Utility
local FIRE_BLAST, FIRE_BLAST_7, CONE, BLINK, CONFLAGRATE = 2136, 10199, 120, 1953, 17962
local ICE_LANCE_1, ICE_LANCE_6 = 1312002, 1240047
local FIRE_BLASTS = { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }
local ICE_LANCES = { [1312002] = true, [400640] = true, [1240044] = true, [1240045] = true, [1240046] = true, [1240047] = true }
local QUICK_DAMAGE, SHARED_SECONDS, GCD_CATEGORY = 19, 8, 133
local FIRE_BLAST_ID, CONE_ID, BLINK_ID = 199186, 199223, 199185
local SLOT_SPELLS = { [5] = ICE_LANCE_6, [7] = FIRE_BLAST }

local function MageSet()
	return {
		[FIRE_BLAST_ID] = { spellID = FIRE_BLAST, category = E, linkedSpellIDs = FIRE_BLASTS, flags = C.FLAGS.SelectHighestLevelLinkedSpell },
		[CONE_ID] = { spellID = CONE, category = E },
		[BLINK_ID] = { spellID = BLINK, category = U },
	}
end

-- The shared cooldown as the client keeps it: a cast of any rank of either spell starts one 8 s category cooldown for
-- every rank of both, seeded here as its own duration object, and every rank reads nothing once it has run out.
local function ShareCooldown(e, game)
	local shared = {}
	for _, id in ipairs(FIRE_BLASTS) do shared[id] = true end
	for id in pairs(ICE_LANCES) do shared[id] = true end
	local duration, cooldown = e.C_Spell.GetSpellCooldownDuration, e.C_Spell.GetSpellCooldown
	local function Running()
		return game.timed ~= nil and e.GetTime() < game.timed.finish
	end
	e.C_Spell.GetSpellCooldownDuration = function(spell, ignoreGCD)
		if not shared[spell] then return duration(spell, ignoreGCD) end
		return Running() and game.timed or nil
	end
	e.C_Spell.GetSpellCooldown = function(spell)
		if not shared[spell] then return cooldown(spell) end
		return { startTime = e.Secret(0), duration = e.Secret(0), isEnabled = true, isActive = Running(), isOnGCD = false, modRate = 1 }
	end
end

local function New(opts)
	local known, asked = opts.known, {}
	local game = { ranged = { [FIRE_BLAST] = true }, enables = {} }
	local profile = { enabled = true, path = opts.path or "mirror", iceLance = opts.iceLance }
	local saved = { version = 42, profiles = { Default = { Cooldowns = profile } }, characters = {} }
	local env, K, ns = C.New({ saved = saved, cooldowns = opts.cooldowns or MageSet(), layout = opts.layout, setup = function(e)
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
		e.GetActionInfo = function(slot) if SLOT_SPELLS[slot] then return "spell", SLOT_SPELLS[slot] end end
		e.C_Spell.EnableSpellRangeCheck = function(spell, enable)
			game.enables[#game.enables + 1] = { spell, enable }
			game.ranged[spell] = enable and true or nil
		end
		if opts.shared then ShareCooldown(e, game) end
	end })
	env.RunTimers()
	local function Write(key, value)
		K.Options.Write("Cooldowns", key, value)
		env.RunTimers()
	end
	return env, K, ns, Write, asked, game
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

-- The target moves: the client sends SPELL_RANGE_CHECK_UPDATE only for the spells whose range check is enabled
-- (SpellDocumentation.lua:62 and :1131 at Forever 9dc84f0), Blizzard's viewer having enabled Fire Blast, its own base
-- spell (CooldownViewer.lua:736). Fire Blast's update comes last, so it would overwrite Ice Lance's if it reached it.
local function Move(env, game, inRange)
	local spells = {}
	for spell in pairs(game.ranged) do spells[#spells + 1] = spell end
	table.sort(spells, function(a, b) return a > b end)
	for _, spell in ipairs(spells) do
		Fire(env, "SPELL_RANGE_CHECK_UPDATE", spell, inRange[spell] ~= false, true)
	end
end

local function Tinted(icon)
	return icon.tint[1] ~= 1 or icon.tint[2] ~= 1 or icon.tint[3] ~= 1
end

local function Tooltip(env, icon)
	W.Enter(icon)
	local spell = env.GameTooltip.shown and env.GameTooltip.spell
	W.Leave(icon)
	return spell
end

local function Shows(env, ns, id, spell, what)
	local icon = IconOf(ns, "essential", id)
	assert(icon, what .. ": the entry has an icon")
	Fire(env, "SPELL_UPDATE_COOLDOWN")
	assert(icon.icon:GetTexture() == 500000 + spell, what .. ": the icon is spell " .. spell .. "'s, got " .. tostring(icon.icon:GetTexture()))
	local duration = Last(icon.cooldown, "SetCooldownFromDurationObject")
	assert(duration ~= nil and duration.spell == spell, what .. ": the sweep and countdown come from spell " .. spell .. "'s cooldown, got " .. tostring(duration and duration.spell))
	local tip = Tooltip(env, icon)
	assert(tip == spell, what .. ": the tooltip is spell " .. spell .. "'s, got " .. tostring(tip))
	return icon
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " raised no errors")
end

local failures = {}
local function Case(name, fn)
	local ok, err = pcall(fn)
	if not ok then failures[#failures + 1] = name .. ": " .. tostring(err) end
end

Case("a frost mage", function()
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

	env._cdm.cooldowns[FIRE_BLAST_ID].overrideSpellID = FIRE_BLAST_7
	Fire(env, "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", FIRE_BLAST, FIRE_BLAST_7)
	Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_6, "after Blizzard overrides Fire Blast's entry")

	local row = SettingsRow(K, "iceLance")
	assert(row and row.type == "toggle", "Ice Lance for Fire Blast is a switch on the Cooldowns page")
	assert(row.showWhen(ns.Settings.current), "a mage on KstyleUI icons sees the switch")
	Clean(env, K, "a frost mage")
end)

Case("learning the talent", function()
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
	local timed = Last(bar.timer, "SetCooldownFromDurationObject")
	assert(timed ~= nil and timed.spell == ICE_LANCE_1, "and counts Ice Lance's cooldown, got " .. tostring(timed and timed.spell))
	Clean(env, K, "learning the talent")
end)

-- A cast of either spell starts the shared 8 s countdown on the icon, and it clears when the cooldown runs out.
Case("the shared countdown", function()
	local env, K, ns, _, _, game = New({ known = { [ICE_LANCE_6] = true, [FIRE_BLAST_7] = true }, shared = true })
	local icon = IconOf(ns, "essential", FIRE_BLAST_ID)
	assert(icon.cooldown._lastCooldown == false and icon.onCooldown == false, "nothing counts down before a cast")
	for _, cast in ipairs({ { FIRE_BLAST_7, FIRE_BLAST, "Fire Blast" }, { ICE_LANCE_6, ICE_LANCE_1, "Ice Lance" } }) do
		local at = env.GetTime()
		game.timed = Duration.Create(env)
		game.timed:SetTimeFromStart(at, SHARED_SECONDS)
		Fire(env, "SPELL_UPDATE_COOLDOWN", cast[1], cast[2], QUICK_DAMAGE, GCD_CATEGORY)
		local started = icon.cooldown._lastCooldown
		assert(started and started.field == "CooldownFromDurationObject" and started.args[1] == game.timed, cast[3] .. "'s cast starts the shared cooldown on the icon")
		assert(game.timed.start == at and game.timed.duration == SHARED_SECONDS, cast[3] .. "'s cast counts down 8 s")
		assert(icon.onCooldown == true, cast[3] .. "'s cast shows the icon cooling")
		env._time = at + SHARED_SECONDS / 2
		Fire(env, "SPELL_UPDATE_COOLDOWN")
		assert(icon.cooldown._lastCooldown.args[1] == game.timed and icon.onCooldown == true, cast[3] .. ": halfway through it still counts")
		env._time = at + SHARED_SECONDS
		Fire(env, "SPELL_UPDATE_COOLDOWN")
		assert(icon.cooldown._lastCooldown == false and icon.onCooldown == false, cast[3] .. ": at expiry the countdown clears")
		env._time = env._time + 1
	end
	Clean(env, K, "the shared countdown")
end)

-- A Cooldown bars rule that names Fire Blast's override keeps its bar when Ice Lance stands in, and after.
Case("a rule on Fire Blast's override", function()
	local cooldowns = MageSet()
	cooldowns[FIRE_BLAST_ID].overrideSpellID = FIRE_BLAST_7
	local env, K, ns, Write = New({ known = { [ICE_LANCE_6] = true, [FIRE_BLAST_7] = true }, iceLance = false, cooldowns = cooldowns })
	Write("rules.cdBars", tostring(FIRE_BLAST_7))
	local bar = BarOf(ns, FIRE_BLAST_ID)
	assert(bar and bar.name:GetText() == "Spell " .. FIRE_BLAST_7, "switch off: the rule shows Fire Blast's bar, got " .. tostring(bar and bar.name:GetText()))
	Write("iceLance", true)
	bar = BarOf(ns, FIRE_BLAST_ID)
	assert(bar and bar.name:GetText() == "Spell " .. ICE_LANCE_6, "switch on: the same rule keeps the bar, now Ice Lance, got " .. tostring(bar and bar.name:GetText()))
	Write("iceLance", false)
	bar = BarOf(ns, FIRE_BLAST_ID)
	assert(bar and bar.name:GetText() == "Spell " .. FIRE_BLAST_7, "switch off again: Fire Blast's bar, got " .. tostring(bar and bar.name:GetText()))
	Clean(env, K, "a rule on Fire Blast's override")
end)

-- Learning Ice Lance, or flipping the switch in combat, while Blizzard's layout data is dirty: the icon, its key and
-- its tooltip agree, and still agree once the layout turns readable.
Case("the switch with dirty layout data", function()
	local layout = { order = { FIRE_BLAST_ID, CONE_ID, BLINK_ID } }
	local known = {}
	local env, K, ns, Write = New({ known = known, layout = layout })
	Write("essential.keybind", true)
	local function Agree(spell, key, what)
		local icon = IconOf(ns, "essential", FIRE_BLAST_ID)
		local texture, shownKey, tip = icon.icon:GetTexture(), icon.hotkey:GetText(), Tooltip(env, icon)
		assert(texture == 500000 + spell and shownKey == key and tip == spell,
			what .. ", the icon, key and tooltip all show spell " .. spell .. ", got icon " .. tostring(texture) .. ", key " .. tostring(shownKey) .. ", tooltip " .. tostring(tip))
	end
	Agree(FIRE_BLAST, "7", "without the talent, from Blizzard's clean layout")
	env._cdm.provider.dirty = true
	known[ICE_LANCE_6] = true
	Fire(env, "SPELLS_CHANGED")
	Agree(ICE_LANCE_6, "5", "learning Ice Lance while the layout is dirty")
	env.SetCombat(true)
	Write("iceLance", false)
	Agree(FIRE_BLAST, "7", "switched off in combat while the layout is dirty")
	Write("iceLance", true)
	Agree(ICE_LANCE_6, "5", "switched on in combat while the layout is dirty")
	env.SetCombat(false)
	env._cdm.provider.dirty = false
	C.Trigger(env, "CooldownViewerSettings.OnDataChanged")
	env.RunTimers()
	Agree(ICE_LANCE_6, "5", "once the layout is readable")
	Shows(env, ns, FIRE_BLAST_ID, ICE_LANCE_6, "once the layout is readable")
	for key, value in pairs(IconOf(ns, "essential", FIRE_BLAST_ID).entry) do
		assert(not ICE_LANCES[value], "the shown spell is worked out on each read, never stored: the entry's " .. tostring(key) .. " holds Ice Lance")
	end
	Clean(env, K, "the switch with dirty layout data")
end)

-- Ice Lance's range tint is fed by Ice Lance's own range check, which KstyleUI enables while a row shows Ice Lance
-- with a range tint and releases when it stops: the switch, the talent, the range rule and the restyled path.
Case("Ice Lance's range feed", function()
	local known = { [ICE_LANCE_6] = true }
	local env, K, ns, Write, _, game = New({ known = known })
	assert(not game.ranged[ICE_LANCE_6], "no range check for Ice Lance while no range tint wants it")
	Write("rules.range", tostring(FIRE_BLAST))
	assert(game.ranged[ICE_LANCE_6], "a row showing Ice Lance with the range tint enables Ice Lance's own range check")
	local icon = IconOf(ns, "essential", FIRE_BLAST_ID)
	Move(env, game, { [ICE_LANCE_6] = false, [FIRE_BLAST] = true })
	assert(Tinted(icon), "the target leaves Ice Lance's range while Fire Blast still reaches it: tinted")
	Move(env, game, { [ICE_LANCE_6] = true, [FIRE_BLAST] = false })
	assert(not Tinted(icon), "back inside Ice Lance's range while out of Fire Blast's: clear")
	Write("iceLance", false)
	assert(not game.ranged[ICE_LANCE_6], "switching off releases Ice Lance's range check")
	Move(env, game, { [ICE_LANCE_6] = false, [FIRE_BLAST] = false })
	assert(Tinted(icon), "Fire Blast shows again, tinted by its own range")
	Write("iceLance", true)
	assert(game.ranged[ICE_LANCE_6], "switching on enables it again")
	known[ICE_LANCE_6] = nil
	Fire(env, "SPELLS_CHANGED")
	assert(not game.ranged[ICE_LANCE_6], "losing the talent releases it")
	known[ICE_LANCE_6] = true
	Fire(env, "SPELLS_CHANGED")
	assert(game.ranged[ICE_LANCE_6], "learning it again enables it again")
	Write("rules.range", "")
	assert(not game.ranged[ICE_LANCE_6], "clearing the range tint releases it")
	Write("rules.range", tostring(FIRE_BLAST_7))
	assert(not game.ranged[ICE_LANCE_6], "a range tint on Fire Blast's override does not apply before Blizzard overrides the entry")
	env._cdm.cooldowns[FIRE_BLAST_ID].overrideSpellID = FIRE_BLAST_7
	Fire(env, "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", FIRE_BLAST, FIRE_BLAST_7)
	assert(game.ranged[ICE_LANCE_6], "the override makes that rule apply, which enables Ice Lance's range check")
	Move(env, game, { [ICE_LANCE_6] = false, [FIRE_BLAST] = true })
	assert(Tinted(icon), "with the override, the target leaving Ice Lance's range tints the icon")
	env._cdm.cooldowns[FIRE_BLAST_ID].overrideSpellID = nil
	Fire(env, "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", FIRE_BLAST, nil)
	assert(not game.ranged[ICE_LANCE_6], "removing the override stops that rule applying, which releases Ice Lance's range check")
	assert(not Tinted(icon), "and the tint goes with it")
	Write("rules.range", tostring(FIRE_BLAST))
	Write("path", "reskin")
	assert(not game.ranged[ICE_LANCE_6], "Blizzard's restyled rows release it")
	local on, off = 0, 0
	for _, call in ipairs(game.enables) do
		assert(call[1] == ICE_LANCE_6, "KstyleUI enables and releases only Ice Lance's range check, got " .. tostring(call[1]))
		if call[2] then on = on + 1 else off = off + 1 end
	end
	assert(on == 5 and off == 5, "every enable is released once, got " .. on .. " on and " .. off .. " off")
	assert(game.ranged[FIRE_BLAST], "Blizzard's own Fire Blast check is left alone")
	Clean(env, K, "Ice Lance's range feed")
end)

-- Range, proc and press events follow the spell the icon shows: Fire Blast's own events leave Ice Lance's icon alone.
Case("events for the shown spell", function()
	local env, K, ns, Write, _, game = New({ known = { [ICE_LANCE_6] = true } })
	Write("rules.range", tostring(ICE_LANCE_6))
	Write("essential.pressMirror", true)
	local icon = IconOf(ns, "essential", FIRE_BLAST_ID)
	Move(env, game, { [ICE_LANCE_6] = false, [FIRE_BLAST] = true })
	assert(Tinted(icon), "Ice Lance out of range tints the icon, though Fire Blast's in-range update comes after")
	Move(env, game, { [ICE_LANCE_6] = true, [FIRE_BLAST] = false })
	assert(not Tinted(icon), "Ice Lance back in range clears the tint, though Fire Blast's out-of-range update comes after")

	Fire(env, "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", FIRE_BLAST)
	assert(not icon.proc, "Fire Blast's proc does not light Ice Lance's icon")
	Fire(env, "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", ICE_LANCE_6)
	assert(icon.proc, "Ice Lance's proc lights it")
	Fire(env, "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", ICE_LANCE_6)
	env._cdm.overlay[FIRE_BLAST] = true
	Write("essential.procGlow", false)
	Write("essential.procGlow", true)
	assert(not icon.proc, "a refresh reads Ice Lance's overlay, not Fire Blast's")
	env._cdm.overlay[FIRE_BLAST] = nil

	K.Widgets.ActionPressed(7, true)
	assert(not icon.pressHeld, "pressing Fire Blast's button does not press Ice Lance's icon")
	K.Widgets.ActionPressed(7, false)
	K.Widgets.ActionPressed(5, true)
	assert(icon.pressHeld, "pressing Ice Lance's button presses it")
	K.Widgets.ActionPressed(5, false)
	Clean(env, K, "events for the shown spell")
end)

Case("the switch saved off", function()
	local env, K, ns = New({ known = { [ICE_LANCE_6] = true }, iceLance = false })
	assert(ns.Settings.current.iceLance == false, "a saved off stays off")
	Shows(env, ns, FIRE_BLAST_ID, FIRE_BLAST, "with the switch off")
	Clean(env, K, "the switch off")
end)

-- A secret answer from IsSpellKnown is never compared: the entry keeps Fire Blast.
Case("a secret known state", function()
	local env, K, ns = New({ known = { [ICE_LANCE_6] = "secret", [ICE_LANCE_1] = "secret" } })
	Shows(env, ns, FIRE_BLAST_ID, FIRE_BLAST, "a secret known state")
	Clean(env, K, "a secret known state")
end)

-- Every other class: nothing changes, Ice Lance is never asked about and the switch is hidden.
Case("another class", function()
	local cooldowns = { [1] = { spellID = CONFLAGRATE, category = E }, [2] = { spellID = CONE, category = E } }
	local env, K, ns, _, asked = New({ class = "WARLOCK", cooldowns = cooldowns, known = { [ICE_LANCE_6] = true } })
	Shows(env, ns, 1, CONFLAGRATE, "a warlock's Conflagrate")
	Shows(env, ns, 2, CONE, "another class's spell")
	for _, id in ipairs(asked) do
		assert(not ICE_LANCES[id], "another class never asks whether Ice Lance is known")
	end
	assert(not SettingsRow(K, "iceLance").showWhen(ns.Settings.current), "another class does not see the switch")
	Clean(env, K, "another class")
end)

-- Blizzard's restyled viewer draws its own spell, so the switch is hidden there.
Case("the restyled rows", function()
	local env, K, ns = New({ known = { [ICE_LANCE_6] = true }, path = "reskin" })
	assert(not SettingsRow(K, "iceLance").showWhen(ns.Settings.current), "on Blizzard's restyled rows the switch is hidden")
	Clean(env, K, "the restyled rows")
end)

assert(#failures == 0, #failures .. " case(s) failed:\n" .. table.concat(failures, "\n"))
print("ok - test-cooldowns-ice-lance")
