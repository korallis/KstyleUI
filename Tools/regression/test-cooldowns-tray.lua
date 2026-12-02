-- test-cooldowns-tray.lua: Utility cooldowns > Only while cooling shows a spell only while it is proven cooling or recharging, in list order from the end Growth starts at, parks spells past the grid, keeps one unreadable item out instead of failing the row, and changes nothing while it is off.
local C = dofile("Tools/regression/cooldowns_env.lua")
local W = C.W
local U = C.CATEGORY.Utility

-- Ten known utility spells: Deterrence (19263, which wears an aura face), a charge spell (2002), then 2004 to 2011.
-- 203 stays unlearned, as in C.Sample.
local function Sample()
	local sample = C.Sample()
	sample[201].spellID = 19263
	sample[202].charges = true
	for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = U } end
	return sample
end

local function Profile(utility)
	return { version = 42, profiles = { Default = { Cooldowns = { enabled = true, path = "mirror", utility = utility } } }, characters = {} }
end

local function New(utility, setup, cooldowns)
	local game
	local env, K, ns = C.New({ saved = Profile(utility), cooldowns = cooldowns or Sample(), setup = function(e)
		C.Game(e)
		game = e
		e._sounds = {}
		e.SOUNDKIT = { RAID_WARNING = 8959, READY_CHECK = 8960 }
		e.PlaySound = function(kit) e._sounds[#e._sounds + 1] = kit end
		-- cdm.unreadable[spell]: GetSpellCooldown answers secret flags for that spell, as a restricted client could.
		local real = e.C_Spell.GetSpellCooldown
		e.C_Spell.GetSpellCooldown = function(spell)
			if e._cdm.unreadable and e._cdm.unreadable[spell] then
				return { startTime = e.Secret(0), duration = e.Secret(0), isEnabled = true, isActive = e.Secret(true), isOnGCD = e.Secret(false), modRate = 1 }
			end
			return real(spell)
		end
		if setup then setup(e) end
	end })
	assert(game == env)
	env.RunTimers()
	local function Write(key, value)
		K.Options.Write("Cooldowns", key, value)
		env.RunTimers()
	end
	return env, K, ns, Write
end

local TRAY = { onlyCooling = true, columns = 8, rows = 1, growth = "left" }

local function Find(row, spell)
	for i = 1, row.count do
		local icon = row.icons[i]
		if icon.entry and icon.entry.spell == spell then return icon end
	end
end

local function X(icon)
	return select(4, icon:GetPoint(1))
end

local function Mouse(icon)
	local call = W.LastCall(icon, "EnableMouse")
	return call and call[1]
end

local function Shown(icon)
	return icon:GetAlpha() == 1 and not icon.ruleHidden and Mouse(icon) ~= false
end

local function Quiet(icon)
	return icon:GetAlpha() == 0 and icon.ruleHidden == true and Mouse(icon) == false
end

local function Clean(env, K, label)
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

-- 1. The setting: off by default, a toggle on the Utility cooldowns rows, shown only while the row is KstyleUI icons.
do
	local env, K, ns = New(nil)
	assert(ns.Settings.defaults.utility.onlyCooling == false, "Only while cooling is off by default")
	assert(ns.Settings.defaults.essential.onlyCooling == nil, "the essential row has no Only while cooling")
	local row = K.Options.Row("Cooldowns", "utility.onlyCooling")
	assert(row and row.type == "toggle", "Only while cooling is a toggle")
	assert(K.Options.Row("Cooldowns", "essential.onlyCooling") == nil, "no essential row")
	local section = K.Store.Module("Cooldowns")
	assert(row.showWhen(section), "shown on the mirror")
	section.path = "reskin"
	assert(not row.showWhen(section), "hidden on Blizzard's restyled row, which cannot hide a ready spell")
	section.path = "mirror"
	assert(ns.Settings.Read().utility.onlyCooling == false, "it reads off by default")
	Clean(env, K, "settings")
end

local env, K, ns, Write = New(TRAY)
local cdm = env._cdm
local row = ns.Mirror.Row("utility")
assert(row and row.cfg.onlyCooling == true, "the utility row reads Only while cooling")
assert(row.count == 10, "the row tracks every listed spell past its eight columns, got " .. tostring(row.count))
assert(ns.Row.Tracked(row.cfg) == 24, "under the switch a row tracks 24 spells")

-- 2. All ready: every icon at alpha 0 with no mouse and no place; no face, proc or ready glow plays.
Write("utility.readyGlow", true)
for i = 1, row.count do
	local icon = row.icons[i]
	assert(Quiet(icon) and icon.ruleGap and icon.hushed, "a ready spell " .. tostring(icon.entry.spell) .. " is held quiet with no place")
	assert(icon.ready ~= true, "a quiet icon shows no ready glow")
end
local deterrence = Find(row, 19263)
assert(not (deterrence.medFace and (deterrence.medFace.cover:IsShown() or deterrence.medFace.loop:IsPlaying())), "a quiet Deterrence plays no aura face")
cdm.overlay[2004] = true
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 2004)
assert(Find(row, 2004).proc ~= true, "a quiet icon shows no proc")
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", env.Secret(2004))
assert(Find(row, 2004).proc ~= true, "a secret proc event lights no quiet icon")

-- 3. A spell made active by the cooldown event shows at the right end; a later-listed spell joins on its left.
local function Slot(n, shown)
	return K.Widgets.Snap(row.holder, (ns.Grid.Offset(n, shown, row.cfg)))
end
cdm.cooldown[2004] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
local first = Find(row, 2004)
assert(Shown(first) and not first.hushed, "a cooling spell shows")
assert(first.proc == true, "it shows its proc again once it shows")
assert(math.abs(X(first) - Slot(1, 1)) < 1e-6 and Slot(1, 1) > Slot(2, 2), "the first cooling spell stands at the right end")
cdm.cooldown[2006] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
local second = Find(row, 2006)
assert(Shown(second), "a second cooling spell shows")
assert(X(second) < X(first) and math.abs(X(first) - Slot(1, 2)) < 1e-6 and math.abs(X(second) - Slot(2, 2)) < 1e-6, "the later-listed spell joins on the left, the first keeps its place")
cdm.overlay[2004] = nil
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 2004)

-- 4. The global cooldown alone shows nothing: active with isOnGCD in the event, or active outside the event then a rebuild.
cdm.cooldown[2007] = { active = true, gcd = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Quiet(Find(row, 2007)), "a spell on the global cooldown alone stays out of the tray")
cdm.cooldown[2008] = { active = true }
env.FireEvent("SPELLS_CHANGED")
env.RunTimers()
assert(Find(row, 2008).onCooldown == true and Quiet(Find(row, 2008)), "active outside the event is not proof")
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Shown(Find(row, 2008)), "the next cooldown event proves it")
cdm.cooldown[2007], cdm.cooldown[2008] = nil, nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Quiet(Find(row, 2008)), "ready again, it leaves")

-- 5. Unreadable flags fall back to the icon's own sweep only while that sweep leaves out the global cooldown.
Write("utility.gcd", true)
cdm.unreadable = { [2009] = true }
Find(row, 2009).cooling = true
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Find(row, 2009).onCooldown == true and Quiet(Find(row, 2009)), "a sweep that includes the global cooldown is no proof")
Write("utility.gcd", false)
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Shown(Find(row, 2009)), "a sweep without the global cooldown is proof inside the event")
cdm.unreadable = nil
Find(row, 2009).cooling = false
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Quiet(Find(row, 2009)), "readable again and ready, it leaves")

-- 6. The cooldown widget finishing hides the spell at once, mid global cooldown, with the ready sound once; a finish
-- the widget fires while the module sets its cooldown is ignored.
Write("rules.sound", "2004, 2005")
Write("readySound", "ready")
first = Find(row, 2004)
assert(Shown(first), "2004 still cools")
cdm.cooldown[2004] = { active = true, gcd = true }
first.cooldown:GetScript("OnCooldownDone")(first.cooldown)
assert(Quiet(first), "the finished spell leaves at once, though the global cooldown runs")
assert(#env._sounds == 1 and env._sounds[1] == 8960, "the ready sound plays once, got " .. #env._sounds)
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Quiet(first) and #env._sounds == 1, "the global cooldown brings it back neither seen nor heard")
cdm.cooldown[2004] = nil
cdm.cooldown[2005] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
local fifth = Find(row, 2005)
assert(Shown(fifth), "2005 cools")
local cooldown = fifth.cooldown
local realSet = cooldown.SetCooldownFromDurationObject
cooldown.SetCooldownFromDurationObject = function(self, duration)
	realSet(self, duration)
	self:GetScript("OnCooldownDone")(self)
end
local dark = 0
for _, call in ipairs(W.Calls(fifth, "SetAlpha")) do if call[1] == 0 then dark = dark + 1 end end
env.FireEvent("SPELL_UPDATE_COOLDOWN")
local darkAfter = 0
for _, call in ipairs(W.Calls(fifth, "SetAlpha")) do if call[1] == 0 then darkAfter = darkAfter + 1 end end
assert(Shown(fifth) and darkAfter == dark and #env._sounds == 1, "a finish during the setter neither hides the spell nor sounds")
assert(ns.Path.Get("utility") == "mirror", "the setter ran")
cooldown.SetCooldownFromDurationObject = nil
Write("rules.sound", "")
Write("readySound", "")

-- 7. A list change keeps a proven spell shown: a new spell listed first moves every entry to the next icon.
assert(Shown(Find(row, 2006)), "2006 still cools")
local before = Find(row, 2006)
cdm.cooldowns[200] = { spellID = 2000, category = U }
env.FireEvent("SPELLS_CHANGED")
env.RunTimers()
assert(row.icons[1].entry.spell == 2000 and Find(row, 2006) ~= before, "the list moved 2006 to another icon")
assert(Shown(Find(row, 2006)), "a proven spell stays shown across the list change")
assert(Quiet(row.icons[1]), "the new ready spell stays out")

-- 8. A charge spell shows while a charge recharges, its recharge numbers steady through the global cooldown;
-- Hide until all charges are spent keeps it out until every charge is spent.
local charged = Find(row, 2002)
cdm.charges[2002] = { current = 1, max = 2 }
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(Shown(charged), "a recharging charge spell shows")
assert(charged.rechargeNumbers == true and W.LastCall(charged.chargeCooldown, "SetHideCountdownNumbers")[1] == false, "its recharge shows numbers without the Recharge countdown rule")
cdm.cooldown[2002] = { active = true, gcd = true }
env.FireEvent("SPELLS_CHANGED")
env.RunTimers()
assert(charged.onCooldown == true, "outside the event the global cooldown reads as active")
assert(Shown(charged) and charged.rechargeNumbers == true and W.LastCall(charged.chargeCooldown, "SetHideCountdownNumbers")[1] == false, "the recharge numbers hold steady through the global cooldown")
env.FireEvent("SPELL_UPDATE_COOLDOWN")
cdm.cooldown[2002] = nil
Write("rules.spent", "2002")
assert(Quiet(charged), "Hide until all charges are spent keeps a charge spell out while a charge is left")
Write("rules.spent", "")
assert(Shown(charged), "without the rule it shows again")
cdm.charges[2002] = nil
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(Quiet(charged), "full charges and no cooldown: it leaves")

-- 9. Nine cooling in eight columns: the ninth is parked at alpha 0 with no mouse and no rail, in one layout pass, and
-- returns when a place frees.
local nine = { 2000, 19263, 2002, 2004, 2005, 2006, 2007, 2008, 2009 }
for spell in pairs(cdm.cooldown) do cdm.cooldown[spell] = nil end
for _, spell in ipairs(nine) do cdm.cooldown[spell] = { active = true } end
local passes, place = 0, ns.Row.Place
row.Place = function(self) passes = passes + 1; return place(self) end
env.FireEvent("SPELL_UPDATE_COOLDOWN")
row.Place = nil
assert(passes == 1 and not row.placeOwed, "nine spells starting at once take one layout pass, got " .. passes)
local parked = Find(row, 2009)
for i = 1, 8 do assert(Shown(Find(row, nine[i])) and not Find(row, nine[i]).parked, "spell " .. nine[i] .. " stands in the grid") end
assert(parked.parked == true and Quiet(parked) and not parked.ruleGap, "the ninth is parked, quiet, with no mouse")
local function Spans()
	local out = {}
	for _, rail in ipairs(row.rails or {}) do
		if rail[1]:IsShown() then out[#out + 1] = select(4, rail[1]:GetPoint(1)) .. ":" .. select(4, rail[1]:GetPoint(2)) end
	end
	return table.concat(out, " ")
end
local spans = Spans()
assert(spans ~= "", "the eight placed medals stand on a rail")
parked:ClearAllPoints()
parked:SetPoint("TOPLEFT", row.content, "TOPLEFT", -200, 0)
row:Rails()
assert(Spans() == spans, "no rail reaches for a parked spell where it last stood: " .. Spans() .. " against " .. spans)
cdm.cooldown[2000] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(not parked.parked and Shown(parked), "a freed place brings the parked spell back with its mouse")
assert(math.abs(X(parked) - Slot(8, 8)) < 1e-6, "it takes the last place")
for spell in pairs(cdm.cooldown) do cdm.cooldown[spell] = nil end
env.FireEvent("SPELL_UPDATE_COOLDOWN")

-- 10. The essential row's overflow joins the tray and shows only while it cools.
Write("essential.columns", 2)
Write("essential.rows", 1)
Write("essential.overflow", true)
local over = Find(row, 1033)
assert(over and row.count == 12, "the essential row's third spell joins the tray's tracked list")
assert(Quiet(over), "ready, it stays out")
cdm.cooldown[1033] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Shown(over), "cooling, it shows in the tray")
cdm.cooldown[1033] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")

-- 11. Cooldown and aura restrictions, each entered and left: the tray keeps working with secret duration objects and
-- the buff mirror frozen.
cdm.secretCooldowns = true
for _, spell in ipairs({ 2004, 2005, 2006 }) do cdm.durations[spell] = env.Secret(C.Duration(spell)) end
cdm.cooldown[2005] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Shown(Find(row, 2005)) and Quiet(Find(row, 2004)), "under the cooldown restriction a cooling spell shows and a ready one stays out")
assert(env.issecretvalue(W.LastCall(Find(row, 2005).cooldown, "SetCooldownFromDurationObject")[1]), "the secret duration reaches the widget untouched")
cdm.secretCooldowns = false
for _, spell in ipairs({ 2004, 2005, 2006 }) do cdm.durations[spell] = nil end
cdm.cooldown[2005], cdm.cooldown[2004] = nil, { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Quiet(Find(row, 2005)) and Shown(Find(row, 2004)), "after the restriction the tray follows the cooldowns")
cdm.secretAuras = true
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
env.RunTimers()
cdm.cooldown[2004] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Quiet(Find(row, 2004)), "under the aura restriction the tray keeps following the cooldowns")
cdm.secretAuras = false
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
env.RunTimers()
cdm.cooldown[2006] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Shown(Find(row, 2006)), "after the aura restriction the tray still works")
assert(ns.Path.Get("utility") == "mirror" and ns.Path.Get("essential") == "mirror", "no restriction sends a row to Blizzard's viewer")
Clean(env, K, "the tray")

-- 12. One potion whose timer cannot be read stays out of the tray, and the row stays on the mirror; with the switch off
-- the row falls back to Blizzard's viewer as it always has.
local function Potion(utility)
	local sample = Sample()
	sample[212] = { spellCategoryID = 30, category = U }
	local e, k, n = New(utility, function(game)
		game.C_Spell.GetLastCategoryCooldownSource = function() return nil, 5512 end
		game.C_Spell.GetItemCooldown = function()
			return { startTime = game.Secret(5), duration = 120, modRate = 1, isEnabled = true, isActive = true, isOnGCD = false }
		end
	end, sample)
	return e, k, n
end
do
	local e, k, n = Potion(TRAY)
	local tray = n.Mirror.Row("utility")
	local potion
	for i = 1, tray.count do if tray.icons[i].entry.categoryID == 30 then potion = tray.icons[i] end end
	assert(potion and Quiet(potion), "an unreadable potion stays out of the tray")
	e._cdm.cooldown[2004] = { active = true }
	e.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(n.Path.Get("utility") == "mirror" and Shown(Find(tray, 2004)), "the tray stays on the mirror and keeps working")
	Clean(e, k, "unreadable potion")
end
do
	local sample = Sample()
	sample[212] = { spellID = 2012, spellCategoryID = 30, category = U }
	local item
	local e, k, n, set = New(TRAY, function(game)
		game.C_Spell.GetLastCategoryCooldownSource = function() return nil, 5512 end
		game.C_Spell.GetItemCooldown = function() return item end
	end, sample)
	set("rules.sound", "2012")
	set("readySound", "ready")
	local tray = n.Mirror.Row("utility")
	local potion
	for i = 1, tray.count do if tray.icons[i].entry.categoryID == 30 then potion = tray.icons[i] end end
	item = { startTime = 990, duration = 120, modRate = 1, isEnabled = true, isActive = true, isOnGCD = false }
	e.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(potion and Shown(potion) and #e._sounds == 0, "a readable cooling potion shows")
	item.startTime = e.Secret(990)
	e.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(Quiet(potion) and #e._sounds == 0, "a potion whose timer turns unreadable leaves the tray without the ready sound, got " .. #e._sounds)
	item.startTime = 990
	e.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(Shown(potion) and #e._sounds == 0, "readable again and still cooling, it returns")
	e._time = 1200
	e.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(Quiet(potion) and #e._sounds == 1 and e._sounds[1] == 8960, "its real ready plays the sound once, got " .. #e._sounds)
	Clean(e, k, "potion timer lost and found")
end
do
	local sample = Sample()
	sample[212] = { spellID = 2012, spellCategoryID = 30, category = U }
	local item
	local e, k, n, set = New(TRAY, function(game)
		game.C_Spell.GetLastCategoryCooldownSource = function() return nil, 5512 end
		game.C_Spell.GetItemCooldown = function() return item end
	end, sample)
	set("rules.sound", "2012")
	set("readySound", "ready")
	local tray = n.Mirror.Row("utility")
	local potion
	for i = 1, tray.count do if tray.icons[i].entry.categoryID == 30 then potion = tray.icons[i] end end
	item = { startTime = 990, duration = 120, modRate = 1, isEnabled = true, isActive = true, isOnGCD = false }
	e.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(potion and Shown(potion) and #e._sounds == 0, "a readable cooling potion shows")
	item.startTime = e.Secret(990)
	e.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(Quiet(potion) and #e._sounds == 0, "a potion whose timer turns unreadable in a bag update leaves without the ready sound, got " .. #e._sounds)
	item.startTime = 990
	e.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(Shown(potion) and #e._sounds == 0, "readable again in a bag update and still cooling, the proven timer returns")
	e._time = 1200
	e.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(Quiet(potion) and #e._sounds == 1 and e._sounds[1] == 8960, "its real ready in a bag update plays the sound once, got " .. #e._sounds)
	item = { startTime = 1300, duration = 120, modRate = 1, isEnabled = true, isActive = true, isOnGCD = false }
	e._time = 1310
	e.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(Quiet(potion), "a new timer seen only in a bag update waits for proof")
	Clean(e, k, "potion timer found in a bag update")
end
do
	local e, k, n = Potion(nil)
	assert(n.Path.Get("utility") == "reskin", "with the switch off an unreadable potion sends the row to Blizzard's viewer, as before")
	Clean(e, k, "unreadable potion, switch off")
end

-- 13. Switched off, the row is what it was: a row switched on then off again matches one never switched on, every
-- spell shown at alpha 1 in the grid's places.
local function State(utility, toggle)
	local e, k, n, set = New(utility)
	if toggle then
		set("utility.onlyCooling", true)
		e._cdm.cooldown[2004] = { active = true }
		e.FireEvent("SPELL_UPDATE_COOLDOWN")
		set("utility.onlyCooling", false)
	else
		e._cdm.cooldown[2004] = { active = true }
		e.FireEvent("SPELL_UPDATE_COOLDOWN")
	end
	local tray, out = n.Mirror.Row("utility"), {}
	for i = 1, tray.count do
		local icon = tray.icons[i]
		out[i] = { icon.entry.spell, icon:GetAlpha(), X(icon), icon.ruleGap or false, icon.parked or false, icon.hushed or false, Mouse(icon) }
	end
	Clean(e, k, "switch off")
	return out, tray
end
local plain, plainRow = State({ columns = 8, rows = 1, growth = "left" }, false)
local toggled = State({ columns = 8, rows = 1, growth = "left" }, true)
assert(#plain == 8 and #toggled == 8, "off, the row holds its eight columns, got " .. #plain .. " and " .. #toggled)
for i = 1, #plain do
	for j = 1, #plain[i] do
		assert(plain[i][j] == toggled[i][j], "icon " .. i .. " field " .. j .. ": " .. tostring(plain[i][j]) .. " never switched, " .. tostring(toggled[i][j]) .. " switched on and off")
	end
	assert(plain[i][2] == 1 and plain[i][4] == false, "off, every spell shows")
	assert(math.abs(plain[i][3] - K.Widgets.Snap(plainRow.holder, (ns.Grid.Offset(i, 8, plainRow.cfg)))) < 1e-6, "off, icon " .. i .. " stands in its grid place")
end

print("cooldowns tray: Only while cooling shows proven cooling spells, parks past the grid, keeps unreadable items out and changes nothing while off")
