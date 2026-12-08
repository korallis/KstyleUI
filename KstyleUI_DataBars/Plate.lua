-- Plate.lua: the forged plate under a bare dock's centre readouts while the Medallions cooldown tray stands, in place of their black scrims, so the clock under the tray reads as part of it: the tray's plate art in three pieces, from the first centre readout to the last, filling the band the dock gives its readouts under the experience line, its pointed ends half its height wide; built the first time it shows, hidden once when it goes, laid only when its run, band or snapped sizes change, and any anchor a piece took while hidden replayed once it shows, so it draws whatever the order it was shown and laid in.
local _, ns = ...

local K = ns.K
local Widgets, Tokens = K.Widgets, K.Tokens

local Plate = {}
ns.Plate = Plate

local PAD_X, MIDDLE_SHARE = 3, 0.75
local worn = setmetatable({}, { __mode = "k" })

local function Tip(owner, height)
	return Widgets.Snap(owner, height / 2)
end

function Plate.Reach(owner, height)
	return Widgets.Snap(owner, PAD_X) + Tip(owner, height)
end

local function Build(owner)
	local pieces = {}
	for i = 1, 3 do
		local piece = owner:CreateTexture(nil, "BACKGROUND")
		piece:SetTexture((Tokens.Texture("trayPlate")))
		pieces[i] = piece
	end
	pieces[1]:SetTexCoord(0, 0.5, 0, 1)
	pieces[2]:SetTexCoord(MIDDLE_SHARE, 1, 0, 1)
	pieces[3]:SetTexCoord(0.5, 0, 0, 1)
	return pieces
end

local function Lay(pieces, first, last, top, bottom, pad, tip)
	local left, middle, right = unpack(pieces)
	left:ClearAllPoints()
	left:SetPoint("TOPRIGHT", first, "TOPLEFT", -pad, top)
	left:SetPoint("BOTTOMRIGHT", first, "TOPLEFT", -pad, bottom)
	left:SetWidth(tip)
	right:ClearAllPoints()
	right:SetPoint("TOPLEFT", last, "TOPRIGHT", pad, top)
	right:SetPoint("BOTTOMLEFT", last, "TOPRIGHT", pad, bottom)
	right:SetWidth(tip)
	middle:ClearAllPoints()
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
end

local function ShowPlate(plate, shown)
	if plate.shown == shown then return end
	plate.shown = shown
	for _, piece in ipairs(plate) do piece:SetShown(shown) end
end

function Plate.Shown(owner)
	local plate = worn[owner]
	return plate ~= nil and plate.shown == true
end

function Plate.Wear(owner, first, last, top, bottom)
	local plate = worn[owner]
	if not first then
		if plate then ShowPlate(plate, false) end
		return
	end
	if not plate then
		plate = Build(owner)
		worn[owner] = plate
	end
	local pad, tip = Widgets.Snap(owner, PAD_X), Tip(owner, top - bottom)
	local at = plate.at
	if not (at and at[1] == first and at[2] == last and at[3] == top and at[4] == bottom and at[5] == pad and at[6] == tip) then
		plate.at = { first, last, top, bottom, pad, tip }
		Lay(plate, first, last, top, bottom, pad, tip)
	end
	ShowPlate(plate, true)
	Widgets.ReanchorSlice(plate)
end
