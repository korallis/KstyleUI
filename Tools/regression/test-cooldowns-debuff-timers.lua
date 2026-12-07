-- test-cooldowns-debuff-timers.lua: a mirrored cooldown icon shows the time left on the player's own debuff from its spell on the target (any rank Blizzard links to it), drawn by the aura engine while the spell is not cooling; a proven cooldown or a recharge the player shows takes the icon, a global cooldown alone does not; it follows a target change, never touches the engine's aura buttons while auras are secret, never shows another spell's debuff on a reused icon, skips items and spells Blizzard marks HideAura, retires with its icon, its switch and the module (cleaning up after a secret stop once auras are readable), and a refused engine call stops only the timers (DC-20261207-4: a Balance druid's Moonfire, Insect Swarm, Rake and Rip icons showed no time).
local C = dofile("Tools/regression/cooldowns_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")
local W = C.W

local E, U = C.CATEGORY.Essential, C.CATEGORY.Utility
local MOONFIRE, MOONFIRE_R2, MOONFIRE_R3 = 8921, 8924, 8925
local SWARM, FERAL_FIRE, SWIFTMEND, RAKE, BASH, CHARGED = 5570, 16857, 18562, 1822, 5211, 9001
local MOONFIRE_ENTRY = { spellID = MOONFIRE, category = E, linkedSpellIDs = { MOONFIRE, MOONFIRE_R2, MOONFIRE_R3 } }

local function New(cooldowns, install)
	return C.New({ cooldowns = cooldowns, setup = function(e)
		C.Game(e)
		Slots.Install(e)
		if install then install(e) end
	end })
end

local function TargetChangeListeners(env)
	local n = 0
	for _, frame in ipairs(env._frames) do
		if frame:IsEventRegistered("PLAYER_TARGET_CHANGED") then n = n + 1 end
	end
	return n
end

local function Icon(row, spell, category)
	for i = 1, row.count do
		local entry = row.icons[i].entry
		if entry and (spell and entry.spellID == spell or category and entry.categoryID == category) then return row.icons[i] end
	end
	error("no icon for " .. tostring(spell or category))
end

local function Layer(env, icon)
	for _, c in ipairs(env._slotContainers) do
		local gate = c:GetParent()
		if gate and gate:GetParent() == icon then
			local slot = c._slots.uptime
			return { container = c, gate = gate, button = slot and slot.frame, cooldown = slot and slot.frame._cooldown }
		end
	end
end

local function Showing(env, icon)
	local layer = Layer(env, icon)
	if not (layer and layer.button) then return false end
	local shown = Slots.Engine(env, function() return layer.button:IsShown() end)
	return shown and layer.container._enabled == true and layer.gate:GetAlpha() == 1 and icon:IsShown()
end

local function Logged(env, text)
	for _, line in ipairs(env.KstyleUIDB.devlog) do
		if line.module == "Cooldowns" and tostring(line.message):find(text, 1, true) then return true end
	end
	return false
end

local cooldowns = {
	[11] = MOONFIRE_ENTRY,
	[12] = { spellID = SWARM, category = E },
	[13] = { spellID = FERAL_FIRE, category = E },
	[14] = { spellID = SWIFTMEND, category = E },
	[15] = { spellID = RAKE, category = E, flags = C.FLAGS.HideAura },
	[16] = { spellCategoryID = 1711, category = E },
	[17] = { spellID = CHARGED, category = E, charges = true },
	[21] = { spellID = BASH, category = U },
}
local env, K, ns = New(cooldowns)
local cdm = env._cdm
local idle = TargetChangeListeners(env)
C.Enable(env, K)
env.RunTimers()
local essential = ns.Mirror.Row("essential")
assert(essential and essential.count == 7, "the essential row mirrors its seven cooldowns")
local function Shows(icon) return Showing(env, icon) end

local moonfire, swarm, feral, charged = Icon(essential, MOONFIRE), Icon(essential, SWARM), Icon(essential, FERAL_FIRE), Icon(essential, CHARGED)
assert(Layer(env, moonfire) and Layer(env, swarm) and Layer(env, feral), "every spell icon Blizzard does not mark HideAura gets a debuff timer layer")
assert(Layer(env, moonfire).container._unit == "target", "the layer reads the target")
assert(Layer(env, moonfire).container._slots.uptime.filter == "HARMFUL|PLAYER", "and only the player's own debuffs")
local ids = Layer(env, moonfire).container._slots.uptime.candidates.includeSpellIDs
assert(ids[MOONFIRE] and ids[MOONFIRE_R2] and ids[MOONFIRE_R3], "the slot matches every rank Blizzard links to the spell")
assert(not Shows(Icon(essential, SWIFTMEND)), "a spell with no debuff on the target shows no timer")
assert(not Layer(env, Icon(essential, RAKE)), "a spell Blizzard marks HideAura gets no layer")
assert(not Layer(env, Icon(essential, nil, 1711)), "an item category gets no layer")
assert(not Shows(moonfire), "no timer shows before the debuff lands")

local level = Layer(env, moonfire).cooldown:GetFrameLevel()
assert(level > moonfire.cooldown:GetFrameLevel() and level < moonfire.overlay:GetFrameLevel(), "the timer sits over the icon's own sweep and under its count and keybind")
assert(W.LastCall(Layer(env, moonfire).button, "EnableMouse")[1] == false, "the engine's aura button leaves the icon's tooltip to the icon")

env._now = env._time
Slots.Set(env, "target", { { id = MOONFIRE_R2, harmful = true, start = env._time, duration = 12 } })
assert(Shows(moonfire), "a lower rank of Moonfire on the target shows on the Moonfire icon")
assert(W.LastCall(Layer(env, moonfire).cooldown, "SetCooldownFromDurationObject")[1].finish == env._time + 12, "with the debuff's own time left")
assert(not Shows(swarm), "and on no other icon")

Slots.Set(env, "target", { { id = SWARM, harmful = true, mine = false, start = env._time, duration = 12 } })
assert(not Shows(swarm) and not Shows(moonfire), "another player's Insect Swarm shows nothing")

-- A proven cooldown takes the icon; the global cooldown alone never does, even when a settings change rereads the spell mid-GCD.
Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
assert(Shows(feral), "Faerie Fire's debuff shows while its spell is ready")
cdm.cooldown[FERAL_FIRE] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(feral.onCooldown and not Shows(feral), "the spell's own cooldown takes the icon while it cools")
cdm.cooldown[FERAL_FIRE] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(not feral.onCooldown and Shows(feral), "the debuff's time comes back when the cooldown ends")
K.Options.Write("Cooldowns", "essential.gcd", true)
cdm.cooldown[FERAL_FIRE] = { active = true, gcd = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(Shows(feral), "a global cooldown alone leaves the debuff's time up")
K.Options.Write("Cooldowns", "essential.timerSize", 15)
assert(Shows(feral), "even when a settings change rereads the spell during it")
cdm.cooldown[FERAL_FIRE] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
K.Options.Write("Cooldowns", "essential.gcd", false)

-- A recharge the player shows with Recharge countdown keeps its place over the debuff.
K.Options.Write("Cooldowns", "rules.chargeTimer", tostring(CHARGED))
cdm.charges[CHARGED] = { current = 1, max = 2 }
Slots.Set(env, "target", { { id = CHARGED, harmful = true, start = env._time, duration = 20 } })
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(charged.recharging and not Shows(charged), "a shown recharge keeps the icon")
cdm.charges[CHARGED] = { current = 2, max = 2 }
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(not charged.recharging and Shows(charged), "the debuff's time shows once every charge is back")
K.Options.Write("Cooldowns", "rules.chargeTimer", "")

-- A new target's debuffs arrive with the target change, not with a UNIT_AURA.
env._slotAuras.target = { { id = SWARM, harmful = true, start = env._time, duration = 12 } }
assert(not Shows(swarm), "the engine has not read the new target yet")
env.SetTarget(true)
assert(Shows(swarm) and not Shows(feral), "the target change rereads every timer")

-- While auras are secret the aura buttons refuse addon calls: a change waits and its stale timer hides.
cdm.secretAuras = true
env.SetCombat(true)
env.FireEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", MOONFIRE, 8929)
K.Options.Write("Cooldowns", "essential.timerSize", 16)
Slots.Set(env, "target", { { id = 8929, harmful = true, start = env._time, duration = 12 } })
assert(not Shows(moonfire), "an icon whose spell changed while auras are secret hides its stale timer")
Slots.Set(env, "target", { { id = SWARM, harmful = true, start = env._time, duration = 12 } })
assert(Shows(swarm), "an unchanged icon keeps its timer while auras are secret")
cdm.secretAuras = false
env.SetCombat(false)
Slots.Set(env, "target", { { id = 8929, harmful = true, start = env._time, duration = 12 } })
assert(Shows(moonfire), "once auras are readable the icon follows its new spell")
assert(Layer(env, moonfire).container._slots.uptime.candidates.includeSpellIDs[8929], "through its slot's filter")
env.FireEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", MOONFIRE, nil)

-- An icon reused for another spell drops the old spell's debuff at once, before the engine rebuilds its slot,
-- and an icon the shorter list leaves behind retires its layer.
Slots.Set(env, "target", { { id = MOONFIRE, harmful = true, start = env._time, duration = 12 } })
assert(Shows(moonfire), "Moonfire's time shows on the first icon")
local last = essential.icons[7]
cooldowns[11] = nil
env.FireEvent("COOLDOWN_VIEWER_DATA_LOADED")
env.RunTimers()
assert(essential.count == 6 and moonfire.entry.spellID == SWARM, "the first icon now holds Insect Swarm")
assert(not Shows(moonfire), "and never shows Moonfire's time, even before the engine rebuilds its slot")
W.Tick(env)
assert(not Shows(moonfire), "nor after it")
assert(Layer(env, last).container._enabled == false, "the icon the shorter list leaves behind retires its layer")
cooldowns[11] = MOONFIRE_ENTRY
env.FireEvent("COOLDOWN_VIEWER_DATA_LOADED")
env.RunTimers()
W.Tick(env)
assert(moonfire.entry.spellID == MOONFIRE and Shows(moonfire), "Moonfire takes the first icon back with its time")

-- The switch and the module stop all of it.
K.Options.Write("Cooldowns", "essential.debuffTimers", false)
assert(not Shows(moonfire) and Layer(env, moonfire).container._enabled == false, "Debuff timers off stops the essential row's layers")
assert(TargetChangeListeners(env) == idle + 1, "the utility row still listens for the target")
K.Options.Write("Cooldowns", "utility.debuffTimers", false)
assert(TargetChangeListeners(env) == idle, "with both rows off nothing listens for the target")
K.Options.Write("Cooldowns", "essential.debuffTimers", true)
K.Options.Write("Cooldowns", "utility.debuffTimers", true)
assert(Shows(moonfire), "switching it back on shows the timer again")
K.Options.Write("Cooldowns", "utility.onlyCooling", true)
assert(Layer(env, Icon(ns.Mirror.Row("utility"), BASH)).container._enabled == false, "an Only while cooling row shows no debuff timers")

-- A stop while auras are secret hides every timer at once and finishes its cleanup once they are readable.
cdm.secretAuras = true
K.Modules.Disable("Cooldowns")
for _, c in ipairs(env._slotContainers) do
	assert(c:GetParent():GetAlpha() == 0, "a stop while auras are secret hides every timer")
end
cdm.secretAuras = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
for _, c in ipairs(env._slotContainers) do
	assert(c._enabled == false, "and disables every layer once auras are readable")
end
assert(TargetChangeListeners(env) == idle, "and nothing listens for the target")
K.Modules.Enable("Cooldowns")
env.RunTimers()
assert(Shows(moonfire), "starting again brings the timers back")
K.Modules.Disable("Cooldowns")
for _, c in ipairs(env._slotContainers) do
	assert(c._enabled == false, "disabling the module stops every layer")
end
assert(TargetChangeListeners(env) == idle, "and nothing listens for the target")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

-- A refused engine call stops the debuff timers and leaves the cooldown row running.
local broken, K2, ns2 = New({ [11] = MOONFIRE_ENTRY, [12] = { spellID = SWARM, category = E } }, function(e)
	local create = e.CreateFrame
	e.CreateFrame = function(kind, ...)
		local frame = create(kind, ...)
		if kind == "AuraContainer" then
			local add = frame.AddAuraSlot
			frame.AddAuraSlot = function(self, key, filter, options)
				if options.candidateFilters.includeSpellIDs[MOONFIRE] then error("aura slot refused") end
				return add(self, key, filter, options)
			end
		end
		return frame
	end
end)
local brokenIdle = TargetChangeListeners(broken)
C.Enable(broken, K2)
broken.RunTimers()
local row = ns2.Mirror.Row("essential")
assert(row.count == 2 and row.icons[1].entry and row.icons[2].entry, "the cooldown row still shows every spell")
Slots.Set(broken, "target", { { id = SWARM, harmful = true, start = broken._time, duration = 12 }, { id = MOONFIRE, harmful = true, start = broken._time, duration = 12 } })
assert(not Showing(broken, row.icons[1]) and not Showing(broken, row.icons[2]), "and no debuff timer shows")
assert(Logged(broken, "debuff timers stopped after an error"), "the devlog says why")
assert(TargetChangeListeners(broken) == brokenIdle, "nothing is left listening for the target")
assert(#broken._errors == 0 and K2.ErrorCount() == 0, tostring(broken._errors[1]))

print("ok: cooldown icons show the player's own debuff time on the target")
