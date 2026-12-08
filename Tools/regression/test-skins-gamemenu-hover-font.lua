-- test-skins-gamemenu-hover-font.lua: a game menu button's label keeps the skin's face, size and shadow while the pointer is over it, after the pointer leaves, after the menu builds its list again, on a button another addon adds, while the button is disabled, with motion off, after the text size changes and when another addon makes the label's colour secret or the client answers none, each state shows the skin's colour for it (rest, hover, disabled), and the hover still lights the button (DC-20261207-11: a tester saw Exit Game and Return to Game grow under the pointer and stay large, because the template's GameFontHighlightLarge replaced the skin's font on each state change). Turning the skin or the Skins module off gives every button Blizzard's fonts back and stops the skin's work on them; turning it back on puts the skin's fonts back on every button, one first seen while it was off included; a label's font family carries into them; and the stub runs strict, so no method it has not modelled answers silently. Review 3 and the adversary review add cases: switched off, nothing paints a label; switching on adds no second hover and repaints at rest; one replaced state font does not stop the others coming back; a button a later addon hook adds is dressed; switching off under the pointer keeps the hover font; a secret enabled flag is never compared; and in combat the changed hooks make no protected call. Codex round 4 and the adversary review of its fix add cases: a slot set back to Blizzard's font or to a copied skin font is taken back at once; the first open's hover and one still running stop at switch-off; a button added while the menu builds again in place, inside another AddButton, past the menu's own AddButton, or with an addon's own pointer handlers is dressed, in the window's size, with one hover per entry; a replaced label, a font borrowed before the first dress, a resized label and a protected row in combat restore right; a row Core already skinned paints nothing while off; another addon keeping its own font ends within five setter calls; and every secret enabled flag is checked before use. Codex round 5 and the interrogate that followed add cases: switched off, a reopen or a hook a protected row waited on in combat hooks nothing; a script set again as combat ends adds no second hover; a slot another addon keeps, answers once or answers each time with a new font shows the font it settled on at switch-off, and the skin takes it back once that addon stops; a setter hook that throws is reported once and frees the slot; a skin font of another state borrowed before the first dress restores Blizzard's; the skin owns a row's hover with one hook per pointer script; an appended row leaves the lit row lit; a row added in combat takes the window's text size when combat ends; a label replaced under the pointer gets Blizzard's font and colour back; a disabled row shows its colour and starts no hover, and one whose state the skin never learned gets none; and the stand-in names a button through its SetText. Codex round 6 and the interrogate of the live-state design add cases: switched off, KstyleUI writes nothing to a row, chrome, fonts and hooks included, through a reopen, a press, a state change, the pointer, or a text size, theme font, accent or interface size change, or steel buttons switching off, and a row Core gave a font keeps Blizzard's through a theme change; a skin font copied into a slot once or twice as the skin restores it leaves the label in Blizzard's font at once and the slot by the next show; a label replaced before any layout or under a still pointer is the one the skin dresses and switch-off restores, as are another addon's caption and a label retired during the first paint; a row an earlier SetEnabled hook disables again shows the disabled colour; a row whose flag reads secret is of unknown state, so it gets no hover and no hover colour, drops to rest when lit, and its first dress paints no state it has not learned; leaving a row that never lit, or one disabled under the pointer, starts no hover; a pointer script set again inside another addon's SetScript hook keeps one hover per entry; a row pressed at switch-off rests; and a row Core lit while off is taken at rest.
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

-- Open(setup, addButtons, early) builds the game menu with another addon's InitButtons hook (addButtons(env, menu),
-- AddOne when nil), lets early(env, menu) hook the menu as an addon that loads before KstyleUI does, turns Skins on and
-- shows the menu, which builds its list as each show does. The stub runs strict: a method it has not modelled raises
-- instead of doing nothing.
local function Open(setup, addButtons, early)
	local env, K, ns = S.New({ strict = true, setup = setup, before = function(e)
		local B = S.Blizzard(e)
		Windows.Build("gamemenu", e, B)
		local add = addButtons or AddOne
		e.hooksecurefunc(e.GameMenuFrame, "InitButtons", function(menu)
			add(e, menu)
		end)
		if early then
			early(e, e.GameMenuFrame)
		end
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

-- CountTweens(K, gameMenu) -> a function that counts the hover animations started on the menu's buttons since: the
-- tweens Motion starts on their skin parts, as Widgets.TweenHover does (Core/Widgets/Base.lua). A pointer handler that
-- reaches Widgets.Hover and starts nothing is not counted.
local function CountTweens(k, gameMenu)
	local started, tween = 0, k.Motion.Tween
	k.Motion.Tween = function(object, ...)
		local frame = type(object) == "table" and rawget(object, "frame")
		if type(frame) == "table" and frame:GetParent() == gameMenu then
			started = started + 1
		end
		return tween(object, ...)
	end
	return function()
		return started
	end
end

-- Lit(K, button) -> how far the button's hover light is on, 0 for a button with no skin.
local function Lit(k, button)
	local parts = k.Skin.Parts(button)
	return parts and parts.hoverT or 0
end

-- SecretFlag(env, button) makes the button's enabled flag a new secret false on each read and returns a function that
-- answers, by file, the reads of it and the reads issecretvalue checked before anything else used the value.
local function SecretFlag(e, button)
	local reads, checks, origins = {}, {}, setmetatable({}, { __mode = "k" })
	local isSecret = e.issecretvalue
	e.issecretvalue = function(value)
		local file = origins[value]
		if file then
			checks[file] = (checks[file] or 0) + 1
			origins[value] = nil
		end
		return isSecret(value)
	end
	rawset(button, "IsEnabled", function()
		local file = debug.getinfo(2, "S").short_src:gsub("^%./", "")
		reads[file] = (reads[file] or 0) + 1
		local value = e.Secret(false)
		origins[value] = file
		return value
	end)
	return function()
		return reads, checks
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

-- EdgeWrites(K, buttons) -> a function that counts the edge colours painted on the buttons' skin frames since.
local function EdgeWrites(k, buttons)
	local count = 0
	for _, button in ipairs(buttons) do
		local chrome = k.Skin.Parts(button).backdrop.chrome
		local paint = chrome.SetEdgeRGBA
		chrome.SetEdgeRGBA = function(...)
			count = count + 1
			return paint(...)
		end
	end
	return function()
		return count
	end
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
		local edges = EdgeWrites(k, { buttons[6] })
		buttons[6]:SetEnabled(false)
		buttons[6]:SetEnabled(true)
		assert(edges() > 0, off .. ": positive control: while the skin is on, disabling and enabling a row repaints it")
		local writes, hovers = LabelWrites(buttons), CountTweens(k, m)
		Switch(e, k, off, false)
		W.Leave(buttons[2])
		W.Settle(e)
		for _, button in ipairs(buttons) do
			PassPointer(e, { button })
			assert(Colour(e, Label(button)) == Colour(e, e.GameFontHighlightLarge), off .. " off: " .. Label(button):GetText() .. " shows Blizzard's colour after the pointer leaves, got " .. Colour(e, Label(button)))
		end
		edges = EdgeWrites(k, { buttons[6] })
		buttons[6]:SetEnabled(false)
		buttons[6]:SetEnabled(true)
		assert(edges() == 0, off .. " off: disabling and enabling a row repaints nothing on it, got " .. edges())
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
		local hovers = CountTweens(k, m)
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
-- skin takes the replaced slot back at once, each time the addon sets it again, so the label keeps one size under the
-- pointer while it is on.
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
		assert(writes == 1 and button:GetNormalFontObject() ~= yellow, off .. " on: the addon setting again the font the skin keeps for that slot gets one answer, the skin's font back in the slot, got " .. writes .. " writes")
		PointerPasses(e, k, { button }, off .. " on, right after another addon set a slot's kept font again")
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

-- Taint guard, offline. In combat every hook the skin changed runs: the menu building its list on show and again in
-- place with a later addon's button, a button added through the menu's AddButton, a saved copy and MainMenuFrameMixin's
-- own, an addon setting its own pointer handlers, the pointer, a replaced state font, the skin and the module switching
-- off and on, and a text size change. They call no protected function on the taint scanner's list (each name answers
-- with a recorder here, since the stub defines none), no game menu function beyond the ones the menu and the addons run
-- themselves, and nothing the stub blocks in lockdown; the static scan finds no unguarded protected call or hot hook in
-- the changed skin files (test-taint-scan.lua holds Core's files to their allow-list). Window metrics size no button in
-- combat, the ones dressed then included. Taint in the client stays an in-game check.
CASES[#CASES + 1] = { "no protected call in combat", function()
	local Scan = dofile("Tools/regression/taint_scan.lua")
	local saved
	local e, k, _, m = Open(nil, nil, function(_, gameMenu)
		saved = gameMenu.AddButton
	end)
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
	local function Sized()
		local count = 0
		for _, button in ipairs(Buttons(m)) do
			count = count + #W.Calls(button, "SetHeight")
		end
		return count
	end
	local sizedBefore = Sized()
	e.SetCombat(true)
	Reopen(e, m)
	e.FireEvent("STORE_STATUS_CHANGED")
	m:AddButton("Direct")
	saved(m, "Saved AddButton")
	e.MainMenuFrameMixin.AddButton(m, "Base AddButton")
	W.Settle(e)
	local buttons = Buttons(m)
	assert(Sized() == sizedBefore, "in combat window metrics size no menu button, got " .. (Sized() - sizedBefore) .. " SetHeight calls")
	buttons[#buttons]:SetScript("OnEnter", function() end)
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
	assert(menuCalls.InitButtons == 2 and menuCalls.AddButton == 21 and #buttons == 13, "the skin's hooks call no game menu function: an open and a build in place run InitButtons once each and AddButton for the menu's eight buttons and the two addons' ones, and the addon's direct call one more, got " .. menuCalls.InitButtons .. " and " .. menuCalls.AddButton .. " for " .. #buttons .. " buttons")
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

-- Codex round 4 and the adversary review of the design that answered it (DC-20261207-11) found the cases below.
local SHARED, OUTER, INNER = "Shared Row", "Outer", "Inner"

-- An addon setting a button's state font back to the one Blizzard gave it gets the skin's font back in that slot at
-- once, so the label keeps one size under the pointer before the menu opens again (round 4, Major 1).
CASES[#CASES + 1] = { "a slot set back to Blizzard's font", function()
	local e, k, _, m = Open()
	local options = Buttons(m)[1]
	options:SetHighlightFontObject(e.GameFontHighlightLarge)
	assert(options:GetHighlightFontObject() ~= e.GameFontHighlightLarge, "the skin takes the highlight slot back at once")
	PointerPasses(e, k, { options }, "right after another addon set Blizzard's highlight font again")
	NoErrors(e, k)
end }

-- A skin state font copied into another slot, from the same button or another, is still the skin's: while the skin is
-- on the slot takes its own state font back, and switched off it gets Blizzard's font back, so the label hovers in
-- Blizzard's font (round 4, Major 2).
CASES[#CASES + 1] = { "a skin font copied to another slot", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local options, support = Buttons(m)[1], Buttons(m)[2]
		options:SetHighlightFontObject(options:GetNormalFontObject())
		support:SetHighlightFontObject(options:GetDisabledFontObject())
		PointerPasses(e, k, { options, support }, off .. " on, after a skin font was copied into the highlight slot")
		Switch(e, k, off, false)
		BlizzardPasses(e, { options, support }, off .. " off after a skin font was copied into the highlight slot")
		NoErrors(e, k)
	end
end }

-- Switched off after the first open, while each button still has the pointer handlers Core gave it when the skin first
-- dressed it, the pointer starts no hover and lights nothing (round 4, Major 3).
CASES[#CASES + 1] = { "the first open's hover when switched off", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local tweens = CountTweens(k, m)
		Switch(e, k, off, false)
		for _, button in ipairs(Buttons(m)) do
			W.Enter(button)
			W.Settle(e)
			assert(Lit(k, button) == 0, off .. " off after the first open: " .. Label(button):GetText() .. " lights nothing under the pointer")
			W.Leave(button)
			W.Settle(e)
		end
		assert(tweens() == 0, off .. " off after the first open: the pointer starts no hover, got " .. tweens())
		NoErrors(e, k)
	end
end }

-- The store or a trial changing builds the shown menu again in place, with no show (GameMenuFrame.lua:96-101). A button
-- a later addon adds then, in a pool slot never used before, is dressed at once, before the next frame lays the menu
-- out, in the window's text size (round 4, Major 4; adversary review r4: a fresh row took the base size).
CASES[#CASES + 1] = { "a button added while the menu builds again in place", function()
	local e, k, _, m = Open()
	local extra = 0
	e.hooksecurefunc(m, "InitButtons", function(gameMenu)
		for i = 1, extra do
			gameMenu:AddButton(LATE .. " " .. i)
		end
	end)
	extra = 3
	e.FireEvent("STORE_STATUS_CHANGED")
	local buttons = Buttons(m)
	local fresh, neighbour = buttons[#buttons], buttons[1]
	assert(#buttons == 12 and Label(fresh):GetText() == LATE .. " 3", "the later addon's buttons join the list, got " .. #buttons)
	assert(k.Skin.IsSkinned(fresh, "Button"), "a button in a new pool slot is dressed at once")
	assert(Font(Label(fresh)) == Font(Label(neighbour)), "its label takes the window's text size at once: " .. Font(Label(fresh)) .. ", beside " .. Font(Label(neighbour)))
	W.Settle(e)
	PointerPasses(e, k, buttons, "after the menu built again in place with new buttons")
	NoErrors(e, k)
end }

-- Another addon may give a dressed button a new label (SetFontString). The skin moves its hold to the label the button
-- shows: building the menu again in place keeps one hold on the button and ends, and switched off, before or after
-- that, the label the button shows takes Blizzard's font (adversary review r4: a second hold on the same button fought
-- the first until the stack overflowed).
CASES[#CASES + 1] = { "a label another addon replaces", function()
	for _, off in ipairs(SWITCHES) do
		for _, rebuild in ipairs({ true, false }) do
			local e, k, _, m = Open()
			local button = Buttons(m)[1]
			local replacement = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
			replacement:SetText("Replacement")
			button:SetFontString(replacement)
			local when = off .. (rebuild and ", the menu built again" or ", before the menu builds again")
			if rebuild then
				local ok, err = pcall(e.FireEvent, "TRIAL_STATUS_UPDATE")
				assert(ok, when .. ": building the menu again in place after a label was replaced ends: " .. tostring(err))
				W.Settle(e)
				PointerPasses(e, k, { button }, when .. ", on with a replaced label")
			end
			W.Enter(button)
			W.Settle(e)
			Switch(e, k, off, false)
			assert(Font(replacement) == Font(e.GameFontHighlightLarge), when .. ", off under the pointer: the label the button shows takes Blizzard's font, got " .. Font(replacement))
			W.Leave(button)
			W.Settle(e)
			BlizzardPasses(e, { button }, when .. ", off with a replaced label")
			NoErrors(e, k)
		end
	end
end }

-- OnePerEntry(env, buttons, tweens) passes the pointer over each button and away, and checks each entry starts one
-- hover (tweens from CountTweens).
local function OnePerEntry(e, buttons, tweens)
	for _, button in ipairs(buttons) do
		local before = tweens()
		W.Enter(button)
		local started = tweens() - before
		W.Settle(e)
		assert(started == 1, Label(button):GetText() .. ": one pointer entry starts one hover, got " .. started)
		W.Leave(button)
		W.Settle(e)
	end
end

-- Another addon's AddButton hook may add a button inside an AddButton call. Both buttons are dressed at once, and each
-- lights once per pointer entry (adversary review r4: the outer button left bare and the inner one hooked twice).
CASES[#CASES + 1] = { "a button added inside another's AddButton", function()
	local e, k, _, m = Open(nil, nil, function(he, gameMenu)
		he.hooksecurefunc(gameMenu, "AddButton", function(self, text)
			if text == OUTER then
				self:AddButton(INNER)
			end
		end)
	end)
	local tweens = CountTweens(k, m)
	local outer = m:AddButton(OUTER)
	local list = Buttons(m)
	local inner = list[#list]
	assert(Label(inner):GetText() == INNER, "positive control: the inner button is the last one added")
	for _, button in ipairs({ outer, inner }) do
		assert(k.Skin.IsSkinned(button, "Button") and (Label(button):GetFont()) == SKIN_FACE, Label(button):GetText() .. ": a button AddButton adds is dressed at once")
	end
	W.Settle(e)
	OnePerEntry(e, { outer, inner }, tweens)
	PointerPasses(e, k, { outer, inner }, "added inside another's AddButton")
	NoErrors(e, k)
end }

-- An addon may call AddButton through a copy it saved before the skin hooked the menu, or through MainMenuFrameMixin's
-- own. The button is dressed by the layout that follows, on the next frame (adversary review r4: both passed by the
-- skin's hook).
CASES[#CASES + 1] = { "a button added past the menu's own AddButton", function()
	local saved
	local e, k, _, m = Open(nil, nil, function(_, gameMenu)
		saved = gameMenu.AddButton
	end)
	local tweens = CountTweens(k, m)
	local cached = saved(m, "Saved AddButton")
	local direct = e.MainMenuFrameMixin.AddButton(m, "Base AddButton")
	W.Settle(e)
	for _, button in ipairs({ cached, direct }) do
		assert(k.Skin.IsSkinned(button, "Button"), Label(button):GetText() .. ": the layout that follows dresses the button")
	end
	OnePerEntry(e, { cached, direct }, tweens)
	PointerPasses(e, k, { cached, direct }, "added past the menu's own AddButton")
	NoErrors(e, k)
end }

-- An addon may set its own OnEnter and OnLeave on the button AddButton returned, as Blizzard does for a disabled one.
-- The button still lights once per pointer entry, and the addon's handlers still run (adversary review r4: the addon's
-- scripts dropped the skin's hover hooks).
CASES[#CASES + 1] = { "a button whose addon sets its own pointer handlers", function()
	local e, k, _, m = Open()
	local tweens = CountTweens(k, m)
	local tooltip = m:AddButton("Own Tooltip")
	local shown = false
	tooltip:SetScript("OnEnter", function()
		shown = true
	end)
	tooltip:SetScript("OnLeave", function()
		shown = false
	end)
	W.Settle(e)
	W.Enter(tooltip)
	assert(shown, "the addon's own OnEnter still runs")
	W.Leave(tooltip)
	assert(not shown, "the addon's own OnLeave still runs")
	OnePerEntry(e, { tooltip }, tweens)
	PointerPasses(e, k, { tooltip }, "with the addon's own pointer handlers")
	NoErrors(e, k)
end }

-- An addon that loads first may copy a dressed button's skin font into a new button's slot before the skin dresses it.
-- The skin never keeps that font as the slot's own: switched off, the slot gets Blizzard's font back (adversary review r4).
CASES[#CASES + 1] = { "a skin font borrowed before the first dress", function()
	for _, off in ipairs(SWITCHES) do
		local borrow
		local e, k, _, m = Open(nil, nil, function(he, gameMenu)
			he.hooksecurefunc(gameMenu, "AddButton", function(self, text)
				if borrow and text == LATE then
					local list = Buttons(self)
					borrow.original = list[#list]:GetHighlightFontObject()
					list[#list]:SetHighlightFontObject(borrow.font)
				end
			end)
		end)
		borrow = { font = Buttons(m)[1]:GetDisabledFontObject() }
		assert(borrow.font ~= e.GameFontDisableLarge, "positive control: the borrowed font is the skin's")
		e.hooksecurefunc(m, "InitButtons", function(gameMenu)
			gameMenu:AddButton(LATE)
		end)
		Reopen(e, m)
		local late = Buttons(m)[10]
		assert(Label(late):GetText() == LATE and borrow.original == e.GameFontHighlightLarge, "positive control: the later button is new, and its highlight slot held Blizzard's font before the copy")
		PointerPasses(e, k, { late }, off .. " on, a button that borrowed a skin font before its first dress")
		Switch(e, k, off, false)
		BlizzardPasses(e, { late }, off .. " off, a button that borrowed a skin font before its first dress")
		NoErrors(e, k)
	end
end }

-- With font families a text size change gives a label a resized family, not one of its button's state fonts. Switched
-- off then, the label still shows the font for the state it is in: the highlight font under the pointer, and the
-- disabled font on a disabled button whose enabled flag is secret (adversary review r4).
CASES[#CASES + 1] = { "the state a resized label shows", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open(function(se)
			se.ModelFontFamilies()
		end)
		local hovered, disabled = Buttons(m)[1], Buttons(m)[6]
		local small = Fonts.Make(e, "GameFontNormalSmall")
		hovered:SetHighlightFontObject(small)
		disabled:SetDisabledFontObject(small)
		disabled:SetEnabled(false)
		rawset(disabled, "IsEnabled", function()
			return e.Secret(false)
		end)
		W.Enter(hovered)
		W.Settle(e)
		k.Options.Write("Skins", "text.size", 1.25)
		e.RunTimers()
		W.Settle(e)
		assert(Label(hovered):GetFontObject() ~= hovered:GetHighlightFontObject(), "positive control: the resized label shows a family, not the highlight state font")
		Switch(e, k, off, false)
		assert(Font(Label(hovered)) == Font(small), off .. " off under the pointer after a text size change: the label shows the highlight font, got " .. Font(Label(hovered)))
		assert(Font(Label(disabled)) == Font(small), off .. " off after a text size change: a disabled button with a secret enabled flag shows its disabled font, got " .. Font(Label(disabled)))
		W.Leave(hovered)
		W.Settle(e)
		rawset(disabled, "IsEnabled", nil)
		NoErrors(e, k)
	end
end }

-- ProtectedRow(env, K, menu) -> an addon's protected row (a SecureActionButtonTemplate button) that the menu took into its
-- pool while the game menu skin was off, so the skin has not dressed it. The skin's setting is left off.
local function ProtectedRow(e, k, m)
	Switch(e, k, "gameMenu.enabled", false)
	local create, secure = e.CreateFrame, nil
	e.CreateFrame = function(kind, name, parent, template, ...)
		if kind == "Button" and not name and parent == m and not secure then
			secure = create(kind, name, parent, "SecureActionButtonTemplate", ...)
			return secure
		end
		return create(kind, name, parent, template, ...)
	end
	e.hooksecurefunc(m, "InitButtons", function(gameMenu)
		gameMenu:AddButton(LATE)
	end)
	Reopen(e, m)
	e.CreateFrame = create
	local row = Buttons(m)[10]
	assert(row == secure and row:IsProtected() and not k.Skin.IsSkinned(row, "Button"), "positive control: the new row is a protected one the skin has not dressed")
	return row
end

-- An addon's protected row in the pool (a SecureActionButtonTemplate button) cannot be dressed in combat. Switched on in
-- combat, the skin dresses it once combat ends, its fonts and hover included, or leaves it alone if it was switched off
-- again by then (adversary review r4). Its pointer scripts set again in combat get the skin's hover back once combat
-- ends, once each (HookScript RequiresAssignableScript, SimpleScriptRegionAPIDocumentation.lua:365 at Forever 9dc84f0).
CASES[#CASES + 1] = { "a protected row dressed after combat", function()
	for _, stayOn in ipairs({ true, false }) do
		local e, k, _, m = Open()
		local row = ProtectedRow(e, k, m)
		e.SetCombat(true)
		Switch(e, k, "gameMenu.enabled", true)
		assert(not k.Skin.IsSkinned(row, "Button"), "in combat the protected row waits")
		if not stayOn then
			Switch(e, k, "gameMenu.enabled", false)
		end
		local text = Label(row)
		local painted = #W.Calls(text, "SetTextColor")
		e.SetCombat(false)
		e.RunTimers()
		W.Settle(e)
		if stayOn then
			assert(k.Skin.IsSkinned(row, "Button"), "after combat the protected row is dressed")
			PointerPasses(e, k, { row }, "a protected row dressed after combat")
			local tweens = CountTweens(k, m)
			e.SetCombat(true)
			local hooked = #W.Calls(row, "HookScript")
			for _ = 1, 2 do
				row:SetScript("OnEnter", nil)
				row:SetScript("OnLeave", nil)
			end
			assert(#W.Calls(row, "HookScript") == hooked, "in combat a protected row's scripts set again take no hook, got " .. (#W.Calls(row, "HookScript") - hooked))
			e.SetCombat(false)
			e.RunTimers()
			OnePerEntry(e, { row }, tweens)
			PointerPasses(e, k, { row }, "a protected row whose scripts were set again in combat")
		else
			assert(not k.Skin.IsSkinned(row, "Button") and #W.Calls(text, "SetTextColor") == painted, "switched off before combat ended, the protected row is left alone")
			BlizzardPasses(e, { row }, "a protected row left alone")
		end
		NoErrors(e, k)
	end
end }

-- An addon that loads first may give its own row Core's button skin before the game menu skin sees it. The skin still
-- dresses it as its neighbours, label included, Core's pointer handlers on it yield to the skin's, so one pointer entry
-- starts one hover, and switched off a press or an enable paints nothing on its label (adversary review r4; Codex
-- round 5, Major 5).
CASES[#CASES + 1] = { "a row another addon skinned with Core", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open(nil, function(_, gameMenu)
			gameMenu:AddButton(ADDED)
			gameMenu:AddButton(SHARED)
		end, function(he, gameMenu)
			he.hooksecurefunc(gameMenu, "AddButton", function(self, text)
				if text == SHARED then
					local list = Buttons(self)
					he.KstyleUI.Skin.Button(list[#list])
				end
			end)
		end)
		local row = Buttons(m)[10]
		assert(Label(row):GetText() == SHARED, "positive control: the shared row is in the list")
		PointerPasses(e, k, { row }, off .. " on, a row another addon skinned with Core")
		OnePerEntry(e, { row }, CountTweens(k, m))
		assert(Font(Label(row)) == Font(Label(Buttons(m)[1])), off .. " on: the shared row rests in its neighbours' size, got " .. Font(Label(row)))
		Switch(e, k, off, false)
		local text = Label(row)
		local painted = #W.Calls(text, "SetTextColor")
		W.Down(row)
		W.Up(row)
		row:SetEnabled(false)
		row:SetEnabled(true)
		assert(#W.Calls(text, "SetTextColor") == painted, off .. " off: a press or an enable paints nothing on the shared row's label, got " .. (#W.Calls(text, "SetTextColor") - painted))
		NoErrors(e, k)
	end
end }

-- A hover still running when the skin turns off stops there: the button settles at rest and stays dark through the
-- frames that follow and the pointer leaving, after the first open or later ones (adversary review r4).
CASES[#CASES + 1] = { "a hover running at switch-off", function()
	for _, off in ipairs(SWITCHES) do
		for _, reopens in ipairs({ 0, 2 }) do
			local e, k, _, m = Open()
			for _ = 1, reopens do
				Reopen(e, m)
			end
			local button = Buttons(m)[1]
			W.Enter(button)
			W.Tick(e, 0.01)
			local mid = Lit(k, button)
			assert(mid > 0 and mid < 1, "positive control: the hover is running, at " .. mid)
			Switch(e, k, off, false)
			local when = off .. " off mid-hover after " .. reopens .. " reopens"
			assert(Lit(k, button) == 0, when .. ": the button settles at rest, got " .. Lit(k, button))
			W.Leave(button)
			W.Settle(e)
			assert(Lit(k, button) == 0, when .. ": it stays dark once the pointer leaves, got " .. Lit(k, button))
			NoErrors(e, k)
		end
	end
end }

-- Another addon that keeps its own font in a slot, with the same kind of setter hook the skin uses, ends the contest in a
-- few setter calls, with or without a guard of its own, and opening the menu again starts no new one (adversary review
-- r4: the two hooks answered each other until the stack overflowed). Five calls: the addon's, the skin's, the addon's
-- answer, the skin's one retry that a one-off write gets, and the addon's answer to it, after which the skin yields.
CASES[#CASES + 1] = { "another addon that keeps its own font", function()
	for _, guarded in ipairs({ true, false }) do
		local e, k, _, m = Open()
		local options = Buttons(m)[1]
		local mine = e.CreateFont()
		mine:CopyFontObject(e.GameFontHighlightLarge)
		local calls = 0
		e.hooksecurefunc(options, "SetHighlightFontObject", function(self, font)
			calls = calls + 1
			if font ~= mine and (not guarded or calls < 500) then
				self:SetHighlightFontObject(mine)
			end
		end)
		local name = guarded and "a guarded addon" or "an unguarded addon"
		local ok, err = pcall(options.SetHighlightFontObject, options, mine)
		assert(ok, name .. ": the contest ends without an error: " .. tostring(err))
		assert(calls <= 5, name .. ": the contest ends within five setter calls, got " .. calls)
		calls = 0
		Reopen(e, m)
		assert(calls == 0, name .. ": opening the menu again starts no new contest, got " .. calls .. " setter calls")
		NoErrors(e, k)
	end
end }

-- A button's enabled flag is secret while its ButtonState aspect is (IsEnabled: SecretReturnsForAspect ButtonState,
-- SimpleButtonAPIDocumentation.lua:256-268 at Forever 9dc84f0), and no compare may use a secret. Every read of it is
-- checked with issecretvalue first: switching off with a label in a font no state holds, where only the flag could tell
-- the state, and the repaint of switching back on, through Core's material (round 4, Minor 1; adversary review r4). The
-- kit's painter reads no flag here: a menu row paints from the state its enable calls gave (interrogate r5, V5).
CASES[#CASES + 1] = { "a secret enabled flag is checked before use", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local button = Buttons(m)[6]
		button:SetEnabled(false)
		Label(button):SetFontObject(Fonts.Make(e, "GameFontNormalSmall"))
		local Reads = SecretFlag(e, button)
		Switch(e, k, off, false)
		Switch(e, k, off, true)
		local reads, checks = Reads()
		for _, file in ipairs({ "KstyleUI_Skins/Style.lua", "Core/Skin.lua" }) do
			assert(reads[file], off .. ": positive control: " .. file .. " reads the flag on this path")
		end
		for file, n in pairs(reads) do
			assert((checks[file] or 0) == n, off .. ": " .. file .. " read a secret enabled flag " .. n .. " times and checked it first " .. (checks[file] or 0) .. " times")
		end
		rawset(button, "IsEnabled", nil)
		NoErrors(e, k)
	end
end }

-- Codex round 5 and the interrogate of the design that followed it (DC-20261207-11) found the cases below.

-- Hooks(buttons) -> a function that counts the HookScript calls on the buttons since.
local function Hooks(buttons)
	local function Total()
		local count = 0
		for _, button in ipairs(buttons) do
			count = count + #W.Calls(button, "HookScript")
		end
		return count
	end
	local start = Total()
	return function()
		return Total() - start
	end
end

-- Switched off, opening the menu again hooks nothing on its buttons, though AddButton sets their pointer scripts again.
-- Switched back on, each button gets its hover back, one per pointer entry (Codex round 5, Major 1).
CASES[#CASES + 1] = { "reopened while off, nothing is hooked", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		Switch(e, k, off, false)
		local hooked = Hooks(Buttons(m))
		Reopen(e, m)
		assert(hooked() == 0, off .. " off: opening the menu again hooks nothing on its buttons, got " .. hooked() .. " HookScript calls")
		Switch(e, k, off, true)
		OnePerEntry(e, Buttons(m), CountTweens(k, m))
		NoErrors(e, k)
	end
end }

-- A protected row's pointer script set again in combat waits for combat to end for its hook. Switched off before
-- combat ends, the row gets no hook then; switched back on, it gets its hover back, one per pointer entry (Codex round 5,
-- Major 1). Only the skin's own setting can turn it off in combat: the Skins module's switch waits for combat to end
-- (Core/Modules.lua, apply).
CASES[#CASES + 1] = { "a hook a protected row waited on, switched off", function()
	for _, off in ipairs({ "gameMenu.enabled" }) do
		local e, k, _, m = Open()
		local row = ProtectedRow(e, k, m)
		Switch(e, k, "gameMenu.enabled", true)
		assert(k.Skin.IsSkinned(row, "Button"), "positive control: out of combat the protected row is dressed at once")
		e.SetCombat(true)
		row:SetScript("OnEnter", nil)
		Switch(e, k, off, false)
		local waited = Hooks({ row })
		e.SetCombat(false)
		e.RunTimers()
		W.Settle(e)
		assert(waited() == 0, off .. " off before combat ended: the protected row gets no hook when it ends, got " .. waited())
		Switch(e, k, off, true)
		OnePerEntry(e, { row }, CountTweens(k, m))
		NoErrors(e, k)
	end
end }

-- A protected row's OnLeave set again in combat drops the skin's handler that would dim it, and the hook waits for
-- combat to end. The row goes dark when that handler goes, so the pointer leaving in combat cannot leave it lit (Codex
-- round 5, Minor 1: the skin dims a row only on a real loss of hover).
CASES[#CASES + 1] = { "a lit protected row whose OnLeave is set in combat", function()
	local e, k, _, m = Open()
	local row = ProtectedRow(e, k, m)
	Switch(e, k, "gameMenu.enabled", true)
	W.Enter(row)
	W.Settle(e)
	assert(Lit(k, row) == 1, "positive control: the row lights under the pointer")
	e.SetCombat(true)
	row:SetScript("OnLeave", nil)
	W.Leave(row)
	W.Settle(e)
	assert(Lit(k, row) == 0, "the pointer leaving in combat leaves the row dark, got " .. Lit(k, row))
	e.SetCombat(false)
	e.RunTimers()
	OnePerEntry(e, { row }, CountTweens(k, m))
	NoErrors(e, k)
end }

-- A protected row's pointer script set again in combat waits for combat to end. When another addon sets that script
-- once more as combat ends, before the skin's wait runs, the row gets the hover back at once, and the wait adds no
-- second one: one pointer entry starts one hover (Codex round 5, Major 2).
CASES[#CASES + 1] = { "a script set again as combat ends", function()
	local atRegen, pendingAtRegen
	local e, k, _, m = Open(function(se)
		local early = se.CreateFrame("Frame")
		early:RegisterEvent("PLAYER_REGEN_ENABLED")
		early:SetScript("OnEvent", function()
			if atRegen then
				atRegen()
			end
		end)
	end)
	local row = ProtectedRow(e, k, m)
	Switch(e, k, "gameMenu.enabled", true)
	local tweens = CountTweens(k, m)
	e.SetCombat(true)
	row:SetScript("OnEnter", nil)
	atRegen = function()
		pendingAtRegen = k.Combat.Pending()
		row:SetScript("OnEnter", function() end)
	end
	e.SetCombat(false)
	e.RunTimers()
	assert(pendingAtRegen and pendingAtRegen > 0, "positive control: the other addon sets the script before the skin's wait runs")
	OnePerEntry(e, { row }, tweens)
	NoErrors(e, k)
end }

-- KeepSmall(env, button) -> another addon's 10-point font, which it keeps in the button's highlight slot with a setter
-- hook, and a function that stops it keeping the font. The addon then sets Blizzard's highlight font and keeps its own.
local function KeepSmall(e, button)
	local small, keeping = Fonts.Make(e, "GameFontNormalSmall"), true
	e.hooksecurefunc(button, "SetHighlightFontObject", function(self, font)
		if keeping and font ~= small then
			self:SetHighlightFontObject(small)
		end
	end)
	button:SetHighlightFontObject(e.GameFontHighlightLarge)
	assert(button:GetHighlightFontObject() == small, "positive control: the other addon keeps its font in the highlight slot")
	return small, function()
		keeping = false
	end
end

-- Another addon that keeps its own font in a slot wins it. Switched off under the pointer, the label shows the font
-- that slot holds, not one the skin kept from before (Codex round 5, Major 3).
CASES[#CASES + 1] = { "a slot another addon keeps, switched off under the pointer", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local options = Buttons(m)[1]
		KeepSmall(e, options)
		W.Enter(options)
		W.Settle(e)
		Switch(e, k, off, false)
		local held = options:GetHighlightFontObject()
		assert(Font(Label(options)) == Font(held), off .. " off under the pointer: the label shows the font its highlight slot holds, " .. Font(held) .. ", got " .. Font(Label(options)))
		W.Leave(options)
		W.Settle(e)
		NoErrors(e, k)
	end
end }

-- Once the other addon stops keeping its font, the skin takes the slot back the next time anyone sets it, as it is or
-- after switching off and on again, so the label keeps one size under the pointer (Codex round 5, Major 3).
CASES[#CASES + 1] = { "a slot another addon stopped keeping", function()
	for _, off in ipairs({ "none", "gameMenu.enabled", "Skins" }) do
		local e, k, _, m = Open()
		local options = Buttons(m)[1]
		local small, Stop = KeepSmall(e, options)
		Stop()
		if off ~= "none" then
			Switch(e, k, off, false)
			Switch(e, k, off, true)
		end
		options:SetHighlightFontObject(small)
		local when = off == "none" and "on" or off .. " off and on again"
		PointerPasses(e, k, { options }, when .. ", after the other addon stopped keeping its font and set it once more")
		NoErrors(e, k)
	end
end }

-- Another addon may answer the skin's write to a slot once with a font of its own, and not again. Its font becomes the
-- slot's original and the skin writes its own once more: on, the label keeps one size under the pointer; switched off
-- under the pointer, the slot and the label show that addon's font (Codex round 5, Major 3).
CASES[#CASES + 1] = { "a one-off answer to the skin's write", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local options = Buttons(m)[1]
		local small, answered = Fonts.Make(e, "GameFontNormalSmall"), false
		e.hooksecurefunc(options, "SetHighlightFontObject", function(self, font)
			if not answered and font ~= small and font ~= e.GameFontHighlightLarge then
				answered = true
				self:SetHighlightFontObject(small)
			end
		end)
		options:SetHighlightFontObject(e.GameFontHighlightLarge)
		assert(answered, "positive control: the other addon answered the skin's write once")
		PointerPasses(e, k, { options }, off .. " on, after another addon answered the skin's write once")
		W.Enter(options)
		W.Settle(e)
		Switch(e, k, off, false)
		assert(options:GetHighlightFontObject() == small, off .. " off: the slot gets the other addon's answer back, got " .. Font(options:GetHighlightFontObject()))
		assert(Font(Label(options)) == Font(small), off .. " off under the pointer: the label shows that font, got " .. Font(Label(options)))
		W.Leave(options)
		W.Settle(e)
		NoErrors(e, k)
	end
end }

-- Another addon may answer every write to a slot with a font it makes anew, so the slot settles on a font other than
-- the one the skin took as its original. Switched off under the pointer, the label shows the very font the slot settled
-- on (crew decision, option C point 1).
CASES[#CASES + 1] = { "a slot another addon answers with a new font each time, switched off under the pointer", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local options = Buttons(m)[1]
		local made = {}
		e.hooksecurefunc(options, "SetHighlightFontObject", function(self, font)
			if not made[font] then
				local fresh = e.CreateFont("OtherAddonFont" .. off .. (#made + 1))
				fresh:SetFontObject(Fonts.Make(e, "GameFontNormalSmall"))
				made[#made + 1], made[fresh] = fresh, true
				self:SetHighlightFontObject(fresh)
			end
		end)
		options:SetHighlightFontObject(e.GameFontHighlightLarge)
		W.Enter(options)
		W.Settle(e)
		Switch(e, k, off, false)
		local held = options:GetHighlightFontObject()
		assert(made[held] and held ~= made[1], off .. ": positive control: the slot holds a font the other addon made after its first")
		assert(Label(options):GetFontObject() == held, off .. " off under the pointer: the label shows the font its highlight slot settled on")
		W.Leave(options)
		W.Settle(e)
		NoErrors(e, k)
	end
end }

-- Another addon's setter hook that throws once, on the skin's own write to the slot, is reported once and leaves the
-- slot free: switched off, the slot gets back the font that addon set, and the label Blizzard's font (Codex round 5,
-- Major 3).
CASES[#CASES + 1] = { "a setter hook that throws", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local options = Buttons(m)[1]
		local small = Fonts.Make(e, "GameFontNormalSmall")
		local throws = 1
		e.hooksecurefunc(options, "SetHighlightFontObject", function(_, font)
			if font ~= small and throws > 0 then
				throws = throws - 1
				error("another addon's setter hook failed")
			end
		end)
		local ok = pcall(options.SetHighlightFontObject, options, small)
		local reported = (ok and 0 or 1) + #e._errors
		assert(throws == 0, "positive control: the other addon's hook threw on the skin's write")
		assert(reported == 1, off .. ": the hook's error is reported once, got " .. reported)
		e._errors = {}
		local caught = k.ErrorCount()
		Switch(e, k, off, false)
		assert(options:GetHighlightFontObject() == small, off .. " off: the slot gets back the font the other addon set, got " .. Font(options:GetHighlightFontObject()))
		assert(Font(Label(options)) == Font(e.GameFontHighlightLarge), off .. " off: the label shows Blizzard's font, got " .. Font(Label(options)))
		assert(#e._errors == 0 and k.ErrorCount() == caught, tostring(e._errors[1]))
	end
end }

-- An addon that loads first may copy one dressed button's skin font into a new button's slot of another state, before
-- the skin dresses it, while the dressed button's own slot for that state holds an addon's font. Switched off, the new
-- button's slot gets the font a stock row has there, not the dressed button's addon font (Codex round 5, Major 4).
CASES[#CASES + 1] = { "a skin font of another state borrowed before the first dress", function()
	for _, off in ipairs(SWITCHES) do
		local borrow
		local e, k, _, m = Open(nil, nil, function(he, gameMenu)
			he.hooksecurefunc(gameMenu, "AddButton", function(self, text)
				if borrow and text == LATE then
					local list = Buttons(self)
					borrow.original = list[#list]:GetHighlightFontObject()
					list[#list]:SetHighlightFontObject(borrow.font)
				end
			end)
		end)
		local donor = Buttons(m)[1]
		donor:SetHighlightFontObject(Fonts.Make(e, "GameFontNormalSmall"))
		borrow = { font = donor:GetNormalFontObject() }
		assert(borrow.font ~= e.GameFontHighlightLarge, "positive control: the borrowed font is the skin's")
		e.hooksecurefunc(m, "InitButtons", function(gameMenu)
			gameMenu:AddButton(LATE)
		end)
		Reopen(e, m)
		local late = Buttons(m)[10]
		assert(Label(late):GetText() == LATE and borrow.original == e.GameFontHighlightLarge, "positive control: the later button is new, and its highlight slot held Blizzard's font before the copy")
		Switch(e, k, off, false)
		BlizzardPasses(e, { late }, off .. " off, a button that borrowed another state's skin font before its first dress")
		NoErrors(e, k)
	end
end }

-- The skin owns a menu row's hover. Core's button skin hooks none of the row's pointer scripts, so on the first open, as
-- on later ones, one handler answers each (Codex round 5, Major 5).
CASES[#CASES + 1] = { "the skin owns a row's hover", function()
	local e, k, _, m = Open()
	for _, button in ipairs(Buttons(m)) do
		local hooked = {}
		for _, args in ipairs(W.Calls(button, "HookScript")) do
			hooked[args[1]] = (hooked[args[1]] or 0) + 1
		end
		assert(hooked.OnEnter == 1 and hooked.OnLeave == 1, Label(button):GetText() .. ": on the first open one hook answers each pointer script, got " .. tostring(hooked.OnEnter) .. " on OnEnter and " .. tostring(hooked.OnLeave) .. " on OnLeave")
	end
	OnePerEntry(e, Buttons(m), CountTweens(k, m))
	NoErrors(e, k)
end }

-- A row appended to the shown menu, with the pointer still over another row, leaves that row lit: the layout that
-- follows settles only a row the menu took back (Codex round 5, Minor 1).
CASES[#CASES + 1] = { "a row appended while another is lit", function()
	local e, k, _, m = Open()
	local options = Buttons(m)[1]
	W.Enter(options)
	W.Settle(e)
	assert(Lit(k, options) == 1, "positive control: Options lights under the pointer")
	m:AddButton("Appended")
	W.Settle(e)
	assert(Lit(k, options) == 1, "a row appended to the menu leaves the lit row lit, got " .. Lit(k, options))
	W.Leave(options)
	W.Settle(e)
	NoErrors(e, k)
end }

-- A row added to the shown menu in combat waits for the window's text size until combat ends, then takes it without the
-- menu opening again (Codex round 5, Minor 2; interrogate r5, V8).
CASES[#CASES + 1] = { "a row added in combat", function()
	local e, k, _, m = Open()
	e.SetCombat(true)
	local row = m:AddButton(LATE)
	W.Settle(e)
	assert(not row:IsProtected() and k.Skin.IsSkinned(row, "Button"), "positive control: the row is a stock one, dressed in combat")
	e.SetCombat(false)
	e.RunTimers()
	W.Settle(e)
	local neighbour = Label(Buttons(m)[1])
	assert(Font(Label(row)) == Font(neighbour), "after combat a row added in combat takes the window's text size without another open: " .. Font(Label(row)) .. ", beside " .. Font(neighbour))
	NoErrors(e, k)
end }

-- A label another addon replaces while the pointer is over its button still holds the skin's state font. Switched off,
-- it gets Blizzard's font and colour back, as the label that replaced it does (Codex round 5, Minor 3).
CASES[#CASES + 1] = { "a label replaced under the pointer", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local button = Buttons(m)[1]
		local old = Label(button)
		W.Enter(button)
		W.Settle(e)
		assert((old:GetFont()) == SKIN_FACE, "positive control: under the pointer the label holds the skin's state font")
		local replacement = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
		replacement:SetText("Replacement")
		button:SetFontString(replacement)
		W.Leave(button)
		W.Settle(e)
		Switch(e, k, off, false)
		local blizzard = Font(e.GameFontHighlightLarge) .. " colour " .. Colour(e, e.GameFontHighlightLarge)
		assert(Font(old) .. " colour " .. Colour(e, old) == blizzard, off .. " off: the replaced label shows " .. blizzard .. ", got " .. Font(old) .. " colour " .. Colour(e, old))
		NoErrors(e, k)
	end
end }

-- A disabled row shows the skin's disabled colour, at rest and under the pointer, and starts no hover there: the menu
-- runs its rows' pointer scripts while disabled (MainMenuFrameTemplates.lua:43 at Forever 9dc84f0). The skin learns
-- the row is disabled from the call that disables it, so this holds when the row's enabled flag reads secret and when
-- another addon replaced its OnDisable script (interrogate r5, V5).
CASES[#CASES + 1] = { "a disabled row under the pointer", function()
	for _, how in ipairs({ "a secret enabled flag", "a replaced OnDisable" }) do
		local e, k, _, m = Open()
		local row = Buttons(m)[6]
		if how == "a replaced OnDisable" then
			row:SetScript("OnDisable", function() end)
		end
		row:SetEnabled(false)
		if how == "a secret enabled flag" then
			rawset(row, "IsEnabled", function()
				return e.Secret(false)
			end)
		end
		W.Settle(e)
		local tweens = CountTweens(k, m)
		local disabled = Numbers(e, k.Widgets.Rgba("textDisabled"))
		assert(Colour(e, Label(row)) == disabled, how .. ": at rest a disabled row's label shows " .. disabled .. ", got " .. Colour(e, Label(row)))
		W.Enter(row)
		W.Settle(e)
		assert(tweens() == 0, how .. ": a disabled row starts no hover under the pointer, got " .. tweens())
		assert(Colour(e, Label(row)) == disabled, how .. ": under the pointer a disabled row's label shows " .. disabled .. ", got " .. Colour(e, Label(row)))
		W.Leave(row)
		W.Settle(e)
		rawset(row, "IsEnabled", nil)
		NoErrors(e, k)
	end
end }

-- A row whose enabled flag already read secret when the skin first saw it, so the skin never learned its state, gets
-- no colour and no hover from the pointer (interrogate r5, V5).
CASES[#CASES + 1] = { "a row whose state the skin never learned", function()
	local e, k, _, m = Open(nil, function(_, gameMenu)
		gameMenu:AddButton(LATE, nil, true)
	end, function(he, gameMenu)
		he.hooksecurefunc(gameMenu, "AddButton", function(self, text)
			if text == LATE then
				local list = Buttons(self)
				rawset(list[#list], "IsEnabled", function()
					return he.Secret(false)
				end)
			end
		end)
	end)
	local row = Buttons(m)[9]
	assert(Label(row):GetText() == LATE and k.Skin.IsSkinned(row, "Button"), "positive control: the row whose flag read secret from the start is dressed")
	local tweens, painted = CountTweens(k, m), LabelWrites({ row })
	W.Enter(row)
	W.Settle(e)
	assert(tweens() == 0 and painted() == 0, "a row whose state the skin never learned gets no colour and no hover from the pointer, got " .. tweens() .. " hovers and " .. painted() .. " label writes")
	W.Leave(row)
	W.Settle(e)
	NoErrors(e, k)
end }

-- The stand-in names each button as the pinned AddButton does, through the button's own SetText
-- (MainMenuFrameTemplates.lua:32 at Forever 9dc84f0), and a button's text is its label's, so a hook on the button's
-- SetText sees every caption (interrogate r5, V9).
CASES[#CASES + 1] = { "the stand-in names a button through its SetText", function()
	local e, k, _, m = Open()
	for _, button in ipairs(Buttons(m)) do
		local name = tostring(Label(button):GetText())
		assert(#W.Calls(button, "SetText") > 0, name .. ": AddButton names the button through its SetText")
		assert(button:GetText() == Label(button):GetText(), name .. ": the button's text is its label's, got " .. tostring(button:GetText()))
	end
	NoErrors(e, k)
end }

-- Codex round 6 and the interrogate of the live-state design that followed it (DC-20261207-11) found the cases below.
-- Each reads the live state the client keeps: the label a button shows, its state fonts and its enabled flag.

-- Named(menu, name) -> the menu's row with that caption.
local function Named(m, name)
	for _, button in ipairs(Buttons(m)) do
		if button:GetText() == name then
			return button
		end
	end
	error("no row named " .. name)
end

-- EarlyRow(name, fn) -> an early hook for Open: when the menu adds the row named name, fn(env, row) runs before the
-- skin sees the row, as another addon that loads before KstyleUI does.
local function EarlyRow(name, fn)
	return function(he, gameMenu)
		he.hooksecurefunc(gameMenu, "AddButton", function(self, text)
			if text == name then
				fn(he, Named(self, name))
			end
		end)
	end
end

-- NewLabel(row, caption) -> a new label on the row in Blizzard's template font, as another addon makes one.
local function NewLabel(row, caption)
	local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	text:SetPoint("CENTER")
	text:SetText(caption)
	return text
end

-- Token(env, K, text) -> the skin colour the label shows, "text", "textHover" or "textDisabled", or its colour when it
-- shows none of them.
local function Token(e, k, text)
	local colour = Colour(e, text)
	for _, token in ipairs({ "text", "textHover", "textDisabled" }) do
		if colour == Numbers(e, k.Widgets.Rgba(token)) then
			return token
		end
	end
	return colour
end

-- SecretFlagFrom(env, row) makes the row's enabled flag read secret from now on, as the client answers while the row's
-- ButtonState aspect is secret (SimpleButtonAPIDocumentation.lua:256-268 at Forever 9dc84f0). The engine keeps its state.
local function SecretFlagFrom(e, row)
	local native = row.IsEnabled
	rawset(row, "IsEnabled", function(button)
		return e.Secret(native(button))
	end)
end

-- KstyleOnStack() -> whether KstyleUI code is on the stack: one of its files called the widget, directly or through a
-- hook or a function of the game's.
local function KstyleOnStack()
	for level = 3, 120 do
		local info = debug.getinfo(level, "S")
		if not info then
			return false
		end
		if info.source:find("^@Core/") or info.source:find("^@KstyleUI_") then
			return true
		end
	end
	return false
end

-- RowObjects(K, rows) -> the rows and every widget on them: their regions and children and theirs, their skin frames,
-- and the fonts in their state slots and on their labels.
local function RowObjects(k, rows)
	local seen, list = {}, {}
	local function Add(object)
		if type(object) ~= "table" or seen[object] or rawget(object, "_calls") == nil then
			return
		end
		seen[object] = true
		list[#list + 1] = object
		for _, method in ipairs({ "GetRegions", "GetChildren" }) do
			if object[method] then
				for _, inner in ipairs({ object[method](object) }) do
					Add(inner)
				end
			end
		end
	end
	for _, row in ipairs(rows) do
		Add(row)
		local parts = k.Skin.Parts(row)
		Add(parts and parts.backdrop)
		for _, font in ipairs({ row:GetNormalFontObject(), row:GetHighlightFontObject(), row:GetDisabledFontObject(), Label(row):GetFontObject() }) do
			Add(font)
		end
	end
	return list
end

local READS = { "^Get", "^Is", "^Has", "^Can" }

-- KstyleWrites(objects) -> a function that stops counting and answers how many calls other than reads KstyleUI made to
-- the objects meanwhile, and how many of each method. The objects' call logs keep every call, but W.Calls sees none until it stops.
local function KstyleWrites(objects)
	local count, names, logs = 0, {}, {}
	for _, object in ipairs(objects) do
		local log = rawget(object, "_calls")
		logs[object] = log
		rawset(object, "_calls", setmetatable({}, { __newindex = function(_, _, call)
			log[#log + 1] = call
			for _, read in ipairs(READS) do
				if call.method:find(read) then
					return
				end
			end
			if KstyleOnStack() then
				count = count + 1
				names[#names + 1] = call.method
			end
		end }))
	end
	return function()
		for object, log in pairs(logs) do
			rawset(object, "_calls", log)
		end
		local tally, listed = {}, {}
		for _, name in ipairs(names) do
			tally[name] = (tally[name] or 0) + 1
		end
		for name, n in pairs(tally) do
			listed[#listed + 1] = name .. " " .. n
		end
		table.sort(listed)
		return count, table.concat(listed, ", ")
	end
end

-- What a player, Blizzard or another addon does to the menu's rows: each step's work settles before the next.
local ROW_STEPS = {
	{ "opening the menu again", function(e, _, m)
		Reopen(e, m)
	end },
	{ "a press", function(_, _, _, rows)
		W.Down(rows[1])
		W.Up(rows[1])
	end },
	{ "disabling and enabling a row", function(_, _, _, rows)
		rows[6]:SetEnabled(false)
		rows[6]:SetEnabled(true)
	end },
	{ "the pointer", function(e, _, _, rows)
		PassPointer(e, rows)
	end },
	{ "a text size change", function(_, k)
		k.Options.Write("Skins", "text.size", 1.2)
	end },
	{ "a theme font size change", function(_, k)
		assert(k.Theme.SetFontScale(1.2))
	end },
	{ "an accent change", function(_, k)
		assert(k.Theme.SetCustomAccent(0.1, 0.6, 0.3) and k.Theme.SetAccentSource(k.Theme.AccentSource() == "custom" and "class" or "custom"))
	end },
	{ "an interface size change", function(_, k)
		assert(k.Scale.SetUserScale(k.Scale.UserScale() * 1.1))
	end },
	{ "steel buttons switched off", function(_, k)
		k.Options.Write("Skins", "steelButtons", false)
	end },
}

-- Switched off, KstyleUI writes nothing to a row, chrome, label, fonts and hooks included, whatever a player, Blizzard
-- or another addon does next. Each step makes KstyleUI write to the rows while the skin is on, and the count sees no
-- write the test makes itself (Codex round 6, Major 1; interrogate r7, finding 1).
CASES[#CASES + 1] = { "switched off, KstyleUI writes nothing to a row", function()
	do
		local e, k, _, m = Open()
		Reopen(e, m)
		local rows = Buttons(m)
		local writes = KstyleWrites(RowObjects(k, rows))
		Label(rows[1]):SetTextColor(1, 0, 0, 1)
		rows[1]:SetAlpha(1)
		local own = writes()
		assert(own == 0, "positive control: the count sees no write the test makes itself, got " .. own)
		for _, step in ipairs(ROW_STEPS) do
			writes = KstyleWrites(RowObjects(k, rows))
			step[2](e, k, m, rows)
			e.RunTimers()
			W.Settle(e)
			assert(writes() > 0, "positive control: with the skin on, " .. step[1] .. " has KstyleUI write to the rows")
		end
		NoErrors(e, k)
	end
	local wrote = {}
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		Reopen(e, m)
		Switch(e, k, off, false)
		local rows = Buttons(m)
		for _, step in ipairs(ROW_STEPS) do
			local writes = KstyleWrites(RowObjects(k, rows))
			step[2](e, k, m, rows)
			e.RunTimers()
			W.Settle(e)
			local count, names = writes()
			if count > 0 then
				wrote[#wrote + 1] = off .. " off, " .. step[1] .. ": " .. count .. " (" .. names .. ")"
			end
		end
		NoErrors(e, k)
	end
	assert(#wrote == 0, "switched off, KstyleUI writes nothing to a row, got " .. table.concat(wrote, "; "))
end }

-- Another addon that loads first may give a menu row Core's button skin with a font of its own before the game menu
-- skin sees it. Switched off, the row's label keeps Blizzard's font through a theme font change (interrogate r7,
-- finding 1).
CASES[#CASES + 1] = { "a row another addon gave Core's font, switched off through a theme change", function()
	for _, off in ipairs(SWITCHES) do
		for _, font in ipairs({ "body", false }) do
			local e, k, _, m = Open(nil, nil, EarlyRow("Options", function(he, row)
				he.KstyleUI.Skin.Button(row, { font = font or nil })
			end))
			local row = Named(m, "Options")
			Switch(e, k, off, false)
			local when = off .. " off, a row Core dressed " .. (font and "with a font" or "with no font")
			assert(Font(Label(row)) == Font(e.GameFontHighlightLarge), when .. ": the label shows Blizzard's font, got " .. Font(Label(row)))
			assert(k.Theme.SetFontScale(1.2))
			e.RunTimers()
			W.Settle(e)
			assert(Font(Label(row)) == Font(e.GameFontHighlightLarge), when .. ": a theme font change leaves the label in Blizzard's font, got " .. Font(Label(row)))
			NoErrors(e, k)
		end
	end
end }

-- SkinSlots(row, skin) -> the row's state slots that hold one of the skin's fonts in skin.
local function SkinSlots(row, skin)
	local held = {}
	for _, slot in ipairs({ "Normal", "Highlight", "Disabled" }) do
		local font = row["Get" .. slot .. "FontObject"](row)
		for _, own in ipairs(skin) do
			if font == own then
				held[#held + 1] = slot
			end
		end
	end
	return table.concat(held, ",")
end

-- CopiedBack(times, check) has another addon answer the skin's restore of Options' highlight slot to Blizzard's font,
-- the first times times, by copying the row's skin normal font into it, from a hook installed before the skin's and
-- after it, for each switch. The pointer rests on the row at switch-off; check(env, row, skin, when) then checks it,
-- with skin the row's skin fonts. By the next time the menu shows no slot holds a skin font, and the next hover shows
-- Blizzard's font.
local function CopiedBack(times, check)
	for _, off in ipairs(SWITCHES) do
		for _, early in ipairs({ true, false }) do
			local answers, skin = 0, nil
			local function Answer(he, row)
				he.hooksecurefunc(row, "SetHighlightFontObject", function(button, font)
					if skin and answers < times and font == he.GameFontHighlightLarge then
						answers = answers + 1
						button:SetHighlightFontObject(skin[1])
					end
				end)
			end
			local e, k, _, m = Open(nil, nil, early and EarlyRow("Options", Answer) or nil)
			local row = Named(m, "Options")
			if not early then
				Answer(e, row)
			end
			skin = { row:GetNormalFontObject(), row:GetHighlightFontObject(), row:GetDisabledFontObject() }
			W.Enter(row)
			W.Settle(e)
			Switch(e, k, off, false)
			local when = off .. " off, a hook installed " .. (early and "before" or "after") .. " the skin's"
			assert(answers >= 1, "positive control: " .. when .. ": the other addon answered the restore")
			check(e, row, skin, when)
			W.Leave(row)
			W.Settle(e)
			Reopen(e, m)
			row = Named(m, "Options")
			assert(SkinSlots(row, skin) == "", when .. ": by the next show no slot keeps a skin font, got " .. SkinSlots(row, skin))
			W.Enter(row)
			W.Settle(e)
			assert(Font(Label(row)) == Font(e.GameFontHighlightLarge), when .. ": the next hover shows Blizzard's font, got " .. Font(Label(row)))
			W.Leave(row)
			W.Settle(e)
			NoErrors(e, k)
		end
	end
end

-- Another addon may answer the skin's restore of a slot at switch-off once, copying the row's skin font into it.
-- Switched off under the pointer, no slot keeps a skin font and the label shows Blizzard's font at once (Codex round 6,
-- Major 2).
CASES[#CASES + 1] = { "a skin font copied once into a slot as the skin restores it", function()
	CopiedBack(1, function(e, row, skin, when)
		assert(Font(Label(row)) == Font(e.GameFontHighlightLarge), when .. ": under the pointer the label shows Blizzard's font at once, got " .. Font(Label(row)))
		assert(SkinSlots(row, skin) == "", when .. ": no slot keeps a skin font, got " .. SkinSlots(row, skin))
	end)
end }

-- Another addon may answer it twice. Switched off under the pointer, the label shows Blizzard's font at once, and the
-- skin restores the slot at the next show (interrogate r7, finding 6).
CASES[#CASES + 1] = { "a skin font copied twice into a slot as the skin restores it", function()
	CopiedBack(2, function(e, row, _, when)
		assert(Font(Label(row)) == Font(e.GameFontHighlightLarge), when .. ": under the pointer the label shows Blizzard's font at once, got " .. Font(Label(row)))
	end)
end }

-- Another addon may give a row a new label while the menu is shown, with no layout after it. The bound label takes the
-- skin's face and the window's size at once, the pointer paints it and not the label it retired, and no layout runs to
-- rescue it (Codex round 6, Major 3).
CASES[#CASES + 1] = { "a label replaced, the pointer passing before any layout", function()
	local e, k, _, m = Open()
	local row = Named(m, "Options")
	local layouts = 0
	e.hooksecurefunc(m, "Layout", function()
		layouts = layouts + 1
	end)
	local old, neighbour = Label(row), Label(Named(m, "Support"))
	local replacement = NewLabel(row, "Replacement")
	row:SetFontString(replacement)
	local retired = #W.Calls(old, "SetTextColor")
	assert(Font(replacement) == Font(neighbour), "the bound label takes the skin's face in the window's size at once: " .. Font(replacement) .. ", beside " .. Font(neighbour))
	PointerPasses(e, k, { row }, "with a label bound before any layout")
	assert(#W.Calls(old, "SetTextColor") == retired, "the pointer paints nothing on the retired label, got " .. (#W.Calls(old, "SetTextColor") - retired) .. " colour writes")
	assert(layouts == 0, "positive control: no layout ran, got " .. layouts)
	NoErrors(e, k)
end }

-- Vetoed(secret) has another addon that loads first hook Options' SetEnabled and disable the row again when asked to
-- enable it, with the row's enabled flag reading secret when secret is true. The engine keeps the row disabled, so it
-- shows the skin's disabled colour at rest and under the pointer and starts no hover.
local function Vetoed(secret)
	local veto = false
	local e, k, _, m = Open(nil, nil, EarlyRow("Options", function(he, row)
		he.hooksecurefunc(row, "SetEnabled", function(button, enabled)
			if veto and enabled then
				veto = false
				button:Disable()
			end
		end)
	end))
	local row = Named(m, "Options")
	row:Disable()
	if secret then
		SecretFlagFrom(e, row)
	end
	veto = true
	row:SetEnabled(true)
	local how = secret and "a secret enabled flag" or "a readable enabled flag"
	assert(not veto and rawget(row, "_enabled") == false, "positive control: " .. how .. ": the other addon disabled the row again and the engine kept it disabled")
	local tweens = CountTweens(k, m)
	assert(Token(e, k, Label(row)) == "textDisabled", how .. ": at rest the row shows the disabled colour, got " .. Token(e, k, Label(row)))
	W.Enter(row)
	W.Settle(e)
	assert(Token(e, k, Label(row)) == "textDisabled", how .. ": under the pointer the row shows the disabled colour, got " .. Token(e, k, Label(row)))
	assert(tweens() == 0 and Lit(k, row) == 0, how .. ": the row starts no hover, got " .. tweens() .. " hovers and light " .. Lit(k, row))
	W.Leave(row)
	W.Settle(e)
	rawset(row, "IsEnabled", nil)
	NoErrors(e, k)
end

-- With its flag readable (Codex round 6, Major 4).
CASES[#CASES + 1] = { "an earlier SetEnabled hook that disables the row again", function()
	Vetoed(false)
end }

-- With its flag secret: the state is unknown, and no hook argument stands in for it (interrogate r7, finding 3).
CASES[#CASES + 1] = { "an earlier SetEnabled hook that disables a row whose flag reads secret", function()
	Vetoed(true)
end }

-- An enabled row whose flag reads secret, from before the skin first saw it, is of unknown state: the pointer gives it
-- no hover and no hover colour, though the engine shows its highlight font (interrogate r7, finding 4).
CASES[#CASES + 1] = { "an enabled row whose flag reads secret, under the pointer", function()
	local e, k, _, m = Open(nil, nil, EarlyRow("Options", SecretFlagFrom))
	local row = Named(m, "Options")
	assert(rawget(row, "_enabled") ~= false and e.issecretvalue(row:IsEnabled()), "positive control: the engine has the row enabled and its flag reads secret")
	local tweens = CountTweens(k, m)
	W.Enter(row)
	assert(Label(row):GetFontObject() == row:GetHighlightFontObject(), "positive control: under the pointer the engine shows the highlight font")
	assert(Token(e, k, Label(row)) == "text", "under the pointer the highlight font shows the rest colour, got " .. Token(e, k, Label(row)))
	W.Settle(e)
	assert(Token(e, k, Label(row)) == "text" and Lit(k, row) == 0 and tweens() == 0, "the pointer gives no hover colour and no hover, got " .. Token(e, k, Label(row)) .. ", light " .. Lit(k, row) .. " and " .. tweens() .. " hovers")
	W.Leave(row)
	W.Settle(e)
	NoErrors(e, k)
end }

-- A lit row whose enabled flag turns secret, as SetEnabled with a secret argument makes it (SecretArgumentsAddAspect
-- ButtonState, SimpleButtonAPIDocumentation.lua:336 at Forever 9dc84f0), is of unknown state: it drops to rest at once,
-- and a later pointer entry gives it no hover and no hover colour (interrogate r7, finding 4).
CASES[#CASES + 1] = { "a lit row whose flag turns secret", function()
	local e, k, _, m = Open()
	local row = Named(m, "Options")
	W.Enter(row)
	W.Settle(e)
	assert(Lit(k, row) == 1 and Token(e, k, Label(row)) == "textHover", "positive control: the row is lit")
	SecretFlagFrom(e, row)
	row:SetEnabled(e.Secret(true))
	W.Settle(e)
	assert(Lit(k, row) == 0 and Token(e, k, Label(row)) == "text", "a lit row whose state turns unknown drops to rest, got light " .. Lit(k, row) .. " and " .. Token(e, k, Label(row)))
	local tweens = CountTweens(k, m)
	W.Leave(row)
	W.Settle(e)
	W.Enter(row)
	W.Settle(e)
	assert(Lit(k, row) == 0 and Token(e, k, Label(row)) == "text" and tweens() == 0, "a later entry gives no hover and no hover colour, got light " .. Lit(k, row) .. ", " .. Token(e, k, Label(row)) .. " and " .. tweens() .. " hovers")
	W.Leave(row)
	W.Settle(e)
	NoErrors(e, k)
end }

-- UnknownRow(watch) -> env, K, menu and a row Late Addon's AddButton call disables, whose enabled flag reads secret
-- before the skin first sees it; watch(env, row), when given, runs then too.
local function UnknownRow(watch)
	local e, k, _, m = Open(nil, function(_, gameMenu)
		gameMenu:AddButton(LATE, nil, true)
	end, EarlyRow(LATE, function(he, row)
		if watch then
			watch(he, row)
		end
		rawset(row, "IsEnabled", function()
			return he.Secret(false)
		end)
	end))
	local row = Named(m, LATE)
	assert(rawget(row, "_enabled") == false and k.Skin.IsSkinned(row, "Button"), "positive control: the engine has the row disabled and the skin dressed it")
	return e, k, m, row
end

-- A disabled row whose flag reads secret when the skin first dresses it never shows an enabled colour: the dress
-- paints no state it has not learned, and the label shows the skin's face in the disabled colour (Codex round 6,
-- Minor 1).
CASES[#CASES + 1] = { "a disabled row whose flag reads secret when first dressed", function()
	local shown = {}
	local e, k, _, row = UnknownRow(function(he, late)
		he.hooksecurefunc(Label(late), "SetTextColor", function(_, ...)
			shown[#shown + 1] = Numbers(he, ...)
		end)
	end)
	local disabled = Numbers(e, k.Widgets.Rgba("textDisabled"))
	for i, colour in ipairs(shown) do
		assert(colour == disabled, "the dress paints colour " .. i .. " of " .. #shown .. " as " .. colour .. ", not the disabled " .. disabled)
	end
	assert((Label(row):GetFont()) == SKIN_FACE and Token(e, k, Label(row)) == "textDisabled", "the row shows the skin's face in the disabled colour, got " .. Font(Label(row)) .. " in " .. Token(e, k, Label(row)))
	NoErrors(e, k)
end }

-- The pointer leaving a row that never lit starts no hover (Codex round 6, Minor 2).
CASES[#CASES + 1] = { "the pointer leaving a row that never lit", function()
	local e, k, m, row = UnknownRow()
	local tweens = CountTweens(k, m)
	W.Enter(row)
	W.Settle(e)
	assert(Lit(k, row) == 0, "positive control: the row does not light")
	W.Leave(row)
	W.Settle(e)
	assert(tweens() == 0, "entering and leaving a row that never lit starts no hover, got " .. tweens())
	NoErrors(e, k)
end }

-- Another addon that loads first may answer a row's SetScript for OnEnter by setting its own handler once more, inside
-- that call. The row keeps one hover per pointer entry, and the addon's handler runs once per entry (interrogate r7,
-- finding 7).
CASES[#CASES + 1] = { "a pointer script set again inside another addon's SetScript hook", function()
	local armed, answers, entries = false, 0, 0
	local function Own()
		entries = entries + 1
	end
	local e, k, _, m = Open(nil, nil, EarlyRow("Options", function(he, row)
		he.hooksecurefunc(row, "SetScript", function(button, script)
			if armed and script == "OnEnter" then
				armed = false
				answers = answers + 1
				button:SetScript(script, Own)
			end
		end)
	end))
	local row = Named(m, "Options")
	armed = true
	row:SetScript("OnEnter", Own)
	assert(answers == 1, "positive control: the other addon set its OnEnter again inside the call")
	OnePerEntry(e, { row }, CountTweens(k, m))
	assert(entries == 1, "the other addon's OnEnter runs once per entry, got " .. entries)
	NoErrors(e, k)
end }

-- Another addon may give a row a new label while the pointer rests on it. On, the bound label keeps the row's hover:
-- the skin's face, the hover colour and the light. Switched off with the pointer still there, the bound label shows
-- the font the highlight slot holds, here another addon's (interrogate r7, finding 8).
CASES[#CASES + 1] = { "a label replaced under a still pointer", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local row = Named(m, "Options")
		local small = Fonts.Make(e, "GameFontNormalSmall")
		row:SetHighlightFontObject(small)
		W.Enter(row)
		W.Settle(e)
		local text = NewLabel(row, "Replacement")
		row:SetFontString(text)
		W.Settle(e)
		assert((text:GetFont()) == SKIN_FACE and Token(e, k, text) == "textHover" and Lit(k, row) == 1, off .. " on: the bound label keeps the row's hover, got " .. Font(text) .. " in " .. Token(e, k, text) .. " and light " .. Lit(k, row))
		Switch(e, k, off, false)
		assert(row:GetHighlightFontObject() == small, "positive control: " .. off .. " off: the highlight slot holds the other addon's font")
		assert(text:GetFontObject() == small, off .. " off under a still pointer: the bound label shows the highlight slot's font, got " .. Font(text))
		W.Leave(row)
		W.Settle(e)
		NoErrors(e, k)
	end
end }

-- A row pressed when the skin turns off rests at once, and its release leaves it at rest (interrogate r7, finding 10).
CASES[#CASES + 1] = { "a row pressed when switched off", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		local row = Named(m, "Options")
		local material = k.Skin.Parts(row).material
		local function Body()
			return Numbers(e, unpack(W.LastCall(material, "SetColorTexture"), 1, 4))
		end
		local rest = Body()
		W.Down(row)
		assert(Body() ~= rest, "positive control: a press shows on the body")
		Switch(e, k, off, false)
		assert(Body() == rest, off .. " off while pressed: the body rests at once, got " .. Body() .. ", not " .. rest)
		W.Up(row)
		W.Settle(e)
		assert(Body() == rest, off .. " off: the release leaves the body at rest, got " .. Body())
		NoErrors(e, k)
	end
end }

-- Disabling a row mid-hover, or once its hover settled, stops its light there: the hover motion stops, the light is
-- off at once, and the pointer leaving starts nothing (interrogate r7, finding 11).
CASES[#CASES + 1] = { "a row disabled under the pointer", function()
	for _, settled in ipairs({ false, true }) do
		local e, k, _, m = Open()
		local row = Named(m, "Options")
		local parts, hover, tween = k.Skin.Parts(row), nil, k.Motion.Tween
		k.Motion.Tween = function(object, ...)
			local handle = tween(object, ...)
			if object == parts then
				hover = handle
			end
			return handle
		end
		W.Enter(row)
		if settled then
			W.Settle(e)
		else
			W.Tick(e, 0.02)
		end
		local when = settled and "a row whose hover settled" or "a row mid-hover"
		assert(hover and Lit(k, row) > 0, "positive control: " .. when .. " is lit")
		local tweens = CountTweens(k, m)
		row:Disable()
		assert(not k.Motion.IsPlaying(hover) and Lit(k, row) == 0, when .. ": disabling it stops the hover and the light at once, got playing " .. tostring(k.Motion.IsPlaying(hover)) .. " and light " .. Lit(k, row))
		W.Settle(e)
		W.Leave(row)
		W.Settle(e)
		assert(Lit(k, row) == 0 and tweens() == 0, when .. ": the row stays dark and the pointer leaving starts nothing, got light " .. Lit(k, row) .. " and " .. tweens() .. " hovers")
		assert(Token(e, k, Label(row)) == "textDisabled", when .. ": the row shows the disabled colour, got " .. Token(e, k, Label(row)))
		NoErrors(e, k)
	end
end }

-- Another addon may give a menu row Core's button skin while the game menu skin is off, and the pointer light it.
-- Switched on, the skin takes the row at rest, though the pointer stays, and the next entry lights it once
-- (interrogate r7, finding 11).
CASES[#CASES + 1] = { "a row Core lit while off, taken when switched on", function()
	for _, off in ipairs(SWITCHES) do
		local e, k, _, m = Open()
		Switch(e, k, off, false)
		local row = m:AddButton("Skinned by another addon")
		k.Skin.Button(row)
		W.Enter(row)
		W.Tick(e, 0.02)
		assert(Lit(k, row) > 0, "positive control: Core's hover lights the row while the menu skin is off")
		Switch(e, k, off, true)
		assert(Lit(k, row) == 0, off .. " back on: the skin takes the row at rest, got light " .. Lit(k, row))
		W.Leave(row)
		W.Settle(e)
		OnePerEntry(e, { row }, CountTweens(k, m))
		NoErrors(e, k)
	end
end }

-- Another addon that loads first may put a caption of its own on a row, which the skin dresses with the window's
-- metrics. Switched off, it shows Blizzard's font again and keeps it through a theme font change (interrogate r7,
-- finding 5).
CASES[#CASES + 1] = { "a caption of another addon's on a row, switched off", function()
	for _, off in ipairs(SWITCHES) do
		local extra, native
		local e, k = Open(nil, nil, EarlyRow("Options", function(_, row)
			extra = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
			extra:SetPoint("RIGHT", row, "RIGHT", -2, 0)
			extra:SetText("F10")
			native = Font(extra)
		end))
		assert(Font(extra) ~= native, "positive control: the skin dressed the caption")
		Switch(e, k, off, false)
		assert(Font(extra) == native, off .. " off: the caption shows Blizzard's font again, got " .. Font(extra))
		assert(k.Theme.SetFontScale(1.2))
		e.RunTimers()
		W.Settle(e)
		assert(Font(extra) == native, off .. " off: a theme font change leaves the caption in Blizzard's font, got " .. Font(extra))
		NoErrors(e, k)
	end
end }

-- Another addon that loads first may give a row a new label while the skin paints the row for the first time.
-- Switched off, the label it retired shows Blizzard's font again, as the bound one does (interrogate r7, finding 5).
CASES[#CASES + 1] = { "a label retired during the row's first paint", function()
	for _, off in ipairs(SWITCHES) do
		local old, native, answered
		local e, k, _, m = Open(nil, nil, EarlyRow("Options", function(he, row)
			old, native = Label(row), Font(Label(row))
			local replacement = NewLabel(row, "Options")
			he.hooksecurefunc(old, "SetTextColor", function()
				if not answered then
					answered = true
					row:SetFontString(replacement)
				end
			end)
		end))
		local row = Named(m, "Options")
		assert(answered and Label(row) ~= old and Font(old) ~= native, "positive control: the skin dressed the label, and the other addon replaced it during the first paint")
		Switch(e, k, off, false)
		assert(Font(old) == native, off .. " off: the retired label shows Blizzard's font again, got " .. Font(old))
		assert(Font(Label(row)) == native, off .. " off: the bound label shows Blizzard's font, got " .. Font(Label(row)))
		NoErrors(e, k)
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
