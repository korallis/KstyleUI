-- test-chat-panel.lua: KstyleUI_Chat's glass panel holds Blizzard's main chat window, and the chat windows, tabs and edit boxes wear KstyleUI's look.
local C = dofile("Tools/regression/chat_env.lua")
local W = C.W

local HOOKED = { AddMessage = true, SetPoint = true, SetAlpha = true, SetVertexColor = true, SetColorTexture = true,
	SetText = true, SetFormattedText = true, SetFont = true, SetFontObject = true, SetWidth = true, SetSpacing = true }

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6
end

local function lastCall(object, method)
	for i = #object._calls, 1, -1 do
		local call = object._calls[i]
		if call.method == method then
			return call.args
		end
	end
end

local function element(K)
	for _, el in ipairs(K.Layout.Elements()) do
		if el.key == "chat.main" then
			return el
		end
	end
end

-- Off by default: no panel and nothing styled.
do
	local env, K = C.New()
	assert(element(K) == nil, "no Layout element before Enable")
	assert(env.ChatFrame1:GetNumPoints() == 0 and env._editModeAnchors == 0, "the chat window is untouched")
end

-- On: the panel is a resizable Layout element at the setup's position, and holds ChatFrame1.
do
	local env, K, ns = C.New()
	local snap = C.Snapshot(env)
	C.Enable(env, K)
	assert(K.Modules.IsRunning("Chat"), "running: " .. tostring(env._errors[1]))
	local el = element(K)
	assert(el, "chat.main is registered with Layout")
	assert(el.module == "Chat" and el.label == K.Setup.Layouts.Element("chat.main").label, "module and label from the element keys")
	assert(el.opts.resizable == true and el.opts.minWidth and el.opts.maxHeight, "resizable with limits")
	local settings = K.Layout.Get("chat.main")
	local default = K.Setup.Layouts.Default("chat.main")
	assert(settings.anchor == default.anchor and settings.x == default.x and settings.y == default.y, "the DPS layout's position")
	assert(near(settings.width, 442) and near(settings.height, 186), "the left rail's 442 by 186 card (KSTY-64; the picture's 393 widened with the rails), at the rail's foot")
	assert(near(settings.x, K.Tokens.Size("screenMargin")) and near(settings.y, K.Tokens.Size("screenMargin")), "anchored to the screenMargin token, not a literal")
	-- Owner pass 1: "the chat box is too thin". Blizzard's 430-unit window holds 24 em of its 18-unit text; the card's
	-- message column, between its glass inset and the dock's button column, holds at least 21 em of the 14-unit default.
	local g = ns.Panel.Geometry(env.ChatFrame1)
	local column = settings.width - g.left - g.right
	local em = ns.TextSize(K.Store.Module("Chat"))
	assert(column / em >= 21, "the message column holds 21 em of default text, got " .. column / em)
	local holder, glass = ns.Panel.Holder(), ns.Panel.Glass()
	assert(holder and holder:IsShown(), "the panel shows")
	assert(glass:GetParent() == holder and glass:GetFrameStrata() == "BACKGROUND", "the glass sits behind the chat")
	assert(glass.chrome.shapeName == "window", "the chat is window-grade glass: the mockup cuts its corners 12 units")
	local chat = env.ChatFrame1
	assert(chat:GetNumPoints() == 2, "two anchors")
	local p1, p2 = { chat:GetPoint(1) }, { chat:GetPoint(2) }
	assert(p1[1] == "TOPLEFT" and p1[2] == holder and p2[1] == "BOTTOMRIGHT" and p2[2] == holder, "anchored inside the panel")
	assert(p1[4] > 0 and p1[5] < 0 and p2[4] < 0 and p2[5] > 0, "inset on every side")
	assert(env._editModeAnchors == 0, "Edit Mode's SetPoint override is never called, only SetPointBase")
	K.DevTest.Run()
	local passed = false
	for _, entry in ipairs(env.KstyleUIDB.devlog) do
		passed = passed or entry.message:find("PASS chat panel", 1, true) ~= nil
	end
	assert(passed, "/kstyle test reports the chat window in the panel")
	C.Check(env, snap, HOOKED)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Blizzard re-anchors the window: the panel takes it back on the next frame. Edit Mode keeps it while open.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	env.EditModeAnchor()
	assert(select(2, env.ChatFrame1:GetPoint(1)) == env.UIParent, "Blizzard moved it")
	env.RunTimers()
	assert(select(2, env.ChatFrame1:GetPoint(1)) == holder, "back in the panel")
	env._editMode = true
	env.EditModeAnchor()
	env.RunTimers()
	assert(select(2, env.ChatFrame1:GetPoint(1)) == env.UIParent, "Edit Mode keeps it while open")
	env._editMode = false
	env.EventRegistry:TriggerEvent("EditMode.Exit")
	env.RunTimers()
	assert(select(2, env.ChatFrame1:GetPoint(1)) == holder, "back in the panel when Edit Mode closes")
end

-- The picture's card is the same in every preset, Healer included (LEE-20: the picture wins over #210's 372 and Healer's 318).
do
	local env, K = C.New()
	K.Options.Write("Layout", "preset", "Healer")
	C.Enable(env, K)
	local settings = K.Layout.Get("chat.main")
	assert(near(settings.width, 318) and near(settings.height, 186), "Healer keeps the 318 rail so six tracked bars fit, at the picture's 186 height, got " .. tostring(settings.width) .. " by " .. tostring(settings.height))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Blizzard's chat font lives in UIParent's units. The windows' text, tab names and line spacing follow the size, as
-- every KstyleUI text does. The window fills the card (KSTY-33), so the 186-unit card holds seven lines at the 14 + 4 pitch, at either size.
do
	for _, size in ipairs({ 1, 16 / 19 }) do
		local env, K, ns = C.New({ width = 2383, height = 1540, uiScale = 768 / 1080 })
		C.Enable(env, K)
		assert(K.Scale.SetUserScale(size))
		env.RunTimers()
		local chat = env.ChatFrame1
		local font = lastCall(chat, "SetFont")[2]
		local spacing = lastCall(chat, "SetSpacing")[1]
		assert(near(font, K.Widgets.FontSize(chat, ns.TextSize(K.Store.Module("Chat")) * size)), "the message size follows the size setting at " .. size .. ", got " .. font)
		assert(near(lastCall(env.ChatFrame1Tab.Text, "SetFont")[2], K.Widgets.FontSize(env.ChatFrame1Tab.Text, ns.defaults.tabFontSize * size)), "so do the tab names")
		local g = ns.Panel.Geometry(chat)
		local el = K.Layout.Get("chat.main")
		local area = (el.height - g.top - g.bottom) / g.k
		local lines = (area + spacing) / (font + spacing)
		local em = (el.width - g.left - g.right) / g.k / font
		local count = 7
		assert(math.floor(lines + 1e-6) == count, "the twelve-unit header gap leaves " .. count .. " whole lines at size " .. size .. ", got " .. lines)
		assert(area >= (count - 1) * (font + spacing) + font - 1e-6 and area <= count * (font + spacing) + 1e-6, "the seventh line is whole and an eighth has no pixel in the window at size " .. size .. ", area " .. area)
		assert(em >= 21, "21 em per line at size " .. size .. ", got " .. em)
		assert(#env._errors == 0, tostring(env._errors[1]))
	end
end

-- The message window is a whole number of line pitches tall, so the clip edge falls between lines and no line is
-- cut at rest (LEE-69). ScrollingMessageFrame.lua:595-602 stacks line n at the frame's bottom plus (n - 1) pitches,
-- a pitch being the line height plus the spacing (RefreshLayout anchors each line's bottom on the one below's top
-- plus GetSpacing), and the FontStringContainer clips its children at the frame (ScrollingMessageFrame.xml:10,
-- clipChildren). The nth line is whole when the window is at least (n - 1) pitches plus a line tall, and the next
-- one is out of sight when it is at most n pitches. At every text size and spacing, on three screens.
do
	for _, screen in ipairs({ { 2383, 1540, 768 / 1080 }, { 2560, 1440, 0.75 }, { 1920, 1080, 1 } }) do
		local env, K, ns = C.New({ width = screen[1], height = screen[2], uiScale = screen[3] })
		C.Enable(env, K)
		local chat = env.ChatFrame1
		for _, size in ipairs({ 10, 14, 18, 24 }) do
			for _, spacing in ipairs({ 0, 4, 10 }) do
				K.Options.Write("Chat", "fontSize", size)
				K.Options.Write("Chat", "lineSpacing", spacing)
				env.RunTimers()
				local font = lastCall(chat, "SetFont")[2]
				local gap = lastCall(chat, "SetSpacing")[1]
				local g = ns.Panel.Geometry(chat)
				local el = K.Layout.Get("chat.main")
				local area = (el.height - g.top - g.bottom) / g.k
				local pitch = font + gap
				local fit = math.floor((area + gap) / pitch + 1e-6)
				local label = screen[1] .. " at " .. size .. " + " .. spacing .. ", area " .. area .. ", pitch " .. pitch
				if fit >= 1 then
					local eps = 0.5 * g.k
					assert(area >= (fit - 1) * pitch + font - eps and area <= fit * pitch + eps, "the window ends between two lines, " .. label)
				end
				assert(near(select(5, chat:GetPoint(1)) * g.k, -g.top) and near(select(5, chat:GetPoint(2)) * g.k, g.bottom), "the window sits where the geometry says after a change of size, " .. label)
				assert(near(g.divider, K.Scale.Snap(34)) and near(g.top - g.divider, K.Scale.Snap(12)), "the tab row stays in place with twelve units before the message, " .. label)
			end
		end
		assert(#env._errors == 0, tostring(env._errors[1]))
	end
end

-- The picture's chat is a 32 px pitch with the tab names 7.85 units under the dock's top (LEE-86): the default spacing is 4.5 and
-- the slider moves in halves, which the window keeps as the least spacing, so 4.5 is not rounded to 5 or 4.
do
	local env, K, ns = C.New({ width = 3456, height = 2234, uiScale = 768 / 1080 })
	C.Enable(env, K)
	assert(ns.LineSpacing(K.Store.Module("Chat")) == 6.5, "Folio's 12-unit chat keeps the reference pitch with 6.5 units of spacing, got " .. tostring(ns.LineSpacing(K.Store.Module("Chat"))))
	local chat = env.ChatFrame1
	local function spacingAt(value)
		K.Options.Write("Chat", "lineSpacing", value)
		env.RunTimers()
		return lastCall(chat, "SetSpacing")[1]
	end
	local function wanted(value)
		K.Options.Write("Chat", "lineSpacing", value)
		env.RunTimers()
		return select(2, ns.Frames.Pitch(K.Store.Module("Chat")))
	end
	local four, half, five = wanted(4), wanted(4.5), wanted(5)
	assert(four < half and half < five, "a half unit of spacing is its own step, got " .. four .. ", " .. half .. ", " .. five)
	for _, value in ipairs({ 4, 4.5, 5 }) do
		local want = wanted(value)
		assert(spacingAt(value) >= want - K.Scale.Pixel(1) / K.Widgets.ScaleFactor(chat) - 1e-6, "the slider sets the least spacing within one physical pixel, " .. value)
	end
	local _, _, _, _, y = env.ChatFrame1Tab.Text:GetPoint(1)
	assert(near(y, -7.85), "the tab names sit 7.85 units under the dock's top, got " .. tostring(y))
end

-- A saved text size takes effect after the panel first places the window (Module starts the panel before the frames
-- take their fonts), so the first placement is followed by another that sees the styled font.
do
	local env, K, ns = C.New({ saved = { version = 1, profiles = { Default = { Chat = { fontSize = 24, lineSpacing = 4 } } }, characters = {}, layouts = {}, account = { setupSeen = true } } })
	C.Enable(env, K)
	env.RunTimers()
	local chat = env.ChatFrame1
	local font, gap = lastCall(chat, "SetFont")[2], lastCall(chat, "SetSpacing")[1]
	local g = ns.Panel.Geometry(chat)
	local area = (K.Layout.Get("chat.main").height - g.top - g.bottom) / g.k
	local pitch = font + gap
	local fit = math.floor((area + gap) / pitch + 1e-6)
	assert(fit >= 1 and area >= (fit - 1) * pitch + font - 0.5 * g.k and area <= fit * pitch + 0.5 * g.k, "a saved text size of 24 leaves the window between two lines after startup, area " .. area .. ", pitch " .. pitch)
	assert(near(select(5, chat:GetPoint(2)) * g.k, g.bottom), "and the window sits where that geometry says")
end

-- At a small interface size the chat frame's units are many root units, so the tabs rise far above the window: the
-- tab row grows to keep the labels and the plus and copy buttons (20 units square) inside the card.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local chat = env.ChatFrame1
	local base = ns.Panel.Geometry(chat)
	assert(K.Scale.SetUserScale(0.6), "the interface size takes 60%")
	local g = ns.Panel.Geometry(chat)
	assert(g.k > base.k * 1.2, "the chat window's units grow as the interface shrinks: " .. g.k)
	assert(g.top - 14 * g.k >= 10 - 0.5, "the tab buttons' centre stays 10 units inside the card at 60%, got " .. g.top - 14 * g.k)
	assert(near(g.top - g.divider, K.Scale.Snap(12)), "the first message starts twelve units below the tab rule")
end

-- The insets follow the scale: on a 1440p screen the chat window's own units are smaller.
do
	local env, K, ns = C.New({ width = 2560, height = 1440, uiScale = 0.75 })
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	local k = env.ChatFrame1:GetEffectiveScale() / holder:GetEffectiveScale()
	local left = select(4, env.ChatFrame1:GetPoint(1)) * k
	local pixel = K.Scale.Pixel(1)
	assert(near(left / pixel, math.floor(left / pixel + 0.5)), "the left inset is whole physical pixels: " .. left / pixel)
	local g = ns.Panel.Geometry(env.ChatFrame1)
	assert(near(left, g.left), "the inset in root units matches the geometry")
end

-- The window fills the card's inner area (KSTY-33): the card's padding on the left, right and bottom, under a 34-unit tab row.
-- The edit box takes the bottom of the window while it is open, unless the player wants it always shown: then it keeps its own
-- strip under the messages, inside the same padding. The card's header band ends at the tab row's foot.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local chat = env.ChatFrame1
	local snap = K.Scale.Snap
	local g = ns.Panel.Geometry(chat)
	assert(near(g.divider, snap(34)), "the tab row is 34 units, the picture's first line just under the labels, got " .. g.divider)
	assert(near(g.top - g.divider, snap(12)), "the window starts twelve units below the tab rule, got " .. g.top)
	local pad = ns.Panel.Glass().chrome:Inset("gapMedium")
	assert(pad >= 16, "the window's content inset is at least the mockup's 16 units")
	assert(near(g.left, snap(pad)) and near(g.right, snap(pad)) and near(g.bottom, snap(pad)), "the window is inset by the card's padding on the left, right and bottom, got " .. g.left .. ", " .. g.right .. ", " .. g.bottom)
	K.Options.Write("Chat", "copyButton", false)
	env.RunTimers()
	assert(near(ns.Panel.Geometry(chat).right, g.right), "the message column does not move when the copy glyph is off")
	K.Options.Write("Chat", "copyButton", true)
	env.RunTimers()
	local glass = ns.Panel.Glass()
	assert(near(glass.chrome.headerUnits, g.divider + K.Widgets.Border(glass)), "the card's header band ends at the tab row's foot, got " .. tostring(glass.chrome.headerUnits))
	K.Options.Write("Chat", "editBox", "always")
	env.RunTimers()
	g = ns.Panel.Geometry(chat)
	assert(g.bottom > snap(pad) + 20, "an always-shown edit box gets its room under the messages, got " .. g.bottom)
	assert(near(g.left, snap(pad)) and near(g.right, snap(pad)), "the side insets stay the padding")
end

-- The longest line of the picture still fits the narrower window on the owner's screen.
do
	local env, K, ns = C.New({ width = 3456, height = 2234, uiScale = 768 / 1080 })
	C.Enable(env, K)
	local chat = env.ChatFrame1
	local g = ns.Panel.Geometry(chat)
	local el = K.Layout.Get("chat.main")
	local column = (el.width - g.left - g.right) / g.k
	local path, size = chat:GetFont()
	local Scene = dofile("Tools/render/scene.lua")
	local line = "[Worn Leather Vest] has been added to your appearance collection."
	local width = Scene.TextWidth(line, size, path)
	assert(column >= width, "the appearance line fits on one line, " .. tostring(column) .. " for " .. tostring(width))
	local point, _, _, x = env.ChatFrame1Tab.Text:GetPoint(1)
	local _, _, _, bgx = env.ChatFrame1.Background:GetPoint(1)
	assert(point == "LEFT" and math.abs(x + bgx) < 0.5, "the tab name starts on the lines' column, got " .. tostring(point) .. " " .. tostring(x))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A dock update puts dynamic tabs back to a fixed width; the hook fits them to the name again.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	env._textWidth = function(text)
		return #tostring(text) * 8
	end
	local tab = env.ChatFrame2Tab
	tab:SetText("COMBAT")
	env.FCFDock_UpdateTabs(env.GENERAL_CHAT_DOCK)
	local width = tab.Text:GetUnboundedStringWidth()
	assert(type(width) == "number" and near(tab:GetWidth(), width + K.Widgets.Snap(tab, 13.5)), "the dock update keeps the name's width, got " .. tostring(tab:GetWidth()))
	assert(tab.Text:GetPoint(1) == "LEFT", "the name stays on the line's edge")
	assert(#env._errors == 0, tostring(env._errors[1]))
	assert(ns.Frames, "frames stay exposed")
end

-- The captain's report: "the edit box overlaps the chat making it hard to read what you type". While the edit box shows
-- only when typing, the window fills the card at rest, and for as long as a docked box has focus the messages rise to
-- leave the box its own strip under the newest line, so the box covers no line and still opens inside the card and on
-- screen where the chat window's units are larger than the root's (Blizzard UI scale 1 at 1080), where they are equal
-- (4K) and wherever Layout puts the card.
for _, screen in ipairs({ { width = 1920, height = 1080, uiScale = 1 }, { width = 3840, height = 2160, uiScale = 768 / 1080 } }) do
	local Geometry = dofile("Tools/regression/geometry.lua")
	local env, K, ns = C.New(screen)
	C.Enable(env, K)
	local chat = env.ChatFrame1
	local g = ns.Panel.Geometry(chat)
	local root = K.Scale.Root()
	local function rect(frame)
		return Geometry.ScaledRect(frame, env.UIParent, root)
	end
	local function rests(what)
		local card, win = rect(ns.Panel.Holder()), rect(chat)
		assert(near(win.bottom, card.bottom + g.bottom), what .. ", the window's foot is the card's padding, got " .. (win.bottom - card.bottom))
	end
	local at = " at " .. screen.width .. " wide with the card at "
	rests("at rest")
	local box = chat.editBox
	box:SetAlpha(1)
	rawset(box, "HasFocus", function()
		return true
	end)
	box:GetScript("OnEditFocusGained")(box)
	for _, y in ipairs({ 16, 0, 200 }) do
		K.Layout.Set("chat.main", "y", y)
		env.RunTimers()
		local card, edit, win = rect(ns.Panel.Holder()), rect(box), rect(chat)
		local inset = ns.Panel.EditInsets(chat)
		local tileBottom, tileTop = edit.bottom + inset.bottom * g.k, edit.top - inset.top * g.k
		assert(tileTop <= win.bottom + 1e-6, "the open box's tile stays under the newest line, which stands on the window's bottom edge," .. at .. y .. ", got " .. (tileTop - win.bottom) .. " over it")
		assert(math.abs(tileBottom - card.bottom - g.bottom) <= K.Scale.Pixel(1) + 1e-6, "the box's tile rests on the card's bottom padding, to a physical pixel," .. at .. y .. ", got " .. (tileBottom - card.bottom))
		assert(edit.bottom >= 0 and edit.top <= card.top, "the open box stays on screen and inside the card" .. at .. y)
		assert(near(edit.left + inset.left * g.k, win.left) and near(edit.right - inset.right * g.k, win.right), "the box's tile shares the window's side edges" .. at .. y)
	end
	rawset(box, "HasFocus", nil)
	box:GetScript("OnEditFocusLost")(box)
	rests("when typing ends")
	K.Options.Write("Chat", "editBox", "always")
	env.RunTimers()
	local edit, win = rect(box), rect(chat)
	assert(edit.top <= win.bottom + 1e-6, "an always-shown box sits under the window, in the card's padding strip")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The tab row's right end: a plus glyph that opens the chat's settings page and, beside it, a small copy glyph that
-- copies the selected window. Both wear the class colour and brighten on hover.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local plus, copy, glass = ns.Panel.MenuButton(), ns.Panel.CopyButton(), ns.Panel.Glass()
	assert(plus and not plus:IsShown() and copy and not copy:IsShown(), "both glyphs wait, as the picture draws no buttons at rest")
	glass:GetScript("OnEnter")(glass)
	assert(plus:IsShown() and copy:IsShown(), "both glyphs show while the pointer is over the card")
	local g = ns.Panel.Geometry(env.ChatFrame1)
	local p, rel, relp, x, y = plus:GetPoint(1)
	assert(p == "CENTER" and rel == glass and relp == "TOPRIGHT", "the plus sits in the row's right end")
	assert(near(x, -K.Widgets.Snap(plus, 22)) and near(y, -K.Widgets.Snap(plus, g.divider / 2)), "22 units in from the right, level with the tab names, on the pixel grid, got " .. x .. ", " .. y)
	local cp, crel, crelp, cx, cy = copy:GetPoint(1)
	assert(cp == "CENTER" and crel == glass and crelp == "TOPRIGHT" and near(cx, -(22 + 20 + K.Tokens.Size("gapTiny"))) and near(cy, y), "the copy glyph sits one button and a tiny gap left of the plus, got " .. cx)
	for _, button in ipairs({ plus, copy }) do
		assert(near(button:GetWidth(), K.Widgets.Snap(button, 20)) and near(button:GetHeight(), K.Widgets.Snap(button, 20)), "a 20-unit hit area")
		assert(near(button.art:GetWidth(), K.Widgets.Snap(button.art, 8)), "8 units of glyph, as the mockup draws the plus")
		assert(button.label == nil, "no text label")
	end
	local glyph = plus.glyph
	assert(glyph and W.LastCall(glyph, "SetTexture")[1] == (K.Tokens.Texture("glyphClose")), "the plus is the close glyph")
	assert(near(W.LastCall(glyph, "SetRotation")[1], math.pi / 4), "turned an eighth of a turn")
	assert(#copy.tinted >= 8, "the copy glyph is drawn from outlines")
	local ar, ag, ab = ns.Accent(K.Store.Module("Chat"))
	local vr, vg, vb = glyph:GetVertexColor()
	assert(near(vr, ar) and near(vg, ag) and near(vb, ab), "the plus wears the class colour")
	vr, vg, vb = copy.tinted[1]:GetVertexColor()
	assert(near(vr, ar) and near(vg, ag) and near(vb, ab), "so does the copy glyph")
	local opened
	K.Options.SetWindow(function(page)
		opened = page
		return true
	end)
	plus:GetScript("OnClick")(plus, "LeftButton")
	assert(opened == "Chat", "the plus opens the chat's settings page, got " .. tostring(opened))
	env.GENERAL_CHAT_DOCK.selected = env.ChatFrame2
	copy:GetScript("OnClick")(copy, "LeftButton")
	env.RunTimers()
	assert(ns.Copy.Window():IsShown() and ns.Copy.Source() == env.ChatFrame2, "the copy glyph copies the selected window")
	local right = select(4, env.ChatFrame1:GetPoint(2))
	K.Options.Write("Chat", "copyButton", false)
	env.RunTimers()
	glass:GetScript("OnEnter")(glass)
	assert(not copy:IsShown() and plus:IsShown(), "the setting hides the copy glyph only, even while the pointer is over the card")
	assert(select(4, env.ChatFrame1:GetPoint(2)) == right, "the messages stay: the glyph sits in the tab row")
	env.ChatFrame1Tab:SetAlpha(0.4)
	assert(near(plus:GetAlpha(), env.ChatFrame1Tab:GetAlpha()), "the plus follows the pinned tab alpha")
end

-- Blizzard's tab dock spans the chat window's Background (FCFDock_SetPrimary), so its last tab ran under the
-- copy and plus glyphs. The panel ends the dock a gap left of the glyphs: its right end hangs from a spacer on
-- the glass, and Blizzard relays the tabs for the narrower dock (overflowing the ones that no longer fit).
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	env.RunTimers()
	local dock, glass, copy = env.GENERAL_CHAT_DOCK, ns.Panel.Glass(), ns.Panel.CopyButton()
	local stop = ns.Panel.DockEnd()
	assert(stop and stop:GetParent() == glass, "a dock-end spacer sits on the glass")
	local p, rel, relp = dock:GetPoint(2)
	assert(p == "BOTTOMRIGHT" and rel == stop and relp == "BOTTOMRIGHT", "the dock's right end hangs from the spacer, got " .. tostring(p) .. " on " .. tostring(rel))
	local sp, srel, srelp, sx = stop:GetPoint(1)
	assert(sp == "TOPRIGHT" and srel == copy and srelp == "TOPLEFT" and near(sx, -K.Tokens.Size("gapTiny")), "the spacer ends a tiny gap left of the copy glyph")
	local bp, brel, brelp = stop:GetPoint(2)
	assert(bp == "BOTTOMLEFT" and brel == ns.Panel.Holder() and brelp == "TOPLEFT", "the card owns the tab header instead of Blizzard's background")
	assert(env._dockResized >= 1, "Blizzard relays the tabs for the narrower dock")
	local resized = env._dockResized
	K.Options.Write("Chat", "copyButton", false)
	env.RunTimers()
	srel = select(2, stop:GetPoint(1))
	assert(srel == ns.Panel.MenuButton(), "without the copy glyph the dock ends at the plus")
	assert(env._dockResized > resized, "and the tabs relay again")
	K.Modules.Disable("Chat")
	env.RunTimers()
	p, rel, relp = dock:GetPoint(2)
	assert(p == "BOTTOMRIGHT" and rel == env.ChatFrame1.Background and relp == "TOPRIGHT", "off, the dock spans the Background again")
end

-- Layout's shown rule and opacity carry over to Blizzard's chat, and turning the module off restores them.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	K.Layout.Set("chat.main", "shown", "never")
	assert(not holder:IsShown(), "Layout hides the panel")
	assert(env.ChatFrame1:GetAlpha() == 0 and env.GENERAL_CHAT_DOCK:GetAlpha() == 0, "the chat and its tabs hide with it")
	K.Layout.Set("chat.main", "shown", "always")
	assert(holder:IsShown() and env.ChatFrame1:GetAlpha() == 1, "and come back")
	holder:SetAlpha(0.5)
	assert(env.ChatFrame1:GetAlpha() == 0.5 and env.ChatFrame2:GetAlpha() == 0.5, "docked windows follow the panel's opacity")
	K.Modules.Disable("Chat")
	env.RunTimers()
	assert(not holder:IsShown(), "the panel hides when the module is off")
	assert(env.ChatFrame1:GetAlpha() == 1 and env.GENERAL_CHAT_DOCK:GetAlpha() == 1, "Blizzard's chat is fully visible again")
end

-- Glass opacity and shadow settings repaint the panel.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	K.Options.Write("Chat", "panelOpacity", 0.4)
	local glass = ns.Panel.Glass()
	local fill = glass.chrome.fill[5]
	local args = lastCall(fill, "SetVertexColor")
	local _, _, _, steel = K.Tokens.Color("medChatFill")
	local _, _, _, surface = K.Tokens.Color("surface")
	assert(args and near(args[4], math.min(1, steel * 0.4 / surface)), "chat opacity scales the Medallions chat fill relative to its authored strength")
	assert(not glass.chrome.gilt[1]:IsShown(), "the Medallions steel hides the glass ticks")
	K.Options.Write("Chat", "shadow", false)
	assert(glass.chrome.shadow[1]:IsShown() == false, "no shadow")
	K.Layout.Set("chat.main", "strata", "HIGH")
	assert(holder:GetFrameStrata() == "HIGH", "Layout sets the element's strata")
	assert(glass:GetFrameStrata() == "BACKGROUND" and W.LastCall(glass, "SetFixedFrameStrata")[1] == true, "the glass stays behind Blizzard's chat")
end

-- The edit box shows only while the player types: at rest its alpha is 0, whatever Blizzard set, and a box being
-- typed in shows at Blizzard's alpha. Windows that leave the dock and windows opened later follow the panel's opacity.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	local box = env.ChatFrame1.editBox
	assert(box:GetAlpha() == 0, "the edit box is hidden while nobody types")
	assert(W.LastCall(box, "EnableMouse")[1] == false, "and takes no clicks while invisible")
	box:SetAlpha(0.35)
	assert(box:GetAlpha() == 0, "Blizzard's resting alpha is hidden too")
	box:SetAlpha(1)
	rawset(box, "HasFocus", function()
		return true
	end)
	box:GetScript("OnEditFocusGained")(box)
	assert(math.abs(box:GetAlpha() - 1) < 1e-6, "a box being typed in shows at Blizzard's alpha")
	assert(W.LastCall(box, "EnableMouse")[1] == true, "and takes the mouse again")
	rawset(box, "HasFocus", nil)
	box:GetScript("OnEditFocusLost")(box)
	assert(box:GetAlpha() == 0, "and hides again when typing ends")
	assert(W.LastCall(box, "EnableMouse")[1] == false, "without the mouse")
	box:SetAlpha(0.35)
	holder:SetAlpha(0.5)
	K.Options.Write("Chat", "editBox", "always")
	assert(math.abs(box:GetAlpha() - 0.175) < 1e-6, "always shown: Blizzard's own resting alpha is scaled by the panel's, not replaced")
	assert(W.LastCall(box, "EnableMouse")[1] == true, "always shown: the resting box takes clicks, as Blizzard's does")
	rawset(box, "HasFocus", function()
		return true
	end)
	box:GetScript("OnEditFocusGained")(box)
	assert(math.abs(box:GetAlpha() - 0.35) < 1e-6, "a box being typed in shows at Blizzard's alpha")
	rawset(box, "HasFocus", nil)
	env.FCF_UnDockFrame(env.ChatFrame2)
	assert(env.ChatFrame2:GetAlpha() == 1, "a window that leaves the dock gets its own alpha back")
	local whisper = env.FCF_OpenTemporaryWindow("WHISPER", "Kragar")
	env.RunTimers()
	assert(math.abs(whisper:GetAlpha() - 0.5) < 1e-6, "a window opened into the dock fades with the panel")
	holder:SetAlpha(1)
	K.Options.Write("Chat", "editBox", "typing")
	assert(box:GetAlpha() == 0, "back to typing only: hidden at rest")
	K.Modules.Disable("Chat")
	env.RunTimers()
	assert(math.abs(box:GetAlpha() - 0.35) < 1e-6, "off: the edit box is back at Blizzard's alpha")
	assert(W.LastCall(box, "EnableMouse")[1] == true, "off: and takes the mouse")
end

-- Window art, tabs and edit boxes.
do
	local env, K = C.New()
	local snap = C.Snapshot(env)
	C.Enable(env, K)
	env.RunTimers()
	local chat, tab, box = env.ChatFrame1, env.ChatFrame1Tab, env.ChatFrame1.editBox
	assert(env.ChatFrame1Background:GetAlpha() == 0 and env.ChatFrame1TopTexture:GetAlpha() == 0, "Blizzard's window art is gone")
	assert(tab.Left:GetAlpha() == 0 and tab.ActiveMiddle:GetAlpha() == 0, "Blizzard's tab art is gone")
	assert(tab.glow:GetAlpha() == 1, "the new-message glow stays")
	assert(env.ChatFrame1EditBoxMid:GetAlpha() == 0, "Blizzard's edit box art is gone")
	assert(K.Skin.IsSkinned(box, "EditBox"), "the edit box is a raised tile")
	assert(tab:GetText() == "GENERAL", "tab names in capitals")
	env.FCFTab_UpdateColors(tab, true)
	local parts = K.Skin.Parts(tab)
	assert(K.Store.Module("Chat").tabStyle == "underline", "the overhaul's mock-up underlines the selected tab by default")
	local tr, tg, tb = tab.Text:GetTextColor()
	local gr, gg, gb = K.Widgets.Rgba("capsGold")
	assert(near(tr, gr) and near(tg, gg) and near(tb, gb), "the selected tab is capsGold's Medallions steel")
	env.FCFTab_UpdateColors(env.ChatFrame2Tab, false)
	local ur, ug, ub = env.ChatFrame2Tab.Text:GetTextColor()
	local dr0, dg0, db0 = K.Tokens.Color("labelMuted")
	assert(near(ur, dr0) and near(ug, dg0) and near(ub, db0), "the other tab is the readable muted caption")
	assert(parts.underline:IsShown(), "the underline style draws the line")
	local line = parts.underline
	local lp, lrel, _, lx = line:GetPoint(1)
	local rp, rrel, _, rx = line:GetPoint(2)
	assert(lp == "BOTTOMLEFT" and lrel == tab.Text and near(lx, -K.Widgets.Snap(tab, 2)) and rp == "BOTTOMRIGHT" and rrel == tab.Text and near(rx, K.Widgets.Snap(tab, 2)), "the underline follows the ink with two units each side")
	assert(near(line:GetHeight(), K.Widgets.Snap(line, 1)), "the underline is one unit: the mockup's thin line")
	local ar, ag, ab = K.Widgets.LumenColor("accent")
	local lr, lg, lb = line:GetVertexColor()
	assert(near(lr, ar) and near(lg, ag) and near(lb, ab), "the underline is the accent: the Medallions punctuation on the active tab")
	local glow = parts.chatGlow
	assert(glow and glow:IsShown(), "a glow rises from the underline")
	assert(near(glow:GetHeight(), K.Widgets.Snap(glow, 5)), "the glow is 5 units tall")
	local gp, grel, grelp = glow:GetPoint(1)
	assert(gp == "BOTTOMLEFT" and grel == line and grelp == "TOPLEFT", "the glow sits on the underline")
	assert(not K.Skin.Parts(env.ChatFrame2Tab).chatGlow:IsShown(), "an unselected tab has no glow")
	env.FCFTab_UpdateColors(env.ChatFrame2Tab, false)
	assert(not K.Skin.Parts(env.ChatFrame2Tab).underline:IsShown(), "other tabs do not")
	K.Options.Write("Chat", "tabStyle", "minimal")
	assert(not parts.underline:IsShown(), "the minimal style has no underline")
	K.Options.Write("Chat", "tabStyle", "filled")
	assert(parts.backdrop and parts.backdrop:IsShown(), "the filled style puts a tile behind the selected tab")
	-- The tile and the selected wash sit around the name, inside the card: the wash fills the tile, not the whole tab
	-- frame (which reaches above the card), and the tile starts a pad left of the name rather than under its first letter.
	local wp, wrel = parts.wash:GetPoint(1)
	assert(wrel == parts.backdrop, "the selected wash fills the tile, not the tab frame: " .. tostring(wp))
	local bp, brel, _, bx, by = parts.backdrop:GetPoint(1)
	local _, _, _, bgx = env.ChatFrame1.Background:GetPoint(1)
	local lead = -bgx
	assert(bp == "TOPLEFT" and brel == tab and near(bx, K.Widgets.Snap(parts.backdrop, lead - 6)) and by < 0, "the tile starts 6 units left of the name, which sits at the dock's lead, under the tab frame's top: " .. tostring(bx) .. ", " .. tostring(by))
	local ep, erel, _, ex = parts.backdrop:GetPoint(2)
	assert(ep == "BOTTOMRIGHT" and erel == tab and near(ex, -K.Widgets.Snap(parts.backdrop, 13.5 - 6)), "and ends 6 units past it, inside the tab's 13.5-unit gap: " .. tostring(ex))
	K.Options.Write("Chat", "tabStyle", "plain")
	assert(not parts.underline:IsShown(), "the gold text style has no underline")
	env.FCFTab_UpdateColors(env.ChatFrame2Tab, false)
	local mr, mg, mb = K.Tokens.Color("labelMuted")
	ur, ug, ub = env.ChatFrame2Tab.Text:GetTextColor()
	assert(near(ur, mr) and near(ug, mg) and near(ub, mb), "and leaves the other tabs the muted grey")
	K.Options.Write("Chat", "tabCase", "normal")
	assert(tab:GetText() == "General", "names as typed: " .. tostring(tab:GetText()))
	K.Options.Write("Chat", "tabCase", "upper")
	env.FCF_SetWindowName(chat, "Trade")
	assert(tab:GetText() == "TRADE", "a renamed tab is in capitals")
	local secret = env.Secret("Kragar")
	env.ChatFrame3Tab:SetText(secret)
	env.FCF_SetWindowName(env.ChatFrame3, secret)
	assert(env.issecretvalue(env.ChatFrame3Tab:GetText()), "a secret tab name is left alone")
	C.Check(env, snap, HOOKED)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Fonts: the chosen font, size and outline on every window, the edit box and the tabs.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local path = K.Tokens.Font("body")
	local body = K.Tokens.Font("body")
	assert(K.Store.Module("Chat").font == "" and path == K.Tokens.FontPath("PTSerifRegular") and path == body, "messages inherit the current Folio body face: " .. tostring(path))
	assert(K.Theme.SetTypeSet("Lumen"), "the original Lumen body remains selectable")
	assert((env.ChatFrame1:GetFont()) == K.Tokens.FontPath("AlegreyaSansRegular") and (env.ChatFrame1:GetFont()) == K.Tokens.Font("body"), "messages inherit the original Lumen body when selected")
	assert(K.Theme.SetTypeSet("Folio"), "restore the default type set")
	local faces = {}
	for _, face in ipairs(K.Tokens.MediaList("font")) do
		faces[face.key] = true
	end
	assert(faces.SourceSans3Regular, "Source Sans 3 stays a choice in the font row")
	-- Sizes land on whole physical pixels (owner pass 1, M6): the setting, snapped in the window's own scale.
	local function sized(object, n)
		return K.Widgets.FontSize(object, n)
	end
	local args = lastCall(env.ChatFrame1, "SetFont")
	assert(ns.TextSize(K.Store.Module("Chat")) == 12, "the default Folio chat size is 12 so the collection fixture stays whole")
	assert(args and args[1] == path and near(args[2], sized(env.ChatFrame1, 12)) and args[3] == "", "messages use the inherited Folio font at the 12-unit default")
	local px = args[2] * env.ChatFrame1:GetEffectiveScale() * 1080 / 768
	assert(math.abs(px - math.floor(px + 0.5)) < 1e-6, "on whole pixels, got " .. px)
	assert(K.Store.Module("Chat").tabFontSize == 12, "tab names at 12, which the chat card's scale draws as the picture's 10")
	K.Options.Write("Chat", "fontSize", 15)
	K.Options.Write("Chat", "fontOutline", "OUTLINE")
	args = lastCall(env.ChatFrame2, "SetFont")
	assert(near(args[2], sized(env.ChatFrame2, 15)) and args[3] == "OUTLINE", "a size and outline change reaches every window")
	args = lastCall(env.ChatFrame1.editBox, "SetFont")
	assert(args and near(args[2], sized(env.ChatFrame1.editBox, 15)), "the edit box follows")
	args = lastCall(env.ChatFrame1Tab.Text, "SetFont")
	assert(args and args[1] == K.Tokens.Font("caps") and near(args[2], sized(env.ChatFrame1Tab.Text, K.Store.Module("Chat").tabFontSize)), "tabs use the caps face at the tab size, as the settings row says")
	env.FCF_SetChatWindowFontSize(nil, env.ChatFrame1, 18)
	env.RunTimers()
	assert(K.Store.Module("Chat").fontSize == 18, "a size picked from the game's tab menu becomes the setting")
	assert(near(lastCall(env.ChatFrame2, "SetFont")[2], sized(env.ChatFrame2, 18)), "and reaches every window")
	env.FireEvent("UPDATE_CHAT_WINDOWS")
	env.ChatFrame1:SetFont(path, 14, "")
	env.RunTimers()
	assert(near(lastCall(env.ChatFrame1, "SetFont")[2], sized(env.ChatFrame1, 18)), "the game's per-window size is put back after UPDATE_CHAT_WINDOWS")
	assert(lastCall(env.ChatFrame1, "SetSpacing")[1] >= K.Widgets.Snap(env.ChatFrame1, 6.5) - K.Scale.Pixel(1) / K.Widgets.ScaleFactor(env.ChatFrame1), "the fitted spacing preserves the requested spacing below the twelve-unit header gap")
	K.Options.Write("Chat", "lineSpacing", 0)
	assert(lastCall(env.ChatFrame2, "SetSpacing")[1] == lastCall(env.ChatFrame1, "SetSpacing")[1], "line spacing reaches every window: the docked one shares the window's whole lines, so the same fitted spacing")
	K.Options.Write("Chat", "fade", false)
	assert(lastCall(env.ChatFrame1, "SetFading")[1] == false, "fading off")
	K.Options.Write("Chat", "fade", true)
	K.Options.Write("Chat", "fadeTime", 60)
	assert(lastCall(env.ChatFrame1, "SetTimeVisible")[1] == 60, "fade time")
end

-- A font the game cannot load falls back to KstyleUI's body font.
do
	local env, K = C.New({
		setup = function(e)
			local create = e.CreateFrame
			e.CreateFrame = function(...)
				local frame = create(...)
				local make = frame.CreateFontString
				rawset(frame, "CreateFontString", function(self, ...)
					local fs = make(self, ...)
					rawset(fs, "SetFont", function(_, file)
						return file ~= "Interface\\Missing.ttf"
					end)
					return fs
				end)
				return frame
			end
		end,
	})
	C.Enable(env, K)
	K.Options.Write("Chat", "font", "Interface\\Missing.ttf")
	local args = lastCall(env.ChatFrame1, "SetFont")
	assert(args[1] == (K.Tokens.Font("body")), "fell back to the body font: " .. tostring(args[1]))
end

-- Chat buttons: hidden through Safe by default, shown again by the setting.
do
	local env, K = C.New()
	C.Enable(env, K)
	env.RunTimers()
	local buttons = env.ChatFrame1.buttonFrame
	assert(K.Safe.IsHidden(buttons), "the button column is hidden")
	-- First in-game test (2026-11-09): the friends button (QuickJoinToastButton, in ChatAlertFrame, which hangs
	-- off the column's top) stayed alone at the screen's left edge over chat once the column hid.
	local friends = env.QuickJoinToastButton
	assert(K.Safe.IsHidden(env.ChatAlertFrame) and K.Safe.IsHidden(friends), "the alert frame over the column and the friends button hide with it")
	assert(not friends:IsVisible(), "the friends button is off screen, though UIParent is its parent")
	K.Options.Write("Chat", "buttons", true)
	env.RunTimers()
	assert(not K.Safe.IsHidden(buttons), "and back")
	assert(not K.Safe.IsHidden(env.ChatAlertFrame) and not K.Safe.IsHidden(friends), "the friends button returns with the column")
	K.Options.Write("Chat", "buttons", false)
	env.RunTimers()
	K.Modules.Disable("Chat")
	env.RunTimers()
	assert(not K.Safe.IsHidden(env.ChatAlertFrame) and not K.Safe.IsHidden(friends) and not K.Safe.IsHidden(buttons), "turning chat off gives all three back")
end

-- Undocked windows get their own glass; docked ones share the panel. A new whisper window is styled too.
do
	local env, K = C.New()
	C.Enable(env, K)
	local floating = env.ChatFrame3
	assert(not floating.isDocked, "ChatFrame3 starts undocked")
	local parts = K.Skin.Parts(floating)
	assert(parts and parts.backdrop and parts.backdrop:IsShown(), "an undocked window has a glass backdrop")
	local docked = K.Skin.Parts(env.ChatFrame2)
	assert(not (docked and docked.backdrop and docked.backdrop:IsShown()), "a docked window has none")
	env.FCF_DockFrame(floating)
	assert(not parts.backdrop:IsShown(), "docking hides it")
	env.FCF_UnDockFrame(floating)
	assert(parts.backdrop:IsShown(), "undocking shows it")
	local whisper = env.FCF_OpenTemporaryWindow("WHISPER", "Kragar")
	env.RunTimers()
	assert(env[whisper:GetName() .. "Background"]:GetAlpha() == 0, "the new window's art is gone")
	assert(lastCall(whisper, "SetFont"), "and it has the chat font")
end

-- Without ChatFrame1 the module still runs and logs why the panel is empty.
do
	local env, K = C.New({ setup = function(e)
		e.ChatFrame1 = nil
	end })
	C.Enable(env, K)
	assert(K.Modules.IsRunning("Chat"), "still running")
	local found = false
	for _, entry in ipairs(env.KstyleUIDB.devlog) do
		found = found or (entry.module == "Chat" and entry.message:find("ChatFrame1", 1, true) ~= nil)
	end
	assert(found, "the missing window is logged")
end

-- A protected chat window in combat waits for the combat queue.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	rawset(env.ChatFrame1, "IsProtected", function()
		return true
	end)
	env.SetCombat(true)
	env.EditModeAnchor()
	env.RunTimers()
	assert(select(2, env.ChatFrame1:GetPoint(1)) == env.UIParent, "no anchor change in combat")
	env.SetCombat(false)
	env.RunTimers()
	assert(select(2, env.ChatFrame1:GetPoint(1)) == ns.Panel.Holder(), "placed after combat")
end

-- LEE-128 and KSTY-33: the card holds as many whole lines as its inner area gives, on every screen and in both type sets.
-- The window now fills the card (staging left 45 to 58 units of it empty under the last line, so it held six lines at best),
-- the lines are spaced out by whole pixels so the oldest one is never cut at the top, and the spacing never drops under a pixel.
do
	local screens = {
		{ 1280, 720 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 },
		{ 5120, 1440 }, { 3840, 2160 }, { 2383, 1540 }, { 3456, 2234 },
	}
	for _, size in ipairs({ 1, 16 / 19 }) do
	for _, set in ipairs({ "Folio", "Lumen" }) do
		for _, screen in ipairs(screens) do
			local env, K, ns = C.New({ width = screen[1], height = screen[2], uiScale = 768 / 1080 })
			C.Enable(env, K)
			assert(K.Theme.SetTypeSet(set))
			K.Options.Write("Appearance", "uiScale", size)
			env.RunTimers()
			local chat = env.ChatFrame1
			local label = set .. " " .. screen[1] .. "x" .. screen[2] .. " at size " .. string.format("%.3f", K.Scale.UserScale())
			local _, font = chat:GetFont()
			local gap = chat:GetSpacing()
			local g = ns.Panel.Geometry(chat)
			local area = (ns.Panel.Holder():GetHeight() - g.top - g.bottom) / g.k
			local pitch = font + gap
			local lines = math.floor((area + gap) / pitch + 1e-6)
			local pixel = K.Scale.Pixel(1) / g.k
			local want = K.Widgets.Snap(chat, ns.LineSpacing(K.Store.Module("Chat")) * K.Scale.UserScale())
			assert(lines >= 6, label .. ": the card shows six whole lines below the twelve-unit gap, got " .. lines .. " at " .. font .. " + " .. gap)
			assert(area >= (lines - 1) * pitch + font - 0.5 * pixel and area <= lines * pitch + 0.5 * pixel, label .. ": the window ends between two lines, area " .. area)
			assert(gap >= pixel - 1e-6 and gap >= want - pixel - 1e-6, label .. ": the spacing keeps the player's spacing, give or take a pixel, got " .. gap .. " for " .. want)
			ns.Frames.Refresh(K.Store.Module("Chat"))
			assert(chat:GetSpacing() == gap, label .. ": restyling the window keeps the fitted spacing, got " .. chat:GetSpacing() .. " for " .. gap)
			assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
		end
	end
	end
end

-- A spacing change reaches the panel's window while its placement waits: in combat it takes the fitted spacing at once,
-- and while Edit Mode holds the window it keeps the user's spacing until the panel takes it back.
do
	local env, K, ns = C.New({ width = 1280, height = 720, uiScale = 768 / 1080 })
	C.Enable(env, K)
	assert(K.Theme.SetTypeSet("Lumen"))
	K.Options.Write("Appearance", "uiScale", 16 / 19)
	env.RunTimers()
	local chat = env.ChatFrame1
	local function fitted()
		return ns.Panel.Geometry(chat).spacing
	end
	assert(chat:GetSpacing() == fitted(), "the window starts on the fitted spacing")
	rawset(chat, "IsProtected", function()
		return true
	end)
	env.SetCombat(true)
	K.Options.Write("Chat", "lineSpacing", 1)
	env.RunTimers()
	assert(chat:GetSpacing() == fitted(), "in combat the window takes the fitted spacing, got " .. chat:GetSpacing() .. " for " .. fitted())
	env.SetCombat(false)
	env.RunTimers()
	assert(chat:GetSpacing() == fitted(), "after combat the window keeps the fitted spacing")
	env._editMode = true
	env.EditModeAnchor()
	env.RunTimers()
	K.Options.Write("Chat", "lineSpacing", 3)
	env.RunTimers()
	local own = K.Widgets.Snap(chat, ns.LineSpacing(K.Store.Module("Chat")) * K.Scale.UserScale())
	assert(chat:GetSpacing() == own, "Edit Mode's window keeps the user's spacing, got " .. chat:GetSpacing() .. " for " .. own)
	env._editMode = false
	env.EventRegistry:TriggerEvent("EditMode.Exit")
	env.RunTimers()
	assert(chat:GetSpacing() == fitted(), "back in the panel the window takes the fitted spacing again")
	assert(#env._errors == 0, tostring(env._errors[1]))
end


-- Framing (KSTY-50): a framed card by default, and a setting that leaves the chat bare text on a soft shadow. Bare hides
-- the card's material, shows a soft dark shade reaching past the text, and (KSTY-60 item 28) that shade is three
-- overlapping radial falloffs, as the KSTY-44 mock-up's radial gradient, with no flat interior or straight edge to read
-- as a slab, and it follows the panel's size; and it keeps the tabs out of sight until the pointer is on the chat.
do
	local env, K, ns = C.New()
	C.Enable(env, K)
	env.RunTimers()
	local Panel = ns.Panel
	local glass, holder = Panel.Glass(), Panel.Holder()
	assert(K.Store.Module("Chat").framing == "card", "the chat is a framed card by default")
	local function bare()
		return not glass.chrome.visible
	end
	local function shaded()
		local shown = 0
		for _, region in ipairs({ holder:GetRegions() }) do
			if region:IsShown() and tostring((W.LastCall(region, "SetTexture") or {})[1]):find("Glow", 1, true) then
				shown = shown + 1
			end
		end
		return shown
	end
	assert(not bare() and shaded() == 0, "by default the chat is the framed card")
	K.Options.Write("Chat", "framing", "bare")
	env.RunTimers()
	assert(bare(), "bare hides the card's material")
	assert(shaded() == 3, "and a soft shade of three radial falloffs lies behind the text")
	local function reach()
		local hw, hh = holder:GetSize()
		local l, r, b, top = math.huge, -math.huge, math.huge, -math.huge
		for _, region in ipairs({ holder:GetRegions() }) do
			if region:IsShown() and tostring((W.LastCall(region, "SetTexture") or {})[1]):find("Glow", 1, true) then
				local point, relative, relativePoint, x, y = region:GetPoint(1)
				assert(point == "CENTER" and relative == holder and relativePoint == "TOPLEFT", "each falloff hangs from the panel")
				local w, h = region:GetSize()
				l, r, b, top = math.min(l, x - w / 2), math.max(r, x + w / 2), math.min(b, y - h / 2), math.max(top, y + h / 2)
			end
		end
		return -l, r - hw, -b - hh, top, hw, hh
	end
	local left, right, below, above, hw, hh = reach()
	assert(left > 0.2 * hw and right > 0.1 * hw and below > 0.5 * hh and above > 0.5 * hh, "the falloffs reach well past the text on every side, so the shade fades out before its edge")
	holder:SetSize(hw * 1.5, hh * 1.5)
	local left2 = reach()
	assert(left2 > left * 1.4, "the shade follows the panel's size")
	holder:SetSize(hw, hh)
	assert(select(3, env.ChatFrame1:GetFont()) == "OUTLINE", "the bare lines stand on the world: an outline")
	local shadow = W.LastCall(env.ChatFrame1, "SetShadowOffset")
	assert(shadow and shadow[1] > 0 and shadow[2] < 0, "with the kit's shadow under it")
	assert(env.GENERAL_CHAT_DOCK:GetAlpha() == 0, "the tabs wait out of sight")
	holder:GetScript("OnEnter")(holder)
	assert(env.GENERAL_CHAT_DOCK:GetAlpha() > 0, "the pointer on the chat brings the tabs")
	holder:GetScript("OnLeave")(holder)
	env.RunTimers()
	assert(env.GENERAL_CHAT_DOCK:GetAlpha() == 0, "and they go when it leaves")
	local tab = env.ChatFrame1Tab
	assert(tab:GetScript("OnEnter"), "the tab takes the pointer")
	W.Enter(tab)
	assert(env.GENERAL_CHAT_DOCK:GetAlpha() > 0, "the pointer on an invisible tab brings the tabs too")
	W.Leave(tab)
	env.RunTimers()
	assert(env.GENERAL_CHAT_DOCK:GetAlpha() == 0, "and they go when it leaves the tab")
	K.Options.Write("Chat", "framing", "card")
	env.RunTimers()
	assert(not bare() and shaded() == 0 and env.GENERAL_CHAT_DOCK:GetAlpha() > 0, "the setting frames the chat again")
	assert(select(3, env.ChatFrame1:GetFont()) == "", "framed lines keep the soft shadow alone")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Under Frames the chat is a forged card with brackets, a faint gilt rule runs under the tabs, and the selected tab
-- reads in gilt with a gilt underline, never the class accent.
do
	local env, K, ns = C.New()
	K.Options.Write("HudStyle", "style", "frames")
	C.Enable(env, K)
	env.RunTimers()
	local g = ns.Panel.Geometry(env.ChatFrame1)
	local glass = ns.Panel.Glass()
	local divider = glass.divider
	assert(divider:IsShown(), "the mock-up draws a rule under the tabs")
	local dp, drel, _, dx, dy = divider:GetPoint(1)
	assert(dp == "TOPLEFT" and drel == glass and near(dx, g.left) and near(dy, -g.divider), "across the card at the tab row's foot, inside the padding")
	local dr, dg, db, da = divider:GetVertexColor()
	local gr, gg, gb = K.Tokens.Color("gilt")
	assert(near(dr, gr) and near(dg, gg) and near(db, gb) and near(da, 0.35), "a faint gilt hairline")
	assert(K.Widgets.Setting("cardMaterial") == "ForgedBrackets", "chat inherits the forged default")
	K.Options.Write("Chat", "panelOpacity", 0.4)
	local chrome = glass.chrome
	local r, g2, b, a = K.Tokens.Color("materialForged")
	assert(W.SameColor(chrome.fill[5], r, g2, b, math.min(1, a * 0.4 / 0.75)), "chat opacity scales the forged fill relative to its authored strength")
	assert(chrome.grain:IsShown() and chrome.materialFrame[1]:IsShown() and chrome.materialBrackets[1]:IsShown(), "chat keeps the forged grain, frame and brackets")
	local tab = env.ChatFrame1Tab
	env.FCFTab_UpdateColors(tab, true)
	local tr, tg, tb = tab.Text:GetTextColor()
	local cr, cg, cb = K.Tokens.Color("capsGold")
	assert(near(tr, cr) and near(tg, cg) and near(tb, cb), "the selected tab is gilt")
	local lr, lg, lb = K.Skin.Parts(tab).underline:GetVertexColor()
	local ur, ug, ub = K.Widgets.LumenColor("gilt")
	assert(near(lr, ur) and near(lg, ug) and near(lb, ub), "the underline is gilt: the Lumen punctuation on the active tab")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("chat panel ok")
