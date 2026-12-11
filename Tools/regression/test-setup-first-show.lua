-- test-setup-first-show.lua: on the setup's first open, every step reached by Next as a player does draws every shown texture, none left with an invalid rect, with a role layout and with the Light card picked on the Layout step; and on the Layout step's first show, pointing at every layout card from every other one (and at the arrangements on a wide screen), leaving it and picking it draws every shown texture, with the pictures big, small or off: the Light card's footprint, the bars and the consumables that come back after Birg, the threat block Tank adds, and the Story slot that comes back after Light; and a switch flipped on Modules, or a move on from it, lays out only the shown page, the others again when they show.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local Fake = dofile("Tools/regression/addons_fake.lua")

-- Owner's in-game reading 2026-11-27 (Your addons): a texture anchored while its page was hidden read IsRectValid false and was not drawn.
-- Owner's screenshot 2026-11-28: on Modules only Unit frames drew its track; the other fourteen switches showed a bare knob.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local NAMES = { "Welcome", "HUD style", "Layout", "Modules", "Your addons", "Summary" }
for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 } }) do
	local label = screen[1] .. "x" .. screen[2]
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, screen[1], screen[2], Fake.Install)
	K.Motion.SetLevel("full")
	assert(K.Setup.Open(true))
	local panel = K.Setup.window
	for step = 1, #NAMES do
		if step > 1 then W.Click(panel.next) end
		assert(K.Setup.Step() == step, label .. ": Next reaches " .. NAMES[step])
		local undrawn = Undrawn(panel, {})
		assert(#undrawn == 0, label .. ": on " .. NAMES[step] .. "'s first show, " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or undrawn[1]:GetAtlas() or "a colour fill")) .. "; lay the page out again when it shows")
	end
	assert(not panel.next:IsShown(), label .. ": the summary is the last step")
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

-- The Light card picked on the Layout step before the Summary first shows, with big pictures off so the Light card draws
-- its small footprint of the DPS places.
for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
	local label = screen[1] .. "x" .. screen[2] .. " Light"
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, screen[1], screen[2], Fake.Install)
	K.Motion.SetLevel("full")
	K.Options.Write("Setup", "bigPictures", false)
	assert(K.Setup.Open(true))
	local panel = K.Setup.window
	for step = 1, #NAMES do
		if step > 1 then W.Click(panel.next) end
		if step == 3 then
			W.Click(panel.cards.Light)
			assert(K.Setup.Choice().light and panel.cards.Light.footprint:IsVisible(), label .. ": the Light card is picked and shows its footprint")
			local placed = 0
			for _, rect in ipairs(panel.cards.Light.footprint.rects) do
				if rect:IsVisible() and rect:GetNumPoints() > 0 then placed = placed + 1 end
			end
			assert(placed > 0, label .. ": the Light footprint places its blocks as it shows")
		end
		local undrawn = Undrawn(panel, {})
		assert(#undrawn == 0, label .. ": on " .. NAMES[step] .. "'s first show, " .. #undrawn .. " shown textures have an invalid rect and are not drawn")
	end
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

-- Pointing at one card after another: the diagram hides and shows blocks as it goes from layout to layout, and a block
-- anchored while it was hidden was not drawn when it showed. Each card is entered from each other one, left and picked.
for _, case in ipairs({ { 1920, 1080, "big" }, { 1920, 1080, "small" }, { 1920, 1080, "off" }, { 5120, 1440, "big" } }) do
	local mode = case[3]
	local label = case[1] .. "x" .. case[2] .. ", pictures " .. mode
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, case[1], case[2], Fake.Install)
	K.Motion.SetLevel("full")
	K.Options.Write("Setup", "layoutPictures", mode ~= "off")
	K.Options.Write("Setup", "bigPictures", mode == "big")
	assert(K.Setup.Open(true))
	local panel = K.Setup.window
	W.Click(panel.next)
	W.Click(panel.next)
	assert(K.Setup.Step() == 3, label .. ": Next reaches the Layout step")
	local names, arranged, seen = K.Setup.Layouts.Names(), 0, {}
	names[#names + 1] = K.Setup.LIGHT
	local function Look(what)
		local undrawn = Undrawn(panel, {})
		assert(#undrawn == 0, label .. ": " .. what .. " leaves " .. #undrawn .. " shown textures with an invalid rect, not drawn, the first " .. tostring(undrawn[1] and (undrawn[1].element and undrawn[1].element.key or undrawn[1]:GetTexture() or "a line of the Story slot")) .. "; show a block before anchoring it")
		for _, rect in ipairs(panel.preview.rects) do
			if rect:IsVisible() then seen[rect.element.key] = true end
		end
		seen.slot = seen.slot or panel.preview.slot:IsVisible()
	end
	for _, from in ipairs(names) do
		for _, to in ipairs(names) do
			W.Enter(panel.cards[from])
			Look("pointing at " .. from)
			W.Leave(panel.cards[from])
			W.Enter(panel.cards[to])
			Look("pointing at " .. to .. " after " .. from)
			W.Leave(panel.cards[to])
			Look("leaving " .. to)
		end
		for key, card in pairs(panel.arrangeCards) do
			if card:IsVisible() then
				arranged = arranged + 1
				W.Enter(card)
				Look("pointing at " .. key .. " after " .. from)
				W.Leave(card)
				W.Enter(panel.cards.Light)
				Look("pointing at Light after " .. key)
				W.Leave(panel.cards.Light)
			end
		end
	end
	for _, name in ipairs(names) do
		W.Click(panel.cards[name])
		Look("picking " .. name)
	end
	assert((arranged > 0) == (case[1] == 5120), label .. ": the arrangements show on the wide screen")
	if mode == "off" then
		for _, key in ipairs({ "meters.threat", "actionbars.bar4", "actionbars.bar5", "consumables.bar", "slot" }) do
			assert(seen[key], label .. ": the walk showed " .. key)
		end
	elseif mode == "big" then
		assert(seen["unitframes.player"], label .. ": the walk showed Light's blocks over the big picture's place")
	else
		assert(panel.cards.Light.footprint:IsVisible(), label .. ": the Light card shows its footprint")
	end
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

-- A switch flipped on Modules, or moving on from it, measures only the shown page: HUD style and Layout wait for their next show.
do
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, 1920, 1080, Fake.Install)
	assert(K.Setup.Open(true))
	local panel = K.Setup.window
	for _ = 2, 4 do W.Click(panel.next) end
	assert(K.Setup.Step() == 4, "Next reaches Modules")
	local styled, captioned = #W.Calls(panel.styleHint, "ClearAllPoints"), #W.Calls(panel.previewName, "SetText")
	W.Click(panel.toggles[K.Setup.PICKER[1].name])
	assert(#W.Calls(panel.styleHint, "ClearAllPoints") == styled, "a module switch does not lay out the hidden HUD style page")
	assert(#W.Calls(panel.previewName, "SetText") == captioned, "a module switch does not measure the hidden Layout page's captions")
	W.Click(panel.next)
	assert(#W.Calls(panel.styleHint, "ClearAllPoints") == styled and #W.Calls(panel.previewName, "SetText") == captioned, "moving on from Modules lays out neither hidden page")
	for _, back in ipairs({ 3, 2 }) do
		K.Setup.Go(back)
		local undrawn = Undrawn(panel, {})
		assert(#undrawn == 0, "going back to " .. NAMES[back] .. " lays it out again: " .. #undrawn .. " shown textures have an invalid rect")
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end
do
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, 1920, 1080, Fake.Install)
	K.Options.Write("Setup", "looks", false)
	assert(K.Setup.Open(true))
	local panel = K.Setup.window
	W.Click(panel.next)
	assert(K.Setup.Step() == 2, "Next reaches HUD style")
	local strip = panel.lookTabs
	assert(not strip:IsVisible() and #strip.items == 0, "with One-click Looks off, HUD style shows no look tabs")
	K.Options.Write("Setup", "looks", true)
	env.RunTimers()
	assert(strip:IsVisible() and strip.underline:IsVisible() and strip.underGlow:IsVisible(), "One-click Looks turned on while HUD style shows: the look tabs show their underline and its glow")
	local undrawn = Undrawn(panel, {})
	assert(#undrawn == 0, "One-click Looks turned on while HUD style shows: " .. #undrawn .. " shown textures have an invalid rect, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or "a colour fill")))
	assert(#env._errors == 0, tostring(env._errors[1]))
end
print("setup first show ok")
