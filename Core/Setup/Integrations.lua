-- Integrations.lua: overlapping-addon notices and optional, movable lanes and WeakAuras anchors.
local _, K = ...
local L, Widgets, Layout, Store = K.L, K.Widgets, K.Layout, K.Store
local Integration = { frames = {} }
K.Setup.Integrations = Integration

local OVERLAPS = {
	UnitFrames = { "ElvUI", "Tukui", "ShadowedUnitFrames", "PitBull4" },
	ActionBars = { "Bartender4", "Dominos", "ElvUI", "Tukui" },
	DataBars = { "Bartender4", "Dominos" },
	Meters = { "Details" },
	Nameplates = { "Plater", "Kui_Nameplates", "TidyPlates", "ElvUI" },
	GroupFrames = { "Grid2", "VuhDo", "HealBot", "ElvUI", "ShadowedUnitFrames" },
	Bags = { "Bagnon", "AdiBags", "BetterBags", "Baganator", "ElvUI" },
	Chat = { "Prat-3.0", "Chatter", "Chattynator", "ElvUI" },
	Skins = { "Questie" },
}
function Integration.RegisterSkins(list)
	Integration.Skins = list
end

function Integration.Loaded(name)
	local api = C_AddOns
	if not api or type(api.IsAddOnLoaded) ~= "function" then return false end
	local ok, loaded = pcall(api.IsAddOnLoaded, name)
	return ok and not Widgets.IsSecret(loaded) and loaded == true
end

function Integration.Addons()
	local api, out = C_AddOns, {}
	if not api or type(api.GetNumAddOns) ~= "function" or type(api.GetAddOnInfo) ~= "function" then return out end
	local ok, count = pcall(api.GetNumAddOns)
	if not ok or Widgets.IsSecret(count) or type(count) ~= "number" then return out end
	local character = UnitGUID and UnitGUID("player")
	if Widgets.IsSecret(character) then character = nil end
	for i = 1, count do
		local found, name, title = pcall(api.GetAddOnInfo, i)
		if found and not Widgets.IsSecret(name) and type(name) == "string" and not name:match("^Blizzard_") and not name:match("^KstyleUI") then
			local enabled = Integration.Loaded(name)
			if type(api.GetAddOnEnableState) == "function" then
				local read, state = pcall(api.GetAddOnEnableState, name, character)
				if read and not Widgets.IsSecret(state) and type(state) == "number" then enabled = state > 0 end
			end
			if enabled then
				local rows = Integration.AddonRows(name)
				if #rows > 0 then out[#out + 1] = { name = name, label = not Widgets.IsSecret(title) and type(title) == "string" and title ~= "" and title or name, rows = rows } end
			end
		end
	end
	table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
	return out
end

function Integration.AddonRows(addon)
	local rows = {}
	local function Add(module, key, recommended, label, help)
		if not Store.Defaults(module) then return end
		local row = K.Options.Row(module, key)
		if key ~= "enabled" and not row then return end
		rows[#rows + 1] = { module = module, key = key, recommended = recommended, type = row and row.type or "toggle",
			label = label or row.label, help = help or row.help, options = row and row.options }
	end
	for _, def in ipairs(Integration.Skins and Integration.Skins() or {}) do
		if def.addon == addon then Add("Skins", def.key .. ".enabled", true, L["Skin it"], def.help) end
	end
	for _, entry in ipairs(K.Setup.PICKER) do
		for _, name in ipairs(OVERLAPS[entry.name] or {}) do
			if name == addon then
				if entry.name == "Skins" then
					Add("Integrations", "questTracker", "kstyleui")
				elseif entry.name == "DataBars" then
					Add("DataBars", "micro.enabled", false, string.format(L["Enable %s"], L["Micro menu"]), L["Off keeps your other addon's micro menu (recommended)."])
					Add("DataBars", "bags.enabled", false, string.format(L["Enable %s"], L["Bag bar"]), L["Off keeps your other addon's bag bar (recommended)."])
				elseif entry.name == "Meters" then
					Add("Meters", "damage.shown", false, nil, L["Off keeps Details for damage; threat and swing stay available (recommended)."])
				else
					Add(entry.name, "enabled", false, string.format(L["Enable %s"], entry.label), L["Off keeps your other addon for this feature (recommended)."])
				end
			end
		end
	end
	return rows
end

local LEATRIX = {
	{ "RestoreChatMessages", "Chat", "history", L["Keep chat across sessions"] },
	{ "CombineAddonButtons", "Minimap", "column.drawer", L["Addon drawer button"] },
	{ "FasterLooting", "QoL", "fastLoot", L["Faster auto loot"] },
	{ "AutoRepairGear", "QoL", "autoRepair", L["Repair by itself"] },
	{ "AutoSellJunk", "Bags", "autoSellJunk", L["Sell junk by itself"] },
	{ "AutomateQuests", "QoL", "autoQuests", L["Accept and turn in quests"] },
	{ "MaxCameraZoom", "QoL", "maxCamera", L["Max camera distance"] },
}
local SWITCHED_OFF, ALREADY_OFF = "switchedOff", "alreadyOff"
function Integration.Leatrix(event)
	if not Store.IsLoaded() then return end
	local saved = rawget(_G, "LeaPlusDB")
	if Widgets.IsSecret(saved) or type(saved) ~= "table" or not Integration.Loaded("Leatrix_Plus") then saved = {} end
	local config = Store.Module("Integrations")
	for _, feature in ipairs(LEATRIX) do
		local toggle, module, key, label = unpack(feature)
		local value = saved[toggle]
		local on = not Widgets.IsSecret(value) and value == "On"
		if toggle == "CombineAddonButtons" then on = on and not Widgets.IsSecret(saved.MinimapModder) and saved.MinimapModder == "On" end
		local mark = config.leatrix[toggle]
		if on and mark == nil and Store.Defaults(module) then
			local switching = K.Options.Read(module, key) ~= false
			config.leatrix[toggle] = switching and SWITCHED_OFF or ALREADY_OFF
			if switching then
				K.Options.Write(module, key, false)
				if config.notices then
					K.Print(string.format(L["%s is off while Leatrix Plus handles it. Turn it back on in settings to use KstyleUI."], label))
				end
			end
		elseif event == "PLAYER_LOGIN" and not on and mark ~= nil and Store.Defaults(module) then
			config.leatrix[toggle] = nil
			if mark == SWITCHED_OFF and K.Options.Read(module, key) == false then
				K.Options.Write(module, key, true)
				if config.notices then K.Print(string.format(L["%s is back on now that Leatrix Plus no longer handles it."], label)) end
			end
		end
	end
end
K.Events.Register("Leatrix", "ADDON_LOADED", Integration.Leatrix)
K.Events.Register("Leatrix", "PLAYER_LOGIN", Integration.Leatrix)
K.Callbacks.Register("ProfileChanged", "Leatrix", Integration.Leatrix)

function Integration.Detected(module)
	local out = {}
	for _, name in ipairs(OVERLAPS[module] or {}) do
		if Integration.Loaded(name) then out[#out + 1] = name end
	end
	return out
end

function Integration.Note(module, standard)
	if Store.IsLoaded() and not Store.Module("Integrations").notices then return standard end
	local detected = Integration.Detected(module)
	if module == "Skins" and #detected > 0 then return L["Questie detected. Choose your quest tracker in Existing addons."] end
	return #detected > 0 and string.format(L["Also detected: %s. Choose above."], table.concat(detected, ", ")) or standard
end

local LANES = {
	{ key = "timerLane", label = L["Boss timers"], width = 360, height = 120, x = -500, y = 330 },
	{ key = "announcementLane", label = L["Boss announcements"], width = 520, height = 48, y = 420 },
	{ key = "weakAuras", label = L["WeakAuras anchor 1"], name = "KstyleUI_WeakAuras1", width = 180, height = 48, x = -300, y = 180 },
	{ key = "weakAuras", label = L["WeakAuras anchor 2"], name = "KstyleUI_WeakAuras2", width = 180, height = 48, x = 300, y = 180 },
}
Store.RegisterDefaults("Integrations", { notices = true, leatrix = {}, timerLane = true, announcementLane = true, weakAuras = true, questTracker = "" })
function Integration.QuestTracker()
	local config = Store.Module("Integrations")
	local addon = rawget(_G, "Questie")
	local profile = type(addon) == "table" and type(addon.db) == "table" and addon.db.profile
	local enabled
	if type(profile) == "table" then enabled = profile.trackerEnabled end
	if config.questTracker == "" and not Widgets.IsSecret(enabled) and type(enabled) == "boolean" then
		config.questTracker = enabled and "questie" or "kstyleui"
	end
	return config.questTracker == "both" and "both" or config.questTracker == "questie" and "questie" or "kstyleui"
end
K.Options.Register("Integrations", function() return {
	{ type = "header", label = L["Existing addons"] },
	{ type = "toggle", key = "notices", label = L["Other-addon notices"], help = L["Names overlapping addons in setup and explains boss-addon support. Off hides these notices."] },
	{ type = "dropdown", key = "questTracker", label = L["Quest tracker"], help = L["KstyleUI's card is recommended; keep Questie's map pins with either tracker, or show both."], showWhen = function() return #Integration.Detected("Skins") > 0 end, options = {
		{ value = "", label = L["Automatic"] },
		{ value = "kstyleui", label = L["Use KstyleUI's quest card"] },
		{ value = "questie", label = L["Use Questie's quest tracker"] },
		{ value = "both", label = L["Show both quest trackers"] },
	} },
	{ type = "toggle", key = "timerLane", label = L["Boss timer lane"], help = L["Reserve a movable 360 by 120 lane for your boss addon's timers."] },
	{ type = "toggle", key = "announcementLane", label = L["Announcement lane"], help = L["Reserve a movable 520 by 48 lane for boss announcements."] },
	{ type = "toggle", key = "weakAuras", label = L["WeakAuras anchors"], help = L["Two movable anchors; attach your own auras to KstyleUI_WeakAuras1 and KstyleUI_WeakAuras2."] },
} end)

local function Apply()
	if not Store.IsLoaded() then return end
	Integration.QuestTracker()
	K.Combat.Queue(function()
		local config = Store.Module("Integrations")
		for i, spec in ipairs(LANES) do
			local frame = Integration.frames[i]
			if config[spec.key] and not frame then
				frame = CreateFrame("Frame", spec.name, K.Scale.Root())
				Widgets.Size(frame, spec.width, spec.height)
				Integration.frames[i] = frame
				Layout.Register(frame, "integrations." .. (spec.name or spec.key), { anchor = "CENTER", x = spec.x or 0, y = spec.y }, { label = spec.label, module = "Integrations" })
			end
			if frame then
				Layout.SetLive("integrations." .. (spec.name or spec.key), config[spec.key])
				frame:SetShown(config[spec.key])
			end
		end
	end)
end
K.Callbacks.Register("SettingChanged", "Integrations", function(_, module) if module == "Integrations" then Apply() end end)
K.Callbacks.Register("ProfileChanged", "Integrations", Apply)
K.Events.Register("Integrations", "PLAYER_LOGIN", Apply)
K.Events.Register("Integrations", "ADDON_LOADED", function(_, name) if name == "Questie" then Integration.QuestTracker() end end)

local function LaneShown(i)
	return Store.Module("Integrations")[LANES[i].key] == true
end

function Integration.Preview(parent)
	local frame = CreateFrame("Frame", nil, parent)
	Widgets.Size(frame, 520, 190)
	local lanes = {}
	for i = 1, 2 do
		local spec = LANES[i]
		local lane = CreateFrame("Frame", nil, frame)
		lane.chrome = Widgets.Chrome(lane, { shape = "tile", fill = "deep", shadow = false })
		lane.text = CreateFrame("Frame", nil, lane)
		lane.label = Widgets.Text(lane.text, "caption", "textEmphasis")
		lane.label:SetText(spec.label)
		lanes[i] = lane
	end
	function frame:Model()
		return tostring(LaneShown(1)) .. "," .. tostring(LaneShown(2))
	end
	local function Style()
		for _, lane in ipairs(lanes) do Widgets.StyleText(lane.label) end
	end
	function frame:Refresh()
		Style()
		Widgets.Size(self, 520, 190)
		for i, lane in ipairs(lanes) do
			Widgets.Size(lane, LANES[i].width, LANES[i].height)
			Widgets.Point(lane, "TOP", self, "TOP", 0, i == 1 and 0 or -132)
			lane:SetShown(LaneShown(i))
			lane.text:SetScale(1 / self:GetScale())
			Widgets.Size(lane.text, 6, 6)
			Widgets.Point(lane.text, "CENTER", lane, "CENTER")
			Widgets.Point(lane.label, "CENTER", lane.text, "CENTER")
		end
		self.laidAt = Widgets.StyleStamp(self)
	end
	function frame:Restyle()
		if self:IsVisible() and self.laidAt ~= Widgets.StyleStamp(self) then self:Refresh() else Style() end
	end
	Widgets.Track(frame)
	frame:Refresh()
	return frame
end
