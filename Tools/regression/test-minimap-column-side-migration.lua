-- test-minimap-column-side-migration.lua: DC-20261210-7: a minimap button column saved on the old "inside" side reads as "right" after migration 56, in every profile and in an imported older profile, so the settings dropdown lists each side once and the column's tooltips open right, away from the map, as they do for "right"; saves of "right" and "left" and profiles without the key are unchanged, a second run changes nothing, and the column, the drawer and the face draw exactly as a "right" save does.
local M = dofile("Tools/regression/minimap_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W, C = M.W, M.CoreEnv
local DeepCopy, DeepEqual = C.DeepCopy, C.DeepEqual

local MIGRATION, SAVED_VERSION = 56, 55
local SIDES = { "inside", "right", "left", "never saved" }

local failures = {}
local function check(name, fn)
	local ok, err = pcall(fn)
	if not ok then failures[#failures + 1] = name .. ": " .. tostring(err) end
end

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- Profiles besides the active one, each kept as saved but for an "inside" side.
local OTHERS = {
	Inside = { Minimap = { column = { side = "inside", size = 22 } } },
	Right = { Minimap = { column = { side = "right", growth = "up" } } },
	Left = { Minimap = { column = { side = "left", tooltip = "auto" } } },
	NoKey = { Minimap = { frame = "ring", column = { size = 24 } } },
	NoColumn = { Minimap = { enabled = false } },
	Elsewhere = { Chat = { fontSize = 12 } },
}
local MIGRATED = DeepCopy(OTHERS)
MIGRATED.Inside.Minimap.column.side = "right"

local function Stored(side)
	return side ~= "never saved" and side or nil
end

-- Saved(side) -> saved version 55 data whose active profile has the minimap on with its button column on side.
local function Saved(side)
	local profiles = DeepCopy(OTHERS)
	profiles.Default = { Minimap = { enabled = true, column = { side = Stored(side) } } }
	return { version = SAVED_VERSION, profiles = profiles, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
end

local function Others(profiles, label)
	for name, profile in pairs(MIGRATED) do
		assert(DeepEqual(profiles[name], profile), label .. ": the " .. name .. " profile changes only an \"inside\" side")
	end
end

local function NoErrors(env, K, label)
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(env._errors[1]))
end

check("the migration on its own", function()
	local _, probe = M.New({ boot = false })
	local step = probe.Store.migrations[MIGRATION]
	assert(type(step) == "function", "migration " .. MIGRATION .. " exists")
	for _, side in ipairs(SIDES) do
		local data = Saved(side)
		step(data)
		eq(data.profiles.Default.Minimap.column.side, side == "inside" and "right" or Stored(side), "the active profile saved on " .. side)
		Others(data.profiles, "saved on " .. side)
		local once = DeepCopy(data)
		step(data)
		assert(DeepEqual(data, once), "saved on " .. side .. ": a second run changes nothing")
	end
end)

-- Load(side) -> env, K, ns: the saved data loaded and the minimap running, with six addon buttons for its drawer.
local function Load(side)
	local env, K, ns = M.New({ saved = Saved(side), setup = function(e)
		local lib = M.FakeLibDBIcon(e)
		for index = 1, 6 do lib:Add("Addon" .. index) end
	end })
	M.Settle(env)
	eq(env.KstyleUIDB.version, K.Store.DB_VERSION, "saved on " .. side .. ": the saved data reaches the current version")
	assert(K.Modules.IsRunning("Minimap"), "positive control: the minimap runs")
	NoErrors(env, K, side)
	return env, K, ns
end

-- Drawn(env, K, ns) -> every shown region's rect in the minimap and its drawer, with the drawer open.
local function Drawn(env, K, ns)
	local toggle = ns.Map.column.buttons.drawer
	W.Click(toggle)
	M.Settle(env)
	assert(ns.Map.drawer.panel:IsShown(), "positive control: the drawer opens")
	local rects = Lib.Rects(M.Holder(K))
	Lib.Rects(ns.Map.drawer.panel, rects)
	W.Click(toggle)
	M.Settle(env)
	return rects
end

-- Hover(env, K, ns) -> the side the tracking button's tooltip asked for, and the tooltip's rects, as a player's pointer shows it.
local function Hover(env, K, ns)
	local button = ns.Map.column.buttons.tracking
	W.Enter(button)
	M.Settle(env)
	local tip = K.Widgets.Tooltip()
	assert(tip:IsShown() and tip.owner == button, "positive control: hovering the tracking button shows its tooltip")
	local anchor, rects = tip.anchor, table.concat(Lib.Rects(tip), "\n")
	W.Leave(button)
	M.Settle(env)
	return anchor, rects
end

local seen = {}
for _, side in ipairs(SIDES) do
	check("loaded on " .. side, function()
		local env, K, ns = Load(side)
		local drawn = Drawn(env, K, ns)
		local anchor, tip = Hover(env, K, ns)
		NoErrors(env, K, side)
		seen[side] = { drawn = drawn, anchor = anchor, tip = tip }
		local want = side == "left" and "left" or "right"
		eq(K.Options.Read("Minimap", "column.side"), want, "the saved side")
		eq(ns.Settings.Get("column.side"), want, "the side the minimap reads")
		if Stored(side) then eq(env.KstyleUIDB.profiles.Default.Minimap.column.side, want, "the active profile's saved side") end
		Others(env.KstyleUIDB.profiles, "loaded on " .. side)
	end)
	collectgarbage()
end

check("tooltips", function()
	eq(seen.right.anchor, "RIGHT", "a right column's tooltips open right, away from the map")
	eq(seen.left.anchor, "LEFT", "positive control: a left column's tooltips open left")
	eq(seen.inside.anchor, "RIGHT", "an old inside column's tooltips open right, away from the map, as a right column's do")
	eq(seen.inside.tip, seen.right.tip, "an old inside column's tooltip sits where a right column's does")
end)

check("drawing", function()
	assert(#seen.right.drawn > 20, "positive control: the drawing holds the column, the face and the drawer, got " .. #seen.right.drawn .. " rects")
	assert(Lib.FirstDifference(seen.left.drawn, seen.right.drawn), "positive control: a left column draws differently from a right one")
	local differs = Lib.FirstDifference(seen.inside.drawn, seen.right.drawn)
	assert(not differs, "an old inside column, its drawer and the face draw as a right column does: " .. tostring(differs))
	differs = Lib.FirstDifference(seen["never saved"].drawn, seen.right.drawn)
	assert(not differs, "a column never saved draws on the right: " .. tostring(differs))
end)

check("an older profile string saved with inside imports with its column on the right", function()
	local env, K = M.New({ enabled = true })
	M.Settle(env)
	local text = C.CraftLua({ kind = "KstyleUI profile", version = SAVED_VERSION, name = "Old inside", settings = { Minimap = { enabled = true, column = { side = "inside" } } } })
	local ok, why = K.Store.Import(text)
	assert(ok and K.Store.ProfileName() == "Old inside", "a version " .. SAVED_VERSION .. " profile string imports and becomes the profile: " .. tostring(why))
	eq(K.Options.Read("Minimap", "column.side"), "right", "the imported side")
	NoErrors(env, K, "import")
end)

check("the settings window's Button column side dropdown lists each side once", function()
	local env, K = Suite.New(Saved("inside"), 1920, 1080, function(e) e.SetCallLog(false); M.Blizzard(e, {}) end)
	W.Settle(env)
	assert(K.Modules.IsRunning("Minimap"), "positive control: the minimap runs in the suite")
	K.Options.Open("Minimap")
	env.RunTimers()
	W.Settle(env)
	local window = env._addons.KstyleUI_Options.Window
	local list, index = window.Parts().content, nil
	for i, item in ipairs(window.State().items) do
		if item.kind == "dropdown" and item.module == "Minimap" and item.key == "column.side" then index = i end
	end
	assert(index, "the Minimap page has the Button column side dropdown")
	list:ScrollToIndex(index, true)
	env.RunTimers()
	W.Settle(env)
	local dropdown
	for _, row in ipairs(list.rows) do
		if row.index == index and row:IsShown() then dropdown = row.controls.dropdown end
	end
	assert(dropdown and dropdown:IsShown(), "the list shows the Button column side dropdown")
	W.Click(dropdown)
	local menu = K.Widgets.DropdownMenu()
	assert(menu:IsShown() and menu.owner == dropdown, "clicking the dropdown opens its menu")
	local values, labels = {}, {}
	for _, option in ipairs(menu.list.items) do
		values[#values + 1] = tostring(option.value)
		labels[#labels + 1] = tostring(option.label)
	end
	eq(table.concat(labels, " | "), K.L["Inside the right edge"] .. " | " .. K.L["Inside the left edge"], "the menu's entries")
	eq(table.concat(values, ","), "right,left", "the menu's sides")
	eq(dropdown.value, "right", "the chosen side")
	eq(dropdown.text:GetText(), K.L["Inside the right edge"], "the dropdown shows the chosen side")
	NoErrors(env, K, "settings window")
end)

assert(#failures == 0, #failures .. " checks fail:\n" .. table.concat(failures, "\n"))
print("ok minimap column side migration: an old inside side becomes right everywhere, lists once, opens its tooltips right and draws as before")
