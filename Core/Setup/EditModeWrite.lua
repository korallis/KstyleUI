-- EditModeWrite.lua: Apply's Edit Mode writer: it copies the active Edit Mode layout into a "KstyleUI <layout>" account layout and writes the places EditMode.lua works out into it, leaving a row the player moved where they put it, and again on a HUD style switch or a change in the game's UI scale while they stand where Apply put them, saves the layouts and activates that one, out of combat, and keeps the result for the setup summary.
local _, ns = ...

local Setup = ns.Setup
local Layouts = Setup.Layouts
local EditMode = Setup.EditMode
local L = ns.L

local OWNER = "Setup"
local PREFIX = "KstyleUI "
local STAMPS = "editModeRows"
local abs = math.abs
local Places, Rows, Factor = EditMode.Places, EditMode.Rows, EditMode.Factor
local queued

local function log(message)
	ns.DevTest.Log(OWNER, message)
end

local function IsTable(value)
	return type(value) == "table"
end

local function Fn(holder, name)
	return IsTable(holder) and type(holder[name]) == "function"
end

local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = Copy(v)
	end
	return out
end

local function FindSystem(layout, system, index)
	for _, entry in ipairs(IsTable(layout.systems) and layout.systems or {}) do
		if IsTable(entry) and entry.system == system then
			if index ~= nil and entry.systemIndex == index then
				return entry
			elseif index == nil and (entry.systemIndex == nil or entry.systemIndex == 1) then
				return entry
			end
		end
	end
end

local function SetSetting(entry, setting, value)
	if not IsTable(entry.settings) then
		entry.settings = {}
	end
	for _, info in ipairs(entry.settings) do
		if IsTable(info) and info.setting == setting then
			info.value = value
			return
		end
	end
	entry.settings[#entry.settings + 1] = { setting = setting, value = value }
end

local function Place(layout, place)
	local entry = FindSystem(layout, place.system, place.index)
	if not entry then
		log("Edit Mode: the layout has no " .. place.label .. " system; it stays where Edit Mode puts it")
		return false
	end
	entry.anchorInfo = { point = place.point or "TOPLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT", offsetX = place.x + ns.Scale.Origin() * Factor(), offsetY = place.y }
	entry.anchorInfo2 = nil
	entry.isInDefaultPosition = false
	for setting, value in pairs(place.settings) do
		SetSetting(entry, setting, value)
	end
	return true
end

local function Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in pairs(a) do
		if not Same(value, b[key]) then
			return false
		end
	end
	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end
	return true
end

local function Stamps(create)
	local store = ns.Store
	local account = store and store.IsLoaded() and store.Account()
	if not IsTable(account) then
		return nil
	end
	if create and not IsTable(account[STAMPS]) then
		account[STAMPS] = {}
	end
	return IsTable(account[STAMPS]) and account[STAMPS] or nil
end

local function Owned(layout, place)
	local entry = FindSystem(layout, place.system, place.index)
	if not entry or entry.isInDefaultPosition == true then
		return true
	end
	local stamps = Stamps()
	local stamp = stamps and IsTable(stamps[layout.layoutName]) and stamps[layout.layoutName][place.stamp or place.index]
	local a = entry.anchorInfo
	if not (IsTable(stamp) and IsTable(stamp.settings) and IsTable(a) and type(a.offsetX) == "number" and type(a.offsetY) == "number") then
		return false
	end
	if not (a.point == stamp.point and a.relativeTo == "UIParent" and a.relativePoint == "BOTTOMLEFT" and abs(a.offsetX - stamp.x) < 0.01 and abs(a.offsetY - stamp.y) < 0.01) then
		return false
	end
	local values = {}
	for _, info in ipairs(IsTable(entry.settings) and entry.settings or {}) do
		if IsTable(info) then
			values[info.setting] = info.value
		end
	end
	for setting, value in pairs(stamp.settings) do
		if values[setting] ~= value then
			return false
		end
	end
	return true
end

local function PlaceRow(layout, place)
	if not Owned(layout, place) then
		log("Edit Mode: " .. place.label .. " stay where you put them in " .. tostring(layout.layoutName))
		return false
	end
	return Place(layout, place)
end

local function Remember(layout, places)
	local stamps = Stamps(true)
	if not stamps then
		return
	end
	local mine = IsTable(stamps[layout.layoutName]) and stamps[layout.layoutName] or {}
	stamps[layout.layoutName] = mine
	for _, place in ipairs(places) do
		local a = FindSystem(layout, place.system, place.index).anchorInfo
		local settings = {}
		for setting, value in pairs(place.settings) do
			settings[setting] = value
		end
		mine[place.stamp or place.index] = { point = a.point, x = a.offsetX, y = a.offsetY, settings = settings }
	end
end

local function MaxLayouts()
	local consts = IsTable(Constants) and Constants.EditModeConsts
	local value = IsTable(consts) and consts.EditModeMaxLayoutsPerType
	return type(value) == "number" and value or nil
end

local function Target(all, presets, layoutName, active, replace)
	if not ns.Store.Module("Setup").replaceLayout then replace = nil end
	local types = Enum.EditModeLayoutType
	local lastAccount, accounts = nil, 0
	for i = presets + 1, #all do
		local layout = all[i]
		if IsTable(layout) and layout.layoutName == layoutName and layout.layoutType ~= types.Preset then
			return i
		end
		if IsTable(layout) and layout.layoutType == types.Account then
			lastAccount, accounts = i, accounts + 1
		end
	end
	local limit = MaxLayouts()
	if limit and accounts >= limit then
		for i = presets + 1, #all do
			if all[i].layoutType == types.Account and all[i].layoutName == replace then
				all[i].layoutName = layoutName
				return i
			end
		end
		return nil, "every one of the " .. limit .. " account layouts is taken", ns.Store.Module("Setup").replaceLayout and L["All account layouts are in use. Choose Replace this one, then Apply."] or L["All %d account layouts are in use. Delete one in Edit Mode, then try again."]:format(limit), true
	end
	if Fn(C_EditMode, "IsValidLayoutName") then
		local ok, valid = pcall(C_EditMode.IsValidLayoutName, layoutName)
		if not ok or valid ~= true then
			return nil, "Edit Mode refused the name " .. layoutName, L["Edit Mode refused the layout's name."]
		end
	end
	local base = all[active]
	if not IsTable(base) or not IsTable(base.systems) then
		return nil, "the active Edit Mode layout could not be read", L["Edit Mode's active layout could not be read."]
	end
	local layout = Copy(base)
	layout.layoutName, layout.layoutType, layout.layoutIndex = layoutName, types.Account, nil
	local index = (lastAccount or presets) + 1
	table.insert(all, index, layout)
	return index
end

local NOTE = {
	buffs = L["%d tracked buffs don't fit beside your frames (%d would), so they stay where they were."],
	bars = L["%d tracked bars don't fit beside your frames (%d would), so they stay where they were."],
	essential = L["%d essential cooldowns don't fit beside your frames (%d would), so they stay where they were."],
	utility = L["%d utility cooldowns don't fit beside your frames (%d would), so they stay where they were."],
}
local STEP = L["Untrack some in the Cooldown Manager and press Try again, or move them in Edit Mode."]

local last = { state = "none", notes = {} }

function EditMode.Note(note)
	return NOTE[note.group]:format(note.count, note.fits)
end

function EditMode.Step()
	return STEP
end

function EditMode.Last()
	return last
end

local function Light()
	return ns.Store.IsLoaded() and ns.Store.Module("Setup").light == true
end

function EditMode.Current(name)
	local layout = ns.Layout
	return not (layout and type(layout.Setting) == "function") or layout.Setting("preset") == name
end

function EditMode.Forget()
	last = { state = "none", notes = {} }
end

local epoch, restoring, held = 0, false, false

function EditMode.Epoch(asked)
	return not (restoring and not asked or held or Light()) and epoch
end

function EditMode.Hold(on)
	if not on then
		held = false
		return
	end
	local mine = {}
	held = mine
	C_Timer.After(0, function()
		if held == mine then held = false end
	end)
end

function EditMode.Restoring()
	if not Light() then return end
	restoring = true
	C_Timer.After(0, function()
		ns.Combat.Queue(function() restoring = false end)
	end)
end

function EditMode.Cancel()
	epoch, queued = epoch + 1, false
end

function EditMode.Queue(fn, at)
	if at == nil then at = EditMode.Epoch() end
	if not at then return end
	ns.Combat.Queue(function()
		if at == epoch then fn() end
	end)
end

function EditMode.Waiting(name)
	last = { state = "waiting", name = name, layout = PREFIX .. name, notes = {} }
end

local function Tell(notes)
	for _, note in ipairs(notes) do
		local line = EditMode.Note(note) .. " " .. STEP
		log("Edit Mode: " .. line)
		ns.Print(line)
	end
end

local function Fail(name, reason, why, full)
	log("Edit Mode: " .. reason .. "; the quest tracker keeps the story hint")
	ns.Print(L["Edit Mode did not take the KstyleUI layout. Open /kstyle setup and press Try again on its summary."])
	last = { state = "failed", name = name, layout = PREFIX .. name, reason = reason, why = why or L["Edit Mode could not save the layout."], full = full, notes = {} }
	return false
end

local function Read()
	if not EditMode.Available() then
		return nil, "C_EditMode is missing on this client", L["This client has no Edit Mode layouts."]
	end
	local ok, info = pcall(C_EditMode.GetLayouts)
	if not ok or not IsTable(info) or not IsTable(info.layouts) then
		return nil, "C_EditMode.GetLayouts gave nothing usable", L["Edit Mode's layouts could not be read."]
	end
	local copied, presetList = pcall(EditModePresetLayoutManager.GetCopyOfPresetLayouts, EditModePresetLayoutManager)
	if not copied or not IsTable(presetList) then
		return nil, "the preset layouts could not be read", L["Edit Mode's layouts could not be read."]
	end
	local all = {}
	for i, layout in ipairs(presetList) do
		all[i] = layout
	end
	for _, layout in ipairs(info.layouts) do
		all[#all + 1] = layout
	end
	return all, #presetList, type(info.activeLayout) == "number" and info.activeLayout or 1
end

function EditMode.Write(name, story, replace, keep, backup)
	if Light() then
		EditMode.Forget()
		return false
	end
	local all, presets, active = Read()
	if not all then
		return Fail(name, presets, active)
	end
	local layoutName = PREFIX .. name
	local account = ns.Store.Account()
	local kept = keep and account.editModeBackup
	if ns.Store.Module("ProfileTools").backups and backup and backup == ns.Profiles.RestorePoint() and not (kept and kept.profile == account.restoreProfile) then
		account.editModeBackup = { name = L["Before setup"], profile = account.restoreProfile, layouts = Copy(all), activeLayout = active }
	end
	local index, reason, why, full = Target(all, presets, layoutName, active, replace)
	if not index then
		return Fail(name, reason, why, full)
	end
	local placed, notes, rows = {}, {}, {}
	local viewer = Enum.EditModeSystem.CooldownViewer
	for _, place in ipairs(Places(name, story, notes)) do
		if place.row or place.stamp == "durability" then
			if PlaceRow(all[index], place) then
				placed[#placed + 1] = place.label
				rows[#rows + 1] = place
			end
		elseif Place(all[index], place) then
			placed[#placed + 1] = place.label
			if place.system == viewer or place.stamp then
				rows[#rows + 1] = place
			end
		end
	end
	local saved, err = pcall(C_EditMode.SaveLayouts, { layouts = all, activeLayout = index })
	if not saved then
		return Fail(name, "C_EditMode.SaveLayouts failed (" .. tostring(err) .. ")")
	end
	Remember(all[index], rows)
	local activated, refusal = pcall(C_EditMode.SetActiveLayout, index)
	if not activated then
		log("Edit Mode: SetActiveLayout failed (" .. tostring(refusal) .. "); pick " .. layoutName .. " in Edit Mode")
	end
	if not activated then
		last = { state = "failed", name = name, layout = layoutName, reason = "SetActiveLayout failed", why = L["Edit Mode saved it but did not switch to it. Try again, or pick it in Edit Mode."], notes = notes }
		Tell(notes)
		return true
	end
	log("Edit Mode: wrote " .. layoutName .. " with " .. (#placed > 0 and table.concat(placed, ", ") or "nothing") .. " placed, and made it active")
	last = { state = "written", name = name, layout = layoutName, notes = notes }
	Tell(notes)
	return true
end

local function Own(all, active)
	local layout = all[active]
	local layoutName = IsTable(layout) and layout.layoutType ~= Enum.EditModeLayoutType.Preset and layout.layoutName
	local name = type(layoutName) == "string" and layoutName:sub(1, #PREFIX) == PREFIX and layoutName:sub(#PREFIX + 1)
	if name and Layouts.Get(name) and IsTable(layout.systems) then
		return name, layout, layoutName
	end
end

function EditMode.Replacements()
	local all, presets = Read()
	local choices, count = { { value = "", label = L["Replace this one"] } }, 0
	if all then
		for i = presets + 1, #all do
			local layout = all[i]
			if layout.layoutType == Enum.EditModeLayoutType.Account then
				count = count + 1
				choices[#choices + 1] = { value = layout.layoutName, label = layout.layoutName }
			end
		end
	end
	local limit = all and MaxLayouts()
	return choices, limit ~= nil and count >= limit, limit ~= nil
end

function EditMode.ActiveName()
	local all, _, active = Read()
	return all and (Own(all, active)) or nil
end

local function WriteRows()
	queued = false
	if Light() then
		return false
	end
	local all, reason, active = Read()
	if not all then
		log("Edit Mode: Blizzard's essential and utility cooldowns stay where Edit Mode puts them (" .. tostring(reason) .. ")")
		return false
	end
	local name, layout, layoutName = Own(all, active)
	if not name then
		log("Edit Mode: the active layout is not one KstyleUI wrote, so Blizzard's essential and utility cooldowns stay where it puts them")
		return false
	end
	if not EditMode.Current(name) then
		log("Edit Mode: " .. layoutName .. " is not the preset's layout now, so Blizzard's essential and utility cooldowns stay where it puts them")
		return false
	end
	local rw, rh = Setup.RootSize()
	local rows, changed = {}, false
	for _, place in ipairs(Rows(name, Factor(), rw, rh, {})) do
		local before = Copy(FindSystem(layout, place.system, place.index))
		if PlaceRow(layout, place) then
			rows[#rows + 1] = place
			changed = changed or not Same(before, FindSystem(layout, place.system, place.index))
		end
	end
	if not changed then
		return false
	end
	local saved, err = pcall(C_EditMode.SaveLayouts, { layouts = all, activeLayout = active })
	if not saved then
		log("Edit Mode: C_EditMode.SaveLayouts failed (" .. tostring(err) .. "); Blizzard's essential and utility cooldowns stay where they were")
		return false
	end
	Remember(layout, rows)
	local activated, refusal = pcall(C_EditMode.SetActiveLayout, active)
	if not activated then
		log("Edit Mode: SetActiveLayout failed (" .. tostring(refusal) .. "); the rows move at the next reload")
	end
	local labels = {}
	for i, place in ipairs(rows) do
		labels[i] = place.label
	end
	log("Edit Mode: placed " .. table.concat(labels, ", ") .. " on KstyleUI's own rows in " .. layoutName)
	return true
end

local function Mine(layout, place)
	local stamps = Stamps()
	local stamp = stamps and IsTable(stamps[layout.layoutName]) and stamps[layout.layoutName][place.index]
	return stamp == nil or Owned(layout, place)
end

function EditMode.Restyle(name, story, stamped)
	if Light() or not EditMode.Current(name) then
		return false
	end
	local all, _, active = Read()
	if not all or Own(all, active) ~= name then
		return false
	end
	local layout, viewer, moved = all[active], Enum.EditModeSystem.CooldownViewer, {}
	for _, place in ipairs(Places(name, story, {})) do
		local ours
		if place.system == viewer and not stamped then
			ours = Mine(layout, place)
		else
			ours = (place.system == viewer or place.stamp ~= nil) and Owned(layout, place)
		end
		local entry = ours and FindSystem(layout, place.system, place.index)
		local was = entry and Copy(entry)
		if entry and Place(layout, place) and not Same(was, entry) then
			moved[#moved + 1] = place
		end
	end
	if #moved == 0 then
		return false
	end
	local saved, err = pcall(C_EditMode.SaveLayouts, { layouts = all, activeLayout = active })
	if not saved then
		log("Edit Mode: C_EditMode.SaveLayouts failed (" .. tostring(err) .. "); Blizzard's cooldown viewers keep their places")
		return false
	end
	Remember(layout, moved)
	local activated, refusal = pcall(C_EditMode.SetActiveLayout, active)
	if not activated then
		log("Edit Mode: SetActiveLayout failed (" .. tostring(refusal) .. "); the viewers move at the next reload")
	end
	local labels = {}
	for i, place in ipairs(moved) do
		labels[i] = place.label
	end
	log("Edit Mode: placed " .. table.concat(labels, ", ") .. " for the HUD style in " .. layout.layoutName)
	return true
end

function EditMode.PlaceRows()
	local at = EditMode.Epoch()
	if queued or not at then
		return
	end
	queued = true
	local function Write()
		EditMode.Queue(WriteRows, at)
	end
	if C_Timer and type(C_Timer.After) == "function" then
		C_Timer.After(0, Write)
	else
		Write()
	end
end

ns.Events.Register("Setup.Durability", "PLAYER_LOGIN", function()
	ns.Events.Unregister("Setup.Durability", "PLAYER_LOGIN")
	local at = EditMode.Available() and EditMode.Epoch()
	if not at then return end
	C_Timer.After(0, function()
		EditMode.Queue(function()
			local all, _, active = Read()
			local name = all and Own(all, active)
			local doll = name and Enum.EditModeSystem.DurabilityFrame and FindSystem(all[active], Enum.EditModeSystem.DurabilityFrame)
			if doll and doll.isInDefaultPosition == true then
				EditMode.Restyle(name, Setup.Story(name, Setup.GuideLoaded()))
			end
		end, at)
	end)
end)
