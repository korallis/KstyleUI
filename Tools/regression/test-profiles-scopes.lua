local W = dofile("Tools/regression/widget_env.lua")
local env, K = W.New({ boot = false })
K.Modules.Register(W.CoreEnv.Module("Chat", { defaults = { size = 12 } }))
K.Modules.Register(W.CoreEnv.Module("ActionBars", { defaults = { count = 12 } }))
W.CoreEnv.Boot(env)
K.Store.RegisterDefaults("LateProfile", { value = 2 })
K.Store.Module("LateProfile").value = 3
local payload = assert(K.Store.Decode(K.Store.Export()))
for module in pairs(payload.settings) do assert(K.Store.Profile()[module], "Every accepted payload section is present in the active profile") end
assert(payload.settings.LateProfile.value == 3, "late defaults populate the active profile before export")
payload.settings.UnknownProfileSection = {}
assert(not K.Store.Decode(W.CoreEnv.CraftLua(payload)), "Decode rejects sections outside registered defaults and module switches")
K.Options.Write("Chat", "size", 16)
K.Store.Layout().sample = { x = 80 }
local shared = assert(K.Profiles.Export("Chat"))
K.Options.Write("Chat", "size", 13)
K.Options.Write("ActionBars", "count", 6)
K.Store.Layout().sample.x = 90
local before = K.Store.Export()
local preview = assert(K.Profiles.Preview(shared))
assert(K.Store.Export() == before, "reviewing an import must not apply it")
assert(preview.summary == "Chat", "a scoped import names only the module it changes: " .. preview.summary)
assert(K.Store.Import(preview.text))
assert(K.Options.Read("Chat", "size") == 16 and K.Options.Read("ActionBars", "count") == 6, "a module import preserves other modules")
assert(K.Store.Layout().sample.x == 90, "a module import preserves the layout")
assert(K.Store.Account().restoreProfile:find("Before import", 1, true), "import makes a named backup")
assert(K.Profiles.Restore() and K.Options.Read("Chat", "size") == 13, "one click restores the previous settings")
assert(K.Store.ResetProfile())
assert(K.Store.Account().restoreProfile:find("Before reset", 1, true), "reset makes a named backup")
assert(K.Profiles.Restore() and K.Options.Read("ActionBars", "count") == 6, "reset can be undone")
local layout = assert(K.Profiles.Export("layout"))
K.Store.Layout().sample.x = 100
local review = assert(K.Profiles.Preview(layout))
assert(review.summary == "Layout")
assert(K.Store.Import(review.text) and K.Store.Layout().sample.x == 90)
assert(K.Options.Read("ActionBars", "count") == 6)
local clean = assert(K.Profiles.Export("Chat"))
assert(K.Profiles.Preview(clean).summary == "No changes", "review does not report default values as changes")
assert(K.Profiles.Preview("KSS1:broken") == nil, "bad scoped strings are rejected")
local backups = #K.Store.ListProfiles()
assert(not K.Store.Import("not a profile") and #K.Store.ListProfiles() == backups, "invalid imports create no backup or profile")
do
	local account = K.Store.Account()
	local point = account.restoreProfile
	account.editModeBackup = { profile = point, layouts = {}, activeLayout = 3 }
	account.restoreCharacters = { profile = point, characters = {} }
	local ok, why = K.Store.Import(assert(K.Profiles.Preview(clean)).text, "Bad|name")
	assert(not ok and why:find("|", 1, true), "a valid share with an invalid name is rejected for its name: " .. tostring(why))
	assert(account.restoreProfile == point and #K.Store.ListProfiles() == backups, "a rejected import keeps the recovery point and makes no profile")
	assert(account.editModeBackup and account.restoreCharacters, "a rejected import keeps the recovery point's Edit Mode layouts and character choices")
end
do
	local both = { Chat = true, ActionBars = true }
	K.Options.Write("Chat", "size", 12)
	K.Options.Write("ActionBars", "count", 8)
	local mixed = assert(K.Profiles.Export(both, false))
	K.Options.Write("ActionBars", "count", 12)
	local defaults = assert(K.Profiles.Export(both, false))
	K.Options.Write("Chat", "size", 20)
	K.Options.Write("ActionBars", "count", 6)
	local mixedReview = assert(K.Profiles.Preview(mixed))
	assert(mixedReview.summary == "ActionBars, Chat", "a shared module at its defaults is part of the review: " .. mixedReview.summary)
	assert(K.Store.Import(mixedReview.text))
	assert(K.Options.Read("Chat", "size") == 12 and K.Options.Read("ActionBars", "count") == 8, "every chosen module arrives, one at its defaults")
	local reset, why = K.Profiles.Preview(defaults)
	assert(reset, "a share of modules all at their defaults can be reviewed: " .. tostring(why))
	assert(K.Store.Import(reset.text) and K.Options.Read("ActionBars", "count") == 12, "and puts them back to their defaults")
end
assert(#env._errors == 0, tostring(env._errors[1]))

K.Options.Write("ProfileTools", "review", false)
assert(K.Profiles.Export("Chat") == K.Store.Export(), "Scoped sharing off restores full-profile export")
K.Options.Write("ProfileTools", "backups", false)
local full, previous = K.Store.Export(), K.Store.Account().restoreProfile
local count = #K.Store.ListProfiles()
assert(K.Store.Import(full))
assert(#K.Store.ListProfiles() == count + 1 and K.Store.Account().restoreProfile == previous, "Recovery backups off imports directly, without a backup profile")
count = #K.Store.ListProfiles()
assert(K.Store.ResetProfile())
assert(#K.Store.ListProfiles() == count, "Recovery backups off resets directly")
assert(#env._errors == 0, tostring(env._errors[1]))

-- test-property-migrations (seed 20261114, case 55) saved a number as account.profileKeys and login raised in pairs:
-- profile hotkeys treat anything but a table as no keys.
do
	local CoreEnv = dofile("Tools/regression/core_env.lua")
	local kenv, KK = CoreEnv.New({ saved = { version = K.Store.DB_VERSION, account = { profileKeys = 5 } } })
	CoreEnv.Boot(kenv)
	assert(#kenv._errors == 0 and KK.ErrorCount() == 0, "a number in profileKeys does not stop login: " .. tostring(kenv._errors[1]))
	assert(KK.Profiles.Hotkey(1) == "", "and reads as no hotkey")
	KK.Profiles.SetHotkey(1, "Default")
	assert(KK.Profiles.Hotkey(1) == "Default", "and a new hotkey replaces it")
end

print("profile scopes ok")
