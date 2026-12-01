-- test-profiles-backup-reuse.lua: a recovery backup that takes the name of a deleted backup starts without the Edit Mode layouts and character choices saved for that older backup, and an Edit Mode write waiting for combat saves its layouts only for the backup that stood when it was asked for, so Restore puts back only what was saved for the backup it names.
local W = dofile("Tools/regression/widget_env.lua")
local Fake = dofile("Tools/regression/editmode_fake.lua")

-- A player with two Edit Mode layouts of their own, the first active (index 3, after Edit Mode's two presets), and
-- a Chat module whose size setting tells profiles apart.
local function Boot()
	local state = { saved = {}, active = 3 }
	for i = 1, 2 do state.saved[i] = { layoutName = "Mine " .. i, layoutType = Fake.ACCOUNT, systems = Fake.Modern().systems } end
	local env, K = W.New({ boot = false, setup = function(e)
		Fake.Install(e, state)
		e.C_EditMode.ConvertLayoutInfoToString = function(layout) return "L:" .. layout.layoutName end
		e.C_EditMode.ConvertStringToLayoutInfo = function(text) return { layoutName = text:sub(3), layoutType = Fake.ACCOUNT, systems = {} } end
	end })
	K.Modules.Register(W.CoreEnv.Module("Chat", { defaults = { size = 12 } }))
	W.CoreEnv.Boot(env)
	return env, K, state
end

-- Layouts(state) -> the saved Edit Mode layout names in order, "(active)" after the active one.
local function Layouts(state)
	local out = {}
	for i, layout in ipairs(state.saved) do out[#out + 1] = layout.layoutName .. (state.active == i + 2 and " (active)" or "") end
	return table.concat(out, ", ")
end

local function MakeLayout(state, name)
	state.saved[#state.saved + 1] = { layoutName = name, layoutType = Fake.ACCOUNT, systems = {} }
end

local function SetupApply(env, K, card)
	K.Setup.Open()
	W.Settle(env)
	K.Setup.Go(3)
	W.Settle(env)
	W.Click(K.Setup.window.cards[card])
	W.Settle(env)
	K.Setup.Go(5)
	W.Settle(env)
	W.Click(K.Setup.window.apply)
	W.Settle(env)
	W.Click(K.Setup.window.later)
	W.Settle(env)
end

local function ImportWithEditMode(K)
	local shared = assert(K.Profiles.Export("everything", true, { editMode = true }))
	local preview = assert(K.Profiles.Preview(shared, "everything", true, { editMode = true }))
	local ok, target = K.Store.Import(preview.text, "Shared", { editMode = true })
	assert(ok, target)
	return target
end

local function ImportChat(K)
	local preview = assert(K.Profiles.Preview(assert(K.Profiles.Export("Chat"))))
	local ok, target = K.Store.Import(preview.text)
	assert(ok, target)
	return target
end

-- Setup: a second setup run saves Before setup again after the first run's Before setup was deleted, while Edit
-- Mode's layouts cannot be read, so it saves no Edit Mode layouts of its own. Restore leaves Edit Mode alone.
do
	local env, K, state = Boot()
	SetupApply(env, K, "DPS")
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active)", "the first setup run writes KstyleUI DPS: " .. Layouts(state))
	MakeLayout(state, "Made later")
	assert(K.Store.DeleteProfile("Before setup"))
	local read = env.C_EditMode.GetLayouts
	env.C_EditMode.GetLayouts = function() return nil end
	SetupApply(env, K, "Tank")
	env.C_EditMode.GetLayouts = read
	assert(K.Setup.EditMode.Last().state == "failed", "the second run's Edit Mode write fails while the layouts cannot be read")
	assert(K.Store.Account().restoreProfile == "Before setup", "the second run saves Before setup again: " .. tostring(K.Store.Account().restoreProfile))
	assert(K.Profiles.Restore(), "Restore finds the second run's backup")
	assert(K.Store.Module("Layout").preset == "DPS", "Restore puts back the profile as the second run found it")
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active), Made later", "Restore leaves Edit Mode as the second run left it: " .. Layouts(state))

	-- A third run, with Edit Mode readable, saves its own layouts for the Before setup it makes, and Restore puts them back.
	assert(K.Store.DeleteProfile("Before setup"))
	SetupApply(env, K, "Healer")
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS, Made later, KstyleUI Healer (active)", "the third run writes KstyleUI Healer: " .. Layouts(state))
	assert(K.Profiles.Restore())
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active), Made later", "Restore puts back the layouts the third run saved: " .. Layouts(state))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Import: an import that shares Edit Mode saves the layouts with Before import; after that Before import is deleted,
-- an import without Edit Mode saves Before import again with none. Restore leaves Edit Mode alone.
do
	local env, K, state = Boot()
	local first = ImportWithEditMode(K)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. " (active)", "the shared import adds its Edit Mode layout: " .. Layouts(state))
	MakeLayout(state, "Made later")
	assert(K.Store.DeleteProfile("Before import"))
	ImportChat(K)
	assert(K.Store.Account().restoreProfile == "Before import", "the plain import saves Before import again")
	assert(K.Profiles.Restore(), "Restore finds the plain import's backup")
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. " (active), Made later", "Restore leaves Edit Mode as the plain import found it: " .. Layouts(state))

	-- Another shared import after deleting Before import again saves its own layouts, and Restore puts them back.
	assert(K.Store.DeleteProfile("Before import"))
	local second = ImportWithEditMode(K)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. ", Made later, KstyleUI " .. second .. " (active)", "the second shared import adds its layout: " .. Layouts(state))
	assert(K.Profiles.Restore())
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. " (active), Made later", "Restore puts back the layouts the second shared import saved: " .. Layouts(state))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Account import: it saves Before import with this character's profile, the other characters' assignments and the
-- account choices. After that Before import is deleted, a plain import from another profile saves Before import
-- again. Restore copies it into the active profile and keeps the player's other profiles and hotkeys.
do
	local env, K = Boot()
	assert(K.Store.CreateProfile("Other"))
	assert(K.Profiles.ImportAccount(assert(K.Profiles.ExportAccount())))
	assert(K.Store.DeleteProfile("Before import"))
	assert(K.Store.SetProfile("Default"))
	K.Options.Write("Chat", "size", 14)
	assert(K.Store.SetProfile("Other"))
	K.Options.Write("Chat", "size", 20)
	K.Profiles.SetHotkey(1, "Other")
	local imported = ImportChat(K)
	assert(K.Store.Account().restoreProfile == "Before import" and K.Store.ProfileName() == imported, "the plain import saves Before import again and switches to " .. imported)
	assert(K.Profiles.Restore(), "Restore finds the plain import's backup")
	assert(K.Store.ProfileName() == imported, "Restore stays on the active profile, not " .. K.Store.ProfileName())
	assert(K.Options.Read("Chat", "size") == 20, "Restore copies Other, as the plain import found it, into the active profile")
	assert(K.Store.Data().profiles.Default.Chat.size == 14, "Restore leaves Default's own Chat size")
	assert(K.Profiles.Hotkey(1) == "Other", "Restore keeps hotkey 1 on Other: " .. K.Profiles.Hotkey(1))

	-- Another account import after deleting Before import again saves its own choices, and Restore puts them back.
	assert(K.Store.SetProfile("Other") and K.Store.DeleteProfile("Before import"))
	assert(K.Profiles.ImportAccount(assert(K.Profiles.ExportAccount())))
	assert(K.Profiles.Hotkey(1) ~= "Other", "the account import points hotkey 1 at its own copy of Other")
	assert(K.Profiles.Restore())
	assert(K.Store.ProfileName() == "Other" and K.Profiles.Hotkey(1) == "Other", "Restore puts back the profile and hotkey the second account import saved")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Combat: an import that shares Edit Mode, a setup Apply and Try again each wait for combat to end before writing Edit
-- Mode. A plain import made meanwhile, under a reused or another name, becomes the restore point without layouts of its
-- own; the waiting write saves none for it, so Restore leaves Edit Mode as the write left it. First the control: with
-- nothing made meanwhile, the import's own Before import keeps the layouts its write saved.
do
	local env, K, state = Boot()
	env.SetCombat(true)
	local first = ImportWithEditMode(K)
	assert(Layouts(state) == "Mine 1 (active), Mine 2", "the shared import waits for combat to end: " .. Layouts(state))
	env.SetCombat(false)
	W.Settle(env)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. " (active)", "leaving combat adds the shared layout: " .. Layouts(state))
	assert(K.Profiles.Restore())
	assert(Layouts(state) == "Mine 1 (active), Mine 2", "with no other backup meanwhile, Restore puts back the layouts saved after combat: " .. Layouts(state))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K, state = Boot()
	env.SetCombat(true)
	local first = ImportWithEditMode(K)
	assert(K.Store.DeleteProfile("Before import"))
	ImportChat(K)
	assert(K.Store.Account().restoreProfile == "Before import", "the plain import in combat saves Before import again")
	env.SetCombat(false)
	W.Settle(env)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. " (active)", "leaving combat adds the first import's shared layout: " .. Layouts(state))
	assert(K.Profiles.Restore())
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI " .. first .. " (active)", "Restore of the plain import's Before import leaves Edit Mode alone: " .. Layouts(state))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K, state = Boot()
	K.Setup.Open()
	W.Settle(env)
	K.Setup.Go(5)
	W.Settle(env)
	env.SetCombat(true)
	W.Click(K.Setup.window.apply)
	W.Settle(env)
	assert(K.Setup.EditMode.Last().state == "waiting", "setup's Apply in combat waits to write Edit Mode")
	ImportChat(K)
	env.SetCombat(false)
	W.Settle(env)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active)", "leaving combat writes KstyleUI DPS: " .. Layouts(state))
	assert(K.Store.Account().restoreProfile == "Before import" and K.Profiles.Restore())
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active)", "Restore of the plain import's Before import leaves setup's Edit Mode write: " .. Layouts(state))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K, state = Boot()
	K.Setup.Open()
	W.Settle(env)
	K.Setup.Go(5)
	W.Settle(env)
	local read = env.C_EditMode.GetLayouts
	env.C_EditMode.GetLayouts = function() return nil end
	W.Click(K.Setup.window.apply)
	W.Settle(env)
	env.C_EditMode.GetLayouts = read
	assert(K.Setup.EditMode.Last().state == "failed", "setup's Edit Mode write fails while the layouts cannot be read")
	env.SetCombat(true)
	W.Click(K.Setup.window.retry)
	W.Settle(env)
	assert(K.Setup.EditMode.Last().state == "waiting", "Try again in combat waits to write Edit Mode")
	ImportChat(K)
	env.SetCombat(false)
	W.Settle(env)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active)", "leaving combat writes KstyleUI DPS: " .. Layouts(state))
	assert(K.Store.Account().restoreProfile == "Before import" and K.Profiles.Restore())
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active)", "Restore of the plain import's Before import leaves Try again's Edit Mode write: " .. Layouts(state))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("profiles backup reuse ok")
