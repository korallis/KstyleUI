-- test-actionbars-crest-face.lua: the Crest page's Crest shows. You (the default) keeps the crest's art, glow, class colour, particles and level badge the player's, reads no target and adds no listener; Your target shows a player target's race and class crest, glow, class colour, particles and level ("??" for an unknown level) and follows their level, and falls back to the player's for no target, an NPC or a secret identity, also once a restriction announced as Activating is enforced, until it lifts; it changes in combat with nothing blocked; it leaves the player's state alone (Stealth's dimmed emblem, a stance mantle's tint, the player's colour for a class-coloured form); your level-up still names you while the badge keeps theirs; button procs and the slab's sweeps stay the player's colour, also after a target that showed a free crest drops; a restriction repaint queued before switching back to You does nothing; a hidden crest, or one shown inside a hidden parent (its element, the whole interface) or faded over its totems, reads nothing about the target, and one under a hidden parent drops the target's listeners and does no crest work for its events, then shows the target when it shows, or your own face if switched back to You meanwhile; a free crest at alpha 0 under the mouseover rule keeps following, so a hover reveals the target's face; under You a level-up asks no Crest setting, and picking Your target with the crest hidden resolves nothing; the env runs each frame's OnHide once per hide; back to You the player's face and listeners return.
local AB = dofile("Tools/regression/actionbars_env.lua")

local OWNER = "ActionBars.Slab"
local TARGET_SIDE = { "UNIT_LEVEL", "ADDON_RESTRICTION_STATE_CHANGED" }
local CREST = "actionbars.crest"
local RESTRICTION = { Inactive = 0, Activating = 1, Active = 2 }
local ENCOUNTER, STEALTH, DIM = 1, 30, 0.55
-- Each class its own colour, so a check that the crest took one class's colour fails on any other's.
local CLASS_COLORS = {
	SHAMAN = { r = 0, g = 0.44, b = 0.87 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 }, ROGUE = { r = 1, g = 0.96, b = 0.41 },
	DRUID = { r = 1, g = 0.49, b = 0.04 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
}

local function Player()
	return { race = "Dwarf", class = "SHAMAN", sex = 2, level = 60 }
end

local function Mage(level)
	return { race = "Human", class = "MAGE", sex = 3, level = level or 23 }
end

-- Totemic(env): the shaman has a totem to drop, so the totems sit on the crest in secure frames.
local function Totemic(e)
	e.C_ActionBar.GetMultiCastBarIndex = function() return 12 end
	e.GetMultiCastTotemSpells = function(slot) return slot == 1 and 3599 or nil end
	e.GetTotemInfo = function() return false, "", 0, 0, 0 end
	e.GetTotemDuration = function() return { start = 0, finish = 0 } end
	e.CreateFrame("Frame", "MultiCastActionBarFrame", e.UIParent)
end

-- New(player, setup) -> the player (a dwarf shaman at level 60 by default) under Medallions, in the form env._form
-- names, with CLASS_COLORS, setup(env) run before the addon loads, each unit's answers in env._units and OWNER's live
-- registrations in env._live, as K.Events holds them.
local function New(player, setup)
	player = player or Player()
	local env, K, ns = AB.New({ class = player.class, setup = function(e)
		e.RAID_CLASS_COLORS = CLASS_COLORS
		e.GetShapeshiftFormID = function() return e._form or 0 end
		if setup then setup(e) end
	end })
	env._units = { player = player }
	env.Enum = env.Enum or {}
	env.Enum.AddOnRestrictionState = RESTRICTION
	AB.Units(env, env._units)
	env.C_Secrets = env.C_Secrets or {}
	env.C_Secrets.ShouldUnitIdentityBeSecret = function(unit) return env._hidden == unit end
	env._live = {}
	local events = K.Events
	for _, name in ipairs({ "Register", "RegisterUnit" }) do
		local register = events[name]
		events[name] = function(owner, event, ...)
			if owner == OWNER then env._live[event] = true end
			return register(owner, event, ...)
		end
	end
	local unregister, clear = events.Unregister, events.UnregisterAll
	events.Unregister = function(owner, event)
		if owner == OWNER then env._live[event] = nil end
		return unregister(owner, event)
	end
	events.UnregisterAll = function(owner)
		if owner == OWNER then env._live = {} end
		return clear(owner)
	end
	AB.Enable(env, K)
	env.FireEvent("PLAYER_ENTERING_WORLD")
	env.RunTimers()
	env.SetCallLog(false)
	return env, K, ns
end

-- Count(K) -> calls, counting from now on each KstyleUI.Medallions.Crest call and each Identity call for the target
-- (the player's own crest reads the player's identity).
local function Count(K)
	local calls = { crest = 0, identity = 0 }
	local medallions = K.Medallions
	local crest, identity = medallions.Crest, medallions.Identity
	medallions.Crest = function(...)
		calls.crest = calls.crest + 1
		return crest(...)
	end
	medallions.Identity = function(unit, ...)
		if unit == "target" then calls.identity = calls.identity + 1 end
		return identity(unit, ...)
	end
	return calls
end

local function Hold(env, unit)
	env._units.target = unit
	env.SetTarget(unit ~= nil)
	env.RunTimers()
end

local function Near(r, g, b, wr, wg, wb)
	return math.abs(r - wr) < 1e-6 and math.abs(g - wg) < 1e-6 and math.abs(b - wb) < 1e-6
end

-- Restrict(env, on) moves the target's identity restriction in the client's order (RestrictedActionsDocumentation.lua at
-- the pinned commit): turning on, ADDON_RESTRICTION_STATE_CHANGED fires with Activating while identity still reads
-- plain, and the restriction is enforced once dispatch ends; turning off, identity is plain again before the event
-- fires with Inactive. Then the next frame runs.
local function Restrict(env, on)
	if on then
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", ENCOUNTER, RESTRICTION.Activating)
		env._hidden = "target"
	else
		env._hidden = nil
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", ENCOUNTER, RESTRICTION.Inactive)
	end
	env.RunTimers()
end

local function Form(env, form)
	env._form = form
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
end

-- Sweeps(env, K, ns, what) asserts the slab's sweeps, which sit on the bar outside the crest, wear the player's colour.
local function Sweeps(env, K, ns, what)
	local class = env._units.player.class
	local r, g, b = K.Theme.ClassColor(class)
	for _, sweep in ipairs(ns.Slab.frame.sweeps) do
		assert(Near(r, g, b, sweep:GetVertexColor()), what .. ": the slab's sweeps keep the " .. class .. "'s colour")
	end
end

-- Face(K, ns, race, class, level, what, owned) asserts the hub wears that race and class's crest and glow, the class
-- colour on every tinted region but those named in owned (a stance mantle's), the class's particles and the level on the
-- badge.
local function Face(K, ns, race, class, level, what, owned)
	owned = owned or {}
	local hub = ns.Slab.hub
	local art = K.MedallionAssets.crests[race][class]
	assert(hub.crestPath == art.crest and hub.crest:GetTexture() == art.crest, what .. ": the crest is the " .. race .. " " .. class .. "'s")
	assert(hub.bloom:GetTexture() == art.glow, what .. ": the bloom is the " .. race .. " " .. class .. "'s glow")
	local r, g, b = K.Theme.ClassColor(class)
	for name, region in pairs({ glow = hub.glow, glyphs = hub.glyphs, runes = hub.runes, shock = hub.shock, wave = hub.wave, flash = hub.flash }) do
		assert(owned[name] or Near(r, g, b, region:GetVertexColor()), what .. ": the " .. name .. " takes the " .. class .. " colour")
	end
	local particle = K.Tokens.Texture("medParticle" .. class:sub(1, 1) .. class:sub(2):lower())
	for _, p in ipairs(hub.particles) do
		assert(p:GetTexture() == particle, what .. ": the particles are the " .. class .. "'s")
	end
	assert(hub.level:GetText() == level, what .. ": the badge reads " .. level .. ", not " .. tostring(hub.level:GetText()))
end

local function Own(K, ns, what, level)
	Face(K, ns, "Dwarf", "SHAMAN", level or "60", what)
end

local function Listens(env, what)
	for _, event in ipairs(TARGET_SIDE) do
		assert(env._live[event], what .. ": the crest listens for " .. event)
	end
	local heard
	for _, frame in ipairs(env._frames) do
		local on, unit = frame:IsEventRegistered("UNIT_LEVEL")
		if on then heard = unit end
	end
	assert(heard == "target", what .. ": UNIT_LEVEL is heard for the target only")
end

local function Deaf(env, what)
	for _, event in ipairs(TARGET_SIDE) do
		assert(not env._live[event], what .. ": the crest does not listen for " .. event)
	end
	for _, frame in ipairs(env._frames) do
		assert(not frame:IsEventRegistered("UNIT_LEVEL"), what .. ": no frame hears UNIT_LEVEL")
	end
end

-- Quiet(env, calls, what) fires a new target, the target's level and a restriction on and off, and asserts the crest
-- did no work for them: no crest resolved and no identity read.
local function Quiet(env, calls, what)
	Hold(env, Mage(30))
	env.FireEvent("UNIT_LEVEL", "target")
	Restrict(env, true)
	Restrict(env, false)
	assert(calls.crest == 0 and calls.identity == 0, what .. ": the crest does no work for the target (" .. calls.crest .. " crests resolved, " .. calls.identity .. " identity reads)")
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
	assert(#env._blocked == 0, what .. ": blocked " .. table.concat(env._blocked, ", "))
end

-- You, the default: a player target of another race and class changes nothing, and the crest reads nothing about them.
do
	local env, K, ns = New()
	assert(K.Store.Module("Crest").face == "you", "Crest shows starts at You")
	Own(K, ns, "with no target")
	Deaf(env, "You")
	assert(env._live.PLAYER_TARGET_CHANGED, "You: the crest still wakes on a target change, as before")
	local calls = Count(K)
	Hold(env, Mage())
	Own(K, ns, "You, targeting a human mage")
	assert(calls.crest == 0 and calls.identity == 0, "You: a target change reads no crest and no identity (" .. calls.crest .. ", " .. calls.identity .. ")")
	env.FireEvent("UNIT_LEVEL", "target")
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(calls.crest == 0 and calls.identity == 0, "You: the target's level and a restriction change do no crest work")
	local reads, module = 0, K.Store.Module
	K.Store.Module = function(name, ...)
		if name == "Crest" then reads = reads + 1 end
		return module(name, ...)
	end
	env._units.player.level = 61
	env.FireEvent("PLAYER_LEVEL_UP", 61)
	K.Store.Module = module
	assert(reads == 0 and ns.Slab.hub.level:GetText() == "61", "You: a level-up writes your level and asks no Crest setting (" .. reads .. " reads)")
	Own(K, ns, "You, after your level-up", "61")
	Deaf(env, "You, with a target")
	Clean(env, K, "You")
end

-- Your target: a player target's face, friendly or hostile, alive or dead; an NPC's, none at all, or their level.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	Own(K, ns, "Your target with no target")
	Listens(env, "Your target")
	Hold(env, Mage())
	Face(K, ns, "Human", "MAGE", "23", "a friendly human mage at 23")
	Sweeps(env, K, ns, "a friendly human mage at 23")
	local canAttack, isDead = env.UnitCanAttack, env.UnitIsDead
	env.UnitCanAttack = function() return true end
	env.UnitIsDead = function(unit) return unit == "target" end
	Hold(env, { race = "Orc", class = "WARRIOR", sex = 2, level = 58 })
	Face(K, ns, "Orc", "WARRIOR", "58", "a dead hostile orc warrior at 58")
	env.UnitCanAttack, env.UnitIsDead = canAttack, isDead
	Hold(env, { class = "WARRIOR", level = 38, player = false })
	Own(K, ns, "an NPC of the warrior class at 38")
	Hold(env, { race = "Human", class = "PALADIN", sex = 2, level = 40, player = false })
	Own(K, ns, "an NPC whose race and class have a crest, not a player")
	Hold(env, Mage(-1))
	Face(K, ns, "Human", "MAGE", "??", "a player of unknown level")
	env._units.target.level = 24
	env.FireEvent("UNIT_LEVEL", "target")
	assert(ns.Slab.hub.level:GetText() == "24", "the target levelling up moves the badge with them")
	env._units.target.level = env.Secret(25)
	env.FireEvent("UNIT_LEVEL", "target")
	assert(ns.Slab.hub.level:GetText() == "", "a secret level leaves the badge blank")
	Hold(env, nil)
	Own(K, ns, "the target cleared")
	Clean(env, K, "Your target")
end

-- A secret identity shows yours, and the face returns when the restriction lifts with the same target held.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	env._hidden = "target"
	Hold(env, Mage())
	Own(K, ns, "the target's identity secret")
	Restrict(env, false)
	Face(K, ns, "Human", "MAGE", "23", "the restriction lifted")
	Restrict(env, true)
	Own(K, ns, "the restriction enforced after its Activating event")
	Hold(env, Mage(30))
	Own(K, ns, "a new target under the restriction")
	Restrict(env, false)
	Face(K, ns, "Human", "MAGE", "30", "the restriction lifted again")
	env._units.target = { race = "Human", class = "MAGE", sex = 3, level = 23, player = env.Secret(true) }
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Own(K, ns, "a secret answer to whether the target is a player")
	env._units.target = { race = "Human", class = env.Secret("MAGE"), sex = 3, level = 23 }
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Own(K, ns, "a secret class")
	Clean(env, K, "secret identity")
end

-- Your target follows only what the target drives: Stealth's dimmed emblem and violet glyphs stay, and a form whose
-- mantle wears the class colour wears the player's, while the crest, glow and colour follow a player target.
do
	local env, K, ns = New({ race = "Human", class = "ROGUE", sex = 2, level = 60 })
	K.Options.Write("Crest", "face", "target")
	local hub, rogue, mage = ns.Slab.hub, { K.Theme.ClassColor("ROGUE") }, { K.Theme.ClassColor("MAGE") }
	local violet = { K.Tokens.Color("schoolShadow") }
	local function Stealthed(what)
		assert(math.abs(hub.crest:GetAlpha() - DIM) < 1e-6, what .. ": the emblem stays dimmed, not " .. hub.crest:GetAlpha())
		assert(Near(violet[1], violet[2], violet[3], hub.runes:GetVertexColor()), what .. ": the glyphs stay violet")
	end
	Form(env, STEALTH)
	Stealthed("Stealth")
	Hold(env, Mage())
	Face(K, ns, "Human", "MAGE", "23", "a mage targeted in Stealth", { runes = true })
	Stealthed("a mage targeted in Stealth")
	Hold(env, nil)
	Stealthed("the target dropped in Stealth")
	Hold(env, Mage())
	Form(env, 0)
	assert(hub.crest:GetAlpha() == 1, "out of Stealth the emblem is full again")
	assert(Near(mage[1], mage[2], mage[3], hub.runes:GetVertexColor()), "out of Stealth the glyphs take the target's colour")
	Hold(env, nil)
	assert(Near(rogue[1], rogue[2], rogue[3], hub.runes:GetVertexColor()), "with no target the glyphs take the rogue's colour")
	Clean(env, K, "Stealth")

	local denv, DK, dns = New({ race = "NightElf", class = "DRUID", sex = 2, level = 60 })
	DK.Options.Write("Crest", "face", "target")
	local druid, runes = { DK.Theme.ClassColor("DRUID") }, dns.Slab.hub.runes
	Form(denv, 31)
	Hold(denv, Mage())
	Face(DK, dns, "Human", "MAGE", "23", "a mage targeted in a form whose mantle wears the class colour", { runes = true })
	assert(Near(druid[1], druid[2], druid[3], runes:GetVertexColor()), "that mantle keeps the druid's colour, not the target's")
	Form(denv, 0)
	Form(denv, 31)
	assert(Near(druid[1], druid[2], druid[3], runes:GetVertexColor()), "taking that form with a mage held wears the druid's colour")
	Clean(denv, DK, "a class-coloured mantle")
end

-- In combat the face changes with the target, through the hub's own regions only.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	env.SetCombat(true)
	Hold(env, Mage())
	Face(K, ns, "Human", "MAGE", "23", "a target taken in combat")
	Hold(env, nil)
	Own(K, ns, "the target dropped in combat")
	Hold(env, Mage())
	env.SetCombat(false)
	env.RunTimers()
	Face(K, ns, "Human", "MAGE", "23", "after combat")
	Clean(env, K, "combat")
end

-- Your level-up names you while the badge keeps the target's level; button procs keep the player's colour.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	Hold(env, Mage())
	env._units.player.level = 61
	env.FireEvent("PLAYER_LEVEL_UP", 61)
	local hub = ns.Slab.hub
	assert(hub.caption:GetText() == string.format(K.L["Level %d"], 61), "your level-up writes your new level in the caption")
	assert(hub.level:GetText() == "23", "the badge keeps the target's level through your level-up")
	local r, g, b = K.Theme.ClassColor("SHAMAN")
	assert(Near(r, g, b, ns.Slab.ClassRGB()), "the slab's class colour for its sockets stays the shaman's")
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 100 })
	local button = AB.Button(ns, "bar1", 1)
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 100)
	assert(button.medProc:IsShown() and button.medProc:GetTexture() == K.Tokens.Texture("medProcShaman"), "a proc runs the shaman's own loop")
	assert(Near(r, g, b, button.medProcStart:GetVertexColor()), "a proc's start burst takes the shaman's colour")
	Hold(env, nil)
	Own(K, ns, "the target cleared after your level-up", "61")
	Clean(env, K, "level-up and procs")
end

-- A hidden crest hears none of the target side, and shows the target it missed when it shows again.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	K.Options.Write("Crest", "look", "off")
	env.RunTimers()
	Deaf(env, "Show the crest Off")
	assert(not env._live.PLAYER_TARGET_CHANGED, "Show the crest Off: no target change is heard")
	local calls = Count(K)
	Hold(env, Mage())
	assert(calls.identity == 0, "a hidden crest reads no identity")
	K.Options.Write("Crest", "look", "full")
	env.RunTimers()
	Face(K, ns, "Human", "MAGE", "23", "Show the crest Full again with a human mage held")
	Listens(env, "shown again")
	Clean(env, K, "Show the crest Off and on")
end

-- With bar 2 off the crest stands on its own element; shown only with a target, it hides with none and reads the
-- target that shows it.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	K.Options.Write("ActionBars", "bar2.enabled", false)
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "target"))
	env.RunTimers()
	assert(not ns.Slab.hub:IsVisible(), "with no target a crest shown only with a target hides")
	Deaf(env, "the Crest element hidden")
	Hold(env, Mage())
	assert(ns.Slab.hub:IsVisible(), "a target shows the crest")
	Face(K, ns, "Human", "MAGE", "23", "the crest shown by its target")
	Listens(env, "the Crest element shown")
	Clean(env, K, "the Crest element's Shown rule")
end

-- A crest free to move and shown only with a target hides with the target's face on it when that target drops; the
-- slab's sweeps that play on entering combat keep the player's colour.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	K.Options.Write("Crest", "placement", "free")
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "target"))
	env.RunTimers()
	Hold(env, Mage())
	Face(K, ns, "Human", "MAGE", "23", "the free crest shown by its target")
	Hold(env, nil)
	assert(not ns.Slab.hub:IsVisible(), "the target dropped hides the free crest")
	env.SetCombat(true)
	env.RunTimers()
	local played = false
	for _, sweep in ipairs(ns.Slab.frame.sweeps) do
		played = played or sweep:IsVisible() and sweep.anim:IsPlaying()
	end
	assert(played, "entering combat plays the slab's sweeps")
	Sweeps(env, K, ns, "entering combat after the target that showed the crest dropped")
	Clean(env, K, "a free crest shown with a target")
end

-- A free crest on the mouseover rule, with the pointer away, is shown at alpha 0 and fades in from where it stands the
-- moment the pointer arrives, with no show to catch up on: it keeps wearing the held target's face, so the crest a hover
-- reveals is theirs.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	K.Options.Write("Crest", "placement", "free")
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "mouseover"))
	env.RunTimers()
	for _ = 1, 60 do AB.W.Tick(env, 0.05) end
	local hub = ns.Slab.hub
	assert(hub:IsVisible() and hub:GetEffectiveAlpha() == 0, "with the pointer away the free crest is shown at alpha 0")
	Listens(env, "the mouseover crest at alpha 0")
	Hold(env, Mage())
	Face(K, ns, "Human", "MAGE", "23", "a target taken while the mouseover crest is at alpha 0")
	Hold(env, nil)
	Own(K, ns, "the target dropped while the mouseover crest is at alpha 0")
	Clean(env, K, "the mouseover crest")
end

-- With bar 2 off and the crest shown only in combat, out of combat the hub is shown inside a hidden element: picking
-- Your target and a level-up read nothing about the held target; combat shows the crest with the target's face, and
-- after switching back to You out of combat, your own.
do
	local env, K, ns = New()
	K.Options.Write("ActionBars", "bar2.enabled", false)
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "combat"))
	env.RunTimers()
	Hold(env, Mage())
	local hub = ns.Slab.hub
	assert(hub:IsShown() and not hub:IsVisible(), "out of combat the hub is shown inside its hidden element")
	local calls = Count(K)
	K.Options.Write("Crest", "face", "target")
	env._units.player.level = 61
	env.FireEvent("PLAYER_LEVEL_UP", 61)
	env.RunTimers()
	assert(calls.identity == 0 and calls.crest == 0, "a crest hidden by its element resolves no crest and reads no identity when Your target is picked or you level up (" .. calls.crest .. ", " .. calls.identity .. ")")
	Deaf(env, "the Crest element hidden")
	Quiet(env, Count(K), "the Crest element hidden")
	env.SetCombat(true)
	env.RunTimers()
	assert(hub:IsVisible(), "combat shows the crest")
	Face(K, ns, "Human", "MAGE", "30", "combat shows the crest with the held target's face")
	env.SetCombat(false)
	env.RunTimers()
	assert(not hub:IsVisible(), "out of combat the crest hides again")
	K.Options.Write("Crest", "face", "you")
	env.SetCombat(true)
	env.RunTimers()
	Own(K, ns, "switched back to You while hidden, combat shows your own face", "61")
	Clean(env, K, "the Crest element shown in combat")
end

-- Switched off in combat, the crest fades in place over the shaman's totems and stays faded when switched back on;
-- when combat ends it shows the face of the target taken while it was faded.
do
	local env, K, ns = New(nil, Totemic)
	K.Options.Write("Crest", "face", "target")
	local hub = ns.Slab.hub
	assert(ns.Totems.OnCrest(), "the shaman's totems sit on the crest")
	env.SetCombat(true)
	K.Options.Write("ActionBars", "crest", false)
	assert(hub:IsShown() and hub:GetAlpha() == 0, "switched off in combat, the crest fades in place")
	local calls = Count(K)
	Hold(env, Mage())
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(hub:GetAlpha() == 0 and calls.identity == 0, "switched on in combat it stays faded and reads no identity (" .. calls.identity .. ")")
	env.SetCombat(false)
	env.RunTimers()
	assert(hub:IsVisible() and hub:GetAlpha() > 0, "when combat ends the crest shows again")
	Face(K, ns, "Human", "MAGE", "23", "the crest shown again after combat with the mage held")
	Clean(env, K, "the crest faded over its totems")
end

-- With the whole interface hidden (UIParent, as the client's hide-the-interface key does, and the addon's own root) the
-- crest stops following: the target side is unregistered and the target's events do no crest work; shown again it
-- listens and shows the target it missed. Switched back to You while hidden, it shows your own face when it returns.
do
	for _, which in ipairs({ "UIParent", "root" }) do
		local env, K, ns = New()
		AB.Hiding(env)
		K.Options.Write("Crest", "face", "target")
		Hold(env, Mage())
		Listens(env, "Your target, shown")
		local frame = which == "UIParent" and env.UIParent or K.Scale.Root()
		frame:Hide()
		assert(not ns.Slab.hub:IsVisible(), which .. " hidden hides the crest")
		Deaf(env, which .. " hidden")
		Quiet(env, Count(K), which .. " hidden")
		frame:Show()
		env.RunTimers()
		Listens(env, which .. " shown again")
		Face(K, ns, "Human", "MAGE", "30", which .. " shown again with the new mage held")
		frame:Hide()
		K.Options.Write("Crest", "face", "you")
		frame:Show()
		env.RunTimers()
		Own(K, ns, which .. " shown again after switching back to You while hidden")
		Clean(env, K, which .. " hidden")
	end
end

-- The env's hide model, which the interface checks above rely on: a secure frame and the plain frame inside it, hidden by
-- Hide or SetShown(false) or under a parent that hides, each run their secure OnHide wrap and their OnHide once.
do
	local env = New()
	AB.Hiding(env)
	local parent = env.CreateFrame("Frame", nil, env.UIParent)
	local secure = env.CreateFrame("Frame", nil, parent, "SecureHandlerStateTemplate")
	local inner = env.CreateFrame("Frame", nil, secure)
	local heard = {}
	for name, frame in pairs({ secure = secure, inner = inner }) do
		frame:SetScript("OnHide", function() heard[name] = (heard[name] or 0) + 1 end)
	end
	env.SecureHandlerWrapScript(secure, "OnHide", secure, 'self:SetAttribute("wrapped", (self:GetAttribute("wrapped") or 0) + 1)')
	for _, how in ipairs({ "Hide", "SetShown", "parent" }) do
		heard.secure, heard.inner = 0, 0
		secure:SetAttribute("wrapped", 0)
		if how == "Hide" then secure:Hide() elseif how == "SetShown" then secure:SetShown(false) else parent:Hide() end
		assert(heard.secure == 1 and heard.inner == 1 and secure:GetAttribute("wrapped") == 1,
			how .. ": OnHide runs once each (secure " .. heard.secure .. ", inner " .. heard.inner .. ", wrap " .. secure:GetAttribute("wrapped") .. ")")
		parent:Show()
		secure:Show()
	end
end

-- Back to You: the player's face returns at once, with the target still held, and the target side stops.
do
	local env, K, ns = New()
	K.Options.Write("Crest", "face", "target")
	Hold(env, Mage())
	Face(K, ns, "Human", "MAGE", "23", "Your target")
	K.Options.Write("Crest", "face", "you")
	Own(K, ns, "back to You with the mage held")
	Deaf(env, "back to You")
	assert(env._live.PLAYER_TARGET_CHANGED, "back to You the crest still wakes on a target change")
	local calls = Count(K)
	Hold(env, Mage(30))
	assert(calls.crest == 0 and calls.identity == 0, "back to You a target change reads nothing")
	Own(K, ns, "back to You after a new target")
	K.Options.Write("Crest", "face", "target")
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", ENCOUNTER, RESTRICTION.Activating)
	K.Options.Write("Crest", "face", "you")
	local queued = Count(K)
	env.RunTimers()
	assert(queued.crest == 0 and queued.identity == 0, "back to You before the restriction's next frame, its queued repaint does nothing (" .. queued.crest .. ", " .. queued.identity .. ")")
	Clean(env, K, "back to You")
end
