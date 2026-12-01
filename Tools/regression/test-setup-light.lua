-- test-setup-light.lua: the Light setup card (the approved lighter mode, part 2) turns on only the modules the player picks, places panels at the DPS layout's places once, writes no Edit Mode layout then or after, sets Interface size to 100% with Auto off, splits the slab and frees the crest under Medallions, and Restore backup puts every one of those back.
local W = dofile("Tools/regression/widget_env.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")
local Fake = dofile("Tools/regression/editmode_fake.lua")

local MODULES = { "UnitFrames", "ActionBars", "Chat" }
local PLAYER = "unitframes.player"

-- A player with two Edit Mode layouts of their own, the first active (index 3, after Edit Mode's two presets), Chat
-- already on, a Healer preset, a size of their own and the player frame moved: everything the Light setup may write.
local function Boot()
	local env, K = W.New({ boot = false })
	for _, name in ipairs(MODULES) do K.Modules.Register(W.CoreEnv.Module(name)) end
	W.CoreEnv.Boot(env)
	local state = { saved = {}, active = 3 }
	for i = 1, 2 do state.saved[i] = { layoutName = "Mine " .. i, layoutType = Fake.ACCOUNT, systems = Fake.Modern().systems } end
	Fake.Install(env, state)
	K.Options.Write("Chat", "enabled", true)
	K.Options.Write("Layout", "preset", "Healer")
	K.Options.Write("Appearance", "uiScale", 0.9)
	K.Options.Write("Appearance", "uiScaleAuto", true)
	K.Store.Layout()[PLAYER] = { anchor = "CENTER", x = -321, y = 45 }
	return env, K, state
end

local function Settle(env)
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

local function Pick(env, K, card)
	K.Setup.Go(3)
	Settle(env)
	W.Click(K.Setup.window.cards[card])
	Settle(env)
end

local function Apply(env, K)
	K.Setup.Go(5)
	Settle(env)
	assert(K.Setup.window.apply:IsVisible(), "the summary offers Apply")
	W.Click(K.Setup.window.apply)
	Settle(env)
end

local function Untouched(state, why)
	assert((state.attempts or 0) == 0 and state.activated == nil, why .. ": no Edit Mode save or activate was tried")
	assert(#state.saved == 2 and state.saved[1].layoutName == "Mine 1" and state.saved[2].layoutName == "Mine 2" and state.active == 3, why .. ": the player's Edit Mode layouts stay, Mine 1 active")
end

-- The goal: pick Light, switch on two modules, Apply, then Restore backup undoes it.
do
	local env, K, state = Boot()
	K.Setup.Open()
	Settle(env)
	local panel = K.Setup.window
	Pick(env, K, "Light")
	local choice = K.Setup.Choice()
	assert(choice.light == true and choice.layout == "DPS", "the Light card picks the Light setup on the DPS places")
	assert(panel.cards.Light.selected and not panel.cards.DPS.selected, "the Light card shows as the picked one")
	K.Setup.Go(4)
	Settle(env)
	for _, name in ipairs(MODULES) do
		assert(panel.toggles[name]:GetValue() == false, "the Light setup starts with every module off: " .. name)
	end
	assert(panel.moduleNote:GetText():find("Light setup", 1, true), "the Modules step says the Light setup turns on only what is switched on")
	W.Click(panel.toggles.UnitFrames)
	W.Click(panel.toggles.ActionBars)
	Settle(env)
	K.Setup.Go(5)
	Settle(env)
	local summary = panel.summary:GetText()
	assert(summary:find("Layout: Light.", 1, true) and summary:find("Interface size: 100%, no automatic fit.", 1, true), "the summary names the Light setup and its size: " .. summary)
	W.Click(panel.apply)
	Settle(env)
	assert(K.Modules.IsEnabled("UnitFrames") and K.Modules.IsEnabled("ActionBars"), "the Light setup turns on the two picked modules")
	assert(not K.Modules.IsEnabled("Chat"), "the Light setup turns off Chat, which was on but not picked")
	Untouched(state, "the Light Apply")
	assert(K.Setup.EditMode.Last().state == "none", "the Light Apply queues no Edit Mode write")
	assert(not panel.editMode:IsShown() and not panel.retry:IsShown(), "the summary offers no Edit Mode line or Try again after the Light Apply")
	local appearance = K.Store.Module("Appearance")
	assert(appearance.uiScaleAuto == false and appearance.uiScaleGame == false and appearance.uiScale == 1, "the Light setup sets Interface size to 100% with Auto and the game's UI scale off")
	assert(math.abs(K.Scale.AppliedUserScale() - 1) < 1e-6, "the HUD is drawn at size 1, not a fitted size: " .. tostring(K.Scale.AppliedUserScale()))
	assert(K.Store.Module("Layout").preset == "DPS", "the panels take the DPS layout's places")
	assert(K.Store.Layout()[PLAYER].anchor == nil, "the moved player frame returns to its DPS place")
	assert(K.Store.Module("Setup").light == true, "the profile remembers the Light setup")
	-- Nothing re-arranges Edit Mode afterwards: a HUD style change and an interface size change both restyle
	-- setup's Edit Mode layout after a full setup.
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("Appearance", "uiScale", 1.2)
	Settle(env)
	Untouched(state, "a HUD style and size change after the Light Apply")
	W.Click(panel.later)
	Settle(env)
	assert(K.Profiles.Restore(), "Restore backup puts the setup backup back")
	Settle(env)
	assert(not K.Modules.IsEnabled("UnitFrames") and not K.Modules.IsEnabled("ActionBars") and K.Modules.IsEnabled("Chat"), "Restore returns the modules from before setup")
	appearance = K.Store.Module("Appearance")
	assert(appearance.uiScaleAuto == true and appearance.uiScale == 0.9, "Restore returns Auto and the player's size: " .. tostring(appearance.uiScaleAuto) .. " " .. tostring(appearance.uiScale))
	assert(K.Store.Module("Layout").preset == "Healer", "Restore returns the Healer preset")
	local player = K.Store.Layout()[PLAYER]
	assert(player and player.anchor == "CENTER" and player.x == -321 and player.y == 45, "Restore returns the player frame to where the player put it")
	assert(K.Store.Module("Setup").light == false, "Restore clears the Light setup")
	assert(K.Store.Module("HudStyle").style ~= "frames", "Restore returns the HUD style from before setup")
	Untouched(state, "Restore after the Light Apply")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- An Apply in combat: the full setup waits for combat to write Edit Mode; the Light setup writes nothing then either.
do
	local env, K, state = Boot()
	K.Setup.Open()
	Settle(env)
	Pick(env, K, "Light")
	env.SetCombat(true)
	Apply(env, K)
	env.SetCombat(false)
	Settle(env)
	Untouched(state, "a Light Apply in combat, after combat ends")
	assert(K.Setup.EditMode.Last().state == "none", "the Light Apply in combat leaves nothing waiting for Edit Mode")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A player who ran the full setup before still has KstyleUI DPS as the active Edit Mode layout. After a Light setup,
-- a HUD style or size change must not restyle that layout as it would after the full setup.
do
	local env, K, state = Boot()
	K.Setup.Open()
	Settle(env)
	Apply(env, K)
	W.Click(K.Setup.window.later)
	Settle(env)
	assert(Fake.Named(state, "KstyleUI DPS") and K.Setup.EditMode.ActiveName() == "DPS", "the full setup leaves KstyleUI DPS active")
	K.Setup.Open()
	Settle(env)
	Pick(env, K, "Light")
	Apply(env, K)
	local attempts = state.attempts
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("Appearance", "uiScale", 1.2)
	Settle(env)
	assert(state.attempts == attempts, "no Edit Mode restyle after the Light setup: " .. tostring(attempts) .. " then " .. tostring(state.attempts))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Picking DPS again after Light brings back the module picks from before, and the full Apply writes its Edit Mode
-- layout and drops the Light setup.
do
	local env, K, state = Boot()
	K.Setup.Open()
	Settle(env)
	local before = {}
	for _, name in ipairs(MODULES) do before[name] = K.Setup.Choice().modules[name] end
	Pick(env, K, "Light")
	Pick(env, K, "DPS")
	local choice = K.Setup.Choice()
	assert(choice.light == false and choice.layout == "DPS", "the DPS card leaves the Light setup")
	for _, name in ipairs(MODULES) do
		assert(choice.modules[name] == before[name], "the module picks from before Light come back: " .. name)
	end
	Apply(env, K)
	assert(Fake.Named(state, "KstyleUI DPS") and state.active ~= 3, "the full setup still writes and activates its Edit Mode layout")
	assert(K.Store.Module("Setup").light == false, "the full setup is not the Light setup")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Under Medallions the Light setup splits the slab and frees the crest; under Frames it leaves both alone. Action Bars
-- is the real module here, at a 3456x2234 Mac screen where Auto would fit the HUD below 1.
for _, style in ipairs({ "medallions", "frames" }) do
	local state = { saved = {}, active = 1 }
	local env, K = AB.New({ width = 3456, height = 2234, setup = function(e) Fake.Install(e, state) end })
	AB.Enable(env, K)
	assert(K.Store.Module("ActionBars").slab ~= false and K.Store.Module("Crest").placement == "slab", style .. ": the slab starts joined, the crest in it")
	assert(K.Setup.Apply({ layout = "DPS", modules = { ActionBars = true }, hudStyle = style, light = true }), style .. ": the Light Apply")
	env.RunTimers()
	local bars, crest = K.Store.Module("ActionBars"), K.Store.Module("Crest")
	if style == "medallions" then
		assert(bars.slab == false and crest.placement == "free", "medallions: the Light setup splits the slab and sets the crest Free to move")
	else
		assert(bars.slab ~= false and crest.placement == "slab", "frames: the Light setup leaves the slab and crest settings alone")
	end
	assert(math.abs(K.Scale.AppliedUserScale() - 1) < 1e-6, style .. ": the HUD is drawn at size 1 at 3456x2234: " .. tostring(K.Scale.AppliedUserScale()))
	assert((state.attempts or 0) == 0, style .. ": no Edit Mode write")
	assert(K.Profiles.Restore(), style .. ": Restore backup")
	env.RunTimers()
	bars, crest = K.Store.Module("ActionBars"), K.Store.Module("Crest")
	assert(bars.slab ~= false and crest.placement == "slab", style .. ": Restore rejoins the slab and puts the crest back in it")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("setup light: picked modules, DPS places, no Edit Mode write, size 100%, Medallions slab and crest, Restore backup passed")
