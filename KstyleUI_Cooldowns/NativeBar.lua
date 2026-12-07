-- NativeBar.lua: Blizzard's restyled tracked bar items as KstyleUI changes them and gives them back: each item's own height, bar height and icon size kept on its first restyle and set back on release, and under Thin-line bars (Birg's) the fill drawn as a 2-unit line along the slot's top with the name and time under it, only when the text Blizzard's bar draws fits under the line; Blizzard's anchors are kept aside on the first move, any later Blizzard anchoring of a held region is folded into them, and they are given back when the line goes or the restyle stops.
local _, ns = ...

local K = KstyleUI
local Widgets = K.Widgets
local Settings = ns.Settings

local NativeBar = {}
ns.NativeBar = NativeBar

local LINE_ICON_GAP = 5
local LINE_TEXT_GAP = 10
local LINE_OUTLINE_PIXELS = 2

local nativeBars = setmetatable({}, { __mode = "k" })

local function ReadPoints(region)
	local count = region:GetNumPoints()
	if ns.IsSecret(count) then return nil end
	local out = {}
	for i = 1, count do
		local anchor = { region:GetPoint(i) }
		for j = 1, 5 do
			if ns.IsSecret(anchor[j]) then return nil end
		end
		out[i] = anchor
	end
	return out
end

local placing = false
local function Place(region, points)
	placing = true
	local ok, err = pcall(function()
		region:ClearAllPoints()
		for _, point in ipairs(points) do
			region:SetPoint(point[1], point[2], point[3], point[4], point[5])
		end
	end)
	placing = false
	if not ok then error(err, 0) end
end

local function Anchored(region, method, point)
	if placing then return end
	local side = K.Safe.Side(region)
	local base = side.lineBase
	if not base then return end
	local now = method ~= "ClearAllPoints" and ReadPoints(region) or nil
	if method == "ClearAllPoints" then
		side.lineBase = {}
	elseif method == "SetAllPoints" then
		side.lineBase = now or {}
	elseif now and type(point) == "string" then
		local found
		for _, anchor in ipairs(now) do
			if anchor[1] == point then found = anchor end
		end
		if found then
			local kept = false
			for i, anchor in ipairs(base) do
				if anchor[1] == point then base[i], kept = found, true end
			end
			if not kept then base[#base + 1] = found end
		end
	end
	if side.linePoints and Widgets.MayMove(side.lineItem or region) then Place(region, side.linePoints) end
end

local function Hold(region, item, points)
	if type(region) ~= "table" or type(region.GetPoint) ~= "function" or not Widgets.MayMove(item) then return false end
	local side = K.Safe.Side(region)
	local base = side.lineBase
	if not points then
		if not base then return false end
		side.linePoints, side.lineItem = nil, nil
		Place(region, base)
		side.lineBase = nil
		return true
	end
	if not base then
		base = ReadPoints(region)
		if not base then return false end
		side.lineBase = base
		if not side.lineHooked then
			side.lineHooked = true
			for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints" }) do
				if type(region[method]) == "function" then
					hooksecurefunc(region, method, function(self, point) Anchored(self, method, point) end)
				end
			end
		end
	end
	side.linePoints, side.lineItem = points, item
	Place(region, points)
	return true
end

local function LineThickness(bar, unit)
	return math.max(Widgets.Border(bar), Widgets.Snap(bar, Widgets.LINE_BAR / unit))
end

local function TextGap(item, unit)
	return Widgets.Snap(item, Settings.LINE_TEXT_GAP / unit)
end

local function DrawnText(bar)
	local tallest = 0
	for _, text in ipairs({ bar.Name, bar.Duration }) do
		local shown = type(text) == "table" and type(text.IsShown) == "function" and text:IsShown()
		if (ns.IsSecret(shown) or shown) and not K.Safe.Side(text).faded then
			local _, size = text:GetFont()
			if ns.IsSecret(size) or type(size) ~= "number" then return math.huge end
			tallest = math.max(tallest, size)
		end
	end
	return tallest
end

function NativeBar.Fits(item, bar, slot)
	local unit = Widgets.ScaleFactor(item)
	local pixel = K.Scale.Pixel(1) / unit
	local room = slot - LineThickness(bar, unit) - TextGap(item, unit)
	return math.floor(room / pixel + 0.5) >= math.floor(DrawnText(bar) / pixel + 0.5) + LINE_OUTLINE_PIXELS
end

local function Hang(text, on)
	if type(text) ~= "table" or type(text.SetJustifyV) ~= "function" then return end
	local side = K.Safe.Side(text)
	if on then
		if side.justifyV == nil then
			local native = text:GetJustifyV()
			if ns.IsSecret(native) then return end
			side.justifyV = native or "MIDDLE"
		end
		text:SetJustifyV("TOP")
	elseif side.justifyV ~= nil then
		text:SetJustifyV(side.justifyV)
		side.justifyV = nil
	end
end

local function SizeLine(bar, item, icon, gap)
	local itemWidth, iconWidth = item:GetWidth(), icon and icon:GetWidth() or 0
	if ns.IsSecret(itemWidth) or ns.IsSecret(iconWidth) or type(itemWidth) ~= "number" or type(iconWidth) ~= "number" then return end
	bar:SetWidth(math.max(1, itemWidth - (icon and iconWidth + gap or 0)))
end

local function IconlessPoints(bar, item)
	local base = K.Safe.Side(bar).lineBase or ReadPoints(bar)
	if not base then return nil end
	local points = {}
	for i, anchor in ipairs(base) do
		points[i] = anchor[1] == "LEFT" and { "LEFT", item.Icon, "LEFT", 0, 0 } or anchor
	end
	return points
end

function NativeBar.Line(item, bar, on, iconOff)
	local edge = Widgets.BarEdge(bar)
	edge.soft:SetShown(not on)
	edge.hard:SetShown(not on)
	if not on then
		Hold(bar, item, iconOff and IconlessPoints(bar, item) or nil)
		for _, text in ipairs({ bar.Name, bar.Duration }) do
			if Hold(text, item) then Hang(text, false) end
		end
		return
	end
	local unit = Widgets.ScaleFactor(item)
	local icon = item.Icon
	local iconShown = not iconOff and type(icon) == "table" and type(icon.IsShown) == "function" and icon:IsShown()
	if ns.IsSecret(iconShown) then iconShown = true end
	local left = iconShown and { "TOPLEFT", icon, "TOPRIGHT", Widgets.Snap(item, LINE_ICON_GAP / unit), 0 } or { "TOPLEFT", item, "TOPLEFT", 0, 0 }
	if not Hold(bar, item, { left, { "TOPRIGHT", item, "TOPRIGHT", 0, 0 } }) then return end
	bar:SetHeight(LineThickness(bar, unit))
	SizeLine(bar, item, iconShown and icon, iconShown and left[4] or 0)
	local gap = TextGap(item, unit)
	if Hold(bar.Duration, item, { { "TOPRIGHT", bar, "BOTTOMRIGHT", 0, -gap }, { "BOTTOMRIGHT", item, "BOTTOMRIGHT", 0, 0 } }) then
		Hang(bar.Duration, true)
	end
	if Hold(bar.Name, item, { { "TOPLEFT", bar, "BOTTOMLEFT", 0, -gap }, { "BOTTOMRIGHT", bar.Duration, "BOTTOMLEFT", -Widgets.Snap(item, LINE_TEXT_GAP / unit), 0 } }) then
		Hang(bar.Name, true)
	end
end

function NativeBar.Keep(item)
	if not nativeBars[item] then
		nativeBars[item] = { item:GetHeight(), item.Bar:GetHeight(), item.Icon:GetWidth(), item.Icon:GetHeight() }
	end
end

function NativeBar.Release()
	for item, native in pairs(nativeBars) do
		NativeBar.Line(item, item.Bar, false)
		item:SetHeight(native[1])
		item.Bar:SetHeight(native[2])
		item.Icon:SetWidth(native[3])
		item.Icon:SetHeight(native[4])
		nativeBars[item] = nil
	end
end
