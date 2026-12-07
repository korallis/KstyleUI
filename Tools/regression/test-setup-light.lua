-- test-setup-light.lua: the Light setup card (the approved lighter mode, part 2) turns on only the modules the player picks, places only their panels and settings at the DPS layout's places once, writes no Edit Mode layout then or after, sets Interface size to 100% with Auto off, splits the slab and frees the crest under Medallions, and Restore backup puts every one of those back.
local W = dofile("Tools/regression/widget_env.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")
local Fake = dofile("Tools/regression/editmode_fake.lua")

local Copy = Fake.Copy

local function Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for key, value in pairs(a) do
		if not Same(value, b[key]) then return false end
	end
	for key in pairs(b) do
		if a[key] == nil then return false end
	end
	return true
end

local MODULES = { "UnitFrames", "ActionBars", "Chat" }
local PLAYER = "unitframes.player"
local CHAT = "chat.main"
local GUIDE = "skins.guide"

-- A player with two Edit Mode layouts of their own, the first active (index 3, after Edit Mode's two presets), Chat
-- already on, a Healer preset, a size of their own, the player frame moved (Unit frames, picked below) and the chat
-- window and RestedXP guide panel moved (Chat and Window skins, left off): everything the Light setup may or may not write.
local function Boot(max)
	local env, K = W.New({ boot = false })
	for _, name in ipairs(MODULES) do K.Modules.Register(W.CoreEnv.Module(name)) end
	W.CoreEnv.Boot(env)
	local state = { saved = {}, active = 3, max = max }
	for i = 1, 2 do state.saved[i] = { layoutName = "Mine " .. i, layoutType = Fake.ACCOUNT, systems = Fake.Modern().systems } end
	Fake.Install(env, state)
	K.Options.Write("Chat", "enabled", true)
	K.Options.Write("Layout", "preset", "Healer")
	K.Options.Write("Appearance", "uiScale", 0.9)
	K.Options.Write("Appearance", "uiScaleAuto", true)
	local stored = K.Store.Layout()
	stored[PLAYER] = { anchor = "CENTER", x = -321, y = 45 }
	stored["medallions:" .. PLAYER] = { anchor = "CENTER", x = -300, y = 40 }
	stored[CHAT] = { anchor = "TOPLEFT", x = 12, y = -34 }
	stored["medallions:" .. CHAT] = { anchor = "TOPLEFT", x = 14, y = -36 }
	stored[GUIDE] = { anchor = "TOP", x = 5, y = -7 }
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

local function Kept(K, key, anchor, x, y, why)
	local entry = K.Store.Layout()[key]
	assert(entry and entry.anchor == anchor and entry.x == x and entry.y == y, why .. ": " .. key .. " keeps the place the player gave it")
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
	K.Setup.Go(1)
	Settle(env)
	local welcome = K.Setup.window.pages[1]
	for _, variant in ipairs({ welcome.classic, welcome.branded }) do
		assert(variant.list:GetText():find("DPS, Tank, Healer, Birg or Light", 1, true), "the welcome steps name the Birg and Light cards")
		assert(variant.note:GetText():find("applies your current picks", 1, true), "the welcome note says closing applies the current picks")
	end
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
	assert(K.Store.Layout()["medallions:" .. PLAYER] == nil, "the player frame's Medallions place is cleared, as the full setup clears it")
	Kept(K, CHAT, "TOPLEFT", 12, -34, "Chat is left off")
	Kept(K, "medallions:" .. CHAT, "TOPLEFT", 14, -36, "Chat is left off")
	Kept(K, GUIDE, "TOP", 5, -7, "Window skins are left off")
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
	Kept(K, "medallions:" .. PLAYER, "CENTER", -300, 40, "Restore")
	assert(K.Store.Module("Setup").light == false, "Restore clears the Light setup")
	assert(K.Store.Module("HudStyle").style ~= "frames", "Restore returns the HUD style from before setup")
	Untouched(state, "Restore after the Light Apply")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Pointing at the Light card draws the DPS places, whichever role card is picked, with no role colour. The footprint
-- diagram (layout pictures off) draws every layout as blocks, so the two can be compared.
do
	local env, K = Boot()
	K.Options.Write("Setup", "layoutPictures", false)
	K.Setup.Open()
	Settle(env)
	local panel = K.Setup.window
	local function Drawn()
		local out = {}
		for i, rect in ipairs(panel.preview.rects) do
			local _, _, _, x, y = rect:GetPoint(1)
			out[i] = { x = x, y = y, w = rect:GetWidth(), h = rect:GetHeight(), color = { W.Color(rect) } }
		end
		return out
	end
	Pick(env, K, "DPS")
	local dps = Drawn()
	Pick(env, K, "Healer")
	W.Enter(panel.cards.Light)
	local light = Drawn()
	W.Leave(panel.cards.Light)
	local accented = 0
	for i, rect in ipairs(panel.preview.rects) do
		local key = rect.element.key
		assert(light[i].x == dps[i].x and light[i].y == dps[i].y and light[i].w == dps[i].w and light[i].h == dps[i].h, "pointing at Light with Healer picked draws " .. key .. " at its DPS place")
		if rect.role then
			accented = accented + 1
			local a, b = light[i].color, dps[i].color
			assert(a[1] ~= b[1] or a[2] ~= b[2] or a[3] ~= b[3] or a[4] ~= b[4], "the Light preview draws " .. key .. " without the DPS role colour")
		end
	end
	assert(accented > 0, "the DPS layout has role-coloured blocks to compare")
	assert(K.Setup.Choice().layout == "Healer" and panel.preview.layout == "Healer", "leaving the Light card draws the picked Healer layout again")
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

-- A full Apply in combat leaves its Edit Mode write waiting; a Light Apply before combat ends cancels it.
do
	local env, K, state = Boot()
	K.Setup.Open()
	Settle(env)
	env.SetCombat(true)
	Apply(env, K)
	assert(K.Setup.EditMode.Last().state == "waiting", "the full Apply in combat waits to write Edit Mode")
	Pick(env, K, "Light")
	Apply(env, K)
	env.SetCombat(false)
	Settle(env)
	Untouched(state, "a full Apply then a Light Apply in combat, after combat ends")
	assert(K.Setup.EditMode.Last().state == "none", "nothing is left waiting for Edit Mode")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The same, with Restore backup pressed before combat ends: Restore puts back Setup.light = false, and the full Apply's
-- write, cancelled by the Light Apply, stays cancelled, so no layout appears that Restore never captured.
do
	local env, K, state = Boot()
	K.Setup.Open()
	Settle(env)
	env.SetCombat(true)
	Apply(env, K)
	Pick(env, K, "Light")
	Apply(env, K)
	W.Click(K.Setup.window.later)
	Settle(env)
	assert(K.Profiles.Restore(), "Restore backup in combat")
	assert(K.Store.Module("Setup").light == false, "Restore puts back the profile from before setup")
	env.SetCombat(false)
	Settle(env)
	Untouched(state, "a full Apply, a Light Apply and Restore in combat, after combat ends")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Every account layout is taken, so a full Apply fails to write Edit Mode and the summary offers the replacement menu
-- and Try again. Picking Light reads no Edit Mode result: none of them stays on the summary.
do
	local env, K = Boot(2)
	K.Setup.Open()
	Settle(env)
	local panel = K.Setup.window
	Apply(env, K)
	assert(K.Setup.EditMode.Last().state == "failed" and panel.editMode:IsShown() and panel.retry:IsShown() and panel.replace:IsShown(), "the failed full write shows its line, Try again and the replacement menu")
	Pick(env, K, "Light")
	K.Setup.Go(5)
	Settle(env)
	assert(not panel.editMode:IsShown() and not panel.retry:IsShown() and not panel.replace:IsShown(), "with Light picked the summary shows no Edit Mode line, Try again or replacement menu")
	assert(panel.apply:IsShown(), "the summary offers Apply for the Light setup")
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
	-- The other writers that act on an active KstyleUI layout: a minimap or cooldown attachment change, the login
	-- durability check's restyle and Try again. test-setup-editmode-rows covers the cooldown-row write.
	K.Callbacks.Fire("SettingChanged", "Minimap", "enabled", true, false)
	K.Callbacks.Fire("SettingChanged", "Cooldowns", "attached", true, false)
	assert(K.Setup.EditMode.Restyle("DPS", K.Setup.Story("DPS", K.Setup.GuideLoaded()), true) == false, "a direct Edit Mode restyle does nothing")
	K.Setup.RetryEditMode()
	Settle(env)
	assert(state.attempts == attempts, "no Edit Mode write from any writer after the Light setup: " .. tostring(attempts) .. " then " .. tostring(state.attempts))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- With KstyleUI DPS active from an earlier full setup, a restyle queued in combat (a minimap change, with Blizzard's
-- cooldown viewers back in their default places so the restyle would place them) is cancelled by a Light Apply in that
-- combat; minimap, cooldown and HUD style restyles asked for under the Light setup are never queued; and neither kind
-- writes when Restore backup puts Setup.light back to false before combat ends. Interface size is
-- already 100% with Auto off, so neither the Light Apply nor Restore changes the size and queues a restyle of its own.
do
	local env, K, state = Boot()
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScaleGame", false)
	K.Options.Write("Appearance", "uiScale", 1)
	K.Setup.Open()
	Settle(env)
	Apply(env, K)
	W.Click(K.Setup.window.later)
	Settle(env)
	local _, index = Fake.Named(state, "KstyleUI DPS")
	for _, system in ipairs(state.saved[index].systems) do
		if system.system == Fake.VIEWER then system.isInDefaultPosition = true end
	end
	local primed = Copy(state.saved[index])
	local attempts = state.attempts
	env.SetCombat(true)
	K.Callbacks.Fire("SettingChanged", "Minimap", "enabled", true, false)
	Settle(env)
	K.Setup.Open()
	Settle(env)
	Pick(env, K, "Light")
	Apply(env, K)
	W.Click(K.Setup.window.later)
	Settle(env)
	-- The same automatic writers fire again under the Light setup, still in combat: none may queue a write that
	-- Restore would let through.
	K.Callbacks.Fire("SettingChanged", "Minimap", "enabled", true, false)
	K.Callbacks.Fire("SettingChanged", "Cooldowns", "attached", true, false)
	K.Callbacks.Fire("HudStyleChanged")
	Settle(env)
	assert(K.Profiles.Restore(), "Restore backup in combat")
	assert(K.Store.Module("Setup").light == false, "Restore puts back the profile from before the Light setup")
	env.SetCombat(false)
	Settle(env)
	assert(state.attempts == attempts, "no queued restyle writes after a Light Apply and Restore in combat: " .. tostring(attempts) .. " then " .. tostring(state.attempts))
	assert(Same(state.saved[index], primed), "KstyleUI DPS keeps its systems as they were")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The login durability check restyles an active KstyleUI layout whose durability frame Blizzard put back in its default
-- place. Logging in under the Light setup in combat, then restoring the backup before combat ends, must not let that
-- restyle through. The control logs in after a full setup with no Restore, so its write can only be the login restyle.
for _, light in ipairs({ false, true }) do
	local env, K = W.New({ boot = false })
	W.CoreEnv.LoadSaved(env)
	local state = { saved = {}, active = 1 }
	Fake.Install(env, state)
	assert(K.Setup.Apply({ layout = "DPS", modules = {}, light = false }), "the full setup before login")
	env.RunTimers()
	if light then assert(K.Setup.Apply({ layout = "DPS", modules = {}, light = true }), "the Light setup before login") end
	local _, index = Fake.Named(state, "KstyleUI DPS")
	for _, system in ipairs(state.saved[index].systems) do
		if system.system == env.Enum.EditModeSystem.DurabilityFrame then system.isInDefaultPosition = true end
	end
	local attempts = state.attempts
	env.SetCombat(true)
	W.CoreEnv.Login(env)
	env.RunTimers()
	if light then
		assert(K.Profiles.Restore(), "Restore backup in combat after login")
		env.RunTimers()
	end
	env.SetCombat(false)
	env.RunTimers()
	if light then
		assert(state.attempts == attempts, "a login under the Light setup queues no durability restyle that Restore lets through: " .. attempts .. " then " .. state.attempts)
	else
		assert(state.attempts == attempts + 1, "a login after the full setup restyles the durability frame once: " .. attempts .. " then " .. state.attempts)
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Restoring a Light backup puts back the size or HUD style the player had, which would restyle the active KstyleUI
-- layout (Blizzard's cooldown viewers are back in their default places, so a restyle would move them). The restore
-- leaves that layout and its activation alone, in or out of combat; a HUD style change after it restyles as usual.
for _, combat in ipairs({ false, true }) do
	for _, kept in ipairs({ "size", "style" }) do
		local why = (combat and "in combat, " or "") .. "restoring the " .. kept
		local env, K = W.New()
		local state = { saved = {}, active = 1 }
		Fake.Install(env, state)
		assert(K.Setup.Apply({ layout = "DPS", modules = {}, light = false }), why .. ": the full setup")
		env.RunTimers()
		if kept == "size" then
			K.Options.Write("Appearance", "uiScaleAuto", false)
			K.Options.Write("Appearance", "uiScaleGame", false)
			K.Options.Write("Appearance", "uiScale", 0.8)
		else
			K.Options.Write("HudStyle", "style", "frames")
		end
		env.RunTimers()
		assert(K.Setup.Apply({ layout = "DPS", modules = {}, light = true, hudStyle = kept == "style" and "medallions" or nil }), why .. ": the Light setup")
		env.RunTimers()
		local _, index = Fake.Named(state, "KstyleUI DPS")
		for _, system in ipairs(state.saved[index].systems) do
			if system.system == Fake.VIEWER then system.isInDefaultPosition = true end
		end
		local primed, attempts, active = Copy(state.saved[index]), state.attempts, state.active
		env.SetCombat(combat)
		assert(K.Profiles.Restore(), why .. ": Restore backup")
		env.RunTimers()
		env.SetCombat(false)
		env.RunTimers()
		if kept == "size" then
			assert(math.abs(K.Appearance.Get("uiScale") - 0.8) < 1e-6, why .. ": Restore puts the player's size back")
		else
			assert(K.HudStyle.Saved() == "frames", why .. ": Restore puts the player's HUD style back")
		end
		assert(state.attempts == attempts and state.active == active, why .. ": no Edit Mode save or activation: " .. attempts .. " then " .. state.attempts)
		assert(Same(state.saved[index], primed), why .. ": KstyleUI DPS keeps its systems as they were")
		K.Options.Write("HudStyle", "style", kept == "style" and "medallions" or "frames")
		env.RunTimers()
		assert(state.attempts > attempts, why .. ": a HUD style change after the restore restyles the active layout as usual")
		assert(#env._errors == 0, tostring(env._errors[1]))
	end
end

-- A full setup the player applies while a Light backup is still being restored in combat is not an automatic write:
-- it waits for combat, then writes and activates its layout, and the summary leaves Waiting.
do
	local env, K = W.New()
	local state = { saved = {}, active = 1 }
	Fake.Install(env, state)
	assert(K.Setup.Apply({ layout = "DPS", modules = {}, light = false }), "the full setup")
	env.RunTimers()
	assert(K.Setup.Apply({ layout = "DPS", modules = {}, light = true }), "the Light setup")
	env.RunTimers()
	env.SetCombat(true)
	assert(K.Profiles.Restore(), "Restore backup in combat")
	assert(K.Setup.Apply({ layout = "Tank", modules = {}, light = false }), "the Tank setup in the same combat")
	assert(K.Setup.EditMode.Last().state == "waiting", "the summary waits for combat to end")
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	local layout, index = Fake.Named(state, "KstyleUI Tank")
	assert(layout and state.active == index + 2 and state.activated == index + 2, "the Tank setup saves and activates KstyleUI Tank once combat ends")
	assert(K.Setup.EditMode.Last().state ~= "waiting", "the summary leaves Waiting: " .. tostring(K.Setup.EditMode.Last().state))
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
	local preset = style == "medallions" and "fives" or "beside"
	if style == "frames" then K.Options.Write("HudStyle", "style", "frames") end
	K.Options.Write("ActionBars", "extraBarsLayout", preset)
	env.RunTimers()
	assert(K.Store.Module("ActionBars").extraBarsApplied == preset, style .. ": the player's Extra bars preset is in place")
	local owned = preset == "fives" and { "bar1", "bar2", "bar4", "bar5" } or { "bar4", "bar5" }
	local shape = {}
	for _, bar in ipairs(owned) do
		local cfg = K.Store.Module("ActionBars")[bar]
		shape[bar] = { rows = cfg.rows, perRow = cfg.perRow, showEmpty = cfg.showEmpty, growth = cfg.growth }
	end
	local attempts = state.attempts or 0
	-- Action Bars puts a preset's shape back after any write to it, so the settled shape alone cannot show whether
	-- setup wrote over it: record setup's own writes to the bars the preset shapes, and the places it saves for them.
	local write, touched = K.Options.Write, {}
	K.Options.Write = function(module, key, ...)
		local bar = module == "ActionBars" and type(key) == "string" and key:match("^(bar%d)%.")
		if bar then touched[bar] = key end
		return write(module, key, ...)
	end
	-- A place the player saved for each preset bar, unlike any layout's, so a setup write over it shows.
	local places = {}
	for i, bar in ipairs(owned) do
		places[bar] = { anchor = "CENTER", x = 30 + i, y = -40 - i }
		K.Store.Layout()["actionbars." .. bar] = Copy(places[bar])
	end
	assert(K.Setup.Apply({ layout = "DPS", modules = { ActionBars = true }, hudStyle = style, light = true }), style .. ": the Light Apply")
	K.Options.Write = write
	env.RunTimers()
	for _, bar in ipairs(owned) do
		assert(touched[bar] == nil, style .. ": the Light setup writes none of " .. bar .. "'s settings under the " .. preset .. " preset, but wrote " .. tostring(touched[bar]))
		assert(Same(K.Store.Layout()["actionbars." .. bar], places[bar]), style .. ": the Light setup leaves " .. bar .. "'s saved place under the " .. preset .. " preset")
	end
	assert(touched.bar3 ~= nil, style .. ": the Light setup still writes the DPS settings of bar 3, which the preset does not shape")
	local bars, crest = K.Store.Module("ActionBars"), K.Store.Module("Crest")
	if style == "medallions" then
		assert(bars.slab == false and crest.placement == "free", "medallions: the Light setup splits the slab and sets the crest Free to move")
	else
		assert(bars.slab ~= false and crest.placement == "slab", "frames: the Light setup leaves the slab and crest settings alone")
	end
	assert(math.abs(K.Scale.AppliedUserScale() - 1) < 1e-6, style .. ": the HUD is drawn at size 1 at 3456x2234: " .. tostring(K.Scale.AppliedUserScale()))
	assert((state.attempts or 0) == attempts, style .. ": no Edit Mode write")
	assert(bars.extraBarsLayout == preset and bars.extraBarsApplied == preset, style .. ": the Light setup keeps the player's Extra bars preset")
	for _, bar in ipairs(owned) do
		local cfg, was = bars[bar], shape[bar]
		assert(cfg.rows == was.rows and cfg.perRow == was.perRow and cfg.showEmpty == was.showEmpty and cfg.growth == was.growth,
			style .. ": the " .. preset .. " Extra bars preset keeps " .. bar .. "'s rows, buttons per row, empty slots and growth")
	end
	assert(bars.bar3.showEmpty == false, style .. ": Action Bars is picked, so the DPS layout's bar settings are written")
	assert(K.Profiles.Restore(), style .. ": Restore backup")
	env.RunTimers()
	bars, crest = K.Store.Module("ActionBars"), K.Store.Module("Crest")
	assert(bars.slab ~= false and crest.placement == "slab", style .. ": Restore rejoins the slab and puts the crest back in it")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Action Bars left off, under Medallions: the Light setup writes none of its DPS settings or seeded add-on settings, leaves
-- its panels where the player put them and leaves the slab joined and the crest in it.
do
	local state = { saved = {}, active = 1 }
	local env, K = AB.New({ width = 1920, height = 1080, setup = function(e) Fake.Install(e, state) end })
	AB.Enable(env, K)
	K.Options.Write("ActionBars", "bar3.showEmpty", true)
	K.Options.Write("ActionBars", "bar1.perRow", 6)
	K.Store.Layout()["actionbars.bar2"] = { anchor = "TOP", x = 40, y = -80 }
	local seeded = { ["ActionBars.bar6.showEmpty"] = not K.Store.Module("ActionBars").bar6.showEmpty }
	assert(K.Setup.Apply({ layout = "DPS", modules = {}, hudStyle = "medallions", light = true, addonSettings = seeded }), "the Light Apply with Action Bars off")
	env.RunTimers()
	local bars = K.Store.Module("ActionBars")
	assert(bars.bar3.showEmpty == true and bars.bar1.perRow == 6, "Action Bars is left off, so its settings stay the player's")
	assert(bars.bar6.showEmpty ~= seeded["ActionBars.bar6.showEmpty"], "Action Bars is left off, so a seeded add-on setting for it is not written")
	assert(bars.slab ~= false and K.Store.Module("Crest").placement == "slab", "Action Bars is left off, so the slab stays joined and the crest in it")
	local bar2 = K.Store.Layout()["actionbars.bar2"]
	assert(bar2 and bar2.anchor == "TOP" and bar2.x == 40 and bar2.y == -80, "Action Bars is left off, so bar 2 stays where the player put it")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("setup light: picked modules, DPS places, no Edit Mode write, size 100%, Medallions slab and crest, Restore backup passed")
