-- test-settings-effect-actionbars-crest-page.lua: the Crest page follows whether the slab builds a crest (Slab.Builds), as the crest's rows on the Action Bars page do. With bars 1 and 2 off no crest is built: Show the crest stays on the page, greyed under a note that names the bars to turn on, every other row of the page hides, and no value written to any of them changes the screen; on the Action Bars page Show the crest and Join bars 1 and 2 in the slab hide with the bars' other rows. With bar 1 alone the crest is built apart and the rows show again, enabled, with Where the rail sits acting.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }
local BAR2_ON_BY_DEFAULT = 11
local NOTE = "Turn on bar 1 or bar 2 to change the crest; while a gamepad is active, the bars and crest stay hidden."

-- Boot(saved) -> env, K: an Arcane mage logs in and fights once, as the rail tests boot. A first load's profile is read
-- as saved by a version that has bar 2 on by default: a profile with no version runs every migration, and migration 11
-- drops bar 2's off as that old default.
local function Boot(saved)
	saved.version = math.max(saved.version, BAR2_ON_BY_DEFAULT)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = saved, before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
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
-- proves the scene reaches the screen and that the two Action Bars rows are hidden and inert. The Crest page has no
-- row that acts here, so each of its rows is written on that same load, as Inert writes its own module's rows.
local off = Effect.Inert({
	module = "ActionBars", resolved = true, label = "Medallions, bars 1 and 2 off", boot = Boot, control = "quietSockets",
	profile = Medallions({ editBar = "bar1", bar1 = { enabled = false }, bar2 = { enabled = false }, bar4 = { showEmpty = true } }),
	keys = { "slab", "crest" },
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
local K = alone.K
for _, key in ipairs({ "look", "centrepiece", "show.crestPower", "show.crestRail", "show.crestCooldowns" }) do
	if Shown(K, "Crest", key) ~= "shown" then Problem(alone, "Crest " .. key .. " is " .. Shown(K, "Crest", key) .. ", not shown") end
end
for _, key in ipairs({ "slab", "crest" }) do
	if Shown(K, "ActionBars", key) ~= "shown" then Problem(alone, "Action Bars " .. key .. " is " .. Shown(K, "ActionBars", key) .. ", not shown") end
end
if NoteShown(K) then Problem(alone, "the note to turn on a bar shows while bar 1 is on") end
alone.env, alone.K = nil, nil

local results = { off, alone }
Effect.Print(results)
Effect.Assert(results)
print("test-settings-effect-actionbars-crest-page: ok")
