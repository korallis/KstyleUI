-- test-skins-partb-kit.lua: part B's helpers restyle Blizzard item buttons, dropdowns, tabs, arrows, rows and bars through alpha, hooks and KstyleUI's own child frames.
local S = dofile("Tools/regression/skins_env.lua")

local function FontSize(K, text, actual, requested)
	local factor = type(text.GetEffectiveScale) == "function" and K.Widgets.ScaleFactor(text) or 1
	local pixels = actual * factor / K.Scale.Pixel(1)
	return math.abs(actual - K.Widgets.FontSize(text, requested)) < 1e-8
		and math.abs(pixels - math.floor(pixels + 0.5)) < 1e-8
end
local W = S.W

-- Methods part B hooks with hooksecurefunc, which puts a wrapper on the object it hooks.
local HOOKED = {
	SetAlpha = true, SetVertexColor = true, SetColorTexture = true, Show = true, Hide = true, SetShown = true, SetChecked = true,
	SetNormalTexture = true, SetStatusBarColor = true, SetTabSelected = true, Update = true, SetWidth = true,
}

local function Fields(object)
	local out = {}
	for k in pairs(object) do
		if type(k) ~= "string" or k:sub(1, 1) ~= "_" then
			out[k] = true
		end
	end
	return out
end

-- Check(B, snap) fails on a field written onto a stand-in Blizzard object, other than a hooked method,
-- and on any SetScript, Hide or SetParent call on one.
local function Check(B, snap)
	for _, object in ipairs(B.made) do
		local before = snap[object] or {}
		for k in pairs(Fields(object)) do
			assert(before[k] or HOOKED[k], "a field was written onto a Blizzard object: " .. tostring(k))
		end
		for _, call in ipairs(object._calls) do
			assert(call.method ~= "SetScript", "SetScript on a Blizzard object")
			assert(call.method ~= "Hide" or object._testHides, "Hide on a Blizzard object")
			assert(call.method ~= "SetParent", "SetParent on a Blizzard object")
		end
	end
end

local function Kit(ns)
	return assert(ns.PartBKit, "Kit.lua must set ns.PartBKit")
end

-- Started(opts) -> env, K, ns, B, kit: the module running, with a stand-in builder.
local function Started(opts)
	local env, K, ns = S.New(opts)
	K.Modules.Enable("Skins")
	return env, K, ns, S.Blizzard(env), Kit(ns)
end

local function Near3(r1, g1, b1, r2, g2, b2)
	return W.Near(r1, r2, 1e-3) and W.Near(g1, g2, 1e-3) and W.Near(b1, b2, 1e-3)
end

-- EdgeIs(chrome, r, g, b) is true when the chrome's inner hairline is that colour.
local function EdgeIs(chrome, r, g, b)
	local er, eg, eb = chrome.rim[1]:GetVertexColor()
	return Near3(er, eg, eb, r, g, b)
end

-- ItemButton(B, opts) -> a stand-in item button: slot art, an icon, a hidden IconBorder and a highlight.
local function ItemButton(B, parent)
	local button = B.frame("Button", parent)
	button.slot = B.texture(button, "BACKGROUND")
	button.icon = B.texture(button)
	button.IconBorder = B.texture(button, "OVERLAY")
	button.IconBorder._testHides = true
	button.IconBorder:Hide()
	button.Count = B.text(button)
	button.IconOverlay = B.texture(button, "OVERLAY")
	return button
end

-- Item: Blizzard's slot art goes, the icon stays cropped, and a rim takes the quality colour Blizzard gives the IconBorder.
do
	local env, K, ns, B, kit = Started()
	local button = ItemButton(B)
	local snap = B.snapshot()
	local item = kit.Item(button, { window = "merchant" })
	assert(item and item.rim, "an item gets a KstyleUI rim")
	assert(button.slot:GetAlpha() == 0 and button.IconBorder:GetAlpha() == 0, "the slot art and Blizzard's border are hidden")
	assert(button.icon:GetAlpha() == 1, "the icon stays")
	assert(button.IconOverlay:GetAlpha() == 1, "Blizzard's information overlays stay")
	local late = button:CreateTexture(nil, "OVERLAY")
	B.add(late)
	S.Show(button)
	assert(late:GetAlpha() == 1, "an overlay Blizzard adds later, such as a crafting quality pip, stays")
	local crop = W.LastCall(button.icon, "SetTexCoord")
	assert(crop and W.Near(crop[1], 0.07), "the icon is cropped like the kit's icons")
	assert(item.rim:GetParent() == button, "the rim is KstyleUI's own child frame")
	assert(item.rim.color == nil, "no quality, no ring")
	assert(W.SameColor(item.rim.chrome.fill[5], K.Tokens.Color("buttonFill")), "the rim's tile is the near-black button body every square icon shares")
	assert(W.SameRGB(item.rim.chrome.rim[1], K.Tokens.Color("edgeInner")), "with the plain hairline until a quality colours it")

	local r, g, b = 0.64, 0.21, 0.93
	button.IconBorder:SetVertexColor(r, g, b)
	button.IconBorder:Show()
	local er, eg, eb = K.Theme.Brighten(r, g, b)
	assert(item.rim.color and Near3(item.rim.color[1], item.rim.color[2], item.rim.color[3], er, eg, eb), "the rim takes the quality colour, lifted for the glass")

	button.IconBorder:SetVertexColor(1, 1, 1)
	assert(item.rim.color == nil, "white and grey qualities get no ring")
	button.IconBorder:SetVertexColor(r, g, b)
	button.IconBorder:Hide()
	assert(item.rim.color == nil, "Blizzard hiding its border clears the ring")

	button.IconBorder:Show()
	button.IconBorder:SetVertexColor(r, g, b)
	assert(item.rim.color, "the ring is back")
	K.Options.Write("Skins", "merchant.qualityRims", false)
	assert(item.rim.color == nil, "the window's quality rims switch turns the ring off at once")
	K.Options.Write("Skins", "merchant.qualityRims", true)
	assert(item.rim.color, "and on again")

	button.IconBorder:SetVertexColor(env.Secret(0.5), env.Secret(0.5), env.Secret(0.5))
	assert(item.rim.color == nil, "a secret colour is never compared and gives no ring")

	button.IconBorder:SetVertexColor(r, g, b)
	W.Enter(button)
	W.Settle(env)
	assert(EdgeIs(item.rim.chrome, ns.Style.Accent()), "the edge turns to the accent under the mouse")
	W.Leave(button)
	W.Settle(env)
	assert(kit.Item(button) == item, "a second call returns the same item")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Item with an atlas icon, as the repair buttons: texture coordinates would index the whole atlas sheet, so the icon is not cropped.
do
	local env, _, _, B, kit = Started()
	local button = B.frame("Button")
	button.Icon = B.texture(button)
	button.Icon:SetAtlas("SpellIcon-256x256-RepairAll")
	local snap = B.snapshot()
	kit.Item(button)
	assert(button.Icon:GetAlpha() == 1, "the atlas icon stays")
	assert(W.LastCall(button.Icon, "SetTexCoord") == nil, "and keeps its atlas coordinates")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Item with its icon as the normal texture, as the send mail attachments: Blizzard's later icon stays visible.
do
	local env, _, _, B, kit = Started()
	local button = B.frame("Button")
	local slot = B.texture(button, "BACKGROUND")
	local normal
	function button:SetNormalTexture(asset)
		if not normal then
			normal = self:CreateTexture(nil, "ARTWORK")
		end
		normal:SetTexture(asset)
	end
	function button:GetNormalTexture()
		return normal
	end
	local snap = B.snapshot()
	kit.Item(button, { normal = true })
	assert(slot:GetAlpha() == 0, "the slot art is hidden")
	button:SetNormalTexture("Interface\\Icons\\Item")
	S.Show(button)
	assert(normal:GetAlpha() == 1, "the icon Blizzard sets later is never hidden")
	assert(W.LastCall(normal, "SetTexCoord"), "and it is cropped")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Dropdown: part A's shared dropdown, so every skinned window's dropdowns match: the box art and Blizzard's arrow go, and the Options chevron ends a raised tile (KSTY-60 item 18).
do
	local env, K, ns, B, kit = Started()
	local dropdown = B.frame("DropdownButton")
	dropdown.Background = B.texture(dropdown, "BACKGROUND")
	dropdown.Arrow = B.texture(dropdown, "OVERLAY")
	dropdown.Text = B.text(dropdown)
	local snap = B.snapshot()
	kit.Dropdown(dropdown)
	assert(dropdown.Background:GetAlpha() == 0 and dropdown.Arrow:GetAlpha() == 0, "the box art and Blizzard's arrow go")
	assert(ns.Parts.ChevronOf(dropdown), "the Options chevron ends the dropdown")
	assert(K.Skin.IsSkinned(dropdown, "Backdrop"), "a raised tile behind")
	assert(dropdown.Text:GetFont() == (ns.Style.Font("body")), "the text uses the module's font")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- SideTab: part A's shared side tab: the selected tab's icon rings in the accent.
do
	local env, _, ns, B, kit = Started()
	local frame = B.frame("Frame")
	frame.Background = B.texture(frame, "BACKGROUND")
	frame.Icon = B.texture(frame)
	frame.SelectedTexture = B.texture(frame, "OVERLAY")
	frame.SelectedTexture._testHides = true
	frame.SelectedTexture:Hide()
	function frame:SetChecked(checked)
		self.SelectedTexture:SetShown(checked)
	end
	local snap = B.snapshot()
	kit.SideTab(frame)
	local rim = ns.Parts.RimOf(frame)
	-- An unchosen tab's icon is quiet (0.6), so a column of tabs reads as tabs and not as a row of items; the
	-- chosen tab's icon is full.
	local idle = frame.Icon:GetAlpha()
	assert(frame.Background:GetAlpha() == 0 and idle > 0 and idle < 1, "the tab art goes, the icon stays, quiet until chosen")
	assert(rim and rim.color == nil, "an unselected tab has no ring")
	frame:SetChecked(true)
	local ar, ag, ab = ns.Style.Accent()
	assert(rim.color and Near3(rim.color[1], rim.color[2], rim.color[3], ar, ag, ab), "the selected tab rings in the accent")
	assert(frame.Icon:GetAlpha() == 1, "and its icon comes up to full")
	frame:SetChecked(false)
	assert(rim.color == nil and frame.Icon:GetAlpha() == idle)
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Arrow: page buttons get a chevron that points their way.
do
	local env, _, _, B, kit = Started()
	local prev, nextButton = B.frame("Button"), B.frame("Button")
	B.texture(prev)
	B.texture(nextButton)
	local snap = B.snapshot()
	local left, right = kit.Arrow(prev, "left"), kit.Arrow(nextButton, "right")
	assert(W.LastCall(left, "SetRotation")[1] < 0 and W.LastCall(right, "SetRotation")[1] > 0, "left and right chevrons")
	assert(kit.Arrow(prev, "left") == left, "a second call returns the same chevron")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Select and Hush: a list row loses only the named art, and its tile lights while Blizzard's selection shows.
do
	local env, _, ns, B, kit = Started()
	local row = B.frame("Button")
	row.Background = B.texture(row, "BACKGROUND")
	row.Selected = B.texture(row)
	row.Selected._testHides = true
	row.Selected:Hide()
	row.Icon = B.texture(row)
	local snap = B.snapshot()
	kit.Hush(row, row.Background, row.Selected)
	assert(row.Background:GetAlpha() == 0 and row.Selected:GetAlpha() == 0, "the named textures are hidden")
	assert(row.Icon:GetAlpha() == 1, "the rest stay")
	local tile = kit.Select(row, row.Selected)
	row.Selected:Show()
	assert(EdgeIs(tile.backdrop.chrome, ns.Style.Accent()), "Blizzard's selection lights the tile")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Rows: part A's shared row walker: each row a scroll box shows is skinned now, and rows a later update brings too.
do
	local env, _, _, B, kit = Started()
	local box = B.frame("Frame")
	local rows = { B.frame("Button", box), B.frame("Button", box) }
	function box:ForEachFrame(fn)
		for _, row in ipairs(rows) do
			fn(row)
		end
	end
	function box:Update() end
	local snap = B.snapshot()
	local count = {}
	assert(kit.Rows(box, function(row)
		count[row] = (count[row] or 0) + 1
	end))
	assert(count[rows[1]] == 1 and count[rows[2]] == 1, "the shown rows are skinned at once")
	rows[3] = B.frame("Button", box)
	box:Update()
	assert(count[rows[3]] == 1, "a new row is skinned on the next update")
	assert(kit.Rows(box, function() end), "a second call does not walk the rows again")
	box:Update()
	assert(count[rows[3]] == 2, "and the first walker keeps running")
	local plain = B.frame("Frame")
	assert(kit.Rows(plain, function() end) == false, "a frame with no rows is left alone")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- RankBar: a profession skill bar is drawn by a KstyleUI status bar that mirrors Blizzard's Update and the bar settings.
do
	local env, K, ns, B, kit = Started()
	local frame = B.frame("Frame")
	frame.Background = B.texture(frame)
	frame.Fill = B.texture(frame)
	frame.Border = B.texture(frame)
	frame.Rank = B.frame("Frame", frame)
	frame.Rank:SetFrameLevel(5)
	frame.Rank.Text = B.text(frame.Rank)
	function frame:Update(info)
		self.Rank.Text:SetText(info.skillLevel)
	end
	local snap = B.snapshot()
	local bar = kit.RankBar(frame)
	assert(frame.Fill:GetAlpha() == 0 and frame.Border:GetAlpha() == 0, "Blizzard's bar art is hidden")
	local fill = bar.fill
	assert(fill:GetParent() == frame and fill:GetFrameLevel() == 4, "a KstyleUI bar under Blizzard's rank text")
	frame:Update({ skillLevel = 150, maxSkillLevel = 300 })
	assert(select(2, fill:GetMinMaxValues()) == 300 and fill:GetValue() == 150, "the bar mirrors Blizzard's update")
	local secret = env.Secret(42)
	frame:Update({ skillLevel = secret, maxSkillLevel = 300 })
	assert(fill:GetValue() == secret, "a secret value reaches the engine untouched")
	assert(W.LastCall(fill:GetStatusBarTexture(), "SetTexture")[1] == ns.Style.BarTexture(), "the module's bar texture")
	K.Options.Write("Skins", "bars.fill", "right")
	assert(W.LastCall(fill, "SetReverseFill")[1] == true, "the fill direction setting reverses the bar")
	K.Options.Write("Skins", "bars.color", "custom")
	K.Options.Write("Skins", "bars.customColor", { r = 0.1, g = 0.2, b = 0.3 })
	local r, g, b = fill:GetStatusBarColor()
	assert(Near3(r, g, b, 0.1, 0.2, 0.3), "a custom bar colour")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Bar: a Blizzard status bar keeps its fill, loses its frame art and takes the module's bar look.
do
	local env, _, ns, B, kit = Started()
	local bar = B.frame("StatusBar")
	bar:SetStatusBarTexture("Interface\\Blizzard\\Bar")
	local fill = bar:GetStatusBarTexture()
	B.add(fill)
	local left = B.texture(bar)
	bar.rankText = B.text(bar)
	local snap = B.snapshot()
	kit.Bar(bar)
	assert(left:GetAlpha() == 0 and fill:GetAlpha() == 1, "the frame art goes, the fill stays")
	assert(W.LastCall(fill, "SetTexture")[1] == ns.Style.BarTexture(), "the module's bar texture")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- In combat a protected frame waits: the helper runs once combat ends.
do
	local env, _, _, B, kit = Started()
	local button = ItemButton(B)
	button.IsProtected = function()
		return true
	end
	env.SetCombat(true)
	assert(kit.Item(button) == nil, "nothing happens to a protected frame in combat")
	assert(button.slot:GetAlpha() == 1)
	env.SetCombat(false)
	assert(button.slot:GetAlpha() == 0, "the skin applies when combat ends")
	assert(S.Logged(env, "Item waits for combat to end"))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A missing frame is logged once and skipped.
do
	local env, _, _, _, kit = Started()
	for _, name in ipairs({ "Item", "Dropdown", "SideTab", "Arrow", "Square", "Select", "Inset", "MoneyBox", "InputScroll", "NumberBox", "RankBar", "Bar", "Rows", "Window", "Text" }) do
		kit[name](nil)
	end
	assert(S.Logged(env, "is missing on this client"), "a missing frame is logged")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The module's accent, not the interface accent: with a custom Skins accent, buttons, dropdowns, check boxes, tabs and scroll bars light in it.
do
	local env, K, ns, B, kit = Started()
	K.Options.Write("Skins", "accent.source", "custom")
	K.Options.Write("Skins", "accent.color", { r = 0.9, g = 0.1, b = 0.2 })
	local ar, ag, ab = ns.Style.Accent()
	assert(Near3(ar, ag, ab, 0.9, 0.1, 0.2))
	local button = B.frame("Button")
	B.texture(button)
	local label = B.text(button)
	button.GetFontString = function()
		return label
	end
	local dropdown = B.frame("DropdownButton")
	dropdown.Background = B.texture(dropdown)
	local check = B.frame("CheckButton")
	B.texture(check)
	local tab = B.frame("Button")
	tab.Text = B.text(tab)
	function tab:SetTabSelected() end
	local snap = B.snapshot()
	kit.Button(button)
	kit.Dropdown(dropdown)
	kit.CheckBox(check)
	kit.Tab(tab)
	assert(label:GetFont() == (ns.Style.Font("body")), "a button label takes the module's text settings")
	K.Options.Write("Skins", "text.size", 1.5)
	assert(FontSize(K, label, select(2, label:GetFont()), select(2, K.Tokens.Font("body")) * 1.5), "and follows a text size change")
	for _, frame in ipairs({ button }) do
		W.Enter(frame)
		W.Settle(env)
		assert(EdgeIs(K.Skin.Parts(frame).backdrop.chrome, 0.9, 0.1, 0.2), "the hover edge is the module's accent")
		W.Leave(frame)
		W.Settle(env)
	end
	check:SetChecked(true)
	local mr, mg, mb = K.Skin.Parts(check).mark:GetVertexColor()
	assert(Near3(mr, mg, mb, 0.9, 0.1, 0.2), "a check mark in the module's accent")
	tab:SetTabSelected(true)
	local ur, ug, ub = K.Skin.Parts(tab).underline:GetVertexColor()
	assert(Near3(ur, ug, ub, 0.9, 0.1, 0.2), "a tab underline in the module's accent")
	K.Options.Write("Skins", "accent.color", { r = 0.1, g = 0.8, b = 0.3 })
	ur, ug, ub = K.Skin.Parts(tab).underline:GetVertexColor()
	assert(Near3(ur, ug, ub, 0.1, 0.8, 0.3), "an accent change repaints at once")
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A button whose owner tracks its enabled state (parts.enabledState) paints from that state, not from IsEnabled: a row
-- known disabled shows the disabled colour whatever the flag reads, and a state the owner never learned paints no label
-- colour, so the client's state font shows (interrogate r5, V5).
do
	local _, K, ns, B, kit = Started()
	local button = B.frame("Button")
	B.texture(button)
	local label = B.text(button)
	button.GetFontString = function()
		return label
	end
	kit.Button(button, { hover = false })
	local parts = K.Skin.Parts(button)
	local dr, dg, db = K.Widgets.Rgba(ns.Style.BUTTON_TEXT_COLORS.disabled)
	assert(button:IsEnabled() == true, "positive control: the flag reads enabled")
	parts.enabledState = "disabled"
	parts:Paint()
	local r, g, b = label:GetTextColor()
	assert(Near3(r, g, b, dr, dg, db), "a row known disabled paints the disabled colour")
	parts.enabledState = "unknown"
	local painted = #W.Calls(label, "SetTextColor")
	parts:Paint()
	assert(#W.Calls(label, "SetTextColor") == painted, "a row whose state its owner never learned gets no label colour")
end

-- A skill bar skinned after Blizzard drew it starts at Blizzard's progress, not empty.
do
	local env, _, _, B, kit = Started()
	local frame = B.frame("Frame")
	frame.Fill = B.texture(frame)
	frame.ratio = 0.5
	local bar = kit.RankBar(frame)
	assert(bar.fill:GetValue() == 0.5, "the bar starts at the progress Blizzard already shows")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- EditBox: a tester saw typed money and craft amounts share a pixel with the box outline, as the mail To and Subject
-- boxes had. Blizzard's border art stood outside its boxes, so most set no text insets or a few units: the money boxes
-- none, with a 13 square coin 4 in from the right (MoneyInputFrame.xml:3 and :44-53), a popup's box 6, 6, 2, 2
-- (GameDialog.xml:242), the broadcast box none with its prompt on its left edge (Camelot/FriendsFrame.xml:509 and
-- :572), the craft amount spinner none at 31 wide for three digits (InputBoxTemplates.xml:276), and a search box 16, 20
-- for its icon and clear button (:248). Each pads its text as the kit's own text field does, keeps a wider inset and its
-- top and bottom, ends a money box's digits at its coin, and pads again after a UI scale change.
do
	local env, K, _, B, kit = Started()
	local function Box(width, height, left, right, top, bottom)
		local box = B.frame("EditBox")
		box:SetSize(width, height)
		B.texture(box, "BACKGROUND")
		if left then
			box:SetTextInsets(left, right, top, bottom)
		end
		return box
	end
	local money = Box(48, 20)
	money.texture = B.texture(money, "OVERLAY")
	money.texture:SetSize(13, 13)
	money.texture:SetPoint("RIGHT", money, "RIGHT", -4, 0)
	local popup = Box(130, 24, 6, 6, 2, 2)
	local broadcast = Box(256, 30)
	broadcast.PromptText = B.text(broadcast)
	broadcast.PromptText:SetPoint("LEFT", broadcast, "LEFT", 0, 0)
	local spinner = Box(31, 20)
	local search = Box(180, 20, 16, 20, 0, 0)
	local snap = B.snapshot()
	kit.MoneyBox(money)
	kit.EditBox(popup)
	kit.EditBox(broadcast)
	kit.NumberBox(spinner)
	kit.EditBox(search)
	local last
	for _, scale in ipairs({ 1, 0.9 }) do
		if scale ~= env.UIParent:GetScale() then
			env.UIParent:SetScale(scale)
			env.FireEvent("UI_SCALE_CHANGED")
			env.RunTimers()
		end
		local gap, gapRight = K.Widgets.EditBox(env.UIParent):GetTextInsets()
		assert(gap > 0 and gap == gapRight and gap ~= last, ("at UI scale %s the kit's field pads %s, not %s as before"):format(scale, tostring(gap), tostring(last)))
		last = gap
		local function Pads(box, why, right, top, bottom)
			local l, r, t, b = box:GetTextInsets()
			assert(l == gap and r == right and t == top and b == bottom, ("at UI scale %s %s: insets %s, %s, %s, %s, want %s, %s, %s, %s"):format(scale, why, l, r, t, b, gap, right, top, bottom))
		end
		Pads(money, "a money box pads its digits clear of the outline and ends them at its coin", 13 + 4, 0, 0)
		Pads(popup, "a popup's box pads to the gap and keeps Blizzard's top and bottom", gap, 2, 2)
		Pads(broadcast, "the broadcast box pads its text", gap, 0, 0)
		Pads(spinner, "the craft amount spinner pads its digits", gap, 0, 0)
		local point, anchor, from, x = broadcast.PromptText:GetPoint(1)
		assert(broadcast.PromptText:GetNumPoints() == 1 and point == "LEFT" and anchor == broadcast and from == "LEFT" and W.Near(x, gap, 1e-6), "the broadcast prompt starts where the typed text does, got " .. tostring(x))
		assert(W.Near(spinner:GetWidth(), 31 + 2 * gap, 1e-6), "the spinner keeps Blizzard's 31 units for its digits inside the gap, got " .. tostring(spinner:GetWidth()))
		local l, r, t, b = search:GetTextInsets()
		assert(l == 16 and r == 20 and t == 0 and b == 0, "a search box keeps the insets that clear its icon and clear button")
	end
	Check(B, snap)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- EditBox: typed amounts stay whole inside the padding, as the owner asked of narrow boxes such as copper and silver.
-- The money boxes and the craft spinner type in ChatFontNormal (MoneyInputFrame.xml:70, InputBoxTemplates.xml:276),
-- Arial Narrow 14 units high with a 1-unit shadow to the right on Latin-alphabet clients (Mainline/Fonts.xml:775-781),
-- whose digits all advance 0.4561 em (the font's hmtx table). A popup makes its money boxes follow the text size setting
-- (GameDialog.lua:280, MoneyInputFrame.lua:338): row, box, coin and font scale together (UserScaledElementTemplates.lua:53,
-- weight 1 in TextSizeManager.lua:119), from 0.8 up (TextSizeManager.lua:8), reaching each in no set order
-- (TextSizeManager.lua:134 walks them with pairs), so the test resizes the boxes before their coins and after. UI scale
-- 0.667 snaps the gap to the widest this stub's 1080-pixel screen reaches, about 8.53 units. The gold box takes seven
-- digits (MoneyInputFrame.xml:80); the owner chose to widen it by the room the padding takes, moving the boxes after
-- it, while silver and copper keep Blizzard's width for their two digits.
do
	local env, _, _, B, kit = Started()
	local DIGIT, SHADOW = 0.4561 * 14, 1
	local row = B.frame("Frame", env.UIParent)
	row:SetSize(176, 18)
	row:SetPoint("TOP", env.UIParent, "TOP", 0, -100)
	local boxes, previous = {}, nil
	for _, coin in ipairs({ { "gold", 70, 7 }, { "silver", 48, 2 }, { "copper", 48, 2 } }) do
		local box = B.frame("EditBox", row)
		box:SetSize(coin[2], 20)
		if previous then
			box:SetPoint("LEFT", previous, "RIGHT", 10, 0)
		else
			box:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
		end
		box.texture = B.texture(box, "OVERLAY")
		box.texture:SetSize(13, 13)
		box.texture:SetPoint("RIGHT", box, "RIGHT", -4, 0)
		row[coin[1]] = box
		boxes[#boxes + 1] = { name = coin[1], box = box, width = coin[2], digits = coin[3] }
		previous = box
	end
	for _, money in ipairs(boxes) do
		kit.MoneyBox(money.box)
	end
	local spinner = B.frame("EditBox")
	spinner:SetSize(31, 20)
	kit.NumberBox(spinner)
	local function Boxes(size)
		row:SetWidth(176 * size)
		for _, money in ipairs(boxes) do
			money.box:SetWidth(money.width * size)
		end
	end
	local function Coins(size)
		for _, money in ipairs(boxes) do
			money.box.texture:SetWidth(13 * size)
			money.box.texture:SetHeight(13 * size)
		end
	end
	local widest = 0
	for _, scale in ipairs({ 0.64, 0.667, 1, 1.15 }) do
		env.UIParent:SetScale(scale)
		env.FireEvent("UI_SCALE_CHANGED")
		env.RunTimers()
		for _, size in ipairs({ 0.8, 1, 1.5 }) do
			for _, order in ipairs({ "boxes before coins", "coins before boxes" }) do
				if order == "boxes before coins" then
					Boxes(size)
					Coins(size)
				else
					Coins(size)
					Boxes(size)
				end
				local at = ("at UI scale %s and text size %s, %s,"):format(scale, size, order)
				local gap = boxes[1].box:GetTextInsets()
				for _, money in ipairs(boxes) do
					local left, right = money.box:GetTextInsets()
					widest = math.max(widest, left)
					assert(W.Near(right, 13 * size + 4, 1e-6), ("%s the %s box keeps %s units clear of its resized coin, not %s"):format(at, money.name, 13 * size + 4, right))
					local width = money.width * size + (money.name == "gold" and gap or 0)
					assert(W.Near(money.box:GetWidth(), width, 1e-6), ("%s the %s box is %s wide, want %s"):format(at, money.name, money.box:GetWidth(), width))
					local room, text = money.box:GetWidth() - left - right, money.digits * DIGIT * size + SHADOW
					assert(room >= text, ("%s the %s box has %s units for %s digits needing %s"):format(at, money.name, room, money.digits, text))
				end
				assert(W.Near(row:GetWidth(), 176 * size + gap, 1e-6), ("%s the row widens with its gold box to %s, got %s"):format(at, 176 * size + gap, row:GetWidth()))
			end
		end
		local left, right = spinner:GetTextInsets()
		assert(spinner:GetWidth() - left - right >= 3 * DIGIT + SHADOW, ("at UI scale %s the craft spinner has room for three digits"):format(scale))
	end
	assert(widest > 8.5, "UI scale 0.667 reaches the widest gap, got " .. widest)
	-- Blizzard can set the very width the skin last gave a frame: at text size (70 + gap) / 70 it sets the gold box to
	-- 70 + gap, the width the skin widened it to at text size 1. That width is Blizzard's, so the gap goes on top again.
	Boxes(1)
	Coins(1)
	local gap = boxes[1].box:GetTextInsets()
	for _, case in ipairs({ { "gold box", boxes[1].box, 70 }, { "row", row, 176 } }) do
		local frame, base = case[2], case[3]
		assert(W.Near(frame:GetWidth(), base + gap, 1e-6), ("the %s starts widened to %s"):format(case[1], base + gap))
		frame:SetWidth(base + gap)
		assert(W.Near(frame:GetWidth(), base + 2 * gap, 1e-6), ("Blizzard sets the %s to %s, the skin's last width, and it widens to %s, got %s"):format(case[1], base + gap, base + 2 * gap, frame:GetWidth()))
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("skins part B kit ok")

-- Square: an icon button on the near-black button body, as every square icon.
do
	local _, K, _, B, kit = Started()
	local button = ItemButton(B)
	local square = kit.Square(button)
	assert(square and square.backdrop, "a square gets a backdrop")
	assert(W.SameColor(square.backdrop.chrome.fill[5], K.Tokens.Color("buttonFill")), "the square's body is the near-black button fill, not a raised tile")
	assert(button.icon:GetAlpha() == 1, "the icon stays")
end
