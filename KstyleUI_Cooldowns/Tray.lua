-- Tray.lua: the utility row's optional frame, a dark body with a mirrored forged cap at each end, built on first use, drawn only while the row mirrors under Medallions, and anchored with plain points so it does no work while hidden.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Layouts = K.Widgets, K.Tokens, K.Setup.Layouts

local Tray = {}
ns.Tray = Tray

local BODY_ALPHA, EDGE_ALPHA = 0.5, 0.7

local function Lay(row)
	local frame, tray = row.tray, Layouts.COOLDOWN_TRAY
	local line, cap = Widgets.Border(frame), Widgets.Snap(frame, tray.cap)
	local overlap, drop = Widgets.Snap(frame, tray.overlap), Widgets.Snap(frame, tray.drop)
	local padX, padY = Widgets.Snap(frame, tray.padX), Widgets.Snap(frame, tray.padY)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", row.holder, "TOPLEFT", -padX, padY)
	frame:SetPoint("BOTTOMRIGHT", row.holder, "BOTTOMRIGHT", padX, -padY)
	for i, edge in ipairs(frame.edges) do
		local side = i == 1 and "TOP" or "BOTTOM"
		edge:ClearAllPoints()
		edge:SetPoint(side .. "LEFT", frame, side .. "LEFT")
		edge:SetPoint(side .. "RIGHT", frame, side .. "RIGHT")
		edge:SetHeight(line)
	end
	local left, right = frame.caps[1], frame.caps[2]
	left:SetSize(cap, cap)
	right:SetSize(cap, cap)
	left:ClearAllPoints()
	left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", overlap, -drop)
	right:ClearAllPoints()
	right:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -overlap, -drop)
end

local function Build(row)
	local frame = CreateFrame("Frame", nil, row.holder)
	local body = frame:CreateTexture(nil, "BACKGROUND")
	body:SetTexture((Tokens.Texture("barFlat")))
	body:SetVertexColor(Widgets.Rgba("medSocket", BODY_ALPHA))
	body:SetAllPoints(frame)
	frame.body, frame.edges, frame.caps = body, {}, {}
	for i = 1, 2 do
		local edge = frame:CreateTexture(nil, "BORDER")
		edge:SetColorTexture(Widgets.Rgba("black", EDGE_ALPHA))
		frame.edges[i] = edge
		local cap = frame:CreateTexture(nil, "ARTWORK")
		cap:SetTexture((Tokens.Texture("trayCap")))
		if i == 2 then cap:SetTexCoord(1, 0, 0, 1) end
		frame.caps[i] = cap
	end
	row.tray = frame
	frame:SetScript("OnShow", function() Lay(row) end)
	return frame
end

function Tray.Sync(row, live, cfg)
	if not row then return end
	cfg = cfg or row.cfg
	local on = live == true and cfg.frame == true
	row.framed = on or nil
	local frame = row.tray
	if not on then
		if frame then frame:Hide() end
		return
	end
	frame = frame or Build(row)
	frame:SetFrameLevel(row.holder:GetFrameLevel())
	Lay(row)
	frame:Show()
end

function Tray.Reach(cfg)
	if not (cfg and cfg.frame == true) then return 0, 0, 0 end
	local tray = Layouts.COOLDOWN_TRAY
	local _, height = ns.Grid.Size(cfg)
	return tray.padX + tray.cap - tray.overlap, math.max(tray.padY, tray.cap - tray.drop - tray.padY - height), tray.padY + tray.drop
end
