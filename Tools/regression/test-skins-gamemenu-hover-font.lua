-- test-skins-gamemenu-hover-font.lua: a game menu button's label keeps the skin's face and size while the pointer is over it, after the pointer leaves, after the menu builds its list again, on a button another addon adds, while the button is disabled and after the text size changes, and the hover still lights the button (DC-20261207-11: a tester saw Exit Game and Return to Game grow under the pointer and stay large, because the template's GameFontHighlightLarge replaced the skin's font on each state change).
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S
local W = S.W

local ADDED = "Addon Settings"

local function Font(text)
	local path, size, flags = text:GetFont()
	return string.format("%s %.4f %s", tostring(path), size or -1, tostring(flags))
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

local env, K, ns = S.New({ before = function(e)
	local B = S.Blizzard(e)
	Windows.Build("gamemenu", e, B)
	e.hooksecurefunc(e.GameMenuFrame, "InitButtons", function(menu)
		menu:AddButton(ADDED)
	end)
end })
local menu = env.GameMenuFrame
K.Modules.Enable("Skins")
S.LoadAddOn(env, "Blizzard_GameMenu")
S.Show(menu)
env.RunTimers()
W.Settle(env)
assert(ns.Skins.IsApplied("gameMenu"), "the game menu skin applies when the menu shows")

-- Positive control: a template button with no skin shows its highlight font under the pointer, so a label that keeps
-- its size below did not keep it through a stub that swaps nothing.
do
	local plain = env.CreateFrame("Button", nil, env.UIParent)
	local text = plain:CreateFontString(nil, "OVERLAY")
	text:SetFont("Fonts\\ARIALN.TTF", 11, "")
	plain:SetFontString(text)
	plain:SetNormalFontObject(env.GameFontHighlightLarge)
	plain:SetHighlightFontObject(env.GameFontHighlightLarge)
	W.Enter(plain)
	assert(Font(text) == Font(env.GameFontHighlightLarge), "the stub gives a button's label its highlight font under the pointer, got " .. Font(text))
end

local SKIN_FACE = (ns.Style.Font("body"))

local function PointerPasses(buttons, when)
	for _, button in ipairs(buttons) do
		local text = Label(button)
		local name = text:GetText() .. " " .. when
		local rest = Font(text)
		assert((text:GetFont()) == SKIN_FACE, name .. ": the label is in the skin's face before the pointer comes, got " .. rest)
		W.Enter(button)
		W.Settle(env)
		assert(Font(text) == rest, name .. ": the label keeps its face and size under the pointer, " .. rest .. " became " .. Font(text))
		assert(K.Skin.Parts(button).hoverT == 1, name .. ": the button still lights under the pointer")
		W.Leave(button)
		W.Settle(env)
		assert(Font(text) == rest, name .. ": the label keeps its face and size after the pointer leaves, " .. rest .. " became " .. Font(text))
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
menu:Hide()
menu:InitButtons()
S.Show(menu)
env.RunTimers()
W.Settle(env)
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
print("game menu labels keep their face and size through hover, leave, reopen, added buttons, disable and text size")
