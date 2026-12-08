-- test-skins-gamemenu-hover-font.lua: a game menu button's label keeps the skin's face, size and shadow while the pointer is over it, after the pointer leaves, after the menu builds its list again, on a button another addon adds, while the button is disabled, with motion off, after the text size changes and when another addon makes the label's colour secret or the client answers none, each state shows the skin's colour for it (rest, hover, disabled), and the hover still lights the button (DC-20261207-11: a tester saw Exit Game and Return to Game grow under the pointer and stay large, because the template's GameFontHighlightLarge replaced the skin's font on each state change). Turning the skin or the Skins module off gives every button Blizzard's fonts back and stops the skin's work on them; turning it back on puts the skin's fonts back on every button, one first seen while it was off included; a label's font family carries into them; and the stub runs strict, so no method it has not modelled answers silently. Review 3 and the adversary review add cases: switched off, nothing paints a label; switching on adds no second hover and repaints at rest; one replaced state font does not stop the others coming back; a button a later addon hook adds is dressed; switching off under the pointer keeps the hover font; a secret enabled flag is never compared; and in combat the changed hooks make no protected call.
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S
local W = S.W

local ADDED, LATE = "Addon Settings", "Late Addon"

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

-- AddOne(env, menu) is another addon's InitButtons hook: it adds one button.
local function AddOne(_, menu)
	menu:AddButton(ADDED)
end

-- Open(setup, addButtons) builds the game menu with another addon's InitButtons hook (addButtons(env, menu), AddOne
-- when nil), turns Skins on and shows the menu, which builds its list as each show does. The stub runs strict: a method
-- it has not modelled raises instead of doing nothing.
local function Open(setup, addButtons)
	local env, K, ns = S.New({ strict = true, setup = setup, before = function(e)
		local B = S.Blizzard(e)
		Windows.Build("gamemenu", e, B)
		local add = addButtons or AddOne
		e.hooksecurefunc(e.GameMenuFrame, "InitButtons", function(menu)
			add(e, menu)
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

-- Reopen(env, menu) closes the menu and opens it again; the show builds its list again.
local function Reopen(env, menu)
	menu:Hide()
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
assert(#first == 9 and Label(first[9]):GetText() == ADDED, "the menu opens with its eight buttons and another addon's, got " .. #first)
local restFont = Font(Label(first[1]))
assert(Font(Label(first[9])) == restFont, "the added button's label takes the skin's font, got " .. Font(Label(first[9])))
PointerPasses(env, K, first, "on the first open")

-- The menu builds its list again on each open: Reset releases every button and AddButton takes each back, clearing its
-- OnEnter and OnLeave. A button still lit then has lost the OnLeave that would dim it, so the skin dims it. A button
-- that already has its state fonts takes no font writes, and its state fonts take none.
local lit = first[7]
local installed = WatchStateFonts(env, first[1])
W.Enter(lit)
W.Settle(env)
Reopen(env, menu)
assert(K.Skin.Parts(lit).hoverT == 0, "a button lit when the menu builds its list again goes dark")
assert(installed() == 0, "a button that has its state fonts takes no font writes when the menu opens again, and its fonts none, got " .. installed())
local reopened = Buttons(menu)
assert(#reopened == 9 and Label(reopened[9]):GetText() == ADDED, "another addon's button is in the list again when the menu opens again")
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

-- The two switches that turn the game menu skin off: its own setting and the Skins module.
local SWITCHES = { "gameMenu.enabled", "Skins" }

-- Switch(env, K, which, on) turns the game menu skin's setting ("gameMenu.enabled") or the Skins module ("Skins") on or
-- off as the settings do, and lets the menu settle.
local function Switch(e, k, which, on)
	if which ~= "Skins" then
		k.Options.Write("Skins", which, on)
	elseif on then
		k.Modules.Enable("Skins")
	else
		k.Modules.Disable("Skins")
	end
	e.RunTimers()
	W.Settle(e)
end

-- Turning the game menu skin or the Skins module off gives every button Blizzard's state fonts back and its label
-- Blizzard's font, and stops the skin's work on them: the reopened menu leaves a button a later addon adds in Blizzard's
-- art, writes no font to the others, and a text size change leaves the labels alone. The bodies keep the skin until the
-- reload. Turned back on, the skin puts its fonts back on every button at once, the one first seen while it was off
-- included, in the text size set meanwhile, and again each time the menu opens.
for _, off in ipairs(SWITCHES) do
	local offEnv, offK, _, offMenu = Open()
	local function Turn(on)
		Switch(offEnv, offK, off, on)
	end
	local skinFont = Font(Label(Buttons(offMenu)[1]))
	Turn(false)
	BlizzardPasses(offEnv, Buttons(offMenu), off .. " off")
	local watched = WatchStateFonts(offEnv, Buttons(offMenu)[1])
	offK.Options.Write("Skins", "text.size", 1.2)
	offEnv.RunTimers()
	W.Settle(offEnv)
	offEnv.hooksecurefunc(offMenu, "InitButtons", function(gameMenu)
		gameMenu:AddButton(LATE)
	end)
	Reopen(offEnv, offMenu)
	local added = Buttons(offMenu)[10]
	assert(added and Label(added):GetText() == LATE, off .. " off: a later addon's button joins the list")
	assert(not offK.Skin.IsSkinned(added, "Button"), off .. " off: the skin leaves a button a later addon adds in Blizzard's art")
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

-- Review 3 and the adversary review (DC-20261207-11) found ways the skin's hold on a label broke. Each case below builds
-- its own menu; every case runs and each failure is reported before the test fails.
local Fonts = dofile("Tools/regression/blizzard_fonts.lua")
local LOOK_WRITES = { "SetTextColor", "SetFont", "SetShadowColor", "SetShadowOffset", "SetSpacing" }

-- LabelWrites(buttons) -> a function that counts the look writes to the buttons' labels since.
local function LabelWrites(buttons)
	local function Total()
		local count = 0
		for _, button in ipairs(buttons) do
			for _, method in ipairs(LOOK_WRITES) do
				count = count + #W.Calls(Label(button), method)
			end
		end
		return count
	end
	local start = Total()
	return function()
		return Total() - start
	end
end

-- CountHovers(K) -> a function that counts the hover animations started since.
local function CountHovers(k)
	local started, hover = 0, k.Widgets.Hover
	k.Widgets.Hover = function(...)
		started = started + 1
		return hover(...)
	end
	return function()
		return started
	end
end

local function Colour(e, object)
	return Numbers(e, object:GetTextColor())
end

local function PassPointer(e, buttons)
	for _, button in ipairs(buttons) do
		W.Enter(button)
		W.Settle(e)
		W.Leave(button)
		W.Settle(e)
	end
end

local function NoErrors(e, k)
	assert(#e._errors == 0 and k.ErrorCount() == 0, tostring(e._errors[1]))
end

local CASES = {}

-- Turned off, the skin writes nothing more to a label and starts no hover: not a hover still running when it turns off,
-- not the pointer, not Core's repaint when Blizzard disables and enables a button, not a text size change, and not after
-- the menu opens again. A label the pointer left shows Blizzard's colour. The menu builds its list twice first, so every
-- button carries the skin's own hover handlers, not the ones Core adds when it first dresses a button. While the skin is
-- on a pointer pass paints the label, so the count sees its writes.
CASES[#CASES + 1] = { "off paints nothing", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		Reopen(e, m)
		Reopen(e, m)
		local buttons = Buttons(m)
		local painted = LabelWrites(buttons)
		PassPointer(e, { buttons[1] })
		assert(painted() > 0, off .. ": while the skin is on, a pointer pass paints the label")
		W.Enter(buttons[2])
		W.Tick(e, 0.01)
		local writes, hovers = LabelWrites(buttons), CountHovers(k)
		Switch(e, k, off, false)
		W.Leave(buttons[2])
		W.Settle(e)
		for _, button in ipairs(buttons) do
			PassPointer(e, { button })
			assert(Colour(e, Label(button)) == Colour(e, e.GameFontHighlightLarge), off .. " off: " .. Label(button):GetText() .. " shows Blizzard's colour after the pointer leaves, got " .. Colour(e, Label(button)))
		end
		buttons[6]:SetEnabled(false)
		buttons[6]:SetEnabled(true)
		k.Options.Write("Skins", "text.size", 1.2)
		e.RunTimers()
		W.Settle(e)
		Reopen(e, m)
		PassPointer(e, Buttons(m))
		assert(hovers() == 0, off .. " off: the pointer starts no hover, got " .. hovers())
		assert(writes() == 0, off .. " off: the skin writes nothing to a label, got " .. writes())
		NoErrors(e, k)
	end
end }

-- Switching the skin off and on leaves one hover on each button: the switch puts the fonts back but adds no pointer
-- handler, because Blizzard clears them only when the menu builds its list again. With motion off one pointer entry
-- starts one hover and writes the label's colour as often as before, after three switches and after another open.
CASES[#CASES + 1] = { "switching on adds no second hover", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		k.Options.Write("Appearance", "motion", "off")
		local button = Buttons(m)[1]
		local hovers = CountHovers(k)
		local function OneEntry()
			local started, colours = hovers(), #W.Calls(Label(button), "SetTextColor")
			W.Enter(button)
			W.Settle(e)
			local result = (hovers() - started) .. " hover, " .. (#W.Calls(Label(button), "SetTextColor") - colours) .. " colour writes"
			W.Leave(button)
			W.Settle(e)
			return result
		end
		local once = OneEntry()
		assert(once:match("^1 hover,"), off .. ": one pointer entry starts one hover, got " .. once)
		for cycle = 1, 3 do
			Switch(e, k, off, false)
			Switch(e, k, off, true)
			local entry = OneEntry()
			assert(entry == once, off .. " switched off and on " .. cycle .. " times: one pointer entry gives " .. once .. ", got " .. entry)
		end
		Reopen(e, m)
		local afterOpen = OneEntry()
		assert(afterOpen == once, off .. ": after another open one pointer entry gives " .. once .. ", got " .. afterOpen)
		NoErrors(e, k)
	end
end }

-- Another addon may replace one of a button's state fonts while the skin is on. Switched off, each slot gets its own font
-- back, the replaced one the addon's and the other two Blizzard's, and the label shows Blizzard's font. Meanwhile the
-- skin takes the replaced slot back, so the label keeps one size under the pointer while it is on.
CASES[#CASES + 1] = { "one replaced state font", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local button = Buttons(m)[1]
		local small = Fonts.Make(e, "GameFontNormalSmall")
		button:SetHighlightFontObject(small)
		for round = 1, 2 do
			local when = off .. " off, round " .. round
			Switch(e, k, off, false)
			assert(button:GetNormalFontObject() == e.GameFontHighlightLarge and button:GetDisabledFontObject() == e.GameFontDisableLarge, when .. ": the slots nobody replaced get Blizzard's fonts back")
			assert(button:GetHighlightFontObject() == small, when .. ": the replaced slot gets the other addon's font back")
			assert(Font(Label(button)) == Font(e.GameFontHighlightLarge), when .. ": the label shows Blizzard's font, got " .. Font(Label(button)))
			W.Enter(button)
			assert(Font(Label(button)) == Font(small), when .. ": under the pointer the label shows the addon's highlight font, got " .. Font(Label(button)))
			W.Leave(button)
			W.Settle(e)
			Switch(e, k, off, true)
			PointerPasses(e, k, { button }, off .. " back on after its highlight font was replaced, round " .. round)
		end
		local yellow = Fonts.Make(e, "GameFontNormal")
		button:SetNormalFontObject(yellow)
		PointerPasses(e, k, { button }, off .. " on, right after another addon replaced its normal font")
		Switch(e, k, off, false)
		assert(button:GetNormalFontObject() == yellow and button:GetHighlightFontObject() == small, off .. " off: both replaced slots get the addon's fonts back")
		Switch(e, k, off, true)
		local before = #W.Calls(button, "SetNormalFontObject")
		button:SetNormalFontObject(yellow)
		local writes = #W.Calls(button, "SetNormalFontObject") - before - 1
		assert(writes == 0, off .. " on: the addon setting the font the skin already keeps for that slot gets no answer from the skin, got " .. writes .. " writes")
		Reopen(e, m)
		assert(button:GetNormalFontObject() ~= yellow, off .. " on: the next open puts the skin's font back in that slot")
		PointerPasses(e, k, { button }, off .. " on, reopened after another addon set a slot's kept font again")
		NoErrors(e, k)
	end
end }

-- An addon that hooks InitButtons after the skin did adds its button after the skin's pass. The skin dresses it when the
-- menu shows, so its label keeps one size under the pointer on every open, and switched off it gets Blizzard's fonts back
-- with the rest.
CASES[#CASES + 1] = { "a button added by a later hook", function()
	local e, k, _, m = Open()
	e.hooksecurefunc(m, "InitButtons", function(gameMenu)
		gameMenu:AddButton(LATE)
	end)
	for open = 1, 2 do
		Reopen(e, m)
		local late = Buttons(m)[10]
		assert(late and Label(late):GetText() == LATE, "the later addon's button joins the list")
		assert(k.Skin.IsSkinned(late, "Button"), "open " .. open .. ": the skin dresses a button added by a later hook")
		PointerPasses(e, k, Buttons(m), "with a button added by a later hook, open " .. open)
	end
	for _, off in ipairs(SWITCHES) do
		Switch(e, k, off, false)
		BlizzardPasses(e, Buttons(m), off .. " off with a button added by a later hook")
		Switch(e, k, off, true)
		PointerPasses(e, k, Buttons(m), off .. " back on with a button added by a later hook")
	end
	NoErrors(e, k)
end }

-- Switched back on without the menu opening again, every label rests in the skin's colour, a label the pointer passed
-- included: the switch repaints it. Switched off while the pointer is over an addon's button whose own highlight font
-- differs, the label shows that highlight font, as Blizzard's would, and the normal font once the pointer leaves.
CASES[#CASES + 1] = { "switching on repaints, switching off keeps the hover font", function()
	for _, off in ipairs(SWITCHES) do
		local small
		local e, k, _, m = Open(nil, function(hookEnv, gameMenu)
			small = small or Fonts.Make(hookEnv, "GameFontNormalSmall")
			gameMenu:AddButton(ADDED):SetHighlightFontObject(small)
		end)
		Reopen(e, m)
		local buttons = Buttons(m)
		assert(#buttons == 9 and Label(buttons[9]):GetText() == ADDED, "the addon's button joins the list when the menu opens again")
		PointerPasses(e, k, buttons, off .. ", before the switch")
		Switch(e, k, off, false)
		Switch(e, k, off, true)
		for _, button in ipairs(buttons) do
			local text = Label(button)
			assert(Look(e, text) == Want(e, k, text, "text"), off .. " back on: " .. text:GetText() .. " rests in the skin's colour, got " .. Look(e, text))
		end
		local added = buttons[9]
		W.Enter(added)
		W.Settle(e)
		Switch(e, k, off, false)
		assert(Font(Label(added)) == Font(small), off .. " off under the pointer: the addon's button shows its highlight font, got " .. Font(Label(added)))
		W.Leave(added)
		assert(Font(Label(added)) == Font(e.GameFontHighlightLarge), off .. " off: the normal font once the pointer leaves, got " .. Font(Label(added)))
		NoErrors(e, k)
	end
end }

-- A button's enabled flag is secret while its ButtonState aspect is (IsEnabled: SecretReturnsForAspect ButtonState,
-- SimpleButtonAPIDocumentation.lua:256-268 at Forever 9dc84f0). Switched off, a disabled Log Out still gets Blizzard's
-- disabled font back, taken from the state font its label shows rather than from a compare on the flag.
CASES[#CASES + 1] = { "a secret enabled flag", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local disabled = Buttons(m)[6]
		disabled:SetEnabled(false)
		rawset(disabled, "IsEnabled", function()
			return e.Secret(false)
		end)
		assert(e.issecretvalue(disabled:IsEnabled()), "positive control: the flag reads secret")
		Switch(e, k, off, false)
		local text = Label(disabled)
		assert(Font(text) == Font(e.GameFontDisableLarge) and Colour(e, text) == Colour(e, e.GameFontDisableLarge), off .. " off: a disabled button with a secret enabled flag shows Blizzard's disabled font, got " .. Font(text) .. " colour " .. Colour(e, text))
		rawset(disabled, "IsEnabled", nil)
		NoErrors(e, k)
	end
end }

-- Taint guard, offline. In combat every hook the skin changed runs: the menu building its list with a later addon's
-- button, the pointer, a replaced state font, the skin and the module switching off and on, and a text size change. They
-- call no protected function on the taint scanner's list (each name answers with a recorder here, since the stub defines
-- none), no game menu function beyond the ones the menu runs itself, and nothing the stub blocks in lockdown; the static
-- scan finds no unguarded protected call or hot hook in the changed files. Taint in the client stays an in-game check.
CASES[#CASES + 1] = { "no protected call in combat", function()
	local Scan = dofile("Tools/regression/taint_scan.lua")
	local e, k, _, m = Open()
	e.hooksecurefunc(m, "InitButtons", function(gameMenu)
		gameMenu:AddButton(LATE)
	end)
	local blocked = {}
	for name in pairs(Scan.PROTECTED) do
		local space, key = name:match("^([%w_]+)%.([%w_]+)$")
		local owner = e
		if space then
			owner = rawget(e, space) or {}
			rawset(e, space, owner)
		end
		rawset(owner, key or name, function()
			blocked[#blocked + 1] = name
		end)
	end
	local menuCalls = { InitButtons = 0, AddButton = 0 }
	for method in pairs(menuCalls) do
		local real = m[method]
		m[method] = function(...)
			menuCalls[method] = menuCalls[method] + 1
			return real(...)
		end
	end
	e.SetCombat(true)
	Reopen(e, m)
	local buttons = Buttons(m)
	PassPointer(e, buttons)
	buttons[1]:SetHighlightFontObject(Fonts.Make(e, "GameFontNormalSmall"))
	for _, off in ipairs(SWITCHES) do
		Switch(e, k, off, false)
		PassPointer(e, buttons)
		Switch(e, k, off, true)
	end
	k.Options.Write("Skins", "text.size", 1.2)
	e.RunTimers()
	W.Settle(e)
	PassPointer(e, buttons)
	e.SetCombat(false)
	e.RunTimers()
	assert(#blocked == 0, "the skin's hooks call no protected function in combat, got " .. table.concat(blocked, ", "))
	assert(menuCalls.InitButtons == 1 and menuCalls.AddButton == 10 and #buttons == 10, "the skin's hooks call no game menu function: one open runs InitButtons once and AddButton for the menu's eight buttons and the two addons' ones, got " .. menuCalls.InitButtons .. " and " .. menuCalls.AddButton .. " for " .. #buttons .. " buttons")
	NoErrors(e, k)
	local names = Scan.BlizzardNames(dofile("Tools/data/forever_globals.lua").read)
	for _, path in ipairs({ "KstyleUI_Skins/Style.lua", "KstyleUI_Skins/PartB/GameMenu.lua", "KstyleUI_Skins/PartB/Kit.lua", "KstyleUI_Skins/WindowMetrics.lua" }) do
		local handle = assert(io.open(path, "rb"))
		local source = handle:read("*a")
		handle:close()
		for _, finding in ipairs(Scan(source, names)) do
			assert(finding.kind ~= "protected-unguarded" and finding.kind ~= "hot-hook", path .. ":" .. finding.line .. ": " .. finding.kind .. " " .. finding.call)
		end
	end
end }

local failed = {}
for _, case in ipairs(CASES) do
	local ok, err = pcall(case[2])
	if not ok then
		failed[#failed + 1] = case[1] .. ": " .. tostring(err)
		print("FAIL " .. failed[#failed])
	end
end
assert(#failed == 0, #failed .. " of " .. #CASES .. " cases failed")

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

print("game menu labels keep their face and size and show the skin's rest, hover and disabled colours through hover, leave, reopen, added buttons, disable, motion off, text size and secret colours; switching the skin off gives Blizzard's fonts back slot by slot and paints nothing, switching it on puts the skin's back on every button once, and the state fonts carry the label's font family")
