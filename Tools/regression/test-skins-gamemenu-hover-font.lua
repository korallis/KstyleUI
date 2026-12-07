-- test-skins-gamemenu-hover-font.lua: a game menu button's label keeps the skin's face, size and shadow while the pointer is over it, after the pointer leaves, after the menu builds its list again, on a button another addon adds, while the button is disabled, with motion off, after the text size changes and when another addon makes the label's colour secret or the client answers none, each state shows the skin's colour for it (rest, hover, disabled), and the hover still lights the button (DC-20261207-11: a tester saw Exit Game and Return to Game grow under the pointer and stay large, because the template's GameFontHighlightLarge replaced the skin's font on each state change). Turning the skin or the Skins module off stops the state fonts; turning it back on gives them to every button on the next open, one first seen while it was off included; and a label's font family carries into them.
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

-- Look(env, text) -> the label's face and size, colour and shadow.
local function Look(env, text)
	return Font(text) .. " colour " .. Numbers(env, text:GetTextColor()) .. Shadow(env, text)
end

-- Want(env, K, text, colour) -> the look the label should show in one state: its face, size and shadow now, in the
-- skin's colour for that state.
local function Want(env, K, text, colour)
	return Font(text) .. " colour " .. Numbers(env, K.Widgets.Rgba(colour)) .. Shadow(env, text)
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

-- WatchStateFonts(env, button) -> a function that counts the state fonts written to the button since.
local function WatchStateFonts(env, button)
	local writes = 0
	for _, method in ipairs({ "SetNormalFontObject", "SetHighlightFontObject", "SetDisabledFontObject" }) do
		env.hooksecurefunc(button, method, function()
			writes = writes + 1
		end)
	end
	return function()
		return writes
	end
end

-- Open(setup) builds the game menu with another addon's InitButtons hook, turns Skins on and shows the menu.
local function Open(setup)
	local env, K, ns = S.New({ setup = setup, before = function(e)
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
	local want = Font(env.GameFontHighlightLarge) .. " colour 1,1,1 shadow 0,0,0 offset 1,-1"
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
-- that already has its state fonts takes no font writes.
local lit = first[7]
local installed = WatchStateFonts(env, first[1])
W.Enter(lit)
W.Settle(env)
Reopen(env, menu)
assert(K.Skin.Parts(lit).hoverT == 0, "a button lit when the menu builds its list again goes dark")
assert(installed() == 0, "a button that has its state fonts takes no font writes when the menu opens again, got " .. installed())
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
-- secret one.
local secretLabel, silentLabel = Label(reopened[2]), Label(reopened[3])
secretLabel:SetTextColor(1, 1, 1, env.Secret(0.75))
rawset(silentLabel, "GetTextColor", function() end)
env.SetCombat(true)
K.Options.Write("Skins", "text.size", 1.1)
env.RunTimers()
W.Settle(env)
env.SetCombat(false)
env.RunTimers()
W.Settle(env)
assert(#env._errors == 0 and K.ErrorCount() == 0, "a secret or missing label colour throws nothing: " .. tostring(env._errors[1]))
assert(Font(secretLabel) ~= larger, "the text size change reaches a label with a secret colour, still " .. Font(secretLabel))
rawset(silentLabel, "GetTextColor", nil)
PointerPasses(env, K, { reopened[3] }, "after its colour answered nothing")
PointerPasses(env, K, { reopened[2] }, "with a secret colour", false)

-- Turning the game menu skin or the Skins module off stops the state fonts until the reload: the reopened menu leaves a
-- button another addon adds in Blizzard's fonts and writes no state font to a button it skinned before. The hook still
-- dresses that button's body while the skin is off; turned back on, the next open gives every button its state fonts,
-- that one included.
for _, off in ipairs({ "gameMenu.enabled", "Skins" }) do
	local offEnv, offK, _, offMenu = Open()
	local watched = WatchStateFonts(offEnv, Buttons(offMenu)[1])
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
	Turn(false)
	Reopen(offEnv, offMenu)
	local added = Buttons(offMenu)[9]
	assert(added and Label(added):GetText() == ADDED, off .. " off: another addon's button still joins the list")
	assert(offK.Skin.IsSkinned(added, "Button"), off .. " off: this case needs a button whose body the hook dressed while the skin was off")
	local normal = added:GetNormalFontObject()
	assert(normal == offEnv.GameFontHighlightLarge, off .. " off: the added button keeps Blizzard's normal font, got " .. tostring(normal and normal:GetName()))
	assert(watched() == 0, off .. " off: the button skinned before takes no state font when the menu opens again, got " .. watched())
	Turn(true)
	Reopen(offEnv, offMenu)
	local back = Buttons(offMenu)
	assert(back[9] == added, off .. " back on: the pool hands the added button back")
	PointerPasses(offEnv, offK, back, off .. " back on")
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

print("game menu labels keep their face and size and show the skin's rest, hover and disabled colours through hover, leave, reopen, added buttons, disable, motion off, text size and secret colours; the state fonts stop with the skin, come back with it for every button and carry the label's font family")
