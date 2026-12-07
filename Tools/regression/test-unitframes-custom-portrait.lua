-- test-unitframes-custom-portrait.lua: the player's Custom image portrait style (DC-20261207-8). Only the player frame offers it, with a note that says where the file goes; another frame's saved custom value falls back to Character portrait. Under Birg's thin-line frames, the Medallions slab and Frames, the picture draws on its own texture over the usual portrait, through the same mask, so the bust or 2D portrait still draws underneath when the file is missing. Mirror portrait and Portrait zoom crop it (and show under Medallions only for it), a portrait update keeps it, a dead player's picture greys with the bust, a file SetTexture reports missing leaves the layer hidden, switching the style or Portrait off hides and clears it on the disc and the flat portrait alike, nothing is made while it is off, a frame shown again after a change made while hidden draws it, a picture made while hidden and chosen again once shown draws, and a first choice or a Plate to Standard change made in combat shows it once combat ends, with nothing the game blocks.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local BUST = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\Medallions\\Bust_Dwarf_SHAMAN_2.png"
local IMAGE = "Interface\\AddOns\\KstyleUI_Custom\\Portrait.png"

local function New(frames)
	return U.New({
		frames = frames,
		setup = function(e)
			local me = e._units.player
			me.class, me.race, me.sex = "SHAMAN", "Dwarf", 2
		end,
		before = function(_, core)
			core.MedallionAssets = { portraits = { Dwarf = { SHAMAN = { [2] = { bust = BUST, badge = BUST } } } } }
		end,
	})
end

local function NoErrors(env, K, where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function Near(a, b)
	return type(a) == "number" and math.abs(a - b) < 1e-6
end

local function Coords(texture)
	return W.LastCall(texture, "SetTexCoord")
end

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden is not drawn when it shows.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(ns, what)
	local uf = ns.Frames.Get("player")
	assert(uf.views[1].button:IsVisible(), "the player's frame shows " .. what)
	local undrawn = Undrawn(uf.holder, {})
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown textures have an invalid rect, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
end

-- The setting: a player-only choice with its note, validated per frame.
do
	local env, K, ns = New()
	local Settings = ns.Settings
	local function values(kind)
		local out = {}
		for _, option in ipairs(K.Options.Row("UnitFrames", kind .. ".portraitStyle").options) do out[option.value] = true end
		return out
	end
	local player = values("player")
	assert(player.portrait and player.class and player.custom, "the player's Portrait style offers Character portrait, Class icon and Custom image")
	for _, kind in ipairs({ "target", "targettarget", "focus", "focustarget", "pet", "boss" }) do
		assert(not values(kind).custom, kind .. ": only the player frame offers Custom image")
	end
	assert(Settings.PORTRAIT_IMAGE == IMAGE, "the picture's path is the player's own folder, outside KstyleUI's, which an update replaces")
	K.Store.Module("UnitFrames").target.portraitStyle = "custom"
	assert(Settings.Value("target", "portraitStyle") == "portrait", "a saved custom value on another frame falls back to Character portrait")
	K.Store.Module("UnitFrames").target.portraitStyle = nil

	local note
	for _, row in ipairs(K.Options.Get("UnitFrames")) do
		if row.type == "note" and row.scope and row.scope.value == "player" and row.label:find("Portrait.png", 1, true) then note = row end
	end
	assert(note, "a note under Portrait style says where the picture goes")
	for _, part in ipairs({ "World of Warcraft\\_forever_\\Interface\\AddOns\\KstyleUI_Custom", "square PNG", "256 by 256", "/reload", "restart the game", "your usual portrait should show", "check the file's name, size and folder" }) do
		assert(note.label:find(part, 1, true), "the note says " .. part)
	end
	local settings = K.Store.Module("UnitFrames")
	K.Options.Write("UnitFrames", "edit", "player")
	local mirror, zoom = K.Options.Row("UnitFrames", "player.portraitMirror"), K.Options.Row("UnitFrames", "player.portraitZoom")
	assert(not note.showWhen(settings) and not mirror.showWhen(settings) and not zoom.showWhen(settings),
		"under Medallions, Character portrait shows no note, and the painted bust keeps its own crop")
	K.Options.Write("UnitFrames", "player.portraitStyle", "custom")
	env.RunTimers()
	assert(note.showWhen(settings) and mirror.showWhen(settings) and zoom.showWhen(settings), "Custom image shows the note, Mirror portrait and Portrait zoom")
	assert(not K.Options.Row("UnitFrames", "player.classZoom").showWhen(settings), "Class icon zoom stays hidden")
	K.Options.Write("UnitFrames", "player.portrait", false)
	assert(not note.showWhen(settings) and not mirror.showWhen(settings), "Portrait off hides the note and the crop rows")
	K.Options.Write("UnitFrames", "player.portrait", true)
	settings.target.portraitStyle = "custom"
	K.Options.Write("UnitFrames", "edit", "target")
	assert(not K.Options.Row("UnitFrames", "target.portraitMirror").showWhen(settings) and not K.Options.Row("UnitFrames", "target.portraitZoom").showWhen(settings),
		"a saved custom value on the target shows no crop rows under Medallions, since the target's disc keeps its bust")
	settings.target.portraitStyle = nil
	NoErrors(env, K, "settings")
end

-- Medallions: Birg's thin-line disc, then the slab.
for _, form in ipairs({ "line", "slab" }) do
	local env, K, ns = New()
	local function Write(key, value)
		K.Options.Write("UnitFrames", key, value)
		env.RunTimers()
	end
	Write("lineFrames", form == "line")
	local view = ns.Frames.Get("player").views[1]
	assert(view.form == form, "the player's frame is a " .. form .. " frame, got " .. tostring(view.form))
	local m = view.medallion
	assert(m.portrait:GetTexture() == BUST, form .. ": the painted bust shows")
	assert(m.portrait.overImage == nil, form .. ": nothing is made while Custom image is off")

	Write("player.portraitStyle", "custom")
	local image = m.portrait.overImage
	assert(image and image:IsShown() and image:GetTexture() == IMAGE, form .. ": the picture shows from the player's folder")
	assert(m.portrait:GetTexture() == BUST and m.portrait:IsShown(), form .. ": the bust still draws underneath, so a missing file leaves the usual portrait")
	assert(image:GetMaskTexture(1) == m.mask and image:GetNumMaskTextures() == 1, form .. ": the disc's round mask cuts the picture")
	local layer, sublevel = image:GetDrawLayer()
	assert(layer == "BORDER" and sublevel == 1 and select(2, m.portrait:GetDrawLayer()) == 0, form .. ": the picture draws just over the bust, under the sheen and the ring")
	assert(image:GetParent() == m, form .. ": the picture belongs to the disc")
	local c = Coords(image)
	assert(c[1] == 0 and c[2] == 1 and c[3] == 0 and c[4] == 1, form .. ": uncropped at the defaults")
	Drawn(ns, form .. ", Custom image chosen while the frame shows")

	Write("player.portraitMirror", true)
	Write("player.portraitZoom", 0.2)
	c = Coords(image)
	assert(Near(c[1], 0.9) and Near(c[2], 0.1) and Near(c[3], 0.1) and Near(c[4], 0.9), form .. ": Mirror portrait and Portrait zoom crop the picture")
	env.FireEvent("UNIT_PORTRAIT_UPDATE", "player")
	env.RunTimers()
	assert(m.portrait.overImage == image and image:IsShown() and Near(Coords(image)[1], 0.9), form .. ": a portrait update keeps the picture and its crop")
	assert(m.portrait:GetTexture() == BUST, form .. ": and repaints the bust under it")

	local function Grey(texture) return W.LastCall(texture, "SetDesaturated")[1] == true end
	env._units.player.dead = true
	env.FireEvent("UNIT_HEALTH", "player")
	assert(Grey(image) and Grey(m.portrait), form .. ": when the player dies the picture greys with the bust")
	env._units.player.dead = false
	env.FireEvent("UNIT_HEALTH", "player")
	assert(not Grey(image), form .. ": and comes back in colour on resurrection")

	Write("player.portraitStyle", "portrait")
	assert(not image:IsShown() and image:GetTexture() == nil and m.portrait:GetTexture() == BUST, form .. ": Character portrait hides and clears the picture")

	local setTexture = image.SetTexture
	rawset(image, "SetTexture", function(self, file, ...) setTexture(self, file, ...) return file == nil end)
	Write("player.portraitStyle", "custom")
	assert(not image:IsShown() and m.portrait:GetTexture() == BUST, form .. ": a file SetTexture reports missing leaves the layer hidden over the bust")
	Write("player.portraitStyle", "portrait")
	rawset(image, "SetTexture", nil)

	local button = view.button
	button:Hide()
	Write("player.portraitStyle", "custom")
	button:Show()
	env.RunTimers()
	assert(image:IsShown() and image:GetTexture() == IMAGE, form .. ": a change made while the frame was hidden shows the picture")
	Drawn(ns, form .. ", shown again after Custom image was chosen while hidden")

	U.Lockdown(env, ns)
	Write("player.portraitStyle", "portrait")
	env.SetCombat(true)
	Write("player.portraitStyle", "custom")
	env.FireEvent("UNIT_PORTRAIT_UPDATE", "player")
	env.SetCombat(false)
	env.RunTimers()
	assert(#env._blockedAnchors == 0, form .. ": choosing Custom image in combat anchors nothing the game blocks, the first " .. tostring(env._blockedAnchors[1]))
	assert(image:IsShown() and image:GetTexture() == IMAGE, form .. ": the picture shows once chosen in combat")
	Drawn(ns, form .. ", Custom image chosen in combat")
	-- Positive control: in combat the lockdown model records anchoring a region of a protected frame.
	env.SetCombat(true)
	view.button:CreateTexture():SetPoint("CENTER")
	assert(#env._blockedAnchors == 1, form .. ": the lockdown model records a blocked anchor, so its silence above means something")
	env.SetCombat(false)
	env._blockedAnchors = {}
	NoErrors(env, K, form)
end

-- Frames: the flat portrait, round and chamfered.
do
	local env, K, ns = New(true)
	local function Write(key, value)
		K.Options.Write("UnitFrames", key, value)
		env.RunTimers()
	end
	local view = ns.Frames.Get("player").views[1]
	assert(not ns.Settings.MEDAL[view.form], "Frames draws a flat portrait, got " .. tostring(view.form))
	Write("player.portrait", false)
	Write("player.portrait", true)
	Drawn(ns, "Frames, Portrait off and on again")
	assert(view.portrait.overImage == nil, "Frames: nothing is made while Custom image is off")
	Write("player.portraitStyle", "custom")
	local image = view.portrait.overImage
	assert(image and image:IsShown() and image:GetTexture() == IMAGE, "Frames: the picture shows")
	assert(env._portraits[view.portrait] == "player", "Frames: the 2D portrait still draws underneath")
	assert(image:GetMaskTexture(1) == view.mask, "Frames: the portrait's mask cuts the picture, so it follows Portrait shape")
	local _, sublevel = image:GetDrawLayer()
	assert(sublevel == select(2, view.portrait:GetDrawLayer()) + 1, "Frames: the picture draws just over the portrait")
	Write("player.portraitShape", "chamfered")
	assert(view.mask:GetTexture() == (K.Tokens.Texture("portraitMask")) and image:IsShown(), "Frames: a chamfered portrait cuts the picture chamfered")
	Write("player.portraitMirror", true)
	Write("player.portraitZoom", 0.2)
	local c = Coords(image)
	assert(Near(c[1], 0.9) and Near(c[2], 0.1) and Near(c[3], 0.1) and Near(c[4], 0.9), "Frames: Mirror portrait and Portrait zoom crop the picture")
	Write("player.portrait", false)
	assert(not image:IsShown() and image:GetTexture() == nil, "Frames: Portrait off hides and clears the picture")
	Write("player.portrait", true)
	assert(image:IsVisible() and image:GetTexture() == IMAGE, "Frames: Portrait on brings it back")
	Drawn(ns, "Frames, Custom image")
	Write("player.portraitStyle", "class")
	assert(not image:IsShown() and image:GetTexture() == nil, "Frames: Class icon hides and clears the picture")
	local setTexture = image.SetTexture
	rawset(image, "SetTexture", function(self, file, ...) setTexture(self, file, ...) return file == nil end)
	Write("player.portraitStyle", "custom")
	assert(not image:IsShown() and env._portraits[view.portrait] == "player", "Frames: a file SetTexture reports missing leaves the layer hidden over the 2D portrait")
	Write("player.portraitStyle", "class")
	rawset(image, "SetTexture", nil)
	Write("player.portraitStyle", "custom")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	local disc = view.medallion.portrait.overImage
	assert(disc and disc:IsShown() and disc:GetTexture() == IMAGE, "Medallions after Frames: the disc wears the picture")
	Write("player.portraitStyle", "portrait")
	assert(not disc:IsShown() and image:GetTexture() == nil and not image:IsShown(), "Character portrait clears the picture on the disc and on the hidden flat portrait")
	NoErrors(env, K, "Frames")
end

-- A picture made while the frame was hidden, cleared while still hidden and chosen again once shown, on fresh frames.
for _, form in ipairs({ "line", "slab", "frames" }) do
	local env, K, ns = New(form == "frames" or nil)
	local function Write(key, value)
		K.Options.Write("UnitFrames", key, value)
		env.RunTimers()
	end
	if form ~= "frames" then Write("lineFrames", form == "line") end
	local view = ns.Frames.Get("player").views[1]
	local button = view.button
	button:Hide()
	Write("player.portraitStyle", "custom")
	Write("player.portraitStyle", "portrait")
	button:Show()
	env.RunTimers()
	Write("player.portraitStyle", "custom")
	local image = (view.medallion and ns.Settings.MEDAL[view.form] and view.medallion.portrait or view.portrait).overImage
	assert(image and image:IsShown() and image:GetTexture() == IMAGE, form .. ": the picture shows when chosen again")
	Drawn(ns, form .. ", the picture made while hidden and chosen again once shown")
	NoErrors(env, K, form .. ", chosen again once shown")
end

do
	local env, K, ns = New(true)
	U.Lockdown(env, ns)
	env.SetCombat(true)
	K.Options.Write("UnitFrames", "player.portraitStyle", "custom")
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	local view = ns.Frames.Get("player").views[1]
	local image = view.portrait.overImage
	assert(image and image:IsShown() and image:GetTexture() == IMAGE, "Frames, Custom image first chosen in combat: the picture shows")
	assert(not image:GetParent():IsProtected(), "Frames: the picture's owner is the portrait's open frame")
	assert(#env._blockedAnchors == 0, "Frames, Custom image first chosen in combat: nothing the game blocks, the first " .. tostring(env._blockedAnchors[1]))
	Drawn(ns, "Frames, Custom image first chosen in combat")
	NoErrors(env, K, "Frames, Custom image first chosen in combat")
end

-- First choice in combat, and a form change in combat, on fresh frames: Birg's line and the slab.
for _, form in ipairs({ "line", "slab" }) do
	for _, case in ipairs({ "first", "form" }) do
		local env, K, ns = New()
		local function Write(key, value)
			K.Options.Write("UnitFrames", key, value)
			env.RunTimers()
		end
		Write("lineFrames", form == "line")
		if case == "form" then
			Write("player.style", "plate")
			Write("player.portraitStyle", "custom")
		end
		U.Lockdown(env, ns)
		env.SetCombat(true)
		if case == "first" then Write("player.portraitStyle", "custom") else Write("player.style", "column") end
		env.SetCombat(false)
		env.RunTimers()
		local view = ns.Frames.Get("player").views[1]
		local what = form .. ", " .. (case == "first" and "Custom image first chosen in combat" or "Plate to Standard in combat")
		assert(view.form == form, what .. ": the player's frame is a " .. form .. " frame")
		local m = view.medallion
		local image = m.portrait.overImage
		assert(m.portrait:GetTexture() == BUST, what .. ": the bust is painted once combat ends, with no portrait event")
		assert(image and image:IsShown() and image:GetTexture() == IMAGE, what .. ": the picture shows once combat ends, with no portrait event")
		assert(not m:IsProtected() and not image:GetParent():IsProtected(), what .. ": the picture's owner is an open frame, so the client lets it be anchored in combat")
		assert(#env._blockedAnchors == 0, what .. ": nothing the game blocks, the first " .. tostring(env._blockedAnchors[1]))
		if case == "first" then
			Drawn(ns, what)
		else
			-- Only the disc: on staging the slab's panel and power already draw nothing after this change in combat.
			assert(#Undrawn(m, {}) == 0, what .. ": the disc's textures draw")
		end
		-- Positive control on the picture's real owner: were it protected, the model would record anchoring the picture.
		local fresh = K.Widgets.Medallion(view.parent)
		W.Lockdown(env, { fresh })
		env.SetCombat(true)
		fresh:SetImage(IMAGE)
		env.SetCombat(false)
		assert(#env._blockedAnchors > 0, what .. ": the model records the picture anchored on a protected owner")
		NoErrors(env, K, what)
	end
end

-- The settings window: the note under Portrait style, and the preview's disc wearing the picture.
do
	local O = dofile("Tools/regression/options_env.lua")
	local Load = dofile("Tools/regression/load_files.lua")
	local env, K, ns = O.New({
		setup = U.Install,
		saved = { version = U.DbVersion(), profiles = { Default = { UnitFrames = { enabled = true, lineFrames = true, player = { portraitStyle = "custom" } } } }, characters = {} },
		before = function(e)
			Load(U.Files(), e)
		end,
	})
	K.Options.Open("UnitFrames")
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
	local labels = O.Labels(ns.Window.State().items)
	local note
	for i, label in ipairs(labels) do
		if label == "Portrait style" then note = labels[i + 1] end
	end
	assert(note and note:find("KstyleUI_Custom", 1, true), "the window shows the note right under Portrait style, got " .. tostring(note))
	local preview = ns.Window.Parts().preview.current
	local medallion = preview and preview.views.player and preview.views.player.medallion
	assert(medallion and medallion.portrait.overImage and medallion.portrait.overImage:IsShown() and medallion.portrait.overImage:GetTexture() == IMAGE,
		"the preview's disc wears the picture")
	NoErrors(env, K, "settings window")
end

print("ok unitframes custom portrait: the player's Custom image draws over the usual portrait under Birg, the Medallions slab and Frames, cropped, greyed in death, cleared when off and drawn on first show")
