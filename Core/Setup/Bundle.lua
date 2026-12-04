-- Bundle.lua: a layout preset's bundle of module settings (Birg's looks): written in list order only over values still at their defaults and marked, given back in reverse where a value is still the bundle's when the preset changes or its HUD style is left, never written over a value the player set (a write while the bundle is worn, or suspended or owed outside Setup's hold), held while Setup.Apply runs, worn afresh only by Setup.Apply (a style or profile change resumes only a bundle this profile wears, suspended or owes), waiting for the end of combat with the pass a style change in combat owes saved across a reload, keeping the marks of a module that did not load until it does and then giving them back in reverse list order, dropping the marks of keys a loaded module no longer registers, and wearing again the Controls set (Keyboard or Gamepad) in force just before each pass where the pass's slab change broke it, after combat too, or once Action Bars is on where it was off.
local _, ns = ...

local Setup = ns.Setup
local Layouts = Setup.Layouts
local Store, Options = ns.Store, ns.Options

local Bundle = {}
Setup.Bundle = Bundle

local SECTION = "Bundle"
local NONE = ""
local OWED = "-"
local BARS = "ActionBars"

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
		{ "GroupFrames", "party.spacing", 7 },
		{ "GroupFrames", "party.growth", "UP" },
		{ "GroupFrames", "party.selfPosition", "FIRST" },
		{ "GroupFrames", "party.power", false },
		{ "UnitFrames", "target.castbarTimer", false },
		{ "DataBars", "strip.plates", false },
		{ "Meters", "swing.font", ns.Tokens.FontPath("BarlowSemiBold") },
		{ "Meters", "swing.label", false },
		{ "Auras", "buffs.timers", false },
		{ "Rest", "panels.pet", true },
		{ "Nameplates", "lineBars", true },
		{ "Meters", "lineBars", true },
		{ "UnitFrames", "target.castbarInside", false },
		{ "Skins", "cards.line", true },
		{ "Meters", "bareCard", true },
		{ "Cooldowns", "bars.line", true },
		{ "Cooldowns", "nameFont", ns.Tokens.FontPath(ns.Tokens.MEDALLIONS_PLATE_NAME_FACE) },
		{ "UnitFrames", "focus.castbarHeight", 21 },
		{ "DataBars", "xp.line", true },
		-- The tracked bars' line slot and caption, sized for the text floor after snapping, so the line and its name and
		-- time fit at every supported screen with Auto size. From 1080 up the floor draws the caption 11 to 21 pixels tall
		-- whatever its size; 22 units is the slot that holds that under the line where Auto size makes a unit smallest:
		-- at 1452x1089 a unit is 0.75 pixels, so the slot (16.5 pixels) and the 2-unit line and gap (1.5 each) round
		-- together, to 17 less 2 and 2 or to 16 less 1 and 1, 13 or 14 pixels of room for 11 and the outline. Below 1080
		-- there is no floor, the slot is 14 or 15 pixels, and an 8-unit caption fits with pixels to spare. 21 units is too
		-- short at 1452x1089. Layouts.lua's TRACKED_LINE_BAR follows, and Birg's focus and its target stand 8 higher
		-- than over the 18-unit bars, 6 over the taller place.
		{ "Cooldowns", "bars.height", 22 },
		{ "Cooldowns", "bars.nameSize", 8 },
		{ "Cooldowns", "bars.timerSize", 8 },
	}),
}

local function Id(row)
	return row.section .. "." .. row.key
end

local BY_KEY, IDS, NAMES = {}, {}, {}
for name, rows in pairs(ROWS) do
	NAMES[#NAMES + 1] = name
	IDS[name] = {}
	for _, row in ipairs(rows) do
		BY_KEY[row.section] = BY_KEY[row.section] or {}
		BY_KEY[row.section][row.key] = true
		IDS[name][Id(row)] = true
	end
end
table.sort(NAMES)

Bundle.ROWS = ROWS
Bundle.defaults = { applied = NONE, pending = NONE, suspended = NONE, marks = {} }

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
	return Bundle.Wanted(preset, ns.HudStyle.Current()), preset, Bundle.Wanted(preset, ns.HudStyle.Saved())
end

local function Allowed(saved, name, fresh)
	return name == NONE or fresh == true or name == saved.applied or name == saved.pending or name == saved.suspended
end

local function Unsettled(saved)
	if saved.applied ~= NONE then return false end
	for _, mark in pairs(saved.marks) do
		if type(mark) == "table" then return true end
	end
	return false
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
	if not section then return false, true end
	if not Store.Defaults(section) then
		return false, not (BY_KEY[section] and BY_KEY[section][key])
	end
	local known, default = pcall(Options.Default, section, key)
	if not known then return false, true end
	local ok, value = pcall(Options.Read, section, key)
	if ok and Options.Equal(value, mark.value) and not Options.Equal(value, default) then
		return Write(section, key, default), true
	end
	return false, true
end

local function Ordered(marks, first)
	local out, seen, rest = {}, {}, {}
	local function Take(rows)
		for i = #(rows or {}), 1, -1 do
			local id = Id(rows[i])
			if marks[id] ~= nil and not seen[id] then
				seen[id] = true
				out[#out + 1] = id
			end
		end
	end
	Take(ROWS[first])
	for _, name in ipairs(NAMES) do Take(ROWS[name]) end
	for id in pairs(marks) do
		if not seen[id] then rest[#rest + 1] = id end
	end
	table.sort(rest)
	for _, id in ipairs(rest) do out[#out + 1] = id end
	return out
end

local function Revert(saved, keep)
	local marks, changed, left = saved.marks, false, {}
	local function Back(id, mark)
		marks[id] = nil
		if type(mark) == "table" then
			local wrote, settled = GiveBack(id, mark)
			changed = wrote or changed
			if not settled then left[id] = mark end
		elseif keep then
			left[id] = mark
		end
	end
	for _, id in ipairs(Ordered(marks, saved.applied ~= NONE and saved.applied or saved.suspended)) do
		Back(id, marks[id])
	end
	saved.marks = left
	if saved.applied ~= NONE then
		saved.suspended = keep and saved.applied or NONE
		log("gave back the " .. tostring(saved.applied) .. " bundle" .. (keep and ", keeping the player's choices for its return" or ""))
	end
	if next(left) ~= nil then log("kept marks for modules that did not load, to give back when they do") end
	saved.applied = NONE
	return changed
end

local function Wear(saved, name)
	local marks, changed, wanted = saved.marks, false, {}
	for _, row in ipairs(ROWS[name]) do
		local id = Id(row)
		local mark = marks[id]
		local ok, value, default = Bundle.Check(row)
		if ok or not Store.Defaults(row.section) then wanted[id] = true end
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
	for _, id in ipairs(Ordered(marks, name)) do
		local mark = marks[id]
		if not wanted[id] then
			local settled = true
			if type(mark) == "table" then
				local wrote
				wrote, settled = GiveBack(id, mark)
				changed = wrote or changed
			end
			if settled then marks[id] = nil end
		end
	end
	saved.applied, saved.suspended = name, NONE
	return changed
end

local function Body(saved, wanted, preset)
	local wrote = false
	if (saved.applied ~= NONE and saved.applied ~= wanted) or (wanted == NONE and Unsettled(saved)) then
		local name = saved.applied ~= NONE and saved.applied or saved.suspended
		wrote = Revert(saved, name ~= NONE and preset == name)
	end
	if wanted ~= NONE then
		wrote = Wear(saved, wanted) or wrote
	end
	return wrote
end

local function Rewear(controls)
	local Looks = Setup.Looks
	if controls and controls ~= NONE and Looks.Controls() ~= controls then ns.Call(Looks.ApplyControls, controls) end
end

local function Settle()
	ns.Combat.Queue(function()
		local now = Saved()
		local controls = now and now.controls
		if not (controls and ns.Modules.IsRunning(BARS)) then return end
		now.controls = nil
		ns.Callbacks.Unregister("ModuleChanged", SECTION)
		Rewear(controls)
	end)
end

local function Await(saved)
	if not saved.controls then
		ns.Callbacks.Unregister("ModuleChanged", SECTION)
	elseif ns.Modules.IsRunning(BARS) then
		Settle()
	else
		ns.Callbacks.Register("ModuleChanged", SECTION, function(_, module, on)
			if module == BARS and on then Settle() end
		end)
	end
end

local function Guarded(fn, saved, ...)
	local controls = Setup.Looks.Controls()
	syncing = true
	local ok, changed = ns.Call(fn, saved, ...)
	Rewear(controls)
	syncing = false
	if ok and changed and controls and not ns.Modules.IsRunning(BARS) then
		saved.controls = controls
		Await(saved)
	end
	return ok and changed == true
end

local function Pass(saved, wanted)
	local _, preset = Live()
	saved.pending = NONE
	if Guarded(Body, saved, wanted, preset) then ns.Callbacks.Fire("BundleChanged", saved.applied) end
end

local Sync

local function QueueSync()
	if queued then return end
	queued = true
	ns.Combat.Queue(function()
		queued = false
		local now = Saved()
		if now and now.pending ~= NONE then Sync() end
	end)
end

function Sync(fresh)
	local saved = Saved()
	if not saved or hold then return end
	local wanted, _, target = Live()
	if not Allowed(saved, wanted, fresh) then wanted = NONE end
	if not Allowed(saved, target, fresh) then target = NONE end
	if wanted == NONE and target == NONE and saved.applied == NONE and not Unsettled(saved) then
		saved.pending = NONE
		return
	end
	if target ~= wanted or InCombatLockdown() then
		saved.pending = target ~= NONE and target or OWED
		if InCombatLockdown() then QueueSync() end
		return
	end
	Pass(saved, wanted)
end

function Bundle.Hold(on, wanted)
	if not on then
		if hold then
			hold = nil
			Sync(true)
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
	if saved.suspended ~= wanted then saved.suspended = NONE end
	if saved.applied ~= NONE and saved.applied ~= wanted then
		if InCombatLockdown() then
			saved.pending = wanted == NONE and OWED or wanted
			QueueSync()
			return
		end
		if Guarded(Revert, saved, false) then ns.Callbacks.Fire("BundleChanged", saved.applied) end
	elseif wanted == NONE and saved.applied == NONE then
		for id, mark in pairs(saved.marks) do
			if mark == false then saved.marks[id] = nil end
		end
	end
end

function Bundle.Applied()
	local saved = Saved()
	return saved and saved.applied or NONE
end

function Bundle.Refresh()
	local saved = Saved()
	if not saved then return end
	Await(saved)
	if saved.pending ~= NONE or saved.applied ~= NONE or Unsettled(saved) then Sync() end
end

Store.RegisterDefaults(SECTION, Bundle.defaults)

ns.Callbacks.Register("SettingChanged", SECTION, function(_, module, key)
	if module == "HudStyle" and key == "style" then
		if InCombatLockdown() then Sync() end
		return
	end
	local saved = Saved()
	if not saved then return end
	if module == BARS and saved.controls and not ns.Modules.IsRunning(BARS) then saved.controls = Setup.Looks.Controls() or NONE end
	local keys = BY_KEY[module]
	if syncing or not (keys and keys[key]) then return end
	local name = saved.applied
	if name == NONE and not hold then
		name = saved.suspended ~= NONE and saved.suspended or saved.pending
	end
	local id = module .. "." .. key
	if IDS[name] and IDS[name][id] then saved.marks[id] = false end
end)
ns.Callbacks.Register("HudStyleChanged", SECTION, function()
	Sync()
end)
ns.Callbacks.Register("ProfileChanged", SECTION, function()
	Bundle.Refresh()
end)
