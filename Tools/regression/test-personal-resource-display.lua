-- test-personal-resource-display.lua: enabling, setup and the option control Blizzard's personal resource display, while later Blizzard choices survive automatic refreshes.
local N = dofile("Tools/regression/nameplates_env.lua")
local U = dofile("Tools/regression/unitframes_env.lua")

local function Writes(env)
	local n = 0
	for _, write in ipairs(env._cvarWrites) do
		if write.name == "nameplateShowSelf" then n = n + 1 end
	end
	return n
end

local env, K, ns = N.New({ enable = false })
assert(ns.Settings.defaults.personalResource == false, "Personal resource display must default off")
assert(ns.Settings.Row("personalResource").label == "Personal resource display")
assert(env._cvars.nameplateShowSelf == "1" and Writes(env) == 0, "loading the disabled module leaves Blizzard's choice alone")
K.Setup.Open(true)
K.Setup.Keep()
K.Setup.Closed(false)
assert(env._cvars.nameplateShowSelf == "1" and Writes(env) == 0, "Keep my UI leaves the personal resource display alone")
assert(K.Setup.Apply({ layout = "DPS", modules = { Nameplates = true } }))
assert(env._cvars.nameplateShowSelf == "0" and Writes(env) > 0, "setup Apply enables the module and turns the personal resource display off")
assert(ns.Settings.Get("personalResource") == false, "setup and the option agree")
K.Options.Write("Nameplates", "personalResource", true)
assert(env._cvars.nameplateShowSelf == "1", "the Nameplates option turns the display back on")
env.SetCombat(true)
K.Options.Write("Nameplates", "personalResource", false)
assert(env._cvars.nameplateShowSelf == "1", "an option change in combat waits")
env.SetCombat(false)
assert(env._cvars.nameplateShowSelf == "0", "the requested change applies out of combat")
env.C_CVar.SetCVar("nameplateShowSelf", "1")
local written = Writes(env)
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "CVAR_UPDATE" }) do env.FireEvent(event, "nameplateShowSelf") end
K.Callbacks.Fire("ProfileChanged")
K.Callbacks.Fire("ThemeChanged")
K.Options.Write("Nameplates", "name.size", 12)
K.Options.Write("Nameplates", "preset", "lumen")
env.RunTimers()
assert(env._cvars.nameplateShowSelf == "1" and Writes(env) == written, "automatic work must preserve a later Blizzard choice")
K.Modules.Disable("Nameplates")
K.Modules.Enable("Nameplates")
assert(env._cvars.nameplateShowSelf == "0", "enabling reapplies the saved personal-resource choice")
K.Modules.Disable("Nameplates")
K.Options.Write("Nameplates", "personalResource", false)
assert(env._cvars.nameplateShowSelf == "0", "the explicit option works with the skin disabled too")
env.C_CVar.SetCVar("nameplateShowSelf", "1")
K.Options.Write("Nameplates", "personalResource", true)
env.SetCombat(true)
assert(K.Setup.Apply({ layout = "DPS", modules = {} }))
assert(ns.Settings.Get("personalResource") == false, "setup resets a previously enabled option too")
assert(env._cvars.nameplateShowSelf == "1", "setup never writes a protected CVar in combat")
env.SetCombat(false)
assert(env._cvars.nameplateShowSelf == "0", "setup's display change completes after combat even with the module off")
assert(#env._errors == 0, tostring(env._errors[1]))

-- The approved Light setup writes no Edit Mode layout and leaves the personal resource display choice alone, which
-- the full setup above resets.
do
	local lenv, LK, lns = N.New({ enable = false })
	LK.Options.Write("Nameplates", "personalResource", true)
	local before = Writes(lenv)
	assert(LK.Setup.Apply({ layout = "DPS", modules = {}, light = true }))
	lenv.RunTimers()
	assert(lns.Settings.Get("personalResource") == true, "the Light setup keeps the player's personal resource choice")
	assert(lenv._cvars.nameplateShowSelf == "1" and Writes(lenv) == before, "the Light setup writes no personal resource CVar")
	assert(#lenv._errors == 0, tostring(lenv._errors[1]))
end

-- The Light setup itself never writes the display, but the Nameplates module it switches keeps its usual behaviour.
-- Leaving an active Nameplates off hands the game's earlier value back, unless the player changed the display in the
-- game since the module wrote it; Restore backup then turns the module back on, which reapplies its saved choice.
do
	local denv, DK2, dns = N.New({ enable = true })
	assert(dns.Plates.running and denv._cvars.nameplateShowSelf == "0", "the active module holds the display off over the game's On")
	assert(DK2.Setup.Apply({ layout = "DPS", modules = {}, light = true }))
	denv.RunTimers()
	assert(not dns.Plates.running and denv._cvars.nameplateShowSelf == "1", "leaving Nameplates off in the Light setup hands the game's earlier On back")
	assert(DK2.Profiles.Restore())
	denv.RunTimers()
	assert(dns.Plates.running and denv._cvars.nameplateShowSelf == "0", "Restore backup turns Nameplates back on, which reapplies its saved Off")
	assert(#denv._errors == 0, tostring(denv._errors[1]))
end
do
	local senv, SK, sns = N.New({ enable = true })
	senv.C_CVar.SetCVar("nameplateShowSelf", "1")
	local before = Writes(senv)
	assert(SK.Setup.Apply({ layout = "DPS", modules = {}, light = true }))
	senv.RunTimers()
	assert(not sns.Plates.running and senv._cvars.nameplateShowSelf == "1" and Writes(senv) == before, "a display the player changed in the game since the module wrote it is kept, with no write")
	assert(#senv._errors == 0, tostring(senv._errors[1]))
end
-- Picking Nameplates in the Light setup applies the module's saved choice, here On over the game's Off, and Restore
-- backup turns the module off again, handing the game's Off back.
do
	local penv, PK, pns = N.New({ enable = false })
	PK.Store.Module("Nameplates").personalResource = true
	penv.C_CVar.SetCVar("nameplateShowSelf", "0")
	assert(PK.Setup.Apply({ layout = "DPS", modules = { Nameplates = true }, light = true }))
	penv.RunTimers()
	assert(pns.Plates.running and penv._cvars.nameplateShowSelf == "1", "picking Nameplates in the Light setup applies its saved On")
	assert(PK.Profiles.Restore())
	penv.RunTimers()
	assert(not pns.Plates.running and penv._cvars.nameplateShowSelf == "0", "Restore backup turns Nameplates off and hands the game's Off back")
	assert(#penv._errors == 0, tostring(penv._errors[1]))
end

local druid, DK, uf = U.New({ setup = function(e)
	e._units.player.class, e._units.player.race, e._units.player.level = "DRUID", "Tauren", 5
	e._units.player.powerType, e._units.player.powerToken = 0, "MANA"
end })
assert(not uf.Resource.state.showMana and not uf.Resource.state.showCombo and not uf.Resource.state.content:IsShown(), "a level 5 caster druid has no KstyleUI class-resource bars")
assert(#druid._errors == 0 and DK.ErrorCount() == 0)
print("personal resource display: setup, option, combat, Keep, external changes and caster druid passed")
