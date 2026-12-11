-- skins_windows.lua: stand-in Blizzard windows for every skin KstyleUI_Skins restyles, built with the fields, sizes
-- and anchors Forever's XML and Lua give them, in a representative state, for the render gallery and the tests.
--
--   local Windows = dofile("Tools/regression/skins_windows.lua")
--   local B = S.Blizzard(env)
--   local frame, parts = Windows.Build("mail", env, B)   -- the window, hidden, and its parts
--   Windows.LIST                                          -- every window in gallery order, with its skin's addon
--
-- Every builder returns the window frame and a parts table: parts.show lists the frames to show (default the
-- window), parts.bounds the frames the gallery crop covers (default the window), parts.portraits the textures the
-- game paints with SetPortraitTexture (none by default), parts.maps the textures the game paints map terrain on. Sizes come from Forever's
-- source (Interface/AddOns in Gethe/wow-ui-source, branch forever): CharacterFrameConstants.lua:4,
-- Blizzard_PlayerSpellsFrame.lua:8, Blizzard_WorldMap.lua:104, QuestMapFrame.xml:427, Blizzard_LFGVanilla_ParentFrame.xml:23,
-- Blizzard_LFGVanilla_Browse.xml:125, MailFrame.xml:12, MerchantFrame.xml:4 and :89, Blizzard_ProfessionsFrame.xml:5,
-- AddonList.xml:121, CommunitiesFrame.xml:304, FriendsFrame.xml:391, Blizzard_LegacySystem.xml:5, LootFrame.xml:117,
-- GroupLootFrame.xml:292, GameDialog.xml:52, ReadyCheck.xml:16.
local S = dofile("Tools/regression/skins_env.lua")
local Fonts = dofile("Tools/regression/blizzard_fonts.lua")

local Windows = { S = S }

-- Set B spell icons, as stand-ins for every icon a window shows.
local ICONS = {
	132282, 132340, 132337, 132155, 136105, 132333, 132277, 135358, 132223, 132316, 132338, 132369,
	132355, 132110, 132363, 136080, 132366, 136009, 132307, 132938, 132353, 132343, 132342, 135726,
	136224, 132357, 132336, 132306,
}
Windows.ICONS = ICONS

local TITLE_HEIGHT = 24
local CLOSE = 24
local BUTTON_HEIGHT = 22
local MODE_TAB = 40
-- The character window's mode tabs (Camelot/CharacterFrame.lua:58 CHARACTER_MODE_TAB_ICONS): the first wears the
-- player's portrait, the PvP tab the faction's honour icon.
local MODE_TAB_ICONS = {
	false,
	"Interface\\ICONS\\INV_SideTab_Reputation2_c60",
	"Interface\\ICONS\\Ability_Racial_JackofAllTrades",
	"Interface\\ICONS\\INV_SideTab_Honor_Horde_c60",
	"Interface\\ICONS\\INV_SideTab_Currency_c60",
	"Interface\\ICONS\\INV_SideTab_Stats_c60",
}
local ROW_HEIGHT = 20

-- Layout ----------------------------------------------------------------------------------------------

-- Anchor(frame, rel, point, x, y) puts frame's point on the same point of rel, offset x, y;
-- Anchor(frame, rel, point, relPoint, x, y) puts it on relPoint of rel.
local function Anchor(frame, rel, point, a, b, c)
	frame:ClearAllPoints()
	if type(a) == "string" then
		frame:SetPoint(point, rel, a, b or 0, c or 0)
	else
		frame:SetPoint(point, rel, point, a or 0, b or 0)
	end
end

local function At(frame, parent, x, y, w, h)
	Anchor(frame, parent, "TOPLEFT", x, -y)
	if w then
		frame:SetSize(w, h)
	end
end

local function Fill(frame, parent, left, top, right, bottom)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", parent, "TOPLEFT", left or 0, -(top or 0))
	frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -(right or 0), bottom or 0)
end

local function Text(fs, value, point, rel, relPoint, x, y)
	fs:ClearAllPoints()
	fs:SetPoint(point or "CENTER", rel or fs:GetParent(), relPoint or point or "CENTER", x or 0, y or 0)
	fs:SetText(value)
	fs:Show()
	return fs
end

-- Colour(B, parent, layer, r, g, b, a) -> a Blizzard texture that stands in as a flat colour (a model, a status dot).
local function Colour(B, parent, layer, r, g, b, a)
	local t = B.texture(parent, layer)
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

-- Pieces ----------------------------------------------------------------------------------------------

local function Icon(B, parent, id, layer)
	local icon = B.texture(parent, layer or "ARTWORK")
	icon:SetTexture(id)
	icon:SetAllPoints(parent)
	return icon
end

-- Window(B, name, parent, w, h, title, opts) -> a PortraitFrameTemplate or ButtonFrameTemplate window
-- (SharedUIPanelTemplates.xml:566 and :711): NineSlice, Bg, portrait, title, close button and, with opts.inset,
-- the inset from opts.inset.top to opts.inset.bottom units of the window's bottom.
-- The title (SharedUIPanelTemplates.xml:600, PortraitFrameBaseTemplate): a 20-unit container from 58 to -24 across
-- the top, its text hung from the container's top, spanning its width, word wrap off.
local function TitleContainer(B, f, w, title)
	f.TitleContainer = B.frame("Frame", f)
	At(f.TitleContainer, f, 58, 1, w - 58 - 24, TITLE_HEIGHT - 4)
	f.TitleContainer.TitleText = B.text(f.TitleContainer)
	Text(f.TitleContainer.TitleText, title, "TOP", f.TitleContainer, "TOP", 0, -5)
	f.TitleContainer.TitleText:SetPoint("LEFT", f.TitleContainer, "LEFT", 0, 0)
	f.TitleContainer.TitleText:SetPoint("RIGHT", f.TitleContainer, "RIGHT", 0, 0)
	f.TitleContainer.TitleText:SetWordWrap(false)
	f.TitleContainer.TitleText:SetJustifyH("CENTER")
	return f.TitleContainer
end

local function Window(B, name, parent, w, h, title, opts)
	opts = opts or {}
	local f = B.frame("Frame", parent, name)
	f:SetSize(w, h)
	f.NineSlice = B.frame("Frame", f)
	f.NineSlice:SetAllPoints(f)
	B.texture(f.NineSlice)
	f.Bg = B.texture(f, "BACKGROUND")
	f.Bg:SetAllPoints(f)
	TitleContainer(B, f, w, title)
	f.PortraitContainer = B.frame("Frame", f)
	At(f.PortraitContainer, f, -6, -6, 60, 60)
	f.PortraitContainer.portrait = B.texture(f.PortraitContainer)
	f.CloseButton = B.frame("Button", f)
	Anchor(f.CloseButton, f, "TOPRIGHT", -4, -2)
	f.CloseButton:SetSize(CLOSE, CLOSE)
	B.texture(f.CloseButton)
	if opts.inset then
		f.Inset = B.frame("Frame", f)
		Fill(f.Inset, f, 4, opts.inset.top or 60, 6, opts.inset.bottom or 26)
		f.Inset.NineSlice = B.frame("Frame", f.Inset)
		f.Inset.NineSlice:SetAllPoints(f.Inset)
		B.texture(f.Inset.NineSlice)
		f.Inset.Bg = B.texture(f.Inset, "BACKGROUND")
		f.Inset.Bg:SetAllPoints(f.Inset)
	end
	f:Hide()
	return f
end

local function Button(B, parent, label, w, h)
	local button = B.frame("Button", parent)
	button:SetSize(w or 80, h or BUTTON_HEIGHT)
	B.texture(button, "BACKGROUND")
	local text = B.text(button)
	Text(text, label, "CENTER", button)
	button:SetFontString(text)
	return button
end

local function Item(B, parent, id, size, name)
	local button = B.frame("Button", parent, name)
	button:SetSize(size or 37, size or 37)
	button.slot = B.texture(button, "BACKGROUND")
	button.icon = Icon(B, button, id, "BORDER")
	button.IconBorder = B.texture(button, "OVERLAY")
	return button
end

local function Dropdown(B, parent, label, w)
	local drop = B.frame("DropdownButton", parent)
	drop:SetSize(w or 140, BUTTON_HEIGHT)
	-- Blizzard_Menu/Mainline/MenuTemplates.xml (WowStyle1DropdownTemplate, Forever's family): the text holder and
	-- the arrow button are atlases, the arrow at its atlas size 1 in from the right.
	drop.Background = B.texture(drop, "BACKGROUND")
	drop.Background:SetAtlas("common-dropdown-textholder")
	drop.Background:SetAllPoints(drop)
	drop.Arrow = B.texture(drop, "OVERLAY")
	drop.Arrow:SetAtlas("common-dropdown-a-button")
	drop.Arrow:SetSize(27, 27)
	Anchor(drop.Arrow, drop, "RIGHT", -1, 0)
	drop.Text = B.text(drop)
	Text(drop.Text, label, "LEFT", drop, "LEFT", 8, 0)
	return drop
end

local function ScrollBar(B, parent)
	local bar = B.frame("EventFrame", parent)
	bar:SetWidth(10)
	bar.Track = B.frame("Frame", bar)
	bar.Track:SetAllPoints(bar)
	B.texture(bar.Track)
	bar.Track.Thumb = B.frame("Button", bar.Track)
	At(bar.Track.Thumb, bar.Track, 0, 4, 10, 60)
	bar.Thumb = bar.Track.Thumb
	return bar
end

local function EditBox(B, parent, text, w, h, name)
	local box = B.frame("EditBox", parent, name)
	box:SetSize(w or 160, h or BUTTON_HEIGHT)
	B.texture(box)
	local value = B.text(box)
	Text(value, text, "LEFT", box, "LEFT", 6, 0)
	box.Instructions = value
	return box
end

-- SearchBox(B, parent, w) -> an edit box on SearchBoxTemplate (InputBoxTemplates.xml:209-220 at 9dc84f0) with its
-- searchIcon: a 10 by 10 magnifier in the OVERLAY layer, 1 in from the box's left and 1 down.
local function SearchBox(B, parent, w)
	local box = EditBox(B, parent, "", w)
	box.searchIcon = B.texture(box, "OVERLAY")
	box.searchIcon:SetAtlas("common-search-magnifyingglass")
	box.searchIcon:SetSize(10, 10)
	box.searchIcon:SetPoint("LEFT", box, "LEFT", 1, -1)
	return box
end

-- XmlDrawn(frame) starts every texture under frame drawn. Forever draws what its XML anchors, though a window loads
-- hidden; only an anchoring in Lua while a texture is hidden leaves it undrawn (stubs/wow.lua, noteAnchor). A stand-in
-- anchors in Lua, so without this each of its textures would read undrawn, and a test could not tell what a skin left
-- undrawn among Blizzard's own art.
local function XmlDrawn(frame)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then rawset(region, "_rectInvalid", nil) end
	end
	for _, child in ipairs({ frame:GetChildren() }) do XmlDrawn(child) end
end

-- Typed(B, parent, text, w, h, name, font) -> an edit box holding typed text, which the box draws itself inside its
-- text insets, as the game does, in the font object named font.
local function Typed(B, parent, text, w, h, name, font)
	local box = B.frame("EditBox", parent, name)
	box:SetSize(w, h)
	B.texture(box, "BACKGROUND")
	if font then
		box:SetFontObject(font)
	end
	box:SetText(text)
	return box
end

-- MoneyRow(B, money, gold) sizes and fills the money row frame money as MoneyInputFrame.xml:73-126 does: 176 by 18,
-- gold 70 by 20 at its top left, silver and copper 48 by 20, each 10 past the one before, each typed in ChatFontNormal
-- with no text insets and its coin, 13 square, 4 in from its right (a flat colour here for the coin atlas); gold holds
-- the typed gold. The row and boxes are given their widths with SetWidth, the call Blizzard sets them again with
-- (UserScaledElementTemplates.lua:56), so test-perf-fights replays Blizzard's width on the frames the skin widens.
local function MoneyRow(B, money, gold)
	money:SetWidth(176)
	money:SetHeight(18)
	local previous
	for _, coin in ipairs({ { "gold", gold, 70, { 0.95, 0.78, 0.2 } }, { "silver", "99", 48, { 0.75, 0.75, 0.78 } }, { "copper", "99", 48, { 0.72, 0.42, 0.2 } } }) do
		local box = Typed(B, money, coin[2], coin[3], 20, nil, "ChatFontNormal")
		box:SetWidth(coin[3])
		if previous then
			Anchor(box, previous, "LEFT", "RIGHT", 10, 0)
		else
			Anchor(box, money, "TOPLEFT", 0, 0)
		end
		local icon = Colour(B, box, "OVERLAY", coin[4][1], coin[4][2], coin[4][3])
		icon:SetSize(13, 13)
		Anchor(icon, box, "RIGHT", -4, 0)
		box.texture = icon
		money[coin[1]] = box
		previous = box
	end
end

local function Check(B, parent, label, name)
	local check = B.frame("CheckButton", parent, name)
	check:SetSize(20, 20)
	B.texture(check)
	local text = B.text(check)
	Text(text, label, "LEFT", check, "RIGHT", 4, 0)
	check.Label = text
	return check
end

local function SideTab(B, parent, id)
	local tab = B.frame("Frame", parent)
	tab:SetSize(32, 32)
	tab.Background = B.texture(tab, "BACKGROUND")
	tab.Icon = Icon(B, tab, id)
	tab.SelectedTexture = B.texture(tab, "OVERLAY")
	function tab:SetChecked(checked)
		self.SelectedTexture:SetShown(checked)
	end
	return tab
end

-- Tab(B, parent, label) -> a bottom tab for PanelTemplates: a Button with Text that GetFontString returns.
local function Tab(B, parent, label, name)
	local tab = B.frame("Button", parent, name)
	tab:SetSize(80, BUTTON_HEIGHT)
	B.texture(tab)
	tab.Text = B.text(tab)
	Text(tab.Text, label, "CENTER", tab)
	tab:SetFontString(tab.Text)
	return tab
end

local function StatusBar(B, parent, w, h, value)
	local bar = B.frame("StatusBar", parent)
	bar:SetSize(w, h)
	bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	B.add(bar:GetStatusBarTexture())
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(value or 0.5)
	bar:SetStatusBarColor(0.26, 0.42, 1)
	B.texture(bar, "BACKGROUND")
	return bar
end

local function ScrollBox(B, parent)
	local box = S.ScrollBox(B, parent)
	box.ScrollTarget:SetAllPoints(box)
	return box
end

local function Row(B, box, h)
	local row = B.frame("Button", box.ScrollTarget)
	-- Native ScrollBox rows stretch to the list width; their two anchors alone leave GetWidth nil in the stub.
	row.GetWidth = function() return box:GetWidth() end
	row:SetHeight(h or ROW_HEIGHT)
	return row
end

-- Stack(rows, parent, top, gap) anchors each row under the one before, across the parent.
local function Stack(rows, parent, top, gap)
	local y = top or 0
	for _, row in ipairs(rows) do
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
		row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -y)
		y = y + row:GetHeight() + (gap or 0)
	end
	return y
end

-- Windows ----------------------------------------------------------------------------------------------

Windows.LIST = {
	{ key = "character", skins = { "character" }, title = "Character sheet", frame = "CharacterFrame" },
	{ key = "reputation", skins = { "character" }, title = "Character sheet: reputation", frame = "CharacterFrame" },
	{ key = "spellbook", skins = { "spellbook", "talents" }, title = "Spellbook", frame = "PlayerSpellsFrame", addon = "Blizzard_PlayerSpells" },
	{ key = "talents", skins = { "spellbook", "talents" }, title = "Talents", frame = "PlayerSpellsFrame", addon = "Blizzard_PlayerSpells" },
	{ key = "worldmap", skins = { "worldMap", "questLog" }, title = "World map and quest log", frame = "WorldMapFrame", addon = "Blizzard_WorldMap" },
	{ key = "gamemenu", skins = { "gameMenu" }, title = "Game menu", frame = "GameMenuFrame", addon = "Blizzard_GameMenu" },
	{ key = "groupfinder", skins = { "groupFinder" }, title = "Group finder", frame = "LFGParentFrame", addon = "Blizzard_GroupFinder_VanillaStyle" },
	{ key = "mail", skins = { "mail" }, title = "Mail and open letter", frame = "MailFrame", addon = "Blizzard_MailFrame" },
	{ key = "merchant", skins = { "merchant" }, title = "Merchant", frame = "MerchantFrame", addon = "Blizzard_UIPanels_Game" },
	{ key = "professions", skins = { "professions" }, title = "Professions", frame = "ProfessionsFrame", addon = "Blizzard_Professions" },
	{ key = "trainer", skins = { "trainer" }, title = "Trainer", frame = "ClassTrainerFrame", addon = "Blizzard_TrainerUI" },
	{ key = "addonlist", skins = { "addonList" }, title = "Addon list", frame = "AddonList", addon = "Blizzard_AddOnList" },
	{ key = "communities", skins = { "communities" }, title = "Guild and communities", frame = "CommunitiesFrame", addon = "Blizzard_Communities" },
	{ key = "friends", skins = { "friends" }, title = "Friends list", frame = "FriendsFrame", addon = "Blizzard_FriendsFrame" },
	{ key = "legacy", skins = { "legacy" }, title = "Legacy", frame = "LegacySystemFrame", addon = "Blizzard_LegacySystem" },
	{ key = "loot", skins = { "loot" }, title = "Loot window", frame = "LootFrame" },
	{ key = "lootrolls", skins = { "lootRolls" }, title = "Loot rolls", frame = "GroupLootFrame1" },
	{ key = "popups", skins = { "popups" }, title = "Popup", frame = "StaticPopup1" },
	{ key = "readycheck", skins = { "readyCheck" }, title = "Ready check", frame = "ReadyCheckFrame" },
}

local build = {}

-- The character window (Camelot/CharacterFrame.xml:403, 631 by 484): the left pane 398 wide from 20 under the
-- window's top (:407), the right pane 233 wide beside it with its 60-unit stone cap and the divider frame on
-- its left edge (:424 to :456), the mode tabs off the right edge, and the pane toggle. build.character puts
-- Forever's PaperDollFrame in it; build.reputation the reputation list.
local LEFT_PANE, RIGHT_PANE, PANE_TOP = 398, 233, 20
local STONE_CAP = 60

local function CharacterWindow(env, B, x, y)
	local f = Window(B, "CharacterFrame", nil, 631, 484, "Valerin")
	At(f, env.UIParent, x, y)
	f.LeftPaneHost = B.frame("Frame", f, "CharacterFrameLeftPaneHost")
	f.LeftPaneHost:SetWidth(LEFT_PANE)
	Anchor(f.LeftPaneHost, f, "TOPLEFT", 0, -PANE_TOP)
	f.LeftPaneHost:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	B.texture(f.LeftPaneHost, "BACKGROUND")
	f.RightPaneHost = B.frame("Frame", f, "CharacterFrameRightPaneHost")
	f.RightPaneHost:SetWidth(RIGHT_PANE)
	f.RightPaneHost:SetPoint("TOPLEFT", f.LeftPaneHost, "TOPRIGHT", 0, 0)
	f.RightPaneHost:SetPoint("BOTTOMLEFT", f.LeftPaneHost, "BOTTOMRIGHT", 0, 0)
	B.texture(f.RightPaneHost, "BACKGROUND")
	f.RightPaneHost.StoneBg = B.texture(f.RightPaneHost)
	f.RightPaneHost.StoneBg:SetSize(RIGHT_PANE, STONE_CAP)
	Anchor(f.RightPaneHost.StoneBg, f.RightPaneHost, "TOPLEFT", 0, 0)
	env.CharacterFrameRightPaneHostStoneBg = f.RightPaneHost.StoneBg
	local divider = B.frame("Frame", f.RightPaneHost)
	divider:SetWidth(11)
	Anchor(divider, f.RightPaneHost, "TOPLEFT", 0, -1)
	divider:SetPoint("BOTTOMLEFT", f.RightPaneHost, "BOTTOMLEFT", 0, 0)
	B.texture(divider, "OVERLAY"):SetAllPoints(divider)
	-- The mode tabs hang off the window's right edge (CharacterFrame.xml:568: TOPLEFT at the frame's
	-- TOPRIGHT, y -30), stacked 2 apart as CharacterFrameMixin:UpdateTabLayout stacks them.
	f.ModeTabs = B.frame("Frame", f)
	f.ModeTabs:SetSize(64, 384)
	Anchor(f.ModeTabs, f, "TOPLEFT", "TOPRIGHT", 0, -30)
	f.ModeTabs.Tabs = {}
	f.portraits = {}
	for i, icon in ipairs(MODE_TAB_ICONS) do
		local tab = SideTab(B, f.ModeTabs, icon or nil)
		tab:SetSize(MODE_TAB, MODE_TAB)
		tab:SetChecked(i == 1)
		f.ModeTabs.Tabs[i] = tab
		if not icon then
			f.portraits[#f.portraits + 1] = tab.Icon
		end
	end
	function f.UpdateTabLayout()
		local previous
		for _, tab in ipairs(f.ModeTabs.Tabs) do
			if tab:IsShown() then
				if previous then
					Anchor(tab, previous, "TOPLEFT", "BOTTOMLEFT", 0, -2)
				else
					Anchor(tab, f.ModeTabs, "TOPLEFT", 0, 0)
				end
				previous = tab
			end
		end
	end
	f.UpdateTabLayout()
	f.RightPaneToggleButton = B.frame("Button", f)
	Anchor(f.RightPaneToggleButton, f, "TOPRIGHT", -30, -2)
	f.RightPaneToggleButton:SetSize(CLOSE, CLOSE)
	B.texture(f.RightPaneToggleButton)
	function f.IsRightPaneCollapsed()
		return false
	end
	function f.UpdateRightPaneToggleButton() end
	return f
end

-- The paper doll's equipment slots in Forever's order, with the Blizzard icon of a level-38 warrior's gear, its
-- inventory slot ID (INVSLOT_* in Blizzard_FrameXMLBase/Constants.lua), its quality and its item level
-- (Camelot/PaperDollFrame.xml:781 onward anchors them; the set B pack repaints every one of these icons).
local DOLL_SLOTS = {
	{ "CharacterHeadSlot", 133127, 1, 4, 45 }, { "CharacterNeckSlot", 133294, 2, 3, 40 }, { "CharacterShoulderSlot", 135054, 3, 2, 36 },
	{ "CharacterBackSlot", 133763, 15, 2, 35 }, { "CharacterChestSlot", 132739, 5, 4, 44 }, { "CharacterShirtSlot", 135012, 4, 1, 1 },
	{ "CharacterTabardSlot", 135026, 19, 1, 1 }, { "CharacterWristSlot", 132618, 9, 3, 39 }, { "CharacterHandsSlot", 132963, 10, 2, 37 },
	{ "CharacterWaistSlot", 132516, 6, 2, 36 }, { "CharacterLegsSlot", 134693, 7, 3, 41 }, { "CharacterFeetSlot", 132587, 8, 2, 37 },
	{ "CharacterFinger0Slot", 133359, 11, 4, 43 }, { "CharacterFinger1Slot", 133373, 12, 3, 40 }, { "CharacterTrinket0Slot", 134336, 13, 2, 35 },
	{ "CharacterTrinket1Slot", 133440, 14, 2, 34 }, { "CharacterMainHandSlot", 132400, 16, 3, 42 }, { "CharacterSecondaryHandSlot", 134952, 17, 2, 38 },
	{ "CharacterRangedSlot", 135496, 18, 2, 36 },
}
local SLOT, SLOT_GAP = 37, 6
local STRIP_HEIGHT = 36

-- The sidebar tabs (Camelot/PaperDollFrame.xml:405): a 233 by 85 holder on the right pane's top, the middle tab
-- 5 under the holder's top and the others flush beside it, as PaperDollFrame_UpdateSidebarTabLayout anchors
-- them without a pet (PaperDollFrame.lua:3425); each icon fills its tab except the portrait and the equipment
-- set icons, which OnLoad sizes 36 by 33 (PaperDollFrame.lua:366).
local function SidebarTabs(env, B, f)
	local holder = B.frame("Frame", f, "PaperDollSidebarTabs")
	holder:SetSize(RIGHT_PANE, 85)
	Anchor(holder, f.RightPaneHost, "TOP", 0, -4)
	for i = 1, 3 do
		local tab = B.frame("CheckButton", holder, "PaperDollSidebarTab" .. i)
		tab:SetSize(42, 42)
		tab.Icon = B.texture(tab, "BACKGROUND")
		tab.Icon:SetTexture(ICONS[20 + i])
		if i == 2 then
			tab.Icon:SetSize(42, 42)
		else
			tab.Icon:SetSize(36, 33)
		end
		tab.Icon:SetPoint("CENTER", tab, "CENTER", 0, 0)
		B.texture(tab, "BORDER")
		tab:SetChecked(i == 1)
	end
	function env.PaperDollFrame_UpdateSidebarTabLayout()
		local tab1, tab2, tab3 = env.PaperDollSidebarTab1, env.PaperDollSidebarTab2, env.PaperDollSidebarTab3
		tab1:ClearAllPoints()
		tab2:ClearAllPoints()
		tab3:ClearAllPoints()
		tab2:SetPoint("TOP", holder, "TOP", 0, -5)
		tab1:SetPoint("RIGHT", tab2, "LEFT", 0, 0)
		tab3:SetPoint("LEFT", tab2, "RIGHT", 0, 0)
	end
	env.PaperDollFrame_UpdateSidebarTabLayout()
	return holder
end

-- The stats pane (CharacterFrame.xml:463): from the stone cap's bottom to the right pane's bottom; its rows
-- are categories and stats as CharacterStatsPaneScrollBoxMixin lists them.
local function StatsPane(B, f)
	local stats = B.frame("Frame", f, "CharacterStatsPaneScrollBox")
	stats:SetPoint("TOPLEFT", f.RightPaneHost.StoneBg, "BOTTOMLEFT", 0, 0)
	stats:SetPoint("BOTTOMRIGHT", f.RightPaneHost, "BOTTOMRIGHT", 0, 0)
	stats.Border = B.texture(stats, "BORDER")
	stats.ScrollBox = ScrollBox(B, stats)
	stats.ScrollBar = ScrollBar(B, stats)
	Anchor(stats.ScrollBar, stats, "TOPRIGHT", -4, -4)
	stats.ScrollBar:SetHeight(380)
	Fill(stats.ScrollBox, stats, 8, 4, 18, 4)
	local rows = {}
	local function Header(title)
		local row = Row(B, stats.ScrollBox, 24)
		row.Background = B.texture(row, "BACKGROUND")
		row.Title = Text(B.text(row), title, "LEFT", row, "LEFT", 4, 0)
		stats.ScrollBox.AddRow(row, { isHeader = true })
		rows[#rows + 1] = row
	end
	local function Stat(label, value)
		local row = Row(B, stats.ScrollBox, 22)
		row.Background = B.texture(row, "BACKGROUND")
		row.Icon = B.texture(row)
		row.Label = Text(B.text(row), label, "LEFT", row, "LEFT", 8, 0)
		row.Value = Text(B.text(row), value, "RIGHT", row, "RIGHT", -8, 0)
		stats.ScrollBox.AddRow(row, {})
		rows[#rows + 1] = row
	end
	Header("Attributes")
	Stat("Strength", "142")
	Stat("Agility", "68")
	Stat("Stamina", "131")
	Stat("Intellect", "24")
	Stat("Spirit", "41")
	Header("Melee")
	Stat("Damage", "188 - 262")
	Stat("Attack Power", "412")
	Stat("Crit Chance", "8.4%")
	Header("Defense")
	Stat("Armor", "1,842")
	Stat("Block", "17%")
	Stack(rows, stats.ScrollBox, 0, 2)
	return stats
end

-- Forever's PaperDollFrame (Camelot/PaperDollFrame.xml:403 onward) in the character window: the 36-unit
-- top strip across the left pane with the level line centred on it (:554 and :571), the model scene from the
-- strip's bottom to the pane's bottom with its four race paintings and overlay (:602), the equipment columns 24
-- in from the pane's left and 20 from its right, 60 under its top, 6 apart (:781 and :822), the weapon row
-- on the pane's bottom, 30 up, the main hand centred 40 left of the pane's centre and the others 6 to its right
-- (PaperDollFrame.lua:1938, a warrior with a ranged slot and no ammo), the sidebar tabs, the stats pane and the
-- equipment manager pane, hidden until its sidebar tab is chosen, with its Equip and Save buttons (:474 to :512).
-- The 3D model itself is a texture in a child frame of the scene (parts.models), which the gallery paints with
-- the class's full-body stand-in where the game draws the model.
function build.character(env, B)
	local f = CharacterWindow(env, B, 120, 120)
	local worn, levels = {}, {}
	for _, entry in ipairs(DOLL_SLOTS) do
		worn[entry[3]] = entry
		levels["item:" .. entry[2]] = entry[5]
	end
	env.GetInventoryItemQuality = function(_, id)
		return worn[id] and worn[id][4]
	end
	env.GetInventoryItemLink = function(_, id)
		return worn[id] and "item:" .. worn[id][2]
	end
	env.C_Item = env.C_Item or {}
	env.C_Item.GetDetailedItemLevelInfo = function(link)
		return levels[link]
	end
	env.PaperDollItemSlotButton_Update = function() end
	local doll = B.frame("Frame", f, "PaperDollFrame")
	doll:SetAllPoints(f)
	local strip = B.frame("Frame", doll)
	doll.TopBackgroundStripHost = strip
	strip:SetPoint("TOPLEFT", f.LeftPaneHost, "TOPLEFT", 0, 0)
	strip:SetPoint("TOPRIGHT", f.LeftPaneHost, "TOPRIGHT", 0, 0)
	strip:SetHeight(STRIP_HEIGHT)
	strip.TopBackgroundStrip = B.texture(strip)
	strip.TopBackgroundStrip:SetAllPoints(strip)
	strip.TopBackgroundStripBottomEdge = B.texture(strip)
	strip.TopBackgroundStripBottomEdge:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
	strip.TopBackgroundStripBottomEdge:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	strip.TopBackgroundStripBottomEdge:SetHeight(4)
	local info = B.frame("Frame", doll, "PaperDollLevelInfo")
	info:SetSize(220, 20)
	Anchor(info, strip, "CENTER", 0, -2)
	env.CharacterLevelText = Text(B.text(info), "Level 38 Orc Warrior", "CENTER", info)
	env.CharacterLevelText:SetSize(220, 20)
	local scene = B.frame("Frame", doll, "CharacterModelScene")
	doll.CharacterModelScene = scene
	scene:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
	scene:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	scene:SetPoint("BOTTOMRIGHT", f.LeftPaneHost, "BOTTOMRIGHT", 0, 0)
	for _, key in ipairs({ "BackgroundTopLeft", "BackgroundTopRight", "BackgroundBotLeft", "BackgroundBotRight" }) do
		scene[key] = B.texture(scene, "BACKGROUND")
	end
	scene.BackgroundTopLeft:SetPoint("TOPLEFT", scene, "TOPLEFT", 0, 0)
	scene.BackgroundTopLeft:SetPoint("BOTTOMRIGHT", scene, "BOTTOMRIGHT", -79, 129)
	scene.BackgroundTopRight:SetWidth(80)
	scene.BackgroundTopRight:SetPoint("TOPRIGHT", scene, "TOPRIGHT", 0, 0)
	scene.BackgroundTopRight:SetPoint("BOTTOMRIGHT", scene, "BOTTOMRIGHT", 0, 129)
	scene.BackgroundBotLeft:SetHeight(130)
	scene.BackgroundBotLeft:SetPoint("BOTTOMLEFT", scene, "BOTTOMLEFT", 0, 0)
	scene.BackgroundBotLeft:SetPoint("BOTTOMRIGHT", scene, "BOTTOMRIGHT", -79, 0)
	scene.BackgroundBotRight:SetSize(80, 130)
	scene.BackgroundBotRight:SetPoint("BOTTOMRIGHT", scene, "BOTTOMRIGHT", 0, 0)
	scene.BackgroundOverlay = B.texture(scene, "BORDER")
	scene.BackgroundOverlay:SetAllPoints(scene)
	-- The model: the game draws the character here; the stand-in paints a figure from a little under the
	-- strip down to the weapon row, centred on the scene.
	local figure = B.frame("Frame", scene)
	figure:SetPoint("TOPLEFT", scene, "TOPLEFT", 0, -SLOT_GAP)
	figure:SetPoint("BOTTOMRIGHT", f.LeftPaneHost, "BOTTOMRIGHT", 0, 30 + SLOT + SLOT_GAP)
	local model = figure:CreateTexture(nil, "ARTWORK")
	model:SetPoint("TOP", figure, "TOP", 0, 0)
	model:SetPoint("BOTTOM", figure, "BOTTOM", 0, 0)
	model:SetWidth(1)
	local items = B.frame("Frame", doll, "PaperDollItemsFrame")
	items:SetAllPoints(doll)
	for i, entry in ipairs(DOLL_SLOTS) do
		local slot = Item(B, items, entry[2], SLOT, entry[1])
		slot:SetID(entry[3])
		-- Blizzard's slot scripts (Camelot/PaperDollFrame.xml:78, PaperDollFrame.lua:2015 and :2050) update the slot
		-- on show, on its own PLAYER_EQUIPMENT_CHANGED and on every other slot event, such as BAG_UPDATE_COOLDOWN.
		slot:SetScript("OnShow", function(self)
			env.PaperDollItemSlotButton_Update(self)
		end)
		slot:SetScript("OnEvent", function(self, event, id)
			if event ~= "PLAYER_EQUIPMENT_CHANGED" or id == self:GetID() then
				env.PaperDollItemSlotButton_Update(self)
			end
		end)
		slot.NormalTexture = B.texture(slot)
		slot.BorderFrame = B.frame("Frame", slot)
		slot.BorderFrame:SetAllPoints(slot)
		B.texture(slot.BorderFrame, "BACKGROUND")
		if i == 1 then
			Anchor(slot, f.LeftPaneHost, "TOPLEFT", 24, -60)
		elseif i <= 8 then
			Anchor(slot, env[DOLL_SLOTS[i - 1][1]], "TOPLEFT", "BOTTOMLEFT", 0, -SLOT_GAP)
		elseif i == 9 then
			Anchor(slot, f.LeftPaneHost, "TOPRIGHT", -20, -60)
		elseif i <= 16 then
			Anchor(slot, env[DOLL_SLOTS[i - 1][1]], "TOPLEFT", "BOTTOMLEFT", 0, -SLOT_GAP)
		elseif i == 17 then
			Anchor(slot, f.LeftPaneHost, "BOTTOM", -40, 30)
		else
			Anchor(slot, env[DOLL_SLOTS[i - 1][1]], "TOPLEFT", "TOPRIGHT", SLOT_GAP, 0)
		end
	end
	SidebarTabs(env, B, f)
	StatsPane(B, f)
	local pane = B.frame("Frame", doll)
	doll.EquipmentManagerPane = pane
	pane:SetPoint("TOPLEFT", f.RightPaneHost.StoneBg, "BOTTOMLEFT", 0, 0)
	pane:SetPoint("BOTTOMRIGHT", f.RightPaneHost, "BOTTOMRIGHT", 0, 0)
	pane.ScrollBar = ScrollBar(B, pane)
	for i, key in ipairs({ "EquipSet", "SaveSet" }) do
		pane[key] = Button(B, pane, ({ "Equip", "Save" })[i], 99, 28)
		Anchor(pane[key], pane, "BOTTOM", i == 1 and -50 or 50, 20)
	end
	pane:Hide()
	return f, { bounds = { f, f.ModeTabs.Tabs[6] }, portraits = f.portraits, models = { model } }
end

-- RepBar(B, parent, w) -> a ColoredProgressBarTemplate bar: a background, a masked Fill, a Text.
local function RepBar(B, parent, w, fraction, label)
	local bar = B.frame("Frame", parent)
	bar:SetSize(w, 14)
	bar.FillArea = B.frame("Frame", bar)
	bar.FillArea:SetAllPoints(bar)
	B.texture(bar, "BACKGROUND")
	bar.Fill = B.texture(bar, "BORDER")
	bar.Fill:SetVertexColor(0, 0.6, 0.1)
	bar.Fill:SetWidth(w * fraction)
	bar.Mask = B.add(bar:CreateMaskTexture())
	bar.Fill:AddMaskTexture(bar.Mask)
	bar.Text = Text(B.text(bar), label, "CENTER", bar)
	return bar
end

function build.reputation(env, B)
	local f = CharacterWindow(env, B, 120, 120)
	f.ModeTabs.Tabs[1]:SetChecked(false)
	f.ModeTabs.Tabs[2]:SetChecked(true)
	local rep = B.frame("Frame", f, "ReputationFrame")
	rep:SetAllPoints(f.LeftPaneHost)
	rep.filterDropdown = Dropdown(B, rep, "All factions", 140)
	At(rep.filterDropdown, rep, 12, 10)
	rep.ScrollBar = ScrollBar(B, rep)
	Anchor(rep.ScrollBar, rep, "TOPRIGHT", -6, -40)
	rep.ScrollBar:SetHeight(400)
	rep.ScrollBox = ScrollBox(B, rep)
	Fill(rep.ScrollBox, rep, 10, 40, 22, 8)
	local rows = {}
	local function Header(name)
		local row = Row(B, rep.ScrollBox, 22)
		B.texture(row, "BACKGROUND")
		row.StateIcon = Colour(B, row, "BORDER", 0.67, 0.67, 0.67)
		Anchor(row.StateIcon, row, "LEFT", 4, 0)
		row.StateIcon:SetSize(10, 10)
		row.Name = Text(B.text(row), name, "LEFT", row, "LEFT", 20, 0)
		rep.ScrollBox.AddRow(row, { isHeader = true })
		rows[#rows + 1] = row
	end
	local function Entry(name, fraction, standing, r, g, b)
		local row = Row(B, rep.ScrollBox, 36)
		row.Content = B.frame("Frame", row)
		row.Content:SetAllPoints(row)
		row.Content.Name = Text(B.text(row.Content), name, "TOPLEFT", row.Content, "TOPLEFT", 8, -2)
		row.Content.ReputationBar = RepBar(B, row.Content, 200, fraction, standing)
		row.Content.ReputationBar.Fill:SetVertexColor(r, g, b)
		Anchor(row.Content.ReputationBar, row.Content, "BOTTOMLEFT", 8, 4)
		row.Content.BackgroundHighlight = B.frame("Frame", row.Content)
		row.Content.BackgroundHighlight:SetAllPoints(row.Content)
		B.texture(row.Content.BackgroundHighlight, "BACKGROUND")
		rep.ScrollBox.AddRow(row, {})
		rows[#rows + 1] = row
		return row
	end
	Header("Horde")
	Entry("Orgrimmar", 0.62, "Revered", 0, 0.6, 0.1)
	Entry("Darkspear Trolls", 0.31, "Honored", 0, 0.6, 0.1)
	Entry("Thunder Bluff", 0.8, "Friendly", 0, 0.6, 0.1)
	Header("Other")
	Entry("Steamwheedle Cartel", 0.12, "Neutral", 0.9, 0.7, 0)
	Entry("Ravenholdt", 0.45, "Unfriendly", 0.8, 0.3, 0.2)
	Stack(rows, rep.ScrollBox, 0, 2)
	local detail = B.frame("Frame", rep)
	rep.ReputationDetailFrame = detail
	detail:SetAllPoints(f.RightPaneHost)
	detail.Title = Text(B.text(detail), "Orgrimmar", "TOPLEFT", detail, "TOPLEFT", 16, -16)
	detail.Subtitle = Text(B.text(detail), "Revered  14,200 / 21,000", "TOPLEFT", detail, "TOPLEFT", 16, -40)
	detail.EmptyText = B.text(detail)
	detail.EmptyText:Hide()
	detail.Divider = B.texture(detail, "BORDER")
	At(detail.Divider, detail, 16, 60, 250, 2)
	-- CharacterFrame.xml:352: the description is a ScrollingFontTemplate under the divider, from the pane's left
	-- edge to 14 short of its right, its scroll bar 4 to its right; the font string inside is LEFT-justified.
	detail.Description = B.frame("Frame", detail)
	detail.Description:SetPoint("TOP", detail.Divider, "BOTTOM", 0, -6)
	detail.Description:SetPoint("LEFT", detail, "LEFT", 16, 0)
	detail.Description:SetPoint("RIGHT", detail, "RIGHT", -30, 0)
	detail.Description:SetHeight(120)
	detail.Description.ScrollBox = B.frame("Frame", detail.Description)
	detail.Description.ScrollBox:SetAllPoints(detail.Description)
	detail.Description.ScrollBox.FontStringContainer = B.frame("Frame", detail.Description.ScrollBox)
	detail.Description.ScrollBox.FontStringContainer:SetAllPoints(detail.Description.ScrollBox)
	local description = B.text(detail.Description.ScrollBox.FontStringContainer)
	detail.Description.ScrollBox.FontStringContainer.FontString = description
	description:SetPoint("TOPLEFT", detail.Description.ScrollBox.FontStringContainer, "TOPLEFT", 0, 0)
	description:SetPoint("TOPRIGHT", detail.Description.ScrollBox.FontStringContainer, "TOPRIGHT", 0, 0)
	description:SetHeight(40)
	description:SetText("The capital of the Horde, home of the orcs and their allies. Thrall rules here from Grommash Hold.")
	description:Show()
	detail.DescriptionScrollBar = ScrollBar(B, detail)
	detail.DescriptionScrollBar:SetPoint("TOPLEFT", detail.Description, "TOPRIGHT", 4, -1)
	detail.DescriptionScrollBar:SetPoint("BOTTOMLEFT", detail.Description, "BOTTOMRIGHT", 4, 1)
	detail.StandingBar = RepBar(B, detail, 240, 0.62, "14,200 / 21,000")
	At(detail.StandingBar, detail, 16, 210)
	for i, key in ipairs({ "AtWarCheckbox", "MakeInactiveCheckbox", "WatchFactionCheckbox" }) do
		detail[key] = Check(B, detail, ({ "At war", "Inactive", "Show as experience bar" })[i])
		At(detail[key], detail, 16, 240 + (i - 1) * 28)
	end
	detail.ViewRenownButton = Button(B, detail, "View Renown", 120)
	Anchor(detail.ViewRenownButton, detail, "BOTTOMRIGHT", -16, 16)
	return f, { bounds = { f, f.ModeTabs.Tabs[6] }, portraits = f.portraits }
end

-- Tabs(B, parent, labels, icons) -> a TabSystemTemplate with text tabs or, with icons, Forever's icon-only tabs.
local function TabSystem(B, parent, labels, icons)
	local system = B.frame("Frame", parent)
	system.tabs = {}
	for i, label in ipairs(labels) do
		local tab = B.frame("Button", system)
		B.texture(tab)
		tab.Text = B.text(tab)
		if icons then
			tab:SetSize(36, 36)
			tab.tabIcon = icons[i]
			tab.Icon = Icon(B, tab, icons[i])
			tab.SquareBackground, tab.SquareBackgroundActive = B.texture(tab, "BACKGROUND"), B.texture(tab, "BACKGROUND")
		else
			tab:SetSize(90, BUTTON_HEIGHT)
			Text(tab.Text, label, "CENTER", tab)
			tab:SetFontString(tab.Text)
		end
		function tab.SetTabSelected(self, selected)
			self.isSelected = selected
		end
		tab:SetTabSelected(i == 1)
		system.tabs[i] = tab
	end
	function system.AddTab() end
	return system
end

-- The PlayerSpellsFrame (Camelot/Blizzard_PlayerSpellsFrame.xml:4), at its minimum width (Blizzard_PlayerSpellsFrame.lua:8).
local function SpellsWindow(env, B)
	local f = Window(B, "PlayerSpellsFrame", nil, 760, 600, "Spellbook & Talents")
	At(f, env.UIParent, 160, 120)
	f.MaximizeMinimizeButton = B.frame("Frame", f)
	for i, key in ipairs({ "MaximizeButton", "MinimizeButton" }) do
		local button = B.frame("Button", f.MaximizeMinimizeButton)
		Anchor(button, f, "TOPRIGHT", -4 - CLOSE - 2, -2)
		button:SetSize(CLOSE, CLOSE)
		B.texture(button)
		button:SetShown(i == 2)
		f.MaximizeMinimizeButton[key] = button
	end
	return f
end

function build.spellbook(env, B)
	local f = SpellsWindow(env, B)
	local book = B.frame("Frame", f)
	f.SpellBookFrame = book
	Fill(book, f, 0, TITLE_HEIGHT, 0, 0)
	for _, key in ipairs({ "TopBar", "BookBGLeft", "BookBGRight", "BookCornerFlipbook", "Bookmark" }) do
		book[key] = B.texture(book)
	end
	book.CategoryTabSystem = TabSystem(B, book, { "General", "Arms", "Fury", "Protection" }, { ICONS[1], ICONS[2], ICONS[12], ICONS[14] })
	for i, tab in ipairs(book.CategoryTabSystem.tabs) do
		Anchor(tab, f, "TOPRIGHT", 4, -(TITLE_HEIGHT + 20 + (i - 1) * 44))
	end
	book.CategoryTabSystem.tabs[1]:SetTabSelected(false)
	book.CategoryTabSystem.tabs[2]:SetTabSelected(true)
	book.SearchBox = EditBox(B, book, "Search", 180)
	Anchor(book.SearchBox, book, "TOPRIGHT", -60, -8)
	book.SettingsDropdown = B.frame("Button", book)
	Anchor(book.SettingsDropdown, book, "TOPRIGHT", -30, -8)
	book.SettingsDropdown:SetSize(22, 22)
	book.SettingsDropdown.Icon = B.texture(book.SettingsDropdown)
	local paged = B.frame("Frame", book)
	book.PagedSpellsFrame = paged
	Fill(paged, book, 30, 44, 60, 40)
	local shown = {}
	local header = B.frame("Frame", paged)
	At(header, paged, 0, 0, 640, 34)
	header.Text = Text(B.text(header), "Arms", "LEFT", header, "LEFT", 4, 0)
	header.Border = B.texture(header)
	header.Backplate = B.texture(header, "BACKGROUND")
	shown[#shown + 1] = header
	local spells = {
		{ "Mortal Strike", "Rank 4", ICONS[13] }, { "Overpower", "Rank 3", ICONS[9] }, { "Rend", "Rank 6", ICONS[4] },
		{ "Charge", "Rank 3", ICONS[3] }, { "Hamstring", "Rank 3", ICONS[10] }, { "Thunder Clap", "Rank 4", ICONS[5] },
		{ "Sweeping Strikes", "", ICONS[28] }, { "Retaliation", "", ICONS[27] }, { "Heroic Strike", "Rank 8", ICONS[1] },
		{ "Slam", "Rank 3", ICONS[2] }, { "Execute", "Rank 4", ICONS[8] }, { "Cleave", "Rank 4", ICONS[11] },
	}
	for i, spell in ipairs(spells) do
		local item = B.frame("Frame", paged)
		local column, row = (i - 1) % 2, math.floor((i - 1) / 2)
		At(item, paged, column * 320, 44 + row * 78, 300, 64)
		item.Backplate = B.texture(item, "BACKGROUND")
		local button = B.frame("Button", item)
		item.Button = button
		At(button, item, 8, 6, 48, 48)
		button.Icon = Icon(B, button, spell[3])
		button.IconMask = B.add(button:CreateMaskTexture())
		button.Icon:AddMaskTexture(button.IconMask)
		for _, key in ipairs({ "Border", "BorderShadow", "TrainableShadow", "TrainableBackplate", "BorderSheen" }) do
			button[key] = B.texture(button, "OVERLAY")
		end
		item.Name = Text(B.text(item), spell[1], "TOPLEFT", button, "TOPRIGHT", 12, -6)
		item.SubName = Text(B.text(item), spell[2], "TOPLEFT", button, "TOPRIGHT", 12, -28)
		item.RequiredLevel = B.text(item)
		item.RequiredLevel:Hide()
		shown[#shown + 1] = item
	end
	function paged.ForEachFrame(_, fn)
		for _, frame in ipairs(shown) do
			fn(frame)
		end
	end
	function paged.DisplayViewsForCurrentPage() end
	paged.PagingControls = B.frame("Frame", paged)
	Anchor(paged.PagingControls, book, "BOTTOMRIGHT", -40, 12)
	paged.PagingControls:SetSize(140, 24)
	paged.PagingControls.PageText = Text(B.text(paged.PagingControls), "Page 1 / 2", "CENTER", paged.PagingControls)
	for i, key in ipairs({ "PrevPageButton", "NextPageButton" }) do
		local button = B.frame("Button", paged.PagingControls)
		Anchor(button, paged.PagingControls, i == 1 and "LEFT" or "RIGHT", 0, 0)
		button:SetSize(20, 20)
		B.texture(button)
		paged.PagingControls[key] = button
	end
	f.TalentsFrame = B.frame("Frame", f)
	f.TalentsFrame:Hide()
	return f, { bounds = { f, book.CategoryTabSystem.tabs[1] } }
end

function build.talents(env, B)
	local f = SpellsWindow(env, B)
	f.SpellBookFrame = B.frame("Frame", f)
	f.SpellBookFrame:Hide()
	local talents = B.frame("Frame", f)
	f.TalentsFrame = talents
	Fill(talents, f, 0, TITLE_HEIGHT, 0, 0)
	for _, key in ipairs({ "Background", "BackgroundBorder", "DividerHorizontalLeft", "DividerHorizontalRight", "DividerVerticalLeft", "DividerVerticalRight" }) do
		talents[key] = B.texture(talents, "BACKGROUND")
	end
	talents.ClassBackground = Colour(B, talents, "BACKGROUND", 0.16, 0.12, 0.08, 0.5)
	Fill(talents.ClassBackground, talents, 20, 44, 20, 50)
	talents.TabSystem = TabSystem(B, talents, { "Arms", "Fury", "Protection" })
	for i, tab in ipairs(talents.TabSystem.tabs) do
		At(tab, talents, 30 + (i - 1) * 96, 8)
	end
	talents.SearchBox = EditBox(B, talents, "Search talents", 180)
	Anchor(talents.SearchBox, talents, "TOPRIGHT", -40, -8)
	talents.ApplyButton = Button(B, talents, "Apply Changes", 130)
	Anchor(talents.ApplyButton, talents, "BOTTOM", 0, 14)
	talents.InspectCopyButton = Button(B, talents, "Copy Build", 100)
	Anchor(talents.InspectCopyButton, talents, "BOTTOMRIGHT", -30, 14)
	local currency = B.frame("Frame", talents)
	talents.ClassCurrencyDisplay = currency
	Anchor(currency, talents, "BOTTOMLEFT", 30, 10)
	currency:SetSize(120, 40)
	currency.Border = B.texture(currency)
	currency.UnspentLabel = Text(B.text(currency), "Unspent points", "BOTTOMLEFT", currency, "BOTTOMLEFT", 0, 0)
	currency.CurrentAmountContainer = B.frame("Frame", currency)
	At(currency.CurrentAmountContainer, currency, 0, 0, 40, 26)
	currency.CurrentAmountContainer.CurrencyAmount = Text(B.text(currency.CurrentAmountContainer), "3", "LEFT", currency.CurrentAmountContainer, "LEFT", 0, 0)
	-- Blizzard's talent nodes keep their own art; the scene stands each in as a spell icon on a dark plate with
	-- the tree's edges between the rows (lit where the rank above is spent, dim where it is not) and a rank
	-- badge at each node's foot, so the skin can be judged around a tree a player would read. The ranks: a
	-- warrior's Arms tree at level 38, the first two rows filled, the third started, the fourth locked.
	local ranks = {
		{ "3/3", "2/2", "5/5", "1/1", "3/3" },
		{ "2/2", "3/3", "5/5", "1/1", "2/2" },
		{ "1/3", "0/2", "2/5", "0/1", "0/3" },
		{ "0/3", "0/5", "0/1", "0/2", "0/1" },
	}
	local nodes = {}
	for row = 0, 3 do
		for column = 0, 4 do
			local rank = ranks[row + 1][column + 1]
			local spent = rank:sub(1, 1) ~= "0"
			local x, y = 90 + column * 130, 80 + row * 100
			if row < 3 then
				local lit = ranks[row + 2][column + 1]:sub(1, 1) ~= "0"
				local edge = Colour(B, talents, "BORDER", lit and 0.82 or 0.45, lit and 0.66 or 0.45, lit and 0.3 or 0.45, lit and 0.9 or 0.5)
				At(edge, talents, x + 19, y + 40, 2, 60)
			end
			if column < 4 and row == 1 and column % 2 == 0 then
				local edge = Colour(B, talents, "BORDER", 0.82, 0.66, 0.3, 0.9)
				At(edge, talents, x + 40, y + 19, 90, 2)
			end
			local plate = Colour(B, talents, "ARTWORK", 0.06, 0.07, 0.08, 0.9)
			At(plate, talents, x - 2, y - 2, 44, 44)
			local node = B.frame("Frame", talents)
			At(node, talents, x, y, 40, 40)
			node.Icon = Icon(B, node, ICONS[(row * 5 + column) % #ICONS + 1])
			if not spent then
				node.Icon:SetAlpha(0.45)
			end
			local badge = Colour(B, node, "OVERLAY", 0.04, 0.05, 0.06, 0.95)
			badge:ClearAllPoints()
			badge:SetPoint("BOTTOMRIGHT", node, "BOTTOMRIGHT", 4, -4)
			badge:SetSize(22, 13)
			local label = B.text(node)
			label:SetDrawLayer("OVERLAY", 2)
			Text(label, rank, "CENTER", badge, "CENTER", 0, 0)
			if spent then
				label:SetTextColor(1, 0.86, 0.4, 1)
			else
				label:SetTextColor(0.6, 0.6, 0.6, 1)
			end
			nodes[#nodes + 1] = node
		end
	end
	-- The node under the pointer: the stand-in the gallery hangs a spell tooltip from (the last row's middle
	-- node, so the tooltip opens into the pane's empty band below the tree).
	return f, {
		hover = nodes[18], hoverName = "Sweeping Strikes", hoverRank = "Rank 0/1",
		hoverText = "Your next 5 melee attacks strike an additional\nnearby opponent.", hoverNeed = "Requires 15 points in Arms Talents",
	}
end

-- The world map (Blizzard_WorldMap.lua:104, 702 by 534 minimized) widened by 333 for the quest log it holds on its
-- right (QuestLogOwnerMixin.lua:166; WorldMapMixin:AttachQuestLog sets the log 3 in from the right, 25 down, 3 up).
-- The canvas spans the map part 2 in from the left and bottom, under the 67-unit title spacer (Blizzard_WorldMap.xml:11-17,
-- Blizzard_WorldMap.lua:8).
function build.worldmap(env, B)
	local map = B.frame("Frame", nil, "WorldMapFrame")
	At(map, env.UIParent, 120, 120, 702 + 333, 534)
	map:SetFrameLevel(5)
	map.ScrollContainer = B.frame("ScrollFrame", map)
	Fill(map.ScrollContainer, map, 2, 67, 3 + 333, 2)
	-- The map canvas: a flat field here; the gallery paints the mockup's terrain on it when standins.py has cut it.
	local canvas = Colour(B, map.ScrollContainer, "BACKGROUND", 0.23, 0.29, 0.19)
	canvas:SetAllPoints(map.ScrollContainer)
	local border = B.frame("Frame", map)
	map.BorderFrame = border
	border:SetAllPoints(map)
	border:SetFrameLevel(20)
	border.NineSlice = B.frame("Frame", border)
	border.NineSlice:SetAllPoints(border)
	B.texture(border.NineSlice)
	border.Bg = B.texture(border, "BACKGROUND")
	border.InsetBorderTop = B.texture(border, "BACKGROUND")
	-- Blizzard_WorldMap.xml:85: the border inherits PortraitFrameTemplateMinimizable, so its title is PortraitFrameBaseTemplate's container.
	TitleContainer(B, border, 702, "Map & Quest Log")
	border.PortraitContainer = B.frame("Frame", border)
	B.texture(border.PortraitContainer)
	border.CloseButton = B.frame("Button", border)
	Anchor(border.CloseButton, border, "TOPRIGHT", -4, -2)
	border.CloseButton:SetSize(CLOSE, CLOSE)
	B.texture(border.CloseButton)
	border.MaximizeMinimizeFrame = B.frame("Frame", border)
	for i, key in ipairs({ "MaximizeButton", "MinimizeButton" }) do
		local button = B.frame("Button", border.MaximizeMinimizeFrame)
		Anchor(button, border, "TOPRIGHT", -4 - CLOSE - 2, -2)
		button:SetSize(CLOSE, CLOSE)
		B.texture(button)
		button:SetShown(i == 1)
		border.MaximizeMinimizeFrame[key] = button
	end
	map.NavBar = B.frame("Frame", map)
	-- Blizzard_WorldMap.lua:332-333: the nav bar spans the spacer from 25 below its top to 9 above its bottom.
	At(map.NavBar, map, 4, 25, 694, 67 - 25 - 9)
	map.NavBar:SetFrameLevel(21)
	B.texture(map.NavBar)
	map.NavBar.overlay = B.frame("Frame", map.NavBar)
	map.NavBar.overlay:SetAllPoints(map.NavBar)
	B.texture(map.NavBar.overlay)
	map.NavBar.home = B.frame("Button", map.NavBar)
	At(map.NavBar.home, map.NavBar, 4, 0, 80, 20)
	Text(B.text(map.NavBar.home), "Kalimdor  >  Durotar", "LEFT", map.NavBar.home, "LEFT", 4, 0)

	local log = B.frame("Frame", map, "QuestMapFrame")
	Anchor(log, map, "TOPRIGHT", -3, -25)
	log:SetSize(330, 534 - 25 - 3)
	log.QuestsFrame = B.frame("Frame", log)
	log.QuestsFrame:SetAllPoints(log)
	local scroll = B.frame("ScrollFrame", log.QuestsFrame, "QuestScrollFrame")
	log.QuestsFrame.ScrollFrame = scroll
	-- QuestMapFrame.xml:484-501: the list fills the quests frame 29 below its top, 22 short of its right for the bar,
	-- which runs from 2 above the list to 4 below it (SecureUIPanelTemplates.lua:25).
	Fill(scroll, log, 0, 29, 22, 0)
	scroll.Background, scroll.Edge = B.texture(scroll, "BACKGROUND"), B.texture(scroll)
	scroll.ScrollBar = ScrollBar(B, scroll)
	Anchor(scroll.ScrollBar, scroll, "TOPLEFT", "TOPRIGHT", 8, 2)
	scroll.ScrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 8, -4)
	scroll.SearchBox = EditBox(B, scroll, "Search quests", 260)
	At(scroll.SearchBox, scroll, 10, 2)
	scroll.BorderFrame = B.frame("Frame", scroll)
	B.texture(scroll.BorderFrame)
	local headers, titles = {}, {}
	local y = 36
	local function Header(text)
		local header = B.frame("Button", scroll)
		At(header, scroll, 10, y, 280, 22)
		header.ButtonText = Text(B.text(header), text, "LEFT", header, "LEFT", 6, 0)
		headers[#headers + 1] = header
		y = y + 24
	end
	local function Title(text)
		local title = B.frame("Button", scroll)
		At(title, scroll, 24, y, 266, 20)
		title.Text = Text(B.text(title), text, "LEFT", title, "LEFT", 6, 0)
		titles[#titles + 1] = title
		y = y + 22
	end
	Header("Durotar")
	Title("Riverglade Crocolisks")
	Title("The Lost Patrol")
	Title("Thunder Ridge Harpies")
	Header("The Barrens")
	Title("Supplies for the Crossroads")
	Title("Plainstrider Menace")
	local function Pool(list)
		return {
			EnumerateActive = function()
				local i = 0
				return function()
					i = i + 1
					return list[i]
				end
			end,
		}
	end
	scroll.headerFramePool = Pool(headers)
	scroll.titleFramePool = Pool(titles)
	env.QuestLogQuests_Update = function() end
	local details = B.frame("Frame", log.QuestsFrame)
	log.QuestsFrame.DetailsFrame = details
	details:SetAllPoints(log)
	details:Hide()
	details.Bg = B.texture(details, "BACKGROUND")
	details.BackFrame = B.frame("Frame", details)
	details.BackFrame.BackButton = Button(B, details.BackFrame, "Back", 60)
	for _, key in ipairs({ "AbandonButton", "ShareButton", "TrackButton" }) do
		details[key] = Button(B, details, key, 60)
	end
	Anchor(details.TrackButton, details, "BOTTOMRIGHT", -8, 5)
	Anchor(details.AbandonButton, details, "BOTTOMLEFT", 8, 5)
	details.ShareButton:ClearAllPoints()
	details.ShareButton:SetPoint("LEFT", details.AbandonButton, "RIGHT")
	details.ShareButton:SetPoint("RIGHT", details.TrackButton, "LEFT")
	details.ScrollFrame = B.frame("ScrollFrame", details)
	details.ScrollFrame.ScrollBar = ScrollBar(B, details.ScrollFrame)
	return map, { show = { map, log }, bounds = { map, log }, maps = { canvas } }
end


-- The game menu (Shared/GameMenuFrame.xml:7): a header and pooled buttons.
function build.gamemenu(env, B)
	local menu = B.frame("Frame", nil, "GameMenuFrame")
	menu:SetSize(220, 360)
	Anchor(menu, env.UIParent, "CENTER", 0, 60)
	menu.Border = B.frame("Frame", menu)
	menu.Border:SetAllPoints(menu)
	B.texture(menu.Border)
	-- The header plate (DialogTemplates.xml:11, DialogHeaderTemplate): 39 tall, hung 11 above the frame's top,
	-- its text 13 under the plate's top, so the text's top sits 2 inside the frame.
	menu.Header = B.frame("Frame", menu)
	Anchor(menu.Header, menu, "TOP", 0, 11)
	menu.Header:SetSize(200, 39)
	B.texture(menu.Header)
	menu.Header.Text = Text(B.text(menu.Header), "Game Menu", "TOP", menu.Header, "TOP", 0, -13)
	function menu.Header.Setup(self, text)
		self.Text:SetText(text)
	end
	-- MainMenuFrameButtonTemplate (MainMenuFrameTemplates.xml:11-16): each button's normal and highlight fonts are
	-- GameFontHighlightLarge and its disabled font GameFontDisableLarge, FRIZQT__ at 16 in white and grey with a black
	-- shadow (blizzard_fonts.lua), and its label starts in the normal font.
	local large, grey = Fonts.Make(env, "GameFontHighlightLarge"), Fonts.Make(env, "GameFontDisableLarge")
	-- The button pool (MainMenuFrameMixin:OnLoad, MainMenuFrameTemplates.lua:13): Acquire takes the button released
	-- last, else makes one; ReleaseAll hides each active button and clears its anchors and layoutIndex (:3-6). The
	-- client's pool walks its active buttons in hash order; the stand-in walks them in the order it took them.
	local active, released = {}, {}
	local pool = {}
	function pool.Acquire()
		local button = table.remove(released)
		if not button then
			button = Button(B, menu, "", 180, 28)
			button:GetFontString():SetFontObject(large)
			button:SetNormalFontObject(large)
			button:SetHighlightFontObject(large)
			button:SetDisabledFontObject(grey)
		end
		active[#active + 1] = button
		return button
	end
	function pool.ReleaseAll()
		for i = 1, #active do
			local button = active[i]
			button:Hide()
			button:ClearAllPoints()
			button.layoutIndex = nil
			released[#released + 1] = button
		end
		for i = #active, 1, -1 do
			active[i] = nil
		end
	end
	function pool.EnumerateActive()
		local i = 0
		return function()
			i = i + 1
			return active[i]
		end
	end
	-- SecureObjectPoolMixin:DoesObjectBelongToPool (Blizzard_SharedXMLBase/Pools.lua:253-259 at Forever 9dc84f0): true
	-- for a button the pool holds, active or released.
	function pool.DoesObjectBelongToPool(_, object)
		for _, list in ipairs({ active, released }) do
			for _, button in ipairs(list) do
				if button == object then
					return true
				end
			end
		end
		return false
	end
	menu.buttonPool = pool
	-- MainMenuFrameMixin (MainMenuFrameTemplates.lua:17-84), what the stand-in needs of it. Reset releases the pool.
	-- AddButton takes the next button and numbers it, sets its text and click, clears its OnEnter and OnLeave or, for a
	-- disabled button with a reason, sets them to a tooltip, sets whether it is enabled, shows it and marks the menu
	-- for layout. AddSection puts space above the next button.
	local mixin = {}
	function mixin.Reset(self)
		self.buttonPool:ReleaseAll()
		self.sectionSpacing = nil
		self.nextLayoutIndex = 1
		self.buttonCount = 0
	end
	function mixin.AddButton(self, text, callback, isDisabled, disabledText)
		local button = self.buttonPool:Acquire()
		button.layoutIndex = self.nextLayoutIndex
		self.nextLayoutIndex = self.nextLayoutIndex + 1
		button.topPadding = self.sectionSpacing
		self.sectionSpacing = nil
		button:SetText(text)
		button:SetScript("OnClick", callback)
		self.buttonCount = self.buttonCount + 1
		button:SetEnabled(not isDisabled)
		if isDisabled and disabledText then
			button:SetScript("OnEnter", function()
				self.tooltip = disabledText
			end)
			button:SetScript("OnLeave", function()
				self.tooltip = nil
			end)
		else
			button:SetScript("OnEnter", nil)
			button:SetScript("OnLeave", nil)
		end
		button:Show()
		self:MarkDirty()
		return button
	end
	function mixin.AddSection(self, customSpacing)
		self.sectionSpacing = customSpacing or 20
	end
	function mixin.AddCloseButton(self, customText, customSpacing)
		self:AddSection(customSpacing)
		return self:AddButton(customText or "Close", function()
			self:Hide()
		end)
	end
	env.MainMenuFrameMixin = mixin
	-- VerticalLayoutFrame (MainMenuFrameTemplates.xml:18, LayoutFrame.lua:78-88): MarkDirty lays the menu out on the next
	-- frame's OnUpdate. Layout stacks the buttons by layoutIndex, a section's space above the button after it.
	function menu.MarkDirty(self)
		self.dirty = true
		self:SetScript("OnUpdate", self.OnUpdate)
	end
	function menu.OnUpdate(self)
		if self.dirty then
			self:Layout()
		end
	end
	function menu.Layout(self)
		local top = 30
		for _, button in ipairs(active) do
			top = top + (button.topPadding or 0)
			At(button, self, 20, top)
			top = top + 36
		end
		self.dirty = false
		self:SetScript("OnUpdate", nil)
	end
	for name, method in pairs(mixin) do
		menu[name] = method
	end
	-- GameMenuFrameMixin (GameMenuFrame.lua:40-101): each show builds the list, InitButtons, then lays it out, and
	-- STORE_STATUS_CHANGED and TRIAL_STATUS_UPDATE build it again in place while it is shown.
	function menu.InitButtons(self)
		self:Reset()
		for _, label in ipairs({ "Options", "Support", "Macros", "AddOns", "Edit Mode", "Logout", "Exit Game" }) do
			self:AddButton(label)
		end
		self:AddSection(12)
		self:AddButton("Return to Game")
	end
	menu:SetScript("OnShow", function(self)
		self:InitButtons()
		self:Layout()
	end)
	menu:SetScript("OnEvent", function(self)
		self:InitButtons()
	end)
	menu:RegisterEvent("STORE_STATUS_CHANGED")
	menu:RegisterEvent("TRIAL_STATUS_UPDATE")
	menu:Reset()
	menu:Hide()
	return menu, {}
end

-- The group finder (Blizzard_LFGVanilla_ParentFrame.xml:23, 384 by 512) on its browse page, rows 312 by 36 (Browse.xml:125).
function build.groupfinder(env, B)
	local parent = B.frame("Frame", nil, "LFGParentFrame")
	parent:SetSize(384, 512)
	At(parent, env.UIParent, 160, 100)
	parent:Hide()
	local close = B.frame("Button", parent, "LFGParentFrameCloseButton")
	Anchor(close, parent, "TOPRIGHT", -4, -2)
	close:SetSize(CLOSE, CLOSE)
	B.texture(close)
	for i, label in ipairs({ "Dungeons", "Raids", "PvP" }) do
		parent["Tab" .. i] = Tab(B, parent, label, "LFGParentFrameTab" .. i)
		Anchor(parent["Tab" .. i], parent, "BOTTOMLEFT", 12 + (i - 1) * 84, -22)
	end
	parent.numTabs = 2
	parent.Tab1:Disable()
	for i, key in ipairs({ "ListingTab", "BrowsingTab", "WhoListingTab" }) do
		parent[key] = SideTab(B, parent, ICONS[6 + i])
		Anchor(parent[key], parent, "TOPLEFT", -36, -(TITLE_HEIGHT + 8 + (i - 1) * 38))
		parent[key]:SetChecked(i == 2)
	end
	local listing = Window(B, "LFGListingFrame", parent, 384, 512, "Group Finder")
	listing:SetAllPoints(parent)
	listing.BackButton, listing.PostButton = Button(B, listing, "Back", 80), Button(B, listing, "Post", 80)
	listing.ActivityView = B.frame("Frame", listing)
	listing.ActivityView.ScrollBar = ScrollBar(B, listing.ActivityView)
	listing.ActivityView.Comment = B.frame("ScrollFrame", listing.ActivityView)
	B.texture(listing.ActivityView.Comment)
	listing.ActivityView.Comment.ScrollBar = ScrollBar(B, listing.ActivityView.Comment)
	local browse = Window(B, "LFGBrowseFrame", parent, 384, 512, "Browse Groups")
	browse:SetAllPoints(parent)
	browse.CategoryDropdown = Dropdown(B, browse, "Dungeons", 150)
	At(browse.CategoryDropdown, browse, 16, 34)
	browse.ActivityDropdown = Dropdown(B, browse, "Wailing Caverns", 150)
	At(browse.ActivityDropdown, browse, 176, 34)
	browse.RefreshButton = B.frame("Button", browse)
	Anchor(browse.RefreshButton, browse, "TOPRIGHT", -16, -34)
	browse.RefreshButton:SetSize(22, 22)
	browse.RefreshButton.Icon = Icon(B, browse.RefreshButton, ICONS[19])
	browse.ScrollBox = ScrollBox(B, browse)
	Fill(browse.ScrollBox, browse, 16, 66, 30, 60)
	browse.ScrollBar = ScrollBar(B, browse)
	Anchor(browse.ScrollBar, browse, "TOPRIGHT", -14, -66)
	browse.ScrollBar:SetHeight(380)
	local rows = {}
	for i, entry in ipairs({ { "Thargor", "Tank, 2 / 5", true }, { "Riverglades", "Healer wanted, 3 / 5" }, { "Zul'tak", "DPS, 4 / 5" }, { "Morgla", "Any role, 1 / 5" }, { "Krek", "Tank, 3 / 5" }, { "Shazi", "Healer, 2 / 5" } }) do
		local row = Row(B, browse.ScrollBox, 36)
		row.ResultBG = B.texture(row, "BACKGROUND")
		row.Selected = B.texture(row)
		row.Selected:SetShown(entry[3] == true)
		row.Highlight = B.texture(row, "HIGHLIGHT")
		row.Name = Text(B.text(row), entry[1], "TOPLEFT", row, "TOPLEFT", 8, -4)
		row.ActivityName = Text(B.text(row), entry[2], "BOTTOMLEFT", row, "BOTTOMLEFT", 8, 4)
		rows[i] = row
		browse.ScrollBox.AddRow(row, {})
	end
	Stack(rows, browse.ScrollBox, 0, 2)
	browse.SendMessageButton = Button(B, browse, "Send Message", 110)
	Anchor(browse.SendMessageButton, browse, "BOTTOMLEFT", 16, 30)
	browse.GroupInviteButton = Button(B, browse, "Invite", 90)
	Anchor(browse.GroupInviteButton, browse, "BOTTOMRIGHT", -16, 30)
	local who = Window(B, "LFGWhoListFrame", parent, 384, 512, "Who")
	who.EditBox = EditBox(B, who, "", 200)
	who.FilterDropdown = Dropdown(B, who, "", 120)
	return parent, { show = { parent, browse }, bounds = { parent, parent.ListingTab, parent.Tab1 } }
end

-- The mailbox (MailFrame.xml:277, ButtonFrameTemplate) with its inbox and the open letter beside it (MailFrame.xml:898).
function build.mail(env, B)
	local mail = Window(B, "MailFrame", nil, 338, 424, "Mailbox", { inset = { top = 60, bottom = 30 } })
	At(mail, env.UIParent, 120, 120)
	mail.numTabs = 2
	for i, label in ipairs({ "Inbox", "Send Mail" }) do
		local tab = Tab(B, mail, label, "MailFrameTab" .. i)
		Anchor(tab, mail, "BOTTOMLEFT", 12 + (i - 1) * 84, -22)
	end
	env.MailFrameTab1:Disable()
	local inbox = B.frame("Frame", mail, "InboxFrame")
	inbox:SetAllPoints(mail.Inset)
	B.texture(inbox)
	local letters = { { "Auctioneer Grizzlin", "Auction successful: Rugged Hide", 2 }, { "Thargor", "Loot from the raid", 4 }, { "Riverglades", "Thanks for the help!", 1 }, { "Gazlowe", "Your order is ready", 3 }, { "Zul'tak", "Guild meeting tonight", 1 } }
	for i = 1, 7 do
		local item = B.frame("Frame", inbox, "MailItem" .. i)
		item:SetSize(305, 45)
		At(item, inbox, 8, 6 + (i - 1) * 47)
		B.texture(item)
		local letter = letters[i]
		if letter then
			item.Button = Item(B, item, ICONS[i + 14], 37, "MailItem" .. i .. "Button")
			Anchor(item.Button, item, "LEFT", 2, 0)
			env["MailItem" .. i .. "ButtonCODBackground"] = B.texture(item.Button)
			Text(B.text(item), letter[1], "TOPLEFT", item, "TOPLEFT", 48, -6)
			Text(B.text(item), letter[2], "BOTTOMLEFT", item, "BOTTOMLEFT", 48, 8)
		else
			item:Hide()
		end
	end
	inbox.PrevPageButton = B.frame("Button", inbox)
	inbox.NextPageButton = B.frame("Button", inbox)
	Anchor(inbox.PrevPageButton, mail, "BOTTOMLEFT", 20, 6)
	Anchor(inbox.NextPageButton, mail, "BOTTOMRIGHT", -20, 6)
	inbox.PrevPageButton:SetSize(20, 20)
	inbox.NextPageButton:SetSize(20, 20)
	B.texture(inbox.PrevPageButton)
	B.texture(inbox.NextPageButton)
	inbox.OpenAllMail = Button(B, inbox, "Open All", 100)
	Anchor(inbox.OpenAllMail, mail, "BOTTOM", 0, 5)
	local send = B.frame("Frame", mail, "SendMailFrame")
	send:SetAllPoints(mail)
	send:Hide()
	B.texture(send)
	-- MailFrame.xml:593 and :681: the To box, 109 by 25 at 90 in and 30 down, and the Subject box, 220 by 20, hung
	-- from its bottom left, each in ChatFontNormal with its label 12 to its left. Neither sets text insets, so the
	-- typed text starts on the box's left edge; Blizzard's border art reaches 8 past it.
	local name = Typed(B, send, "Thargor", 109, 25, "SendMailNameEditBox", "ChatFontNormal")
	At(name, send, 90, 30)
	Text(B.text(name), "To:", "RIGHT", name, "LEFT", -12, 0)
	local subject = Typed(B, send, "Hide from the raid", 220, 20, "SendMailSubjectEditBox", "ChatFontNormal")
	Anchor(subject, name, "TOPLEFT", "BOTTOMLEFT", 0, 0)
	Text(B.text(subject), "Subject:", "RIGHT", subject, "LEFT", -12, 0)
	-- MailFrame.xml:693-713: the Subject box's border art, an 8-unit cap 8 left of the box, a 221-unit middle and an
	-- 8-unit cap, so it ends 9 units past the box's right edge.
	local last
	for _, piece in ipairs({ { "Left", 8 }, { "Middle", 221 }, { "Right", 8 } }) do
		local art = B.texture(subject, "BACKGROUND")
		art:SetSize(piece[2], 20)
		if last then
			Anchor(art, last, "LEFT", "RIGHT", 0, 0)
		else
			Anchor(art, subject, "TOPLEFT", -8, 0)
		end
		env["SendMailSubjectEditBox" .. piece[1]] = art
		last = art
	end
	-- MailFrame.xml:660: the postage, its money frame 4 in from the right and 34 down with its label to the left.
	Text(B.text(send), "Postage: 30", "TOPRIGHT", send, "TOPRIGHT", -4, -34)
	-- MailFrame.xml:744-791: the send money label 15 in and 37 up from the bottom, the money frame 5 in and 3 under it,
	-- the send and cash on delivery switches 20 past its right, each a 16 square radio button with its label 5 past it
	-- (CheckButtonTemplates.xml:4-10). The money row holds the widest gold amount its box accepts, seven digits
	-- (MoneyInputFrame.xml:80).
	local sendMoney = B.frame("Frame", send, "SendMailMoneyButton")
	sendMoney:SetSize(37, 37)
	Anchor(sendMoney, send, "BOTTOMLEFT", 15, 37)
	local moneyText = Text(B.text(sendMoney), "Send Money", "TOPLEFT", sendMoney, "TOPLEFT", 0, -5)
	local money = B.frame("Frame", sendMoney, "SendMailMoney")
	Anchor(money, moneyText, "TOPLEFT", "BOTTOMLEFT", 5, -3)
	MoneyRow(B, money, "9999999")
	local function Radio(label, global)
		local radio = Check(B, sendMoney, label, global)
		radio:SetSize(16, 16)
		Anchor(radio.Label, radio, "LEFT", "RIGHT", 5, 0)
		return radio
	end
	Anchor(Radio("Send Money", "SendMailSendMoneyButton"), money, "TOPLEFT", "TOPRIGHT", 20, 12)
	Anchor(Radio("C.O.D.", "SendMailCODButton"), env.SendMailSendMoneyButton, "TOPLEFT", "BOTTOMLEFT", 0, 1)
	env.SendMailCancelButton = Button(B, send, "Cancel", 80)
	env.SendMailMailButton = Button(B, send, "Send", 80)
	Anchor(env.SendMailCancelButton, send, "BOTTOMRIGHT", -7, 4)
	Anchor(env.SendMailMailButton, env.SendMailCancelButton, "RIGHT", "LEFT", 0, 0)
	local inset = B.frame("Frame", send, "SendMailMoneyInset")
	inset.NineSlice = B.frame("Frame", inset)
	B.texture(inset.NineSlice)
	inset.Bg = B.texture(inset, "BACKGROUND")
	env.SendMailMoneyBg = B.texture(send)
	-- MailFrame.xml:513 and MailFrame.lua:1386: the body's scroll frame, 296 wide at 8 in and 83 down, 198 high with
	-- one row of attachment slots under it; its scroll bar 10 past its right edge (scrollBarX). The compose box, in
	-- MailTextFontNormal (MailFont_Large, FRIZQT__ at 15, inked 0.18, 0.12, 0.06 for the parchment), is 270 wide at
	-- 20 in and 10 down in the scroll child.
	local sendScroll = B.frame("ScrollFrame", send, "SendMailScrollFrame")
	At(sendScroll, send, 8, 83, 296, 198)
	B.texture(sendScroll)
	sendScroll.ScrollBar = ScrollBar(B, sendScroll)
	Anchor(sendScroll.ScrollBar, sendScroll, "TOPLEFT", "TOPRIGHT", 10, -4)
	sendScroll.ScrollBar:SetHeight(198 - 7)
	local child = B.frame("Frame", sendScroll, "SendMailScrollChildFrame")
	At(child, sendScroll, 0, 0, 300, 198)
	local compose = Typed(B, child, "Here is the hide you rolled on. Good fight last night, see you at the Crossroads.\n\n- Thargor", 270, 200, "SendMailBodyEditBox")
	At(compose, child, 20, 10)
	compose:SetMultiLine(true)
	compose:SetFont("Fonts\\FRIZQT__.TTF", 15, "")
	compose:SetTextColor(0.18, 0.12, 0.06)
	-- MailFrame.lua:1370-1413 (SendMailFrame_Update): with nothing attached, one row of seven 37-unit slots, 45 apart
	-- from 15 in, their tops 127 up from the form's bottom, 16 under the body; the other five slots hidden. An attached
	-- item's icon is the slot's normal texture (MailFrame.lua:1298), which the client makes on the first
	-- SetNormalTexture and GetNormalTexture returns as a Texture.
	for i = 1, 12 do
		local slot = Item(B, send, nil, 37, "SendMailAttachment" .. i)
		local normal
		function slot:SetNormalTexture(asset)
			normal = normal or B.texture(self, "ARTWORK")
			normal:SetTexture(asset)
		end
		function slot:GetNormalTexture()
			return normal
		end
		slot:SetPoint("TOPLEFT", send, "BOTTOMLEFT", 15 + (i - 1) * 45, 127)
		if i > 7 then
			slot:Hide()
		end
	end

	local letter = Window(B, "OpenMailFrame", nil, 338, 424, "Open Mail", { inset = { top = 60, bottom = 30 } })
	Anchor(letter, mail, "TOPLEFT", "TOPRIGHT", 16, 0)
	local scroll = B.frame("ScrollFrame", letter, "OpenMailScrollFrame")
	Fill(scroll, letter.Inset, 6, 6, 6, 60)
	B.texture(scroll)
	scroll.ScrollBar = ScrollBar(B, scroll)
	Anchor(scroll.ScrollBar, scroll, "TOPRIGHT", -2, -4)
	scroll.ScrollBar:SetHeight(200)
	Text(B.text(scroll), "Subject: Loot from the raid", "TOPLEFT", scroll, "TOPLEFT", 10, -10)
	-- MailFrame.xml:1010: the body is 276 wide from 10 in; in the game it is a SimpleHTML, here a font string the
	-- renderer can draw.
	local body = Text(B.text(scroll), "Here is the hide you rolled on. Good fight last night, see you at the Crossroads.\n\n- Thargor", "TOPLEFT", scroll, "TOPLEFT", 10, -36)
	body:SetWidth(276)
	body:SetHeight(60)
	env.OpenMailBodyText = body
	local letterButton = Item(B, letter, ICONS[20], 37, "OpenMailLetterButton")
	Anchor(letterButton, letter.Inset, "BOTTOMLEFT", 10, 10)
	local moneyButton = Item(B, letter, ICONS[21], 37, "OpenMailMoneyButton")
	Anchor(moneyButton, letterButton, "LEFT", "RIGHT", 6, 0)
	for i = 1, 3 do
		local attachment = Item(B, letter, ICONS[22 + i], 37, "OpenMailAttachmentButton" .. i)
		Anchor(attachment, moneyButton, "LEFT", "RIGHT", 6 + (i - 1) * 43, 0)
	end
	for i, entry in ipairs({ { "OpenMailReplyButton", "Reply" }, { "OpenMailDeleteButton", "Delete" }, { "OpenMailReportSpamButton", "Report Spam" }, { "OpenMailCancelButton", "Close" } }) do
		local button = Button(B, letter, entry[2], 74)
		env[entry[1]] = button
		Anchor(button, letter, "BOTTOMLEFT", 8 + (i - 1) * 80, 6)
	end
	Anchor(env.OpenMailCancelButton, letter, "BOTTOMRIGHT", -6, 4)
	Anchor(env.OpenMailDeleteButton, env.OpenMailCancelButton, "RIGHT", "LEFT", 0, 0)
	Anchor(env.OpenMailReplyButton, env.OpenMailDeleteButton, "RIGHT", "LEFT", 0, 0)
	Anchor(env.OpenMailReportSpamButton, letter, "BOTTOMLEFT", 8, 4)
	return mail, { show = { mail, letter }, bounds = { mail, letter, env.MailFrameTab1 } }
end

-- The merchant (Vanilla/MerchantFrame.xml:89, 336 by 444) with its 153 by 44 item rows (MerchantFrame.xml:4).
function build.merchant(env, B)
	local merchant = Window(B, "MerchantFrame", nil, 336, 444, "Gazlowe", { inset = { top = 60, bottom = 60 } })
	At(merchant, env.UIParent, 120, 120)
	merchant.numTabs = 2
	for i, label in ipairs({ "Merchant", "Buyback" }) do
		local tab = Tab(B, merchant, label, "MerchantFrameTab" .. i)
		Anchor(tab, merchant, "BOTTOMLEFT", 12 + (i - 1) * 84, -22)
	end
	env.MerchantFrameTab1:Disable()
	merchant.FilterDropdown = Dropdown(B, merchant, "All", 110)
	Anchor(merchant.FilterDropdown, merchant, "TOPRIGHT", -30, -34)
	local goods = {
		{ "Rugged Hide", "4g 12s", 2 }, { "Heavy Silk Bandage", "48s", 1 }, { "Greater Healing Potion", "1g 20s", 1 },
		{ "Steel Weapon Chain", "2g 80s", 2 }, { "Thorium Bar", "3g", 1 }, { "Ironfeather", "6g 40s", 3 },
		{ "Dense Grinding Stone", "18s", 1 }, { "Flask of Oil", "12s", 1 }, { "Runecloth", "90s", 1 }, { "Enchanted Thorium", "14g", 4 },
	}
	for i, good in ipairs(goods) do
		local slot = B.frame("Frame", merchant, "MerchantItem" .. i)
		slot:SetSize(153, 44)
		local column, row = (i - 1) % 2, math.floor((i - 1) / 2)
		At(slot, merchant.Inset, 8 + column * 160, 8 + row * 50)
		slot.SlotTexture = B.texture(slot)
		slot.ItemButton = Item(B, slot, ICONS[i], 37)
		Anchor(slot.ItemButton, slot, "LEFT", 3, 0)
		-- MerchantFrame.xml:19: the name is GameFontNormalSmall in a 100 by 30 box from the icon's right, so a
		-- long name wraps to its second line above the price.
		slot.Name = Text(B.add(slot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")), good[1], "TOPLEFT", slot, "TOPLEFT", 46, -1)
		slot.Name:SetSize(100, 30)
		slot.Name:SetJustifyH("LEFT")
		slot.Name:SetJustifyV("TOP")
		slot.MoneyFrame = Text(B.text(slot), good[2], "BOTTOMLEFT", slot, "BOTTOMLEFT", 46, 4)
	end
	local tokenSlot = env.MerchantItem2
	tokenSlot.SlotTexture:SetSize(64, 64)
	Anchor(tokenSlot.SlotTexture, tokenSlot, "TOPLEFT", -13, 13)
	tokenSlot.NameFrame = B.add(tokenSlot:CreateTexture("MerchantItem2NameFrame", "BACKGROUND"))
	tokenSlot.NameFrame:SetSize(128, 78)
	Anchor(tokenSlot.NameFrame, tokenSlot.SlotTexture, "LEFT", "RIGHT", -9, -18)
	tokenSlot.AltCurrencyFrame = B.frame("Frame", tokenSlot, "MerchantItem2AltCurrencyFrame")
	tokenSlot.AltCurrencyFrame:SetSize(90, 16)
	Text(B.text(tokenSlot.AltCurrencyFrame), "6 marks", "LEFT", tokenSlot.AltCurrencyFrame, "LEFT")
	tokenSlot.MoneyFrame:Hide()
	env.MerchantFrame_UpdateMerchantInfo = function()
		if tokenSlot.MoneyFrame:IsShown() then
			Anchor(tokenSlot.AltCurrencyFrame, tokenSlot.MoneyFrame, "LEFT", "RIGHT", -12, 0)
		else
			Anchor(tokenSlot.AltCurrencyFrame, tokenSlot.NameFrame, "BOTTOMLEFT", 2, 31)
		end
	end
	env.MerchantFrame_UpdateMerchantInfo()
	merchant:SetScript("OnShow", function() env.MerchantFrame_UpdateMerchantInfo() end)
	local buyback = B.frame("Frame", merchant, "MerchantBuyBackItem")
	buyback:SetSize(153, 44)
	Anchor(buyback, merchant.Inset, "BOTTOMLEFT", 8, 8)
	buyback.ItemButton = Item(B, buyback, ICONS[15], 37)
	Anchor(buyback.ItemButton, buyback, "LEFT", 3, 0)
	-- MerchantFrame.lua:417-425: the slot shows the item sold last, its name and buyback price, as the goods do.
	buyback.Name = Text(B.add(buyback:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")), "Linen Cloth", "TOPLEFT", buyback, "TOPLEFT", 46, -1)
	buyback.Name:SetSize(100, 30)
	buyback.Name:SetJustifyH("LEFT")
	buyback.Name:SetJustifyV("TOP")
	buyback.MoneyFrame = Text(B.text(buyback), "8c", "BOTTOMLEFT", buyback, "BOTTOMLEFT", 46, 4)
	local x = 180
	for _, name in ipairs({ "MerchantRepairItemButton", "MerchantRepairAllButton", "MerchantGuildBankRepairButton", "MerchantSellAllJunkButton" }) do
		local button = B.frame("Button", merchant, name)
		button:SetSize(32, 32)
		Anchor(button, merchant.Inset, "BOTTOMLEFT", x, 14)
		button.slot = B.texture(button)
		button.Icon = Icon(B, button, ICONS[24])
		x = x + 36
	end
	Anchor(env.MerchantRepairAllButton, merchant, "BOTTOMRIGHT", "BOTTOMLEFT", 172, 11)
	Anchor(env.MerchantRepairItemButton, env.MerchantRepairAllButton, "RIGHT", "LEFT", -2, 0)
	Anchor(env.MerchantGuildBankRepairButton, env.MerchantRepairAllButton, "LEFT", "RIGHT", 4, 0)
	for _, name in ipairs({ "MerchantExtraCurrencyInset", "MerchantMoneyInset" }) do
		local inset = B.frame("Frame", merchant, name)
		inset.NineSlice = B.frame("Frame", inset)
		B.texture(inset.NineSlice)
		inset.Bg = B.texture(inset, "BACKGROUND")
	end
	Anchor(env.MerchantMoneyInset, merchant, "BOTTOMRIGHT", -8, 30)
	env.MerchantMoneyInset:SetSize(170, 24)
	Text(B.text(env.MerchantMoneyInset), "143g 82s 17c", "RIGHT", env.MerchantMoneyInset, "RIGHT", -8, 0)
	Anchor(env.MerchantExtraCurrencyInset, merchant, "BOTTOMLEFT", 8, 30)
	env.MerchantExtraCurrencyInset:SetSize(60, 24)
	env.MerchantExtraCurrencyBg = B.texture(merchant)
	env.MerchantMoneyBg = B.texture(merchant)
	for i, name in ipairs({ "MerchantPrevPageButton", "MerchantNextPageButton" }) do
		local button = B.frame("Button", merchant, name)
		button:SetSize(20, 20)
		Anchor(button, merchant.Inset, i == 1 and "BOTTOMLEFT" or "BOTTOMRIGHT", i == 1 and 180 or -8, -4)
		B.texture(button)
	end
	Text(B.text(merchant), "Page 1", "BOTTOM", merchant.Inset, "BOTTOM", 60, -4)
	return merchant, { bounds = { merchant, env.MerchantFrameTab1 } }
end

-- A ProfessionsRankBarTemplate bar: Background, Fill, Border, the Rank text.
local function RankBar(B, parent, w, label)
	local bar = B.frame("Frame", parent)
	bar:SetSize(w, 16)
	bar.Background = B.texture(bar)
	bar.Fill = B.texture(bar)
	bar.Border = B.texture(bar)
	bar.Rank = B.frame("Frame", bar)
	bar.Rank:SetAllPoints(bar)
	bar.Rank.Text = Text(B.text(bar.Rank), label, "CENTER", bar.Rank)
	bar.ratio = 0.62
	function bar:Update(info)
		self.Rank.Text:SetText(info.skillLevel)
	end
	return bar
end

-- The professions window (Blizzard_ProfessionsFrame.xml:5, 658 tall; its width is the crafting page's).
function build.professions(env, B)
	local f = Window(B, "ProfessionsFrame", nil, 942, 658, "Blacksmithing")
	At(f, env.UIParent, 100, 80)
	f.ProfessionsOverviewTab = SideTab(B, f, ICONS[22])
	Anchor(f.ProfessionsOverviewTab, f, "TOPLEFT", -36, -(TITLE_HEIGHT + 8))
	f.rightProfessionTabs = { SideTab(B, f, ICONS[23]), SideTab(B, f, ICONS[24]) }
	for i, tab in ipairs(f.rightProfessionTabs) do
		Anchor(tab, f, "TOPLEFT", -36, -(TITLE_HEIGHT + 46 + (i - 1) * 38))
		tab:SetChecked(i == 1)
	end
	local page = B.frame("Frame", f)
	f.CraftingPage = page
	Fill(page, f, 0, TITLE_HEIGHT, 0, 0)
	B.texture(page)
	local list = B.frame("Frame", page)
	page.RecipeList = list
	Fill(list, page, 12, 40, 660, 12)
	list.BackgroundNineSlice = B.frame("Frame", list)
	B.texture(list.BackgroundNineSlice)
	list.SearchBox = EditBox(B, list, "Search recipes", 180)
	At(list.SearchBox, list, 8, 8)
	list.FilterDropdown = Dropdown(B, list, "Filter", 70)
	Anchor(list.FilterDropdown, list, "TOPRIGHT", -8, -8)
	list.ScrollBar = ScrollBar(B, list)
	Anchor(list.ScrollBar, list, "TOPRIGHT", -6, -40)
	list.ScrollBar:SetHeight(520)
	for i, recipe in ipairs({ "Weapons", "  Thorium Greatsword", "  Steel Weapon Chain", "  Heavy Mithril Axe", "Armor", "  Thorium Helm", "  Mithril Scale Pants", "  Steel Plate Helm", "Misc", "  Dense Grinding Stone" }) do
		Text(B.text(list), recipe, "TOPLEFT", list, "TOPLEFT", 12, -(44 + (i - 1) * 22))
	end
	local form = B.frame("Frame", page)
	page.SchematicForm = form
	Fill(form, page, 290, 40, 12, 60)
	form.Background, form.MinimalBackground = B.texture(form, "BACKGROUND"), B.texture(form, "BACKGROUND")
	form.NineSlice = B.frame("Frame", form)
	B.texture(form.NineSlice)
	Text(B.text(form), "Thorium Greatsword", "TOPLEFT", form, "TOPLEFT", 60, -16)
	Text(B.text(form), "Two-Handed Sword   Requires Blacksmithing 285", "TOPLEFT", form, "TOPLEFT", 60, -40)
	local output = Item(B, form, ICONS[13], 44)
	At(output, form, 10, 12)
	Text(B.text(form), "Reagents", "TOPLEFT", form, "TOPLEFT", 16, -80)
	for i, reagent in ipairs({ "Thorium Bar x12", "Dense Grinding Stone x4", "Rugged Leather x2" }) do
		local slot = Item(B, form, ICONS[14 + i], 32)
		At(slot, form, 16, 100 + (i - 1) * 40)
		Text(B.text(form), reagent, "LEFT", slot, "RIGHT", 10, 0)
	end
	page.RankBar = RankBar(B, page, 320, "262 / 300")
	Anchor(page.RankBar, page, "TOP", 150, -10)
	-- Blizzard_ProfessionsCrafting.xml:203 and .lua:255-258: the craft amount, a NumericInputSpinnerTemplate
	-- (InputBoxTemplates.xml:276) 31 by 20 holding three digits in ChatFontNormal with no text insets, 30 left of the
	-- create button, its 23 by 22 arrows on either side (the decrement 6 off its left), the create all button 30 left of
	-- it.
	page.CreateButton = Button(B, page, "Create", 90)
	Anchor(page.CreateButton, page, "BOTTOMRIGHT", -12, 18)
	local amount = Typed(B, page, "100", 31, 20, nil, "ChatFontNormal")
	-- SetWidth gives test-perf-fights Blizzard's width to replay on the box the skin widens, as MoneyRow does.
	amount:SetWidth(31)
	Anchor(amount, page.CreateButton, "RIGHT", "LEFT", -30, 0)
	page.CreateMultipleInputBox = amount
	for _, key in ipairs({ "IncrementButton", "DecrementButton" }) do
		local button = B.frame("Button", amount)
		button:SetSize(23, 22)
		if key == "IncrementButton" then
			Anchor(button, amount, "LEFT", "RIGHT", 0, 0)
		else
			Anchor(button, amount, "RIGHT", "LEFT", -6, 0)
		end
		B.texture(button)
		amount[key] = button
	end
	page.CreateAllButton = Button(B, page, "Create All", 130)
	Anchor(page.CreateAllButton, amount, "RIGHT", "LEFT", -30, 0)
	for i, key in ipairs({ "Prof0ToolSlot", "Prof0Gear0Slot", "Prof0Gear1Slot" }) do
		page[key] = Item(B, page, ICONS[25 + i], 36)
		Anchor(page[key], page, "BOTTOMLEFT", 300 + (i - 1) * 42, 14)
	end
	f.BookPage = B.frame("Frame", f)
	f.BookPage:Hide()
	f.BookPage.ProfessionsContentFrame = B.frame("Frame", f.BookPage)
	return f, { bounds = { f, f.ProfessionsOverviewTab } }
end

-- The trainer (Blizzard_TrainerUI.xml:150, ButtonFrameTemplate): the skill bar, the filter, category and skill rows.
function build.trainer(env, B)
	local trainer = Window(B, "ClassTrainerFrame", nil, 338, 424, "Rupert Boch", { inset = { top = 60, bottom = 26 } })
	At(trainer, env.UIParent, 120, 120)
	-- Blizzard_TrainerUI.xml:167: the skill bar is 130 by 18 at (64, -35) and reads "rank/max"
	-- (Blizzard_TrainerUI.lua:565); the skill line's name comes from GetTrainerServiceSkillLine.
	local bar = StatusBar(B, trainer, 130, 18, 0.62)
	env.ClassTrainerStatusBar = bar
	At(bar, trainer, 64, 35)
	bar.rankText = Text(B.text(bar), "186/300", "CENTER", bar)
	env.GetNumTrainerServices = function()
		return 4
	end
	env.GetTrainerServiceSkillLine = function()
		return "Polearms"
	end
	trainer.FilterDropdown = Dropdown(B, trainer, "Available", 100)
	Anchor(trainer.FilterDropdown, trainer, "TOPRIGHT", -12, -60)
	trainer.ScrollBar = ScrollBar(B, trainer)
	trainer.ScrollBox = ScrollBox(B, trainer)
	At(trainer.ScrollBox, trainer.Inset, 5, 5, 302, 330)
	function trainer.ScrollBox:GetWidth()
		local left, right = self:GetLeft(), self:GetRight()
		return left and right and right - left or self._width
	end
	trainer.ScrollBox:SetClipsChildren(true)
	trainer.ScrollBox:EnableMouseWheel(true)
	trainer.ScrollBar:ClearAllPoints()
	trainer.ScrollBar:SetPoint("TOPLEFT", trainer.ScrollBox, "TOPRIGHT", 5, -2)
	trainer.ScrollBar:SetPoint("BOTTOMLEFT", trainer.ScrollBox, "BOTTOMRIGHT", 5, -2)
	local rows = {}
	local function Skill(name, requires, cost, id, upgrade)
		local row = upgrade and B.frame("Button", trainer) or Row(B, trainer.ScrollBox, 47)
		if upgrade then At(row, trainer.Inset, 6, 5, 316, 40) end
		row.icon = Icon(B, row, id)
		row.icon:ClearAllPoints()
		row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.icon:SetSize(36, 36)
		row.selectedTex = B.texture(row)
		row.selectedTex:Hide()
		row.name = Text(B.text(row), name, "TOPLEFT", row.icon, "TOPRIGHT", 6, -1)
		row.name:SetSize(220, 12)
		row.name:SetWordWrap(false)
		row.name:SetJustifyH("LEFT")
		row.subText = Text(B.text(row), requires, "LEFT", row.name, "LEFT", 0, -19)
		row.subText:SetSize(240, 30)
		row.subText:SetJustifyH("LEFT")
		row.nameSubText = Text(B.text(row), "", "BOTTOMLEFT", row.name, "BOTTOMRIGHT", 5, -1)
		row.money = B.frame("Frame", row)
		row.money:SetSize(28, 14)
		Anchor(row.money, row, "TOPRIGHT", 5, -7)
		Text(B.text(row.money), cost, "RIGHT", row.money)
		if not upgrade then
			rows[#rows + 1] = row
			trainer.ScrollBox.AddRow(row, { skillIndex = #rows })
		end
		return row
	end
	Skill("Demon Skin (Rank 2)", "Requires: Level 10, Demon Skin (Rank 1)", "3s", 136185)
	Skill("Drain Soul (Rank 1)", "Requires: Level 10", "3s", 136163)
	Skill("Immolate (Rank 2)", "Requires: Level 10, Immolate (Rank 1)", "3s", 135817)
	Skill("Create Healthstone (Rank 1)", "Requires: Level 10, Drain Soul (Rank 1)", "3s", 135230)
	Skill("Curse of Weakness (Rank 2)", "Requires: Level 12, Curse of Weakness (Rank 1)", "8s", 136138)
	Skill("Health Funnel (Rank 1)", "Requires: Level 12", "8s", 136168)
	Skill("Shadow Bolt (Rank 3)", "Requires: Level 12, Shadow Bolt (Rank 2)", "8s", 136197)
	trainer.skillStepButton = Skill("Expert Tailoring", "Requires: Level 20, Journeyman Tailoring (125)", "5g", 136249, true)
	trainer.skillStepButton:Hide()
	local view = {}
	function view:SetElementExtentCalculator(calculator) self.calculator = calculator end
	function trainer.ScrollBox:GetView() return view end
	function trainer.ScrollBox:FullUpdate()
		for i, row in ipairs(rows) do
			if view.calculator then
				row:SetHeight(view.calculator(i, { GetData = function() return row._data end }))
			end
		end
		Stack(rows, self, 1, 0)
	end
	trainer.ScrollBox:FullUpdate()
	trainer.TrainButton = Button(B, trainer, "Train", 90)
	env.ClassTrainerTrainButton = trainer.TrainButton
	Anchor(trainer.TrainButton, trainer, "BOTTOMRIGHT", -10, 10)
	trainer.money = B.frame("Frame", trainer)
	trainer.money:SetSize(130, 14)
	Anchor(trainer.money, trainer, "BOTTOMLEFT", 12, 0)
	Text(B.text(trainer.money), "30s 28c", "RIGHT", trainer.money)
	trainer.bottomInset = B.frame("Frame", trainer)
	Fill(trainer.bottomInset, trainer, 4, 374, 6, 10)
	trainer.bottomInset.NineSlice = B.frame("Frame", trainer.bottomInset)
	B.texture(trainer.bottomInset.NineSlice)
	trainer.bottomInset.Bg = B.texture(trainer.bottomInset, "BACKGROUND")
	trainer.bottomInset:Hide()
	env.ClassTrainerFrame_Update = function()
		local upgrade = trainer.skillStepButton:IsShown()
		At(trainer.ScrollBox, trainer.Inset, 5, upgrade and 55 or 5, 302, upgrade and 278 or 330)
		trainer.ScrollBox:FullUpdate()
	end
	trainer:SetScript("OnShow", function() env.ClassTrainerFrame_Update() end)
	if os.getenv("RENDER_TRAINER_PROFESSION") == "1" then
		trainer.skillStepButton:Show()
		env.ClassTrainerFrame_Update()
	end
	env.ClassTrainerFrame_InitCategoryButton = function() end
	env.ClassTrainerFrame_SetTrainButtonEnabled = function() end
	return trainer, {}
end

-- The addon list (AddonList.xml:121, 600 by 550).
function build.addonlist(env, B)
	local f = Window(B, "AddonList", nil, 600, 550, "AddOns", { inset = { top = 64, bottom = 60 } })
	At(f, env.UIParent, 120, 100)
	f.Dropdown = Dropdown(B, f, "Valerin", 150)
	At(f.Dropdown, f, 14, 32)
	f.ForceLoad = Check(B, f, "Load out of date AddOns")
	At(f.ForceLoad, f, 180, 32)
	f.SearchBox = EditBox(B, f, "Search", 160)
	Anchor(f.SearchBox, f, "TOPRIGHT", -14, -32)
	-- InputBoxTemplates.xml (SearchBoxTemplate): the magnifying glass atlas, 10 square, 1 in from the left.
	f.SearchBox.searchIcon = B.add(f.SearchBox:CreateTexture(nil, "OVERLAY"))
	f.SearchBox.searchIcon:SetAtlas("common-search-magnifyingglass")
	Anchor(f.SearchBox.searchIcon, f.SearchBox, "LEFT", 1, -1)
	f.SearchBox.searchIcon:SetSize(10, 10)
	f.SearchBox.Instructions:ClearAllPoints()
	f.SearchBox.Instructions:SetPoint("LEFT", f.SearchBox, "LEFT", 16, 0)
	f.Performance = B.frame("Frame", f)
	Anchor(f.Performance, f, "BOTTOMLEFT", 14, 36)
	f.Performance:SetSize(260, 20)
	f.Performance.Header = Text(B.text(f.Performance), "Performance", "LEFT", f.Performance, "LEFT", 0, 0)
	f.Performance.Current = Text(B.text(f.Performance), "12.4 ms per frame", "RIGHT", f.Performance, "RIGHT", 0, 0)
	f.Performance.Divider = B.texture(f.Performance)
	for i, entry in ipairs({ { "CancelButton", "Cancel" }, { "OkayButton", "Okay" }, { "EnableAllButton", "Enable All" }, { "DisableAllButton", "Disable All" } }) do
		local button = Button(B, f, entry[2], 90)
		f[entry[1]] = button
		if i <= 2 then
			Anchor(button, f, "BOTTOMRIGHT", -14 - (2 - i) * 96, 10)
		else
			Anchor(button, f, "BOTTOMLEFT", 14 + (i - 3) * 96, 10)
		end
	end
	Anchor(f.CancelButton, f, "BOTTOMRIGHT", -4, 4)
	Anchor(f.OkayButton, f.CancelButton, "TOPRIGHT", "TOPLEFT", 0, 0)
	Anchor(f.EnableAllButton, f, "BOTTOMLEFT", 4, 4)
	Anchor(f.DisableAllButton, f.EnableAllButton, "TOPLEFT", "TOPRIGHT", 0, 0)
	f.ScrollBar = ScrollBar(B, f)
	Anchor(f.ScrollBar, f.Inset, "TOPRIGHT", -4, -4)
	f.ScrollBar:SetHeight(400)
	f.ScrollBox = ScrollBox(B, f)
	Fill(f.ScrollBox, f.Inset, 4, 4, 18, 4)
	local rows = {}
	local function Category(title)
		local row = Row(B, f.ScrollBox, 24)
		row.Title = Text(B.text(row), title, "LEFT", row, "LEFT", 26, 0)
		row.CollapseExpand = B.frame("Button", row)
		Anchor(row.CollapseExpand, row, "LEFT", 4, 0)
		row.CollapseExpand:SetSize(16, 16)
		row.CollapseExpand.Art = B.texture(row.CollapseExpand)
		row:SetHighlightTexture(B.texture(row, "HIGHLIGHT"))
		rows[#rows + 1] = row
		f.ScrollBox.AddRow(row, {})
	end
	local function Entry(title, status, on, load)
		local row = Row(B, f.ScrollBox, 24)
		row.Title = Text(B.text(row), title, "LEFT", row, "LEFT", 40, 0)
		row.Status = Text(B.text(row), status, "RIGHT", row, "RIGHT", -120, 0)
		row.Reload = B.text(row)
		row.Reload:Hide()
		row:SetHighlightTexture(B.texture(row, "HIGHLIGHT"))
		local check = B.frame("CheckButton", row)
		row.Enabled = check
		Anchor(check, row, "LEFT", 12, 0)
		check:SetSize(20, 20)
		check.CheckedTexture = B.texture(check, "ARTWORK")
		B.texture(check, "BACKGROUND")
		check:SetChecked(on)
		if load then
			row.LoadAddonButton = Button(B, row, "Load AddOn", 90, 18)
			Anchor(row.LoadAddonButton, row, "RIGHT", -8, 0)
		end
		rows[#rows + 1] = row
		f.ScrollBox.AddRow(row, {})
	end
	Category("KstyleUI")
	Entry("KstyleUI", "Loaded", true)
	Entry("KstyleUI Skins", "Loaded", true)
	Entry("KstyleUI Icons", "Load on demand", false, true)
	Category("Other")
	Entry("RestedXP Guides", "Loaded", true)
	Entry("Details! Damage Meter", "Disabled", false)
	Entry("WeakAuras", "Loaded", true)
	Stack(rows, f.ScrollBox, 0, 2)
	return f, {}
end

-- The guild and communities window (CommunitiesFrame.xml:304, 814 by 426).
function build.communities(env, B)
	local f = Window(B, "CommunitiesFrame", nil, 814, 426, "Warsong Outriders")
	At(f, env.UIParent, 120, 140)
	f.PortraitOverlay = B.frame("Frame", f)
	B.texture(f.PortraitOverlay, "BACKGROUND")
	f.MaximizeMinimizeFrame = B.frame("Frame", f)
	for i, key in ipairs({ "MaximizeButton", "MinimizeButton" }) do
		local button = B.frame("Button", f.MaximizeMinimizeFrame)
		Anchor(button, f, "TOPRIGHT", -4 - CLOSE - 2, -2)
		button:SetSize(CLOSE, CLOSE)
		button.Art = B.texture(button)
		button:SetShown(i == 2)
		f.MaximizeMinimizeFrame[key] = button
	end
	for i, key in ipairs({ "ChatTab", "RosterTab", "GuildBenefitsTab", "GuildInfoTab" }) do
		local tab = B.frame("CheckButton", f)
		tab:SetSize(32, 32)
		Anchor(tab, f, "TOPRIGHT", 36, -(TITLE_HEIGHT + 8 + (i - 1) * 38))
		tab.Icon = Icon(B, tab, ICONS[6 + i])
		tab.Art = B.texture(tab, "BORDER")
		tab:SetChecked(i == 2)
		f[key] = tab
	end
	local list = B.frame("Frame", f)
	f.CommunitiesList = list
	Fill(list, f, 0, TITLE_HEIGHT, 634, 0)
	list.Bg = B.texture(list, "BACKGROUND")
	list.FilligreeOverlay = B.frame("Frame", list)
	B.texture(list.FilligreeOverlay)
	list.InsetFrame = B.frame("Frame", list)
	list.InsetFrame.NineSlice = B.frame("Frame", list.InsetFrame)
	B.texture(list.InsetFrame.NineSlice)
	list.InsetFrame.Bg = B.texture(list.InsetFrame, "BACKGROUND")
	list.ScrollBar = ScrollBar(B, list)
	Anchor(list.ScrollBar, list, "TOPRIGHT", -4, -8)
	list.ScrollBar:SetHeight(340)
	list.ScrollBox = ScrollBox(B, list)
	Fill(list.ScrollBox, list, 6, 8, 18, 8)
	local entries = {}
	for i, name in ipairs({ "Warsong Outriders", "Durotar Levelers", "Croc Hunters" }) do
		local entry = Row(B, list.ScrollBox, 52)
		entry.Background = B.texture(entry, "BACKGROUND")
		entry.Selection = B.texture(entry, "BACKGROUND")
		entry.Selection:SetShown(i == 1)
		entry.Icon = Icon(B, entry, ICONS[16 + i])
		entry.Icon:ClearAllPoints()
		entry.Icon:SetPoint("LEFT", entry, "LEFT", 6, 0)
		entry.Icon:SetSize(40, 40)
		entry.IconRing = B.texture(entry, "OVERLAY")
		entry.Name = Text(B.text(entry), name, "LEFT", entry, "LEFT", 54, 0)
		entries[i] = entry
		list.ScrollBox.AddRow(entry, {})
	end
	Stack(entries, list.ScrollBox, 0, 2)
	for i, key in ipairs({ "StreamDropdown", "GuildMemberListDropdown", "CommunityMemberListDropdown", "CommunitiesListDropdown" }) do
		f[key] = Dropdown(B, f, ({ "Guild", "All members", "All", "Communities" })[i], 160)
		f[key]:SetShown(i <= 2)
	end
	At(f.StreamDropdown, f, 190, 32)
	Anchor(f.GuildMemberListDropdown, f, "TOPRIGHT", -14, -32)
	local members = B.frame("Frame", f)
	f.MemberList = members
	Fill(members, f, 184, 60, 8, 40)
	members.InsetFrame = B.frame("Frame", members)
	members.InsetFrame.NineSlice = B.frame("Frame", members.InsetFrame)
	B.texture(members.InsetFrame.NineSlice)
	members.InsetFrame.Bg = B.texture(members.InsetFrame, "BACKGROUND")
	members.ColumnDisplay = B.frame("Frame", members)
	At(members.ColumnDisplay, members, 0, 0, 620, 22)
	B.texture(members.ColumnDisplay)
	for i, column in ipairs({ "Name", "Level", "Zone", "Rank" }) do
		Text(B.text(members.ColumnDisplay), column, "LEFT", members.ColumnDisplay, "LEFT", ({ 8, 220, 300, 480 })[i], 0)
	end
	members.ScrollBar = ScrollBar(B, members)
	Anchor(members.ScrollBar, members, "TOPRIGHT", -4, -26)
	members.ScrollBar:SetHeight(280)
	members.ScrollBox = ScrollBox(B, members)
	Fill(members.ScrollBox, members, 0, 24, 18, 28)
	members.MemberCount = Text(B.text(members), "24 / 61 online", "BOTTOMLEFT", members, "BOTTOMLEFT", 8, 6)
	members.ShowOfflineButton = Check(B, members, "Show offline members")
	Anchor(members.ShowOfflineButton, members, "BOTTOMRIGHT", -170, 4)
	local rows = {}
	for i, member in ipairs({ { "Thargor", "40", "The Barrens", "Guild Master" }, { "Valerin", "38", "Durotar", "Officer" }, { "Riverglades", "36", "Durotar", "Veteran" }, { "Zul'tak", "33", "Orgrimmar", "Member" }, { "Morgla", "29", "Ashenvale", "Member" }, { "Krek", "27", "Stonetalon", "Initiate" } }) do
		local row = Row(B, members.ScrollBox, 20)
		row.NameFrame = B.frame("Frame", row)
		row.NameFrame:SetAllPoints(row)
		row.NameFrame.Name = Text(B.text(row.NameFrame), member[1], "LEFT", row.NameFrame, "LEFT", 28, 0)
		row.Class = Icon(B, row, ICONS[i])
		row.Class:ClearAllPoints()
		row.Class:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.Class:SetSize(16, 16)
		row.Level = Text(B.text(row), member[2], "LEFT", row, "LEFT", 220, 0)
		row.Zone = Text(B.text(row), member[3], "LEFT", row, "LEFT", 300, 0)
		row.Rank = Text(B.text(row), member[4], "LEFT", row, "LEFT", 480, 0)
		row:SetHighlightTexture(B.texture(row, "HIGHLIGHT"))
		rows[i] = row
		members.ScrollBox.AddRow(row, {})
	end
	Stack(rows, members.ScrollBox, 0, 2)
	f.Chat = B.frame("Frame", f)
	f.Chat:Hide()
	f.Chat.ScrollBar = ScrollBar(B, f.Chat)
	f.Chat.InsetFrame = B.frame("Frame", f.Chat)
	f.Chat.InsetFrame.NineSlice = B.frame("Frame", f.Chat.InsetFrame)
	f.Chat.InsetFrame.Bg = B.texture(f.Chat.InsetFrame, "BACKGROUND")
	f.ChatEditBox = EditBox(B, f, "", 400)
	f.ChatEditBox:Hide()
	f.InviteButton = Button(B, f, "Invite", 90)
	Anchor(f.InviteButton, f, "BOTTOMRIGHT", -14, 10)
	f.GuildLogButton = Button(B, f, "Guild Log", 90)
	Anchor(f.GuildLogButton, f, "BOTTOMRIGHT", -110, 10)
	f.CommunitiesControlFrame = B.frame("Frame", f)
	f.CommunitiesControlFrame:SetSize(310, 28)
	Anchor(f.CommunitiesControlFrame, f, "BOTTOMLEFT", 190, 10)
	f.CommunitiesControlFrame.GuildControlButton = Button(B, f.CommunitiesControlFrame, "Guild Control", 110)
	Anchor(f.CommunitiesControlFrame.GuildControlButton, f.CommunitiesControlFrame, "BOTTOMRIGHT", 0, 0)
	f.CommunitiesControlFrame.GuildRecruitmentButton = Button(B, f.CommunitiesControlFrame, "Recruitment", 110)
	Anchor(f.CommunitiesControlFrame.GuildRecruitmentButton, f.CommunitiesControlFrame.GuildControlButton, "RIGHT", "LEFT", -2, 0)
	f.GuildBenefitsFrame = B.frame("Frame", f)
	f.GuildBenefitsFrame:Hide()
	B.texture(f.GuildBenefitsFrame)
	f.GuildDetailsFrame = B.frame("Frame", f)
	f.GuildDetailsFrame:Hide()
	return f, { bounds = { f, f.ChatTab } }
end

-- The friends list (Camelot/FriendsFrame.xml:390, 385 by 424).
function build.friends(env, B)
	local f = Window(B, "FriendsFrame", nil, 385, 424, "Friends", { inset = { top = 94, bottom = 36 } })
	At(f, env.UIParent, 120, 120)
	env.FriendsFrameTitleText = f.TitleContainer.TitleText
	f.Tabs = {}
	f.numTabs = 3
	for i, label in ipairs({ "Friends", "Who", "Raid" }) do
		local tab = Tab(B, f, label, "FriendsFrameTab" .. i)
		Anchor(tab, f, "BOTTOMLEFT", 12 + (i - 1) * 84, -22)
		f.Tabs[i] = tab
	end
	f.Tabs[1]:Disable()
	local header = B.frame("Frame", f, "FriendsTabHeader")
	f.FriendsTabHeader = header
	Fill(header, f, 0, TITLE_HEIGHT, 0, 330)
	header.TabSystem = TabSystem(B, header, { "Friends", "Recent Allies" })
	for i, tab in ipairs(header.TabSystem.tabs) do
		At(tab, header, 12 + (i - 1) * 96, 6)
	end
	header.StatusDropdown = Dropdown(B, header, "Online", 110)
	Anchor(header.StatusDropdown, header, "TOPRIGHT", -12, -6)
	local bnet = B.frame("Frame", header)
	header.BattlenetFrame = bnet
	At(bnet, header, 12, 36, 361, 26)
	B.texture(bnet, "BACKGROUND")
	bnet.Tag = Text(B.text(bnet), "Valerin#1842", "LEFT", bnet, "LEFT", 8, 0)
	bnet.UnavailableLabel = B.text(bnet)
	bnet.UnavailableLabel:Hide()
	bnet.BroadcastFrame = B.frame("Frame", bnet)
	bnet.BroadcastFrame:Hide()
	bnet.BroadcastFrame.Border = B.frame("Frame", bnet.BroadcastFrame)
	bnet.BroadcastFrame.EditBox = EditBox(B, bnet.BroadcastFrame, "", 200)
	bnet.BroadcastFrame.UpdateButton = Button(B, bnet.BroadcastFrame, "Update", 80)
	bnet.BroadcastFrame.CancelButton = Button(B, bnet.BroadcastFrame, "Cancel", 80)
	local list = B.frame("Frame", f, "FriendsListFrame")
	list:SetAllPoints(f.Inset)
	list.ScrollBar = ScrollBar(B, list)
	Anchor(list.ScrollBar, list, "TOPRIGHT", -4, -4)
	list.ScrollBar:SetHeight(280)
	list.ScrollBox = ScrollBox(B, list)
	Fill(list.ScrollBox, list, 4, 4, 18, 4)
	local rows = {}
	local function Header(title)
		local row = Row(B, list.ScrollBox, 20)
		row.Title = Text(B.text(row), title, "LEFT", row, "LEFT", 8, 0)
		rows[#rows + 1] = row
		list.ScrollBox.AddRow(row, {})
	end
	local function Friend(name, info, online)
		-- Camelot/FriendsFrame.xml:260 (FriendsListButtonTemplate, 298 by 34) and FriendsFrame.lua:1699-1764: the
		-- background is FRIENDS_*_BACKGROUND_COLOR at 5% (Cata/Constants.lua:32-36), the status icon a file texture
		-- 16 square at 4, -3, the name 226 by 12 at 20, -4 and the info line 260 by 10, 3 under the name.
		local row = Row(B, list.ScrollBox, 34)
		row.background = Colour(B, row, "BACKGROUND", online and 0 or 0.588, online and 0.694 or 0.588, online and 0.941 or 0.588, 0.05)
		row.background:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
		row.background:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
		row.status = B.texture(row, "ARTWORK")
		row.status:SetTexture(online and "Interface\\FriendsFrame\\StatusIcon-Online" or "Interface\\FriendsFrame\\StatusIcon-Offline")
		Anchor(row.status, row, "TOPLEFT", 4, -3)
		row.status:SetSize(16, 16)
		row.gameIcon = Icon(B, row, ICONS[3])
		row.gameIcon:ClearAllPoints()
		row.gameIcon:SetPoint("TOPRIGHT", row, "TOPRIGHT", -23, -5)
		row.gameIcon:SetSize(24, 24)
		row.name = Text(B.text(row), name, "TOPLEFT", row, "TOPLEFT", 20, -4)
		row.name:SetSize(226, 12)
		row.name:SetJustifyH("LEFT")
		row.info = Text(B.text(row), info, "TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
		row.info:SetSize(260, 10)
		row.info:SetJustifyH("LEFT")
		row:SetHighlightTexture(B.texture(row, "HIGHLIGHT"))
		rows[#rows + 1] = row
		list.ScrollBox.AddRow(row, {})
	end
	Header("Online")
	Friend("Thargor", "Level 40 Orc Warrior, The Barrens", true)
	Friend("Riverglades", "Level 36 Troll Hunter, Durotar", true)
	Friend("Shazi", "World of Warcraft: Forever", true)
	local divider = Row(B, list.ScrollBox, 12)
	B.texture(divider)
	rows[#rows + 1] = divider
	list.ScrollBox.AddRow(divider, {})
	Header("Offline")
	Friend("Morgla", "Last online 2 days ago", false)
	Friend("Krek", "Last online 1 week ago", false)
	Stack(rows, list.ScrollBox, 0, 2)
	local add = Button(B, list, "Add Friend", 110)
	env.FriendsFrameAddFriendButton = add
	Anchor(add, f, "BOTTOMLEFT", 10, 10)
	local whisper = Button(B, list, "Send Message", 110)
	env.FriendsFrameSendMessageButton = whisper
	Anchor(whisper, f, "BOTTOMRIGHT", -10, 10)
	local ignore = Window(B, nil, f, 200, 300, "Ignore")
	f.IgnoreListWindow = ignore
	ignore.UnignorePlayerButton = Button(B, ignore, "Stop Ignoring", 110)
	ignore.ScrollBar = ScrollBar(B, ignore)
	ignore.ScrollBox = ScrollBox(B, ignore)
	local raid = B.frame("Frame", f, "RaidFrame")
	raid:Hide()
	Check(B, raid, "All assist", "RaidFrameAllAssistCheckButton")
	env.RaidFrameConvertToRaidButton = Button(B, raid, "Convert to Raid", 110)
	env.RaidFrameRaidInfoButton = Button(B, raid, "Raid Info", 90)
	return f, { bounds = { f, f.Tabs[1] } }
end

-- The player's Legacy points and the reward track from the DC-20261207-19 report: one milestone earned, three ahead.
local LEGACY_POINTS = 18
local LEGACY_REWARDS = {
	{ level = 15, name = "Holstered Replica Ironforge Air Rifle" },
	{ level = 25, name = "Spectral Bear Cub" },
	{ level = 40, name = "Spectral Bear Tabard" },
	{ level = 55, name = "Reins of the Spectral Bear" },
}
-- DISABLED_FONT_COLOR, the grey the report's screenshot shows on unearned names and levels (128 of 255).
local DISABLED_GREY = 0.5

-- The level square's atlases, Legacy-Rewards-Tracker-Diamond earned and -Disable ahead
-- (Blizzard_LegacyRewardTrack.xml:14-16), are both 56 by 56 in the client's atlas table.
local LEVEL_SQUARE_ATLAS = 56

-- RenownLevelMixin:Refresh (RewardTrackTemplates.lua:389), with LegacyRewardCardTemplate's colours
-- (Blizzard_LegacyRewardTrack.xml:18-22): an earned card's level and name in WHITE_FONT_COLOR and its icon in colour,
-- an unearned one's in DISABLED_FONT_COLOR and desaturated, and the check mark on earned cards. Refresh also sizes the
-- level square from its atlas (SetAtlas with UseAtlasSize, RewardTrackTemplates.lua:452-454 at 9dc84f0).
local function RefreshRewardCard(card, _, displayLevel)
	local earned = card.level <= displayLevel
	local shade = earned and 1 or DISABLED_GREY
	card.LevelSquare:SetSize(LEVEL_SQUARE_ATLAS, LEVEL_SQUARE_ATLAS)
	card.Icon:SetDesaturated(not earned)
	card.Level:SetTextColor(shade, shade, shade)
	card.RewardName:SetTextColor(shade, shade, shade)
	card.EarnedCheckmark:SetShown(earned)
end

-- The Legacy window (Blizzard_LegacySystem.xml:5, 920 by 575) on its reward track page.
function build.legacy(env, B)
	local f = Window(B, "LegacySystemFrame", nil, 920, 575, "Legacy")
	At(f, env.UIParent, 100, 100)
	f.Tabs = {}
	for i = 1, 3 do
		local tab = SideTab(B, f, ICONS[9 + i])
		Anchor(tab, f, "TOPLEFT", -36, -(TITLE_HEIGHT + 8 + (i - 1) * 38))
		tab:SetChecked(i == 1)
		f.Tabs[i] = tab
	end
	-- Blizzard_LegacyRewardTrack.xml: the page fills the window 5 in at the sides; the tracker icon hangs 50 under
	-- its top with the points centred on it and the label under it; the 850 by 12 bar background sits 55 under the
	-- label with the bar (LegacyProgressBarTemplate, text centred on it) over it; the reward cards
	-- (LegacyRewardCardTemplate, 216 by 241, 5 overlapped, RewardTrackTemplates.lua RenownLevelMixin) hang 2 under
	-- the bar in an 849 by 270 track: a card background, the 64 icon 60 under the card's top in an 80 border, the
	-- level square 18 above the card's top with its level on it, and the 120-wide name 10 under the border.
	local track = B.frame("Frame", f)
	f.RewardTrackPage = track
	Fill(track, f, 5, 0, 5, 6)
	track.Background = B.texture(track, "BACKGROUND")
	track.Background:SetAllPoints(track)
	track.Icon = Colour(B, track, "ARTWORK", 0.2, 0.18, 0.12, 1)
	track.Icon:SetSize(64, 64)
	Anchor(track.Icon, track, "TOP", 0, -50)
	track.Points = Text(B.text(track), tostring(LEGACY_POINTS), "CENTER", track.Icon, "CENTER", 0, -10)
	track.PointsLabel = Text(B.text(track), "Legacy Points", "TOP", track.Icon, "BOTTOM", 0, 0)
	track.ProgressBarBackground = B.texture(track)
	track.ProgressBarBackground:SetSize(850, 12)
	track.ProgressBarBackground:SetPoint("TOP", track.PointsLabel, "BOTTOM", 0, -55)
	local bar = StatusBar(B, track, 850, 9, 0.64)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", track.ProgressBarBackground, "TOPLEFT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", track.ProgressBarBackground, "BOTTOMRIGHT", 0, 3)
	bar:SetStatusBarColor(1, 1, 1)
	track.LegacyRewardProgressBar = bar
	bar.ProgressBarFrame = B.texture(bar, "OVERLAY")
	-- SetupProgressDetails (Blizzard_LegacyRewardTrack.lua:234) never writes the bar's text, so it stays empty.
	bar.Text = Text(B.text(bar), "", "CENTER", bar)
	-- The progress frame is hidden in XML (Blizzard_LegacyRewardTrack.xml:120 at 9dc84f0) until the page sets it up.
	local progress = B.frame("Frame", track)
	track.LegacyRewardProgressFrame = progress
	progress:Hide()
	progress:SetSize(849, 270)
	progress:SetPoint("TOP", bar, "BOTTOM", 0, 2)
	progress.ClipFrame = B.frame("Frame", progress)
	progress.ClipFrame:SetAllPoints(progress)
	-- The track's pool (CreateFramePool, RewardTrackTemplates.lua 23 at 9dc84f0) makes a card only when Init acquires one
	-- and none is free (ObjectPoolBaseMixin:Acquire, Blizzard_SharedXMLBase/Pools.lua 41 to 50), so the clip frame holds
	-- no card before the first Init. A card's art comes from its XML template, so it starts drawn.
	local cards = {}
	local function NewCard(i)
		local reward = LEGACY_REWARDS[i]
		local card = B.frame("Frame", progress.ClipFrame)
		card.level = reward.level
		card:SetSize(216, 241)
		card:SetPoint("TOPLEFT", progress.ClipFrame, "TOPLEFT", 4 + (i - 1) * 211, -24)
		card.RewardCardBG = Colour(B, card, "BACKGROUND", 0.08, 0.09, 0.1, 0.9)
		card.RewardCardBG:SetAllPoints(card)
		card.Highlight = B.texture(card, "BACKGROUND")
		card.Highlight:Hide()
		card.Icon = Icon(B, card, ICONS[13 + i])
		card.Icon:ClearAllPoints()
		card.Icon:SetSize(64, 64)
		card.Icon:SetPoint("TOP", card, "TOP", 0, -60)
		card.IconBorder = Colour(B, card, "OVERLAY", 0.6, 0.5, 0.3, 0.6)
		card.IconBorder:SetSize(80, 80)
		card.IconBorder:SetPoint("CENTER", card.Icon, "CENTER")
		-- The template gives the level square a top anchor and no size (Blizzard_LegacyRewardTrack.xml:39-43); Refresh sizes it.
		card.LevelSquare = Colour(B, card, "OVERLAY", 0.5, 0.42, 0.25, 1)
		card.LevelSquare:SetPoint("TOP", card, "TOP", 0, 18)
		card.Level = Text(B.text(card), tostring(reward.level), "CENTER", card.LevelSquare, "CENTER", 0, 0)
		card.EarnedCheckmark = B.texture(card, "OVERLAY")
		card.EarnedCheckmark:SetAtlas("worldquest-tracker-checkmark")
		card.EarnedCheckmark:SetSize(40, 35)
		card.EarnedCheckmark:SetPoint("TOPRIGHT", card, "TOPRIGHT", -20, -15)
		card.RewardName = Text(B.text(card), reward.name, "TOP", card.IconBorder, "BOTTOM", 0, -10)
		card.RewardName:SetWidth(120)
		card.Textures = { card.RewardCardBG, card.Highlight, card.Icon, card.LevelSquare, card.EarnedCheckmark, card.IconBorder }
		card.Refresh = RefreshRewardCard
		XmlDrawn(card)
		return card
	end
	-- RewardTrackFrameMixin:Init (RewardTrackTemplates.lua 34 to 55 at 9dc84f0) releases every card, then acquires and
	-- shows one per reward; until the first Init, GetElements answers nil. progress.stock is how many cards Init hands
	-- out, so a test can keep the last one back for a later Init.
	progress.stock = #LEGACY_REWARDS
	function progress.GetElements(self)
		return self.Elements
	end
	function progress.Init(self)
		self.Elements = {}
		for _, card in ipairs(cards) do
			card:Hide()
		end
		for i = 1, self.stock do
			cards[i] = cards[i] or NewCard(i)
			cards[i]:Show()
			self.Elements[i] = cards[i]
		end
	end
	-- LegacyRewardTrackPageMixin:OnShow (Blizzard_LegacyRewardTrack.lua:18 at 9dc84f0) refreshes the page: SetupRewardTrack
	-- (:35) calls Init while the progress frame is still hidden and then shows it, and selecting a level runs
	-- OnTrackUpdate (:128), which refreshes each card at the player's points.
	track:SetScript("OnShow", function()
		progress:Init()
		progress:Show()
		for _, card in ipairs(progress:GetElements()) do
			card:Refresh(LEGACY_POINTS, LEGACY_POINTS, false)
		end
	end)
	local challenges = B.frame("Frame", f)
	f.ChallengesPage = challenges
	challenges:Hide()
	challenges.Background = B.texture(challenges, "BACKGROUND")
	challenges.CategoryList = B.frame("Frame", challenges)
	challenges.CategoryList.FilterDropdown = Dropdown(B, challenges.CategoryList, "All", 100)
	challenges.CategoryList.SearchBox = SearchBox(B, challenges.CategoryList, 100)
	challenges.CategoryList.ScrollBar = ScrollBar(B, challenges.CategoryList)
	challenges.DetailPane = B.frame("Frame", challenges)
	challenges.DetailPane.ScrollBar = ScrollBar(B, challenges.DetailPane)
	-- Blizzard_LegacyChallenges.xml: the page fills the window; the 520 by 36 point summary hangs 280, -25 in, its
	-- 16-tall bar background 6 left of it and 3 down, and the points bar over that background, 3 short at the bottom.
	challenges:SetAllPoints(f)
	local summary = B.frame("Frame", challenges)
	challenges.LegacyChallengePointSummary = summary
	summary:SetSize(520, 36)
	Anchor(summary, challenges, "TOPLEFT", 280, -25)
	summary.ProgressBarBackground = B.texture(summary)
	summary.ProgressBarBackground:SetHeight(16)
	summary.ProgressBarBackground:SetPoint("LEFT", summary, "LEFT", -6, -3)
	summary.ProgressBarBackground:SetPoint("RIGHT", summary, "RIGHT", 0, -3)
	summary.PointsBar = StatusBar(B, summary, 526, 13, 0.3)
	summary.PointsBar:SetPoint("TOPLEFT", summary.ProgressBarBackground, "TOPLEFT")
	summary.PointsBar:SetPoint("BOTTOMRIGHT", summary.ProgressBarBackground, "BOTTOMRIGHT", 0, 3)
	challenges.VerticalDivider = B.frame("Frame", challenges)
	B.texture(challenges.VerticalDivider)
	local tree = B.frame("Frame", f)
	f.TreePage = tree
	tree:Hide()
	tree.Background = B.texture(tree, "BACKGROUND")
	tree.VerticalDivider = B.frame("Frame", tree)
	tree.LegacyTreeTraitPanel = B.frame("Frame", tree)
	tree.LegacyTreeTraitPanel.ApplyButton = Button(B, tree.LegacyTreeTraitPanel, "Apply", 80)
	tree.LegacyTreeTraitPanel.SearchBox = SearchBox(B, tree.LegacyTreeTraitPanel, 100)
	tree.LegacyTreePointSummary = B.frame("Frame", tree)
	tree.LegacyTreePointSummary.Border = B.texture(tree.LegacyTreePointSummary)
	tree.LegacyTreePointSummary.AvailablePointsLabel = B.text(tree.LegacyTreePointSummary)
	XmlDrawn(f)
	return f, { bounds = { f, f.Tabs[1] } }
end

-- An ItemButton: icon, quality border, normal texture and count.
local function ItemButton(B, parent, id, size)
	local button = Item(B, parent, id, size)
	button.NormalTexture = B.texture(button)
	button.Count = B.text(button)
	button.Count:Hide()
	return button
end

-- The loot window (Mainline/LootFrame.xml:117, 220 by 290) with its item rows.
function build.loot(env, B)
	local f = Window(B, "LootFrame", nil, 220, 290, "Loot")
	At(f, env.UIParent, 160, 160)
	f.ClosePanelButton = f.CloseButton
	f.CloseButton = nil
	f.ScrollBar = ScrollBar(B, f)
	Anchor(f.ScrollBar, f, "TOPRIGHT", -6, -TITLE_HEIGHT - 6)
	f.ScrollBar:SetHeight(240)
	local box = ScrollBox(B, f)
	f.ScrollBox = box
	Fill(box, f, 6, TITLE_HEIGHT + 6, 18, 6)
	local upper, lower = B.texture(box, "OVERLAY"), B.texture(box, "OVERLAY")
	function box.GetUpperShadowTexture()
		return upper
	end
	function box.GetLowerShadowTexture()
		return lower
	end
	local rows = {}
	for i, drop in ipairs({ { "Crocolisk Hide", "Epic", 4, ICONS[1] }, { "Riverglade Fang", "Rare", 3, ICONS[2] }, { "Rugged Hide", "Uncommon", 2, ICONS[3] }, { "Linen Cloth", "Common", 1, ICONS[4] }, { "14 Silver 32 Copper", nil, 1, ICONS[5] } }) do
		local row = Row(B, box, 44)
		row.NameFrame = B.texture(row, "BACKGROUND")
		row.BorderFrame = B.texture(row, "BORDER")
		row.IconQuestTexture = B.texture(row, "OVERLAY")
		row.IconQuestTexture:Hide()
		row.HighlightNameFrame = B.texture(row, "OVERLAY")
		row.HighlightNameFrame:SetAllPoints(row)
		row.HighlightNameFrame:Hide()
		row.PushedNameFrame = B.texture(row, "OVERLAY")
		row.Text = Text(B.text(row), drop[1], "TOPLEFT", row, "TOPLEFT", 48, -6)
		if drop[2] then
			row.QualityStripe = B.texture(row, "BACKGROUND")
			row.QualityText = Text(B.text(row), drop[2], "BOTTOMLEFT", row, "BOTTOMLEFT", 48, 6)
		end
		row.Item = ItemButton(B, row, drop[4], 36)
		Anchor(row.Item, row, "LEFT", 4, 0)
		row.Item:SetFrameLevel(row:GetFrameLevel())
		local data = { slotIndex = i, quality = drop[3] }
		function row.GetElementData()
			return data
		end
		rows[i] = row
		box.AddRow(row, data)
	end
	Stack(rows, box, 0, 4)
	return f, {}
end

-- Group loot rolls (GroupLootFrame.xml:292, 277 by 67), two of them stacked as GroupLootContainer stacks them, the
-- timer at the bottom (370-374) and the roll buttons right of the name (484-493).
function build.lootrolls(env, B)
	local rolls = {}
	local qualities = {}
	env.GetLootRollItemInfo = function(rollID)
		return ICONS[1], "Crocolisk Hide", 1, qualities[rollID]
	end
	env.GroupLootFrame_SetupItemDisplay = function() end
	for i = 1, 4 do
		local f = B.frame("Frame", nil, "GroupLootFrame" .. i)
		f:SetSize(277, 67)
		f:SetFrameLevel(1)
		Anchor(f, env.UIParent, "CENTER", 0, 200 - (i - 1) * 75)
		f.Background = B.texture(f, "BACKGROUND")
		f.Border = B.texture(f, "BORDER")
		f.Name = Text(B.text(f), ({ "Crocolisk Hide", "Riverglade Fang" })[i] or "", "TOPLEFT", f, "TOPLEFT", 56, -10)
		local icon = B.frame("Button", f)
		f.IconFrame = icon
		At(icon, f, 10, 10, 36, 36)
		icon.Icon = Icon(B, icon, ICONS[i])
		icon.Count = B.text(icon)
		icon.Count:Hide()
		icon.Border = B.texture(icon, "OVERLAY")
		local timer = B.frame("StatusBar", f)
		f.Timer = timer
		Anchor(timer, f, "BOTTOMLEFT", 3, 2)
		timer:SetSize(190, 8)
		timer.Background = B.texture(timer, "BACKGROUND")
		timer:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
		B.add(timer:GetStatusBarTexture())
		timer:SetStatusBarColor(1, 1, 0)
		timer:SetMinMaxValues(0, 60000)
		timer:SetValue(i == 1 and 38000 or 52000)
		f.LootButtonContainer = B.frame("Frame", f)
		At(f.LootButtonContainer, f, 202, 7, 72, 18)
		for n, key in ipairs({ "NeedButton", "GreedButton", "PassButton" }) do
			local button = B.frame("Button", f.LootButtonContainer)
			At(button, f.LootButtonContainer, (n - 1) * 24, 0, 18, 18)
			button.Art = Icon(B, button, ICONS[12 + n])
			f.LootButtonContainer[key] = button
		end
		f.rollID = i
		qualities[i] = ({ 4, 3 })[i]
		f:SetShown(i <= 2)
		f:Hide()
		rolls[i] = f
	end
	return rolls[1], { show = { rolls[1], rolls[2] }, bounds = { rolls[1], rolls[2] } }
end

-- A StaticPopup (GameDialog.xml:52, 320 wide) asking to destroy an item, as the game shows it.
function build.popups(env, B)
	local popups = {}
	for i = 1, 4 do
		local f = B.frame("Frame", nil, "StaticPopup" .. i)
		f:SetSize(320, 150)
		Anchor(f, env.UIParent, "TOP", 0, -140 - (i - 1) * 160)
		f.BG = B.frame("Frame", f)
		f.BG:SetAllPoints(f)
		f.BG.Top, f.BG.Bottom = B.texture(f.BG, "BACKGROUND"), B.texture(f.BG, "BACKGROUND")
		f.Text = Text(B.text(f), "Do you want to destroy Rugged Hide?", "TOP", f, "TOP", 0, -16)
		f.AlertIcon = B.texture(f)
		f.AlertIcon:Hide()
		f.CloseButton = B.frame("Button", f)
		Anchor(f.CloseButton, f, "TOPRIGHT", -4, -4)
		f.CloseButton:SetSize(CLOSE, CLOSE)
		f.CloseButton.Art = B.texture(f.CloseButton)
		f.ButtonContainer = B.frame("Frame", f)
		Anchor(f.ButtonContainer, f, "BOTTOM", 0, 14)
		f.ButtonContainer:SetSize(300, BUTTON_HEIGHT)
		for n = 1, 4 do
			local button = Button(B, f.ButtonContainer, ({ "Yes", "No" })[n] or "", 120)
			f.ButtonContainer["Button" .. n] = button
			if n <= 2 then
				Anchor(button, f.ButtonContainer, n == 1 and "LEFT" or "RIGHT", n == 1 and 20 or -20, 0)
			else
				button:Hide()
			end
		end
		f.ExtraButton = Button(B, f, "", 100)
		f.ExtraButton:Hide()
		f.EditBox = EditBox(B, f, "", 200)
		f.EditBox.Left, f.EditBox.Right = B.texture(f.EditBox), B.texture(f.EditBox)
		f.EditBox.NineSlice = B.frame("Frame", f.EditBox)
		B.texture(f.EditBox.NineSlice)
		f.EditBox:Hide()
		f.Dropdown = Dropdown(B, f, "", 120)
		f.Dropdown:Hide()
		-- GameDialog.xml:262: the money row, 176 by 18 (MoneyInputFrame.xml:73), hidden until a popup asks for an
		-- amount, then 5 under the text (GameDialog.lua:492).
		f.MoneyInputFrame = B.frame("Frame", f)
		Anchor(f.MoneyInputFrame, f.Text, "TOP", "BOTTOM", 0, -5)
		f.MoneyInputFrame:Hide()
		MoneyRow(B, f.MoneyInputFrame, "9999999")
		local item = B.frame("Frame", f)
		f.ItemFrame = item
		Anchor(item, f, "TOP", -40, -50)
		item:SetSize(200, 40)
		item.NameFrame = B.texture(item)
		item.Text = Text(B.text(item), "Rugged Hide", "LEFT", item, "LEFT", 48, 0)
		item.Text:SetTextColor(0.12, 1, 0)
		item.Item = ItemButton(B, item, ICONS[3], 36)
		Anchor(item.Item, item, "LEFT", 0, 0)
		f:Hide()
		popups[i] = f
	end
	return popups[1], {}
end

-- The ready check (Mainline/ReadyCheck.xml:16, 323 by 112): the listener dialog on ReadyCheckFrame.
function build.readycheck(env, B)
	local f = B.frame("Frame", nil, "ReadyCheckFrame")
	f:SetSize(323, 112)
	Anchor(f, env.UIParent, "TOP", 0, -160)
	f:Hide()
	local listener = B.frame("Frame", f, "ReadyCheckListenerFrame")
	listener:SetAllPoints(f)
	listener.Bg = B.texture(listener, "BACKGROUND")
	listener.NineSlice = B.frame("Frame", listener)
	listener.NineSlice:SetAllPoints(listener)
	B.texture(listener.NineSlice)
	-- ReadyCheck.xml:47: the listener's title is PortraitFrameBaseTemplate's container.
	TitleContainer(B, listener, 323, "Ready Check")
	listener.PortraitContainer = B.frame("Frame", listener)
	listener.PortraitContainer.Portrait = B.texture(listener.PortraitContainer, "BACKGROUND")
	listener.Text = Text(B.text(listener), "Thargor has initiated a ready check.", "TOP", listener, "TOP", 0, -40)
	listener.YesButton = Button(B, listener, "Ready", 120)
	Anchor(listener.YesButton, listener, "BOTTOMLEFT", 24, 14)
	listener.NoButton = Button(B, listener, "Not Ready", 120)
	Anchor(listener.NoButton, listener, "BOTTOMRIGHT", -24, 14)
	return f, { show = { f, listener } }
end

-- Build(key, env, B) -> frame, parts for one window of Windows.LIST.
-- The stand-in text takes GameFontNormal (skins_env's B.text) or GameFontNormalSmall as its template, so both are made
-- first.
function Windows.Build(key, env, B)
	local builder = assert(build[key], "no stand-in window " .. tostring(key))
	Fonts.Make(env, "GameFontNormal")
	Fonts.Make(env, "GameFontNormalSmall")
	local frame, parts = builder(env, B)
	parts = parts or {}
	parts.show = parts.show or { frame }
	parts.bounds = parts.bounds or { frame }
	return frame, parts
end

-- Blizzard_MailFrame's Localization.lua (forever 9dc84f0): on these clients the Send Mail To box's left edge and
-- width, so it ends 310 units in, and the width of the Subject border's middle art, one more than the To box's. It
-- never sizes the Subject box itself. Every other client keeps MailFrame.xml's layout.
local MAIL_LOCALES = {
	zhCN = { 125, 185, 186 },
	zhTW = { 125, 185, 186 },
	esES = { 100, 210, 211 },
	esMX = { 100, 210, 211 },
	koKR = { 107, 203, 204 },
}

-- MoneyPopup(env, size) makes StaticPopup1 ask for an amount of gold, as the guild bank's withdraw popup does
-- (GameDialogDefs.lua:593), at the text size setting size: Blizzard then sizes the money row, its boxes and coins and
-- their font, ChatFontNormal's Arial Narrow 14 (Mainline/Fonts.xml:775), by it (MoneyInputFrame.lua:338,
-- UserScaledElementTemplates.lua:53), after the skin has applied.
function Windows.MoneyPopup(env, size)
	local f = env.StaticPopup1
	f.ItemFrame:Hide()
	f.Text:SetText("Amount to withdraw:")
	local money = f.MoneyInputFrame
	money:Show()
	money:SetWidth(176 * size)
	for _, key in ipairs({ "gold", "silver", "copper" }) do
		local box = money[key]
		box:SetWidth((key == "gold" and 70 or 48) * size)
		box:SetHeight(20 * size)
		box.texture:SetWidth(13 * size)
		box.texture:SetHeight(13 * size)
		box:SetFont("Fonts\\ARIALN.TTF", 14 * size, "")
	end
end

-- MailLocale(env) lays out the stand-in Send Mail form as localizeFrames does for the client language env.GetLocale
-- names; the game runs it at VARIABLES_LOADED, before the mail window first shows.
function Windows.MailLocale(env)
	local moved = env.GetLocale and MAIL_LOCALES[env.GetLocale()]
	if moved then
		env.SendMailNameEditBox:SetPoint("TOPLEFT", env.SendMailFrame, "TOPLEFT", moved[1], -30)
		env.SendMailNameEditBox:SetWidth(moved[2])
		env.SendMailSubjectEditBoxMiddle:SetWidth(moved[3])
	end
end

function Windows.Spec(key)
	for _, spec in ipairs(Windows.LIST) do
		if spec.key == key then
			return spec
		end
	end
	error("no window " .. tostring(key))
end

-- InspectLoad(env) stands in for Blizzard_InspectUI loading on demand: the addon counts as loaded and its slot list
-- exists (INSPECTPAPERDOLLFRAME_SLOTS, Camelot/Blizzard_InspectUI.lua:13 at 9dc84f0).
function Windows.InspectLoad(env)
	env._loaded.Blizzard_InspectUI = true
	env.INSPECTPAPERDOLLFRAME_SLOTS = {
		"InspectHeadSlot", "InspectNeckSlot", "InspectShoulderSlot", "InspectBackSlot", "InspectChestSlot",
		"InspectShirtSlot", "InspectTabardSlot", "InspectWristSlot", "InspectHandsSlot", "InspectWaistSlot",
		"InspectLegsSlot", "InspectFeetSlot", "InspectFinger0Slot", "InspectFinger1Slot", "InspectTrinket0Slot",
		"InspectTrinket1Slot", "InspectMainHandSlot", "InspectSecondaryHandSlot", "InspectRangedSlot",
	}
end

return Windows
