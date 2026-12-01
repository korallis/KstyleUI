-- test-skins-restedxp-header-band.lua: when the Interface size changes while RestedXP's guide shows, the guide card keeps the chrome of a card that booted at the new size, with no Medallions header band under its cap. The bug: a guide card built at 100% on a 1920x1080 screen and moved to 60% drew a gradient band and a full-width divider line under its title, which neither a card booted at 60% nor one at 100% draws. The cap is made before the card's glass, so it finds no card to band at boot; the restyle a size change runs measured it against the glass and the band came back.
local S = dofile("Tools/regression/skins_env.lua")
local Fake = dofile("Tools/regression/restedxp_fake.lua")

-- The reference picture's step as RestedXP's guide file writes it (Tools/render/scenes/_reference.lua).
local STEP = { title = "Step 134", elements = {
	{ text = "|Tinterface/worldmap/chatbubble_64grey.blp:20|tTalk to |cRXP_FRIENDLY_Aarnor Galestrike::254082|r" },
	{ text = "Train your class spells" },
} }

local function Settle(env)
	env.RunTimers()
	S.W.Settle(env)
	env.RunTimers()
end

local function Boot(size)
	local rxp
	local env, K = S.New({
		width = 1920, height = 1080, uiScale = 1,
		saved = { version = 12, profiles = { Default = { Appearance = { uiScale = size, uiScaleAuto = false }, Layout = { preset = "DPS" } } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} },
		setup = function(e)
			rxp = Fake.Install(e, {})
		end,
	})
	K.Modules.Enable("Skins")
	rxp.fake.guide({ STEP })
	rxp.SetStep()
	Settle(env)
	assert(K.Widgets.Medallions(), "the guide card is on Medallions steel, the style that draws header bands")
	local glass = K.Skin.Parts(rxp.RXPFrame).backdrop
	assert(glass and glass.chrome, "the guide card has its glass")
	return env, K, glass.chrome
end

-- Band(chrome) -> whether the card draws its header band, and the band's depth.
local function Band(chrome)
	for i = 1, 3 do
		local part = chrome.header and chrome.header[i]
		if part and part:IsShown() then
			return true, chrome.headerUnits
		end
	end
	return false, chrome.headerUnits
end

for _, change in ipairs({ { 1, 0.6 }, { 0.6, 1 } }) do
	local from, to = change[1], change[2]
	local what = string.format("Interface size %d%% to %d%%", from * 100, to * 100)
	local _, _, twin = Boot(to)
	assert(not Band(twin), what .. ": a card booted at " .. to * 100 .. "% draws no header band")
	local env, K, chrome = Boot(from)
	assert(not Band(chrome), what .. ": the card draws no header band before the change")
	K.Options.Write("Appearance", "uiScale", to)
	Settle(env)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. tostring(env._errors[1]))
	local drawn, units = Band(chrome)
	assert(not drawn, string.format("%s: the card draws no header band after the change, as one booted at %d%%, got a band %s units deep", what, to * 100, tostring(units)))
end

print("skins restedxp header band ok")
