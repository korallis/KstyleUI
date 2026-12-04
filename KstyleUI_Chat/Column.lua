-- Column.lua: the game's chat button column beside the panel: it keeps each button's anchors, scale and alpha before its first change, sizes and stacks the buttons, follows the game's re-anchoring and fades, takes Shift-drags and gives every button back.
local _, ns = ...

local K = KstyleUI
local Windows = ns.Windows
local IsSecret, Number, Ratio = ns.IsSecret, ns.Number, ns.Ratio
local max, min, floor = math.max, math.min, math.floor

local Column = {}
ns.Column = Column

local ICONS = { channels = { "ChatFrameChannelButton" }, voice = { "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton" }, menu = { "ChatFrameMenuButton" } }
local MOVABLE = { "QuickJoinToastButton", "ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton", "ChatFrameMenuButton" }

local panel
local moving
local kept, dragged, held = {}, {}, {}
local sideBase, sideSet = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

local function IsText(v)
	return not IsSecret(v) and type(v) == "string"
end

local function Free(s, name)
	local spot = s.sideFree == true and type(s.sidePositions) == "table" and s.sidePositions[name]
	return type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number" and spot or nil
end

local function Picks(s)
	local icons, ids, top, bottom, free = type(s.sideIcons) == "table" and s.sideIcons or {}, {}, {}, {}, {}
	for id in tostring(s.sideOrder):gmatch("%a+") do
		if ICONS[id] then ids[#ids + 1] = id end
	end
	for i, id in ipairs(ids) do
		for _, name in ipairs(icons[id] ~= false and ICONS[id] or {}) do
			local icon = _G[name]
			if type(icon) == "table" and type(icon.SetScale) == "function" and icon:IsShown() then
				local list = Free(s, name) and free or i == #ids and bottom or top
				list[#list + 1] = icon
			end
		end
	end
	return top, bottom, free
end

local function Tall(frame, holder)
	local saved = kept[frame]
	return Number(frame:GetHeight(), 0) * Ratio(frame, holder) * (saved and saved.scale / saved.set or 1)
end

function Column.Fit(s, chat, holder, k, room, top, cap)
	local want = Number(s.sideScale, 1)
	if want <= 1 then
		return want
	end
	local above, below = Picks(s)
	local tall, n, friends = 0, #above + #below, QuickJoinToastButton
	for _, list in ipairs({ above, below }) do
		for _, icon in ipairs(list) do tall = tall + Tall(icon, holder) end
	end
	if s.sideScroll == true and type(chat.ScrollToBottomButton) == "table" then
		tall, n = tall + Tall(chat.ScrollToBottomButton, holder), n + 1
	end
	local lead = type(friends) == "table" and not (type(s.sideIcons) == "table" and s.sideIcons.friends == false) and Tall(friends, holder) or 0
	room = room - n * max(0, tonumber(s.sideSpacing) or 2) * k
	return tall > 0 and max(1, min(want, (room - top) / tall, (room - cap) / (tall + lead))) or want
end

function Column.Frames(chat, strip)
	local list = {}
	for _, frame in pairs({ chat and chat.buttonFrame, ChatFrameMenuButton, ChatFrameChannelButton, ChatFrameToggleVoiceDeafenButton, ChatFrameToggleVoiceMuteButton, QuickJoinToastButton, ChatAlertFrame, strip }) do
		if type(frame) == "table" and type(frame.SetAlpha) == "function" then
			list[#list + 1] = frame
		end
	end
	for _, window in ipairs(Windows.List()) do
		if kept[window.ScrollToBottomButton] then list[#list + 1] = window.ScrollToBottomButton end
	end
	return list
end

local function SideSet(frame, hide, factor, column)
	local alpha = frame:GetAlpha()
	if not IsSecret(alpha) and alpha ~= sideSet[frame] then
		sideBase[frame] = alpha
	end
	local scale = hide and 0 or (frame == column or frame:GetParent() == column) and 1 or factor
	if scale ~= 1 then
		sideSet[frame] = (sideBase[frame] or 1) * scale
		ns.WriteAlpha(frame, sideSet[frame])
	elseif sideSet[frame] ~= nil then
		ns.WriteAlpha(frame, sideBase[frame] or 1)
		sideSet[frame] = nil
	end
end

function Column.Fade(chat, strip, hide, factor)
	if not hide and factor == 1 and next(sideSet) == nil then
		return
	end
	local column = chat and chat.buttonFrame
	for _, frame in ipairs(Column.Frames(chat, strip)) do
		SideSet(frame, hide, factor, column)
	end
end

local function Hold(button)
	if not ns.WritingAlpha() and kept[button] and sideSet[button] ~= nil then
		SideSet(button, panel.Rule())
	end
end

local function Keep(frame, width)
	if not kept[frame] then
		local saved = { scale = frame:GetScale(), width = width and frame:GetWidth() }
		local secret = IsSecret(saved.scale) or IsSecret(saved.width)
		for i = 1, frame:GetNumPoints() do
			saved[i] = { frame:GetPoint(i) }
			for j = 1, 5 do secret = secret or IsSecret(saved[i][j]) end
		end
		if secret then
			return nil
		end
		saved.set = saved.scale
		kept[frame] = saved
	end
	return kept[frame]
end

local function Resize(frame, scale)
	local saved = Keep(frame)
	if saved and saved.set ~= saved.scale * scale then
		saved.set = saved.scale * scale
		frame:SetScale(saved.set)
	end
	return saved
end

local function Return(frame)
	local saved = kept[frame]
	kept[frame] = nil
	frame:ClearAllPoints()
	for _, point in ipairs(saved) do frame:SetPoint(unpack(point)) end
	frame:SetScale(saved.scale)
	if saved.width then frame:SetWidth(saved.width) end
	if saved.bar then saved.bar[1]:SetPoint(unpack(saved.bar, 2)) end
	if sideSet[frame] ~= nil then
		frame:SetAlpha(sideBase[frame] or 1)
		sideSet[frame] = nil
	end
end

local function Spot(icon, column, spot)
	local f = Number(column:GetEffectiveScale(), 1) / Number(icon:GetEffectiveScale(), 1)
	icon:ClearAllPoints()
	icon:SetPoint("CENTER", column, "TOPLEFT", spot.x * f, spot.y * f)
end

local function Unpin(frame)
	local bar, button = frame.ScrollBar, frame.ScrollToBottomButton
	for i = 1, type(bar) == "table" and bar:GetNumPoints() or 0 do
		local p, rel, relp, x, y = bar:GetPoint(i)
		if not IsSecret(rel) and rel == button then
			kept[button].bar = { bar, p, rel, relp, x, y }
			bar:SetPoint(p, frame, "BOTTOMRIGHT", 0, 0)
		end
	end
end

local function Scrolls(chat, on, scale)
	local column = chat.buttonFrame
	for _, frame in ipairs(Windows.List()) do
		local button = frame.ScrollToBottomButton
		if type(button) == "table" and on and frame.isDocked and Resize(button, scale) then
			button:ClearAllPoints()
			button:SetPoint("BOTTOM", column, "BOTTOM", 0, 0)
			Unpin(frame)
			if not held[button] then
				held[button] = true
				hooksecurefunc(button, "SetAlpha", Hold)
			end
		elseif kept[button] then
			Return(button)
		end
	end
	return on and kept[chat.ScrollToBottomButton] and chat.ScrollToBottomButton or nil
end

local function Stack(chat, s, scale)
	local column = chat.buttonFrame
	local gap = max(0, tonumber(s.sideSpacing) or 2) / scale
	local top, bottom, free = Picks(s)
	for _, icon in ipairs(free) do
		if Resize(icon, scale) then Spot(icon, column, Free(s, icon:GetName())) end
	end
	local above = column
	for _, icon in ipairs(top) do
		if Resize(icon, scale) then
			icon:ClearAllPoints()
			icon:SetPoint("TOP", above, above == column and "TOP" or "BOTTOM", 0, above == column and 0 or -gap)
			above = icon
		end
	end
	local below = Scrolls(chat, s.sideScroll == true, scale) or column
	for i = #bottom, 1, -1 do
		local icon = bottom[i]
		if Resize(icon, scale) then
			icon:ClearAllPoints()
			icon:SetPoint("BOTTOM", below, below == column and "BOTTOM" or "TOP", 0, below == column and 0 or gap)
			below = icon
		end
	end
end

local function DragStart(icon)
	local s = panel.Settings()
	if not panel.Active() or not s or s.sideFree ~= true or type(InCombatLockdown) ~= "function" or InCombatLockdown() or type(IsShiftKeyDown) ~= "function" or not IsShiftKeyDown() then
		return
	end
	moving = icon
	icon:SetMovable(true)
	icon:StartMoving()
end

local function DragStop(icon)
	if moving ~= icon then
		return
	end
	moving = nil
	icon:StopMovingOrSizing()
	icon:SetUserPlaced(false)
	icon:SetMovable(false)
	local column, name = panel.Chat().buttonFrame, icon:GetName()
	local x, y = icon:GetCenter()
	local values = { x, y, column:GetLeft(), column:GetTop(), icon:GetEffectiveScale(), column:GetEffectiveScale() }
	for i = 1, 6 do
		if IsSecret(values[i]) or type(values[i]) ~= "number" or not IsText(name) then
			return panel.Schedule()
		end
	end
	local own, scale = values[5], values[6]
	local spots = {}
	for key, spot in pairs(panel.Settings().sidePositions) do spots[key] = spot end
	spots[name] = { x = floor((x * own - values[3] * scale) / scale + 0.5), y = floor((y * own - values[4] * scale) / scale + 0.5) }
	K.Options.Write(ns.NAME, "sidePositions", spots)
end

local function Draggable(on)
	for _, name in ipairs(MOVABLE) do
		local icon = _G[name]
		if type(icon) == "table" and type(icon.RegisterForDrag) == "function" and (dragged[icon] or false) ~= on then
			if dragged[icon] == nil then
				icon:HookScript("OnDragStart", DragStart)
				icon:HookScript("OnDragStop", DragStop)
			end
			dragged[icon] = on
			if on then icon:RegisterForDrag("LeftButton") else icon:RegisterForDrag() end
		end
	end
end

function Column.Release()
	for frame in pairs(kept) do Return(frame) end
	Draggable(false)
end

function Column.Place(holder, chat, s, g, inset)
	if not (s.buttons and type(chat.buttonFrame) == "table" and Keep(chat.buttonFrame, true)) then
		Column.Release()
		return false
	end
	local column, friends, icons = chat.buttonFrame, QuickJoinToastButton, s.sideIcons
	local side, x = s.sideRight and "RIGHT" or "LEFT", inset / g.k
	local shown = type(friends) == "table" and not (type(icons) == "table" and icons.friends == false)
	if type(friends) == "table" then Resize(friends, g.scale) end
	local top = max(g.top / g.k, (s.tabsAbove and g.divider / g.k or 0) + x + (shown and Number(friends:GetHeight(), 0) * Ratio(friends, holder) / g.k or 0))
	x = side == "RIGHT" and -x or x
	column:ClearAllPoints()
	column:SetWidth(g.columnWidth)
	column:SetPoint("TOP" .. side, holder, "TOP" .. side, x, -top)
	column:SetPoint("BOTTOM" .. side, holder, "BOTTOM" .. side, x, g.bottom / g.k)
	for _, frame in ipairs({ ChatAlertFrame, friends }) do
		if type(frame) == "table" and Keep(frame) then
			frame:ClearAllPoints()
			frame:SetPoint("BOTTOM", column, "TOP", 0, 0)
		end
	end
	local spot = kept[friends] and Free(s, "QuickJoinToastButton")
	if spot then Spot(friends, column, spot) end
	Stack(chat, s, g.scale)
	Draggable(s.sideFree == true)
	return true
end

local function Reflow()
	local s = panel.Settings()
	if s and s.buttons then
		panel.Schedule()
	end
end

function Column.Bind(view)
	panel = view
end

function Column.Watch()
	if type(FCF_UpdateScrollbarAnchors) == "function" then
		hooksecurefunc("FCF_UpdateScrollbarAnchors", function(frame)
			local saved = type(frame) == "table" and kept[frame.ScrollToBottomButton]
			if saved then
				saved.bar = nil
				Unpin(frame)
			end
		end)
	end
	if type(ChatAlertFrame) == "table" and type(ChatAlertFrame.UpdateAnchors) == "function" then
		hooksecurefunc(ChatAlertFrame, "UpdateAnchors", function()
			local spot = kept[QuickJoinToastButton] and Free(panel.Settings(), "QuickJoinToastButton")
			if spot then Spot(QuickJoinToastButton, panel.Chat().buttonFrame, spot) end
		end)
	end
	for _, names in pairs(ICONS) do
		for _, name in ipairs(names) do
			local icon = _G[name]
			if type(icon) == "table" and type(icon.HookScript) == "function" then
				icon:HookScript("OnShow", Reflow)
				icon:HookScript("OnHide", Reflow)
			end
		end
	end
end
