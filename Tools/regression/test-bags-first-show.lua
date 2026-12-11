-- test-bags-first-show.lua: AGENTS.md's Draw on first show for the bag window, in its default and compact layouts. The window and its slots are laid out while hidden, so on the first open, on a reopen after a bag change while closed, after a slot size change while closed, on a bag change, a removed item and a junk item landing in an empty slot while open, on a plain reopen, and on a first open in combat, at once with the item buttons not protected (the module's README) and when combat ends with them protected (as test-bags-grouping models them, with no anchoring the game blocks), also when the window closes before combat ends, every shown texture of the window draws, its title cap, close glyph and slot icons included: none is left with an invalid rect. With the category list on, which lays the closed window out and builds the list's chevrons while hidden, the fold chevron's glyph draws on the first open, folded and unfolded, on a reopen and on a first open in combat, as does the unfold chevron by the title when Hide the folded list is on. The character picker and the bank's Bank and Warband tabs are built hidden in the closed window and shown later, so in both layouts the picker's chevron draws when another character is saved, and the tab strip's underline and glow draw when a Warband bank is viewable, on the first open, on a reopen and on a first open in combat.
local B = dofile("Tools/regression/bags_env.lua")
local W, Item = B.W, B.Item

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Bags()
	return {
		[0] = { size = 16, items = { [1] = Item("potion"), [2] = Item("sword"), [3] = Item("helm"), [4] = Item("junk"), [5] = Item("hearth") } },
		[1] = { size = 8, items = { [1] = Item("cloth"), [8] = Item("ring") } },
		[-1] = { size = 4, items = { [1] = Item("key") } },
	}
end

local function FrameDrawn(env, K, frame, what)
	assert(frame:IsVisible(), what .. ": it shows")
	local undrawn = Undrawn(frame, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": it shows " .. #undrawn .. " textures with an invalid rect, not drawn, the first "
		.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Drawn(env, K, ns, what)
	FrameDrawn(env, K, ns.Inventory.window.panel, what .. ", the bag window")
end

local function CapsShown(caps, what)
	local shown = 0
	for _, cap in ipairs(caps) do
		if cap:IsVisible() then
			assert(cap.gem:IsVisible() and cap.rule:IsVisible(), what .. ": the section cap " .. tostring(cap.label:GetText()) .. " shows its diamond and its rule")
			shown = shown + 1
		end
	end
	return shown
end

local function SectionCaps(win)
	local caps = {}
	for _, section in ipairs(win.sections) do
		for _, group in pairs(section.groups or {}) do
			if group.cap then caps[#caps + 1] = group.cap end
		end
	end
	return caps
end

local function Toggle(env)
	env.ToggleAllBags()
	env.RunTimers()
	W.Settle(env)
end

local function Change(env, bag, slot, item)
	B.Put(env, bag, slot, item)
	env.RunTimers()
	W.Settle(env)
end

local function New(compact)
	local env, K, ns = B.New({ bags = Bags() })
	if compact then K.Options.Write("Bags", "compactBags", true) end
	env.RunTimers()
	return env, K, ns
end

local function SecureButtons(ns)
	local buttons = {}
	for _, bagSlots in pairs(ns.Inventory.window.slots) do
		for _, slot in pairs(bagSlots) do buttons[#buttons + 1] = slot.button end
	end
	return buttons
end

for _, compact in ipairs({ false, true }) do
	local layout = compact and "compact" or "default"
	local env, K, ns = New(compact)
	Toggle(env)
	Drawn(env, K, ns, layout .. ", the first open")
	Toggle(env)
	Change(env, 0, 6, Item("ring"))
	Toggle(env)
	Drawn(env, K, ns, layout .. ", reopened after a bag change while closed")
	Toggle(env)
	K.Options.Write("Bags", "slotSize", 44)
	env.RunTimers()
	Toggle(env)
	Drawn(env, K, ns, layout .. ", reopened after a slot size change while closed")
	Change(env, 1, 3, Item("potion"))
	Drawn(env, K, ns, layout .. ", a bag change while open")
	Change(env, 0, 1, nil)
	Drawn(env, K, ns, layout .. ", an item removed while open")
	Change(env, 0, 7, Item("junk"))
	Drawn(env, K, ns, layout .. ", junk landing in an empty slot while open")
	Toggle(env)
	Toggle(env)
	Drawn(env, K, ns, layout .. ", a plain reopen")

	env, K, ns = New(compact)
	env.SetCombat(true)
	Toggle(env)
	Drawn(env, K, ns, layout .. ", a first open in combat, the item buttons not protected (the module's README)")
	env.SetCombat(false)
	env.RunTimers()

	env, K, ns = New(compact)
	W.Lockdown(env, SecureButtons(ns))
	env.SetCombat(true)
	Toggle(env)
	assert(#env._blockedAnchors == 0, layout .. ", a first open in combat: the game blocks " .. #env._blockedAnchors .. " anchoring calls, the first " .. tostring(env._blockedAnchors[1]))
	env.SetCombat(false)
	env.RunTimers()
	Drawn(env, K, ns, layout .. ", a first open in combat, once combat ends")

	env, K, ns = New(compact)
	W.Lockdown(env, SecureButtons(ns))
	env.SetCombat(true)
	Toggle(env)
	Toggle(env)
	env.SetCombat(false)
	env.RunTimers()
	Toggle(env)
	assert(#env._blockedAnchors == 0, layout .. ", opened and closed in combat: the game blocks " .. #env._blockedAnchors .. " anchoring calls")
	Drawn(env, K, ns, layout .. ", opened and closed in combat, then reopened after it")
end

local function NewList(hide)
	local env, K, ns = New(false)
	K.Options.Write("Bags", "sidebar", true)
	K.Options.Write("Bags", "sidebarHide", hide)
	env.RunTimers()
	assert(ns.Inventory.window.list and not ns.Inventory.window.panel:IsVisible(), "turning the category list on builds it in the closed window")
	return env, K, ns
end

local function ChevronDrawn(env, K, ns, what, name)
	Drawn(env, K, ns, what)
	assert(ns.Inventory.window.list[name].glyph:IsVisible(), what .. ": the " .. name .. " chevron shows its glyph")
end

local function ClickChevron(env, ns, name)
	W.Click(ns.Inventory.window.list[name])
	env.RunTimers()
	W.Settle(env)
end

for _, hide in ipairs({ false, true }) do
	local mode = hide and "category list, folded list hidden" or "category list"
	local folded = hide and "expand" or "fold"
	local env, K, ns = NewList(hide)
	Toggle(env)
	ChevronDrawn(env, K, ns, mode .. ", the first open", "fold")
	ClickChevron(env, ns, "fold")
	assert(ns.Inventory.window.folded, mode .. ": a click on the fold chevron folds the list")
	ChevronDrawn(env, K, ns, mode .. ", folded while open", folded)
	Toggle(env)
	Toggle(env)
	ChevronDrawn(env, K, ns, mode .. ", reopened folded", folded)
	ClickChevron(env, ns, folded)
	assert(not ns.Inventory.window.folded, mode .. ": a click on the " .. folded .. " chevron unfolds the list")
	ChevronDrawn(env, K, ns, mode .. ", unfolded again", "fold")

	env, K, ns = NewList(hide)
	W.Lockdown(env, SecureButtons(ns))
	env.SetCombat(true)
	Toggle(env)
	local glyph = ns.Inventory.window.list.fold.glyph
	assert(#env._blockedAnchors == 0, mode .. ", a first open in combat: the game blocks " .. #env._blockedAnchors .. " anchoring calls, the first " .. tostring(env._blockedAnchors[1]))
	assert(glyph:IsVisible() and glyph:IsRectValid(), mode .. ", a first open in combat: the fold chevron's glyph draws at once")
	env.SetCombat(false)
	env.RunTimers()
	ChevronDrawn(env, K, ns, mode .. ", a first open in combat, once combat ends", "fold")
end

local function NewBank(list)
	local env, K, ns = B.New({
		bags = Bags(),
		bank = { [6] = { size = 24, items = { [1] = Item("cloth"), [2] = Item("helm"), [3] = Item("sword") } }, [7] = { size = 8, items = { [3] = Item("potion") } } },
		bankTabs = { [B.BANK.Character] = { 6, 7 } },
	})
	K.Options.Write("Bags", "compactBags", true)
	K.Options.Write("Bags", "sidebar", list)
	env.RunTimers()
	return env, K, ns
end

local function Visit(env, atBank)
	env.SetBank(atBank)
	env.RunTimers()
	W.Settle(env)
end

for _, list in ipairs({ false, true }) do
	local mode = list and "compact bank, category list" or "compact bank"
	local env, K, ns = NewBank(list)
	local bank = ns.Bank.window
	for _, what in ipairs({ "the first open", "a reopen" }) do
		Visit(env, true)
		local shown = CapsShown(SectionCaps(bank), mode .. ", " .. what)
		assert(shown >= 3, mode .. ", " .. what .. ": the bank shows its section caps, got " .. shown)
		FrameDrawn(env, K, bank.panel, mode .. ", " .. what .. ", the bank window")
		Visit(env, false)
	end
end

local function NewBrowse(compact)
	local env, K, ns = B.New({ bags = Bags(), player = "Valerin", realm = "Lordaeron" })
	if compact then K.Options.Write("Bags", "compactBags", true) end
	env.RunTimers()
	local saved = K.Store.Account().inventory
	saved.characters["Lordaeron-Thargor"] = {
		name = "Thargor", realm = "Lordaeron", class = "WARRIOR", seen = saved.characters["Lordaeron-Valerin"].seen,
		bags = { [1001] = 1 }, bank = {}, items = { [1001] = { icon = 135274, quality = 2, name = "Worn Shortsword" } },
		free = 10, total = 24, bankFree = 20, bankTotal = 24, money = 12345,
	}
	saved.characters["Lordaeron-Ayla"] = {
		name = "Ayla", realm = "Lordaeron", class = "MAGE", seen = saved.characters["Lordaeron-Valerin"].seen,
		bags = {}, bank = {}, items = {}, free = 16, total = 16, money = 0,
	}
	return env, K, ns
end

local function Pick(env, win, key)
	assert(win.picker:IsShown() and win.picker:SetValue(key), "the character picker offers " .. key)
	env.RunTimers()
	W.Settle(env)
end

for _, compact in ipairs({ false, true }) do
	local layout = compact and "compact" or "default"
	local env, K, ns = NewBrowse(compact)
	Toggle(env)
	local win = ns.Inventory.window
	Pick(env, win, "Lordaeron-Thargor")
	local function RemoteCaps()
		local caps = {}
		for _, group in ipairs(win.remote.groups) do caps[#caps + 1] = group.cap end
		return CapsShown(caps, layout .. ", the saved view")
	end
	assert(RemoteCaps() == 2, layout .. ", browsing a saved character: its view shows a category cap and the Bank cap, got " .. RemoteCaps())
	FrameDrawn(env, K, win.remote.frame, layout .. ", the first look at a saved character, the saved view")
	Pick(env, win, "Lordaeron-Valerin")
	if compact then
		local shown = CapsShown(SectionCaps(win), layout .. ", back to this character")
		assert(shown >= 3, layout .. ", back to this character: the live sections show their caps, got " .. shown)
		FrameDrawn(env, K, win.viewport, layout .. ", back to this character, the live sections")
	end
	Pick(env, win, "Lordaeron-Thargor")
	FrameDrawn(env, K, win.remote.frame, layout .. ", a second look at the saved character, the saved view")
	Pick(env, win, "Lordaeron-Ayla")
	assert(RemoteCaps() == 1, layout .. ", a saved character with empty bags shows the Bank cap alone, got " .. RemoteCaps())
	FrameDrawn(env, K, win.remote.frame, layout .. ", a saved character with fewer sections, the saved view")
	Pick(env, win, "Lordaeron-Thargor")
	assert(RemoteCaps() == 2, layout .. ", back to a saved character with more sections: its caps show again, got " .. RemoteCaps())
	FrameDrawn(env, K, win.remote.frame, layout .. ", back to a saved character with more sections, the saved view")
end

local function PickerDrawn(env, K, win, what)
	assert(win.picker:IsVisible() and win.picker.chevron:IsVisible(), what .. ": the character picker shows its chevron")
	FrameDrawn(env, K, win.panel, what .. ", the bag window")
end

for _, compact in ipairs({ false, true }) do
	local layout = compact and "compact" or "default"
	local env, K, ns = NewBrowse(compact)
	Toggle(env)
	local win = ns.Inventory.window
	PickerDrawn(env, K, win, layout .. ", the first open with another character saved")
	Toggle(env)
	Toggle(env)
	PickerDrawn(env, K, win, layout .. ", a reopen with another character saved")
	Pick(env, win, "Lordaeron-Thargor")
	PickerDrawn(env, K, win, layout .. ", browsing a saved character")

	env, K, ns = NewBrowse(compact)
	env.SetCombat(true)
	Toggle(env)
	PickerDrawn(env, K, ns.Inventory.window, layout .. ", a first open in combat with another character saved")
	env.SetCombat(false)
	env.RunTimers()
end

local function NewWarband(compact)
	local env, K, ns = B.New({
		bags = Bags(),
		bank = { [6] = { size = 24, items = { [1] = Item("cloth"), [2] = Item("helm") } }, [15] = { size = 24, items = { [1] = Item("ring") } } },
		bankTabs = { [B.BANK.Character] = { 6 }, [B.BANK.Account] = { 15 } },
	})
	if compact then K.Options.Write("Bags", "compactBags", true) end
	env.RunTimers()
	return env, K, ns
end

local function TabsDrawn(env, K, bank, what)
	local tabs = bank.tabs
	assert(tabs:IsVisible() and tabs.underline:IsVisible() and tabs.underGlow:IsVisible(), what .. ": the Bank and Warband tabs show their underline and its glow")
	FrameDrawn(env, K, bank.panel, what .. ", the bank window")
end

for _, compact in ipairs({ false, true }) do
	local layout = compact and "compact" or "default"
	local env, K, ns = NewWarband(compact)
	local bank = ns.Bank.window
	Visit(env, true)
	TabsDrawn(env, K, bank, layout .. ", the bank's first open with a Warband bank")
	W.Click(bank.tabs.buttons[2])
	env.RunTimers()
	W.Settle(env)
	assert(bank.tabs:GetValue() == B.BANK.Account, layout .. ": a click on the Warband tab selects it")
	TabsDrawn(env, K, bank, layout .. ", the Warband tab clicked")
	Visit(env, false)
	Visit(env, true)
	TabsDrawn(env, K, bank, layout .. ", the bank's reopen on the Warband tab")

	env, K, ns = NewWarband(compact)
	env.SetCombat(true)
	Visit(env, true)
	TabsDrawn(env, K, ns.Bank.window, layout .. ", the bank's first open in combat with a Warband bank")
	env.SetCombat(false)
	env.RunTimers()
end

print("bags first show ok")
