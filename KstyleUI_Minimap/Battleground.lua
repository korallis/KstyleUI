-- Battleground.lua: in the Birg layout, Blizzard's battleground column (capture bars, flag carriers) left of the map below the durability doll, its carriers, their pets and its capture bars in Birg's faces, bars and backing.
local _, ns = ...

local K = KstyleUI
local Tokens, Widgets, Safe = K.Tokens, K.Widgets, K.Safe

local Battleground = {}
ns.Battleground = Battleground

local PRESET = "Birg"
local MAP = "minimap.main"
local OWNER = ns.Settings.MODULE .. ".Battleground"
local CALLBACKS = { "SettingChanged", "ProfileChanged", "ScaleChanged", "LayoutChanged", "ThemeChanged" }
local DOLL_HEIGHT = 75
local FLAG_REACH = 18
local CARRIERS = 5
local ART = { "Texture", "Background" }
local BARS = { "HealthBar", "ManaBar" }
local CAPTURE_ART = { "BarBackground", "Bar", "LeftLine", "RightLine", "Divider" }
local NAME_SIZE = 10
local RETRIES = 3
local PARTIAL, FULL = "partial", "full"

local UNITS = {}
for i = 1, CARRIERS do
	UNITS[#UNITS + 1] = "ArenaEnemyMatchFrame" .. i
	UNITS[#UNITS + 1] = "ArenaEnemyMatchFrame" .. i .. "PetFrame"
end

local running, active, hooked, exitHooked, listening, queued, told = false, false, false, false, false, false, false
local handBack, Settle, OnRelease
local retries = 0
local backings = {}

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

local function Unit(name)
	local unit = _G[name]
	if type(unit) == "table" and type(unit.GetObjectType) == "function" and type(unit.IsShown) == "function" then
		return unit
	end
end

local function IsCaptureBar(frame)
	local kind = Enum.UIWidgetVisualizationType and Enum.UIWidgetVisualizationType.CaptureBar
	return type(frame) == "table" and kind ~= nil and frame.widgetType == kind and type(frame.GetObjectType) == "function"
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

local function Bounds(frame)
	local left, bottom, width, height = frame:GetRect()
	local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	if Plain(left) and Plain(bottom) and Plain(width) and Plain(height) and Plain(k) then
		return left * k, bottom * k, width * k, height * k
	end
end

local function Content()
	local frames = {}
	for _, name in ipairs(UNITS) do
		local unit = Unit(name)
		if unit and unit:IsShown() then
			frames[#frames + 1] = unit
		end
	end
	local row = CaptureRow()
	if row then
		for _, frame in pairs(row.widgetFrames) do
			if IsCaptureBar(frame) and frame:IsShown() then
				frames[#frames + 1] = frame
			end
		end
	end
	return frames
end

local function Fits(column, right, top)
	local columnLeft, columnBottom, columnWidth, columnHeight = Bounds(column)
	if not columnLeft then
		return false
	end
	local columnRight, columnTop = columnLeft + columnWidth, columnBottom + columnHeight
	local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
	for _, frame in ipairs(Content()) do
		local left, bottom, width, height = Bounds(frame)
		if not left then
			return false
		end
		left, bottom = right + left - columnRight, top + bottom - columnTop
		if left < 0 or bottom < 0 or left + width > screenWidth or bottom + height > screenHeight then
			return false
		end
	end
	return true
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

local function Anchored(column, anchor)
	local now = StockAnchor(column)
	if not now then
		return false
	end
	for i = 1, 5 do
		if now[i] ~= anchor[i] then
			return false
		end
	end
	return true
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

local function Request()
	if InCombatLockdown() then
		Defer()
	else
		Settle()
	end
end

local function Retry()
	K.Call(Request)
end

local function HandBack(column)
	local anchor = handBack
	local count = column:GetNumPoints()
	local point = Plain(count) and count == 1 and column:GetPoint(1)
	if not (Plain(point) and point == anchor[1]) then
		column:ClearAllPoints()
	end
	column:SetPoint(unpack(anchor))
	if Anchored(column, anchor) then
		handBack, retries = nil, 0
	elseif retries < RETRIES then
		retries = retries + 1
		C_Timer.After(0, Retry)
	else
		Log("the client did not take Blizzard's anchor back for the column, so the next pass or Blizzard's re-anchor tries again")
	end
end

local function Place(column)
	local right, top = Corner()
	if not right then
		Log("the map has no place yet, so the column stays where Blizzard put it")
		return
	end
	if not Fits(column, right, top) then
		Log("the column would leave the screen beside the map, so it keeps Blizzard's place")
		if handBack then
			HandBack(column)
		end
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

local function Fade(art, on)
	local side = Safe.Side(art)
	if on then
		if side.alpha == nil then
			local alpha = art:GetAlpha()
			side.alpha = Plain(alpha) and alpha or 1
		end
		art:SetAlpha(0)
	elseif side.alpha ~= nil then
		art:SetAlpha(side.alpha)
		side.alpha = nil
	end
end

local function Stock(color, r, g, b)
	return Plain(color[1]) and Plain(color[2]) and Plain(color[3]) and color[1] == r and color[2] == g and color[3] == b
end

local function Birg(side)
	local color = side.color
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

local function Draw(bar, side, on)
	if on then
		bar:SetStatusBarTexture((Tokens.Texture("barFlat")))
		bar:SetStatusBarColor(Birg(side))
	else
		if side.texture then bar:SetStatusBarTexture(side.texture) end
		bar:SetStatusBarColor(side.color[1], side.color[2], side.color[3], side.color[4])
	end
end

local function Paint(bar, side, on)
	side.painting = true
	local ok, err = pcall(Draw, bar, side, on)
	side.painting = nil
	if not ok then
		error(err, 0)
	end
end

local function Follow(bar, side)
	if not active then
		return
	end
	if Waiting() then
		Safe.Side(side.owner).stale = true
		Defer()
	else
		K.Call(Paint, bar, side, true)
	end
end

local function OnColor(bar, r, g, b, a)
	local side = Safe.Side(bar)
	if side.painting or side.color == nil then
		return
	end
	local color = side.color
	color[1], color[2], color[3], color[4] = r, g, b, a
	Follow(bar, side)
end

local function OnTexture(bar, texture)
	local side = Safe.Side(bar)
	if side.painting or side.color == nil then
		return
	end
	side.texture = texture
	Follow(bar, side)
end

local function Bar(bar, owner, piece, on)
	local side = Safe.Side(bar)
	if on then
		if not side.hooked then
			hooksecurefunc(bar, "SetStatusBarColor", OnColor)
			hooksecurefunc(bar, "SetStatusBarTexture", OnTexture)
			side.hooked = true
		end
		if side.color == nil then
			local fill = bar:GetStatusBarTexture()
			side.texture = fill and fill:GetTexture() or false
			side.color = { bar:GetStatusBarColor() }
		end
		side.owner, side.piece = owner, piece
		Paint(bar, side, true)
	elseif side.color ~= nil then
		Paint(bar, side, false)
		side.color, side.texture = nil, nil
	end
end

local function Face(text, on)
	local side = Safe.Side(text)
	if on then
		if side.font == nil then
			side.font = { object = text:GetFontObject(), text:GetFont() }
		end
		local size = Plain(side.font[2]) and side.font[2] or NAME_SIZE
		Widgets.ApplyFont(text, Widgets.LabelFace(), size, "OUTLINE", true)
	elseif side.font ~= nil then
		local font = side.font
		if font.object then
			text:SetFontObject(font.object)
		elseif font[1] then
			text:SetFont(font[1], font[2], font[3])
		end
		side.font = nil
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

local function Dress(name, unit, on)
	local side = Safe.Side(unit)
	if on then
		side.dressed = side.dressed or PARTIAL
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
	side.dressed, side.stale = on and FULL or nil, nil
end

local function DressCapture(bar, on)
	local side = Safe.Side(bar)
	if on then
		side.dressed = side.dressed or PARTIAL
		if not side.hooked then
			if type(bar.OnReset) == "function" then
				hooksecurefunc(bar, "OnReset", OnRelease)
			else
				Log("a capture bar has no OnReset on this client, so a released bar keeps Birg's look until the next pass")
			end
			side.hooked = true
		end
	end
	for _, piece in ipairs(CAPTURE_ART) do
		local art = bar[piece]
		if type(art) == "table" and type(art.SetAlpha) == "function" then
			Fade(art, on)
		end
	end
	Backing(bar, on)
	side.dressed = on and FULL or nil
end

function OnRelease(bar)
	if Safe.Side(bar).dressed ~= nil then
		K.Call(DressCapture, bar, false)
	end
end

local function Keep(name)
	local unit = Unit(name)
	local side = Safe.Side(unit)
	local want = active and unit:IsShown()
	if want and (side.dressed ~= FULL or side.stale) then
		Dress(name, unit, true)
	elseif not want and side.dressed ~= nil then
		Dress(name, unit, false)
	end
end

local function Carriers()
	local found = false
	for _, name in ipairs(UNITS) do
		if Unit(name) then
			found = true
			K.Call(Keep, name)
		end
	end
	if active and not found and not told then
		told = true
		Log("no flag carrier frames on this client, so only the column moves")
	end
end

local function Captures()
	local row = CaptureRow()
	if not row then
		return
	end
	for _, frame in pairs(row.widgetFrames) do
		if IsCaptureBar(frame) then
			local dressed = Safe.Side(frame).dressed
			if active and dressed ~= FULL then
				K.Call(DressCapture, frame, true)
			elseif not active and dressed ~= nil then
				K.Call(DressCapture, frame, false)
			end
		end
	end
end

local function Owed()
	if handBack then
		return true
	end
	for _, name in ipairs(UNITS) do
		local unit = Unit(name)
		if unit and Safe.Side(unit).dressed ~= nil then
			return true
		end
	end
	local row = CaptureRow()
	if row then
		for _, frame in pairs(row.widgetFrames) do
			if IsCaptureBar(frame) and Safe.Side(frame).dressed ~= nil then
				return true
			end
		end
	end
	return false
end

local function OnManaged()
	handBack, retries = nil, 0
	if active then
		K.Call(Request)
	end
end

local function OnWidget(row, widgetID)
	if not active then
		return
	end
	local frame = row.widgetFrames[widgetID]
	if not IsCaptureBar(frame) or Safe.Side(frame).dressed == FULL then
		return
	end
	if Waiting() then
		Defer()
	else
		K.Call(DressCapture, frame, true)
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

local function Wanted()
	return running and K.Modules.IsEnabled(ns.Settings.MODULE) and Live() and Column() ~= nil
end

local function Release()
	if listening and not running and not Owed() then
		K.Callbacks.UnregisterAll(OWNER)
		listening = false
	end
end

function Settle()
	queued = false
	if K.Layout.IsActive() then
		return
	end
	active = Wanted() and Hook()
	Carriers()
	Captures()
	local column = Column()
	if column and active then
		K.Call(Place, column)
	elseif column and handBack then
		K.Call(HandBack, column)
	end
	Release()
end

local function Restyle()
	for _, name in ipairs(UNITS) do
		local unit = Unit(name)
		if unit and Safe.Side(unit).dressed ~= nil then
			Safe.Side(unit).stale = true
		end
	end
end

local function OnLayoutExit()
	if active or Owed() then
		K.Call(Battleground.Sync)
	end
end

function Battleground.Sync()
	active = Wanted()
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
	if event == "ThemeChanged" then
		Restyle()
	end
	Battleground.Sync()
end

local function Listen()
	if listening then
		return
	end
	for _, event in ipairs(CALLBACKS) do
		K.Callbacks.Register(event, OWNER, function(_, module, key)
			OnCallback(event, module, key)
		end)
	end
	listening = true
end

function Battleground.Enable()
	running = true
	Listen()
	if not exitHooked then
		hooksecurefunc(K.Layout, "Exit", OnLayoutExit)
		exitHooked = true
	end
	Battleground.Sync()
end

function Battleground.Disable()
	running = false
	Battleground.Sync()
	Release()
end
