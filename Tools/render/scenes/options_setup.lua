-- options_setup.lua: one real Options page or setup step at a chosen window scale for G4/G9 evidence; RENDER_LOOK wears a Look, RENDER_ADDON lists loaded addons (comma separated), RENDER_SETUP_FEATURES=off turns the big pictures and Looks off, RENDER_CONTROLS_ROW=off hides the Keyboard and Gamepad choice, RENDER_SETUP_PICK clicks a layout or HUD style card, RENDER_MOTION=full|reduced|off sets Motion, and RENDER_SETUP_POINT points at a layout or arrangement card; RENDER_GO=N presses Enter on RENDER_QUERY and waits N ticks, RENDER_POLISH=off switches off the v0.3.0 search, preview and motion switches, and RENDER_FINE_PLACEMENT=on turns Show fine placement on.
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local W = O.W

return Common.Run(function()
	local profile = {}
	local unitFrames = os.getenv("RENDER_PAGE") == "UnitFrames"
	if unitFrames then profile.UnitFrames = { enabled = true, edit = "target" } end
	if os.getenv("RENDER_OPTIONS_FINISH") == "previous" then
		profile.OptionsPresentation = { tasks = false, synonyms = false, preview = false, switches = false, samples = false, columns = false, readableText = false }
		profile.Setup = { layoutPictures = false, readableNotes = false }
	end
	if os.getenv("RENDER_SETUP_FEATURES") == "off" then
		profile.Setup = profile.Setup or {}
		profile.Setup.bigPictures, profile.Setup.looks = false, false
	end
	if os.getenv("RENDER_CONTROLS_ROW") == "off" then
		profile.Setup = profile.Setup or {}
		profile.Setup.controls = false
	end
	local loader = unitFrames and dofile("Tools/regression/unitframes_env.lua") or O
	local env, K = loader.New(Common.ScreenOpts({
		saved = Gallery.Saved(profile),
		setup = function(env)
			Gallery.Setup(env)
			-- RENDER_ADDON names the loaded addons, comma separated; the client lists them so setup offers Your addons.
			local addons = {}
			for name in (os.getenv("RENDER_ADDON") or ""):gmatch("[^,]+") do addons[#addons + 1] = name end
			env.C_AddOns = {
				IsAddOnLoaded = function(name)
					for _, loaded in ipairs(addons) do if loaded == name then return true end end
					return false
				end,
				GetNumAddOns = function() return #addons end,
				GetAddOnInfo = function(index)
					local name = addons[index]
					if name then return name, name, "", true, "", "INSECURE" end
				end,
				DoesAddOnExist = function() return true end,
				LoadAddOn = function(name)
					if name == "KstyleUI_Options" and not env._addons[name] then Load(O.Files(), env) end
					return true
				end,
			}
		end,
	}))
	if os.getenv("RENDER_FINE_PLACEMENT") == "on" then K.Store.Account().optionsFinePlacement = true end
	if os.getenv("RENDER_POLISH") == "off" then
		local account = K.Store.Account()
		account.optionsSearchJump, account.optionsPreviewAll, account.motionOneStyle = false, false, false
	end
	-- The Controls row shows only with the Action Bars settings it writes, which this scene's modules lack.
	local BARS = { bar1 = { buttons = 12, split = "off" }, bar2 = { buttons = 12, split = "off" }, useTray = true }
	if os.getenv("RENDER_SUBJECT") ~= "setup" and not K.Store.Defaults("ActionBars") then K.Store.RegisterDefaults("ActionBars", BARS) end
	local key
	if (os.getenv("RENDER_LOOK") or "") ~= "" then assert(K.Setup.Looks.Apply(os.getenv("RENDER_LOOK"))) end
	if os.getenv("RENDER_MOTION") then assert(K.Motion.SetLevel(os.getenv("RENDER_MOTION"))) end
	if os.getenv("RENDER_SUBJECT") == "setup" then
		for _, name in ipairs(K.Setup.PICKER) do K.Modules.Register(W.CoreEnv.Module(name.name, name.name == "ActionBars" and { defaults = BARS } or nil)) end
		assert(K.Setup.Open(true))
		assert(K.Setup.Go(tonumber(os.getenv("RENDER_SETUP_STEP")) or 4))
		key = "setup.window"
	else
		local page = os.getenv("RENDER_PAGE")
		assert(K.Options.Open(page ~= "" and page or nil))
		if unitFrames then
			for _, element in ipairs(K.Layout.Elements()) do
				if element.module == "UnitFrames" then K.Layout.Element(element.key).frame:Hide() end
			end
		end
		key = "Options.Window"
	end
	K.Layout.Set(key, "scale", tonumber(os.getenv("RENDER_WINDOW_SCALE")) or 1)
	env.RunTimers()
	Gallery.Ticks(W, env, 40)
	env.RunTimers()
	local pick, point = os.getenv("RENDER_SETUP_PICK"), os.getenv("RENDER_SETUP_POINT")
	if (pick and pick ~= "" or point and point ~= "") and not K.Setup.window then
		error("RENDER_SETUP_PICK and RENDER_SETUP_POINT click and point at setup cards, so they need RENDER_SUBJECT=setup", 0)
	end
	if pick and pick ~= "" then
		assert(K.Setup.window.cards[pick] or K.Setup.window.styleCards[pick], pick).onClick()
		Gallery.Ticks(W, env, 40)
	end
	if point and point ~= "" then
		W.Enter(assert(K.Setup.window.cards[point] or K.Setup.window.arrangeCards[point], point))
		Gallery.Ticks(W, env, 40)
	end
	if os.getenv("RENDER_SECTION") and env._addons.KstyleUI_Options then
		local options = env._addons.KstyleUI_Options
		for i, item in ipairs(options.Window.State().items) do
			if item.kind == "header" and item.label == os.getenv("RENDER_SECTION") then options.Window.Parts().content:ScrollToIndex(i, true, "TOP"); break end
		end
		Gallery.Ticks(W, env, 40)
	end
	if os.getenv("RENDER_TARGET") == "ornaments" and env._addons.KstyleUI_Options then
		local options = env._addons.KstyleUI_Options
		for i, item in ipairs(options.Window.State().items) do
			if item.module == "Widgets" and item.key == "ornaments" then options.Window.Parts().content:ScrollToIndex(i, true, "TOP"); break end
		end
	end
	local query = os.getenv("RENDER_QUERY")
	if query and env._addons.KstyleUI_Options then
		local parts = env._addons.KstyleUI_Options.Window.Parts()
		parts.search:SetText(query)
		parts.search:GetScript("OnTextChanged")(parts.search, true)
		Gallery.Ticks(W, env, 40)
		local go = tonumber(os.getenv("RENDER_GO") or "")
		if go then
			parts.search:GetScript("OnEnterPressed")(parts.search)
			Gallery.Ticks(W, env, go)
		end
	end
	local err = Common.Errors(env, K)
	assert(not err, tostring(err))
	return Gallery.Build(env)
end)
