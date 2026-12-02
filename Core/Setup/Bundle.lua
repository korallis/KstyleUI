-- Bundle.lua: a layout preset's bundle of module settings (Birg's looks): written in list order only over values still at their defaults and marked, given back in reverse where a value is still the bundle's when the preset changes or its HUD style is left, never written over a value the player set, held while Setup.Apply runs, and waiting for the end of combat.
local _, ns = ...

local Setup = ns.Setup
local Layouts = Setup.Layouts
local Store, Options = ns.Store, ns.Options

local Bundle = {}
Setup.Bundle = Bundle

local SECTION = "Bundle"
local NONE = ""
local OWED = "-"

local function OnlyTime(default)
	local out = Options.Copy(default)
	for _, entry in ipairs(out) do
		if type(entry) == "table" then entry.shown = entry.id == "time" end
	end
	return out
end

local function Rows(list)
	local out = {}
	for i, row in ipairs(list) do
		out[i] = { section = row[1], key = row[2], value = row[3] }
	end
	return out
end

local ROWS = {
	Birg = Rows({
		{ "Crest", "placement", "free" },
		{ "Crest", "look", "minimal" },
		{ "ActionBars", "slab", false },
		{ "ActionBars", "bar1.fade", true },
		{ "ActionBars", "bar2.fade", true },
		{ "ActionBars", "bar3.fade", true },
		{ "ActionBars", "bar4.fade", true },
		{ "ActionBars", "bar5.fade", true },
		{ "ActionBars", "bar6.fade", true },
		{ "ActionBars", "pet.fade", true },
		{ "ActionBars", "stance.fade", true },
		{ "ActionBars", "consumables.fade", true },
		{ "ActionBars", "crestTravel", false },
		{ "ActionBars", "crestRail", false },
		{ "ActionBars", "crestTide", false },
		{ "ActionBars", "crestPower", true },
		{ "ActionBars", "crestEnergy", true },
		{ "ActionBars", "hubBadge", false },
		{ "UnitFrames", "lineFrames", true },
		{ "UnitFrames", "target.power", true },
		{ "UnitFrames", "player.castbarInside", false },
		{ "UnitFrames", "player.castbarIcon", false },
		{ "UnitFrames", "player.castbarTimer", false },
		{ "Cooldowns", "essential.size", 32 },
		{ "Cooldowns", "essential.spacing", 0 },
		{ "Cooldowns", "essential.columns", 4 },
		{ "Cooldowns", "essential.rows", 1 },
		{ "Cooldowns", "essential.centreGap", 200 },
		{ "Cooldowns", "essential.timerSize", 14 },
		{ "Cooldowns", "essential.desaturate", true },
		{ "Cooldowns", "essential.overflow", true },
		{ "Cooldowns", "utility.columns", 8 },
		{ "Cooldowns", "utility.rows", 1 },
		{ "Cooldowns", "utility.growth", "left" },
		{ "Cooldowns", "utility.onlyCooling", true },
		{ "Cooldowns", "utility.frame", true },
		{ "Cooldowns", "utility.timerPosition", "TOP" },
		{ "Cooldowns", "utility.timerY", 20 },
		{ "DataBars", "xp.caption", false },
		{ "DataBars", "strip.dockModules", OnlyTime },
		{ "DataBars", "strip.background", 0 },
		{ "DataBars", "strip.artwork", "plain" },
		{ "Minimap", "frame", "square" },
		{ "Minimap", "zone.shown", false },
		{ "Minimap", "clock.shown", false },
		{ "Minimap", "coords.shown", false },
		{ "Minimap", "mail.position", "TOPRIGHT" },
		{ "Auras", "buffs.growth", "LEFT_UP" },
		{ "Auras", "buffs.iconSize", 31 },
		{ "Auras", "buffs.spacing", 2 },
		{ "Auras", "buffs.columns", 16 },
		{ "Auras", "buffs.rows", 2 },
		{ "Auras", "debuffs.growth", "LEFT_DOWN" },
		{ "Auras", "debuffs.iconSize", 29 },
		{ "Auras", "debuffs.spacing", 6 },
		{ "Auras", "debuffs.columns", 4 },
		{ "Auras", "debuffs.rows", 2 },
		{ "Auras", "timer.position", "center" },
		{ "Chat", "framing", "bare" },
		{ "Meters", "damage.title", false },
		{ "Meters", "damage.icons", false },
		{ "Meters", "damage.rowHeight", 22 },
		{ "Meters", "damage.spacing", 1 },
		{ "Meters", "damage.group", true },
		{ "GroupFrames", "party.spacing", 7 },
		{ "GroupFrames", "party.growth", "UP" },
		{ "GroupFrames", "party.selfPosition", "FIRST" },
		{ "GroupFrames", "party.power", false },
	}),
}

local function Id(row)
	return row.section .. "." .. row.key
end

local BY_KEY = {}
for _, rows in pairs(ROWS) do
	for _, row in ipairs(rows) do
		BY_KEY[row.section] = BY_KEY[row.section] or {}
		BY_KEY[row.section][row.key] = true
	end
end

Bundle.ROWS = ROWS
Bundle.defaults = { applied = NONE, pending = NONE, marks = {} }

local syncing, hold, queued = false, nil, false

function Bundle.Syncing()
	return syncing
end

local function log(message)
	ns.DevTest.Log(SECTION, message)
end

local function Saved()
	return Store.IsLoaded() and Store.Module(SECTION) or nil
end

function Bundle.Wanted(preset, style)
	if type(preset) == "string" and ROWS[preset] and style ~= nil and Layouts.StyleFor(preset) == style then
		return preset
	end
	return NONE
end

local function Live()
	local Layout = ns.Layout
	local preset = Layout and type(Layout.Setting) == "function" and Layout.Setting("preset") or nil
	return Bundle.Wanted(preset, ns.HudStyle.Current()), preset
end

local function Choices(row)
	local ok, entry = pcall(Options.Row, row.section, row.key)
	local options = ok and type(entry) == "table" and entry.type ~= "order" and entry.options
	if type(options) == "function" then
		local built
		ok, built = pcall(options)
		options = ok and built
	end
	return type(options) == "table" and options or nil
end

function Bundle.Check(row)
	if type(row) ~= "table" or not Store.Defaults(row.section) then return false end
	local known, default = pcall(Options.Default, row.section, row.key)
	if not known then return false end
	local value = row.value
	if type(value) == "function" then value = value(Options.Copy(default)) end
	if value == nil or type(value) ~= type(default) then return false end
	local options = Choices(row)
	if options then
		local found = false
		for _, option in ipairs(options) do
			if type(option) == "table" and option.value == value then
				found = true
				break
			end
		end
		if not found then return false end
	end
	return true, value, default
end

local function Write(section, key, value)
	local ok, problem = pcall(Options.Write, section, key, value)
	if not ok then log("could not write " .. section .. "." .. key .. ": " .. tostring(problem)) end
	return ok
end

local function Split(id)
	return id:match("^([^%.]+)%.(.+)$")
end

local function GiveBack(id, mark)
	local section, key = Split(id)
	if not (section and Store.Defaults(section)) then return false end
	local known, default = pcall(Options.Default, section, key)
	if not known then return false end
	local ok, value = pcall(Options.Read, section, key)
	if ok and Options.Equal(value, mark.value) and not Options.Equal(value, default) then
		return Write(section, key, default)
	end
	return false
end

local function Revert(saved, keep)
	local marks, changed = saved.marks, false
	local rows = ROWS[saved.applied] or {}
	for i = #rows, 1, -1 do
		local id = Id(rows[i])
		local mark = marks[id]
		if type(mark) == "table" then
			marks[id] = nil
			changed = GiveBack(id, mark) or changed
		end
	end
	for id, mark in pairs(marks) do
		if type(mark) == "table" then
			marks[id] = nil
			changed = GiveBack(id, mark) or changed
		end
	end
	if not keep then saved.marks = {} end
	log("gave back the " .. tostring(saved.applied) .. " bundle" .. (keep and ", keeping the player's choices for its return" or ""))
	saved.applied = NONE
	return changed
end

local function Wear(saved, name)
	local marks, changed, wanted = saved.marks, false, {}
	for _, row in ipairs(ROWS[name]) do
		local id = Id(row)
		local mark = marks[id]
		wanted[id] = true
		local ok, value, default = Bundle.Check(row)
		if ok and mark ~= false then
			local current = Options.Read(row.section, row.key)
			if Options.Equal(current, default) or (type(mark) == "table" and Options.Equal(current, mark.value)) then
				if not Options.Equal(current, value) and Write(row.section, row.key, value) then changed = true end
				marks[id] = { value = Options.Copy(value) }
			else
				marks[id] = false
			end
		end
	end
	for id, mark in pairs(marks) do
		if not wanted[id] then
			marks[id] = nil
			if type(mark) == "table" then changed = GiveBack(id, mark) or changed end
		end
	end
	saved.applied = name
	return changed
end

local function Body(saved, wanted, preset)
	local wrote = false
	if saved.applied ~= NONE and saved.applied ~= wanted then
		wrote = Revert(saved, preset == saved.applied)
	end
	if wanted ~= NONE then
		wrote = Wear(saved, wanted) or wrote
	end
	return wrote
end

local function Guarded(fn, ...)
	syncing = true
	local ok, changed = ns.Call(fn, ...)
	syncing = false
	return ok and changed == true
end

local function Pass()
	local saved = Saved()
	if not saved then return end
	local wanted, preset = Live()
	saved.pending = NONE
	if Guarded(Body, saved, wanted, preset) then ns.Callbacks.Fire("BundleChanged", saved.applied) end
end

local function Sync()
	local saved = Saved()
	if not saved or hold then return end
	local wanted = Live()
	if wanted == NONE and saved.applied == NONE then
		saved.pending = NONE
		return
	end
	if InCombatLockdown() then
		saved.pending = wanted == NONE and OWED or wanted
		if not queued then
			queued = true
			ns.Combat.Queue(function()
				queued = false
				local now = Saved()
				if now and now.pending ~= NONE then Sync() end
			end)
		end
		return
	end
	Pass()
end

function Bundle.Hold(on, wanted)
	if not on then
		if hold then
			hold = nil
			Sync()
		end
		return
	end
	local mine = {}
	hold = mine
	C_Timer.After(0, function()
		if hold == mine then Bundle.Hold(false) end
	end)
	local saved = Saved()
	if not saved then return end
	wanted = type(wanted) == "string" and wanted or NONE
	if saved.applied ~= NONE and saved.applied ~= wanted then
		if InCombatLockdown() then
			saved.pending = wanted == NONE and OWED or wanted
			return
		end
		if Guarded(Revert, saved, false) then ns.Callbacks.Fire("BundleChanged", saved.applied) end
	elseif wanted == NONE and saved.applied == NONE and next(saved.marks) ~= nil then
		saved.marks = {}
	end
end

function Bundle.Applied()
	local saved = Saved()
	return saved and saved.applied or NONE
end

function Bundle.Refresh()
	local saved = Saved()
	if not saved then return end
	if saved.pending ~= NONE or (saved.applied ~= NONE and saved.applied == Live()) then Sync() end
end

Store.RegisterDefaults(SECTION, Bundle.defaults)

ns.Callbacks.Register("SettingChanged", SECTION, function(_, module, key)
	local keys = BY_KEY[module]
	if syncing or not (keys and keys[key]) then return end
	local saved = Saved()
	if saved and saved.applied ~= NONE then
		saved.marks[module .. "." .. key] = false
	end
end)
ns.Callbacks.Register("HudStyleChanged", SECTION, function()
	Sync()
end)
ns.Callbacks.Register("ProfileChanged", SECTION, function()
	Bundle.Refresh()
end)
