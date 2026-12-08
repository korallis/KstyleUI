-- test-actionbars-crest-face.lua: the Crest page's Crest shows. You (the default) keeps the crest's art, glow, class colour, particles and level badge the player's, reads no target and adds no listener; Your target shows a player target's race and class crest, glow, class colour, particles and level ("??" for an unknown level) and follows their level, and falls back to the player's for no target, an NPC or a secret identity until the restriction lifts; it changes in combat with nothing blocked; your level-up still names you while the badge keeps theirs; button procs stay the player's colour; a hidden crest listens to none of it and reads the held target when it shows; back to You the player's face and listeners return.
local AB = dofile("Tools/regression/actionbars_env.lua")

local OWNER = "ActionBars.Slab"
local TARGET_SIDE = { "UNIT_LEVEL", "ADDON_RESTRICTION_STATE_CHANGED" }
local CREST = "actionbars.crest"

local function Player()
	return { race = "Dwarf", class = "SHAMAN", sex = 2, level = 60 }
end

local function Mage(level)
	return { race = "Human", class = "MAGE", sex = 3, level = level or 23 }
end

-- New() -> a dwarf shaman at level 60 under Medallions, with each unit's answers in env._units and OWNER's live
-- registrations in env._live, as K.Events holds them.
local function New()
	local env, K, ns = AB.New({ class = "SHAMAN" })
	env._units = { player = Player() }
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

-- Count(K) -> calls, counting each KstyleUI.Medallions.Crest and Identity call from now on.
local function Count(K)
	local calls = { crest = 0, identity = 0 }
	local medallions = K.Medallions
	local crest, identity = medallions.Crest, medallions.Identity
	medallions.Crest = function(...)
		calls.crest = calls.crest + 1
		return crest(...)
	end
	medallions.Identity = function(...)
		calls.identity = calls.identity + 1
		return identity(...)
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

-- Face(K, ns, race, class, level, what) asserts the hub wears that race and class's crest and glow, the class colour on
-- every tinted region, the class's particles and the level on the badge.
local function Face(K, ns, race, class, level, what)
	local hub = ns.Slab.hub
	local art = K.MedallionAssets.crests[race][class]
	assert(hub.crestPath == art.crest and hub.crest:GetTexture() == art.crest, what .. ": the crest is the " .. race .. " " .. class .. "'s")
	assert(hub.bloom:GetTexture() == art.glow, what .. ": the bloom is the " .. race .. " " .. class .. "'s glow")
	local r, g, b = K.Theme.ClassColor(class)
	for name, region in pairs({ glow = hub.glow, glyphs = hub.glyphs, runes = hub.runes, shock = hub.shock, wave = hub.wave, flash = hub.flash }) do
		assert(Near(r, g, b, region:GetVertexColor()), what .. ": the " .. name .. " takes the " .. class .. " colour")
	end
	for _, sweep in ipairs(ns.Slab.frame.sweeps) do
		assert(Near(r, g, b, sweep:GetVertexColor()), what .. ": the slab's sweeps take the " .. class .. " colour")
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
	env._hidden = nil
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Face(K, ns, "Human", "MAGE", "23", "the restriction lifted")
	env._hidden = "target"
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Own(K, ns, "the restriction back")
	env._hidden = nil
	env._units.target = { race = "Human", class = "MAGE", sex = 3, level = 23, player = env.Secret(true) }
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Own(K, ns, "a secret answer to whether the target is a player")
	env._units.target = { race = "Human", class = env.Secret("MAGE"), sex = 3, level = 23 }
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Own(K, ns, "a secret class")
	Clean(env, K, "secret identity")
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
	Clean(env, K, "back to You")
end
