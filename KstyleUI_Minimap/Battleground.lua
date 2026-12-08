-- Battleground.lua: in the Birg layout, Blizzard's battleground column (capture bars, flag carriers) left of the map below the durability doll, its carriers, their pets and its capture bars in Birg's faces, bars and backing.
local _, ns = ...

local K = KstyleUI
local Tokens, Widgets, Safe = K.Tokens, K.Widgets, K.Safe

local Battleground = {}
ns.Battleground = Battleground

local PRESET = "Birg"
local MAP = "minimap.main"
local OWNER = ns.Settings.MODULE .. ".Battleground"
local CALLBACKS = { "SettingChanged", "ProfileChanged", "ScaleChanged", "LayoutChanged" }
local DOLL_HEIGHT = 75
local FLAG_REACH = 18
local CARRIERS = 5
local ART = { "Texture", "Background" }
local BARS = { "HealthBar", "ManaBar" }
local CAPTURE_ART = { "BarBackground", "Bar", "LeftLine", "RightLine", "Divider" }
local NAME_SIZE = 10

local running, active, carriersDressed, hooked, queued, painting = false, false, false, false, false, false
local handBack, Settle
local backings, captureBars, dressedBars, staleBars = {}, {}, {}, {}

local function Log(message)
	K.DevTest.Log(ns.Settings.MODULE, "battleground column: " .. message)
end

local function Plain(value)
	return not Widgets.IsSecret(value) and value ~= nil
end

local function Column()
	local column = RightManagedFrameContainer
	if type(column) == "table" and type(column.SetPoint) == "function" and type(column.GetPoint) == "function"
		and type(column.GetNumPoints) == "function" then
		return column
	end
end

local function CaptureRow()
	local row = UIWidgetBelowMinimapContainerFrame
	if type(row) == "table" and type(row.ProcessWidget) == "function" and type(row.widgetFrames) == "table" then
		return row
	end
end

local function Corner()
	local left, bottom, _, height = K.Layout.Rect(MAP)
	local root = K.Scale.Root()
	local rootLeft, rootBottom = root:GetLeft(), root:GetBottom()
	if not (left and Plain(rootLeft) and Plain(rootBottom)) then
		return nil
	end
	local k = root:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local gap = K.Setup.Layouts.GAP
	local right = (rootLeft + left - gap) * k - FLAG_REACH
	local top = (rootBottom + bottom + height - K.Setup.EditMode.DURABILITY_TOP) * k - DOLL_HEIGHT - gap * k
	return right, top
end

local function StockAnchor(column)
	local count = column:GetNumPoints()
	if not Plain(count) or count ~= 1 then
		return nil
	end
	local point, relativeTo, relativePoint, x, y = column:GetPoint(1)
	if Plain(point) and Plain(relativeTo) and Plain(relativePoint) and Plain(x) and Plain(y) then
		return { point, relativeTo, relativePoint, x, y }
	end
end

local function Place(column)
	local right, top = Corner()
	if not right then
		Log("the map has no place yet, so the column stays where Blizzard put it")
		return
	end
	if not handBack then
		handBack = StockAnchor(column)
		if not handBack then
			Log("Blizzard's anchor for the column is not readable, so the column stays where Blizzard put it")
			return
		end
	end
	column:ClearAllPoints()
	column:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
end

local function HandBack(column)
	column:ClearAllPoints()
	column:SetPoint(unpack(handBack))
	handBack = nil
end

local function Fade(art, on)
	local side = Safe.Side(art)
	if on then
		local alpha = art:GetAlpha()
		side.alpha = Plain(alpha) and alpha or 1
	end
	art:SetAlpha(on and 0 or side.alpha)
end

local function Stock(color, r, g, b)
	return Plain(color[1]) and Plain(color[2]) and Plain(color[3]) and color[1] == r and color[2] == g and color[3] == b
end

local function Birg(bar, color)
	local side = Safe.Side(bar)
	if side.piece == "HealthBar" and Stock(color, 0, 1, 0) then
		local unit = side.owner and side.owner.unit
		local class
		if Plain(unit) and type(unit) == "string" then
			class = select(2, UnitClass(unit))
		end
		if Plain(class) and type(class) == "string" then
			local r, g, b = K.Theme.ClassColor(class)
			return r, g, b, color[4]
		end
	elseif side.piece == "ManaBar" and Stock(color, 0, 0, 1) then
		local r, g, b = Tokens.Color("hudMana")
		return r, g, b, color[4]
	end
	return color[1], color[2], color[3], color[4]
end

local function Paint(bar, on)
	local side = Safe.Side(bar)
	painting = true
	if on then
		bar:SetStatusBarTexture((Tokens.Texture("barFlat")))
		bar:SetStatusBarColor(Birg(bar, side.color))
	else
		if side.texture then bar:SetStatusBarTexture(side.texture) end
		bar:SetStatusBarColor(side.color[1], side.color[2], side.color[3], side.color[4])
	end
	painting = false
end

local function Waiting()
	return InCombatLockdown() or K.Layout.IsActive()
end

local function Defer()
	if InCombatLockdown() and not queued then
		queued = true
		K.Combat.Queue(Settle)
	end
end

local function Follow(bar)
	if Waiting() then
		staleBars[bar] = true
		if active then Defer() end
	elseif active then
		K.Call(Paint, bar, true)
	end
end

local function OnColor(bar, r, g, b, a)
	local side = dressedBars[bar]
	if not side or painting then
		return
	end
	local color = side.color
	color[1], color[2], color[3], color[4] = r, g, b, a
	Follow(bar)
end

local function OnTexture(bar, texture)
	local side = dressedBars[bar]
	if not side or painting then
		return
	end
	side.texture = texture
	Follow(bar)
end

local function Bar(bar, owner, piece, on)
	local side = Safe.Side(bar)
	if on then
		if not side.hooked then
			hooksecurefunc(bar, "SetStatusBarColor", OnColor)
			hooksecurefunc(bar, "SetStatusBarTexture", OnTexture)
			side.hooked = true
		end
		local fill = bar:GetStatusBarTexture()
		side.texture = fill and fill:GetTexture() or false
		side.color = { bar:GetStatusBarColor() }
		side.owner, side.piece = owner, piece
		dressedBars[bar] = side
	elseif dressedBars[bar] then
		dressedBars[bar], staleBars[bar] = nil, nil
	else
		return
	end
	Paint(bar, on)
end

local function Face(text, on)
	local side = Safe.Side(text)
	if on then
		side.font = { object = text:GetFontObject(), text:GetFont() }
	end
	local font = side.font
	if on then
		local size = Plain(font[2]) and font[2] or NAME_SIZE
		Widgets.ApplyFont(text, Widgets.LabelFace(), size, "OUTLINE", true)
	elseif font.object then
		text:SetFontObject(font.object)
	elseif font[1] then
		text:SetFont(font[1], font[2], font[3])
	end
end

local function Backing(unit, on)
	local backing = backings[unit]
	if not backing and on then
		backing = CreateFrame("Frame", nil, unit)
		backing:SetFrameStrata("BACKGROUND")
		backing:SetAllPoints(unit)
		backings[unit] = backing
	end
	if backing then
		backing:SetShown(on)
		Widgets.Bare(backing, nil, on)
	end
end

local function Dress(name, on)
	local unit = _G[name]
	if type(unit) ~= "table" or type(unit.GetObjectType) ~= "function" then
		return false
	end
	for _, piece in ipairs(ART) do
		local art = _G[name .. piece]
		if type(art) == "table" and type(art.SetAlpha) == "function" then
			Fade(art, on)
		end
	end
	for _, piece in ipairs(BARS) do
		local bar = _G[name .. piece]
		if type(bar) == "table" and type(bar.SetStatusBarTexture) == "function" and type(bar.SetStatusBarColor) == "function" then
			Bar(bar, unit, piece, on)
		end
	end
	local text = _G[name .. "Name"]
	if type(text) == "table" and type(text.SetFont) == "function" then
		Face(text, on)
	end
	Backing(unit, on)
	return true
end

local function IsCaptureBar(frame)
	local kind = Enum.UIWidgetVisualizationType and Enum.UIWidgetVisualizationType.CaptureBar
	return type(frame) == "table" and kind ~= nil and frame.widgetType == kind and type(frame.GetObjectType) == "function"
end

local function DressCapture(bar, on)
	for _, piece in ipairs(CAPTURE_ART) do
		local art = bar[piece]
		if type(art) == "table" and type(art.SetAlpha) == "function" then
			Fade(art, on)
		end
	end
	Backing(bar, on)
	captureBars[bar] = on or nil
end

local function DressCarriers(on)
	local dressed = 0
	for i = 1, CARRIERS do
		local name = "ArenaEnemyMatchFrame" .. i
		local ok, found = K.Call(Dress, name, on)
		if ok and found then
			dressed = dressed + 1
			K.Call(Dress, name .. "PetFrame", on)
		end
	end
	if on and dressed == 0 then
		Log("no flag carrier frames on this client, so only the column moves")
	end
end

local function Repaint()
	for bar in pairs(staleBars) do
		staleBars[bar] = nil
		if dressedBars[bar] then
			K.Call(Paint, bar, true)
		end
	end
end

local function DressCaptures(on)
	if not on then
		for bar in pairs(captureBars) do
			K.Call(DressCapture, bar, false)
		end
		return
	end
	local row = CaptureRow()
	if not row then
		return
	end
	for _, frame in pairs(row.widgetFrames) do
		if not captureBars[frame] and IsCaptureBar(frame) then
			K.Call(DressCapture, frame, true)
		end
	end
end

function Settle()
	queued = false
	if K.Layout.IsActive() then
		return
	end
	if carriersDressed ~= active then
		carriersDressed = active
		DressCarriers(active)
	end
	Repaint()
	DressCaptures(active)
	local column = Column()
	if not column then
		return
	end
	if active then
		Place(column)
	elseif handBack then
		HandBack(column)
	end
end

local function Request()
	if InCombatLockdown() then
		Defer()
	else
		Settle()
	end
end

local function Owed()
	return carriersDressed or handBack ~= nil or next(captureBars) ~= nil
end

local function OnManaged()
	handBack = nil
	if active then
		K.Call(Request)
	end
end

local function OnWidget(row, widgetID)
	if not active then
		return
	end
	local frame = row.widgetFrames[widgetID]
	if captureBars[frame] or not IsCaptureBar(frame) then
		return
	end
	if Waiting() then
		Defer()
	else
		K.Call(DressCapture, frame, true)
	end
end

local function OnLayoutExit()
	if active or Owed() then
		K.Call(Battleground.Sync)
	end
end

local function Hook()
	if hooked then
		return true
	end
	if type(ManageFramePositions) ~= "function" then
		Log("ManageFramePositions is missing on this client, so the column keeps Blizzard's place")
		return false
	end
	hooksecurefunc("ManageFramePositions", OnManaged)
	hooksecurefunc(K.Layout, "Exit", OnLayoutExit)
	local row = CaptureRow()
	if row then
		hooksecurefunc(row, "ProcessWidget", OnWidget)
	else
		Log("no capture bar row under the minimap on this client, so only the carriers take Birg's look")
	end
	hooked = true
	return true
end

local function Live()
	return K.Setup.Bundle.Wanted(K.Layout.Setting("preset"), K.HudStyle.Current()) == PRESET
end

function Battleground.Sync()
	active = running and Live() and Column() ~= nil and Hook()
	if active or Owed() then
		Request()
	end
end

local function OnCallback(event, module, key)
	if event == "SettingChanged" and not (module == "Layout" and key == "preset") then
		return
	end
	if event == "LayoutChanged" and module ~= MAP then
		return
	end
	Battleground.Sync()
end

function Battleground.Enable()
	running = true
	for _, event in ipairs(CALLBACKS) do
		K.Callbacks.Register(event, OWNER, function(_, module, key)
			OnCallback(event, module, key)
		end)
	end
	Battleground.Sync()
end

function Battleground.Disable()
	running = false
	K.Callbacks.UnregisterAll(OWNER)
	Battleground.Sync()
end
