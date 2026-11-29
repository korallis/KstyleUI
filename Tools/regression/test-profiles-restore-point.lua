-- test-profiles-restore-point.lua: after a player deletes or renames the recovery backup profile, Restore backup never fails with "There is no profile named ..." and never copies a profile made by hand under the backup's name over the active profile; a renamed backup stays the restore point with its Edit Mode layouts and account import choices; after an account import, Restore puts this character, the other characters, hotkeys and specialization choices back on their profiles under the names they were renamed to; and saved data that names a backup that is gone loads with no restore point.
local O = dofile("Tools/regression/options_env.lua")
local Fake = dofile("Tools/regression/editmode_fake.lua")
local W = O.W

-- A player with two Edit Mode layouts of their own, the first active: index 3, after Edit Mode's two presets.
local function Boot(saved)
	local state = { saved = {}, active = 3 }
	for i = 1, 2 do state.saved[i] = { layoutName = "Mine " .. i, layoutType = Fake.ACCOUNT, systems = Fake.Modern().systems } end
	local env, K, ns = O.New({ saved = saved, setup = function(e) Fake.Install(e, state) end })
	return env, K, ns, state
end

-- The Profiles page's Restore backup row, as the settings window builds it now.
local function RestoreRow(ns)
	local items = ns.Model.PageItems(ns.Pages.Find(ns.Pages.List(), "Profiles"))
	return assert(O.Find(items, function(item) return item.label == "Restore backup" end), "Profiles shows Restore backup")
end

-- The Restore backup row the open settings window draws now: its help text and whether its button can be pressed.
local function DrawnRestoreRow(env, ns)
	env.RunTimers()
	W.Settle(env)
	local _, index = O.Find(ns.Window.State().items, function(item) return item.label == "Restore backup" end)
	ns.Window.Parts().content:ScrollToIndex(assert(index, "the open Profiles page lists Restore backup"), true, "TOP")
	W.Settle(env)
	for _, row in ipairs(ns.Window.Parts().content.rows) do
		if row:IsShown() and row.item and row.item.label == "Restore backup" then return row.help:GetText(), row.controls.button.buttons[1]:IsEnabled() end
	end
	error("the open Profiles page draws no Restore backup row")
end

local function Layouts(state)
	local out = {}
	for i, layout in ipairs(state.saved) do out[#out + 1] = layout.layoutName .. (state.active == i + 2 and " (active)" or "") end
	return table.concat(out, ", ")
end

-- Profiles > New profile, then the player switches to it, sets its outline and switches back.
local function HandMade(K, name, outline)
	local back = K.Store.ProfileName()
	assert(K.Store.CreateProfile(name))
	assert(K.Store.SetProfile(name))
	K.Options.Write("Appearance", "outline", outline)
	assert(K.Store.SetProfile(back))
end

-- Profiles > Rename works on the active profile, so the player switches to the profile first.
local function Rename(K, from, to)
	local back = K.Store.ProfileName()
	assert(K.Store.SetProfile(from) and K.Store.RenameProfile(from, to) and K.Store.SetProfile(back))
end

-- Deleted: Reset saves Before reset; deleting another profile keeps it as the restore point. With Profiles open,
-- /kstyle profile delete Before reset leaves none: the open page's Restore backup turns off at once, and a profile
-- made by hand under that name later is never restored.
do
	local env, K, ns = Boot()
	K.Options.Write("Appearance", "outline", "OUTLINE")
	assert(K.Store.ResetProfile())
	K.Options.Write("Appearance", "outline", "THICKOUTLINE")
	assert(K.Store.CreateProfile("Spare") and K.Store.DeleteProfile("Spare"))
	assert(K.Options.Open("Profiles"))
	local help, enabled = DrawnRestoreRow(env, ns)
	assert(help == "Before reset" and enabled, "deleting another profile keeps Before reset as the restore point: " .. tostring(help))
	env.SlashCmdList.KSTYLE("profile delete Before reset")
	assert(not K.Store.Data().profiles["Before reset"], "the chat command deletes Before reset")
	help, enabled = DrawnRestoreRow(env, ns)
	assert(help == "No backup is available." and not enabled, "the open Restore backup row turns off once its backup is deleted: " .. tostring(help))
	local ok, why = K.Profiles.Restore()
	assert(ok == false and why == "No backup is available.", "Restore says there is no backup, not: " .. tostring(why))
	assert(K.Options.Read("Appearance", "outline") == "THICKOUTLINE", "Restore leaves the active profile alone")
	HandMade(K, "Before reset", "SHADOW")
	assert(RestoreRow(ns).disabled, "a hand-made Before reset is not a backup")
	ok, why = K.Profiles.Restore()
	assert(ok == false and why == "No backup is available.", "Restore refuses the hand-made Before reset: " .. tostring(why))
	assert(K.Options.Read("Appearance", "outline") == "THICKOUTLINE", "the hand-made profile's outline is not copied over the active profile")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Renamed: setup's Before setup, renamed Old look, stays the restore point. Restore copies it into the active profile
-- and puts back the Edit Mode layouts saved with it; a hand-made Before setup made afterwards is never used.
do
	local env, K, ns, state = Boot()
	K.Options.Write("Appearance", "outline", "OUTLINE")
	K.Setup.Open()
	W.Settle(env)
	K.Setup.Go(5)
	W.Settle(env)
	W.Click(K.Setup.window.apply)
	W.Settle(env)
	W.Click(K.Setup.window.later)
	W.Settle(env)
	assert(Layouts(state) == "Mine 1, Mine 2, KstyleUI DPS (active)", "setup writes KstyleUI DPS: " .. Layouts(state))
	K.Options.Write("Appearance", "outline", "THICKOUTLINE")
	Rename(K, "Before setup", "Old look")
	local row = RestoreRow(ns)
	assert(row.help == "Old look" and not row.disabled, "Restore backup names the renamed backup: " .. tostring(row.help))
	HandMade(K, "Before setup", "SHADOW")
	assert(K.Profiles.Restore(), "Restore uses the renamed backup")
	assert(K.Store.ProfileName() == "Default" and K.Options.Read("Appearance", "outline") == "OUTLINE", "Restore copies Old look into the active profile: " .. tostring(K.Options.Read("Appearance", "outline")))
	assert(Layouts(state) == "Mine 1 (active), Mine 2", "Restore puts back the Edit Mode layouts saved with the renamed backup: " .. Layouts(state))
	assert(K.Store.Data().profiles["Before setup"].Appearance.outline == "SHADOW", "the hand-made Before setup keeps its own outline")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Renamed after an account import: Restore still puts back this character's profile and the hotkeys the import changed.
do
	local env, K = Boot()
	assert(K.Store.CreateProfile("Other") and K.Store.SetProfile("Other"))
	K.Profiles.SetHotkey(1, "Other")
	assert(K.Profiles.ImportAccount(assert(K.Profiles.ExportAccount())))
	assert(K.Store.ProfileName() ~= "Other" and K.Profiles.Hotkey(1) ~= "Other", "the account import moves this character and hotkey 1 to its copies")
	Rename(K, "Before import", "Before my import")
	assert(K.Profiles.Restore(), "Restore uses the renamed Before import")
	assert(K.Store.ProfileName() == "Other" and K.Profiles.Hotkey(1) == "Other", "Restore puts back the profile and hotkey the account import changed")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Profiles renamed after an account import: Restore puts this character, the other characters, hotkey 1 and the
-- specialization choice back on the profiles they used before under their new names, never on a profile made by hand
-- under an old name. This character's Other is renamed twice, to Main; the alt's AltLook becomes AltMine; Tanking,
-- which the specialization choice names, becomes Tank look.
do
	local saved = { version = 1, profiles = { Default = {}, AltLook = { Appearance = { outline = "SHADOW" } } }, characters = { ["Realm-Alt"] = "AltLook" } }
	local env, K = Boot(saved)
	assert(K.Store.CreateProfile("Tanking") and K.Store.CreateProfile("Other") and K.Store.SetProfile("Other"))
	K.Options.Write("Appearance", "outline", "OUTLINE")
	K.Profiles.SetHotkey(1, "Other")
	assert(K.Specialization.Assign("role:TANK", "Tanking"))
	assert(K.Profiles.ImportAccount(assert(K.Profiles.ExportAccount())))
	local imported, alt = K.Store.ProfileName(), K.Store.Data().characters["Realm-Alt"]
	assert(imported ~= "Other" and alt ~= "AltLook", "the account import moves this character and the alt to its copies: " .. imported .. ", " .. tostring(alt))
	K.Options.Write("Appearance", "outline", "THICKOUTLINE")
	Rename(K, "Other", "Mine")
	Rename(K, "Mine", "Main")
	Rename(K, "AltLook", "AltMine")
	Rename(K, "Tanking", "Tank look")
	HandMade(K, "Other", "SHADOW")
	assert(K.Profiles.Restore(), "Restore after the renames")
	env.RunTimers()
	assert(K.Store.ProfileName() == "Main" and K.Options.Read("Appearance", "outline") == "OUTLINE", "Restore puts this character on Main with its outline from before the import: " .. K.Store.ProfileName())
	assert(K.Store.Data().profiles[imported].Appearance.outline == "THICKOUTLINE", "the imported copy keeps the outline set on it after the import")
	assert(K.Store.Data().profiles.Other.Appearance.outline == "SHADOW", "the hand-made Other keeps its own outline")
	assert(K.Store.Data().characters["Realm-Alt"] == "AltMine", "Restore puts the alt back on AltMine: " .. tostring(K.Store.Data().characters["Realm-Alt"]))
	assert(K.Profiles.Hotkey(1) == "Main", "Restore puts hotkey 1 back on Main: " .. K.Profiles.Hotkey(1))
	assert(K.Specialization.Profile("role:TANK") == "Tank look", "Restore puts the specialization choice back on Tank look: " .. K.Specialization.Profile("role:TANK"))
	assert(K.Store.SetProfile("Default"))
	env.KstyleUI_Profile1:GetScript("OnClick")(env.KstyleUI_Profile1)
	env.RunTimers()
	assert(K.Store.ProfileName() == "Main", "hotkey 1 switches to Main: " .. K.Store.ProfileName())
	assert(#env._errors == 0, tostring(env._errors[1]))

	-- The alt's next login reads the saved settings Restore left.
	local function Copy(value)
		if type(value) ~= "table" then return value end
		local out = {}
		for key, field in pairs(value) do out[key] = Copy(field) end
		return out
	end
	local altEnv, altK = O.New({ saved = Copy(env.KstyleUIDB), player = "Alt" })
	assert(altK.Store.CharacterKey() == "Realm-Alt" and altK.Store.ProfileName() == "AltMine", "the alt logs in on AltMine: " .. altK.Store.ProfileName())
	assert(altK.Options.Read("Appearance", "outline") == "SHADOW", "the alt keeps AltLook's outline under its new name")
	assert(not altK.Store.Data().profiles.AltLook, "the alt's login makes no empty profile under the old name")
	assert(#altEnv._errors == 0, tostring(altEnv._errors[1]))
end

-- Saved data that names a backup deleted by an earlier version loads with no restore point, so a profile made by hand
-- under that name later is never restored.
do
	local env, K, ns = Boot({ version = 1, profiles = { Default = { Appearance = { outline = "THICKOUTLINE" } } }, account = { restoreProfile = "Before setup" } })
	assert(K.Store.Account().restoreProfile == nil, "loading the saved settings forgets a backup that is gone")
	assert(RestoreRow(ns).disabled, "Restore backup is off")
	HandMade(K, "Before setup", "SHADOW")
	local ok, why = K.Profiles.Restore()
	assert(ok == false and why == "No backup is available.", "Restore refuses the hand-made Before setup: " .. tostring(why))
	assert(K.Options.Read("Appearance", "outline") == "THICKOUTLINE", "the hand-made profile's outline is not copied over the active profile")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("profiles restore point ok")
