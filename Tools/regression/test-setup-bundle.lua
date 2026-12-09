-- test-setup-bundle.lua: the Birg settings bundle (Core/Setup/Bundle.lua): its 93 rows in order, worn through Setup.Apply only over values at their defaults, skipped without error where a key, a type or a choice is missing, given back on a preset change, suspended and resumed with the HUD style, a hand-set value surviving all of it, one pass after combat, a pass owed across a logout, nothing new on login or a profile switch, a row whose value changed in a release, the Light journeys, Profiles.FromPreset, and the hold Setup.Apply takes, Birg picked from Frames in combat and Frames picked in combat (each with and without a reload before combat ends), a Frames profile switching to a Medallions Birg profile that never wore the bundle, a mark for a module that did not load kept until it does, the two rows a release took out (Only in a group and the consumables bar's fade) given back at the next login where they still hold the old bundle's value and kept where the player set them, a setting picked while Birg is suspended or owed (and none inside Setup's hold), kept ActionBars marks given back in reverse list order, and marks for keys that left a loaded module dropped or given back while an unloaded module keeps them.
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local SECTIONS = { "Crest", "ActionBars", "UnitFrames", "Cooldowns", "DataBars", "Minimap", "Auras", "Chat", "Meters", "GroupFrames" }

local function Id(row)
	return row.section .. "." .. row.key
end

local function NoErrors(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end

local function Choose(K, layout, opts)
	opts = opts or {}
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, opts.style or "medallions"
	if opts.light then
		choice.light, choice.layout = true, "DPS"
		for name in pairs(choice.modules) do choice.modules[name] = name == "ActionBars" end
	end
	return choice
end

local function Apply(env, K, layout, opts)
	assert(K.Setup.Apply(Choose(K, layout, opts)), "Setup.Apply refused " .. layout)
	env.RunTimers()
end

local function Read(K, id)
	local section, key = id:match("^([^%.]+)%.(.+)$")
	return K.Options.Read(section, key)
end

local function Saved(K)
	return K.Store.Module("Bundle")
end

-- Every row the bundle can wear in this tree, with its value and default.
local function Worn(K)
	local out = {}
	for _, row in ipairs(K.Setup.Bundle.ROWS.Birg) do
		local ok, value, default = K.Setup.Bundle.Check(row)
		if ok then out[#out + 1] = { id = Id(row), value = value, default = default } end
	end
	return out
end

local function AllBirg(K, where, except)
	for _, row in ipairs(Worn(K)) do
		if not (except and except[row.id] ~= nil) then
			assert(K.Options.Equal(Read(K, row.id), row.value), where .. ": " .. row.id .. " wears Birg's value")
			local mark = Saved(K).marks[row.id]
			assert(type(mark) == "table" and K.Options.Equal(mark.value, row.value), where .. ": " .. row.id .. " is marked with Birg's value")
		end
	end
end

local function AllDefault(K, where, except)
	for _, row in ipairs(Worn(K)) do
		local want = row.default
		if except and except[row.id] ~= nil then want = except[row.id] end
		assert(K.Options.Equal(Read(K, row.id), want), where .. ": " .. row.id .. " reads " .. tostring(want) .. ", got " .. tostring(Read(K, row.id)))
	end
end

-- Part 1, every addon loaded: the rows, their checks, and one Birg apply and DPS revert through Setup.Apply.

local harvested = {}
do
	local env, K = Suite.New(nil, 1920, 1080)
	NoErrors(env, K, "suite boot")
	local Bundle, Layouts = K.Setup.Bundle, K.Setup.Layouts
	for _, name in ipairs(SECTIONS) do
		local defaults = K.Store.Defaults(name)
		assert(defaults, name .. " registers its defaults in the suite")
		harvested[#harvested + 1] = { name = name, defaults = CoreEnv.DeepCopy(defaults) }
	end

	local rows = Bundle.ROWS.Birg
	assert(#rows == 93, "the Birg bundle has the 72 rows of SPEC section 5 less the two the owner took out on 2026-12-04, and the thin-line plates, meter rows and target cast line and the thin-line cards and the bare meter cards and the thin-line tracked bars and their names' face and the focus cast and experience lines and the tracked bars' height and caption sizes, and the chat's, its tabs', the experience, reputation and honour captions' line face, the thin-line party rows and the plates' debuffs in the target frame's tiles, 93, got " .. #rows)
	local ids = {}
	for i, row in ipairs(rows) do
		local id = Id(row)
		assert(not ids[id], "row " .. i .. " repeats " .. id)
		ids[id] = i
		assert(type(row.value) ~= "nil", id .. " has a value")
	end
	assert(ids["Crest.placement"] == 1 and ids["Crest.look"] == 2 and ids["ActionBars.slab"] == 3, "the crest moves free and minimal before the slab splits")
	assert(ids["UnitFrames.lineFrames"] == 18 and ids["DataBars.strip.dockModules"] == 39 and ids["GroupFrames.party.power"] == 66, "the rows keep SPEC's order")
	assert(ids["Meters.swing.label"] == 70 and ids["Auras.buffs.timers"] == 71 and ids["Rest.panels.pet"] == 72, "step 32's rows follow step 31's")
	-- The owner, 2026-12-04: every Birg bar is the line frames' thin line, so the plates' and the meters' bars follow
	-- the line after the core's Rest row.
	assert(ids["Nameplates.lineBars"] == 73 and ids["Meters.lineBars"] == 74, "the thin-line plates and meter rows follow the Rest row")
	-- And the target's cast name under its line, as the player's (row 20), so the target's cast is the line too.
	assert(ids["UnitFrames.target.castbarInside"] == 75 and ids["UnitFrames.player.castbarInside"] == 20, "the target's cast name goes under its line after them")
	assert(ids["Cooldowns.bars.height"] == 82, "Cooldowns.bars.height is row 82")
	-- Birg's tracked-bar caption after the bars' height, sized for the text floor so the line holds its text at every
	-- supported screen (test-cooldowns-birg-line-screens).
	assert(ids["Cooldowns.bars.nameSize"] == 83 and ids["Cooldowns.bars.timerSize"] == 84, "the tracked bars' caption sizes are rows 83 and 84")
	-- The owner, 2026-12-04: everything under Birg in the line frames' faces, so the chat's message and tab fonts and the
	-- data bars' caption fonts (the dock's clock reads the experience caption's) take the Medallions number face, which
	-- One typeface voice makes the line frames' label face; the loot feed's names follow the chat's font.
	local face = K.Tokens.FontPath("BarlowSemiBold")
	for i, id in ipairs({ "Chat.font", "Chat.tabFont", "DataBars.xp.font", "DataBars.rep.font", "DataBars.honor.font" }) do
		assert(ids[id] == 84 + i, id .. " is row " .. (84 + i) .. ", got " .. tostring(ids[id]))
		assert(rows[ids[id]].value == face, id .. " takes the line frames' face")
	end
	assert(ids["GroupFrames.party.line"] == 90, "GroupFrames.party.line is row 90, the party rows matching the thin-line frames")
	-- DC-20261207-6 (Option A, signed off 2026-12-07): every enemy plate shows the player's debuffs in the target
	-- frame's tiles, rimmed in their dispel colour and underlined in gold in the refresh window.
	for i, id in ipairs({ "Nameplates.debuffs.frameTiles", "Nameplates.debuffs.dispelColor", "Nameplates.debuffs.pandemic" }) do
		assert(ids[id] == 90 + i and rows[ids[id]].value == true, id .. " is row " .. (90 + i) .. " and turns on, got " .. tostring(ids[id]))
	end
	assert(ids["DataBars.xp.line"] == 81, "DataBars.xp.line is row 81")
	assert(ids["UnitFrames.focus.castbarHeight"] == 80, "UnitFrames.focus.castbarHeight is row 80")
	assert(ids["Cooldowns.bars.line"] == 78, "Cooldowns.bars.line is row 78")
	assert(ids["Cooldowns.nameFont"] == 79, "the tracked bars' names take the line frames' label face, row 79")
	assert(ids["Meters.bareCard"] == 77, "Meters.bareCard is row 77")
	assert(ids["Skins.cards.line"] == 76, "Skins.cards.line is row 76")
	-- The owner, 2026-12-04: the damage meter shows while you play alone and the consumables bar never fades, so
	-- Birg leaves both at their defaults.
	assert(not ids["Meters.damage.group"] and not ids["ActionBars.consumables.fade"], "Birg writes neither Only in a group nor the consumables bar's fade")

	for module, values in pairs(K.HudStyle.FRAMES_LOOK) do
		for key in pairs(values) do
			assert(not ids[module .. "." .. key], module .. "." .. key .. " is in HudStyle.FRAMES_LOOK and the bundle")
		end
	end
	local names = Layouts.Roles()
	names[#names + 1] = "Birg"
	for _, name in ipairs(names) do
		for _, entry in ipairs(Layouts.Settings(name)) do
			assert(not ids[entry.module .. "." .. entry.key], entry.module .. "." .. entry.key .. " is a setting " .. name .. " writes and a bundle row")
		end
	end

	local missing = {}
	for _, row in ipairs(rows) do
		local ok, value, default = Bundle.Check(row)
		if ok then
			assert(not K.Options.Equal(value, default), Id(row) .. ": Birg's value differs from the default")
		else
			missing[Id(row)] = true
		end
	end
	assert(not missing["Crest.placement"] and not missing["ActionBars.slab"] and not missing["UnitFrames.lineFrames"] and not missing["Minimap.frame"], "the structural rows and the square map apply in this tree")
	local dock = select(2, Bundle.Check(rows[ids["DataBars.strip.dockModules"]]))
	local default = K.Options.Default("DataBars", "strip.dockModules")
	assert(#dock == #default, "the dock keeps every module")
	for i, entry in ipairs(dock) do
		assert(entry.id == default[i].id and entry.zone == default[i].zone and entry.shown == (entry.id == "time"), "the dock keeps its order and zones and shows only the clock: " .. entry.id)
	end

	local bad = {
		{ section = "Minimap", key = "frame", value = "hexagon" },
		{ section = "Chat", key = "framing", value = 5 },
		{ section = "Cooldowns", key = "noSuchKey", value = 1 },
		{ section = "NoSuchSection", key = "shown", value = true },
	}
	for _, row in ipairs(bad) do
		assert(not Bundle.Check(row), Id(row) .. " fails the checks")
		rows[#rows + 1] = row
	end

	local fired, unsynced = 0, {}
	K.Callbacks.Register("BundleChanged", "test", function() fired = fired + 1 end)
	K.Callbacks.Register("SettingChanged", "test", function(_, module, key)
		if ids[module .. "." .. key] and not Bundle.Syncing() then unsynced[#unsynced + 1] = module .. "." .. key end
	end)
	Apply(env, K, "Birg", { style = "frames" })
	NoErrors(env, K, "Birg apply")
	assert(K.HudStyle.Current() == "medallions", "Birg picked with Frames applies Medallions, its style")
	assert(K.Store.Module("Layout").preset == "Birg" and Saved(K).applied == "Birg" and Saved(K).pending == "", "the bundle is worn at once out of combat")
	assert(fired == 1, "one BundleChanged follows the pass, got " .. fired)
	assert(#unsynced == 0, "every bundle write happens while Syncing(): " .. tostring(unsynced[1]))
	AllBirg(K, "Birg")
	local wearable = {}
	for _, row in ipairs(Worn(K)) do wearable[row.id] = true end
	for _, row in ipairs(rows) do
		if not wearable[Id(row)] then
			assert(Saved(K).marks[Id(row)] == nil, Id(row) .. ": a skipped row leaves no mark")
		end
	end
	assert(K.Options.Read("Minimap", "frame") == "square" and K.Options.Read("Chat", "framing") == "bare", "a bad row for a real key writes nothing over the real row")
	for _ = 1, #bad do rows[#rows] = nil end

	Apply(env, K, "DPS")
	NoErrors(env, K, "DPS apply")
	assert(Saved(K).applied == "" and next(Saved(K).marks) == nil, "leaving Birg clears the bundle and its marks")
	assert(fired == 2, "the revert fires BundleChanged once")
	AllDefault(K, "Birg, then DPS")
end
-- Part 1's whole suite is garbage now. Collected here, the journeys below start from a small heap instead of stacking
-- on it until the collector's next cycle, which part 1's size had set late.
collectgarbage("collect")

-- Part 2, the core with the modules' real defaults: the journeys.

local function Boot(saved, unloaded, opts)
	opts = opts or {}
	local edit = { saved = {}, active = 1 }
	local env, K = CoreEnv.New({ saved = saved, setup = function(e) EditModeFake.Install(e, edit) end })
	if opts.before then opts.before(K) end
	for _, entry in ipairs(harvested) do
		local defaults = CoreEnv.DeepCopy(entry.defaults)
		if opts.edit then opts.edit(entry.name, defaults) end
		if unloaded and unloaded[entry.name] then
			assert(not K.Store.Defaults(entry.name), entry.name .. " stays unloaded")
		elseif K.Features.modules[entry.name] ~= nil then
			K.Modules.Register(CoreEnv.Module(entry.name, { defaults = defaults }))
		else
			K.Store.RegisterDefaults(entry.name, defaults)
		end
	end
	CoreEnv.Boot(env)
	env.RunTimers()
	return env, K
end

-- A role leaves the Bundle section empty, in and out of combat.
do
	local env, K = Boot()
	Apply(env, K, "Tank")
	env.SetCombat(true)
	Apply(env, K, "DPS")
	env.SetCombat(false)
	env.RunTimers()
	local saved = Saved(K)
	assert(saved.applied == "" and saved.pending == "" and next(saved.marks) == nil, "a role writes no bundle, applied, pending or mark")
	NoErrors(env, K, "roles")
end

-- A hand-set value survives Birg and its revert; a change the player makes while Birg is worn is theirs.
do
	local env, K = Boot()
	K.Options.Write("Auras", "buffs.iconSize", 40)
	Apply(env, K, "Birg")
	assert(K.Options.Read("Auras", "buffs.iconSize") == 40 and Saved(K).marks["Auras.buffs.iconSize"] == false, "a value the player set is kept and marked false")
	AllBirg(K, "Birg over a hand-set value", { ["Auras.buffs.iconSize"] = 40 })
	K.Options.Write("Chat", "framing", K.Options.Default("Chat", "framing"))
	K.Options.Write("Meters", "damage.rowHeight", 30)
	assert(Saved(K).marks["Chat.framing"] == false and Saved(K).marks["Meters.damage.rowHeight"] == false, "a player change while Birg is worn marks the row false")
	Apply(env, K, "Birg")
	assert(K.Options.Read("Chat", "framing") == K.Options.Default("Chat", "framing"), "applying Birg again does not stamp over the player's opt-out")
	Apply(env, K, "DPS")
	AllDefault(K, "Birg, then DPS", { ["Auras.buffs.iconSize"] = 40, ["Meters.damage.rowHeight"] = 30 })
	assert(next(Saved(K).marks) == nil, "a preset change clears every mark")
	NoErrors(env, K, "hand-set")
end

-- Frames suspends the bundle and Medallions resumes it, keeping the player's opt-outs; a preset change forgets them.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	K.Options.Write("ActionBars", "bar1.fade", false)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(K.HudStyle.Current() == "frames" and K.Store.Module("Layout").preset == "Birg", "the style leaves Medallions, the preset stays Birg")
	assert(Saved(K).applied == "", "Frames suspends the bundle")
	AllDefault(K, "Birg under Frames")
	for id, mark in pairs(Saved(K).marks) do
		assert(mark == false, "only the player's opt-outs stay marked while suspended: " .. id)
	end
	assert(Saved(K).marks["ActionBars.bar1.fade"] == false, "the opt-out is kept")
	K.Options.Write("Auras", "buffs.iconSize", 44)
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(Saved(K).applied == "Birg", "Medallions resumes the bundle")
	AllBirg(K, "Birg resumed", { ["ActionBars.bar1.fade"] = false, ["Auras.buffs.iconSize"] = 44 })
	assert(K.Options.Read("ActionBars", "bar1.fade") == false, "the round trip does not stamp over the opt-out")
	assert(K.Options.Read("Auras", "buffs.iconSize") == 44 and Saved(K).marks["Auras.buffs.iconSize"] == false, "a value set under Frames is kept on return")
	K.Options.Write("Auras", "buffs.iconSize", K.Options.Default("Auras", "buffs.iconSize"))
	Apply(env, K, "DPS")
	Apply(env, K, "Birg")
	AllBirg(K, "Birg picked again after DPS")
	NoErrors(env, K, "suspend")
end

-- Combat: Setup.Apply's pass waits for the end of combat, and a pass owed at logout runs at the next login.
do
	local env, K = Boot()
	env.SetCombat(true)
	Apply(env, K, "Birg")
	assert(Saved(K).pending == "Birg" and Saved(K).applied == "", "in combat the pass is owed")
	AllDefault(K, "Birg in combat")
	env.SetCombat(false)
	env.RunTimers()
	assert(Saved(K).pending == "" and Saved(K).applied == "Birg", "the pass runs when combat ends")
	AllBirg(K, "Birg after combat")
	env.SetCombat(true)
	Apply(env, K, "DPS", { light = true })
	assert(Saved(K).applied == "Birg" and Saved(K).pending == "-", "the revert is owed in combat")
	assert(K.Options.Read("ActionBars", "slab") == false and K.Options.Read("Crest", "placement") == "free", "Light writes its two values in combat")
	env.SetCombat(false)
	env.RunTimers()
	assert(Saved(K).applied == "" and Saved(K).pending == "" and next(Saved(K).marks) == nil, "the revert runs after combat")
	AllDefault(K, "Birg, then Light in combat", { ["ActionBars.slab"] = false, ["Crest.placement"] = "free" })
	NoErrors(env, K, "combat")

	env.SetCombat(true)
	Apply(env, K, "Birg")
	assert(Saved(K).pending == "Birg", "owed again")
	CoreEnv.Logout(env)
	local env2, K2 = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
	assert(Saved(K2).applied == "Birg" and Saved(K2).pending == "", "the owed pass runs at the next login")
	AllBirg(K2, "Birg after a relog", { ["ActionBars.slab"] = false, ["Crest.placement"] = "free" })
	assert(Saved(K2).marks["ActionBars.slab"] == false and Saved(K2).marks["Crest.placement"] == false, "the values Light left stay the player's")
	NoErrors(env2, K2, "relog")
end

-- Login and a profile switch never wear the bundle afresh; they finish a release change and drop dead marks.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	local marks = Saved(K).marks
	marks["Auras.buffs.iconSize"] = { value = 30 }
	K.Store.Module("Auras").buffs.iconSize = 30
	marks["Chat.retired"] = { value = true }
	marks["Gone.key"] = { value = 1 }
	local home = K.Store.ProfileName()
	assert(K.Store.CreateProfile("Other"))
	K.Store.SetProfile("Other")
	env.RunTimers()
	assert(Saved(K).applied == "" and next(Saved(K).marks) == nil, "a new profile wears nothing")
	K.Store.Module("Layout").preset = "Birg"
	K.Store.SetProfile(home)
	env.RunTimers()
	assert(K.Options.Read("Auras", "buffs.iconSize") == 31 and K.Options.Equal(Saved(K).marks["Auras.buffs.iconSize"], { value = 31 }), "a row whose value changed in a release takes the new value")
	assert(Saved(K).marks["Chat.retired"] == nil and Saved(K).marks["Gone.key"] == nil, "marks for keys that left are dropped")
	AllBirg(K, "Birg after a profile switch")
	K.Store.SetProfile("Other")
	env.RunTimers()
	assert(Saved(K).applied == "" and K.Options.Read("Crest", "placement") == K.Options.Default("Crest", "placement"), "a profile whose preset is Birg but wears no bundle stays as it is")
	CoreEnv.Logout(env)
	local env2, K2 = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
	assert(Saved(K2).applied == "" and K2.Options.Read("Crest", "placement") == K2.Options.Default("Crest", "placement"), "login does not wear the bundle afresh")
	NoErrors(env, K, "profiles")
	NoErrors(env2, K2, "profiles relog")
end

-- The Light journeys: Light, Birg, Light and Light, Birg, DPS keep the slab split and the crest free.
for _, last in ipairs({ "Light", "DPS" }) do
	local env, K = Boot()
	Apply(env, K, "DPS", { light = true })
	assert(K.Options.Read("ActionBars", "slab") == false and K.Options.Read("Crest", "placement") == "free", "Light splits the slab and frees the crest")
	Apply(env, K, "Birg")
	assert(Saved(K).marks["ActionBars.slab"] == false and Saved(K).marks["Crest.placement"] == false, "values Light left that equal Birg's are marked false, never given back")
	AllBirg(K, "Light, then Birg", { ["ActionBars.slab"] = false, ["Crest.placement"] = "free" })
	Apply(env, K, "DPS", { light = last == "Light" })
	AllDefault(K, "Light, Birg, " .. last, { ["ActionBars.slab"] = false, ["Crest.placement"] = "free" })
	NoErrors(env, K, "Light, Birg, " .. last)
end

-- Profiles.FromPreset takes the same path, and a hold left open by an error lets go on the next frame.
do
	local env, K = Boot()
	local ok, name = K.Profiles.FromPreset("Birg", "Birg profile")
	env.RunTimers()
	assert(ok and K.Store.ProfileName() == name and Saved(K).applied == "Birg", "a profile made from the Birg preset wears the bundle")
	AllBirg(K, "FromPreset")
	K.Setup.Bundle.Hold(true, "Birg")
	K.Options.Write("HudStyle", "style", "frames")
	assert(Saved(K).applied == "Birg", "the hold keeps the style change from running a pass")
	env.RunTimers()
	assert(Saved(K).applied == "", "the next frame releases the hold and the pass runs")
	AllDefault(K, "after the released hold")
	NoErrors(env, K, "FromPreset")
end

-- Birg picked from Frames in combat: the pass Setup asked for waits for the style, with or without a reload before combat ends.
for _, reload in ipairs({ true, false }) do
	local where = "Birg from Frames in combat" .. (reload and ", reloaded" or "")
	local env, K = Boot()
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	env.SetCombat(true)
	Apply(env, K, "Birg")
	assert(K.HudStyle.Current() == "frames" and K.HudStyle.Saved() == "medallions", where .. ": the style waits for combat to end")
	assert(Saved(K).pending == "Birg" and Saved(K).applied == "", where .. ": the pass Setup asked for is owed while the style waits, got pending " .. tostring(Saved(K).pending))
	if reload then
		CoreEnv.Logout(env)
		env, K = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
	else
		env.SetCombat(false)
		env.RunTimers()
	end
	assert(K.HudStyle.Current() == "medallions" and Saved(K).applied == "Birg" and Saved(K).pending == "", where .. ": the bundle is worn under Medallions")
	AllBirg(K, where)
	NoErrors(env, K, where)
end

-- Frames picked in combat while Birg is worn: the give-back waits for the style, with or without a reload, and keeps the opt-outs for the return.
for _, reload in ipairs({ true, false }) do
	local where = "Frames in combat" .. (reload and ", reloaded" or "")
	local env, K = Boot()
	Apply(env, K, "Birg")
	K.Options.Write("ActionBars", "bar1.fade", false)
	env.SetCombat(true)
	K.Options.Write("HudStyle", "style", "frames")
	assert(K.HudStyle.Current() == "medallions" and Saved(K).applied == "Birg" and Saved(K).pending == "-", where .. ": the give-back is owed while the style waits, got pending " .. tostring(Saved(K).pending))
	if reload then
		CoreEnv.Logout(env)
		env, K = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
	else
		env.SetCombat(false)
		env.RunTimers()
	end
	assert(K.HudStyle.Current() == "frames" and Saved(K).applied == "" and Saved(K).pending == "" and Saved(K).suspended == "Birg", where .. ": Frames suspends the bundle")
	AllDefault(K, where)
	assert(Saved(K).marks["ActionBars.bar1.fade"] == false, where .. ": the opt-out is kept for the return")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(Saved(K).applied == "Birg" and Saved(K).suspended == "", where .. ": Medallions resumes the bundle")
	AllBirg(K, where .. ", resumed", { ["ActionBars.bar1.fade"] = false })
	NoErrors(env, K, where)
end

-- A Frames profile switching to a Medallions profile whose preset is Birg but which never wore the bundle wears nothing afresh; Setup.Apply still does.
do
	local env, K = Boot()
	local home = K.Store.ProfileName()
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(K.Store.CreateProfile("Old Birg"))
	K.Store.SetProfile("Old Birg")
	env.RunTimers()
	K.Store.Module("Layout").preset = "Birg"
	K.Store.Module("HudStyle").style = "medallions"
	K.Store.SetProfile(home)
	env.RunTimers()
	assert(K.HudStyle.Current() == "frames", "the home profile is on Frames")
	K.Store.SetProfile("Old Birg")
	env.RunTimers()
	assert(K.HudStyle.Current() == "medallions" and K.Store.Module("Layout").preset == "Birg", "the switch brings Medallions and the Birg preset")
	assert(Saved(K).applied == "" and Saved(K).pending == "" and next(Saved(K).marks) == nil, "a profile switch does not wear the bundle afresh, got applied " .. tostring(Saved(K).applied))
	AllDefault(K, "a Frames profile, then a Birg profile with no bundle")
	Apply(env, K, "Birg")
	AllBirg(K, "Setup.Apply on that profile")
	NoErrors(env, K, "profile switch from Frames")
end

-- A module that did not load keeps its marks through a give-back, and gets its default back when it loads again.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	assert(K.Options.Read("Chat", "framing") == "bare", "Birg leaves chat bare")
	CoreEnv.Logout(env)
	local env2, K2 = Boot(CoreEnv.DeepCopy(env.KstyleUIDB), { Chat = true })
	assert(not K2.Store.Defaults("Chat"), "Chat did not load")
	Apply(env2, K2, "DPS")
	local face = K2.Tokens.FontPath("BarlowSemiBold")
	local chat = { ["Chat.framing"] = "bare", ["Chat.font"] = face, ["Chat.tabFont"] = face }
	assert(Saved(K2).applied == "", "DPS wears no bundle")
	for id, value in pairs(chat) do
		assert(K2.Options.Equal(Saved(K2).marks[id], { value = value }), "the mark for " .. id .. ", in a module that did not load, is kept")
	end
	for id, mark in pairs(Saved(K2).marks) do
		assert(chat[id], "only the unloaded module's marks stay: " .. id .. " " .. tostring(mark))
	end
	NoErrors(env2, K2, "DPS without Chat")
	CoreEnv.Logout(env2)
	local env3, K3 = Boot(CoreEnv.DeepCopy(env2.KstyleUIDB))
	for _, key in ipairs({ "framing", "font", "tabFont" }) do
		assert(K3.Options.Read("Chat", key) == K3.Options.Default("Chat", key), "chat's " .. key .. " gets its default back when its module loads again, got " .. tostring(K3.Options.Read("Chat", key)))
	end
	assert(Saved(K3).applied == "" and next(Saved(K3).marks) == nil, "the kept mark is settled")
	AllDefault(K3, "Birg, DPS without Chat, Chat back")
	NoErrors(env3, K3, "Chat back")
end

-- A setting the player picks while Birg is suspended or owed is theirs, even the default; a write inside Setup's hold is not.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(Saved(K).suspended == "Birg" and K.Options.Read("Chat", "framing") == "card", "Frames suspends Birg and gives chat its card back")
	K.Options.Write("Chat", "framing", "card")
	assert(Saved(K).marks["Chat.framing"] == false, "Framed card picked while Birg is suspended marks the row false")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(Saved(K).applied == "Birg" and K.Options.Read("Chat", "framing") == "card", "Medallions resumes Birg without stamping Bare over Framed card, got " .. tostring(K.Options.Read("Chat", "framing")))
	AllBirg(K, "resumed after Framed card", { ["Chat.framing"] = false })
	NoErrors(env, K, "a pick while suspended")
end
for _, reload in ipairs({ true, false }) do
	local where = "Framed card while Birg is owed" .. (reload and ", reloaded" or "")
	local env, K = Boot()
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	env.SetCombat(true)
	Apply(env, K, "Birg")
	assert(Saved(K).pending == "Birg", where .. ": the pass is owed")
	K.Options.Write("Chat", "framing", "card")
	assert(Saved(K).marks["Chat.framing"] == false, where .. ": the pick marks the row false")
	K.Setup.Bundle.Hold(true, "Birg")
	K.Options.Write("Meters", "damage.title", K.Options.Default("Meters", "damage.title"))
	K.Setup.Bundle.Hold(false)
	assert(Saved(K).marks["Meters.damage.title"] == nil, where .. ": a write inside Setup's hold is not the player's")
	if reload then
		CoreEnv.Logout(env)
		env, K = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
	else
		env.SetCombat(false)
		env.RunTimers()
	end
	assert(Saved(K).applied == "Birg" and Saved(K).pending == "", where .. ": the owed pass runs")
	assert(K.Options.Read("Chat", "framing") == "card", where .. ": Framed card stays, got " .. tostring(K.Options.Read("Chat", "framing")))
	AllBirg(K, where, { ["Chat.framing"] = false })
	NoErrors(env, K, where)
end

-- Marks a module kept while it did not load are given back in reverse list order when it loads: the bar fades before the slab joins.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	CoreEnv.Logout(env)
	local env2, K2 = Boot(CoreEnv.DeepCopy(env.KstyleUIDB), { ActionBars = true })
	Apply(env2, K2, "DPS")
	local kept = 0
	for id in pairs(Saved(K2).marks) do
		assert(id:match("^ActionBars%."), "only the unloaded module's marks stay: " .. id)
		kept = kept + 1
	end
	assert(kept == 15, "every ActionBars mark is kept, got " .. kept)
	NoErrors(env2, K2, "DPS without ActionBars")
	CoreEnv.Logout(env2)
	local index, order = {}, {}
	for i, row in ipairs(K2.Setup.Bundle.ROWS.Birg) do index[Id(row)] = i end
	local env3, K3 = Boot(CoreEnv.DeepCopy(env2.KstyleUIDB), nil, { before = function(core)
		core.Callbacks.Register("SettingChanged", "test", function(_, module, key)
			if module == "ActionBars" then order[#order + 1] = module .. "." .. key end
		end)
	end })
	assert(#order == 15, "every kept ActionBars mark is given back, got " .. #order)
	for i = 2, #order do
		assert(index[order[i]] < index[order[i - 1]], "the give-back runs in reverse list order: " .. order[i - 1] .. " then " .. order[i])
	end
	assert(order[#order] == "ActionBars.slab", "the slab joins last")
	assert(next(Saved(K3).marks) == nil, "the kept marks are settled")
	AllDefault(K3, "Birg, DPS without ActionBars, ActionBars back")
	NoErrors(env3, K3, "ActionBars back")
end

-- The two rows the owner took out on 2026-12-04 (Meters.damage.group and ActionBars.consumables.fade): Birg now leaves
-- the damage meter shown solo and the consumables bar unfaded and shown. A profile that wore the old bundle gets both
-- defaults back at its next login, as for any key that is no longer a row; a value the player set (marked false)
-- stays, and its mark goes.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	local marks = Saved(K).marks
	assert(K.Options.Read("Meters", "damage.group") == false and K.Options.Read("ActionBars", "consumables.fade") == false, "Birg leaves Only in a group off and the consumables bar unfaded")
	assert(K.Options.Read("ActionBars", "consumables.enabled") == true, "Birg shows the consumables bar")
	assert(marks["Meters.damage.group"] == nil and marks["ActionBars.consumables.fade"] == nil, "Birg marks neither")
	-- The old bundle's state, as a profile that wore it before this release saved it.
	K.Store.Module("Meters").damage.group = true
	K.Store.Module("ActionBars").consumables.fade = true
	marks["Meters.damage.group"] = { value = true }
	marks["ActionBars.consumables.fade"] = { value = true }
	CoreEnv.Logout(env)
	local db = CoreEnv.DeepCopy(env.KstyleUIDB)
	local env2, K2 = Boot(CoreEnv.DeepCopy(db))
	marks = Saved(K2).marks
	assert(Saved(K2).applied == "Birg", "Birg stays worn")
	assert(K2.Options.Read("Meters", "damage.group") == false, "the damage meter shows solo again after the login")
	assert(K2.Options.Read("ActionBars", "consumables.fade") == false, "the consumables bar stops fading after the login")
	assert(marks["Meters.damage.group"] == nil and marks["ActionBars.consumables.fade"] == nil, "the old marks go")
	AllBirg(K2, "Birg after the old rows went")
	NoErrors(env2, K2, "old rows given back")
	-- The player had set both by hand while Birg was worn: the bundle marked them false. They stay; the marks go.
	local mine, found = CoreEnv.DeepCopy(db), 0
	for _, profile in pairs(mine.profiles) do
		local bundle = type(profile) == "table" and profile.Bundle
		if type(bundle) == "table" and type(bundle.marks) == "table" and bundle.marks["Meters.damage.group"] ~= nil then
			bundle.marks["Meters.damage.group"], bundle.marks["ActionBars.consumables.fade"] = false, false
			found = found + 1
		end
	end
	assert(found == 1, "the saved profile holds the old marks")
	local env3, K3 = Boot(mine)
	marks = Saved(K3).marks
	assert(K3.Options.Read("Meters", "damage.group") == true and K3.Options.Read("ActionBars", "consumables.fade") == true, "a value the player set stays")
	assert(marks["Meters.damage.group"] == nil and marks["ActionBars.consumables.fade"] == nil, "and its false mark goes")
	NoErrors(env3, K3, "player's own values")
end

-- A row whose key a loaded module no longer registers drops its mark; a row whose value no longer fits gives its key back; a module that did not load keeps its marks.
do
	local env, K = Boot()
	Apply(env, K, "Birg")
	K.Options.Write("Cooldowns", "utility.onlyCooling", false)
	local marks = Saved(K).marks
	assert(type(marks["Cooldowns.utility.frame"]) == "table" and marks["Cooldowns.utility.onlyCooling"] == false and type(marks["Cooldowns.utility.timerY"]) == "table", "the tray rows are marked")
	CoreEnv.Logout(env)
	local db = env.KstyleUIDB
	local env2, K2 = Boot(CoreEnv.DeepCopy(db), nil, { edit = function(name, defaults)
		if name == "Cooldowns" then
			defaults.utility.frame, defaults.utility.onlyCooling = nil, nil
			defaults.utility.timerY = "0"
		end
	end })
	marks = Saved(K2).marks
	assert(Saved(K2).applied == "Birg", "Birg stays worn")
	assert(marks["Cooldowns.utility.frame"] == nil, "a worn row whose key left its loaded module drops its mark")
	assert(marks["Cooldowns.utility.onlyCooling"] == nil, "an opt-out whose key left its loaded module drops its mark")
	assert(marks["Cooldowns.utility.timerY"] == nil and K2.Options.Read("Cooldowns", "utility.timerY") == "0", "a row whose value no longer fits gives its key back, got " .. tostring(K2.Options.Read("Cooldowns", "utility.timerY")))
	assert(type(marks["Cooldowns.utility.columns"]) == "table", "the module's other rows stay marked")
	NoErrors(env2, K2, "keys that left Cooldowns")
	local env3, K3 = Boot(CoreEnv.DeepCopy(db), { Cooldowns = true })
	marks = Saved(K3).marks
	assert(type(marks["Cooldowns.utility.frame"]) == "table" and marks["Cooldowns.utility.onlyCooling"] == false and type(marks["Cooldowns.utility.columns"]) == "table", "a module that did not load keeps every mark")
	NoErrors(env3, K3, "Cooldowns unloaded")
end

print("test-setup-bundle: ok")
