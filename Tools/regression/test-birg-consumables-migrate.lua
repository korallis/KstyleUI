-- test-birg-consumables-migrate.lua: a profile saved by the version before 51 after picking Birg (fixtures/birg-v50-saved.lua, made from staging 546b1bff, whose Birg preset switched the consumables bar off) logs in with the consumables bar switched on, once: the saved data is marked version 51, and after the player switches the bar off again a reload keeps it off. A profile on another preset, or on Birg under the Frames HUD style that suspends its bundle, with the bar off keeps it off.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local FIXTURE = dofile("Tools/regression/fixtures/birg-v50-saved.lua")

local function Boot(saved)
	local env, K = Suite.New(saved, 1920, 1080)
	env.FireEvent("PLAYER_ENTERING_WORLD", true, false)
	env.RunTimers()
	assert(#env._errors == 0 and K.ErrorCount() == 0, "the boot raised: " .. tostring(env._errors[1]))
	return env, K
end

local old = CoreEnv.DeepCopy(FIXTURE)
assert(old.version == 50 and old.profiles.Default.Layout.preset == "Birg", "the fixture is a version 50 profile that picked Birg")
assert(old.profiles.Default.ActionBars.consumables.enabled == false, "and the old Birg preset switched its consumables bar off")

local env, K = Boot(old)
assert(K.Layout.Setting("preset") == "Birg", "the profile is still on Birg")
assert(K.Options.Read("ActionBars", "consumables.enabled") == true, "the consumables bar is switched on at the first login")
assert(env.KstyleUIDB.version == K.Store.DB_VERSION and K.Store.DB_VERSION >= 51, "the saved data is upgraded and marked, version " .. tostring(env.KstyleUIDB.version))
assert(K.Options.Read("ActionBars", "consumables.fade") == false, "and never fades: the old bundle's fade, still its value, is given back")
local before = env.KstyleUIDB.profiles["Before setup"]
assert(type(before) == "table" and not (before.ActionBars and before.ActionBars.consumables and before.ActionBars.consumables.enabled == true),
	"the profile saved before setup is not touched")

-- The player switches the bar off: it stays off after a reload.
K.Options.Write("ActionBars", "consumables.enabled", false)
env.RunTimers()
env.FireEvent("PLAYER_LOGOUT")
local again, AK = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
assert(AK.Options.Read("ActionBars", "consumables.enabled") == false, "after the player switches it off, a reload keeps it off")

-- Another preset with the bar off keeps it off.
local other = CoreEnv.DeepCopy(FIXTURE)
other.profiles.Default.Layout.preset = "DPS"
local _, OK = Boot(other)
assert(OK.Options.Read("ActionBars", "consumables.enabled") == false, "a DPS profile with the bar off keeps it off")
-- A Birg profile the player moved to Frames has the Birg bundle suspended, so its bar stays as the player left it.
local frames = CoreEnv.DeepCopy(FIXTURE)
frames.profiles.Default.HudStyle = { style = "frames" }
local _, FK = Boot(frames)
assert(FK.HudStyle.Current() == "frames" and FK.Setup.Bundle.Applied() == "", "the profile is on Frames with no bundle worn")
assert(FK.Options.Read("ActionBars", "consumables.enabled") == false, "a Birg profile on Frames with the bar off keeps it off")
local unknown = CoreEnv.DeepCopy(FIXTURE)
unknown.profiles.Default.HudStyle = { style = "obsolete" }
local _, UK = Boot(unknown)
assert(UK.HudStyle.Current() == "medallions", "an unknown saved style reads as Medallions")
assert(UK.Options.Read("ActionBars", "consumables.enabled") == true, "so the Birg profile gets the bar on as on Medallions")
assert(#again._errors == 0, "no error")
print("ok birg consumables migrate: an old Birg profile on Medallions gets the bar on once, and the player's choice stands after")
