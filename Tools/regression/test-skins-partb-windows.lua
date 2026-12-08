-- test-skins-partb-windows.lua: the game menu, group finder, mail, merchant, trainer and professions skins register, wait for their window and restyle it without touching Blizzard's frames.
local S = dofile("Tools/regression/skins_env.lua")

local function FontSize(K, text, actual, requested)
	local factor = type(text.GetEffectiveScale) == "function" and K.Widgets.ScaleFactor(text) or 1
	local pixels = actual * factor / K.Scale.Pixel(1)
	return math.abs(actual - K.Widgets.FontSize(text, requested)) < 1e-8
		and math.abs(pixels - math.floor(pixels + 0.5)) < 1e-8
end
local W = S.W

local KEYS = { "gameMenu", "groupFinder", "mail", "merchant", "trainer", "professions" }
local ADDONS = {
	gameMenu = "Blizzard_GameMenu",
	groupFinder = "Blizzard_GroupFinder_VanillaStyle",
	mail = "Blizzard_MailFrame",
	merchant = "Blizzard_UIPanels_Game",
	trainer = "Blizzard_TrainerUI",
	professions = "Blizzard_Professions",
}
local FRAMES = {
	gameMenu = "GameMenuFrame",
	groupFinder = "LFGParentFrame",
	mail = "MailFrame",
	merchant = "MerchantFrame",
	trainer = "ClassTrainerFrame",
	professions = "ProfessionsFrame",
}

local HOOKED = {
	SetAlpha = true, SetVertexColor = true, SetColorTexture = true, Show = true, Hide = true, SetShown = true, SetChecked = true, SetFontObject = true, SetTextColor = true,
	SetNormalTexture = true, SetStatusBarColor = true, SetTabSelected = true, Update = true,
	SetText = true, SetFormattedText = true, SetWidth = true,
	SetNormalFontObject = true, SetHighlightFontObject = true, SetDisabledFontObject = true,
	AddButton = true, Layout = true, SetScript = true, Enable = true, Disable = true, SetEnabled = true,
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

-- Snapshot(B) records each stand-in's fields and how many calls it has had, so Check looks only at what came after.
local function Snapshot(B)
	local snap = {}
	for _, object in ipairs(B.made) do
		snap[object] = { fields = Fields(object), calls = #object._calls }
	end
	return snap
end

-- Check(B, snap): no field written onto a stand-in Blizzard object but a hooked method, and no SetScript, Hide or SetParent on one.
local function Check(B, snap)
	for _, object in ipairs(B.made) do
		local before = snap[object] or { fields = {}, calls = 0 }
		for k in pairs(Fields(object)) do
			assert(before.fields[k] or HOOKED[k], "a field was written onto a Blizzard object: " .. tostring(k))
		end
		for i = before.calls + 1, #object._calls do
			local call = object._calls[i]
			assert(call.method ~= "SetScript", "SetScript on a Blizzard object")
			assert(call.method ~= "Hide", "Hide on a Blizzard object")
			assert(call.method ~= "SetParent", "SetParent on a Blizzard object")
		end
	end
end

-- Stand-in pieces ------------------------------------------------------------------------------------

local P = {}

function P.Button(B, parent, name)
	local button = B.frame("Button", parent, name)
	B.texture(button, "BACKGROUND")
	local text = B.text(button)
	button.GetFontString = function()
		return text
	end
	return button
end

function P.Item(B, parent, name)
	local button = B.frame("Button", parent, name)
	button.slot = B.texture(button, "BACKGROUND")
	button.icon = B.texture(button)
	button.IconBorder = B.texture(button, "OVERLAY")
	return button
end

function P.Dropdown(B, parent)
	local dropdown = B.frame("DropdownButton", parent)
	dropdown.Background = B.texture(dropdown, "BACKGROUND")
	dropdown.Text = B.text(dropdown)
	return dropdown
end

function P.ScrollBar(B, parent)
	local bar = B.frame("EventFrame", parent)
	bar.Track = B.frame("Frame", bar)
	B.texture(bar.Track)
	bar.Track.Thumb = B.frame("Button", bar.Track)
	bar.Thumb = bar.Track.Thumb
	return bar
end

function P.EditBox(B, parent, name)
	local box = B.frame("EditBox", parent, name)
	B.texture(box)
	return box
end

function P.Check(B, parent, name)
	local check = B.frame("CheckButton", parent, name)
	B.texture(check)
	return check
end

function P.SideTab(B, parent)
	local tab = B.frame("Frame", parent)
	tab.Background = B.texture(tab, "BACKGROUND")
	tab.Icon = B.texture(tab)
	tab.SelectedTexture = B.texture(tab, "OVERLAY")
	function tab:SetChecked(checked)
		self.SelectedTexture:SetShown(checked)
	end
	return tab
end

function P.Inset(B, parent, name)
	local inset = B.frame("Frame", parent, name)
	inset.NineSlice = B.frame("Frame", inset)
	B.texture(inset.NineSlice)
	inset.Bg = B.texture(inset, "BACKGROUND")
	return inset
end

-- Window(B, name, opts) -> a stand-in PortraitFrameTemplate or ButtonFrameTemplate window.
function P.Window(B, name, parent)
	local frame = B.frame("Frame", parent, name)
	frame.NineSlice = B.frame("Frame", frame)
	B.texture(frame.NineSlice)
	frame.Bg = B.texture(frame, "BACKGROUND")
	frame.art = B.texture(frame)
	frame.TitleContainer = B.frame("Frame", frame)
	frame.TitleContainer.TitleText = B.text(frame.TitleContainer)
	frame.CloseButton = B.frame("Button", frame)
	B.texture(frame.CloseButton)
	frame.Inset = P.Inset(B, frame)
	frame:Hide()
	return frame
end

function P.ScrollBox(B, parent, rows)
	local box = B.frame("Frame", parent)
	function box:ForEachFrame(fn)
		for _, row in ipairs(rows) do
			fn(row)
		end
	end
	function box:Update() end
	return box
end

function P.RankBar(B, parent)
	local bar = B.frame("Frame", parent)
	bar.Background = B.texture(bar)
	bar.Fill = B.texture(bar)
	bar.Border = B.texture(bar)
	bar.Rank = B.frame("Frame", bar)
	bar.Rank.Text = B.text(bar.Rank)
	function bar:Update(info)
		self.Rank.Text:SetText(info.skillLevel)
	end
	return bar
end

-- Run(key, build) -> env, K, ns, B, frames: the module running, the stand-ins built, the addon loaded and
-- the window shown, so its skin has applied. build(B, env) returns a table of named stand-ins.
local function Run(key, build)
	local env, K, ns = S.New()
	K.Modules.Enable("Skins")
	local B = S.Blizzard(env)
	local made = build(B, env)
	local snap = Snapshot(B)
	S.LoadAddOn(env, ADDONS[key])
	S.Show(env[FRAMES[key]])
	assert(ns.Skins.IsApplied(key), key .. " applies on its window's first show")
	assert(S.Logged(env, key .. ": applied"), key .. " logs that it applied")
	Check(B, snap)
	assert(#env._errors == 0, key .. ": " .. tostring(env._errors[1]))
	return env, K, ns, B, made
end

local function Hidden(region)
	return region:GetAlpha() == 0
end

local function Skinned(K, frame, kind)
	return K.Skin.IsSkinned(frame, kind)
end

-- Registration ----------------------------------------------------------------------------------------

do
	local env, K, ns = S.New()
	local keys = {}
	for _, def in ipairs(ns.Skins.List()) do
		keys[#keys + 1] = def.key
	end
	local found = 0
	for _, key in ipairs(keys) do
		if key == KEYS[found + 1] then
			found = found + 1
		end
	end
	assert(found == #KEYS, "part B's skins register in Skins.xml order: " .. table.concat(KEYS, ", "))
	for _, key in ipairs(KEYS) do
		local def = ns.Skins.Get(key)
		assert(def.addon == ADDONS[key] and def.frame == FRAMES[key], key .. " waits for " .. ADDONS[key] .. " and " .. FRAMES[key])
		assert(#def.help < 100, key .. ": help under 100 characters")
		assert(K.Options.Row("Skins", key .. ".enabled"), key .. " has a switch")
	end
	for _, key in ipairs({ "mail", "merchant", "professions" }) do
		local row = K.Options.Row("Skins", key .. ".qualityRims")
		assert(row and row.type == "toggle", key .. " has a quality rims switch")
		assert(K.Store.Defaults("Skins")[key].qualityRims == true, "quality rims are on by default")
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A window left untouched until it shows, and a window with no parts still applies -----------------------

do
	local env, K, ns = S.New()
	K.Modules.Enable("Skins")
	for _, key in ipairs(KEYS) do
		local B = S.Blizzard(env)
		local frame = B.frame("Frame", nil, FRAMES[key])
		frame:Hide()
		S.LoadAddOn(env, ADDONS[key])
		assert(not ns.Skins.IsApplied(key), key .. " waits for its window to show")
		S.Show(frame)
		assert(ns.Skins.IsApplied(key), key .. " applies to a bare window")
	end
	assert(S.Logged(env, "is missing on this client"), "missing parts are logged")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Game menu --------------------------------------------------------------------------------------------

do
	local env, K, ns, _, made = Run("gameMenu", function(B)
		local menu = B.frame("Frame", nil, "GameMenuFrame")
		menu.Border = B.frame("Frame", menu)
		local border = B.texture(menu.Border)
		menu.Header = B.frame("Frame", menu)
		local headerArt = B.texture(menu.Header)
		menu.Header.Text = B.text(menu.Header)
		local buttons = { P.Button(B, menu), P.Button(B, menu) }
		menu.buttonPool = {
			EnumerateActive = function()
				local i = 0
				return function()
					i = i + 1
					return buttons[i]
				end
			end,
		}
		-- InitButtons adds each button again, and AddButton clears its OnEnter and OnLeave (MainMenuFrameTemplates.lua:56-57).
		function menu.InitButtons()
			for _, button in ipairs(buttons) do
				button:SetScript("OnEnter", nil)
				button:SetScript("OnLeave", nil)
			end
		end
		menu:Hide()
		return { menu = menu, border = border, headerArt = headerArt, buttons = buttons }
	end)
	assert(Hidden(made.border) and Hidden(made.headerArt), "the dialog border and header art are hidden")
	assert(Skinned(K, made.menu, "Backdrop"), "a glass panel behind the menu")
	local menuChrome = K.Skin.Parts(made.menu).backdrop.chrome
	assert(menuChrome.shapeName == "window" and menuChrome.fillName == "surface" and menuChrome.shadowOn, "the menu is window-grade glass with a shadow, as every Blizzard window")
	assert(made.menu.Header.Text:GetFont() == (ns.Style.Font("caps")), "the title takes the module's caps font")
	for _, button in ipairs(made.buttons) do
		assert(Skinned(K, button, "Button"), "each menu button is a KstyleUI tile")
	end
	local button = made.buttons[1]
	made.menu:InitButtons()
	W.Enter(button)
	W.Settle(env)
	assert((K.Skin.Parts(button).hoverT or 0) == 1, "hover still works after Blizzard rebuilds the menu")
	W.Leave(button)
	W.Settle(env)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Group finder -----------------------------------------------------------------------------------------

do
	local _, K, ns, _, made = Run("groupFinder", function(B, env)
		local parent = B.frame("Frame", nil, "LFGParentFrame")
		parent:Hide()
		P.Button(B, parent, "LFGParentFrameCloseButton")
		parent.Tab1, parent.Tab2, parent.Tab3 = P.Button(B, parent, "LFGParentFrameTab1"), P.Button(B, parent, "LFGParentFrameTab2"), P.Button(B, parent, "LFGParentFrameTab3")
		parent.numTabs = 2
		parent.ListingTab, parent.BrowsingTab, parent.WhoListingTab = P.SideTab(B, parent), P.SideTab(B, parent), P.SideTab(B, parent)
		local listing = P.Window(B, "LFGListingFrame", parent)
		listing.BackButton, listing.PostButton = P.Button(B, listing), P.Button(B, listing)
		listing.ActivityView = B.frame("Frame", listing)
		local view = listing.ActivityView
		view.BarTop = B.texture(view)
		view.PlayStyleDropdown = P.Dropdown(B, view)
		view.ScrollBar = P.ScrollBar(B, view)
		view.Comment = B.frame("ScrollFrame", view)
		B.texture(view.Comment)
		view.Comment.ScrollBar = P.ScrollBar(B, view.Comment)
		local browse = P.Window(B, "LFGBrowseFrame", parent)
		browse.CategoryDropdown = P.Dropdown(B, browse)
		browse.RefreshButton = B.frame("Button", browse)
		browse.RefreshButton.Icon = B.texture(browse.RefreshButton)
		local row = B.frame("Button", browse)
		row.ResultBG = B.texture(row)
		row.Selected = B.texture(row)
		row.Name = B.text(row)
		browse.ScrollBox = P.ScrollBox(B, browse, { row })
		browse.ScrollBar = P.ScrollBar(B, browse)
		local who = P.Window(B, "LFGWhoListFrame", parent)
		who.EditBox = P.EditBox(B, who)
		who.FilterDropdown = P.Dropdown(B, who)
		env.LFGVanillaTestRow = row
		return { parent = parent, listing = listing, browse = browse, who = who, row = row }
	end)
	assert(Skinned(K, made.listing, "Window") and Skinned(K, made.browse, "Window") and Skinned(K, made.who, "Window"), "each page is a glass window")
	assert(Skinned(K, made.parent.Tab1, "Tab") and Skinned(K, made.parent.Tab3, "Tab"), "the bottom tabs get the accent underline")
	local strip = K.Skin.Parts(made.parent).strip
	assert(strip and strip.chrome.fillName == "buttonFill", "the bottom tabs sit on the button-body strip, as every window's")
	assert(ns.Parts.RimOf(made.parent.ListingTab) and Hidden(made.parent.ListingTab.Background), "the side tabs get the shared rimmed side tab")
	assert(Skinned(K, made.listing.BackButton, "Button") and Skinned(K, made.listing.ActivityView.ScrollBar, "ScrollBar"))
	assert(Hidden(made.listing.ActivityView.BarTop), "the activity view's art is hidden")
	assert(Skinned(K, made.listing.ActivityView.Comment, "Backdrop"), "the comment box is a tile")
	assert(K.Skin.Parts(made.listing.ActivityView.Comment).backdrop.chrome.fillName == "buttonFill", "on the dark button body, as every text input")
	assert(Hidden(made.row.ResultBG) and Hidden(made.row.Selected), "a result row loses Blizzard's bars")
	assert(Skinned(K, made.row, "Backdrop"), "and becomes a tile")
	assert(K.Skin.Parts(made.row).backdrop.chrome.fillName == "surface", "on the glass surface, as every list row")
	assert(Skinned(K, made.who.EditBox, "EditBox"), "the who search box is skinned")
	assert(Skinned(K, made.browse.RefreshButton, "Backdrop") and not Hidden(made.browse.RefreshButton.Icon), "the refresh button keeps its icon")
end

-- Mail -------------------------------------------------------------------------------------------------

do
	local env, K, ns, _, made = Run("mail", function(B, env)
		local mail = P.Window(B, "MailFrame")
		mail.numTabs = 2
		P.Button(B, mail, "MailFrameTab1")
		P.Button(B, mail, "MailFrameTab2")
		local inbox = B.frame("Frame", mail, "InboxFrame")
		local inboxBg = B.texture(inbox)
		inbox.PrevPageButton, inbox.NextPageButton = P.Button(B, inbox), P.Button(B, inbox)
		inbox.OpenAllMail = P.Button(B, inbox)
		local mailItem = B.frame("Frame", inbox, "MailItem1")
		B.texture(mailItem)
		mailItem.Button = P.Item(B, mailItem, "MailItem1Button")
		local cod = B.texture(mailItem.Button)
		env.MailItem1ButtonCODBackground = cod
		local send = B.frame("Frame", mail, "SendMailFrame")
		local bar = B.texture(send)
		local coin = B.texture(send)
		env.SendMailErrorCoin = coin
		P.EditBox(B, send, "SendMailNameEditBox")
		P.EditBox(B, send, "SendMailSubjectEditBox")
		-- MailFrame.xml:563-583: the compose body box draws in MailTextFontNormal, which GameFontStyles.xml:102
		-- inks 0.18, 0.12, 0.06 for the parchment the skin hides.
		local scroll = B.frame("ScrollFrame", send, "SendMailScrollFrame")
		local compose = B.frame("EditBox", B.frame("Frame", scroll, "SendMailScrollChildFrame"), "SendMailBodyEditBox")
		compose:SetTextColor(0.18, 0.12, 0.06)
		-- MailFrame.xml:759-774 and MoneyInputFrame.xml:73-126: the money row, 176 by 18, holds gold 70 by 20 at its top
		-- left and silver and copper 48 by 20, each 10 past the one before, so copper ends 10 past the row; the send
		-- money switch, 16 square (CheckButtonTemplates.xml:4-10), sits 20 past the row. MoneyInputFrame.xml:44-53: each
		-- coin, 13 square, 4 in from its box's right.
		local money = B.frame("Frame", send, "SendMailMoney")
		money:SetSize(176, 18)
		money:SetPoint("BOTTOMLEFT", env.UIParent, "BOTTOMLEFT", 20, 20)
		local previous
		for _, key in ipairs({ "gold", "silver", "copper" }) do
			local box = P.EditBox(B, money)
			box:SetSize(key == "gold" and 70 or 48, 20)
			if previous then
				box:SetPoint("LEFT", previous, "RIGHT", 10, 0)
			else
				box:SetPoint("TOPLEFT", money, "TOPLEFT", 0, 0)
			end
			box.texture = B.texture(box)
			box.texture:SetSize(13, 13)
			box.texture:SetPoint("RIGHT", box, "RIGHT", -4, 0)
			money[key] = box
			previous = box
		end
		local switch = P.Check(B, send, "SendMailSendMoneyButton")
		switch:SetSize(16, 16)
		switch:SetPoint("TOPLEFT", money, "TOPRIGHT", 20, 12)
		P.Check(B, send, "SendMailCODButton")
		P.Button(B, send, "SendMailMailButton")
		P.Inset(B, send, "SendMailMoneyInset")
		local letter = P.Window(B, "OpenMailFrame")
		P.Item(B, letter, "OpenMailAttachmentButton1")
		P.Button(B, letter, "OpenMailReplyButton")
		-- The letter's body is a SimpleHTML (MailFrame.xml:1010): its font, colour and justification calls name the
		-- text type first.
		local body = B.frame("SimpleHTML", letter, "OpenMailBodyText")
		return { mail = mail, inboxBg = inboxBg, mailItem = mailItem, cod = cod, bar = bar, coin = coin, money = money, letter = letter, body = body, scroll = scroll, compose = compose, send = send }
	end)
	local font = W.LastCall(made.body, "SetFont")
	assert(font and font[1] == "H3" and font[2] == ns.Style.Font("body"), "the body's SetFont names the text type, then the body face: " .. tostring(font and font[1]))
	assert(font[3] == K.Widgets.FontSize(made.body, 13), "mail's native HTML body uses the shared thirteen-unit reading size")
	local calls = {}
	for _, call in ipairs(made.body._calls) do
		if call.method == "SetJustifyH" then
			calls[call.args[1]] = call.args[2]
		end
	end
	assert(calls.P == "LEFT" and calls.H1 == "LEFT", "every text type of the body reads LEFT")
	K.Options.Write("Skins", "text.size", 1.5)
	font = W.LastCall(made.body, "SetFont")
	assert(FontSize(K, made.body, font[3], 13 * K.Theme.FontScale() * ns.Style.Setting("text", "size")), "a text size change preserves the mail body's reading size, got " .. tostring(font[3]))
	-- A tester found the compose text hard to read: it must meet 4.5:1 on its box over a black or a white world.
	local fill = K.Skin.Parts(made.scroll).backdrop.chrome.fillName
	local ink = K.Widgets.InkLuminance(made.compose:GetTextColor())
	local surface, box = { K.Tokens.Color("surface") }, { K.Tokens.Color(fill) }
	for _, world in ipairs({ 0, 1 }) do
		local back = {}
		for i = 1, 3 do
			local glass = surface[i] * surface[4] + world * (1 - surface[4])
			back[i] = box[i] * box[4] + glass * (1 - box[4])
		end
		local under = K.Widgets.InkLuminance(back[1], back[2], back[3])
		local ratio = (math.max(ink, under) + 0.05) / (math.min(ink, under) + 0.05)
		assert(ratio >= 4.5, ("the compose body text reads at %.2f:1 on the send form's %s box over world %d; body text needs 4.5:1"):format(ratio, fill, world))
	end
	-- The owner chose to brighten the compose text and keep Blizzard's font, so drafts wrap as before.
	assert(W.LastCall(made.compose, "SetFont") == nil and W.LastCall(made.compose, "SetFontObject") == nil, "the compose box keeps its own font")
	assert(Skinned(K, made.mail, "Window") and Skinned(K, made.letter, "Window"), "the mailbox and open letters are glass windows")
	assert(Skinned(K, made.mail, "Tabs"), "the inbox and send tabs are skinned")
	assert(Hidden(made.inboxBg) and Hidden(made.bar), "the inbox paper and the send form's bars are hidden")
	assert(not Hidden(made.coin), "the send form's error coin stays")
	local item = K.Safe.Side(made.mailItem.Button).partBItem
	assert(item and item.window == "mail", "inbox items get rims that follow the mail switch")
	assert(not Hidden(made.cod), "the cash on delivery tint stays on inbox items")
	assert(not Hidden(made.money.gold.texture) and Skinned(K, made.money.gold, "EditBox"), "money boxes keep their coin")
	assert(Skinned(K, env.SendMailCODButton, "CheckBox"), "the cash on delivery switch is a KstyleUI check box")
	assert(Skinned(K, env.SendMailNameEditBox, "EditBox") and Skinned(K, env.SendMailMailButton, "Button"))
	-- A tester saw the To and Subject letters share a pixel with the box outline, then the money amounts: Blizzard's
	-- boxes set no text insets (MailFrame.xml:593 and :681, MoneyInputFrame.xml:3), as its border art stood outside
	-- them. Each pads its text as the kit's own text field does; the gold box ends its digits at its coin.
	local field = K.Widgets.EditBox(made.send)
	local padLeft, padRight = field:GetTextInsets()
	assert(type(padLeft) == "number" and padLeft > 0, "the kit's text field pads its text")
	for _, case in ipairs({ { "To", env.SendMailNameEditBox, padRight }, { "Subject", env.SendMailSubjectEditBox, padRight }, { "gold", made.money.gold, 13 + 4 } }) do
		local left, right, top, bottom = case[2]:GetTextInsets()
		assert(left == padLeft and right == case[3] and top == 0 and bottom == 0, ("the %s box pads its text %s, %s, want %s, %s"):format(case[1], tostring(left), tostring(right), tostring(padLeft), tostring(case[3])))
	end
	-- The owner chose to widen the gold box by the room its padding takes, so it shows the seven digits it accepts
	-- (MoneyInputFrame.xml:80), and let the controls beside it move. The row widens with it, so the send money switch
	-- keeps Blizzard's 10 units clear of the copper box.
	local money = made.money
	assert(money.gold:GetWidth() == 70 + padLeft and money.silver:GetWidth() == 48 and money.copper:GetWidth() == 48, ("the gold box widens by the gap to %s and silver and copper stay 48, got %s, %s, %s"):format(70 + padLeft, money.gold:GetWidth(), money.silver:GetWidth(), money.copper:GetWidth()))
	local clear = env.SendMailSendMoneyButton:GetLeft() - money.copper:GetRight()
	assert(W.Near(clear, 10, 1e-6), "the send money switch stays 10 clear of the copper box, got " .. tostring(clear))
	assert(K.Safe.Side(env.OpenMailAttachmentButton1).partBItem, "an open letter's attachments get rims")
	assert(Skinned(K, env.OpenMailReplyButton, "Button"))
	assert(ns.Skins.IsApplied("mail"))
end

-- Merchant ---------------------------------------------------------------------------------------------

do
	local env, K, ns, _, made = Run("merchant", function(B, env)
		local merchant = P.Window(B, "MerchantFrame")
		merchant.selectedTab = 1
		env.MerchantFrame_UpdateMerchantInfo = function() end
		env.MerchantFrame_UpdateBuybackInfo = function() end
		merchant.FilterDropdown = P.Dropdown(B, merchant)
		local slots = {}
		for i = 1, 3 do
			local slot = B.frame("Frame", merchant, "MerchantItem" .. i)
			slot.SlotTexture = B.texture(slot)
			slot.ItemButton = P.Item(B, slot)
			slot.Name = B.text(slot)
			slot.Name:SetPoint("LEFT", slot.SlotTexture, "RIGHT", -5, 7)
			local money = B.frame("Frame", slot, "MerchantItem" .. i .. "MoneyFrame")
			money.GoldButton = B.frame("Button", money)
			money.GoldButton.Text = B.text(money.GoldButton)
			money:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", 46, 4)
			slots[i] = slot
		end
		local buyback = B.frame("Frame", merchant, "MerchantBuyBackItem")
		buyback.ItemButton = P.Item(B, buyback)
		local repair = B.frame("Button", merchant, "MerchantRepairAllButton")
		repair.slot = B.texture(repair)
		repair.Icon = B.texture(repair)
		local prev = P.Button(B, merchant, "MerchantPrevPageButton")
		P.Inset(B, merchant, "MerchantMoneyInset")
		return { merchant = merchant, slots = slots, buyback = buyback, repair = repair, prev = prev }
	end)
	for _, slot in ipairs(made.slots) do
		assert(Hidden(slot.SlotTexture) and Skinned(K, slot, "Backdrop"), "each item row is a tile")
		assert(K.Skin.Parts(slot).backdrop.chrome.fillName == "surface", "on the glass surface, as every list row; the icon alone sits on the button body")
		assert(K.Safe.Side(slot.ItemButton).partBItem, "each item gets a rim")
		-- The item name stops a gap short of the tile's right edge instead of running to it (Blizzard sizes
		-- the name 100 wide from the icon; the skin's body face is wider than its small font).
		local right
		for _, point in ipairs(slot.Name._points) do
			if point[1] == "RIGHT" and point[2] == slot then
				right = point
			end
		end
		assert(right, "the name has a right anchor on its tile")
		assert(right[4] <= -K.Tokens.Size("gapMedium"), "a gap in from the tile's edge, got " .. tostring(right[4]))
		local money = env[slot:GetName() .. "MoneyFrame"]
		assert(W.LastCall(slot.Name, "SetWordWrap")[1] == true and W.LastCall(slot.Name, "SetSpacing")[1] == 0, "a long name wraps to its second line at its natural line pitch, not the metrics' 16-unit pitch, so two lines and the price fit the 44-unit tile without touching or truncating (polish audit B #34)")
		assert(select(2, money.GoldButton.Text:GetFont()) == K.Widgets.FontSize(money.GoldButton.Text, 12), "native coin amounts use secondary text without a MoneyFrame parentKey")
		local point, parent, _, _, y = money:GetPoint(1)
		assert(point == "BOTTOMLEFT" and parent == slot and math.abs(y) < 0.5, "native prices clear two-line item names")
	end
	assert(K.Safe.Side(made.buyback.ItemButton).partBItem, "the buyback item too")
	assert(Hidden(made.repair.slot) and not Hidden(made.repair.Icon), "the repair button keeps its icon on a tile")
	assert(K.Safe.Side(made.prev).partBArrow, "the page buttons get chevrons")
	assert(Skinned(K, made.merchant.FilterDropdown, "Backdrop"), "the filter is the shared KstyleUI dropdown")
	local title = made.merchant.TitleContainer.TitleText
	assert(title:GetFont() == ns.Style.Font("names"), "the merchant title is the NPC's name")
	made.merchant.selectedTab = 2
	env.MerchantFrame_UpdateBuybackInfo()
	assert(title:GetFont() == ns.Style.Font("caps"), "the buyback title is a window caption, not an NPC name")
	made.merchant.selectedTab = 1
	env.MerchantFrame_UpdateMerchantInfo()
	assert(title:GetFont() == ns.Style.Font("names"), "returning to the merchant restores the name role")
	ns.Style.RestyleAll()
	assert(title:GetFont() == ns.Style.Font("names"), "the merchant's name role survives restyles")
	for _, set in ipairs({ "Folio", "Lumen" }) do
		K.Theme.SetTypeSet(set)
		ns.Style.RestyleAll()
		for _, slot in ipairs(made.slots) do
			local path, actual = slot.Name:GetFont()
			local size = K.Tokens.Size("caption") * K.Theme.FontScale() * ns.Style.Setting("text", "size")
			assert(path == ns.Style.Font("caption"), "merchant names take the caption face")
			assert(math.abs(actual - K.Widgets.FontSize(slot.Name, size, true)) < 0.00001, "merchant names take the shared caption size in both type sets, so two lines and the price fit the tile")
		end
	end
end

-- Trainer ----------------------------------------------------------------------------------------------

do
	local env, K, ns, _, made = Run("trainer", function(B, env)
		local trainer = P.Window(B, "ClassTrainerFrame")
		local bar = B.frame("StatusBar", trainer, "ClassTrainerStatusBar")
		bar:SetStatusBarTexture("Interface\\Blizzard\\Bar")
		B.add(bar:GetStatusBarTexture())
		local barArt = B.texture(bar)
		bar.rankText = B.text(bar)
		bar.rankText:SetText("186 / 300")
		trainer.FilterDropdown = P.Dropdown(B, trainer)
		trainer.TrainButton = P.Button(B, trainer)
		trainer.ScrollBar = P.ScrollBar(B, trainer)
		local skill = B.frame("Button", trainer)
		skill.icon = B.texture(skill)
		skill.selectedTex = B.texture(skill)
		local category = B.frame("Button", trainer)
		category.LeftPiece = B.texture(category)
		category.Label = B.text(category)
		trainer.ScrollBox = P.ScrollBox(B, trainer, { skill, category })
		local train = P.Button(B, trainer, "ClassTrainerTrainButton")
		trainer.TrainButton = train
		env.ClassTrainerFrame_InitCategoryButton = function(row)
			row._scripts.OnEnter, row._scripts.OnLeave = nil, nil
		end
		env.ClassTrainerFrame_SetTrainButtonEnabled = function()
			train._scripts.OnEnter, train._scripts.OnLeave = nil, nil
		end
		env.ClassTrainerFrame_Update = function() end
		return { trainer = trainer, bar = bar, barArt = barArt, skill = skill, category = category, train = train }
	end)
	assert(Skinned(K, made.trainer, "Window"))
	assert(made.trainer.TitleContainer.TitleText:GetFont() == ns.Style.Font("names"), "the trainer title is the NPC or pet's name")
	assert(Hidden(made.barArt) and not Hidden(made.bar:GetStatusBarTexture()), "the skill bar keeps its fill and loses its frame")
	assert(W.LastCall(made.bar:GetStatusBarTexture(), "SetTexture")[1] == ns.Style.BarTexture(), "the skill bar takes the module's bar texture")
	-- A client without the trainer skill-line API, or one that answers nothing, labels the bar "Skill"; Blizzard's
	-- list update refreshes the label from the first service's skill line.
	local bar = K.Safe.Side(made.bar).partBBar
	assert(bar and bar.label and bar.label:GetText() == "Skill", "the bar's label falls back to Skill, got " .. tostring(bar.label:GetText()))
	assert(W.Near(made.bar:GetHeight(), K.Widgets.Snap(made.bar, 6)), "trainer fills are six units tall")
	assert(select(3, bar.label:GetPoint(1)) == "TOPLEFT", "the skill caption sits above its fill")
	env.GetNumTrainerServices = function()
		return 1
	end
	env.GetTrainerServiceSkillLine = function()
		return "Blacksmithing"
	end
	env.ClassTrainerFrame_Update()
	assert(bar.label:GetText() == "Blacksmithing", "the update hook relabels the bar, got " .. tostring(bar.label:GetText()))
	-- Forever's bar is 130 units wide (Blizzard_TrainerUI.xml:168), and the rank reads beside it (KSTY-60 item 26),
	-- so the skill line has the bar to itself: the longest line fits, and one too long for the bar hides rather than
	-- truncate. The kit fonts' real advances measure the texts.
	env._textWidth = dofile("Tools/regression/databars_env.lua").TextWidth
	made.bar:SetWidth(130)
	env.GetTrainerServiceSkillLine = function()
		return "Two-Handed Swords"
	end
	env.ClassTrainerFrame_Update()
	assert(bar.label:IsShown(), "the longest skill line fits the bar once the rank stands beside it")
	env.GetTrainerServiceSkillLine = function()
		return "Two-Handed Swords and Polearms"
	end
	env.ClassTrainerFrame_Update()
	assert(not bar.label:IsShown(), "a skill line too long for the bar hides instead of truncating")
	env.GetTrainerServiceSkillLine = function()
		return "Mining"
	end
	env.ClassTrainerFrame_Update()
	assert(bar.label:IsShown() and bar.label:GetText() == "Mining", "a short one shows")
	local ar, ag, ab = ns.Style.Accent()
	local er, eg, eb = ns.Style.BarColor(ar, ag, ab, 1)
	local r, g, b = made.bar:GetStatusBarColor()
	assert(W.Near(r, er) and W.Near(g, eg) and W.Near(b, eb), "the skill bar fills with the accent")
	assert(Hidden(made.skill.selectedTex) and not Hidden(made.skill.icon) and K.Safe.Side(made.skill).partBSelect, "skill rows become tiles that light when selected")
	assert(Hidden(made.category.LeftPiece) and made.category.Label:GetFont() == (ns.Style.Font("body")), "category rows lose the header art")
	assert(Skinned(K, made.trainer.TrainButton, "Button"))
	env.ClassTrainerFrame_InitCategoryButton(made.category)
	W.Enter(made.category)
	W.Settle(env)
	assert(K.Safe.Side(made.category).partBSelect.hoverT == 1, "a category row Blizzard reinitialises still lights under the mouse")
	assert(made.category.Label:GetFont() == (ns.Style.Font("body")), "and keeps the module's font after Blizzard's hover font")
	W.Leave(made.category)
	env.ClassTrainerFrame_SetTrainButtonEnabled(true)
	W.Enter(made.train)
	W.Settle(env)
	assert(K.Skin.Parts(made.train).hoverT == 1, "the train button keeps its hover after Blizzard resets its scripts")
	W.Leave(made.train)
	W.Settle(env)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- Professions ------------------------------------------------------------------------------------------

do
	local env, K, ns, _, made = Run("professions", function(B)
		local frame = P.Window(B, "ProfessionsFrame")
		frame.ProfessionsOverviewTab = P.SideTab(B, frame)
		frame.rightProfessionTabs = { P.SideTab(B, frame) }
		local page = B.frame("Frame", frame)
		frame.CraftingPage = page
		page.art = B.texture(page)
		local list = B.frame("Frame", page)
		page.RecipeList = list
		list.Background = B.texture(list)
		list.SearchBox = P.EditBox(B, list)
		list.FilterDropdown = P.Dropdown(B, list)
		list.ScrollBar = P.ScrollBar(B, list)
		page.SchematicForm = B.frame("Frame", page)
		page.SchematicForm.Background = B.texture(page.SchematicForm)
		page.RankBar = P.RankBar(B, page)
		-- Blizzard_ProfessionsCrafting.xml:203: the craft amount box is a NumericInputSpinnerTemplate, 31 by 20 with no
		-- text insets (InputBoxTemplates.xml:276).
		page.CreateMultipleInputBox = P.EditBox(B, page)
		page.CreateMultipleInputBox:SetSize(31, 20)
		page.CreateMultipleInputBox.IncrementButton = P.Button(B, page.CreateMultipleInputBox)
		page.CreateButton, page.CreateAllButton = P.Button(B, page), P.Button(B, page)
		page.Prof0ToolSlot = P.Item(B, page)
		frame.BookPage = B.frame("Frame", frame)
		frame.BookPage.ProfessionsContentFrame = B.frame("Frame", frame.BookPage)
		local card = B.frame("Frame", frame.BookPage.ProfessionsContentFrame)
		frame.BookPage.ProfessionsContentFrame.PrimaryProfession1 = card
		card.StatusBar = P.RankBar(B, card)
		local spell = B.frame("CheckButton", card)
		spell.IconTexture = B.texture(spell)
		spell.IconBorder = B.texture(spell)
		card.spellButtons = { spell }
		return { frame = frame, page = page, list = list, card = card, spell = spell }
	end)
	assert(Skinned(K, made.frame, "Window"))
	assert(ns.Parts.RimOf(made.frame.ProfessionsOverviewTab) and ns.Parts.RimOf(made.frame.rightProfessionTabs[1]), "the side tabs get the shared rimmed side tab")
	assert(Hidden(made.page.art) and Hidden(made.list.Background), "the page and recipe list art is hidden")
	assert(Skinned(K, made.list, "Backdrop") and Skinned(K, made.list.SearchBox, "EditBox"), "the recipe list is a glass tile with a KstyleUI search box")
	assert(K.Skin.Parts(made.list).backdrop.chrome.fillName == "surface", "a list body is the glass surface")
	assert(Skinned(K, made.page.SchematicForm, "Backdrop") and K.Skin.Parts(made.page.SchematicForm).backdrop.chrome.fillName == "surface", "the schematic form too")
	local bar = K.Safe.Side(made.page.RankBar).partBBar
	assert(bar and bar.fill, "the skill bar is a KstyleUI bar")
	made.page.RankBar:Update({ skillLevel = 75, maxSkillLevel = 150 })
	assert(bar.fill:GetValue() == 75, "it follows Blizzard's updates")
	assert(K.Safe.Side(made.card.StatusBar).partBBar, "the overview cards' skill bars too")
	assert(not Hidden(made.spell.IconTexture) and K.Safe.Side(made.spell).partBItem, "profession spell buttons keep their icon on a rim")
	assert(K.Safe.Side(made.page.Prof0ToolSlot).partBItem, "tool slots get rims")
	assert(K.Safe.Side(made.page.CreateMultipleInputBox.IncrementButton).partBArrow, "the craft count spinner gets chevrons")
	-- A tester saw the craft amount share a pixel with the box outline: it pads its digits as the kit's own text field
	-- does, and grows by that gap so 100 still shows whole.
	local gap = K.Widgets.EditBox(made.page):GetTextInsets()
	local amount = made.page.CreateMultipleInputBox
	local left, right, top, bottom = amount:GetTextInsets()
	assert(left == gap and right == gap and top == 0 and bottom == 0, ("the craft amount pads its digits %s, %s as the kit's field pads %s"):format(tostring(left), tostring(right), tostring(gap)))
	assert(W.Near(amount:GetWidth(), 31 + 2 * gap, 1e-6), "the craft amount keeps 31 units for its digits, got " .. tostring(amount:GetWidth()))
	assert(made.page.CreateButton:GetFontString():GetFont() == (ns.Style.Font("body")), "button labels take the module's text settings")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("skins part B windows ok")
