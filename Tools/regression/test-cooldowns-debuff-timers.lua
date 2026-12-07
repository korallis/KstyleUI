-- test-cooldowns-debuff-timers.lua: a mirrored cooldown icon shows the time left on the player's own debuff from its spell on the target (any rank Blizzard links to it), drawn by the aura engine while the spell is not cooling; a proven cooldown or a recharge the player shows takes the icon, a global cooldown alone does not; it follows a target change once the containers have updated, showing nothing in between, whichever order the client updates them in, and rereads the target when an icon wants its container's spell again in one restriction, the icon's own countdown numbers yield to the debuff's while its own sweep shows the cooldown (the global cooldown alone draws none, and with no sweep of its own an unproven cooldown keeps them), and under Numbers only a cover in the debuff's slot hides them while the debuff shows, it never touches the engine's aura buttons while auras are secret, never shows another spell's debuff on a reused icon, skips items and spells Blizzard marks HideAura, leaves the icon's own textures drawn when it first shows, restyles only wanted timers, retires with its icon, its switch and the module (cleaning up after a secret stop once auras are readable), and a refused engine call or a container the client will not make stops only the timers, at once even while auras are secret (DC-20261207-4: a Balance druid's Moonfire, Insect Swarm, Rake and Rip icons showed no time; DC-20261207-10: the old target's time came back, and an unproven cooldown's numbers drew under the debuff's, under Numbers only too, where Lee approved the cover).
local C = dofile("Tools/regression/cooldowns_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")
local W = C.W

local E, U = C.CATEGORY.Essential, C.CATEGORY.Utility
local MOONFIRE, MOONFIRE_R2, MOONFIRE_R3 = 8921, 8924, 8925
local SWARM, FERAL_FIRE, SWIFTMEND, RAKE, BASH, CHARGED = 5570, 16857, 18562, 1822, 5211, 9001
local MOONFIRE_ENTRY = { spellID = MOONFIRE, category = E, linkedSpellIDs = { MOONFIRE, MOONFIRE_R2, MOONFIRE_R3 } }

-- StartDisabled makes a new AuraContainer start disabled, as Blizzard's does (Blizzard_AuraContainer.lua:24-26 at
-- 9dc84f0: IsEnabled is enabled == true, and nothing sets it on creation); the shared stub frame starts enabled.
local function StartDisabled(e)
	local create = e.CreateFrame
	e.CreateFrame = function(kind, ...)
		local frame = create(kind, ...)
		if kind == "AuraContainer" then frame._enabled = nil end
		return frame
	end
end

-- Rebuilding makes UpdateAllAuras only mark a container for a full rebuild that runs at its next update, as Blizzard's
-- does (Blizzard_ManagedAuraContainer.lua:63-65 at 9dc84f0 marks FullAuraRebuild, and 98-105 runs it on the next
-- visible OnUpdate); W.Tick runs that update. The shared stub rebuilds at once, which would hide when the old target's
-- timer clears.
local function Rebuilding(e)
	local create = e.CreateFrame
	e.CreateFrame = function(kind, ...)
		local frame = create(kind, ...)
		if kind == "AuraContainer" then
			local rebuild = frame.UpdateAllAuras
			frame.UpdateAllAuras = function(self)
				self:SetScript("OnUpdate", function(container)
					container:SetScript("OnUpdate", nil)
					rebuild(container)
				end)
			end
		end
		return frame
	end
end

local function New(cooldowns, install)
	return C.New({ cooldowns = cooldowns, setup = function(e)
		C.Game(e)
		Slots.Install(e)
		StartDisabled(e)
		Rebuilding(e)
		if install then install(e) end
	end })
end

-- Listening(K) records the events each owner registers through K.Events and returns a function that answers
-- whether the debuff timers' owner listens for an event (PLAYER_TARGET_CHANGED when none is named).
local function Listening(K)
	local owners = {}
	local events = K.Events
	local register, unregister, all = events.Register, events.Unregister, events.UnregisterAll
	events.Register = function(owner, event, ...)
		owners[owner] = owners[owner] or {}
		owners[owner][event] = true
		return register(owner, event, ...)
	end
	events.Unregister = function(owner, event, ...)
		if owners[owner] then owners[owner][event] = nil end
		return unregister(owner, event, ...)
	end
	events.UnregisterAll = function(owner, ...)
		owners[owner] = nil
		return all(owner, ...)
	end
	return function(event)
		local mine = owners["Cooldowns:uptime"]
		return mine ~= nil and mine[event or "PLAYER_TARGET_CHANGED"] == true
	end
end

-- Undrawn(frame) lists the shown textures under frame with an invalid rect, which the client does not draw
-- (AGENTS.md, Draw on first show; stubs/wow.lua models it).
local function Undrawn(frame, into)
	into = into or {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

-- Digits(cooldown) answers whether the client draws cooldown's countdown numbers: it is visible, holds a cooldown
-- longer than the minimum countdown duration (COOLDOWN_DEFAULT_COUNTDOWN_MINIMUM_DURATION_MS is 2000 in
-- CooldownFrameConstantsDocumentation.lua, and SetMinimumCountdownDuration applies it to the cooldown's total
-- duration, FrameAPICooldownDocumentation.lua, both at 9dc84f0), its numbers are not hidden and their text is not at
-- alpha 0. A duration object stub carries its length as total; an aura slot's cooldown holds { start, finish }.
local MINIMUM_COUNTDOWN = 2
local function Held(cooldown)
	for i = #cooldown._calls, 1, -1 do
		local call = cooldown._calls[i]
		if call.method == "Clear" then return nil end
		if call.method == "SetCooldownFromDurationObject" then return call.args[1] end
	end
end

local function Digits(cooldown)
	local held = Held(cooldown)
	local total = held and (held.total or held.finish and held.finish - held.start)
	local hidden = W.LastCall(cooldown, "SetHideCountdownNumbers")
	return total ~= nil and total > MINIMUM_COUNTDOWN and not (hidden and hidden[1]) and cooldown:IsVisible()
		and cooldown:GetCountdownFontString():GetEffectiveAlpha() > 0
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
			local button = slot and slot.frame
			local covers = {}
			for _, child in ipairs(button and button._kids or {}) do
				if child._type == "Cooldown" and child ~= button._cooldown then covers[#covers + 1] = child end
			end
			return { container = c, gate = gate, button = button, cooldown = button and button._cooldown, covers = covers }
		end
	end
end

local function Showing(env, icon)
	local layer = Layer(env, icon)
	if not (layer and layer.button) then return false end
	local shown = Slots.Engine(env, function() return layer.button:IsShown() end)
	return shown and layer.container._enabled == true and layer.gate:GetAlpha() == 1 and icon:IsShown()
end

-- Covered(env, icon) answers whether the debuff timer's cover hides the icon's own countdown numbers: a Cooldown inside
-- the engine's aura slot, so it draws only while the slot shows the debuff, holding a full, opaque swipe over the
-- icon's countdown text, above the icon's own cooldown and under the debuff's numbers. A frame, not a texture: a
-- texture placed in a slot while it is hidden stays undrawn when the engine shows it (stubs/wow.lua). The engine
-- holds a paused cooldown's swipe where it stopped (Pause, FrameAPICooldownDocumentation.lua at 9dc84f0).
local function Paused(cover)
	for i = #cover._calls, 1, -1 do
		local method = cover._calls[i].method
		if method == "Pause" then return true end
		if method == "SetCooldown" or method == "Clear" or method == "Resume" or method == "SetPaused" then return false end
	end
	return false
end

local function Over(cover, text)
	local _, top = cover:GetPoint(1)
	local _, bottom = cover:GetPoint(2)
	return top == text and bottom == text
end

local function Covered(env, icon)
	local layer = Layer(env, icon)
	if not layer then return false end
	for _, cover in ipairs(layer.covers) do
		local swipe, colour = W.LastCall(cover, "SetDrawSwipe"), W.LastCall(cover, "SetSwipeColor")
		if Over(cover, icon.countdown) and cover:IsVisible() and cover:GetEffectiveAlpha() > 0 and Slots.Engine(env, function() return layer.button:IsVisible() end)
			and not (swipe and swipe[1] == false) and colour and colour[4] == 1 and Paused(cover)
			and cover:GetFrameLevel() > icon.cooldown:GetFrameLevel() and cover:GetFrameLevel() < layer.cooldown:GetFrameLevel() then
			return true
		end
	end
	return false
end

-- Refusing(spell, method, times) makes the container whose slot holds spell refuse method (only disables, for
-- SetEnabled) the first times it is called, as a client that rejects a call would.
local function Refusing(spell, method, times)
	return function(e)
		local create = e.CreateFrame
		e.CreateFrame = function(kind, ...)
			local frame = create(kind, ...)
			if kind ~= "AuraContainer" then return frame end
			local add = frame.AddAuraSlot
			frame.AddAuraSlot = function(self, key, filter, options)
				if options.candidateFilters.includeSpellIDs[spell] then
					if method == "AddAuraSlot" then error("AddAuraSlot refused") end
					local real, left = self[method], times
					self[method] = function(container, ...)
						if left > 0 and (method ~= "SetEnabled" or select(1, ...) == false) then
							left = left - 1
							error(method .. " refused")
						end
						return real(container, ...)
					end
				end
				return add(self, key, filter, options)
			end
			return frame
		end
	end
end

local function Logged(env, text)
	for _, line in ipairs(env.KstyleUIDB.devlog) do
		if line.module == "Cooldowns" and tostring(line.message):find(text, 1, true) then return true end
	end
	return false
end

-- Frames() runs the client's next two updates. The engine rebuilds a container at its next update after
-- UpdateAllAuras (RunWhenVisibleOnce, SimpleFrameScriptObjectConstantsDocumentation.lua at 9dc84f0), so a reread timer
-- stays hidden until its own gate has seen two updates, whichever runs first in an update.
local env
local function Frames()
	W.Tick(env)
	W.Tick(env)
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
local K, ns
env, K, ns = New(cooldowns)
local cdm = env._cdm
local Listens = Listening(K)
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
assert(#Undrawn(moonfire) == 0, "the timer's first show leaves the icon's own textures drawn (the engine draws the sweep and seconds, which the stubs do not model)")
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
local cooldownInfo = env.C_Spell.GetSpellCooldown
env.C_Spell.GetSpellCooldown = function() return nil end
feral.cooldown:Hide()
feral.cooldown:Show()
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(feral.cooling and Shows(feral), "nor does a sweep that may be the global cooldown alone, while the cooldown's flags cannot be read")
env.C_Spell.GetSpellCooldown = cooldownInfo
cdm.cooldown[FERAL_FIRE] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")

-- Both countdowns sit on the icon's countdown anchor, so with Global cooldown and Timers on the icon's own numbers
-- must not draw under the debuff's. The global cooldown alone is too short to draw any, under Numbers only too, where
-- nothing else hides them. A cooldown the icon cannot prove yields its numbers to the debuff's while its own sweep shows
-- it; with no sweep of its own (Numbers only) its numbers are its only sign and stay. A proven cooldown takes the icon.
local function Lasting(seconds) return { kind = "cooldown", spell = FERAL_FIRE, total = seconds } end
local function Unproven(seconds)
	env.C_Spell.GetSpellCooldown = function() return nil end
	cdm.durations[FERAL_FIRE] = Lasting(seconds)
	feral.cooldown:Hide()
	feral.cooldown:Show()
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end
local function Ready()
	env.C_Spell.GetSpellCooldown = cooldownInfo
	cdm.durations[FERAL_FIRE], cdm.cooldown[FERAL_FIRE] = nil, nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end
local function GlobalCooldown()
	cdm.durations[FERAL_FIRE], cdm.cooldown[FERAL_FIRE] = Lasting(1.5), { active = true, gcd = true }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end
local feralTimer = Layer(env, feral).cooldown
GlobalCooldown()
assert(Shows(feral) and Digits(feralTimer) and not Digits(feral.cooldown), "a global cooldown alone draws only the debuff's numbers")
cdm.durations[FERAL_FIRE], cdm.cooldown[FERAL_FIRE] = Lasting(8), { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(not Shows(feral) and Digits(feral.cooldown), "a proven cooldown takes the icon with its own numbers")
Ready()
Unproven(8)
assert(feral.cooling and Shows(feral) and Digits(feralTimer), "a cooldown that cannot be proven while its flags cannot be read leaves the debuff's time up")
assert(not Digits(feral.cooldown), "and its own numbers do not draw under the debuff's while its sweep shows it")
assert(not Covered(env, feral), "and no cover is drawn over them")
K.Options.Write("Cooldowns", "essential.numbersOnly", true)
assert(Shows(feral) and Digits(feralTimer) and Digits(feral.cooldown), "under Numbers only, with the debuff still up, that cooldown keeps its numbers")
assert(Covered(env, feral), "and the debuff's slot covers them, so the debuff's numbers never draw over the icon's own")
assert(#Undrawn(feral) == 0, "the cover leaves no texture undrawn")
Slots.Set(env, "target", {})
assert(not Shows(feral) and Digits(feral.cooldown), "under Numbers only, with no debuff on the target, that cooldown keeps its numbers, its only sign")
assert(not Covered(env, feral), "and the cover goes with the debuff's slot")
Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
assert(Shows(feral) and Covered(env, feral), "the cover comes back with the debuff")
K.Options.Write("Cooldowns", "essential.numbersOnly", false)
assert(Shows(feral) and not Covered(env, feral) and not Digits(feral.cooldown), "with the sweep back the icon's own numbers yield again and the cover goes")
K.Options.Write("Cooldowns", "essential.numbersOnly", true)
Slots.Set(env, "target", {})
Ready()
Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
GlobalCooldown()
assert(Shows(feral) and Digits(feralTimer) and not Digits(feral.cooldown), "under Numbers only the global cooldown alone still draws no numbers under the debuff's")
Ready()
K.Options.Write("Cooldowns", "essential.numbersOnly", false)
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
local chargeDuration = env.C_Spell.GetSpellChargeDuration
env.C_Spell.GetSpellChargeDuration = function() return nil end
cdm.charges[CHARGED] = { current = 1, max = 2 }
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(charged.recharging and Shows(charged), "a recharge with no duration to draw leaves the debuff's time up")
env.C_Spell.GetSpellChargeDuration = chargeDuration
local setCharge = charged.SetChargeCooldownFromDuration
charged.SetChargeCooldownFromDuration = function() return false end
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(charged.recharging and Shows(charged), "so does a recharge the icon cannot draw")
charged.SetChargeCooldownFromDuration = setCharge
env.FireEvent("SPELL_UPDATE_CHARGES")
assert(not Shows(charged), "and takes the icon once its duration draws")
cdm.charges[CHARGED] = { current = 2, max = 2 }
env.FireEvent("SPELL_UPDATE_CHARGES")
K.Options.Write("Cooldowns", "rules.chargeTimer", "")

-- A new target's debuffs arrive with the target change, not with a UNIT_AURA, and the engine reads them at the
-- containers' next update.
Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
assert(Shows(feral), "the old target's Faerie Fire shows")
env._slotAuras.target = { { id = SWARM, harmful = true, start = env._time, duration = 12 } }
assert(not Shows(swarm), "the engine has not read the new target yet")
env.SetTarget(true)
assert(not Shows(feral) and not Shows(swarm), "the target change shows no timer until the engine has read the new target, never the old target's")
Frames()
assert(Shows(swarm) and not Shows(feral), "the target change rereads every timer, and the new target's shows once the engine has")

-- The client picks the order of the updates within one, and a reread made inside an update can reach its gate's next
-- update before the engine rebuilds the container, so the gate stays shut through one update of its own.
local function GatesOnly()
	for _, frame in ipairs(env._frames) do
		local update = frame._type ~= "AuraContainer" and frame:GetScript("OnUpdate")
		if update then update(frame, 0.016) end
	end
end
Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
Frames()
env._slotAuras.target = { { id = SWARM, harmful = true, start = env._time, duration = 12 } }
env.SetTarget(true)
GatesOnly()
assert(not Shows(feral), "a gate that updates before the engine has read the new target keeps the old target's time hidden")
Frames()
assert(Shows(swarm) and not Shows(feral), "and the new target's shows after the engine's update")

-- Nor does a change to the icon during the wait open its gate early.
Slots.Set(env, "target", { { id = FERAL_FIRE, harmful = true, start = env._time, duration = 40 } })
Frames()
cdm.cooldown[FERAL_FIRE] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(not Shows(feral), "Faerie Fire's cooldown takes the icon")
env._slotAuras.target = {}
env.SetTarget(true)
cdm.cooldown[FERAL_FIRE] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(not Shows(feral), "a cooldown that ends before the engine has read the new target does not bring back the old target's time")
Frames()
assert(not Shows(feral), "nor after the engine's update, when the new target has none")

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
local styled = #W.Calls(Layer(env, moonfire).cooldown, "SetHideCountdownNumbers")
K.Options.Write("Cooldowns", "essential.debuffTimers", false)
assert(not Shows(moonfire) and Layer(env, moonfire).container._enabled == false, "Debuff timers off stops the essential row's layers")
assert(moonfire.countdown:GetAlpha() == 1, "and gives each icon its own countdown numbers back")
assert(#W.Calls(Layer(env, moonfire).cooldown, "SetHideCountdownNumbers") == styled, "without restyling them on the way out")
assert(Listens(), "the utility row still listens for the target")
K.Options.Write("Cooldowns", "utility.debuffTimers", false)
assert(not Listens(), "with both rows off nothing listens for the target")
cdm.secretAuras = true
env.SetCombat(true)
K.Options.Write("Cooldowns", "essential.timer", false)
assert(not Listens("ADDON_RESTRICTION_STATE_CHANGED") and not Listens("PLAYER_REGEN_ENABLED"), "a restyle while both rows are off queues no work for their retired timers")
cdm.secretAuras = false
env.SetCombat(false)
K.Options.Write("Cooldowns", "essential.debuffTimers", true)
K.Options.Write("Cooldowns", "utility.debuffTimers", true)
assert(Shows(moonfire), "switching it back on shows the timer again")
assert(#Undrawn(moonfire) == 0, "with the icon's own textures drawn")
assert(W.LastCall(Layer(env, moonfire).cooldown, "SetHideCountdownNumbers")[1] == true, "styled as the row is now")
K.Options.Write("Cooldowns", "essential.timer", true)
assert(W.LastCall(Layer(env, moonfire).cooldown, "SetHideCountdownNumbers")[1] == false, "and restyled with the row")
K.Options.Write("Cooldowns", "utility.onlyCooling", true)
assert(Layer(env, Icon(ns.Mirror.Row("utility"), BASH)).container._enabled == false, "an Only while cooling row shows no debuff timers")

-- Switching both rows off while auras are secret hides every timer and drops the target listener at once; the
-- containers are disabled once auras are readable, and a restyle the timers waited for is dropped with them.
K.Options.Write("Cooldowns", "utility.onlyCooling", false)
cdm.secretAuras = true
env.SetCombat(true)
K.Options.Write("Cooldowns", "essential.timerSize", 15)
local restyles = #W.Calls(Layer(env, moonfire).cooldown, "SetHideCountdownNumbers")
K.Options.Write("Cooldowns", "essential.debuffTimers", false)
K.Options.Write("Cooldowns", "utility.debuffTimers", false)
assert(not Shows(moonfire) and Layer(env, moonfire).gate:GetAlpha() == 0, "switching off while auras are secret hides the timer at once")
assert(Layer(env, moonfire).container._enabled == true, "and leaves the container to auras being readable")
assert(not Listens(), "but nothing listens for the target")
cdm.secretAuras = false
env.SetCombat(false)
assert(Layer(env, moonfire).container._enabled == false, "the container is disabled once auras are readable")
assert(#W.Calls(Layer(env, moonfire).cooldown, "SetHideCountdownNumbers") == restyles, "without the restyle it waited for")
K.Options.Write("Cooldowns", "essential.debuffTimers", true)
K.Options.Write("Cooldowns", "utility.debuffTimers", true)
assert(Shows(moonfire), "and switching back on shows the timer again")

-- Nothing follows the target for a container whose icon wants another spell or none, so when the icon wants the
-- container's spell again in the same restriction, it rereads the target: at the containers' next update the icon
-- shows the current target's debuff, or none, and never the old target's.
local function Finish(icon) return W.LastCall(Layer(env, icon).cooldown, "SetCooldownFromDurationObject")[1].finish end
-- Update() is the client's next updates, which the engine runs past the access restriction.
local function Update() Slots.Engine(env, Frames) end
local function Retarget(auras)
	cdm.secretAuras = true
	env.SetCombat(true)
	K.Options.Write("Cooldowns", "essential.debuffTimers", false)
	K.Options.Write("Cooldowns", "utility.debuffTimers", false)
	env._slotAuras.target = auras
	env.SetTarget(true)
	K.Options.Write("Cooldowns", "essential.debuffTimers", true)
	Update()
end
Slots.Set(env, "target", { { id = MOONFIRE, harmful = true, start = env._time, duration = 12 } })
Update()
assert(Shows(moonfire) and Finish(moonfire) == env._time + 12, "Moonfire shows the old target's time")
Retarget({ { id = MOONFIRE, harmful = true, start = env._time, duration = 20 } })
assert(Shows(moonfire) and Finish(moonfire) == env._time + 20, "a row switched off and on again around a target change in one restriction shows the new target's Moonfire")
Retarget({})
assert(not Shows(moonfire), "and nothing when the new target has none of your Moonfire")
cdm.secretAuras = false
env.SetCombat(false)
assert(not Shows(moonfire), "nor once auras are readable")
K.Options.Write("Cooldowns", "utility.debuffTimers", true)
Slots.Set(env, "target", { { id = MOONFIRE, harmful = true, start = env._time, duration = 12 } })
Update()
assert(Shows(moonfire), "Moonfire shows on the old target again")
cdm.secretAuras = true
env.SetCombat(true)
env.FireEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", MOONFIRE, 8929)
env._slotAuras.target = {}
env.SetTarget(true)
env.FireEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED", MOONFIRE, nil)
Update()
assert(not Shows(moonfire), "an icon whose spell changes and changes back around a target change in one restriction rereads the target")
cdm.secretAuras = false
env.SetCombat(false)
Slots.Set(env, "target", { { id = MOONFIRE, harmful = true, start = env._time, duration = 12 } })
assert(Shows(moonfire), "and shows the new target's Moonfire when it lands")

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
assert(not Listens(), "and nothing listens for the target")
K.Modules.Enable("Cooldowns")
env.RunTimers()
assert(Shows(moonfire), "starting again brings the timers back")
K.Modules.Disable("Cooldowns")
for _, c in ipairs(env._slotContainers) do
	assert(c._enabled == false, "disabling the module stops every layer")
end
assert(not Listens(), "and nothing listens for the target")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

-- A refused engine call stops the debuff timers, retries a refused disable and leaves the cooldown row running.
local TWO = { [11] = MOONFIRE_ENTRY, [12] = { spellID = SWARM, category = E } }
local BOTH = { { id = SWARM, harmful = true, duration = 12 }, { id = MOONFIRE, harmful = true, duration = 12 } }

-- RefusingSecondContainer makes the client refuse the second AuraContainer, as a client without the engine's
-- template would refuse every one after the first icon's had been made.
local function RefusingSecondContainer(e)
	local create, made = e.CreateFrame, 0
	e.CreateFrame = function(kind, ...)
		if kind == "AuraContainer" then
			made = made + 1
			if made == 2 then error("AuraContainer refused") end
		end
		return create(kind, ...)
	end
end

local function Refused(name, install)
	local e, k, n = New(TWO, install)
	local listens = Listening(k)
	C.Enable(e, k)
	e.RunTimers()
	local row = n.Mirror.Row("essential")
	for _, aura in ipairs(BOTH) do aura.start = e._time end
	return { env = e, K = k, row = row, Listens = listens, name = name, Slots = function() Slots.Set(e, "target", BOTH) end }
end

local function Stopped(case, why)
	local e, row = case.env, case.row
	assert(row.count == 2 and row.icons[1].entry and row.icons[2].entry, case.name .. ": the cooldown row still shows every spell")
	case.Slots()
	assert(not Showing(e, row.icons[1]) and not Showing(e, row.icons[2]), case.name .. ": no debuff timer shows")
	for _, icon in ipairs(row.icons) do
		local layer = Layer(e, icon)
		assert(not (layer and layer.container._enabled == true), case.name .. ": no layer is enabled")
	end
	for _, icon in ipairs(row.icons) do
		assert(icon.countdown:GetAlpha() == 1, case.name .. ": every icon draws its own countdown numbers again")
	end
	assert(Logged(e, why or "debuff timers stopped after an error"), case.name .. ": the devlog says why")
	assert(not case.Listens(), case.name .. ": nothing is left listening for the target")
	assert(#e._errors == 0 and case.K.ErrorCount() == 0, case.name .. ": " .. tostring(e._errors[1]))
end

Stopped(Refused("a refused slot", Refusing(MOONFIRE, "AddAuraSlot", 1)))

local missing = Refused("a refused second container", RefusingSecondContainer)
assert(Layer(missing.env, missing.row.icons[1]) and not Layer(missing.env, missing.row.icons[2]), "a refused second container: only the first icon's container was made")
Stopped(missing, "the AuraContainer engine")
missing.K.Modules.Disable("Cooldowns")
missing.K.Modules.Enable("Cooldowns")
missing.env.RunTimers()
Stopped(missing, "the AuraContainer engine")

local disable = Refused("a refused disable", Refusing(SWARM, "SetEnabled", 2))
disable.Slots()
assert(Showing(disable.env, disable.row.icons[2]), "a refused disable: Insect Swarm's timer shows first")
disable.K.Options.Write("Cooldowns", "essential.debuffTimers", false)
assert(Layer(disable.env, disable.row.icons[2]).container._enabled == true, "a container that refuses its disable twice stays enabled for now")
disable.env.FireEvent("PLAYER_REGEN_ENABLED")
for _, c in ipairs(disable.env._slotContainers) do
	assert(c._enabled == false, "and is disabled on the next try")
end
Stopped(disable)

local refresh = Refused("a refused target reread", Refusing(MOONFIRE, "UpdateAllAuras", 1))
refresh.Slots()
assert(Showing(refresh.env, refresh.row.icons[1]), "a refused target reread: Moonfire's timer shows first")
refresh.env.SetTarget(true)
for _, c in ipairs(refresh.env._slotContainers) do
	assert(c._enabled == false, "a refused target reread disables every layer")
end
Stopped(refresh)

-- The target reread runs while auras are secret too; when it is refused then, the timers hide and the target
-- listener drops at once, and the layers are disabled once auras are readable.
local secret = Refused("a target reread refused while auras are secret", Refusing(MOONFIRE, "UpdateAllAuras", 1))
secret.Slots()
assert(Showing(secret.env, secret.row.icons[1]), "a target reread refused while auras are secret: Moonfire's timer shows first")
secret.env._cdm.secretAuras = true
secret.env.SetCombat(true)
secret.env.SetTarget(true)
assert(not Showing(secret.env, secret.row.icons[1]) and not Showing(secret.env, secret.row.icons[2]), "a target reread refused while auras are secret hides every timer at once")
assert(not secret.Listens(), "and drops the target listener at once")
secret.env._cdm.secretAuras = false
secret.env.SetCombat(false)
Stopped(secret)

print("ok: cooldown icons show the player's own debuff time on the target")
