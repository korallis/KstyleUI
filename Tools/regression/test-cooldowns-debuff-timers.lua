-- test-cooldowns-debuff-timers.lua: a mirrored cooldown icon shows the time left on the player's own debuff from its spell on the target (any rank Blizzard links to it), drawn by the aura engine while the spell is not cooling; it follows a target change, never touches the engine's aura buttons while auras are secret, skips items and spells Blizzard marks HideAura, and stops with its switch and with the module (DC-20261207-4: a Balance druid's Moonfire, Insect Swarm, Rake and Rip icons showed no time).
local C = dofile("Tools/regression/cooldowns_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")
local W = C.W

local E, U = C.CATEGORY.Essential, C.CATEGORY.Utility
local MOONFIRE, MOONFIRE_R2, MOONFIRE_R3 = 8921, 8924, 8925
local SWARM, FERAL_FIRE, SWIFTMEND, RAKE, BASH = 5570, 16857, 18562, 1822, 5211
local cooldowns = {
	[11] = { spellID = MOONFIRE, category = E, linkedSpellIDs = { MOONFIRE, MOONFIRE_R2, MOONFIRE_R3 } },
	[12] = { spellID = SWARM, category = E },
	[13] = { spellID = FERAL_FIRE, category = E },
	[14] = { spellID = SWIFTMEND, category = E },
	[15] = { spellID = RAKE, category = E, flags = C.FLAGS.HideAura },
	[16] = { spellCategoryID = 1711, category = E },
	[21] = { spellID = BASH, category = U },
}

local env, K, ns = C.New({ cooldowns = cooldowns, setup = function(e)
	C.Game(e)
	Slots.Install(e)
end })
local cdm = env._cdm

local function TargetChangeListeners()
	local n = 0
	for _, frame in ipairs(env._frames) do
		if frame:IsEventRegistered("PLAYER_TARGET_CHANGED") then n = n + 1 end
	end
	return n
end

local idle = TargetChangeListeners()
C.Enable(env, K)
env.RunTimers()
local essential = ns.Mirror.Row("essential")
assert(essential and essential.count == 6, "the essential row mirrors its six cooldowns")

local function Icon(row, spell, category)
	for i = 1, row.count do
		local entry = row.icons[i].entry
		if entry and (spell and entry.spellID == spell or category and entry.categoryID == category) then return row.icons[i] end
	end
	error("no icon for " .. tostring(spell or category))
end

local function Layer(icon)
	for _, c in ipairs(env._slotContainers) do
		local gate = c:GetParent()
		if gate and gate:GetParent() == icon then
			local slot = c._slots.uptime
			return { container = c, gate = gate, button = slot.frame, cooldown = slot.frame._cooldown }
		end
	end
end

local function Showing(icon)
	local layer = Layer(icon)
	if not layer then return false end
	local shown = Slots.Engine(env, function() return layer.button:IsShown() end)
	return shown and layer.container._enabled == true and layer.gate:GetAlpha() == 1 and icon:IsShown()
end

local function Finish(icon)
	local call = W.LastCall(Layer(icon).cooldown, "SetCooldownFromDurationObject")
	return call and call[1].finish
end

local moonfire, swarm, feral = Icon(essential, MOONFIRE), Icon(essential, SWARM), Icon(essential, FERAL_FIRE)
assert(Layer(moonfire) and Layer(swarm) and Layer(feral), "every spell icon Blizzard does not mark HideAura gets a debuff timer layer")
assert(Layer(moonfire).container._unit == "target", "the layer reads the target")
assert(Layer(moonfire).container._slots.uptime.filter == "HARMFUL|PLAYER", "and only the player's own debuffs")
local ids = Layer(moonfire).container._slots.uptime.candidates.includeSpellIDs
assert(ids[MOONFIRE] and ids[MOONFIRE_R2] and ids[MOONFIRE_R3], "the slot matches every rank Blizzard links to the spell")
assert(not Layer(Icon(essential, SWIFTMEND)) or not Showing(Icon(essential, SWIFTMEND)), "a spell with no debuff on the target shows no timer")
assert(not Layer(Icon(essential, RAKE)), "a spell Blizzard marks HideAura gets no layer")
assert(not Layer(Icon(essential, nil, 1711)), "an item category gets no layer")
assert(not Showing(moonfire), "no timer shows before the debuff lands")

local level = Layer(moonfire).cooldown:GetFrameLevel()
assert(level > moonfire.cooldown:GetFrameLevel() and level < moonfire.overlay:GetFrameLevel(), "the timer sits over the icon's own sweep and under its count and keybind")
assert(W.LastCall(Layer(moonfire).button, "EnableMouse")[1] == false, "the engine's aura button leaves the icon's tooltip to the icon")

env._now = env._time
Slots.Set(env, "target", { { id = MOONFIRE_R2, harmful = true, start = env._time, duration = 12 } })
assert(Showing(moonfire), "a lower rank of Moonfire on the target shows on the Moonfire icon")
assert(Finish(moonfire) == env._time + 12, "with the debuff's own time left")
assert(not Showing(swarm), "and on no other icon")

Slots.Set(env, "target", { { id = SWARM, harmful = true, mine = false, start = env._time, duration = 12 } })
assert(not Showing(swarm) and not Showing(moonfire), "another player's Insect Swarm shows nothing")

Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
assert(Showing(feral), "Faerie Fire's debuff shows while its spell is ready")
cdm.cooldown[FERAL_FIRE] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(feral.onCooldown and not Showing(feral), "the spell's own cooldown takes the icon while it cools")
cdm.cooldown[FERAL_FIRE] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(not feral.onCooldown and Showing(feral), "the debuff's time comes back when the cooldown ends")

-- A new target's debuffs arrive with the target change, not with a UNIT_AURA.
env._slotAuras.target = { { id = SWARM, harmful = true, start = env._time, duration = 12 } }
assert(not Showing(swarm), "the engine has not read the new target yet")
env.SetTarget(true)
assert(Showing(swarm) and not Showing(feral), "the target change rereads every timer")

-- While auras are secret the aura buttons refuse addon calls: a change waits and its stale timer hides.
cdm.secretAuras = true
env.SetCombat(true)
env.FireEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", MOONFIRE, 8929)
K.Options.Write("Cooldowns", "essential.timerSize", 16)
Slots.Set(env, "target", { { id = 8929, harmful = true, start = env._time, duration = 12 } })
assert(not Showing(moonfire), "an icon whose spell changed while auras are secret hides its stale timer")
assert(Showing(swarm) == false, "Insect Swarm left the target")
Slots.Set(env, "target", { { id = SWARM, harmful = true, start = env._time, duration = 12 } })
assert(Showing(swarm), "an unchanged icon keeps its timer while auras are secret")
cdm.secretAuras = false
env.SetCombat(false)
Slots.Set(env, "target", { { id = 8929, harmful = true, start = env._time, duration = 12 } })
assert(Showing(moonfire), "once auras are readable the icon follows its new spell")
assert(Layer(moonfire).container._slots.uptime.candidates.includeSpellIDs[8929], "through its slot's filter")

-- The switch and the module stop all of it.
K.Options.Write("Cooldowns", "essential.debuffTimers", false)
assert(not Showing(moonfire) and Layer(moonfire).container._enabled == false, "Debuff timers off stops the essential row's layers")
assert(TargetChangeListeners() == idle + 1, "the utility row still listens for the target")
K.Options.Write("Cooldowns", "utility.debuffTimers", false)
assert(TargetChangeListeners() == idle, "with both rows off nothing listens for the target")
K.Options.Write("Cooldowns", "essential.debuffTimers", true)
K.Options.Write("Cooldowns", "utility.debuffTimers", true)
assert(Showing(moonfire), "switching it back on shows the timer again")
K.Options.Write("Cooldowns", "utility.onlyCooling", true)
assert(Layer(Icon(ns.Mirror.Row("utility"), BASH)).container._enabled == false, "an Only while cooling row shows no debuff timers")
K.Modules.Disable("Cooldowns")
for _, c in ipairs(env._slotContainers) do
	assert(c._enabled == false, "disabling the module stops every layer")
end
assert(TargetChangeListeners() == idle, "and nothing listens for the target")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

print("ok: cooldown icons show the player's own debuff time on the target")
