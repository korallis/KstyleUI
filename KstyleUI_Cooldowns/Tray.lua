-- Tray.lua: the utility row's optional frame, a forged steel channel with finished ends and a gilt inlay at its centre and, unless Tray statues is off, a winged statue on its plinth at each end (the right one mirrored); built on first use, the statues only once they are on, drawn only while the row mirrors under Medallions, published to Layouts while the live row's tray is switched on (whatever its Shown rule), laid out again on each show from the settings it was last synced with (Tray statues lays only the statues, then replays any anchor a statue took while hidden, so they draw whatever the order they were shown and anchored in), and, while switched off, hidden and let go of the row, so nothing the row does reaches it.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Layouts = K.Widgets, K.Tokens, K.Setup.Layouts

local Tray = {}
ns.Tray = Tray

local FINISH, FINISH_SHARE, MIDDLE_SHARE = 12, 0.3, 0.75
local INLAY_WIDTH, INLAY_HEIGHT = 40, 10

local function Piece(frame, layer, texture)
	local piece = frame:CreateTexture(nil, layer)
	piece:SetTexture((Tokens.Texture(texture)))
	return piece
end

local function Statues(frame)
	if frame.caps then return frame.caps end
	frame.caps = { Piece(frame, "ARTWORK", "trayCap"), Piece(frame, "ARTWORK", "trayCap") }
	frame.caps[2]:SetTexCoord(1, 0, 0, 1)
	return frame.caps
end

local function LayStatues(frame, shown)
	if not shown then
		for _, cap in ipairs(frame.caps or {}) do cap:Hide() end
		return
	end
	local tray = Layouts.COOLDOWN_TRAY
	local size, overlap, drop = Widgets.Snap(frame, tray.cap), Widgets.Snap(frame, tray.overlap), Widgets.Snap(frame, tray.drop)
	local left, right = unpack(Statues(frame))
	left:SetSize(size, size)
	right:SetSize(size, size)
	left:ClearAllPoints()
	left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", overlap, -drop)
	right:ClearAllPoints()
	right:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -overlap, -drop)
	left:Show()
	right:Show()
	Widgets.ReanchorSlice(frame.caps)
end

local function LayBody(frame, width)
	local finish = Widgets.Snap(frame, math.min(FINISH, width / 2))
	local left, middle, right = unpack(frame.body)
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", frame, "TOPLEFT")
	left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
	left:SetWidth(finish)
	right:ClearAllPoints()
	right:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
	right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
	right:SetWidth(finish)
	middle:ClearAllPoints()
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
	local inlay = frame.inlay
	inlay:ClearAllPoints()
	inlay:SetSize(Widgets.Snap(frame, INLAY_WIDTH), Widgets.Snap(frame, INLAY_HEIGHT))
	Widgets.Point(inlay, "CENTER", frame, "CENTER")
	inlay:SetShown(width >= INLAY_WIDTH + 2 * FINISH)
end

local function Lay(row)
	local frame, tray = row.tray, Layouts.COOLDOWN_TRAY
	local cfg = frame.cfg
	local padX, padY = Widgets.Snap(frame, tray.padX), Widgets.Snap(frame, tray.padY)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", row.holder, "TOPLEFT", -padX, padY)
	frame:SetPoint("BOTTOMRIGHT", row.holder, "BOTTOMRIGHT", padX, -padY)
	LayBody(frame, ns.Grid.Size(cfg) + 2 * tray.padX)
	LayStatues(frame, frame.statues)
end

local function Build(row)
	local frame = CreateFrame("Frame", nil, row.holder)
	frame.body = { Piece(frame, "BACKGROUND", "trayBody"), Piece(frame, "BACKGROUND", "trayBody"), Piece(frame, "BACKGROUND", "trayBody") }
	frame.body[1]:SetTexCoord(0, FINISH_SHARE, 0, 1)
	frame.body[2]:SetTexCoord(MIDDLE_SHARE, 1, 0, 1)
	frame.body[3]:SetTexCoord(FINISH_SHARE, 0, 0, 1)
	frame.inlay = Piece(frame, "BORDER", "trayInlay")
	row.tray = frame
	frame:SetScript("OnShow", function() Lay(row) end)
	return frame
end

function Tray.Sync(row, live, cfg)
	if not row then return end
	cfg = cfg or row.cfg
	local on = live == true and cfg.frame == true
	local frame = row.tray
	if not on then
		if row.framed then
			frame:Hide()
			frame:ClearAllPoints()
		end
		row.framed = nil
		return
	end
	row.framed = true
	frame = frame or Build(row)
	frame.cfg, frame.statues = cfg, cfg.statues ~= false
	frame:SetFrameLevel(row.holder:GetFrameLevel())
	Lay(row)
	frame:Show()
end

function Tray.Statues(row, shown)
	local frame = row and row.framed and row.tray
	if not frame then return end
	frame.statues = shown
	LayStatues(frame, shown)
end

function Tray.SyncLive(row, live)
	Tray.Sync(row, live)
	Layouts.SetTrayFramed(row ~= nil and row.framed == true)
end

function Tray.Reach(cfg)
	if not (cfg and cfg.frame == true) then return 0, 0, 0 end
	local tray = Layouts.COOLDOWN_TRAY
	local _, height = ns.Grid.Size(cfg)
	return tray.padX + tray.cap - tray.overlap, math.max(tray.padY, tray.cap - tray.drop - tray.padY - height), tray.padY + tray.drop
end
