-- test-nameplates-settings.lua: KstyleUI_Nameplates' rules, settings page, Layout element, preview and nameplate CVars.
local N = dofile("Tools/regression/nameplates_env.lua")
local Raises = N.CoreEnv.Raises
local Last = N.Last

-- The pure rules ------------------------------------------------------------------------------------

do
	local env, _, ns = N.New({ enable = false })
	local Logic = ns.Logic
	assert(type(Logic) == "table", "the module exposes its rules as Logic")

	-- Threat: a tank wants aggro, everyone else does not. nil means the unit is not on the threat list.
	assert(Logic.ThreatState(3, true) == "safe" and Logic.ThreatState(2, true) == "warning")
	assert(Logic.ThreatState(1, true) == "warning" and Logic.ThreatState(0, true) == "danger")
	assert(Logic.ThreatState(0, false) == nil and Logic.ThreatState(1, false) == "warning")
	assert(Logic.ThreatState(2, false) == "danger" and Logic.ThreatState(3, false) == "danger")
	assert(Logic.ThreatState(nil, true) == nil and Logic.ThreatState(nil, false) == nil)
	assert(Logic.ThreatState(env.Secret(3), true) == nil, "a secret status gives no state")
	assert(Logic.ThreatState(7, false) == nil and Logic.ThreatState("3", true) == nil, "nonsense gives no state")

	-- The colour a bar uses.
	assert(Logic.ColorKind("class", true, false) == "class")
	assert(Logic.ColorKind("class", false, false) == "reaction", "NPCs have no class colour")
	assert(Logic.ColorKind("reaction", true, false) == "reaction")
	assert(Logic.ColorKind("custom", true, false) == "custom")
	assert(Logic.ColorKind("custom", true, true) == "tapped", "a tapped unit is grey whatever the source")

	-- Classification markers.
	assert(Logic.MarkerColor("elite") == "neutral" and Logic.MarkerColor("worldboss") == "hostile")
	assert(Logic.MarkerColor("rare") == "rare" and Logic.MarkerColor("rareelite") == "rare")
	assert(Logic.MarkerColor("normal") == nil and Logic.MarkerColor("minus") == nil and Logic.MarkerColor(nil) == nil)
	assert(Logic.MarkerColor(env.Secret("elite")) == nil, "a secret classification is never used as a key")

	-- Level text.
	assert(Logic.LevelText(60) == "60" and Logic.LevelText(-1) == "??" and Logic.LevelText(0) == nil)
	assert(Logic.LevelText(env.Secret(5)) == nil and Logic.LevelText(nil) == nil)

	-- The plate's scale turns plate units into KstyleUI root units.
	assert(Logic.PlateScale(0.5, 1) == 0.5 and Logic.PlateScale(0.711, 0.64) > 1.1)
	assert(Logic.PlateScale(env.Secret(1), 1) == 1 and Logic.PlateScale(1, 0) == 1 and Logic.PlateScale(nil, 1) == 1)
	-- With "Shrink distant plates" on, the plate's reference is its base's parent times UIParent's
	-- scale, because the game scales a base by UIParent's effective scale times the plate's own factor.
	assert(N.Same(Logic.ShrinkReference(1, 0.64), 0.64) and N.Same(Logic.ShrinkReference(2, 0.5), 1))
	assert(Logic.ShrinkReference(env.Secret(1), 0.64) == nil and Logic.ShrinkReference(1, 0) == nil and Logic.ShrinkReference(nil, 1) == nil)
	assert(Logic.PlateScale(0.711, Logic.ShrinkReference(nil, 1)) == 1, "a missing reference leaves the plate at scale 1")

	-- The CVar plan: names and values for the game, in a fixed order.
	local plan = Logic.CVarPlan({ maxDistance = 45, verticalDistance = 0, stacking = "enemy", selectedScale = 1.25, minScale = 0.8, clickSize = 3 })
	local byName = {}
	for _, entry in ipairs(plan) do
		byName[entry.name .. (entry.index and ("[" .. entry.index .. "]") or "")] = entry.value
	end
	assert(byName.nameplateMaxDistance == "45" and byName.nameplateMaxVerticalDistance == "0")
	assert(byName.nameplateSelectedScale == "1.25" and byName.nameplateMinScale == "0.8" and byName.nameplateSize == "3")
	assert(byName["nameplateStackingTypes[1]"] == true and byName["nameplateStackingTypes[2]"] == false)
	assert(byName.nameplateMotion == nil, "an unproven legacy CVar is never in the plan")
	plan = Logic.CVarPlan({ maxDistance = 45, verticalDistance = 0, stacking = "none", selectedScale = 1, minScale = 1, clickSize = 2 })
	for _, entry in ipairs(plan) do
		assert(entry.name ~= "nameplateMotion", "no stacking does not introduce a legacy CVar")
		if entry.name == "nameplateStackingTypes" then
			assert(entry.value == false, "no stacking clears both bits")
		end
	end
end

-- The settings page: every row validates at load, and the rules from the spec are there -------------

do
	local env, K, ns = N.New({ enable = false })
	local schema = K.Options.Get("Nameplates")
	assert(type(schema) == "table" and #schema > 0, "the module registers its settings page")
	assert(type(schema.preview) == "function", "the page has a live preview")
	local rows = {}
	for _, row in ipairs(schema) do
		if row.key then
			rows[row.key] = row
		end
	end
	local function need(key, kind)
		assert(rows[key], "the settings page needs " .. key)
		assert(rows[key].type == kind, key .. " is a " .. kind .. " row")
	end
	need("font", "font")
	need("shrinkDistant", "toggle")
	assert(ns.Settings.Get("shrinkDistant") == false, "plates hold their size by default")
	for _, text in ipairs({ "name", "level", "healthText" }) do
		need(text .. ".show", "toggle")
		need(text .. ".size", "slider")
		need(text .. ".outline", "dropdown")
	end
	need("health.texture", "texture")
	need("health.orientation", "dropdown")
	need("health.reverse", "toggle")
	for _, kind in ipairs({ "enemy", "friendly" }) do
		need(kind .. ".colorSource", "dropdown")
		need(kind .. ".color", "color")
		local values = {}
		for _, option in ipairs(rows[kind .. ".colorSource"].options) do
			values[option.value] = true
		end
		assert(values.class and values.reaction and values.custom, kind .. " colour source offers class, reaction and custom")
	end
	need("threat.display", "dropdown")
	for _, key in ipairs({ "safe", "warning", "danger" }) do
		need("threat." .. key, "color")
	end
	need("target.colorSource", "dropdown")
	need("target.color", "color")
	need("focus.color", "color")
	need("markers.raidSize", "slider")
	need("cvars.enabled", "toggle")
	need("cvars.maxDistance", "slider")
	need("cvars.stacking", "dropdown")
	assert(rows["target.color"].showWhen(K.Store.Module("Nameplates")) == true, "the gold outline uses the custom colour by default")

	-- A game setting the client does not have hides its row instead of showing a slider that does nothing.
	local settings = K.Store.Module("Nameplates")
	assert(rows["cvars.maxDistance"].showWhen and rows["cvars.maxDistance"].showWhen(settings), "the distance row shows while the client has the CVar")
	assert(rows["cvars.verticalDistance"].showWhen(settings), "and so does the height row")
	local distance, height = env._cvars.nameplateMaxDistance, env._cvars.nameplateMaxVerticalDistance
	env._cvars.nameplateMaxDistance, env._cvars.nameplateMaxVerticalDistance = nil, nil
	assert(not rows["cvars.maxDistance"].showWhen(settings), "a client without nameplateMaxDistance hides the distance row")
	assert(not rows["cvars.verticalDistance"].showWhen(settings), "and one without nameplateMaxVerticalDistance hides the height row")
	env._cvars.nameplateMaxDistance, env._cvars.nameplateMaxVerticalDistance = distance, height

	-- A value the setting does not allow reads as the default, with one devlog line.
	K.Store.Module("Nameplates").threat.display = "sparkles"
	assert(ns.Settings.Get("threat.display") == "glow", "an unknown choice reads as the default")
	K.Store.Module("Nameplates").name.size = 400
	assert(ns.Settings.Get("name.size") == rows["name.size"].max, "a size out of range clamps")
	K.Store.Module("Nameplates").enemy.color = { r = 2, g = 0, b = 0 }
	local hr = K.Tokens.Color("plateHostile")
	assert(ns.Settings.Get("enemy.color").r == hr, "a colour out of range reads as the default")
	Raises(function() ns.Settings.Get("nope") end, "unknown setting", "an unknown key")
end

-- The Layout element: a sample plate that sizes every plate ------------------------------------------

do
	local env, K, ns = N.New()
	local el = K.Layout.Element("nameplates.plate")
	assert(el, "the module registers the sample plate with Layout")
	assert(el.module == "Nameplates" and el.opts.resizable, "the sample is resizable and belongs to the module")
	assert(not ns.Sample:IsShown(), "the sample hides outside Layout Mode")
	N.Add(env, "nameplate1")
	local plate = ns.Plates.Get("nameplate1")
	local width = K.Layout.Get("nameplates.plate").width
	assert(width == ns.Plate.DEFAULT_WIDTH and plate.health.opts.width == ns.Medallions.WIDTH, "at the sample's default width, plates take the Medallions width")
	assert(K.Layout.Set("nameplates.plate", "width", 180))
	assert(plate.health.opts.width == K.Layout.Get("nameplates.plate").width and plate.health.opts.width ~= width, "resizing the sample resizes every plate")
	assert(K.Layout.Set("nameplates.plate", "height", 16))
	assert(plate.health.opts.height == K.Layout.Get("nameplates.plate").height, "and their height")

	assert(K.Layout.Enter(), "Layout Mode opens")
	assert(ns.Sample:IsShown(), "the sample shows in Layout Mode")
	K.Layout.Exit(true)
	assert(not ns.Sample:IsShown(), "and hides after it")
	assert(K.Layout.Enter())
	assert(ns.Sample:IsShown(), "the sample shows when Layout Mode opens again")
	K.Layout.Mode.Overlay():Hide()
	assert(not ns.Sample:IsShown(), "and hides when Layout Mode's overlay hides")
	K.Layout.Exit(true)
end

-- With Nameplates off, Layout Mode neither shows the sample nor makes any call on it -------------------

do
	local function Calls(frame, into)
		into = into or {}
		for _, call in ipairs(frame._calls) do
			if not call.method:find("^Get") and not call.method:find("^Is") then into[#into + 1] = call.method end
		end
		for _, region in ipairs({ frame:GetRegions() }) do Calls(region, into) end
		for _, child in ipairs({ frame:GetChildren() }) do Calls(child, into) end
		return into
	end
	local function Forget(frame)
		frame._calls = {}
		for _, region in ipairs({ frame:GetRegions() }) do Forget(region) end
		for _, child in ipairs({ frame:GetChildren() }) do Forget(child) end
	end
	local function Quiet(env, ns, what)
		assert(not ns.Sample:IsShown(), what .. ": the sample stays hidden")
		local calls = Calls(ns.Sample)
		assert(#calls == 0, what .. ": no call reaches the sample, got " .. #calls .. ", the first " .. tostring(calls[1]))
		assert(#env._errors == 0, what .. ": no error: " .. tostring(env._errors[1]))
	end

	local env, K, ns = N.New()
	Forget(ns.Sample)
	assert(K.Layout.Enter())
	assert(#Calls(ns.Sample) > 0 and ns.Sample:IsShown(), "with Nameplates on, Layout Mode shows the sample, so finding no call on it later means something")
	K.Layout.Exit(true)
	K.Modules.Disable("Nameplates")
	env.RunTimers()
	Forget(ns.Sample)
	assert(K.Layout.Enter())
	env.RunTimers()
	Quiet(env, ns, "Nameplates off, Layout Mode opens")
	K.Layout.Exit(true)
	env.RunTimers()
	Quiet(env, ns, "Nameplates off, Layout Mode closes by its button")
	assert(K.Layout.Enter())
	K.Layout.Mode.Overlay():Hide()
	env.RunTimers()
	Quiet(env, ns, "Nameplates off, Layout Mode's overlay hides")
	K.Layout.Exit(false)
	env.RunTimers()
	Quiet(env, ns, "Nameplates off, Layout Mode closes without saving")

	assert(K.Layout.Enter())
	K.Modules.Enable("Nameplates")
	env.RunTimers()
	assert(ns.Sample:IsShown(), "Nameplates turned on while Layout Mode is open shows the sample at once")
	K.Modules.Disable("Nameplates")
	env.RunTimers()
	assert(not ns.Sample:IsShown(), "Nameplates turned off while Layout Mode is open hides the sample at once")
	Forget(ns.Sample)
	K.Layout.Exit(true)
	env.RunTimers()
	Quiet(env, ns, "Nameplates turned off in Layout Mode, then Layout Mode closes")
	K.Modules.Enable("Nameplates")
	env.RunTimers()
	assert(not ns.Sample:IsShown(), "Nameplates turned on outside Layout Mode leaves the sample hidden")
	assert(K.Layout.Enter())
	assert(ns.Sample:IsShown(), "and Layout Mode shows it again")
	K.Layout.Exit(true)
	assert(not ns.Sample:IsShown(), "and hides it on leaving")
end

do
	local function NameplatesHooks(overlay)
		local n = 0
		for _, call in ipairs(overlay._calls) do
			local handler = call.method == "HookScript" and call.args[1] == "OnHide" and call.args[2]
			if handler and debug.getinfo(handler, "S").source:find("KstyleUI_Nameplates/", 1, true) then n = n + 1 end
		end
		return n
	end

	local env, K, ns = N.New()
	K.Modules.Disable("Nameplates")
	env.RunTimers()
	assert(K.Layout.Enter())
	local overlay = K.Layout.Mode.Overlay()
	assert(NameplatesHooks(overlay) == 0, "Nameplates off when Layout Mode first opens hooks nothing on its overlay")
	K.Modules.Enable("Nameplates")
	env.RunTimers()
	assert(NameplatesHooks(overlay) == 1 and ns.Sample:IsShown(), "Nameplates turned on in Layout Mode hooks the overlay once and shows the sample")
	overlay:Hide()
	assert(not ns.Sample:IsShown(), "and the overlay hiding hides the sample")
	K.Layout.Exit(true)
	assert(K.Layout.Enter())
	assert(NameplatesHooks(overlay) == 1, "Layout Mode opened again does not hook its overlay twice")
	K.Layout.Exit(true)
	assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
end

-- A stop that throws, here on a plate the client refuses, still hides the sample first.
do
	local env, K, ns = N.New()
	local base = N.Add(env, "nameplate1")
	assert(K.Layout.Enter())
	assert(ns.Sample:IsShown(), "the sample shows in Layout Mode")
	base.UnitFrame._denied = true
	K.Modules.Disable("Nameplates")
	env.RunTimers()
	assert(K.ErrorCount() > 0, "the stop throws on the refused plate, so the sample hiding after it means something")
	assert(not ns.Sample:IsShown(), "a stop that throws leaves the sample hidden in Layout Mode")
	K.Layout.Exit(true)
	assert(not ns.Sample:IsShown(), "and after it")
end

-- The live preview -----------------------------------------------------------------------------------

do
	local env, K = N.New()
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	local preview = K.Options.Preview("Nameplates")(parent)
	assert(type(preview) == "table" and preview:GetParent() == parent, "the preview builds inside the pane")
	assert(type(preview.Refresh) == "function", "the preview refreshes after a setting changes")
	local sample = preview.plates[1]
	K.Options.Write("Nameplates", "name.size", 15)
	preview:Refresh()
	assert(Last(sample.name, "SetFont")[2] == 15, "the preview follows the settings")
	-- The settings pane rescales the preview and restyles what is under it; the plates take the new scale and the
	-- preview stacks them again, just as a fresh layout at that scale does.
	local function Stacked()
		local out = {}
		for _, plate in ipairs(preview.plates) do
			local holder = plate:GetParent()
			local _, _, _, x, y = plate:GetPoint(1)
			out[#out + 1] = string.format("%.4f %.4f %.4f %s %s", holder:GetWidth(), holder:GetHeight(), holder:GetScale(), tostring(x), tostring(y))
		end
		return table.concat(out, " | ")
	end
	preview:SetScale(0.73)
	K.Widgets.RestyleUnder({ [preview] = true })
	local restyled = Stacked()
	preview:Refresh()
	assert(restyled == Stacked(), "the preview rescaled and restyled stacks its plates as a fresh layout at that scale does\n  restyled: " .. restyled .. "\n  fresh:    " .. Stacked())
	assert(#env._errors == 0, "the preview raised no error: " .. tostring(env._errors[1]))
end

-- Nameplate CVars: only when asked, only out of combat, back to the player's values when turned off ----

for _, manage in ipairs({ false, true }) do
	local env, K = N.New()
	K.Options.Write("Nameplates", "personalResource", false)
	K.Options.Write("Nameplates", "cvars.enabled", manage)
	assert(env._cvars.nameplateShowSelf == "0", "the personal-resource choice hides the display")
	K.Modules.Disable("Nameplates")
	assert(env._cvars.nameplateShowSelf == "1", "disabling gives the player's personal-resource value back")
	env.SetCombat(true)
	K.Modules.Enable("Nameplates")
	assert(env._cvars.nameplateShowSelf == "1", "re-enabling in combat waits to apply the choice")
	env.SetCombat(false)
	assert(K.Store.Module("Nameplates").personalResource == false and env._cvars.nameplateShowSelf == "0",
		"re-enabling must apply the personal-resource choice again, with management on or off")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K, ns = N.New()
	for _, write in ipairs(env._cvarWrites) do
		assert(write.name == "nameplateMinScale" or write.name == "nameplateMaxScale" or write.name == "nameplateSelectedScale"
			or write.name == "nameplateShowSelf", "by default the module writes only personal resource and held scale CVars, got " .. tostring(write.name))
	end
	K.Options.Write("Nameplates", "cvars.enabled", true)
	assert(env._cvars.nameplateMaxDistance == tostring(ns.Settings.Get("cvars.maxDistance")), "turning CVars on applies the distance")
	assert(env._stacking[1] == true and env._stacking[2] == false, "stacking applies to enemies by default")

	env.SetCombat(true)
	K.Options.Write("Nameplates", "cvars.maxDistance", 30)
	assert(env._cvars.nameplateMaxDistance ~= "30", "a change in combat waits")
	env.SetCombat(false)
	assert(env._cvars.nameplateMaxDistance == "30", "and applies when combat ends")

	K.Options.Write("Nameplates", "cvars.enabled", false)
	assert(env._cvars.nameplateMaxDistance == "60" and env._cvars.nameplateSize == "2", "turning CVars off restores the player's values")
	assert(env._stacking[1] == false and env._stacking[2] == false, "and clears the stacking bits")
end

do
	local env, K = N.New({ noBitfield = true, motion = true })
	K.Options.Write("Nameplates", "cvars.enabled", true)
	assert(env._cvars.nameplateMotion == "0", "without nameplateStackingTypes, stacking leaves unproven legacy CVars alone")
	K.Modules.Disable("Nameplates")
	env.RunTimers()
	assert(env._cvars.nameplateMotion == "0", "disabling the module still leaves the legacy CVar unchanged")
end

do
	local env, K = N.New({ saved = nil })
	env._cvars.nameplateSelectedScale = nil
	local from = #env._cvarWrites
	K.Options.Write("Nameplates", "cvars.enabled", true)
	local wrote = false
	for i = from + 1, #env._cvarWrites do
		wrote = wrote or env._cvarWrites[i].name == "nameplateSelectedScale"
	end
	assert(not wrote, "a CVar the client lacks is skipped")
	local logged = false
	for _, entry in ipairs(K.Store.Data().devlog) do
		logged = logged or (entry.module == "Nameplates" and entry.message:find("nameplateSelectedScale", 1, true) ~= nil)
	end
	assert(logged, "and logged")
end

print("nameplates settings ok")
