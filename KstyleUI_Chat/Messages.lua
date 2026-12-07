-- Messages.lua: the chat's message pipeline: links and class-coloured names through Blizzard's chat filters, short channel names on each new line (and KstyleUI's own timestamps when the game cannot draw them, see Stamps.lua), coin icons lowered by the window's line spacing, each finished line handed to History.lua, and the dialog that copies a clicked link.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Safe = K.Safe
local Format, Windows, Stamps = ns.Format, ns.Windows, ns.Stamps

local Messages = {}
ns.Messages = Messages

local URL_EVENTS = {
	"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
	"CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
	"CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
	"CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_CHANNEL", "CHAT_MSG_COMMUNITIES_CHANNEL",
}
local LINK_EVENT = "SetItemRef"
local MENTION_EVENTS = {
	"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
}
local ROSTER_OWNER = "ChatNames"
local ROSTER_EVENTS = { "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "UNIT_NAME_UPDATE", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED" }
local TIP_ENTER, TIP_LEAVE = "ChatFrame.OnHyperlinkEnter", "ChatFrame.OnHyperlinkLeave"
local TIP_TYPES = { item = true, spell = true, achievement = true, quest = true, currency = true, enchant = true, talent = true, instancelock = true, glyph = true }

local IsSecret = Format.IsSecret
local floor = math.floor

local state = {
	active = false,
	settings = nil,
	opts = {},
	linkable = false,
	urls = false,
	names = false,
	urlsRegistered = false,
	namesRegistered = false,
	watching = false,
	pending = nil,
	out = nil,
	done = false,
	seen = 0,
	slot = nil,
	popup = nil,
	nudge = 0,
}
local hooked = setmetatable({}, { __mode = "k" })
local logged = {}
local roster = {}

local function Log(message)
	K.DevTest.Log(ns.NAME, message)
end

local function LogOnce(key, message)
	if not logged[key] then
		logged[key] = true
		Log(message)
	end
end

local function IsText(v)
	return not IsSecret(v) and type(v) == "string"
end

local function Match(message)
	local seen = state.seen + 1
	state.seen = seen
	if state.done or (state.slot and seen ~= state.slot) or not IsText(message) then
		return false
	end
	return message == state.pending
end

local function Replace(_, r, g, b, ...)
	state.done = true
	local nr, ng, nb = r, g, b
	if state.colour then
		nr, ng, nb = state.colour[1], state.colour[2], state.colour[3]
	end
	return state.out, nr, ng, nb, ...
end

local function Drawn(r, g, b)
	if IsSecret(r) or IsSecret(g) or IsSecret(b) or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
		return r, g, b, false
	end
	if r > 0.99 and g > 0.99 and b < 0.01 then
		local nr, ng, nb = K.Tokens.Color("chatSystem")
		return nr, ng, nb, true
	end
	return r, g, b, false
end

local function NewestSlot(frame)
	local buffer = frame.historyBuffer
	if type(buffer) ~= "table" or type(buffer.CalculateElementIndex) ~= "function" then
		LogOnce("slot", "the chat history's layout is unknown; a line is matched by its text alone")
		return nil
	end
	local ok, slot = pcall(buffer.CalculateElementIndex, buffer, 1)
	if ok and not IsSecret(slot) and type(slot) == "number" then
		return slot
	end
	return nil
end

local function Spacing(frame)
	local spacing = type(frame.GetSpacing) == "function" and frame:GetSpacing()
	if IsSecret(spacing) or type(spacing) ~= "number" or spacing ~= spacing then
		return 0
	end
	return floor(spacing + 0.5)
end

local function Moves(message)
	return IsText(message) and Format.NudgeCoins(message, state.nudge) ~= message
end

local function Nudge(message, ...)
	return Format.NudgeCoins(message, state.nudge), ...
end

local function Settle(frame)
	local side = Safe.Side(frame)
	if Windows.IsCombatLog(frame) then
		side.chatCoins = nil
		return
	end
	local want = state.active and Spacing(frame) or 0
	local have = side.chatCoins or 0
	if want == have then
		return
	end
	if type(frame.TransformMessages) ~= "function" then
		LogOnce("coins", "TransformMessages is missing; coin icons keep the height the line spacing gives them")
		return
	end
	side.chatCoins = want
	state.nudge = have - want
	frame:TransformMessages(Moves, Nudge)
	state.nudge = 0
end

local function OnAddMessage(frame, message, r, g, b, _, _, _, event)
	if not state.active or not IsText(message) or Windows.IsCombatLog(frame) then
		return
	end
	local history = ns.History
	local out, nr, ng, nb, recoloured = message, r, g, b, false
	if not (history and history.restoring) then
		local opts = state.opts
		opts.timestamp = opts.stamp
		if opts.stamp ~= "none" and Stamps.GameDraws() and Format.HasStamp(message) then
			opts.timestamp = "none"
		end
		out = Format.Decorate(message, IsText(event) and event or nil, opts)
		nr, ng, nb, recoloured = Drawn(r, g, b)
		if history then
			history.Record(frame, out, nr, ng, nb)
		end
	end
	out = Format.NudgeCoins(out, -(Safe.Side(frame).chatCoins or 0))
	if out == message and not recoloured then
		return
	end
	state.colour = recoloured and { nr, ng, nb } or nil
	if type(frame.TransformMessages) ~= "function" then
		LogOnce("transform", "TransformMessages is missing; lines keep the game's own timestamps and channel names")
		return
	end
	state.pending, state.out, state.done = message, out, false
	state.seen, state.slot = 0, NewestSlot(frame)
	frame:TransformMessages(Match, Replace)
	state.pending, state.out, state.slot, state.colour = nil, nil, nil, nil
end

local function HookFrame(frame)
	if hooked[frame] then
		return
	end
	if type(frame.AddMessage) ~= "function" then
		LogOnce("addmessage", "a chat window has no AddMessage; its lines are left alone")
		return
	end
	hooked[frame] = true
	hooksecurefunc(frame, "AddMessage", OnAddMessage)
	if type(frame.SetSpacing) == "function" then
		hooksecurefunc(frame, "SetSpacing", Settle)
	end
	Settle(frame)
end

local function SettleAll()
	for frame in pairs(hooked) do
		Settle(frame)
	end
end

local function URLFilter(_, _, message, ...)
	if not state.active or not state.urls or not IsText(message) then
		return false
	end
	local out = Format.Linkify(message, state.linkR, state.linkG, state.linkB)
	if out == message then
		return false
	end
	return false, out, ...
end

local function NameFilter(_, name, _, _, _, _, _, _, _, _, _, _, _, guid)
	if not state.active or not state.names or not IsText(name) or not IsText(guid) then
		return nil
	end
	if type(GetPlayerInfoByGUID) ~= "function" then
		return nil
	end
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	if not ok or not IsText(class) then
		return nil
	end
	local r, g, b = K.Theme.Brighten(K.Theme.ClassColor(class))
	return Format.ColorName(name, r, g, b)
end

local function Util(add, remove)
	local util = ChatFrameUtil
	if type(util) ~= "table" or type(util[add]) ~= "function" or type(util[remove]) ~= "function" then
		return nil
	end
	return util
end

local function SetURLs(on)
	if on == state.urlsRegistered then
		return
	end
	local util = Util("AddMessageEventFilter", "RemoveMessageEventFilter")
	if not util then
		return
	end
	state.urlsRegistered = on
	for _, event in ipairs(URL_EVENTS) do
		if on then
			util.AddMessageEventFilter(event, URLFilter)
		else
			util.RemoveMessageEventFilter(event, URLFilter)
		end
	end
	LogOnce("urls", "links: Blizzard's message event filters")
end

local function SetNames(on)
	if on == state.namesRegistered then
		return
	end
	local util = Util("AddSenderNameFilter", "RemoveSenderNameFilter")
	if not util then
		return
	end
	state.namesRegistered = on
	if on then
		util.AddSenderNameFilter(NameFilter)
	else
		util.RemoveSenderNameFilter(NameFilter)
	end
end

local function AddMember(unit)
	local name = UnitName(unit)
	local _, class = UnitClass(unit)
	if IsText(name) and name ~= "" and IsText(class) then
		roster[name:lower()] = Format.Hex(K.Theme.Brighten(K.Theme.ClassColor(class)))
	end
end

local function Roster(event, unit)
	if event == "UNIT_NAME_UPDATE" and not (IsText(unit) and (unit == "player" or unit:find("^party") or unit:find("^raid"))) then
		return
	end
	for name in pairs(roster) do
		roster[name] = nil
	end
	if not state.mentionsRegistered or type(UnitName) ~= "function" or type(UnitClass) ~= "function" then
		return
	end
	AddMember("player")
	local count = type(GetNumGroupMembers) == "function" and GetNumGroupMembers() or 0
	if IsSecret(count) or type(count) ~= "number" then
		return
	end
	local raid = type(IsInRaid) == "function" and IsInRaid()
	local prefix, last = "party", count - 1
	if not IsSecret(raid) and raid == true then
		prefix, last = "raid", count
	end
	for i = 1, last do
		AddMember(prefix .. i)
	end
end

local function MentionFilter(_, _, message, ...)
	if not state.active or not state.mentions or not IsText(message) then
		return false
	end
	local out = Format.Mentions(message, roster)
	if out == message then
		return false
	end
	return false, out, ...
end

local function SetMentions(on)
	if on == (state.mentionsRegistered == true) then
		return
	end
	local util = Util("AddMessageEventFilter", "RemoveMessageEventFilter")
	if not util then
		return
	end
	state.mentionsRegistered = on
	for _, event in ipairs(MENTION_EVENTS) do
		if on then util.AddMessageEventFilter(event, MentionFilter) else util.RemoveMessageEventFilter(event, MentionFilter) end
	end
	for _, event in ipairs(ROSTER_EVENTS) do
		if on then K.Events.Register(ROSTER_OWNER, event, Roster) else K.Events.Unregister(ROSTER_OWNER, event) end
	end
	Roster()
end

local function OnLinkEnter(_, frame, link)
	local tip = GameTooltip
	if not state.active or not state.tips or not IsText(link) or type(tip) ~= "table" or type(tip.SetOwner) ~= "function" or type(tip.SetHyperlink) ~= "function" then
		return
	end
	if TIP_TYPES[link:match("^([^:]+)")] then
		tip:SetOwner(frame, "ANCHOR_CURSOR")
		tip:SetHyperlink(link)
		tip:Show()
		state.tipOwner = frame
	end
end

local function OnLinkLeave()
	local owner = state.tipOwner
	state.tipOwner = nil
	local owned = owner and type(GameTooltip.IsOwned) == "function" and GameTooltip:IsOwned(owner)
	if not IsSecret(owned) and owned == true then
		GameTooltip:Hide()
	end
end

local function SetTips(on)
	local registry = EventRegistry
	if on == (state.tipsRegistered == true) or type(registry) ~= "table" or type(registry.RegisterCallback) ~= "function" or type(registry.UnregisterCallback) ~= "function" then
		return
	end
	state.tipsRegistered = on
	if on then
		registry:RegisterCallback(TIP_ENTER, OnLinkEnter, Messages)
		registry:RegisterCallback(TIP_LEAVE, OnLinkLeave, Messages)
	else
		OnLinkLeave()
		registry:UnregisterCallback(TIP_ENTER, Messages)
		registry:UnregisterCallback(TIP_LEAVE, Messages)
	end
end

local function OnLink(_, link)
	local url = state.active and Format.URL(link)
	if url then
		Messages.ShowURL(url)
	end
end

local function Select(box)
	local popup = state.popup
	if popup and popup:IsShown() and popup.editBox == box then
		box:HighlightText()
	end
end

function Messages.ShowURL(url)
	if state.popup then
		state.popup:Close()
	end
	local popup = K.Widgets.Popup({
		title = L["Copy link"],
		text = L["Press Ctrl+C to copy the link."],
		editBox = { text = url },
		buttons = { { label = L["Close"], primary = true } },
	})
	state.popup = popup
	local host = K.Widgets.DialogHost()
	if not state.selecting and host.editBox then
		state.selecting = true
		host.editBox:HookScript("OnEditFocusGained", Select)
	end
	C_Timer.After(0, function()
		local box = popup.editBox
		if box and popup:IsShown() then
			box:SetFocus()
			Select(box)
		end
	end)
	return popup
end

function Messages.Refresh(settings)
	state.settings = settings
	local opts = state.opts
	opts.channels, opts.numbers, opts.abbr = settings.channels, settings.numbers, settings.abbr
	opts.stamp, opts.timestampColor = settings.timestamp, settings.timestampColor
	state.linkR, state.linkG, state.linkB = ns.Accent(settings)
	state.urls = settings.urls == true and state.linkable
	state.names = settings.classNames == true
	state.mentions = settings.classMentions == true
	state.tips = settings.linkTooltips == true
	if state.active then
		SetURLs(state.urls)
		SetNames(state.names)
		SetMentions(state.mentions)
		SetTips(state.tips)
	end
end

local function Probe()
	if not Util("AddMessageEventFilter", "RemoveMessageEventFilter") then
		LogOnce("filters", "ChatFrameUtil.AddMessageEventFilter is missing; web addresses stay plain text")
	end
	if not Util("AddSenderNameFilter", "RemoveSenderNameFilter") then
		LogOnce("names", "ChatFrameUtil.AddSenderNameFilter is missing; names keep the game's colours")
	end
end

function Messages.Start(settings)
	state.active = true
	Probe()
	local registry = EventRegistry
	if type(registry) == "table" and type(registry.RegisterCallback) == "function" then
		state.linkable = true
		registry:RegisterCallback(LINK_EVENT, OnLink, Messages)
	else
		state.linkable = false
		LogOnce("registry", "EventRegistry is missing; links cannot be clicked, so web addresses stay plain text")
	end
	Messages.Refresh(settings)
	if not state.watching then
		state.watching = true
		Windows.Watch(HookFrame)
	end
	SettleAll()
end

local function ReleaseLinks()
	local registry = EventRegistry
	if state.linkable and type(registry) == "table" and type(registry.UnregisterCallback) == "function" then
		registry:UnregisterCallback(LINK_EVENT, Messages)
	end
end

local function ClosePopup()
	local popup = state.popup
	state.popup = nil
	if popup then
		popup:Close()
	end
end

function Messages.Stop()
	state.active = false
	K.Call(SetURLs, false)
	K.Call(SetNames, false)
	K.Call(SetMentions, false)
	K.Call(SetTips, false)
	K.Call(ReleaseLinks)
	K.Call(ClosePopup)
	SettleAll()
end
