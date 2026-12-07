-- test-settings-effect-bags.lua: the reagent bag rows change the bag window a player sees, live, in every layout and view where they show, and each choice of the six Open and close with rows opens and closes the bags as it says at its window, in both HUD styles; a fresh load draws the same as the live write.
local B = dofile("Tools/regression/bags_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Bags"
local CANDIDATES = { "categorizeReagents", "separateReagents", "autoMerchant", "autoMail", "autoAuction", "autoTrade", "autoLoot", "autoQuest" }
local AUTO = { autoMerchant = true, autoMail = true, autoAuction = true, autoTrade = true, autoLoot = true, autoQuest = true }

local modules = {}

-- Boot(saved) -> env, K: the bags of a player with gear and a potion in the backpack and cloth in the reagent bag, with
-- the mailbox and auction house frames Blizzard shows at those windows.
local function Boot(saved)
	local env, K, ns = B.New({
		saved = saved,
		setup = function(e)
			e.SetCallLog(false)
			e.CreateFrame("Frame", "MailFrame", e.UIParent):Hide()
			e.CreateFrame("Frame", "AuctionHouseFrame", e.UIParent):Hide()
		end,
		bags = {
			[0] = { size = 6, items = { B.Item("sword"), B.Item("potion"), B.Item("cloth") } },
			[5] = { size = 3, items = { B.Item("cloth", { reagent = true }), B.Item("potion", { reagent = true }) } },
		},
	})
	modules[env] = ns
	return env, K
end

-- OpenBags(env) is the player pressing B when the bag window is shut; the show repeats after every write, so it never
-- shuts a window that is already open.
local function OpenBags(env)
	if not modules[env].Inventory.IsOpen() then
		env.ToggleAllBags()
		env.RunTimers()
	end
end

local function CloseBags(env)
	if modules[env].Inventory.IsOpen() then
		env.ToggleAllBags()
		env.RunTimers()
	end
end

-- Each window opens and closes as Forever's own code does at the pinned source (Gethe/wow-ui-source 9dc84f0):
-- MerchantFrame_OnShow and OnHide (Mainline/MerchantFrame.lua) call OpenAllBags(self, true) and CloseAllBags(self, true);
-- MailFrame_Show calls OpenAllBags(MailFrame) and MailFrame_Hide hides the frame, then calls CloseAllBags(self) from a
-- function that takes no self, so with no frame (Blizzard_MailFrame/MailFrame.lua); AuctionHouseFrameMixin's OnShow and
-- OnHide call OpenAllBags(self) and CloseAllBags(self) (Blizzard_AuctionHouseFrame.lua); the trade, loot and quest
-- windows call neither outside the gamepad style (Mainline/TradeFrame.lua), so only their events reach the bags.
local WINDOWS = {
	{
		"merchant",
		function(env) env.FireEvent("MERCHANT_SHOW") env.MerchantFrame:Show() env.OpenAllBags(env.MerchantFrame, true) end,
		function(env) env.MerchantFrame:Hide() env.CloseAllBags(env.MerchantFrame, true) env.FireEvent("MERCHANT_CLOSED") end,
	},
	{
		"mail",
		function(env) env.FireEvent("MAIL_SHOW") env.MailFrame:Show() env.OpenAllBags(env.MailFrame) end,
		function(env) env.FireEvent("MAIL_CLOSED") env.MailFrame:Hide() env.CloseAllBags(nil) end,
	},
	{
		"auction",
		function(env) env.AuctionHouseFrame:Show() env.OpenAllBags(env.AuctionHouseFrame) env.FireEvent("AUCTION_HOUSE_SHOW") end,
		function(env) env.AuctionHouseFrame:Hide() env.CloseAllBags(env.AuctionHouseFrame) env.FireEvent("AUCTION_HOUSE_CLOSED") end,
	},
	{ "trade", function(env) env.FireEvent("TRADE_SHOW") end, function(env) env.FireEvent("TRADE_CLOSED") end },
	{ "loot", function(env) env.FireEvent("LOOT_OPENED") end, function(env) env.FireEvent("LOOT_CLOSED") end },
	{ "quest", function(env) env.FireEvent("QUEST_DETAIL") end, function(env) env.FireEvent("QUEST_FINISHED") end },
}

-- Visits(env) walks up to each window with the bags shut, keeping what shows while it is open and once it has closed.
local function Visits(env)
	for i, window in ipairs(WINDOWS) do
		CloseBags(env)
		window[2](env)
		env.RunTimers()
		Effect.Keep(env, window[1] .. " open")
		window[3](env)
		env.RunTimers()
		Effect.Keep(env, window[1] .. " closed")
		if i == #WINDOWS then CloseBags(env) end
	end
end

-- Every choice of an Open and close with row does something of its own at its window (open and close, open only, leave
-- alone), so each one must draw differently from the current choice, not just one of them.
local function AutoValues(row, current, key)
	if AUTO[key] then return {} end
	return Effect.Values(row, current)
end
local function AutoChoices(key, row, current)
	if not AUTO[key] then return {} end
	local out = {}
	for _, option in ipairs(row.options) do
		if option.value ~= current then out[#out + 1] = option.value end
	end
	return out
end

-- The reagent rows in each layout and view a player can pick: sections by item type and its one-grid and bag-by-bag
-- views (Reagent bag in sections shows), and the fixed grid, compact one grid, list view and bag-by-bag view without
-- sections (Reagent bag apart shows). Marker on reagent bag items is the control: it draws on the reagent bag's slots.
local LAYOUTS = {
	{ "sections", { compactBags = true }, "categorizeReagents" },
	{ "sections, one-grid view", { compactBags = true, openTo = "grid" }, "categorizeReagents" },
	{ "sections, bag-by-bag view", { compactBags = true, openTo = "bags" }, "categorizeReagents" },
	{ "fixed grid", {}, "separateReagents" },
	{ "compact one grid", { compactBags = true, layout = "grid" }, "separateReagents" },
	{ "list view", { listView = true }, "separateReagents" },
	{ "fixed grid, bag-by-bag view", { openTo = "bags" }, "separateReagents" },
}

-- resolved: under Frames a fresh load replays the window's corner brackets through Widgets.Reanchor from the stub's
-- GetPoint, so the same anchor reads ("BOTTOMLEFT", f, "BOTTOMLEFT", nil, nil) there and without offsets live.
local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, layout in ipairs(LAYOUTS) do
		local bags = { enabled = true }
		for key, value in pairs(layout[2]) do bags[key] = value end
		results[#results + 1] = Effect.Judge({
			module = MODULE, resolved = true, label = "Bags under " .. style .. ", " .. layout[1], boot = Boot, show = OpenBags,
			profile = { HudStyle = { style = style }, Bags = bags },
			control = "reagentMark", keys = { layout[3] },
		})
	end
	results[#results + 1] = Effect.Judge({
		module = MODULE, resolved = true, label = "Bags under " .. style .. " at each window", boot = Boot, show = Visits,
		profile = { HudStyle = { style = style }, Bags = { enabled = true } },
		control = "slotSize", match = function(key) return AUTO[key] end,
		values = AutoValues, extra = AutoChoices,
	})
end

Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, CANDIDATES))
print("bags settings effect ok")
