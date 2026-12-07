-- Profiles.lua: the Profiles page: the active profile, character and specialization profiles, profile hotkeys and tools, and sharing as text with a review before import.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Model = ns.Model
local format = string.format
local Pages = ns.Pages
local Append, NONE, OtherProfiles, SelectLater = Pages.Append, Pages.NO_PROFILE, Pages.OtherProfiles, Pages.SelectLater

local function Notify(title, text)
	K.Widgets.Popup({ title = title, text = text })
end

local function Report(ok, err, done)
	ns.Changed()
	if ok then
		if done then
			K.Print(done)
		end
	else
		Notify(L["That did not work"], tostring(err))
	end
	return ok
end

local function AskName(title, text, initial, onName, placeholder)
	K.Widgets.Popup({
		title = title,
		text = text,
		editBox = { text = initial or "", placeholder = placeholder or L["Profile name"], maxLetters = 48 },
		buttons = {
			{ label = L["Cancel"] },
			{
				label = L["OK"], primary = true,
				onClick = function(handle)
					onName(handle:GetText())
				end,
			},
		},
	})
end

local function AllProfiles()
	local out = {}
	for _, name in ipairs(K.Store.ListProfiles()) do
		out[#out + 1] = { value = name, label = name }
	end
	return out
end

local function ShareScope()
	return Pages.shareScope == "modules" and (Pages.shareModules or {}) or Pages.shareScope or "everything"
end

local function ShareModules()
	local modules = {}
	for _, name in ipairs({ "Appearance", "Widgets", "HudStyle", "Readability" }) do
		if K.Store.Defaults(name) then modules[#modules + 1] = name end
	end
	for _, name in ipairs(K.Modules.List()) do
		if name ~= "Options" then modules[#modules + 1] = name end
	end
	return modules
end

local function Extras()
	return { specs = Pages.shareSpecs == true, editMode = Pages.shareEditMode == true, cooldowns = Pages.shareCooldowns == true }
end

function Pages.ExportProfile()
	local text, why = K.Profiles.Export(ShareScope(), Pages.includeLayout ~= false, Extras())
	if not text then
		Notify(L["Export failed"], tostring(why))
		return nil
	end
	SelectLater(K.Widgets.Popup({
		title = L["Export profile"],
		text = L["Press Ctrl+C to copy this string, then share it."],
		editBox = { text = text },
		buttons = { { label = L["Close"], primary = true } },
	}))
	return text
end

function Pages.ImportProfile(text, name, onError)
	local ok, result = K.Store.Import(text, name, Extras())
	ns.Changed()
	if ok then
		Notify(L["Profile imported"], format(L["Imported the profile as %s. This character now uses it."], tostring(result)))
	elseif onError then
		onError(result)
	else
		Notify(L["Import failed"], tostring(result))
	end
	return ok, result
end

local function OpenImport(paste, reason)
	local guide = L["Paste a profile (KSUI1:), selected settings (KSS1:) or an account backup (KSA1:)."]
	K.Widgets.Popup({ title = L["Import profile"], text = reason or guide,
		editBox = { text = paste }, buttons = {
			{ label = L["Cancel"] }, { label = L["Import"], primary = true, onClick = function(handle)
				local text = handle:GetText()
				Pages.ReviewImport(text, function(why) OpenImport(text, why) end)
			end },
		} })
end

local function ImportFailed(onError, why)
	if onError then onError(why) else Notify(L["Import failed"], tostring(why)) end
	return false, why
end

local function ConfirmImport(text, preview, choice, onError, name)
	local message = K.Store.Module("ProfileTools").backups and L["Will change: %s. A Before import backup will be saved."] or L["Will change: %s."]
	local labels = {}
	for _, module in ipairs(preview.changes) do labels[#labels + 1] = Pages.ModuleLabel(module) end
	message = format(message, #labels > 0 and table.concat(labels, ", ") or L["No changes"])
	if preview.warning then message = message .. "\n\n" .. preview.warning end
	K.Widgets.Popup({ title = L["Review import"], text = message,
		editBox = { text = name, placeholder = L["Profile name (optional)"], maxLetters = 48 }, buttons = {
			{ label = L["Cancel"] }, { label = L["Apply"], primary = true, onClick = function(handle)
				local typed = handle:GetText():match("^%s*(.-)%s*$")
				typed = typed ~= "" and typed or nil
				if not K.Profiles.Stale(preview) then return Pages.ImportProfile(preview.text, typed, onError) end
				local current, why = K.Profiles.Preview(text, choice.scope, choice.includeLayout, choice.extras)
				if not current then return ImportFailed(onError, why) end
				ConfirmImport(text, current, choice, onError, typed)
			end },
		} })
end

function Pages.ReviewImport(text, onError)
	local function Failed(why)
		return ImportFailed(onError, why)
	end
	if type(text) == "string" then text = text:match("^%s*(.-)%s*$") end
	if type(text) == "string" and text ~= "" and not text:match("^KS[AS]%d+:") and not text:match("^KSUI%d+:") then
		return Failed(L["Use a KstyleUI share starting with KSUI1:, KSS1: or KSA1:."])
	end
	if type(text) == "string" and text:match("^%s*KSA1:") then
		K.Widgets.Confirm({ title = L["Import profile"], text = K.Store.Module("ProfileTools").accountChoices
			and L["Add every profile in this string with its character and specialization choices? Its account preferences and profile hotkeys replace yours. Your other profiles stay."]
			or L["Add every profile in this string and its character choices? Your other profiles stay."],
			acceptLabel = L["Import"], onAccept = function()
				local ok, count, assignments = K.Profiles.ImportAccount(text)
				if not ok then Failed(count); return end
				ns.Changed()
				local message = format(L["Profiles imported: %d. Active profile: %s."], count, K.Store.ProfileName())
				if assignments > 0 then message = message .. "\n" .. format(L["Character assignments applied: %d."], assignments) end
				Notify(L["Profile imported"], message)
			end })
		return true
	end
	local review = K.Store.Module("ProfileTools").review
	if not review and not (type(text) == "string" and text:match("^KSS1:")) then return Pages.ImportProfile(text, nil, onError) end
	local choice = { scope = K.Options.Copy(ShareScope()), includeLayout = Pages.includeLayout ~= false, extras = Extras() }
	local preview, why = K.Profiles.Preview(text, choice.scope, choice.includeLayout, choice.extras)
	if not preview then return Failed(why) end
	if not review then return Pages.ImportProfile(preview.text, nil, onError) end
	ConfirmImport(text, preview, choice, onError)
	return true, preview
end

function Pages.ProfileItems()
	local items = {}
	local store = K.Store
	local page = "Profiles"
	local function add(item)
		item.page = page
		items[#items + 1] = item
	end
	if not store.IsLoaded() then
		add({ kind = "note", label = L["KstyleUI has not loaded its saved settings yet."] })
		return items
	end
	add({ kind = "header", level = 1, label = L["Active profile"] })
	add({
		kind = "toggle", label = L["Use a profile per specialization"],
		help = L["Switch profiles with your spec after combat; without specs, use your assigned role."],
		get = K.Specialization.Enabled, set = K.Specialization.SetEnabled,
	})
	add({ kind = "note", label = L["Every specialization starts on your current profile. Pick another profile to customize it."] })
	local function LayoutChoices()
		local choices, names = { { value = "", label = L["Profile's layout"] } }, {}
		for name in pairs(K.Profiles.Layouts()) do names[#names + 1] = name end
		table.sort(names)
		for _, name in ipairs(names) do choices[#choices + 1] = { value = name, label = name } end
		return choices
	end
	for _, choice in ipairs(K.Specialization.Choices()) do
		local key = choice.key
		add({
			kind = "dropdown", label = choice.label, options = AllProfiles,
			help = L["The profile for this specialization or assigned role. Changes wait until combat ends."],
			disableWhen = function() return not K.Specialization.Enabled() end,
			get = function() return K.Specialization.Profile(key) end,
			set = function(name) K.Specialization.Assign(key, name) end,
		})
		add({ kind = "dropdown", label = format(L["%s layout"], choice.label), options = LayoutChoices,
			help = L["Positions only. Every other setting stays with the profile. Changes wait until combat ends."],
			disableWhen = function() return not K.Specialization.Enabled() end,
			get = function() return K.Specialization.Layout(key) end,
			set = function(name) Report(K.Specialization.AssignLayout(key, name)) end })
	end
	add({ kind = "button", label = L["Save layout"], help = L["Save the current element positions under a name, then choose it for a specialization."],
		buttons = { { label = L["Save"], onClick = function()
			AskName(L["Save layout"], L["Name the layout."], "", function(name) Report(K.Profiles.SaveLayout(name)) end, L["Layout name"])
		end } } })
	add({ kind = "dropdown", label = L["Delete layout"], help = L["Specializations using a deleted layout return to their profile's layout."],
		options = function()
			local choices = LayoutChoices()
			choices[1].label = L["Saved layouts"]
			return choices
		end, get = function() return "" end,
		set = function(name)
			if name == "" then return end
			K.Widgets.Confirm({ title = L["Delete layout"], text = format(L["Delete the saved layout %s?"], name),
				acceptLabel = L["Delete"], onAccept = function() Report(K.Profiles.DeleteLayout(name)) end })
		end })
	add({
		kind = "dropdown", label = L["Profile"], help = L["The profile this character uses."], options = AllProfiles,
		get = store.ProfileName,
		set = function(name)
			Report(store.SetProfile(name))
		end,
	})
	add({
		kind = "button", label = L["New profile"], help = L["Creates a profile with the default settings and switches to it."],
		buttons = { {
			label = L["New"],
			onClick = function()
				AskName(L["New profile"], L["Name the new profile."], "", function(name)
					local ok, result = store.CreateProfile(name)
					if Report(ok, result) then
						Report(store.SetProfile(result))
					end
				end)
			end,
		} },
	})
	add({ kind = "dropdown", label = L["New profile from a preset"], help = L["Creates a profile from a role and HUD style preset, then switches to it."],
		options = function()
			local choices = K.Profiles.Presets()
			table.insert(choices, 1, { value = NONE, label = L["Choose a preset."] })
			return choices
		end, get = function() return NONE end,
		set = function(preset)
			if preset == NONE then return end
			local label = preset
			for _, choice in ipairs(K.Profiles.Presets()) do if choice.value == preset then label = choice.label end end
			AskName(L["New profile"], L["Name the new profile."], label, function(name) Report(K.Profiles.FromPreset(preset, name)) end)
		end })
	add({
		kind = "dropdown", label = L["Copy from"], help = L["Copies another profile's settings and layout into this one."],
		options = OtherProfiles(L["Choose a profile"]),
		get = function()
			return NONE
		end,
		set = function(name)
			if name == NONE then
				return
			end
			K.Widgets.Confirm({
				title = L["Copy profile"],
				text = format(L["Copy %s into %s? This replaces its settings and layout."], name, tostring(store.ProfileName())),
				acceptLabel = L["Copy"],
				onAccept = function()
					Report(store.CopyProfile(name, store.ProfileName()))
				end,
			})
		end,
	})
	add({
		kind = "button", label = L["Rename"], help = L["Renames the active profile."],
		buttons = { {
			label = L["Rename"],
			onClick = function()
				AskName(L["Rename profile"], L["Choose a new name for the active profile."], store.ProfileName(), function(name)
					Report(store.RenameProfile(store.ProfileName(), name))
				end)
			end,
		} },
	})
	add({
		kind = "dropdown", label = L["Delete"], help = L["Deletes another profile. The active one cannot be deleted."],
		options = OtherProfiles(L["Choose a profile"]),
		get = function()
			return NONE
		end,
		set = function(name)
			if name == NONE then
				return
			end
			K.Widgets.Confirm({
				title = L["Delete profile"],
				text = format(L["Delete the profile %s? This cannot be undone."], name),
				acceptLabel = L["Delete"],
				onAccept = function()
					Report(store.DeleteProfile(name))
				end,
			})
		end,
	})
	add({
		kind = "button", label = L["Reset profile"], help = L["Puts every setting and position of this profile back to the defaults."],
		buttons = { {
			label = L["Reset"],
			onClick = function()
				K.Widgets.Confirm({
					title = L["Reset profile"],
					text = format(store.Module("ProfileTools").backups and L["Reset %s to the defaults? A Before reset backup will be saved."] or L["Reset %s to the defaults? This cannot be undone."], tostring(store.ProfileName())),
					acceptLabel = L["Reset"],
					onAccept = function()
						Report(store.ResetProfile())
					end,
				})
			end,
		} },
	})
	Append(items, Model.SchemaItems("ProfileTools", K.Options.Get("ProfileTools"), "Profiles"))
	add({ kind = "header", level = 1, label = L["Share"] })
	local scopes = { { value = "everything", label = L["Everything"] }, { value = "layout", label = L["Layout only"] },
		{ value = "modules", label = L["Selected modules"] } }
	for _, name in ipairs(ShareModules()) do
		scopes[#scopes + 1] = { value = name, label = Pages.ModuleLabel(name) }
	end
	if K.Store.Module("ProfileTools").review then
	add({ kind = "dropdown", label = L["Share scope"], help = L["Share everything, a layout, or selected modules; imports keep the other settings."], options = scopes,
		get = function() return Pages.shareScope or "everything" end, set = function(value) Pages.shareScope = value end })
	if Pages.shareScope == "modules" then
		Pages.shareModules = Pages.shareModules or {}
		add({ kind = "button", label = L["Selected modules"], buttons = {
			{ label = L["Select all"], onClick = function()
				for _, name in ipairs(ShareModules()) do Pages.shareModules[name] = true end
			end },
			{ label = L["Clear"], onClick = function() Pages.shareModules = {} end },
		} })
		for _, name in ipairs(ShareModules()) do
			local module = name
			add({ kind = "toggle", label = Pages.ModuleLabel(module), help = L["Include this module when sharing selected modules."],
				get = function() return Pages.shareModules[module] == true end,
				set = function(on) Pages.shareModules[module] = on end })
		end
	end
	end
	if K.Store.Module("ProfileTools").review then
	add({ kind = "toggle", label = L["Include layout"], help = L["Share element positions and saved layouts with the profile. Off shares settings only."],
		get = function() return Pages.includeLayout ~= false end, set = function(value) Pages.includeLayout = value end,
		disableWhen = function() return Pages.shareScope ~= nil and Pages.shareScope ~= "everything" and Pages.shareScope ~= "modules" end })
	add({ kind = "toggle", label = L["Include specialization assignments"], help = L["Shares which specializations use this profile; imports assign them again."],
		get = function() return Pages.shareSpecs == true end, set = function(value) Pages.shareSpecs = value end })
	add({ kind = "toggle", label = L["Include cooldowns per specialization"], help = L["Shares each specialization's cooldown spells; imports give each its own copy of the profile."],
		get = function() return Pages.shareCooldowns == true end, set = function(value) Pages.shareCooldowns = value end })
	add({ kind = "toggle", label = L["Include Edit Mode layout"], help = L["Shares your active Edit Mode layout; imports add it after combat and switch to it."],
		get = function() return Pages.shareEditMode == true end, set = function(value) Pages.shareEditMode = value end })
	end
	if K.Store.Module("ProfileTools").backups then
	add({ kind = "button", label = L["Restore backup"], help = K.Store.Account().restoreProfile or L["No backup is available."],
		disabled = K.Store.Account().restoreProfile == nil, buttons = { { label = L["Restore"], onClick = function() Report(K.Profiles.Restore()) end } } })
	end
	add({
		kind = "button", label = L["Export"], help = L["Shows this profile as a string you can copy and share."],
		buttons = { { label = L["Export"], onClick = Pages.ExportProfile } },
	})
	add({ kind = "button", label = L["Export every profile"], help = L["Shows all your profiles, character and specialization choices, account preferences and profile hotkeys as one string to copy."],
		buttons = { { label = L["Export"], onClick = function()
			local text, why = K.Profiles.ExportAccount()
			if not text then return Notify(L["Export failed"], tostring(why)) end
			SelectLater(K.Widgets.Popup({ title = L["Export every profile"], text = L["Press Ctrl+C to copy this string, then share it."],
				editBox = { text = text }, buttons = { { label = L["Close"], primary = true } } }))
		end } } })
	add({
		kind = "button", label = L["Import"], help = L["Import a shared profile, selected settings or an account backup."],
		buttons = { {
			label = L["Import"],
			onClick = function() OpenImport() end,
		} },
	})
	add({ kind = "header", level = 1, label = L["Profile hotkeys"] })
	add({ kind = "note", label = L["Bind each hotkey under KstyleUI in the game's Key Bindings; it switches after combat."] })
	for i = 1, K.Profiles.HOTKEYS do
		local binding = type(GetBindingKey) == "function" and GetBindingKey("CLICK KstyleUI_Profile" .. i .. ":LeftButton")
		add({ kind = "dropdown", label = format(L["Switch to profile hotkey %d"], i), help = type(binding) == "string" and binding or L["Not bound"],
			options = function()
				local choices = AllProfiles()
				table.insert(choices, 1, { value = NONE, label = L["None"] })
				return choices
			end, get = function() return K.Profiles.Hotkey(i) end, set = function(name) K.Profiles.SetHotkey(i, name); ns.Changed() end })
	end
	add({ kind = "header", level = 1, label = L["Characters"] })
	local characters = store.Characters()
	local keys = {}
	for key in pairs(characters) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	local me = store.CharacterKey and store.CharacterKey()
	for _, key in ipairs(keys) do
		add({
			kind = "dropdown", label = key,
			help = key == me and L["This character. Choosing a profile switches to it now."] or L["Switches at that character's next login."],
			options = AllProfiles,
			get = function()
				return store.Characters()[key]
			end,
			set = function(name)
				Report(store.AssignCharacter(key, name))
			end,
		})
	end
	return items
end
