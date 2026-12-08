-- _skins.lua: the gallery of Blizzard windows KstyleUI_Skins restyles: each gallery_skins_<window>.lua scene builds one
-- stand-in window from Tools/regression/skins_windows.lua, lets the skin apply as it does in the game (the module
-- enabled, the window's Blizzard addon loaded, the window shown), and lists the window as one gallery frame
-- (_gallery.lua), named skins_<window>, with the grade it wears and the mockup crop that shares that grade.
--
--   local Skins = dofile("Tools/render/scenes/_skins.lua")
--   local scene = Skins.Scene("mail")     -- scene.frames[1].name == "skins_mail"
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Windows = dofile("Tools/regression/skins_windows.lua")
local Geometry = dofile("Tools/regression/geometry.lua")
local S = Windows.S

local Skins = { Windows = Windows, Gallery = Gallery }

-- Units around the window's frames in the crop, for the window grade's shadow and the side tabs.
Skins.PAD = 28

-- Each window's gallery entry: the grade its frame wears, the mockup crop with that grade, what the parts use, and
-- what matches. The references are _gallery.lua's: chat and tracker (window), player (panel), actionbars (button),
-- buffbars (bar).
Skins.WINDOWS = {
	character = { grade = "window", reference = "chat",
		caption = "CharacterFrame, Forever's paper doll on the window glass: the level line on the top strip, the model standing on the glass (a full-body stand-in where the game draws the 3D model), the equipment columns and weapon row on quality-rimmed button bodies in Blizzard's own anchors, the sidebar tabs spaced by the kit gap over the stats pane; stat rows on the glass with captions over accent lines.",
		match = "Window chamfer, two-line edge and drop shadow as the chat panel; slot rims as the action buttons' dark body with the quality colour where the mockup has the class colour." },
	reputation = { grade = "window", reference = "chat",
		caption = "CharacterFrame, reputation tab: window glass; standing bars in the bar grade (surface fill, faint edgeBar line); the filter dropdown and check boxes on the button body.",
		match = "Bars read as the mockup's buff bars: the panel fill under a faint one-border line, the tile chamfer, no shadow." },
	spellbook = { grade = "window", reference = "chat",
		caption = "PlayerSpellsFrame, spellbook: window glass; spell icons and category tabs on button-body rims; headers as display text over an accent line.",
		match = "Window grade as the chat panel; icon rims as the mockup's buttons, without the bezel since the icons sit in a list." },
	talents = { grade = "window", reference = "chat", tooltip = true,
		caption = "PlayerSpellsFrame, talents: window glass; the search box, tabs and buttons on the button body. Talent nodes keep Blizzard's art (stand-ins here: a tree with its edges and rank badges); the hovered node's GameTooltip wears the Tooltips module's panel glass.",
		match = "Window grade as the chat panel; controls as the design kit's dark input; the tooltip as the mockup's unit frame glass." },
	worldmap = { grade = "window", reference = "chat",
		caption = "WorldMapFrame with QuestMapFrame docked: window glass behind the map; the navigation bar and the quest list body on surface tiles; the search box on the button body.",
		match = "Window grade as the chat panel; the quest list reads as the tracker's glass. The map canvas is a flat stand-in." },
	gamemenu = { grade = "window", reference = "chat",
		caption = "GameMenuFrame: window glass; each pooled button on the button body with the accent edge under the mouse.",
		match = "Window grade as the chat panel (12-unit chamfer, shadow); buttons as the design kit's dark controls." },
	groupfinder = { grade = "window", reference = "chat",
		caption = "LFGParentFrame, browse page: window glass; result rows on surface tiles whose edge lights for the selection; dropdowns, the refresh square and buttons on the button body; the bottom tabs on the button-body strip.",
		match = "Window grade as the chat panel; rows as the mockup's glass with the one light line; the tab strip as the design kit's tab bar." },
	mail = { grade = "window", reference = "chat",
		caption = "MailFrame and OpenMailFrame: window glass; inbox items and attachments on button-body rims by quality; inputs and buttons on the button body; the Inbox and Send Mail tab strip inset in the glass with a large gap under it and no seam, as every bottom tab strip. Inbox texts keep Blizzard's font and colour.",
		match = "Window grade as the chat panel; item rims as the mockup's buttons." },
	merchant = { grade = "window", reference = "chat",
		caption = "MerchantFrame: window glass; item rows on surface tiles with quality-rimmed icons on the button body; repair buttons, the filter dropdown and page arrows restyled.",
		match = "Window grade as the chat panel; rows as the mockup's glass, icons as its buttons." },
	professions = { grade = "window", reference = "chat",
		caption = "ProfessionsFrame: window glass; the recipe list and schematic form on surface tiles; the rank bar in the bar grade; tool slots and reagents on button-body rims. Recipe rows keep Blizzard's tree.",
		match = "Window grade as the chat panel; the rank bar as the buff bars; slots as the action buttons." },
	trainer = { grade = "window", reference = "chat",
		caption = "ClassTrainerFrame: window glass; the skill bar in the bar grade; category and skill rows on surface tiles that light while selected; the train button on the button body.",
		match = "Window grade as the chat panel; the skill bar as the buff bars, in Blizzard's colour lifted for the glass." },
	addonlist = { grade = "window", reference = "chat",
		caption = "AddonList: window glass; the character dropdown, search box, check boxes and buttons on the button body; rows with an accent highlight and captions over accent lines.",
		match = "Window grade as the chat panel; controls as the design kit's dark input." },
	communities = { grade = "window", reference = "chat",
		caption = "CommunitiesFrame: window glass; side tabs and community icons on button-body rims; dropdowns, the check box and buttons on the button body; member rows with an accent highlight.",
		match = "Window grade as the chat panel; the selected community's wash is the accent at 12%, as the tracker's hover." },
	friends = { grade = "window", reference = "chat",
		caption = "FriendsFrame: window glass; the battle tag bar on a surface tile; the status dropdown, buttons and the tab strip on the button body; friend rows keep Blizzard's tints under an accent highlight.",
		match = "Window grade as the chat panel; the tag bar as the mockup's glass tiles." },
	legacy = { grade = "window", reference = "chat",
		caption = "LegacySystemFrame: window glass over a solid page panel while page art is off; the three side tabs on button-body rims; the reward progress bar in the bar grade; milestone numbers dark on an earned gem and white on one ahead. Reward cards keep Blizzard's icons (stand-ins here).",
		match = "Window grade as the chat panel; the progress bar as the buff bars." },
	loot = { grade = "window", reference = "chat",
		caption = "LootFrame: window glass; each row on a surface tile with its icon on a button-body rim in the quality colour and the quality label in that colour.",
		match = "Window grade as the chat panel; rows as the mockup's buff bars' glass; icons as its buttons." },
	lootrolls = { grade = "panel", reference = "player",
		caption = "GroupLootFrame1 and 2: panel glass (8-unit chamfer, as the unit frames); the item icon on a button-body rim by quality; the timer as a KstyleUI bar in the bar grade.",
		match = "Panel grade as the player frame: 8-unit chamfer, two-line edge, drop shadow; the timer as the cast bar's track." },
	popups = { grade = "window", reference = "chat",
		caption = "StaticPopup1: window glass; the item on a button-body rim in the colour Blizzard gives its name; Yes and No on the button body. The text keeps the game's scaled font.",
		match = "Window grade as the chat panel; buttons as the design kit's dark controls." },
	readycheck = { grade = "window", reference = "chat",
		caption = "ReadyCheckListenerFrame: window glass with the heading; Ready and Not Ready on the button body.",
		match = "Window grade as the chat panel; buttons as the design kit's dark controls." },
}

-- Tooltip(env, K, parts) hangs the Tooltips module's GameTooltip from the window's hovered stand-in (parts.hover):
-- a spell tooltip with the talent's name, rank and a line of rules text, laid out as the game lays it out, so a
-- window whose live content is Blizzard's (the talent tree) is judged with the tooltip a player reads it by.
local function Tooltip(env, K, parts)
	local T = dofile("Tools/regression/tooltips_env.lua")
	local Layout = dofile("Tools/render/scenes/tooltip.lua")
	if not K.Modules.IsRunning("Tooltips") then
		K.Modules.Enable("Tooltips")
	end
	env.RunTimers()
	local tip = env.GameTooltip
	tip:SetOwner(parts.hover, "ANCHOR_NONE")
	tip:ClearAllPoints()
	tip:SetPoint("TOPLEFT", parts.hover, "BOTTOMRIGHT", 8, -4)
	tip:AddLine(parts.hoverName, 1, 1, 1)
	tip:AddLine(parts.hoverRank, 1, 1, 1)
	tip:AddLine(parts.hoverText, 1, 0.82, 0)
	if parts.hoverNeed then
		tip:AddLine(parts.hoverNeed, 1, 0.13, 0.13)
	end
	T.BlizzardShow(tip, true)
	T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Spell, id = 12834 })
	Layout.Layout(env, tip)
	return tip
end

function Skins.Scene(key)
	local spec = Windows.Spec(key)
	local entry = assert(Skins.WINDOWS[key], "no gallery entry for " .. key)
	local B, parts
	local modules = { "Skins" }
	if entry.tooltip then
		modules[#modules + 1] = "Tooltips"
	end
	local env, K, ns = S.New(Common.ScreenOpts({
		saved = Gallery.Saved(modules),
		setup = function(env)
			Gallery.Setup(env)
			S.CreateColor(env)
			local locale = key == "mail" and os.getenv("RENDER_MAIL_LOCALE")
			if locale then
				env.GetLocale = function()
					return locale
				end
			end
			if entry.tooltip then
				dofile("Tools/regression/tooltips_env.lua").Blizzard(env)
			end
		end,
		before = function(env)
			B = S.Blizzard(env)
			parts = select(2, Windows.Build(key, env, B))
		end,
	}))
	if entry.tooltip then
		dofile("Tools/regression/load_files.lua")(dofile("Tools/regression/tooltips_env.lua").Files(), env)
	end
	K.Modules.Enable("Skins")
	if key == "character" and os.getenv("RENDER_ITEM_LEVELS") == "0" then
		pcall(K.Options.Write, "Skins", "character.itemLevels", false)
	end
	if spec.addon then
		S.LoadAddOn(env, spec.addon)
	end
	if key == "legacy" and os.getenv("RENDER_LEGACY_PAGE") == "challenges" then
		env.LegacySystemFrame.RewardTrackPage:Hide()
		parts.show[#parts.show + 1] = env.LegacySystemFrame.ChallengesPage
	end
	if key == "mail" and os.getenv("RENDER_MAIL_LOCALE") then
		Windows.MailLocale(env)
	end
	if key == "mail" and os.getenv("RENDER_MAIL_TAB") == "send" then
		env.InboxFrame:Hide()
		env.MailFrameTab1:Enable()
		env.MailFrameTab2:Disable()
		parts.show[#parts.show + 1] = env.SendMailFrame
	end
	for opened = 1, math.max(1, math.min(5, tonumber(os.getenv("RENDER_WINDOW_OPENS")) or 1)) do
		for _, shown in ipairs(parts.show) do
			if opened > 1 then shown:Hide() end
			S.Show(shown)
		end
	end
	if key == "popups" and os.getenv("RENDER_POPUP_MONEY") then
		Windows.MoneyPopup(env, tonumber(os.getenv("RENDER_POPUP_MONEY")) or 1)
	end
	env.RunTimers()
	S.W.Settle(env)
	local tooltip
	if entry.tooltip and parts.hover then
		tooltip = Tooltip(env, K, parts)
		parts.bounds[#parts.bounds + 1] = tooltip
		env.RunTimers()
		S.W.Settle(env)
	end
	-- A texture the game paints with SetPortraitTexture (the character window's first mode tab) gets the
	-- mockup's player portrait when standins.py has cut it, else a flat tone.
	local portraits = parts.portraits or {}
	local portraitNote
	for _, texture in ipairs(portraits) do
		local file = Common.StandIn("portrait-player-warrior.png") or Common.StandIn("portrait-player.png")
		if file then
			texture:SetTexture(file)
			portraitNote = "the player portrait is a crop of the mockup (" .. file .. "); the game draws it itself"
		else
			texture:SetColorTexture(0.33, 0.28, 0.22, 1)
			portraitNote = "the player portrait is a flat stand-in; run Tools/render/standins.py for the mockup's crop"
		end
	end
	-- A texture the game paints map terrain on (the world map's canvas) gets the mockup's terrain crop lifted to
	-- daylight (worldmap.png; the mockup paints its minimap dark for the lens, the game's map is bright) when
	-- standins.py has cut it, else stays the builder's flat field.
	local mapNote
	for _, texture in ipairs(parts.maps or {}) do
		local file = Common.StandIn("worldmap.png") or Common.StandIn("minimap.png")
		if file then
			texture:SetTexture(file)
			texture:SetVertexColor(1, 1, 1, 1)
			mapNote = "the map canvas is the mockup's terrain crop at daylight (" .. file .. "); the game draws its own map"
		else
			mapNote = "the map canvas is a flat stand-in; run Tools/render/standins.py for the mockup's terrain"
		end
	end
	-- The texture the game draws the 3D model on (the character window's paper doll) gets the class's full-body
	-- stand-in when standins.py has made it (a PNG with transparency, so the figure stands on the window's
	-- glass as the model does), sized to the figure's aspect inside the frame the builder gave it; else a
	-- flat tone the size of a figure.
	local modelNote
	for _, texture in ipairs(parts.models or {}) do
		local file = Common.StandIn("model-player-warrior.png")
		local rect = Geometry.Rect(texture:GetParent(), env.UIParent)
		local height = rect and (rect.top - rect.bottom) or 0
		local aspect = file and Common.ImageAspect(file) or 0.5
		texture:SetWidth(math.max(1, math.floor(height * aspect + 0.5)))
		if file then
			texture:SetTexture(file)
			modelNote = "the character model is the warrior stand-in (" .. file .. "); the game draws the 3D model"
		else
			texture:SetColorTexture(0.33, 0.28, 0.22, 0.5)
			modelNote = "the character model is a flat stand-in; put a full-body warrior.png in the models folder and run Tools/render/standins.py"
		end
	end
	if key == "loot" and os.getenv("RENDER_ROW_HOVER") == "1" then
		env.LootFrame.ScrollBox._rows[1].HighlightNameFrame:Show()
	end
	-- RENDER_POINTER_PASS=1 passes the pointer over every game menu button and rests it on Exit Game.
	if key == "gamemenu" and os.getenv("RENDER_POINTER_PASS") == "1" then
		local resting
		for button in env.GameMenuFrame.buttonPool:EnumerateActive() do
			S.W.Enter(button)
			S.W.Settle(env)
			S.W.Leave(button)
			S.W.Settle(env)
			if button:GetFontString():GetText() == "Exit Game" then
				resting = button
			end
		end
		S.W.Enter(resting)
		S.W.Settle(env)
	end
	local scene = Gallery.Build(env)
	if portraitNote then
		scene.log[#scene.log + 1] = portraitNote
	end
	if modelNote then
		scene.log[#scene.log + 1] = modelNote
	end
	if mapNote then
		scene.log[#scene.log + 1] = mapNote
	end
	for _, skin in ipairs(spec.skins) do
		if not ns.Skins.IsApplied(skin) then
			scene.log[#scene.log + 1] = "error: the " .. skin .. " skin did not apply to " .. key
		end
	end
	local frames = Gallery.Frames()
	frames:Add(env, nil, {
		name = "skins_" .. key, title = spec.title, grade = entry.grade, reference = entry.reference,
		caption = entry.caption, match = entry.match, pad = Skins.PAD, rect = Gallery.Union(env, parts.bounds),
	})
	scene.log[#scene.log + 1] = key .. " is laid out by the stand-in builder; Blizzard's own layout is not modelled"
	return frames:Finish(scene, env, K, "gallery skins")
end

return Skins
