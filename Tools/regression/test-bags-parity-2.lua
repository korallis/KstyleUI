-- test-bags-parity-2.lua: round 2 bag options keep today's defaults, apply when switched on, restore when off and follow their events.
local B = dofile("Tools/regression/bags_env.lua")
local W, Item = B.W, B.Item

local CURRENCIES = {
	{ name = "Honor", currencyID = 1901, quantity = 120, iconFileID = 1455894 },
	{ name = "Badges", isHeader = true },
	{ name = "Arena", currencyID = 390, quantity = 7, iconFileID = 133784 },
}

local function new(settings, opts)
	opts = opts or {}
	opts.saved = { version = 42, profiles = { Default = { Bags = settings } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
	local inner = opts.setup
	opts.setup = function(env)
		env._alt = false
		env.IsAltKeyDown = function() return env._alt end
		env.C_Container.GetBagName = function(bag) return bag == 0 and "Backpack" or ("Pouch " .. bag) end
		local info = env.C_CurrencyInfo
		info.GetCurrencyListSize = function() return #CURRENCIES end
		info.GetCurrencyListInfo = function(i) return CURRENCIES[i] end
		info.GetCurrencyInfo = function(id)
			for _, entry in ipairs(CURRENCIES) do
				if entry.currencyID == id then return entry end
			end
		end
		if inner then inner(env) end
	end
	local env, K, ns = B.New(opts)
	env.ToggleAllBags()
	env.RunTimers()
	return env, K, ns, ns.Inventory.window
end

local function write(env, K, key, value)
	assert(K.Options.Write("Bags", key, value) ~= false, key .. " must write")
	env.RunTimers()
end

local function clean(env, K)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

local function shown(region)
	return region ~= nil and region:IsShown() == true
end

local function slot(ns, bag, id)
	return ns.Inventory.Slot(bag, id)
end

local function altClick(env, s)
	env._alt = true
	s.button:GetScript("OnClick")(s.button, "LeftButton")
	env._alt = false
	env.RunTimers()
end

local function y(s)
	return select(5, s.button:GetPoint(1))
end

local function entry(win, label)
	for _, e in ipairs(win.list.scroll.rows) do
		if e:IsShown() and e.item.label == label then return e end
	end
end

local function click(env, button)
	button:GetScript("OnClick")(button, "LeftButton")
	env.RunTimers()
end

-- Defaults and a v0.2.8-shaped profile: nothing new is drawn, nothing is stored and every new key reads its default.
do
	local env, K, ns, win = new({ enabled = true, columns = 7 }, { bags = { [0] = { size = 6, items = { [2] = Item("sword"), [3] = Item("potion") } } } })
	local S = ns.Settings
	for key, value in pairs({ shrink = true, sortBottom = false, currency1 = 0, currency3 = 0, pins = false, pinsOnly = false, pinsInGrid = true, pinsDim = false, pinsPerCharacter = true, openTo = "all", sidebar = false, sidebarEmpty = false, sidebarAdd = true, sidebarHide = false, sidebarTabs = true }) do
		assert(S.Get(key) == value, key .. " keeps its default")
	end
	assert(K.Store.Module("Bags").columns == 7, "the old columns survive")
	assert(not win.list and not win.pinSection and win.view == "all", "no list, no Pinned section, all items")
	assert(win.sections[1].order[1] == slot(ns, 0, 1) and y(slot(ns, 0, 1)) == 0, "the grid keeps bag order")
	altClick(env, slot(ns, 0, 3))
	assert(K.Store.Account().bagPins == nil and not win.pinSection, "Alt-click pins nothing while pins are off")
	clean(env, K)
end

-- Shrink while open: on by default; off holds the size until the window closes.
do
	local items = { Item("sword"), Item("potion"), Item("cloth"), Item("junk") }
	local env, K, ns, win = new({ enabled = true, compactBags = true }, { bags = { [0] = { size = 8, items = items } } })
	local panel = win.panel
	local function gap() return win.footerLine:GetTop() - panel:GetBottom() end
	local height, footer = panel:GetHeight(), gap()
	B.Put(env, 0, 2, nil)
	B.Put(env, 0, 3, nil)
	env.RunTimers()
	assert(panel:GetHeight() < height, "by default the window shrinks while open")
	B.Put(env, 0, 2, Item("potion"))
	B.Put(env, 0, 3, Item("cloth"))
	env.RunTimers()
	write(env, K, "shrink", false)
	height = panel:GetHeight()
	local width = panel:GetWidth()
	B.Put(env, 0, 2, nil)
	B.Put(env, 0, 3, nil)
	env.RunTimers()
	assert(W.Near(panel:GetHeight(), height) and W.Near(panel:GetWidth(), width), "off holds the size while open")
	assert(W.Near(gap(), footer), "the footer stays at the bottom of a held window")
	ns.Inventory.Close()
	env.RunTimers()
	ns.Inventory.Open()
	env.RunTimers()
	assert(panel:GetHeight() < height, "closing lets it fit again")
	B.Put(env, 0, 2, Item("potion"))
	env.RunTimers()
	local grown = panel:GetHeight()
	B.Put(env, 0, 2, nil)
	env.RunTimers()
	write(env, K, "shrink", true)
	assert(panel:GetHeight() < grown, "turning it back on shrinks at once")
	clean(env, K)
end

-- Sort to bottom: grids show empty slots first, items after in their order; the bank and bag by bag too.
do
	local env, K, ns, win = new({ enabled = true, columns = 4 }, {
		bags = { [0] = { size = 6, items = { [1] = Item("sword"), [3] = Item("potion") } } },
		bank = { [6] = { size = 3, items = { [1] = Item("helm") } } },
	})
	local order = win.sections[1].order
	write(env, K, "sortBottom", true)
	assert(order[1] == slot(ns, 0, 2) and order[5] == slot(ns, 0, 1) and order[6] == slot(ns, 0, 3), "empty slots first, items in their order")
	assert(y(slot(ns, 0, 2)) == 0 and y(slot(ns, 0, 1)) < 0, "the sword moves to the bottom row")
	B.Put(env, 0, 2, Item("cloth"))
	env.RunTimers()
	assert(order[4] == slot(ns, 0, 1) and order[5] == slot(ns, 0, 2), "a new item joins the packed items in bag order")
	env.SetBank(true)
	env.RunTimers()
	local bank = ns.Bank.window.sections[1].order
	assert(bank[3] == ns.Bank.window:Slot(6, 1), "the bank grid packs to the bottom too")
	env.SetBank(false)
	write(env, K, "openTo", "bags")
	assert(win.sections[1].groups.bag0.order[1] == slot(ns, 0, 4), "bag by bag packs each bag")
	write(env, K, "openTo", "all")
	write(env, K, "sortBottom", false)
	assert(order[1] == slot(ns, 0, 1) and y(slot(ns, 0, 1)) == 0, "off restores bag order")
	write(env, K, "compactBags", true)
	write(env, K, "sortBottom", true)
	assert(win.sections[1].groups.equipment.order[1] == slot(ns, 0, 1), "sections are left alone")
	clean(env, K)
end

-- Chosen currencies replace the backpack's, follow CURRENCY_DISPLAY_UPDATE and show in the preview.
do
	local env, K, _, win = new({ enabled = true, currencies = true }, { currencies = { { quantity = 55, iconFileID = 1 } } })
	assert(win.currency:GetText() == "|T1:0|t 55", "the backpack's by default")
	local options = K.Options.Row("Bags", "currency1").options()
	assert(#options == 3 and options[2].label == "Honor" and options[3].value == 390, "the dropdown lists the currency tab without its headers")
	write(env, K, "currency1", 390)
	assert(win.currency:GetText() == "|T133784:0|t 7", "a chosen currency replaces the backpack's, got " .. win.currency:GetText())
	CURRENCIES[3].quantity = 9
	env.FireEvent("CURRENCY_DISPLAY_UPDATE")
	assert(win.currency:GetText() == "|T133784:0|t 9", "it follows CURRENCY_DISPLAY_UPDATE")
	CURRENCIES[3].quantity = 7
	local preview = K.Options.Preview("Bags")(env.CreateFrame("Frame", nil, K.Scale.Root()))
	assert(preview.currency:GetText() == "|T133784:0|t 7", "the preview shows the chosen currency")
	write(env, K, "currency2", 4242)
	assert(win.currency:GetText() == "|T133784:0|t 7", "an unknown currency shows nothing")
	env.C_CurrencyInfo.GetCurrencyInfo = function() return env.Secret({}) end
	env.FireEvent("CURRENCY_DISPLAY_UPDATE")
	assert(win.currency:GetText():find("backpack", 1, true), "a secret answer shows no number")
	write(env, K, "currency1", 0)
	write(env, K, "currency2", 0)
	assert(win.currency:GetText() == "|T1:0|t 55", "choosing none restores the backpack's")
	clean(env, K)
end

-- Pinned items: Alt-click pins, Pinned sits first, Only in Pinned, grids, dimming, per character and combat.
do
	local env, K, ns, win = new({ enabled = true, compactBags = true, pins = true }, { bags = { [0] = { size = 6, items = { Item("sword"), Item("potion"), Item("cloth") } } } })
	local pins, groups = win.pinSection, win.sections[1].groups
	altClick(env, slot(ns, 0, 2))
	local copy = pins.order[1]
	assert(#pins.order == 1 and copy.pinned and shown(copy.button) and copy.icon:GetTexture() == 134829, "Alt-click pins the potion into Pinned")
	assert(copy.button:GetID() == 2 and copy.button:GetParent():GetID() == 0, "the copy is Blizzard's button for the same bag slot")
	assert(groups.consumables.total == 1 and shown(slot(ns, 0, 2).button), "and the potion stays in its section")
	assert(shown(pins.cap) and select(5, pins.view:GetPoint(1)) > select(5, win.viewport:GetPoint(1)), "Pinned sits above the sections")
	write(env, K, "pinsOnly", true)
	assert(not shown(slot(ns, 0, 2).button) and groups.consumables.total == 0, "Only in Pinned takes it out of its section")
	write(env, K, "recentItems", true)
	env._new["0:2"] = true
	env.FireEvent("BAG_UPDATE_DELAYED")
	env.RunTimers()
	assert(not groups.recent or groups.recent.total == 0, "and out of Recent items")
	write(env, K, "pinsOnly", false)
	assert(shown(slot(ns, 0, 2).button) and groups.recent.total == 1, "off puts it back")
	write(env, K, "recentItems", false)
	B.Put(env, 0, 2, nil)
	B.Put(env, 0, 5, Item("potion"))
	env.RunTimers()
	assert(#pins.order == 1 and pins.order[1].id == 5, "the copy follows the item to its new slot")
	env._locked["0:5"] = true
	env.FireEvent("ITEM_LOCK_CHANGED", 0, 5)
	assert(pins.order[1].state.locked and slot(ns, 0, 5).state.locked, "a picked-up item greys in both places")
	env._locked["0:5"] = nil
	env.FireEvent("ITEM_LOCK_CHANGED", 0, 5)
	write(env, K, "iconZoom", 12)
	assert(select(1, pins.order[1].icon:GetTexCoord()) == 0.12, "the copy follows the slot style")
	write(env, K, "iconZoom", 7)
	write(env, K, "compactBags", false)
	assert(shown(pins.view) and slot(ns, 0, 5).icon:GetAlpha() == 1, "the steady grid shows Pinned above it, the item undimmed")
	write(env, K, "pinsDim", true)
	assert(slot(ns, 0, 5).icon:GetAlpha() < 1 and pins.order[1].icon:GetAlpha() == 1 and slot(ns, 0, 1).icon:GetAlpha() == 1, "Dim pinned dims only the original")
	win:SetQuery("potion")
	assert(slot(ns, 0, 5).icon:GetAlpha() < 1 and pins.order[1].icon:GetAlpha() == 1, "a search keeps it dimmed")
	win:SetQuery("")
	write(env, K, "pinsInGrid", false)
	assert(#pins.order == 0 and not shown(pins.view) and slot(ns, 0, 5).icon:GetAlpha() == 1, "Pinned in grids off hides it and undims")
	write(env, K, "pinsInGrid", true)
	write(env, K, "pinsPerCharacter", false)
	assert(#pins.order == 0, "the shared pins start empty")
	altClick(env, slot(ns, 0, 1))
	write(env, K, "pinsPerCharacter", true)
	assert(#pins.order == 1 and pins.order[1].id == 5, "each character keeps its own pins")
	altClick(env, slot(ns, 0, 5))
	assert(#pins.order == 0, "Alt-click again unpins")
	env.HoldItem(Item("cloth"))
	altClick(env, slot(ns, 0, 3))
	env.HoldItem(nil)
	assert(#pins.order == 0, "no pin while an item is on the cursor")
	env.SetCombat(true)
	altClick(env, slot(ns, 0, 3))
	assert(#pins.order == 0, "a copy made in combat waits")
	env.SetCombat(false)
	env.RunTimers()
	assert(#pins.order == 1 and shown(pins.order[1].button), "and appears when combat ends")
	write(env, K, "pins", false)
	assert(#pins.order == 0 and not shown(pins.view) and slot(ns, 0, 5).icon:GetAlpha() == 1, "off hides Pinned")
	clean(env, K)
end

-- Opens to: one grid or bag by bag each time the window opens; the option applies at once.
do
	local env, K, ns, win = new({ enabled = true, compactBags = true, openTo = "bags" }, { bags = { [0] = { size = 4, items = { Item("sword") } }, [1] = { size = 2, items = { Item("potion") } } } })
	local groups = win.sections[1].groups
	assert(win.view == "bags" and groups.bag0.total == 4 and groups.bag1.total == 2, "bag by bag shows every slot of each bag")
	assert(groups.bag0.cap.label:GetText():lower():find("backpack", 1, true) and groups.bag0.rank < groups.bag1.rank, "named and in bag order")
	assert(not groups.equipment or groups.equipment.total == 0, "no item sections")
	write(env, K, "openTo", "grid")
	assert(not shown(groups.bag0.view) and shown(win.sections[1].view) and #win.sections[1].order == 6, "one grid at once")
	ns.Inventory.Close()
	env.RunTimers()
	write(env, K, "openTo", "all")
	ns.Inventory.Open()
	env.RunTimers()
	assert(win.view == "all" and groups.equipment.total == 1 and shown(groups.equipment.view), "all items restores the sections")
	clean(env, K)
end

-- The category list: entries, filtering, empty categories, the add entry, folding and hiding.
do
	local env, K, _, win = new({ enabled = true, compactBags = true, sidebar = true }, { bags = { [0] = { size = 6, items = { Item("sword"), Item("potion"), Item("cloth") } }, [-1] = { size = 2, items = { Item("key") } } } })
	local opened = {}
	K.Options.Open = function(page) opened[#opened + 1] = page return true end
	local list, groups, panel = win.list, win.sections[1].groups, win.panel
	assert(shown(list.frame) and entry(win, K.L["All items"]).item.selected and entry(win, K.L["Consumables"]).item.count == 1, "the list shows the views and each section with its count")
	local rows = list.scroll.rows
	local last = rows[#list.scroll:GetData()]
	assert(list.frame:GetLeft() >= panel:GetLeft() and list.frame:GetRight() < win.search:GetLeft() and last:GetBottom() > panel:GetBottom(), "the list sits in the window's left column, clear of the content")
	assert(not entry(win, K.L["Quest"]), "empty categories stay off the list")
	click(env, entry(win, K.L["Consumables"]))
	assert(win.only == "consumables" and shown(groups.consumables.view) and not shown(groups.equipment.view), "a click shows only that section")
	assert(entry(win, K.L["Consumables"]).item.selected, "and marks it")
	click(env, entry(win, K.L["Consumables"]))
	assert(win.only == nil and shown(groups.equipment.view), "a second click shows everything")
	click(env, entry(win, K.L["Keyring"]))
	assert(win.only == "section2" and shown(win.sections[2].view) and not win.viewport:IsShown(), "a plain section shows alone, with no empty band of sections")
	click(env, entry(win, K.L["Keyring"]))
	click(env, entry(win, K.L["One grid"]))
	assert(win.view == "grid" and shown(win.sections[1].view) and not shown(groups.equipment.view), "views switch")
	click(env, entry(win, K.L["All items"]))
	click(env, entry(win, K.L["Trade goods"]))
	B.Put(env, 0, 3, nil)
	env.RunTimers()
	assert(win.only == nil and shown(groups.equipment.view), "a section that empties falls back to everything")
	write(env, K, "sidebarEmpty", true)
	assert(entry(win, K.L["Quest"]) and entry(win, K.L["Quest"]).item.count == 0, "Empty categories lists them")
	click(env, entry(win, K.L["Add category"]))
	assert(opened[1].page == "Bags" and opened[1].key == "custom1.name", "the add entry opens the custom categories")
	write(env, K, "sidebarAdd", false)
	assert(not entry(win, K.L["Add category"]), "and can be removed")
	local wide, panelWide = list.frame:GetWidth(), panel:GetWidth()
	click(env, list.fold)
	assert(list.frame:GetWidth() < wide and not shown(rows[1].label) and shown(rows[1].mark), "folding leaves the marks")
	assert(W.Near(panelWide - panel:GetWidth(), wide - list.frame:GetWidth()), "and narrows the window by as much")
	write(env, K, "sidebarHide", true)
	assert(not shown(list.frame) and shown(list.expand), "a hidden folded list leaves the arrow by the title")
	assert(W.Near(win.search:GetLeft() - panel:GetLeft(), K.Widgets.WindowInset(panel)), "and gives the content its place back")
	local close = panel.closeButton
	assert(list.expand:GetRight() <= close:GetLeft(), "the arrow keeps clear of the close button")
	click(env, list.expand)
	assert(shown(list.frame) and not shown(list.expand) and shown(rows[1].label), "the arrow unfolds the list")
	write(env, K, "sidebar", false)
	assert(not shown(list.frame) and not shown(list.expand), "off removes the list")
	assert(W.Near(win.search:GetLeft() - panel:GetLeft(), K.Widgets.WindowInset(panel)), "and the content returns to the edge")
	clean(env, K)
end

-- The add entry opens the custom categories, which show only with sections. Wherever the window or the preview offers
-- the entry, its jump must land on a shown row, so in One grid neither offers it (Codex round 2 #16).
do
	local Effect = dofile("Tools/regression/settings_effect_lib.lua")
	local function offered(scroll, label)
		for _, item in ipairs(scroll and scroll:GetData() or {}) do
			if item.label == label then return item end
		end
	end
	local made = 0
	for _, layout in ipairs({ "categories", "grid" }) do
		local env, K, _, win = new({ enabled = true, compactBags = true, sidebar = true, layout = layout },
			{ bags = { [0] = { size = 6, items = { Item("sword"), Item("potion") } } } })
		K.Options.Open = function() made = made + 1 return true end
		local jumps = Effect.Jumps(K)
		local add = entry(win, K.L["Add category"])
		if add then click(env, add) end
		assert(#jumps == 0, layout .. ": " .. table.concat(jumps, "; "))
		local sections = layout == "categories"
		assert((add ~= nil) == sections, layout .. ": the window offers the add entry only with sections")
		local preview = K.Options.Preview("Bags")(env.CreateFrame("Frame", nil, K.Scale.Root()))
		assert((offered(preview.list, K.L["Add category"]) ~= nil) == sections, layout .. ": the preview offers it as the window does")
		clean(env, K)
	end
	assert(made == 1, "positive control: the add entry jumped once, from sections; it jumped " .. made .. " times")
end

-- A category filter names a section of the category view, so leaving that view drops it. An empty category picked in
-- the list must not leave the grid blank once the layout leaves sections, whatever Empty categories, hidden there,
-- holds (Codex round 3 #3).
for _, leave in ipairs({ { "layout", "grid" }, { "compactBags", false } }) do
	local env, K, ns, win = new({ enabled = true, compactBags = true, sidebar = true, sidebarEmpty = true },
		{ bags = { [0] = { size = 6, items = { Item("sword"), Item("potion") } } } })
	local function drawn()
		local count = 0
		for id = 1, 2 do
			local s = slot(ns, 0, id)
			if s.button:IsVisible() and s.icon:GetTexture() then count = count + 1 end
		end
		return count
	end
	assert(drawn() == 2, "sections draw both items")
	click(env, entry(win, K.L["Quest"]))
	assert(win.only == "quest" and drawn() == 0, "positive control: the empty Quest category shows alone, so no item is drawn")
	write(env, K, leave[1], leave[2])
	assert(drawn() == 2, leave[1] .. " leaves sections, so the grid draws both items; it drew " .. drawn() .. " under the filter " .. tostring(win.only))
	write(env, K, "sidebarEmpty", false)
	assert(drawn() == 2, "the hidden Empty categories row changes nothing")
	clean(env, K)
end

-- A filter lives only while the list offers what it names: a custom category picked in the list, whose rule is then
-- cleared, leaves the list even with Empty categories on, and its filter goes with it, so the bags draw again (round 5).
do
	local env, K, ns, win = new({ enabled = true, compactBags = true, sidebar = true, sidebarEmpty = true, custom1 = { name = "Tonics", rule = "potion" } },
		{ bags = { [0] = { size = 2, items = { Item("sword"), Item("potion") } } } })
	local function drawn()
		local count = 0
		for id = 1, 2 do
			local s = slot(ns, 0, id)
			if s.button:IsVisible() and s.icon:GetTexture() then count = count + 1 end
		end
		return count
	end
	click(env, entry(win, "Tonics"))
	assert(win.only == "custom1" and drawn() == 1, "positive control: Tonics shows alone, with its potion")
	write(env, K, "custom1.rule", "")
	assert(not entry(win, "Tonics"), "a category with no rule leaves the list, Empty categories on or not")
	assert(win.only == nil and drawn() == 2, "so its filter goes and both items draw; the filter is " .. tostring(win.only) .. " and " .. drawn() .. " items draw")
	clean(env, K)
end

-- Add category and Empty categories add to a list that names the category sections, so they follow the view a list
-- shows, not the saved layout. One grid picked in the window's list, or Opens to One grid, offers neither there, and
-- their rows show only while a list on screen names the categories: the settings preview's, which shows the view the
-- window opens to, or an open bag or bank window's (Codex round 3 #3).
do
	local Effect = dofile("Tools/regression/settings_effect_lib.lua")
	local env, K, ns, win = new({ enabled = true, compactBags = true, sidebar = true, sidebarEmpty = true },
		{ bags = { [0] = { size = 6, items = { Item("sword"), Item("potion") } } }, bank = { [6] = { size = 4, items = { Item("helm") } } } })
	local preview = K.Options.Preview("Bags")(env.CreateFrame("Frame", nil, K.Scale.Root()))
	local ADD, QUEST = K.L["Add category"], K.L["Quest"]
	local function row(key)
		for _, e in ipairs(Effect.Rows(K, "Bags")) do
			if e.row.key == key then return Effect.Shown(K, "Bags", e) end
		end
	end
	local function previewed(label)
		preview:Refresh()
		for _, item in ipairs(preview.list:GetData()) do
			if item.label == label then return true end
		end
		return false
	end
	local function rows(state, context)
		assert(row("sidebarAdd") == state and row("sidebarEmpty") == state, context .. ": both rows are " .. state
			.. "; Add category entry is " .. row("sidebarAdd") .. ", Empty categories " .. row("sidebarEmpty"))
	end
	assert(entry(win, ADD) and entry(win, QUEST) and previewed(ADD) and previewed(QUEST), "positive control: All items in sections offers both, in the window and the preview")
	rows("shown", "All items in sections")
	click(env, entry(win, K.L["One grid"]))
	assert(not entry(win, ADD) and not entry(win, QUEST), "One grid picked in the list names no category, so it offers neither")
	assert(previewed(ADD) and previewed(QUEST), "the preview still shows the window opening to All items")
	rows("shown", "One grid picked while the preview shows All items")
	write(env, K, "sidebarAdd", false)
	assert(not previewed(ADD), "so Add category entry acts on the preview")
	write(env, K, "sidebarAdd", true)
	write(env, K, "openTo", "grid")
	assert(win.view == "grid" and not entry(win, ADD) and not entry(win, QUEST), "Opens to One grid: the window offers neither")
	assert(not previewed(ADD) and not previewed(QUEST), "and nor does the preview")
	rows("hidden", "Opens to One grid")
	for _, key in ipairs({ "sidebarAdd", "sidebarEmpty" }) do
		write(env, K, key, false)
		assert(not entry(win, ADD) and not entry(win, QUEST) and not previewed(ADD) and not previewed(QUEST), key .. " off changes nothing while hidden")
		write(env, K, key, true)
	end
	click(env, entry(win, K.L["All items"]))
	assert(entry(win, ADD) and entry(win, QUEST), "All items picked in the list brings both back")
	rows("shown", "All items picked while opening to One grid")
	ns.Inventory.Close()
	env.RunTimers()
	rows("hidden", "the window shut, opening to One grid")
	env.SetBank(true)
	env.RunTimers()
	assert(entry(ns.Bank.window, ADD), "the bank, which has no views, names its categories in sections")
	rows("shown", "at the bank")
	clean(env, K)
end

-- Those two rows read which lists are on screen, so the settings window, open on the Bags page, redraws them the
-- moment a bag window opens, shuts, changes view or starts or stops browsing a saved character, with no settings write
-- in between.
do
	local O = dofile("Tools/regression/options_env.lua")
	local Load = dofile("Tools/regression/load_files.lua")
	local env, K, ns, win = new({ enabled = true, compactBags = true, sidebar = true, sidebarEmpty = true, openTo = "grid" }, {
		bags = { [0] = { size = 6, items = { Item("sword"), Item("potion") } } }, bank = { [6] = { size = 4, items = { Item("helm") } } },
		setup = function(e)
			e.C_AddOns = { LoadAddOn = function(name)
				if name == "KstyleUI_Options" and not e._addons.KstyleUI_Options then Load(O.Files(), e) end
				return true
			end }
		end,
	})
	K.Options.Open("Bags")
	env.RunTimers()
	local settings = env._addons.KstyleUI_Options.Window
	local function drawn(key)
		for _, item in ipairs(settings.State().items) do
			if item.module == "Bags" and item.key == key then return true end
		end
		return false
	end
	local function rows(expected, context)
		assert(drawn("sidebarAdd") == expected and drawn("sidebarEmpty") == expected, context .. ": the settings window draws both rows " .. (expected and "shown" or "hidden")
			.. "; Add category entry " .. tostring(drawn("sidebarAdd")) .. ", Empty categories " .. tostring(drawn("sidebarEmpty")))
	end
	assert(settings.State().page == "Bags" and drawn("sidebar"), "positive control: the settings window draws the Bags page, Category list included")
	rows(false, "the bag window open in One grid")
	local fired = 0
	K.Callbacks.Register("RowRulesChanged", "test-bags-parity-2", function() fired = fired + 1 end)
	B.Put(env, 0, 3, Item("cloth"))
	env.RunTimers()
	assert(fired == 0, "a bag window that only refreshes asks for no redraw; it asked " .. fired .. " times")
	click(env, entry(win, K.L["All items"]))
	assert(fired == 1, "positive control: picking a view asks for one redraw; it asked " .. fired .. " times")
	rows(true, "All items picked in the bag window's list")
	click(env, entry(win, K.L["One grid"]))
	rows(false, "One grid picked again")
	click(env, entry(win, K.L["All items"]))
	local characters = K.Store.Account().inventory.characters
	characters["Realm-Ayla"] = { name = "Ayla", realm = "Realm", class = "MAGE", seen = os.time(), bags = {}, bank = {}, items = {}, free = 1, total = 1 }
	assert(win.picker:SetValue("Realm-Ayla"))
	env.RunTimers()
	rows(false, "a saved character browsed, which puts the list away")
	assert(win.picker:SetValue(K.Store.CharacterKey()))
	env.RunTimers()
	rows(true, "this character's bags back in All items")
	ns.Inventory.Close()
	env.RunTimers()
	rows(false, "the bag window shut")
	env.SetBank(true)
	env.RunTimers()
	rows(true, "the bank opened")
	env.SetBank(false)
	env.RunTimers()
	rows(false, "the bank shut")
	clean(env, K)
end

-- A saved character's view files their items under the categories in force, and custom categories are in force only
-- in sections, where their rows show. Outside sections an item a custom category held files under its built-in
-- category, and renaming the hidden category or clearing its rule changes nothing; in sections the category shows and
-- its rows act. A category whose rule is cleared returns its items to their built-in categories, and any write shows
-- what a fresh browse would.
do
	local Effect = dofile("Tools/regression/settings_effect_lib.lua")
	local POTION, CLOTH, HEARTH = Item("potion").itemID, Item("cloth").itemID, Item("hearth").itemID
	local ALT = "Realm-Ayla"
	local function browse(layout, custom1)
		local env, K, ns, win = new({ enabled = true, compactBags = true, layout = layout, custom1 = custom1 or { name = "Supplies", rule = "potion | hearth" } },
			{ bags = { [0] = { size = 4, items = { Item("potion"), Item("cloth"), Item("hearth") } } } })
		K.Store.Account().inventory.characters[ALT] = {
			name = "Ayla", realm = "Realm", class = "MAGE", seen = os.time(), money = 100, free = 1, total = 4,
			bags = { [POTION] = 4, [CLOTH] = 20, [HEARTH] = 1 }, bank = { [HEARTH] = 1, [CLOTH] = 5 },
			items = {
				[POTION] = { icon = 134829, quality = 1, cat = "custom1", name = "Minor Healing Potion" },
				[HEARTH] = { icon = 134414, quality = 1, cat = "custom1", name = "Hearthstone" },
				[CLOTH] = { icon = 132905, quality = 1, cat = "tradeGoods", name = "Silk Cloth" },
			},
		}
		env.RunTimers()
		assert(win.picker:SetValue(ALT), "the picker offers the saved character")
		env.RunTimers()
		return env, K, ns, win
	end
	local function look(win)
		local out = {}
		for _, group in ipairs(win.remote.groups) do
			if group.cap:IsVisible() then
				local ids = {}
				for _, tile in ipairs(group.tiles) do
					if tile.button:IsVisible() and tile.entry then ids[#ids + 1] = tile.entry.id end
				end
				out[#out + 1] = group.cap.label:GetText() .. "=" .. table.concat(ids, ",")
			end
		end
		return table.concat(out, " ")
	end
	-- liveLook(win) -> the live bags' sections in the order they draw, each with its items' IDs in slot order.
	local function liveLook(win)
		local caps, parts = {}, {}
		for _, group in pairs(win.sections[1].groups) do
			if group.cap:IsVisible() then caps[#caps + 1] = group end
		end
		table.sort(caps, function(a, b) return a.rank < b.rank end)
		for i, group in ipairs(caps) do
			local ids = {}
			for j, s in ipairs(group.order) do ids[j] = s.record.itemID end
			parts[i] = group.cap.label:GetText() .. "=" .. table.concat(ids, ",")
		end
		return table.concat(parts, " ")
	end
	local function row(K, key)
		for _, e in ipairs(Effect.Rows(K, "Bags")) do
			if e.row.key == key then return Effect.Shown(K, "Bags", e) end
		end
	end
	local SECTIONS = "SUPPLIES=6948,118 TRADE GOODS=4306 BANK=6948,4306"
	local BUILT_IN = "CONSUMABLES=118 TRADE GOODS=4306 OTHER=6948 BANK=4306,6948"
	local env, K, _, win = browse("categories")
	assert(look(win) == SECTIONS, "positive control: in sections the saved character's custom category shows, got " .. look(win))
	assert(row(K, "custom1.name") == "shown" and row(K, "custom1.rule") == "shown", "and its rows show")
	write(env, K, "custom1.name", "Tonics")
	assert(look(win) == SECTIONS:gsub("SUPPLIES", "TONICS"), "renaming it renames its heading, got " .. look(win))
	write(env, K, "custom1.name", "Supplies")
	write(env, K, "layout", "grid")
	assert(look(win) == BUILT_IN, "One grid takes the custom category out of force: its items file under their built-in categories, got " .. look(win))
	assert(row(K, "custom1.name") == "hidden" and row(K, "custom1.rule") == "hidden", "while its rows hide")
	write(env, K, "custom1.name", "Tonics")
	assert(look(win) == BUILT_IN, "renaming the hidden category changes nothing, got " .. look(win))
	write(env, K, "custom1.rule", "")
	assert(look(win) == BUILT_IN, "nor does clearing its rule, got " .. look(win))
	write(env, K, "layout", "categories")
	assert(look(win) == BUILT_IN, "back in sections, a category with no rule is not in force either, got " .. look(win))
	clean(env, K)
	for _, fresh in ipairs({ { "grid" }, { "categories", { name = "Supplies", rule = "" } } }) do
		local env2, K2, _, win2 = browse(fresh[1], fresh[2])
		assert(look(win2) == BUILT_IN, "a fresh browse in " .. fresh[1] .. " shows the same, got " .. look(win2))
		clean(env2, K2)
	end
	-- The character's own scan decides nothing: their items sort by the categories in force as they are viewed, as the
	-- live bags sort, whatever layout their bags were in when they were saved, and a rule edited since moves them as
	-- it moves the live items (round 5).
	local C = dofile("Tools/regression/core_env.lua")
	local function login(player, saved, items)
		local game, core, ns = B.New({ player = player, saved = saved, bags = { [0] = { size = 3, items = items or { Item("potion"), Item("cloth") } } } })
		game.ToggleAllBags()
		game.RunTimers()
		return game, core, ns.Inventory.window
	end
	for _, scanned in ipairs({ "grid", "categories" }) do
		local first, core = login("Sample", { version = 51, profiles = { Default = { Bags = {
			enabled = true, compactBags = true, layout = scanned, custom1 = { name = "Stash", rule = "potion" },
		} } } })
		local key = core.Store.CharacterKey()
		clean(first, core)
		local viewer, K3, win3 = login("Viewer", C.DeepCopy(first.KstyleUIDB))
		write(viewer, K3, "layout", "categories")
		assert(win3.picker:SetValue(key), "the picker offers the saved character")
		viewer.RunTimers()
		assert(look(win3) == "STASH=118 TRADE GOODS=4306 BANK=", "saved in " .. scanned .. " and viewed in sections, the potion is in Stash, got " .. look(win3))
		write(viewer, K3, "custom1.rule", "cloth")
		assert(look(win3) == "STASH=4306 CONSUMABLES=118 BANK=", "with the rule moved to cloth, the saved view follows it, got " .. look(win3))
		assert(win3.picker:SetValue(K3.Store.CharacterKey()))
		viewer.RunTimers()
		local stash = win3.sections[1].groups.custom1
		assert(#stash.order == 1 and stash.order[1].record.name == "Silk Cloth", "as the live Stash does")
		clean(viewer, K3)
	end
	-- At default settings a grey item that sells for nothing files under Other and one that sells under Junk, as in the
	-- live bags, whether its character was saved now or by the version 2 store, which kept a category in place of
	-- whether it sells.
	local GREYS = { Item("greyNoValue"), Item("junk"), Item("hearth") }
	local NOTE, FANG = Item("greyNoValue").itemID, Item("junk").itemID
	local first, core = login("Sample", nil, GREYS)
	local key = core.Store.CharacterKey()
	clean(first, core)
	local legacy = C.DeepCopy(first.KstyleUIDB)
	local stored = legacy.account.inventory
	stored.version = 2
	stored.characters[key].bagCopies, stored.characters[key].bankCopies = nil, nil
	for id, item in pairs(stored.characters[key].items) do
		item.noValue = nil
		item.cat = id == FANG and "junk" or "other"
	end
	for _, saved in ipairs({ { "saved now", C.DeepCopy(first.KstyleUIDB) }, { "saved by the version 2 store", legacy } }) do
		local viewer, K4, win4 = login("Viewer", saved[2], GREYS)
		assert(win4.picker:SetValue(key), "the picker offers the saved character")
		viewer.RunTimers()
		local want = "OTHER=" .. Item("hearth").itemID .. "," .. NOTE .. " JUNK=" .. FANG .. " BANK="
		assert(look(win4) == want, saved[1] .. ": the grey note that sells for nothing is Other, the fang Junk, got " .. look(win4))
		local tiles = {}
		for _, group in ipairs(win4.remote.groups) do
			for _, tile in ipairs(group.tiles) do
				if tile.button:IsVisible() and tile.entry then tiles[tile.entry.id] = tile end
			end
		end
		assert(tiles[FANG].junk:IsShown(), saved[1] .. ": positive control: the fang wears the junk marker")
		assert(not tiles[NOTE].junk:IsShown(), saved[1] .. ": the note, which sells for nothing, wears none, as in its section")
		local search = win4.search
		search:SetText("junk")
		search:GetScript("OnTextChanged")(search, true)
		viewer.RunTimers()
		assert(tiles[FANG].state.match and not tiles[NOTE].state.match, saved[1] .. ": a junk search finds the fang and not the note")
		clean(viewer, K4)
	end
	-- A rule reads a saved item as it read the live one: the scan keeps whether it was bound and its item level, so a
	-- bound rule takes the soulbound ring and an item level rule the unbound helm, while the unbound sword stays gear.
	local GEAR = { Item("ring", { bound = true }), Item("helm"), Item("sword") }
	local RULES = { version = 51, profiles = { Default = { Bags = {
		enabled = true, compactBags = true, custom1 = { name = "Soulbound", rule = "bound" }, custom2 = { name = "High", rule = "ilvl>50" },
	} } } }
	local scanner, scanned = login("Sample", RULES, GEAR)
	local gearKey = scanned.Store.CharacterKey()
	clean(scanner, scanned)
	local viewer, K5, win5 = login("Viewer", C.DeepCopy(scanner.KstyleUIDB), GEAR)
	local ring = win5.sections[1].groups.custom1
	assert(ring and #ring.order == 1 and ring.order[1].record.name == "Band of Thorns", "positive control: the live bags put the soulbound ring under Soulbound")
	assert(win5.picker:SetValue(gearKey), "the picker offers the saved character")
	viewer.RunTimers()
	local RING, HELM, SWORD = Item("ring").itemID, Item("helm").itemID, Item("sword").itemID
	local gear = "SOULBOUND=" .. RING .. " HIGH=" .. HELM .. " EQUIPMENT=" .. SWORD .. " BANK="
	assert(look(win5) == gear, "the saved view files them as the live bags do, got " .. look(win5))
	clean(viewer, K5)
	-- A saved character's sections hold their items in the order the live bags would, for items the viewing character
	-- never carried too: the game knows every item's class, so a saved bandage is a consumable, ahead of the potion.
	local SUPPLIES = { Item("bandage"), Item("potion"), Item("cloth") }
	local IN_SECTIONS = { version = 51, profiles = { Default = { Bags = { enabled = true, compactBags = true } } } }
	local carrier, carried, carrierWin = login("Sample", IN_SECTIONS, SUPPLIES)
	local liveOrder = liveLook(carrierWin)
	assert(liveOrder == "CONSUMABLES=6949,118 TRADE GOODS=4306", "positive control: the live bags file the bandage with the potion, got " .. liveOrder)
	local carrierKey = carried.Store.CharacterKey()
	clean(carrier, carried)
	local onlooker, K6, win6 = login("Viewer", C.DeepCopy(carrier.KstyleUIDB), { Item("sword") })
	assert(win6.picker:SetValue(carrierKey), "the picker offers the saved character")
	onlooker.RunTimers()
	assert(look(win6) == liveOrder .. " BANK=", "the saved view orders their sections as the live bags do, got " .. look(win6))
	clean(onlooker, K6)
	-- A rule reads each saved copy as the last scan saw it: its new mark too, and each copy of one item its own facts,
	-- so a bound ring and an unbound one file apart whatever their slot order. A character the version 2 store saved,
	-- which kept a category instead of the facts, keeps that category until its next scan (round 6).
	local function carry(rule, items, marked)
		local game, kit, ns = B.New({ player = "Carrier", saved = { version = 52, profiles = { Default = { Bags = {
			enabled = true, compactBags = true, custom1 = { name = "Matched", rule = rule },
		} } } }, bags = { [0] = { size = 2, items = items } }, setup = function(e) if marked then e._new["0:1"] = true end end })
		game.ToggleAllBags()
		game.RunTimers()
		return game, kit, ns.Inventory.window
	end
	local CASES = {
		{ "a new ring under a new rule", "new", { Item("ring"), Item("sword") }, "MATCHED=" .. RING .. " EQUIPMENT=" .. SWORD, true },
		{ "a bound ring, then an unbound one", "bound", { Item("ring", { bound = true }), Item("ring") }, "MATCHED=" .. RING .. " EQUIPMENT=" .. RING },
		{ "an unbound ring, then a bound one", "bound", { Item("ring"), Item("ring", { bound = true }) }, "MATCHED=" .. RING .. " EQUIPMENT=" .. RING },
		{ "a bound ring the version 2 store saved", "bound", { Item("ring", { bound = true }), Item("sword") }, "MATCHED=" .. RING .. " EQUIPMENT=" .. SWORD, false, true },
	}
	local problems = {}
	for _, case in ipairs(CASES) do
		local game, kit, carrierBags = carry(case[2], case[3], case[5])
		local live = liveLook(carrierBags)
		assert(live == case[4], case[1] .. ": positive control: the live bags file it so, got " .. live)
		local carrierName = kit.Store.CharacterKey()
		clean(game, kit)
		B.CoreEnv.Logout(game)
		local saved = C.DeepCopy(game.KstyleUIDB)
		if case[6] then
			local inventory = saved.account.inventory
			inventory.version = 2
			local character = inventory.characters[carrierName]
			character.bagCopies, character.bankCopies = nil, nil
			for id, item in pairs(character.items) do
				item.cat = id == RING and "custom1" or "equipment"
				item.noValue, item.bound, item.level = nil, nil, nil
			end
		end
		local onlooker7, K7, win7 = login("Viewer", saved, case[3])
		assert(win7.picker:SetValue(carrierName), case[1] .. ": the picker offers the saved character")
		onlooker7.RunTimers()
		if look(win7) ~= live .. " BANK=" then
			problems[#problems + 1] = case[1] .. ": the live bags show " .. live .. ", the saved view " .. look(win7)
		end
		clean(onlooker7, K7)
	end
	assert(#problems == 0, table.concat(problems, "; "))
end

-- The bank's list shows its tabs; a tab shows alone; Bank tabs in the list off drops them.
do
	local env, K, ns = new({ enabled = true, sidebar = true }, { bank = { [6] = { size = 4, items = { Item("helm") } }, [7] = { size = 3, items = { Item("potion") } } } })
	env.SetBank(true)
	env.RunTimers()
	local bank = ns.Bank.window
	assert(entry(bank, K.L["All tabs"]) and entry(bank, "Tab 2") and not entry(bank, K.L["One grid"]), "the bank lists its tabs, not the bag views")
	click(env, entry(bank, "Tab 2"))
	assert(#bank.sections[1].order == 3 and bank.sections[1].order[1].bag == 7, "a tab shows alone")
	click(env, entry(bank, K.L["All tabs"]))
	assert(#bank.sections[1].order == 7, "All tabs shows them all")
	click(env, entry(bank, "Tab 1"))
	write(env, K, "sidebarTabs", false)
	assert(not entry(bank, "Tab 1"), "off drops the tabs")
	env.SetBank(false)
	env.SetBank(true)
	env.RunTimers()
	assert(bank.onlyBag == nil and #bank.sections[1].order == 7, "a new visit shows every tab")
	clean(env, K)
end

-- The preview: Sort to bottom shows the empty sample first.
do
	local env, K = new({ enabled = true }, {})
	local preview = K.Options.Preview("Bags")(env.CreateFrame("Frame", nil, K.Scale.Root()))
	assert(preview.slots[1].icon:GetTexture() == 134829)
	write(env, K, "sortBottom", true)
	preview:Refresh()
	assert(preview.slots[1].icon:GetTexture() == nil and preview.slots[2].icon:GetTexture() == 134829, "the empty sample comes first")
	write(env, K, "sortBottom", false)
	preview:Refresh()
	assert(preview.slots[1].icon:GetTexture() == 134829, "off restores the samples")
	clean(env, K)
end

print("bags parity 2 ok: shrink, sort to bottom, currencies, pins, views, the category list and the preview")
