-- test-settings-effect-actionbars-crest-page.lua: the Crest page follows whether the slab builds a crest (Slab.Builds), as the crest's rows on the Action Bars page do. With bars 1 and 2 off no crest is built: Show the crest stays on the page, greyed under a note that names the bars to turn on, every other row of the page hides, and no value written to any of them changes the screen; on the Action Bars page Show the crest and Join bars 1 and 2 in the slab hide with the bars' other rows. With bar 1 alone the crest is built apart and the rows show again, enabled, with Where the rail sits acting. The real settings window, left open, follows a switch to a gamepad and back at once. With Action Bars off the rows follow the saved look, the one that applies when the module starts.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }
local BAR2_ON_BY_DEFAULT = 11
local NOTE = "Turn on bar 1 or bar 2 to change the crest."

-- Boot(saved, before) -> env, K: an Arcane mage logs in and fights once, as the rail tests boot. A first load's profile
-- is read as saved by a version that has bar 2 on by default: a profile with no version runs every migration, and
-- migration 11 drops bar 2's off as that old default. before(env), when given, runs before the module is enabled.
local function Boot(saved, before)
	saved.version = math.max(saved.version, BAR2_ON_BY_DEFAULT)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = saved, before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
		if before then before(e) end
	end })
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	return env, K
end

local function Medallions(bars)
	return { HudStyle = { style = "medallions" }, ActionBars = bars }
end

local function Shown(K, module, key)
	for _, entry in ipairs(Effect.Rows(K, module)) do
		if entry.row.key == key then return Effect.Shown(K, module, entry) end
	end
	return "missing"
end

local function NoteShown(K)
	for _, row in ipairs(K.Options.Get("Crest")) do
		if row.type == "note" and row.label == K.L[NOTE] then return row.showWhen == nil or row.showWhen() == true end
	end
	return false
end

-- With bars 1 and 2 off, bar 4 shows its empty sockets so Quiet empty sockets, the control, has some to dim: Inert
-- proves the scene reaches the screen and that Show the crest on the Action Bars page is hidden and inert. Join bars 1
-- and 2 in the slab stays listed: the layout still places the XP strip by it (test-layout-crest-unflanked.lua). The Crest page has no
-- row that acts here, so each of its rows is written on that same load, as Inert writes its own module's rows.
local off = Effect.Inert({
	module = "ActionBars", resolved = true, label = "Medallions, bars 1 and 2 off", boot = Boot, control = "quietSockets",
	profile = Medallions({ editBar = "bar1", bar1 = { enabled = false }, bar2 = { enabled = false }, bar4 = { showEmpty = true } }),
	keys = { "crest" },
})
local function Problem(result, text) result.problems[#result.problems + 1] = result.label .. ": " .. text end
if off.env and not off.unreached then
	local env, K = off.env, off.K
	local crestRows = Effect.Rows(K, "Crest")
	assert(#crestRows > 20, "positive control: the Crest page lists " .. #crestRows .. " rows")
	for _, entry in ipairs(crestRows) do
		local key = entry.row.key
		local shown = Effect.Shown(K, "Crest", entry)
		local verdict = { key = "Crest " .. key, context = off.label, shown = shown, values = {}, inert = true }
		off.rows[#off.rows + 1] = verdict
		if shown == "shown" then
			Problem(off, "Crest " .. key .. " shows while no crest is built")
		else
			local original = K.Options.Copy(K.Options.Read("Crest", key))
			local base = Effect.Snapshot(env)
			for _, value in ipairs(Effect.Values(entry.row, original)) do
				K.Options.Write("Crest", key, value)
				env.RunTimers()
				local changes, count = Effect.Mismatch(base, Effect.Snapshot(env), 2, { "before:", "after:" })
				verdict.values[#verdict.values + 1] = { value = tostring(value), changed = count }
				if count > 0 then
					verdict.inert = false
					Problem(off, "Crest " .. key .. " is " .. shown .. " but writing " .. tostring(value) .. " changed " .. count .. " lines: " .. table.concat(changes, " || "))
				end
				K.Options.Write("Crest", key, original)
				env.RunTimers()
			end
		end
	end
	if Shown(K, "ActionBars", "slab") ~= "shown" then Problem(off, "Join bars 1 and 2 in the slab is " .. Shown(K, "ActionBars", "slab") .. ", though the layout still places the XP strip by it") end
	if Shown(K, "Crest", "look") ~= "disabled" then Problem(off, "Show the crest is " .. Shown(K, "Crest", "look") .. ", not greyed") end
	if not NoteShown(K) then Problem(off, "no note names the bars to turn on for the crest") end
	if #env._errors > 0 then Problem(off, "raised: " .. tostring(env._errors[1])) end
end
off.env, off.K = nil, nil

-- Bar 1 alone builds the crest apart: Where the rail sits, the control, acts there; Show the crest, the centrepiece and
-- the When it shows rows come back enabled, the note goes, and the Action Bars page shows its crest switches again.
-- Show the crest and Centrepiece size are not judged here: both already draw differently after a reload than live,
-- joined or apart, which this page's rule does not change.
local alone = Effect.Judge({
	module = "Crest", resolved = true, label = "Medallions, bar 1 alone", boot = Boot, control = "rail",
	profile = Medallions({ editBar = "bar1", bar2 = { enabled = false } }), keys = {},
})
local aloneK = alone.K
for _, key in ipairs({ "look", "centrepiece", "show.crestPower", "show.crestRail", "show.crestCooldowns" }) do
	if Shown(aloneK, "Crest", key) ~= "shown" then Problem(alone, "Crest " .. key .. " is " .. Shown(aloneK, "Crest", key) .. ", not shown") end
end
for _, key in ipairs({ "slab", "crest" }) do
	if Shown(aloneK, "ActionBars", key) ~= "shown" then Problem(alone, "Action Bars " .. key .. " is " .. Shown(aloneK, "ActionBars", key) .. ", not shown") end
end
if NoteShown(aloneK) then Problem(alone, "the note to turn on a bar shows while bar 1 is on") end
alone.env, alone.K = nil, nil

-- The real settings window, left open, follows the input style at once. A gamepad hides KstyleUI's bars and crest, so
-- every row only the built crest reads (Slab.Builds, Slab.Pieces) leaves both pages and, written there, changes nothing
-- on screen; the rows the core layout also reads (Layouts.CrestFlanked, CrestBuilt, CrestFree, SlabJoined), which see
-- no input style, stay listed and enabled, with no note, since they still move the layout there
-- (test-layout-crest-unflanked.lua). Under Frames the crest trackers' row hides with the stance bar
-- (SlabTrackers.Row), so Expiring ember leaves the Action Bars page and comes back (round 4 review M3: the open page kept
-- its old rows; round 5: a gamepad hid rows that still moved the layout).
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local W = dofile("Tools/regression/actionbars_env.lua").W

-- Open(style, page) -> view: a load under that HUD style with the settings window open on page; view reads what the
-- window draws and switches the input style as the client does (INPUT_DEVICE_INTERFACE_TRANSITION).
local function Open(style, page)
	local env, K = Boot(Effect.FreshSaved({ HudStyle = { style = style } }), function(e)
		e.C_AddOns.LoadAddOn = function(name)
			if name == "KstyleUI_Options" and not e._addons[name] then Load(O.Files(), e) end
			return true
		end
	end)
	assert(K.Options.Open(page), "the settings window opens on " .. page)
	local window = env._addons.KstyleUI_Options.Window
	local function Settle()
		env.RunTimers()
		W.Settle(env)
		env.RunTimers()
	end
	Settle()
	Effect.Resolve(env)
	local view = { K = K, env = env, Settle = Settle }
	function view.Drawn(module, key)
		for _, item in ipairs(window.State().items) do
			if item.module == module and item.key == key then return true end
		end
		return false
	end
	function view.Note(label)
		for _, item in ipairs(window.State().items) do
			if item.kind == "note" and item.label == label then return true end
		end
		return false
	end
	function view.Enabled(key)
		for _, row in ipairs(window.Parts().content.rows) do
			if row:IsShown() and row.item and row.item.key == key then return row.controls[row.item.kind]:IsEnabled() ~= false end
		end
		return nil
	end
	function view.Input(gamepad)
		local styles = env.Enum.InputDeviceInterfaceType
		env._game.style = gamepad and styles.Gamepad or styles.Mkb
		env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION")
		Settle()
	end
	return view
end

local window = { label = "the settings window left open", problems = {}, rows = {}, keys = {} }
local function Expect(fact, text) if not fact then Problem(window, text) end end

-- Inert(view, module, keys) writes every value of each row on the open page and fails on any change on screen.
local function Inert(view, module, keys)
	local env, K = view.env, view.K
	for _, entry in ipairs(Effect.Rows(K, module)) do
		if keys[entry.row.key] then
			local original = K.Options.Copy(K.Options.Read(module, entry.row.key))
			local base = Effect.Snapshot(env)
			for _, value in ipairs(Effect.Values(entry.row, original)) do
				K.Options.Write(module, entry.row.key, value)
				view.Settle()
				local changes, count = Effect.Mismatch(base, Effect.Snapshot(env), 2, { "before:", "after:" })
				Expect(count == 0, "on a gamepad " .. module .. " " .. entry.row.key .. " = " .. tostring(value) .. " changed " .. count .. " lines: " .. table.concat(changes, " || "))
				K.Options.Write(module, entry.row.key, original)
				view.Settle()
			end
		end
	end
end

local LAID = { look = true, placement = true }
local CREST_ONLY = { centrepiece = true, rail = true, face = true, ["show.crestRail"] = true, ["show.crestPower"] = true }
local page = Open("medallions", "Crest")
local note = page.K.L[NOTE]
Expect(page.Enabled("look") == true and not page.Note(note), "positive control: on the keyboard the Crest page draws Show the crest enabled and no note")
for key in pairs(LAID) do Expect(page.Drawn("Crest", key), "positive control: on the keyboard the Crest page draws " .. key) end
for key in pairs(CREST_ONLY) do Expect(page.Drawn("Crest", key), "positive control: on the keyboard the Crest page draws " .. key) end
page.Input(true)
Expect(page.Enabled("look") == true and not page.Note(note), "on a gamepad the open Crest page greys Show the crest or draws the note, though the layout still reads it")
Expect(page.Drawn("Crest", "placement"), "on a gamepad the open Crest page hides Where the crest sits, though the layout still reads it")
for key in pairs(CREST_ONLY) do Expect(not page.Drawn("Crest", key), "on a gamepad the open Crest page still draws " .. key .. ", which only the hidden crest reads") end
local gamepad = Effect.Snapshot(page.env)
page.Input(false)
local _, moved = Effect.Mismatch(gamepad, Effect.Snapshot(page.env), 1)
Expect(moved > 0, "positive control: going back to the keyboard changes the screen the gamepad writes are read against")
Expect(page.Enabled("look") == true and not page.Note(note), "back on the keyboard the open Crest page greys Show the crest or draws its note")
for key in pairs(CREST_ONLY) do Expect(page.Drawn("Crest", key), "back on the keyboard the open Crest page does not draw " .. key) end
page.Input(true)
Inert(page, "Crest", CREST_ONLY)
local ACTION_LAID = { slab = true, crest = true }
local ACTION_CREST_ONLY = { seatedCrest = true, crestTravel = true, crestRailIcons = true, crestRailSeat1 = true, crestRailSeat2 = true,
	crestRailSeat3 = true, crestRailSeat4 = true, crestEmber = true }
local medallions = Open("medallions", "ActionBars")
medallions.Input(true)
for key in pairs(ACTION_LAID) do Expect(medallions.Drawn("ActionBars", key), "on a gamepad the open Action Bars page hides " .. key .. ", though the layout still reads it") end
for key in pairs(ACTION_CREST_ONLY) do Expect(not medallions.Drawn("ActionBars", key), "on a gamepad the open Action Bars page still draws " .. key .. ", which only the hidden crest reads") end
Inert(medallions, "ActionBars", ACTION_CREST_ONLY)
medallions.Input(false)
for key in pairs(ACTION_CREST_ONLY) do Expect(medallions.Drawn("ActionBars", key), "back on the keyboard the open Action Bars page does not draw " .. key) end
local bars = Open("frames", "ActionBars")
Expect(bars.Drawn("ActionBars", "crestEmber"), "positive control: under Frames the Action Bars page draws Expiring ember for the trackers' row")
bars.Input(true)
Expect(not bars.Drawn("ActionBars", "crestEmber"), "on a gamepad the open Action Bars page still draws Expiring ember with no trackers' row")
bars.Input(false)
Expect(bars.Drawn("ActionBars", "crestEmber"), "back on the keyboard the open Action Bars page does not draw Expiring ember")

-- Light picked in combat waits for combat to end before the crest drops its pieces (Slab.SyncFlat), so until then the
-- rows of those pieces stay listed and act on the crest as it is drawn; once the crest applies Light they leave the
-- open page at once (RowRulesChanged) and change nothing (round 6 review: they hid at once while the rail still drew).
local fight = Open("medallions", "ActionBars")
local FK, fenv = fight.K, fight.env
local function Acts(module, key, value)
	local original = FK.Options.Copy(FK.Options.Read(module, key))
	local base = Effect.Snapshot(fenv)
	FK.Options.Write(module, key, value)
	fight.Settle()
	local _, count = Effect.Mismatch(base, Effect.Snapshot(fenv), 1)
	FK.Options.Write(module, key, original)
	fight.Settle()
	return count > 0
end
FK.Options.Write("Crest", "show.crestPower", "always")
fight.Settle()
fenv.SetCombat(true)
fight.Settle()
FK.Options.Write("Crest", "look", "light")
fight.Settle()
Expect(fight.Drawn("ActionBars", "crestRailIcons"), "Light picked in combat: the open page hides Spell icons on the rail while the rail still draws")
Expect(Acts("ActionBars", "crestRailIcons", false), "positive control: Light picked in combat, Spell icons on the rail still switches the rail's medals")
Expect(Shown(FK, "Crest", "powerShows") == "shown", "Light picked in combat: Power readout shows is hidden while the gauge still draws")
Expect(Acts("Crest", "powerShows", "number"), "positive control: Light picked in combat, Power readout shows still changes the gauge")
fenv.SetCombat(false)
fight.Settle()
Expect(not fight.Drawn("ActionBars", "crestRailIcons"), "Light applied after combat: the open page still draws Spell icons on the rail")
Expect(Shown(FK, "Crest", "powerShows") == "hidden", "Light applied after combat: Power readout shows still shows")
Expect(not Acts("ActionBars", "crestRailIcons", false) and not Acts("Crest", "powerShows", "number"), "Light applied after combat: the hidden rail or power rows still change the screen")

-- With Action Bars off the crest applies no look, so its rows follow the saved look, the one that applies when the
-- module starts: a Light profile lists Light's note and none of the pieces' rows, a Full one the reverse, as a player
-- sets the crest up before switching the module on (the Crest page greys them while it is off). Round 6 gate: the rows
-- read only the applied look, and a Light profile with Action Bars off lost Light's rows.
local idle = { label = "Action Bars off", problems = {}, rows = {}, keys = {} }
do
	local env, K = Boot(Effect.FreshSaved({ HudStyle = { style = "medallions" } }))
	K.Options.Write("ActionBars", "enabled", false)
	env.RunTimers()
	assert(not env._addons.KstyleUI_ActionBars.running, "positive control: Action Bars is off")
	local LIGHT = K.L["Light shows only your power and your class's main procs and stacks. Choose Full for every piece."]
	local function Note()
		for _, row in ipairs(K.Options.Get("Crest")) do
			if row.type == "note" and row.label == LIGHT then return row.showWhen == nil or row.showWhen() == true end
		end
		return false
	end
	for _, look in ipairs({ "light", "full", "light" }) do
		K.Options.Write("Crest", "look", look)
		env.RunTimers()
		local light = look == "light"
		local face, rail = Shown(K, "Crest", "face"), Shown(K, "ActionBars", "crestRailIcons")
		if Note() ~= light then Problem(idle, look .. ": the Light note is " .. (light and "missing" or "listed")) end
		if (face ~= "hidden") == light then Problem(idle, look .. ": Crest shows is " .. face) end
		if (rail ~= "hidden") == light then Problem(idle, look .. ": Spell icons on the rail is " .. rail) end
	end
end

local results = { off, alone, window, idle }
Effect.Print(results)
Effect.Assert(results)
print("test-settings-effect-actionbars-crest-page: ok")
