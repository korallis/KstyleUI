-- Tray.lua: the Frames tray, one quest card behind bar 1 and bar 2 while they stand stacked, bar 2 straight above bar 1, both shown and steady.
local _, ns = ...

local K = KstyleUI
local Widgets = K.Widgets

local Tray = {}
ns.Tray = Tray

local function Layouts()
	return K.Setup and K.Setup.Layouts or {}
end

local function Plain(v)
	return type(v) == "number" and not ns.IsSecret(v)
end

local COLUMN = { size = 37.6, spacing = 3.6 }

function Tray.Column(def)
	return K.HudStyle.Current() == "frames" and (def.key == "bar1" or def.key == "bar2") and ns.Config("useTray") ~= false and ns.Config("trayColumn") ~= false
end

function Tray.Grid(def, size, spacing)
	local grid = Tray.Column(def) and Layouts().Grid(def.element)
	if not grid then
		return size, spacing
	end
	return size * COLUMN.size / grid.size, spacing * COLUMN.spacing / grid.spacing
end

local function Edges(frame)
	local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
	if not (Plain(left) and Plain(right) and Plain(top) and Plain(bottom)) then
		return nil
	end
	return left, right, top, bottom
end

local function Stacked(lower, upper, gap)
	local l1, r1, t1, b1 = Edges(lower.holder)
	local l2, r2, _, b2 = Edges(upper.holder)
	if not (l1 and l2) then
		return false
	end
	local slack = K.Scale.Pixel(1)
	local rise = b2 - t1
	return math.abs(l1 - l2) <= slack and math.abs(r1 - r2) <= slack and rise >= -slack and rise <= 2 * gap + slack and b1 < b2
end

local function Card(main)
	local card = Tray.card
	if card then
		return card
	end
	card = CreateFrame("Frame", nil, main.holder)
	card:SetFrameLevel(main.holder:GetFrameLevel())
	card.chrome = Widgets.Chrome(card, { shape = "card" })
	card:Hide()
	Tray.card = card
	return card
end

function Tray.Wanted(main, second, steady)
	if K.HudStyle.Current() ~= "frames" or ns.Config("useTray") == false or ns.Config("tray") ~= true or not (main and second) or not steady then
		return false
	end
	if not (main:Shown() and second:Shown()) or main.holderHidden or second.holderHidden or main.gateHidden or second.gateHidden then
		return false
	end
	if main:Config().fade == true or second:Config().fade == true then
		return false
	end
	return Stacked(main, second, Layouts().TRAY_GAP or 0)
end

function Tray.Refresh(main, second, steady, force)
	local wanted = Tray.Wanted(main, second, steady)
	if not wanted then
		if Tray.card then
			Tray.card:Hide()
		end
		return false
	end
	local card = Card(main)
	if (force or card.pair ~= second) and Widgets.MayMove(card) then
		card.pair = second
		local pad = Widgets.Snap(card, Layouts().TRAY_PAD or 0)
		card:ClearAllPoints()
		local column = Tray.Column(main.def)
		card:SetPoint("TOPLEFT", column and second.buttons[1] or second.holder, "TOPLEFT", -pad, pad)
		card:SetPoint("BOTTOMRIGHT", column and main.buttons[main.count] or main.holder, "BOTTOMRIGHT", pad, -pad)
		card.chrome:Restyle()
	end
	card:SetAlpha(ns.BackdropAlpha())
	card:Show()
	return true
end
