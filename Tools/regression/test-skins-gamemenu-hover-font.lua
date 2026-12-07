-- test-skins-gamemenu-hover-font.lua: a game menu button's label keeps the skin's face and size while the pointer is over it, its state fonts carry the label's colour and shadow, after the pointer leaves, after the menu builds its list again, on a button another addon adds, while the button is disabled, after the text size changes and when another addon makes the label's colour secret or the client answers none, and the hover still lights the button (DC-20261207-11: a tester saw Exit Game and Return to Game grow under the pointer and stay large, because the template's GameFontHighlightLarge replaced the skin's font on each state change). Turning the skin or the Skins module off stops the state fonts, and a label's font family carries into them.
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

-- Look(env, text) -> the label's face and size, colour and shadow.
local function Look(env, text)
	return Font(text) .. " colour " .. Numbers(env, text:GetTextColor()) .. " shadow " .. Numbers(env, text:GetShadowColor())
		.. " offset " .. Numbers(env, text:GetShadowOffset())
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

-- PointerPasses(buttons, when, look) passes the pointer over each button and away. At each state change the client
-- gives the label the button's state font, so the label must then read as it did at rest (look, default: face, size,
-- colour and shadow); the skin's paint then brightens it under the pointer and dims it again, keeping face and size.
local function PointerPasses(buttons, when, look)
	look = look or Look
	for _, button in ipairs(buttons) do
		local text = Label(button)
		local name = text:GetText() .. " " .. when
		local rest, restFont = look(env, text), Font(text)
		assert((text:GetFont()) == SKIN_FACE, name .. ": the label is in the skin's face before the pointer comes, got " .. rest)
		W.Enter(button)
		assert(look(env, text) == rest, name .. ": the highlight state font matches the label, " .. rest .. " became " .. look(env, text))
		W.Settle(env)
		assert(Font(text) == restFont, name .. ": the label keeps its face and size under the pointer, " .. restFont .. " became " .. Font(text))
		assert(K.Skin.Parts(button).hoverT == 1, name .. ": the button still lights under the pointer")
		W.Leave(button)
		assert(look(env, text) == rest, name .. ": the normal state font matches the label, " .. rest .. " became " .. look(env, text))
		W.Settle(env)
		assert(look(env, text) == rest, name .. ": the label is back to its look after the pointer leaves, " .. rest .. " became " .. look(env, text))
		assert(K.Skin.Parts(button).hoverT == 0, name .. ": the light goes when the pointer leaves")
	end
end

local first = Buttons(menu)
assert(#first == 8, "the menu opens with its eight buttons, got " .. #first)
local restFont = Font(Label(first[1]))
PointerPasses(first, "on the first open")

-- The menu builds its list again on each open: AddButton clears the buttons' OnEnter and OnLeave and another addon's
-- hook adds its own button. A button still lit then has lost the OnLeave that would dim it, so the skin dims it.
local lit = first[7]
W.Enter(lit)
W.Settle(env)
Reopen(env, menu)
assert(K.Skin.Parts(lit).hoverT == 0, "a button lit when the menu builds its list again goes dark")
local reopened = Buttons(menu)
assert(#reopened == 9 and Label(reopened[9]):GetText() == ADDED, "another addon's button joins the list when the menu opens again")
assert(Font(Label(reopened[9])) == restFont, "the added button's label takes the skin's font, got " .. Font(Label(reopened[9])))
PointerPasses(reopened, "after the menu opens again")

-- A button Blizzard disables (Log Out and Exit Game while they are unavailable) shows its disabled font.
local logout = reopened[6]
logout:SetEnabled(false)
assert(Font(Label(logout)) == restFont, "a disabled button's label keeps its face and size, got " .. Font(Label(logout)))
logout:SetEnabled(true)
assert(Font(Label(logout)) == restFont, "an enabled button's label keeps its face and size, got " .. Font(Label(logout)))

-- A text size change restyles every label; the pointer then keeps the new size.
K.Options.Write("Skins", "text.size", 1.25)
env.RunTimers()
W.Settle(env)
local larger = Font(Label(reopened[1]))
assert(larger ~= restFont, "the text size setting changes the labels, still " .. larger)
PointerPasses(reopened, "after the text size changes")
assert(Font(Label(reopened[1])) == larger, "the label keeps the new size")

assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

-- Another addon may give a label a secret alpha, and GetTextColor may answer nothing (SimpleFontStringAPIDocumentation.lua:367
-- at Forever 9dc84f0). A Font refuses both, so the state font keeps its colour and still takes the label's face and size.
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
PointerPasses({ reopened[3] }, "with no colour")
-- A Font cannot hold the secret alpha, so under the pointer the label shows the state font's last plain colour, as it
-- showed Blizzard's highlight colour before; its face and size still hold.
PointerPasses({ reopened[2] }, "with a secret colour", function(_, text)
	return Font(text)
end)

-- Turning the game menu skin or the Skins module off stops the state fonts until the reload: the reopened menu leaves a
-- button another addon adds in Blizzard's fonts and writes no state font to a button it skinned before.
for _, off in ipairs({ "gameMenu.enabled", "Skins" }) do
	local offEnv, offK, _, offMenu = Open()
	local watched = Buttons(offMenu)[1]
	local writes = 0
	for _, method in ipairs({ "SetNormalFontObject", "SetHighlightFontObject", "SetDisabledFontObject" }) do
		offEnv.hooksecurefunc(watched, method, function()
			writes = writes + 1
		end)
	end
	if off == "Skins" then
		offK.Modules.Disable("Skins")
	else
		offK.Options.Write("Skins", off, false)
	end
	offEnv.RunTimers()
	W.Settle(offEnv)
	Reopen(offEnv, offMenu)
	local added = Buttons(offMenu)[9]
	assert(added and Label(added):GetText() == ADDED, off .. " off: another addon's button still joins the list")
	local normal = added:GetNormalFontObject()
	assert(normal == offEnv.GameFontHighlightLarge, off .. " off: the added button keeps Blizzard's normal font, got " .. tostring(normal and normal:GetName()))
	assert(writes == 0, off .. " off: the button skinned before takes no state font when the menu opens again, got " .. writes)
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

print("game menu labels keep their face and size through hover, leave, reopen, added buttons, disable, text size and secret colours; the state fonts stop with the skin and carry the label's font family")
