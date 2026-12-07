-- test-skins-gamemenu-hover-font.lua: a game menu button's label keeps the skin's face, size and shadow while the pointer is over it, after the pointer leaves, after the menu builds its list again, on a button another addon adds, while the button is disabled, with motion off, after the text size changes and when another addon makes the label's colour secret or the client answers none, each state shows the skin's colour for it (rest, hover, disabled), and the hover still lights the button (DC-20261207-11: a tester saw Exit Game and Return to Game grow under the pointer and stay large, because the template's GameFontHighlightLarge replaced the skin's font on each state change). Turning the skin or the Skins module off gives every button Blizzard's fonts back and stops the skin's work on them; turning it back on puts the skin's fonts back on every button, one first seen while it was off included; a label's font family carries into them; and the stub runs strict, so no method it has not modelled answers silently.
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S
local W = S.W

local ADDED = "Addon Settings"

local function Font(text)
	local path, size, flags = text:GetFont()
	return string.format("%s %.4f %s", tostring(path), size or -1, tostring(flags))
end

-- Numbers(...) -> the values as text, with "secret" for a secret one.
local function Numbers(env, ...)
	local parts = {}
	for i = 1, select("#", ...) do
		local value = (select(i, ...))
		parts[i] = env.issecretvalue(value) and "secret" or tostring(value)
	end
	return table.concat(parts, ",")
end

local function Shadow(env, text)
	return " shadow " .. Numbers(env, text:GetShadowColor()) .. " offset " .. Numbers(env, text:GetShadowOffset())
end

-- Layout(text) -> the label's line spacing and justification, which no state font may change.
local function Layout(text)
	return " spacing " .. tostring(text:GetSpacing()) .. " justify " .. tostring(text:GetJustifyH()) .. " " .. tostring(text:GetJustifyV())
end

-- Look(env, text) -> the label's face and size, colour, shadow, spacing and justification.
local function Look(env, text)
	return Font(text) .. " colour " .. Numbers(env, text:GetTextColor()) .. Shadow(env, text) .. Layout(text)
end

-- Want(env, K, text, colour) -> the look the label should show in one state: its face, size, shadow, spacing and
-- justification now, in the skin's colour for that state.
local function Want(env, K, text, colour)
	return Font(text) .. " colour " .. Numbers(env, K.Widgets.Rgba(colour)) .. Shadow(env, text) .. Layout(text)
end

local function Label(button)
	return button:GetFontString()
end

local function Buttons(menu)
	local list = {}
	for button in menu.buttonPool:EnumerateActive() do
		list[#list + 1] = button
	end
	return list
end

local FONT_WRITES = { "CopyFontObject", "SetFont", "SetShadowOffset", "SetShadowColor", "SetSpacing", "SetJustifyH", "SetJustifyV", "SetTextColor" }

-- WatchStateFonts(env, button) -> a function that counts the state fonts written to the button, and the writes to the
-- state fonts it has now, since.
local function WatchStateFonts(env, button)
	local writes = 0
	local function Count()
		writes = writes + 1
	end
	for _, method in ipairs({ "SetNormalFontObject", "SetHighlightFontObject", "SetDisabledFontObject" }) do
		env.hooksecurefunc(button, method, Count)
	end
	for _, font in ipairs({ button:GetNormalFontObject(), button:GetHighlightFontObject(), button:GetDisabledFontObject() }) do
		for _, method in ipairs(FONT_WRITES) do
			env.hooksecurefunc(font, method, Count)
		end
	end
	return function()
		return writes
	end
end

-- Open(setup) builds the game menu with another addon's InitButtons hook, turns Skins on and shows the menu. The stub
-- runs strict: a method it has not modelled raises instead of doing nothing.
local function Open(setup)
	local env, K, ns = S.New({ strict = true, setup = setup, before = function(e)
		local B = S.Blizzard(e)
		Windows.Build("gamemenu", e, B)
		e.hooksecurefunc(e.GameMenuFrame, "InitButtons", function(menu)
			menu:AddButton(ADDED)
		end)
	end })
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_GameMenu")
	S.Show(env.GameMenuFrame)
	env.RunTimers()
	W.Settle(env)
	assert(ns.Skins.IsApplied("gameMenu"), "the game menu skin applies when the menu shows")
	return env, K, ns, env.GameMenuFrame
end

-- Reopen(env, menu) closes the menu and opens it again, building its list as Blizzard does on each open.
local function Reopen(env, menu)
	menu:Hide()
	menu:InitButtons()
	S.Show(menu)
	env.RunTimers()
	W.Settle(env)
end

local env, K, ns, menu = Open()

-- Positive control: a template button with no skin shows its highlight font's face, size, colour and shadow under the
-- pointer, so a label that keeps its look below did not keep it through a stub that swaps nothing.
do
	local plain = env.CreateFrame("Button", nil, env.UIParent)
	local text = plain:CreateFontString(nil, "OVERLAY")
	text:SetFont("Fonts\\ARIALN.TTF", 11, "")
	text:SetTextColor(0.2, 0.4, 0.6, 1)
	text:SetShadowColor(0.1, 0.1, 0.1, 0.5)
	text:SetShadowOffset(2, -2)
	plain:SetFontString(text)
	plain:SetNormalFontObject(env.GameFontHighlightLarge)
	plain:SetHighlightFontObject(env.GameFontHighlightLarge)
	W.Enter(plain)
	local want = Font(env.GameFontHighlightLarge) .. " colour 1,1,1,1 shadow 0,0,0,1 offset 1,-1" .. Layout(env.GameFontHighlightLarge)
	assert(Look(env, text) == want, "the stub gives a button's label its highlight font's look under the pointer, got " .. Look(env, text))
end

-- Positive controls for the stub's Font, as the client's: it refuses a missing or secret shadow, so a state font cannot
-- drop the label's shadow without an error; a plain Font is its own font for every alphabet; and a copy keeps its look
-- when the font it copied changes.
do
	local font = env.CreateFont()
	assert(not pcall(font.SetShadowOffset, font), "a Font refuses a missing shadow offset")
	assert(not pcall(font.SetShadowColor, font, 0, 0, env.Secret(0)), "a Font refuses a secret shadow colour")
	assert(pcall(font.SetShadowColor, font, 0, 0, 0), "a Font takes a shadow colour with no alpha")
	assert(font:GetFontObjectForAlphabet("korean") == font, "a plain Font answers itself for an alphabet")
	font:SetTextColor(1, 0, 0)
	local copy = env.CreateFont()
	copy:CopyFontObject(font)
	font:SetTextColor(0, 1, 0)
	assert(Numbers(env, copy:GetTextColor()) == "1,0,0", "a copied Font keeps its colour, got " .. Numbers(env, copy:GetTextColor()))
end

local SKIN_FACE = (ns.Style.Font("body"))

-- PointerPasses(env, K, buttons, when, colourAtRest) passes the pointer over each button and away. At each state change
-- the client gives the label the button's state font, so the label must then show its face, size and shadow at rest in
-- the skin's colour for the new state, as the skin's paint does once it settles. colourAtRest false skips the colour
-- check before the pointer comes, for a label another addon coloured.
local function PointerPasses(e, k, buttons, when, colourAtRest)
	for _, button in ipairs(buttons) do
		local text = Label(button)
		local name = text:GetText() .. " " .. when
		local rest, hover = Want(e, k, text, "text"), Want(e, k, text, "textHover")
		assert((text:GetFont()) == SKIN_FACE, name .. ": the label is in the skin's face before the pointer comes, got " .. Font(text))
		assert(colourAtRest == false or Look(e, text) == rest, name .. ": at rest the label shows " .. rest .. ", got " .. Look(e, text))
		W.Enter(button)
		assert(Look(e, text) == hover, name .. ": the highlight state font shows " .. hover .. ", got " .. Look(e, text))
		W.Settle(e)
		assert(Look(e, text) == hover, name .. ": under the pointer the label shows " .. hover .. ", got " .. Look(e, text))
		assert(k.Skin.Parts(button).hoverT == 1, name .. ": the button still lights under the pointer")
		W.Leave(button)
		assert(Look(e, text) == rest, name .. ": the normal state font shows " .. rest .. ", got " .. Look(e, text))
		W.Settle(e)
		assert(Look(e, text) == rest, name .. ": after the pointer leaves the label shows " .. rest .. ", got " .. Look(e, text))
		assert(k.Skin.Parts(button).hoverT == 0, name .. ": the light goes when the pointer leaves")
	end
end

local first = Buttons(menu)
assert(#first == 8, "the menu opens with its eight buttons, got " .. #first)
local restFont = Font(Label(first[1]))
PointerPasses(env, K, first, "on the first open")

-- The menu builds its list again on each open: AddButton clears the buttons' OnEnter and OnLeave and another addon's
-- hook adds its own button. A button still lit then has lost the OnLeave that would dim it, so the skin dims it. A button
-- that already has its state fonts takes no font writes, and its state fonts take none.
local lit = first[7]
local installed = WatchStateFonts(env, first[1])
W.Enter(lit)
W.Settle(env)
Reopen(env, menu)
assert(K.Skin.Parts(lit).hoverT == 0, "a button lit when the menu builds its list again goes dark")
assert(installed() == 0, "a button that has its state fonts takes no font writes when the menu opens again, and its fonts none, got " .. installed())
local reopened = Buttons(menu)
assert(#reopened == 9 and Label(reopened[9]):GetText() == ADDED, "another addon's button joins the list when the menu opens again")
assert(Font(Label(reopened[9])) == restFont, "the added button's label takes the skin's font, got " .. Font(Label(reopened[9])))
PointerPasses(env, K, reopened, "after the menu opens again")

-- A button Blizzard disables (Log Out and Exit Game while they are unavailable) shows its disabled font: the skin's face
-- and size in the skin's disabled colour, and its colour again once enabled.
local logout = Label(reopened[6])
local enabledLook, disabledLook = Want(env, K, logout, "text"), Want(env, K, logout, "textDisabled")
reopened[6]:SetEnabled(false)
assert(Look(env, logout) == disabledLook, "a disabled button's label shows " .. disabledLook .. ", got " .. Look(env, logout))
reopened[6]:SetEnabled(true)
assert(Look(env, logout) == enabledLook, "an enabled button's label shows " .. enabledLook .. ", got " .. Look(env, logout))

-- With motion off the hover colour comes at once, and the state fonts show the same colours.
local motion = K.Options.Read("Appearance", "motion")
K.Options.Write("Appearance", "motion", "off")
PointerPasses(env, K, reopened, "with motion off")
K.Options.Write("Appearance", "motion", motion)

-- A text size change restyles every label; the pointer then keeps the new size.
K.Options.Write("Skins", "text.size", 1.25)
env.RunTimers()
W.Settle(env)
local larger = Font(Label(reopened[1]))
assert(larger ~= restFont, "the text size setting changes the labels, still " .. larger)
PointerPasses(env, K, reopened, "after the text size changes")
assert(Font(Label(reopened[1])) == larger, "the label keeps the new size")

assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

-- Another addon may give a label a secret alpha, and GetTextColor may answer nothing (SimpleFontStringAPIDocumentation.lua:367
-- at Forever 9dc84f0). Neither stops a restyle, and the state fonts then show the skin's colours in place of the
-- secret one. Blizzard's own code may give a label a secret shadow (SetShadowColor allows secrets when untainted, :622);
-- the state fonts keep their last shadow and still take the new size.
local secretLabel, silentLabel, shadowLabel = Label(reopened[2]), Label(reopened[3]), Label(reopened[4])
secretLabel:SetTextColor(1, 1, 1, env.Secret(0.75))
rawset(silentLabel, "GetTextColor", function() end)
rawset(shadowLabel, "GetShadowColor", function()
	return 0, 0, 0, env.Secret(1)
end)
env.SetCombat(true)
K.Options.Write("Skins", "text.size", 1.1)
env.RunTimers()
W.Settle(env)
env.SetCombat(false)
env.RunTimers()
W.Settle(env)
assert(#env._errors == 0 and K.ErrorCount() == 0, "a secret or missing label colour, or a secret shadow, throws nothing: " .. tostring(env._errors[1]))
assert(Font(secretLabel) ~= larger, "the text size change reaches a label with a secret colour, still " .. Font(secretLabel))
rawset(silentLabel, "GetTextColor", nil)
PointerPasses(env, K, { reopened[3] }, "after its colour answered nothing")
PointerPasses(env, K, { reopened[2] }, "with a secret colour", false)
PointerPasses(env, K, { reopened[4] }, "with a secret shadow")
rawset(shadowLabel, "GetShadowColor", nil)

-- BlizzardPasses(env, buttons, when) checks each button has Blizzard's state fonts and passes the pointer over it and
-- away: its label stays in Blizzard's font throughout.
local function BlizzardPasses(e, buttons, when)
	local large = Font(e.GameFontHighlightLarge)
	for _, button in ipairs(buttons) do
		local text = Label(button)
		local name = text:GetText() .. " " .. when
		assert(button:GetNormalFontObject() == e.GameFontHighlightLarge and button:GetHighlightFontObject() == e.GameFontHighlightLarge
			and button:GetDisabledFontObject() == e.GameFontDisableLarge, name .. ": the button has Blizzard's state fonts")
		assert(Font(text) == large, name .. ": the label is in Blizzard's font, got " .. Font(text))
		W.Enter(button)
		W.Settle(e)
		assert(Font(text) == large, name .. ": under the pointer the label keeps Blizzard's font, got " .. Font(text))
		W.Leave(button)
		W.Settle(e)
		assert(Font(text) == large, name .. ": after the pointer leaves the label keeps Blizzard's font, got " .. Font(text))
	end
end

-- Turning the game menu skin or the Skins module off gives every button Blizzard's state fonts back and its label
-- Blizzard's font, and stops the skin's work on them: the reopened menu leaves a button another addon adds in Blizzard's
-- art, writes no font to the others, and a text size change leaves the labels alone. The bodies keep the skin until the
-- reload. Turned back on, the skin puts its fonts back on every button at once, the one first seen while it was off
-- included, in the text size set meanwhile, and again each time the menu opens.
for _, off in ipairs({ "gameMenu.enabled", "Skins" }) do
	local offEnv, offK, _, offMenu = Open()
	local function Turn(on)
		if off ~= "Skins" then
			offK.Options.Write("Skins", off, on)
		elseif on then
			offK.Modules.Enable("Skins")
		else
			offK.Modules.Disable("Skins")
		end
		offEnv.RunTimers()
		W.Settle(offEnv)
	end
	local skinFont = Font(Label(Buttons(offMenu)[1]))
	Turn(false)
	BlizzardPasses(offEnv, Buttons(offMenu), off .. " off")
	local watched = WatchStateFonts(offEnv, Buttons(offMenu)[1])
	offK.Options.Write("Skins", "text.size", 1.2)
	offEnv.RunTimers()
	W.Settle(offEnv)
	Reopen(offEnv, offMenu)
	local added = Buttons(offMenu)[9]
	assert(added and Label(added):GetText() == ADDED, off .. " off: another addon's button still joins the list")
	assert(not offK.Skin.IsSkinned(added, "Button"), off .. " off: the skin leaves a button another addon adds in Blizzard's art")
	assert(watched() == 0, off .. " off: opening the menu again writes no font to a button, got " .. watched())
	BlizzardPasses(offEnv, Buttons(offMenu), off .. " off after a text size change and another open")
	Turn(true)
	local back = Buttons(offMenu)
	assert(offK.Skin.IsSkinned(added, "Button"), off .. " back on: the skin dresses the button first seen while it was off")
	assert(Font(Label(back[1])) ~= skinFont, off .. " back on: the labels take the text size set while the skin was off, still " .. skinFont)
	PointerPasses(offEnv, offK, back, off .. " back on")
	Reopen(offEnv, offMenu)
	PointerPasses(offEnv, offK, Buttons(offMenu), off .. " back on after the menu opens again")
	assert(#offEnv._errors == 0 and offK.ErrorCount() == 0, tostring(offEnv._errors[1]))
end

-- With font families, the state font copies the label's family, so text in another alphabet keeps the game's face for
-- it under the pointer instead of drawing as boxes in a face without those glyphs.
do
	local familyEnv, _, _, familyMenu = Open(function(e)
		e.ModelFontFamilies()
	end)
	local button = Buttons(familyMenu)[1]
	local label = Label(button)
	local family = label:GetFontObject()
	local korean = family and family:GetFontObjectForAlphabet("korean")
	assert(korean and korean ~= family and (korean:GetFont()) ~= (family:GetFont()), "the kit draws the label in a family with the game's Korean face")
	W.Enter(button)
	W.Settle(familyEnv)
	local shown = label:GetFontObject()
	assert(shown ~= family, "under the pointer the label draws in the button's state font")
	local member = shown:GetFontObjectForAlphabet("korean")
	assert(member and member ~= shown and (member:GetFont()) == (korean:GetFont()), "the state font draws Korean in the family's Korean face, got " .. tostring(member and member:GetFont()))
	assert(#familyEnv._errors == 0, tostring(familyEnv._errors[1]))
end

print("game menu labels keep their face and size and show the skin's rest, hover and disabled colours through hover, leave, reopen, added buttons, disable, motion off, text size and secret colours; switching the skin off gives Blizzard's fonts back, switching it on puts the skin's back on every button, and the state fonts carry the label's font family")
