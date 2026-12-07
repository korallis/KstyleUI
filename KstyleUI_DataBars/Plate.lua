-- Plate.lua: the forged plate a bare dock's value wears while the Medallions cooldown tray stands, in place of the black scrim, so the clock under the tray reads as part of it: the tray's plate art in three pieces round the text, its pointed ends half the plate's height, built the first time a value wears it.
local _, ns = ...

local K = ns.K
local Widgets, Tokens = K.Widgets, K.Tokens

local Plate = {}
ns.Plate = Plate

local PAD_X, PAD_Y, MIDDLE_SHARE = 3, 3, 0.75
local worn = setmetatable({}, { __mode = "k" })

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

local function Lay(text, pieces)
	local owner = text:GetParent()
	local padX, padY = Widgets.Snap(owner, PAD_X), Widgets.Snap(owner, PAD_Y)
	local tip = Widgets.Snap(owner, (Widgets.LineHeight(text) + 2 * PAD_Y) / 2)
	local left, middle, right = unpack(pieces)
	left:ClearAllPoints()
	left:SetPoint("TOPRIGHT", text, "TOPLEFT", -padX, padY)
	left:SetPoint("BOTTOMRIGHT", text, "BOTTOMLEFT", -padX, -padY)
	left:SetWidth(tip)
	right:ClearAllPoints()
	right:SetPoint("TOPLEFT", text, "TOPRIGHT", padX, padY)
	right:SetPoint("BOTTOMLEFT", text, "BOTTOMRIGHT", padX, -padY)
	right:SetWidth(tip)
	middle:ClearAllPoints()
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
end

function Plate.Wear(text, shown)
	local pieces = worn[text]
	if not pieces then
		if not shown then return end
		pieces = Build(text:GetParent())
		worn[text] = pieces
	end
	for _, piece in ipairs(pieces) do piece:SetShown(shown) end
	if shown then Lay(text, pieces) end
end
