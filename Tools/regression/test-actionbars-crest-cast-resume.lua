-- test-actionbars-crest-cast-resume.lua: from a stub-suite report: after a reload with combat lockdown on at login, the Medallions crest's cast ring is first built when the fight ends, and a cast or channel still going then shows on it at once, keeping the IDs its landing is matched by; the same holds when the crest comes back from Frames mid-cast.
local AB = dofile("Tools/regression/actionbars_env.lua")

local NOW = 100
local SAVED = { version = 2, profiles = { Default = { ActionBars = { enabled = true } } }, characters = { ["Realm-Tester"] = "Default" } }

-- UnitCastingInfo and UnitChannelInfo return what UnitDocumentation.lua (Forever 1.60.1) lists: the cast's GUID 7th and
-- its cast bar ID 10th; a channel has no GUID and its cast bar ID 11th. e._secret makes every value but the bar ID secret,
-- as SecretWhenUnitSpellCastRestricted does.
local function Reload(combat)
	local env, K, ns = AB.New({
		class = "MAGE",
		combatAtLogin = combat,
		saved = AB.CoreEnv.DeepCopy(SAVED),
		setup = function(e)
			local function Hide(v) return e._secret and e.Secret(v) or v end
			e.GetTime = function() return NOW end
			e.UnitCastingInfo = function(unit)
				local c = unit == "player" and e._cast
				if c then
					return Hide("Frostbolt"), Hide("Frostbolt"), Hide(135846), Hide(c.start), Hide(c.finish), false, Hide(c.guid), Hide(false), Hide(116), c.bar, 0
				end
			end
			e.UnitChannelInfo = function(unit)
				local c = unit == "player" and e._channel
				if c then
					return Hide("Arcane Missiles"), Hide("Arcane Missiles"), Hide(136096), Hide(c.start), Hide(c.finish), false, Hide(false), Hide(5143), false, 0, c.bar
				end
			end
			e.UnitCastingDuration = function() return { start = 98.5, finish = 101 } end
			e.UnitChannelDuration = function() return { start = 98, finish = 103 } end
		end,
	})
	env.RunTimers()
	return env, K, ns
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
	assert(#env._blocked == 0, what .. ": nothing is blocked, got " .. table.concat(env._blocked, ", "))
end

local function Last(frame)
	return frame._calls[#frame._calls].method
end

-- A Frostbolt from 98.5 s to 101 s, half done at the clock's 100 s minus a quarter second.
local FROSTBOLT = { start = 98500, finish = 101000, guid = "Cast-7", bar = 4 }

-- Reloaded with lockdown on at login: no ring in the fight, so the cast started there is not heard; when the fight ends
-- the ring is built and runs that cast at once over its own times, and the cast's own success lands it.
do
	local env, K, ns = Reload(true)
	assert(env.InCombatLockdown() and ns.SlabRings.state.piece == nil, "the ring waits for the fight to end before it is built")
	env._cast = FROSTBOLT
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-7", 116, 4)
	env.SetCombat(false)
	env.RunTimers()
	local p = ns.SlabRings.state.piece
	assert(p and p:IsVisible() and p.cast:IsShown(), "the fight's end builds the cast ring on the crest")
	local start, length = p.cast._state.Cooldown and p.cast._state.Cooldown[1], p.cast._state.Cooldown and p.cast._state.Cooldown[2]
	assert(start == 98.5 and length == 2.5 and p.cast._state.Reverse[1] == true and ns.SlabRings.state.casting == "cast",
		"the cast still going fills the ring clockwise over its own times (start " .. tostring(start) .. ", length " .. tostring(length) .. ")")
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-9", 1953, 5)
	assert(ns.SlabRings.state.casting == "cast" and not p.flash.play:IsPlaying(), "another spell's success does not end it")
	env._cast = nil
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-7", 116, 4)
	assert(ns.SlabRings.state.casting == nil and Last(p.cast) == "Clear" and p.flash.play:IsPlaying(), "the cast's own success lands it with the flash")
	Clean(env, K, "a cast going when the fight ends")
end

-- The same with a channel: it drains, and its own stop with no interrupter lands it.
do
	local env, K, ns = Reload(true)
	env._channel = { start = 98000, finish = 103000, bar = 6 }
	env.FireEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-8", 5143, 6)
	env.SetCombat(false)
	env.RunTimers()
	local p = ns.SlabRings.state.piece
	assert(p.cast._state.Cooldown and p.cast._state.Cooldown[1] == 98 and p.cast._state.Cooldown[2] == 5 and p.cast._state.Reverse[1] == false and ns.SlabRings.state.casting == "channel",
		"a channel still going drains the ring over its own times")
	env._channel = nil
	env.FireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-8", 5143, nil, 6)
	assert(ns.SlabRings.state.casting == nil and p.flash.play:IsPlaying(), "its own stop with no interrupter lands it")
	Clean(env, K, "a channel going when the fight ends")
end

-- Under a spell cast restriction the cast's name, times and GUID are secret: the ring still runs it, on the cast's
-- duration object, and the never-secret cast bar ID still matches its success.
do
	local env, K, ns = Reload(true)
	env._secret, env._cast = true, FROSTBOLT
	env.SetCombat(false)
	env.RunTimers()
	local p = ns.SlabRings.state.piece
	local duration = p.cast._state.CooldownFromDurationObject
	assert(p.cast._state.Cooldown == nil and duration and duration[1].finish == 101 and ns.SlabRings.state.casting == "cast",
		"a secret cast still going runs the ring on its duration object")
	env._cast = nil
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", env.Secret("Cast-7"), env.Secret(116), 4)
	assert(ns.SlabRings.state.casting == nil and p.flash.play:IsPlaying(), "its cast bar ID matches its success")
	Clean(env, K, "a secret cast going when the fight ends")
end

-- Nothing going when the fight ends: the ring stays clear.
do
	local env, K, ns = Reload(true)
	env.SetCombat(false)
	env.RunTimers()
	local p = ns.SlabRings.state.piece
	assert(p and p:IsVisible() and p.cast._state.Cooldown == nil and p.cast._state.CooldownFromDurationObject == nil and ns.SlabRings.state.casting == nil,
		"with no cast going the ring stays clear")
	Clean(env, K, "nothing going when the fight ends")
end

-- Out of combat, back on Medallions from Frames mid-cast: the ring shows the cast it did not hear start.
do
	local env, K, ns = Reload(false)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	env._cast = FROSTBOLT
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-7", 116, 4)
	local p = ns.SlabRings.state.piece
	assert(ns.SlabRings.state.casting == nil and not p:IsVisible(), "under Frames the ring hears nothing")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(p:IsVisible() and p.cast._state.Cooldown and p.cast._state.Cooldown[1] == 98.5 and ns.SlabRings.state.casting == "cast", "back on Medallions the ring runs the cast going")
	Clean(env, K, "back from Frames mid-cast")
end

print("actionbars crest cast resume ok")
