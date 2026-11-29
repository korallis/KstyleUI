-- test-setup-reapply.lua: pressing Apply again in the same setup window after changing a choice keeps the first Before setup backup, and the Edit Mode layouts saved with it, as the restore point; a reopened setup run, or a first backup that is no longer the restore point for the profile being set up, takes a new one.
local W = dofile("Tools/regression/widget_env.lua")
local Fake = dofile("Tools/regression/editmode_fake.lua")

local MODULES = { "UnitFrames", "ActionBars", "Chat" }

-- A player with two Edit Mode layouts of their own, the first active: index 3, after Edit Mode's two presets.
local function Boot()
	local env, K = W.New({ boot = false })
	for _, name in ipairs(MODULES) do K.Modules.Register(W.CoreEnv.Module(name)) end
	W.CoreEnv.Boot(env)
	local state = { saved = {}, active = 3 }
	for i = 1, 2 do state.saved[i] = { layoutName = "Mine " .. i, layoutType = Fake.ACCOUNT, systems = Fake.Modern().systems } end
	Fake.Install(env, state)
	return env, K, state
end

local function Apply(env, K)
	K.Setup.Go(5)
	W.Settle(env)
	assert(K.Setup.window.apply:IsVisible(), "the summary offers Apply")
	W.Click(K.Setup.window.apply)
	W.Settle(env)
end

local function Pick(env, K, card)
	K.Setup.Go(3)
	W.Settle(env)
	W.Click(K.Setup.window.cards[card])
	W.Settle(env)
end

local function Profiles(K)
	return table.concat(K.Store.ListProfiles(), ", ")
end

local function Modules(K, on, why)
	for _, name in ipairs(MODULES) do
		assert(K.Modules.IsEnabled(name) == on, why .. ": " .. name)
	end
end

-- The goal: Apply, change the layout card, Apply again, then Restore returns to the UI from before setup.
do
	local env, K, state = Boot()
	K.Setup.Open()
	W.Settle(env)
	Apply(env, K)
	assert(K.Store.Account().restoreProfile == "Before setup", "the first Apply saves Before setup")
	assert(Fake.Named(state, "KstyleUI DPS") and state.active ~= 3, "the first Apply makes KstyleUI DPS the active Edit Mode layout")
	Pick(env, K, "Tank")
	Apply(env, K)
	assert(Fake.Named(state, "KstyleUI Tank"), "the second Apply writes the Tank layout")
	assert(K.Store.Account().restoreProfile == "Before setup", "the second Apply keeps the first backup as the restore point, not " .. tostring(K.Store.Account().restoreProfile))
	assert(Profiles(K) == "Before setup, Default", "the second Apply makes no second setup backup: " .. Profiles(K))
	assert(K.Profiles.Restore(), "Restore puts the setup backup back")
	Modules(K, false, "Restore turns every module back off, as it was before setup")
	assert(next(K.Store.Layout()) == nil, "Restore drops the positions both Applies wrote")
	assert(Fake.Named(state, "Mine 1") and Fake.Named(state, "Mine 2") and state.active == 3, "Restore brings back the player's layouts with Mine 1 active")
	assert(not Fake.Named(state, "KstyleUI DPS") and not Fake.Named(state, "KstyleUI Tank"), "Restore leaves no KstyleUI Edit Mode layout")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- An Apply pressed in combat waits to write Edit Mode until combat ends, by which time the window may be closed and
-- the run over. That write still keeps the Edit Mode layouts saved with the first backup.
do
	local env, K, state = Boot()
	K.Setup.Open()
	W.Settle(env)
	Apply(env, K)
	Pick(env, K, "Tank")
	env.SetCombat(true)
	Apply(env, K)
	assert(K.Setup.EditMode.Last().state == "waiting" and not Fake.Named(state, "KstyleUI Tank"), "an Apply in combat leaves Edit Mode alone until combat ends")
	W.Click(K.Setup.window.later)
	W.Settle(env)
	env.SetCombat(false)
	W.Settle(env)
	assert(K.Setup.EditMode.Last().state == "written" and Fake.Named(state, "KstyleUI Tank"), "leaving combat writes the Tank layout")
	assert(K.Store.Account().restoreProfile == "Before setup" and Profiles(K) == "Before setup, Default", "the combat Apply keeps the first backup: " .. Profiles(K))
	assert(K.Profiles.Restore())
	Modules(K, false, "Restore after the combat Apply returns to the UI from before setup")
	assert(Fake.Named(state, "Mine 1") and Fake.Named(state, "Mine 2") and state.active == 3, "Restore after the combat Apply brings back the player's layouts with Mine 1 active")
	assert(not Fake.Named(state, "KstyleUI DPS") and not Fake.Named(state, "KstyleUI Tank"), "Restore after the combat Apply leaves no KstyleUI Edit Mode layout")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The first-run window's default close applies a changed choice; that Apply keeps the first backup too.
do
	local env, K = Boot()
	K.Setup.Open(true)
	W.Settle(env)
	Apply(env, K)
	Pick(env, K, "Healer")
	K.Setup.window:Close()
	W.Settle(env)
	assert(K.Setup.Choice().layout == "Healer" and K.Store.Module("Layout").preset == "Healer", "closing the first-run window applies the changed choice")
	assert(K.Store.Account().restoreProfile == "Before setup" and Profiles(K) == "Before setup, Default", "the close's Apply keeps the first backup: " .. Profiles(K))
	assert(K.Profiles.Restore())
	Modules(K, false, "Restore after the close returns to the UI from before setup")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Setup opened again later is a new run: its backup is the UI as that run found it, so Restore keeps what the
-- player had after the first run.
do
	local env, K = Boot()
	K.Setup.Open()
	W.Settle(env)
	Apply(env, K)
	W.Click(K.Setup.window.later)
	W.Settle(env)
	K.Setup.Open()
	W.Settle(env)
	Pick(env, K, "Tank")
	Apply(env, K)
	assert(K.Store.Account().restoreProfile == "Before setup 2", "a reopened setup run saves its own backup: " .. tostring(K.Store.Account().restoreProfile))
	assert(K.Profiles.Restore())
	Modules(K, true, "Restore after a reopened run returns to the first run's result")
	assert(K.Store.Module("Layout").preset == "DPS", "Restore after a reopened run keeps the first run's DPS layout")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Inside one window the first backup is kept only while it is still the restore point for the profile being set
-- up. Each change below leaves it stale, so the next Apply saves a fresh backup and Restore undoes only that Apply.
local STALE = {
	{
		name = "a switch to another profile",
		change = function(K)
			assert(K.Store.CopyProfile("Default", "Alt") and K.Store.SetProfile("Alt"))
		end,
		backup = "Before setup 2", on = true, profile = "Alt",
	},
	{
		name = "deleting the Before setup profile",
		change = function(K)
			assert(K.Store.DeleteProfile("Before setup"))
		end,
		backup = "Before setup", on = true, profile = "Default",
	},
	{
		name = "deleting Before setup and making a new profile with its name",
		change = function(K)
			assert(K.Store.DeleteProfile("Before setup") and K.Store.CreateProfile("Before setup"))
		end,
		backup = "Before setup 2", on = true, profile = "Default",
	},
	{
		name = "copying the current profile over Before setup",
		change = function(K)
			assert(K.Store.CopyProfile("Default", "Before setup"))
		end,
		backup = "Before setup 2", on = true, profile = "Default",
	},
	{
		name = "Profiles > Copy from another profile into the active one",
		change = function(K)
			assert(K.Store.CopyProfile("Default", "Alt") and K.Store.SetProfile("Alt"))
			K.Store.Layout()["test.copied"] = { anchor = "CENTER", x = 12, y = 34 }
			K.Options.Write("Chat", "enabled", false)
			assert(K.Store.SetProfile("Default") and K.Store.CopyProfile("Alt", K.Store.ProfileName()))
		end,
		backup = "Before setup 2", profile = "Default",
		check = function(K, why)
			assert(K.Modules.IsEnabled("UnitFrames") and K.Modules.IsEnabled("ActionBars") and not K.Modules.IsEnabled("Chat"), why .. ": the modules copied from Alt")
			local copied = K.Store.Layout()["test.copied"]
			assert(copied and copied.x == 12 and copied.y == 34, why .. ": the position copied from Alt")
		end,
	},
	{
		name = "an account import from a string without this character, which saves Before import and stays on Default",
		change = function(K)
			local characters, me = K.Store.Data().characters, K.Store.CharacterKey()
			local mine = characters[me]
			characters[me] = nil
			local text = assert(K.Profiles.ExportAccount())
			characters[me] = mine
			assert(K.Profiles.ImportAccount(text) and K.Store.Account().restoreProfile == "Before import" and K.Store.ProfileName() == "Default")
		end,
		backup = "Before setup 2", on = true, profile = "Default",
	},
	{
		name = "a reset, which saves Before reset",
		change = function(K)
			assert(K.Store.ResetProfile() and K.Store.Account().restoreProfile == "Before reset")
		end,
		backup = "Before setup 2", on = false, profile = "Default",
	},
}

for _, case in ipairs(STALE) do
	local env, K = Boot()
	K.Setup.Open()
	W.Settle(env)
	Apply(env, K)
	case.change(K)
	Pick(env, K, "Tank")
	Apply(env, K)
	assert(K.Store.Account().restoreProfile == case.backup, "after " .. case.name .. ", Apply saves a fresh backup: " .. tostring(K.Store.Account().restoreProfile))
	assert(K.Profiles.Restore(), "after " .. case.name .. ", Restore finds its backup")
	assert(K.Store.ProfileName() == case.profile, "after " .. case.name .. ", Restore stays on " .. case.profile)
	local why = "after " .. case.name .. ", Restore returns to the UI as the second Apply found it"
	if case.check then case.check(K, why) else Modules(K, case.on, why) end
	assert(K.Store.Module("Layout").preset ~= "Tank", "after " .. case.name .. ", Restore undoes the second Apply's Tank layout")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("setup reapply ok")
