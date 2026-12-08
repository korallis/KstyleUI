-- Battleground.lua: in the Birg layout, Blizzard's battleground column (capture bars, flag carriers) left of the map below the durability doll, its carriers, their pets and its capture bars in Birg's faces, bars and backing.
local _, ns = ...

local K = KstyleUI
local Tokens, Widgets, Safe = K.Tokens, K.Widgets, K.Safe

local Battleground = {}
ns.Battleground = Battleground

local PRESET = "Birg"
local MAP = "minimap.main"
local MODULE = ns.Settings.MODULE
local OWNER = MODULE .. ".Battleground"
local CALLBACKS = { "SettingChanged", "ProfileChanged", "ScaleChanged", "LayoutChanged", "ThemeChanged" }
local DOLL_HEIGHT = 75
local FLAG_REACH = 18
local CAST_REACH, CAST_BELOW = 137, 8
local CARRIERS = 5
local ART = { "Texture", "Background" }
local BARS = { "HealthBar", "ManaBar" }
local CAPTURE_ART = { "BarBackground", "Bar", "LeftLine", "RightLine", "Divider" }
local NAME_SIZE = 10
local RETRIES = 3
local DEPTH = 6
local EDGE = 0.01

local UNITS, CASTS = {}, {}
for i = 1, CARRIERS do
	local name = "ArenaEnemyMatchFrame" .. i
	UNITS[#UNITS + 1] = name
	UNITS[#UNITS + 1] = name .. "PetFrame"
	CASTS[i] = { name, name .. "CastingBar" }
end

local running, active, hooked, exitHooked, listening, queued, told = false, false, false, false, false, false, false
local handBack, Settle, OnRelease, OnParent
local anchorTries, pieceTries = 0, 0
local owned, backings, backingOn = {}, {}, {}

local function Log(message)
	K.DevTest.Log(MODULE, "battleground column: " .. message)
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
	if type(unit) == "table" and type(unit.GetObjectType) == "function" and type(unit.IsVisible) == "function" then
		return unit
	end
end

local function IsCaptureBar(frame)
	local kind = Enum.UIWidgetVisualizationType and Enum.UIWidgetVisualizationType.CaptureBar
	return type(frame) == "table" and kind ~= nil and frame.widgetType == kind and type(frame.GetObjectType) == "function"
end

local function Live()
	return K.Setup.Bundle.Wanted(K.Layout.Setting("preset"), K.HudStyle.Current()) == PRESET
end

local function Wanted()
	return running and K.Modules.IsEnabled(MODULE) and Live() and Column() ~= nil
end

local function On()
	return active and K.Modules.IsEnabled(MODULE)
end

local function Waiting()
	return InCombatLockdown() or K.Layout.IsActive()
end

local function Shows(object)
	local shown = object:IsVisible()
	return Plain(shown) and shown == true
end

local function Owed()
	return handBack ~= nil or next(owned) ~= nil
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

local function Bounds(object)
	local left, bottom, width, height = object:GetRect()
	local k = object:GetEffectiveScale() / UIParent:GetEffectiveScale()
	if Plain(left) and Plain(bottom) and Plain(width) and Plain(height) and Plain(k) then
		return left * k, bottom * k, width * k, height * k, k
	end
end

local function Gather(frame, out, depth)
	local drawn = false
	for _, region in ipairs({ frame:GetRegions() }) do
		if Shows(region) then
			out[#out + 1] = region
			drawn = true
		end
	end
	for _, kid in ipairs({ frame:GetChildren() }) do
		if Shows(kid) then
			drawn = true
			local inside = depth < DEPTH and Gather(kid, out, depth + 1)
			if not inside or kid:GetObjectType() == "Button" then
				out[#out + 1] = kid
			end
		end
	end
	return drawn
end

local function Outside(left, bottom, width, height, dx, dy, screenWidth, screenHeight)
	left, bottom = left + dx, bottom + dy
	return left < -EDGE or bottom < -EDGE or left + width > screenWidth + EDGE or bottom + height > screenHeight + EDGE
end

local function CastFits(names, dx, dy, screenWidth, screenHeight)
	local carrier, cast = Unit(names[1]), _G[names[2]]
	if not (carrier and Shows(carrier) and type(cast) == "table" and cast.showCastbar) then
		return true
	end
	local left, bottom, width, height, k = Bounds(carrier)
	if not left then
		return true
	end
	local reach, below = CAST_REACH * k, CAST_BELOW * k
	return not Outside(left - reach, bottom - below, width + reach, height + below, dx, dy, screenWidth, screenHeight)
end

local function Fits(column, right, top)
	local left, bottom, width, height = Bounds(column)
	if not left then
		return false
	end
	local dx, dy = right - left - width, top - bottom - height
	local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
	local shown = {}
	Gather(column, shown, 1)
	for _, object in ipairs(shown) do
		local l, b, w, h = Bounds(object)
		if l and Outside(l, b, w, h, dx, dy, screenWidth, screenHeight) then
			return false
		end
	end
	for _, names in ipairs(CASTS) do
		if not CastFits(names, dx, dy, screenWidth, screenHeight) then
			return false
		end
	end
	return true
end

local function Point(column)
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
	local now = Point(column)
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

local function Again(tries)
	if tries < RETRIES then
		C_Timer.After(0, Retry)
		return tries + 1
	end
	Log("a write the client did not take is tried again at the next pass")
	return tries
end

local function Anchor(column, anchor)
	if Anchored(column, anchor) then
		return true
	end
	local before = Point(column)
	if not (before and before[1] == anchor[1]) then
		K.Call(column.ClearAllPoints, column)
	end
	K.Call(column.SetPoint, column, unpack(anchor))
	if Anchored(column, anchor) then
		return true
	end
	local count = column:GetNumPoints()
	if before and Plain(count) and count == 0 then
		K.Call(column.SetPoint, column, unpack(before))
	end
	return false
end

local function HandBack(column)
	if Anchor(column, handBack) then
		handBack, anchorTries = nil, 0
	else
		anchorTries = Again(anchorTries)
	end
end

local function Place(column)
	local right, top = Corner()
	if not right then
		Log("the map has no place yet, so the column stays where Blizzard put it")
		return
	end
	if not Fits(column, right, top) then
		Log("the column would put what shows off the screen beside the map, so it keeps Blizzard's place")
		if handBack then
			HandBack(column)
		end
		return
	end
	if not handBack then
		handBack = Point(column)
		if not handBack then
			Log("Blizzard's anchor for the column is not readable, so the column stays where Blizzard put it")
			return
		end
	end
	if Anchor(column, { "TOPRIGHT", UIParent, "BOTTOMLEFT", right, top }) then
		anchorTries = 0
	else
		anchorTries = Again(anchorTries)
	end
end

local function Fade(art, want)
	local side = Safe.Side(art)
	if want then
		if side.alpha == nil then
			local alpha = art:GetAlpha()
			side.alpha = Plain(alpha) and alpha or 1
		end
		if not side.on then
			art:SetAlpha(0)
			side.on = true
		end
	elseif side.alpha ~= nil then
		art:SetAlpha(side.alpha)
		side.alpha, side.on = nil, nil
	end
end

local function Stock(color, r, g, b)
	return Plain(color[1]) and Plain(color[2]) and Plain(color[3]) and color[1] == r and color[2] == g and color[3] == b
end

local function Mana()
	local palette = K.Theme.Palette("MANA")
	if type(palette) == "table" and type(palette.r) == "number" then
		return K.Theme.Brighten(palette.r, palette.g, palette.b)
	end
	return Tokens.Color("hudMana")
end

local function ClassOf(unit)
	if not (Plain(unit) and type(unit) == "string") then
		return nil
	end
	local player = UnitIsPlayer(unit)
	if not (Plain(player) and player == true) then
		return nil
	end
	local class = select(2, UnitClass(unit))
	if Plain(class) and type(class) == "string" then
		return class
	end
end

local function Birg(side)
	local color = side.color
	if side.piece == "HealthBar" and Stock(color, 0, 1, 0) then
		local class = ClassOf(side.owner and side.owner.unit)
		if class then
			local r, g, b = K.Theme.ClassColor(class)
			return r, g, b, color[4]
		end
	elseif side.piece == "ManaBar" and Stock(color, 0, 0, 1) then
		local r, g, b = Mana()
		return r, g, b, color[4]
	end
	return color[1], color[2], color[3], color[4]
end

local function Draw(bar, side, on)
	local took = true
	if on then
		took = bar:SetStatusBarTexture((Tokens.Texture("barFlat"))) ~= false
		bar:SetStatusBarColor(Birg(side))
	else
		if side.texture then
			took = bar:SetStatusBarTexture(side.texture) ~= false
		end
		bar:SetStatusBarColor(side.color[1], side.color[2], side.color[3], side.color[4])
	end
	return took
end

local function Paint(bar, side, on)
	side.painting = true
	local ok, took = pcall(Draw, bar, side, on)
	side.painting = nil
	if not ok then
		error(took, 0)
	end
	return took
end

local function Follow(bar, side)
	if not On() then
		return
	end
	side.on = nil
	if Waiting() or not Shows(side.owner) then
		Defer()
		return
	end
	local done, took = K.Call(Paint, bar, side, true)
	if done and took then
		side.on = true
	else
		pieceTries = Again(pieceTries)
	end
end

local function OnColor(bar, r, g, b, a)
	if not owned[bar] then
		return
	end
	local side = Safe.Side(bar)
	if side.painting then
		return
	end
	local color = side.color
	color[1], color[2], color[3], color[4] = r, g, b, a
	Follow(bar, side)
end

local function OnTexture(bar, texture)
	if not owned[bar] then
		return
	end
	local side = Safe.Side(bar)
	if side.painting then
		return
	end
	side.texture = texture
	Follow(bar, side)
end

local function Bar(bar, owner, piece, want, again)
	local side = Safe.Side(bar)
	if want then
		if not side.hooked then
			hooksecurefunc(bar, "SetStatusBarColor", OnColor)
			hooksecurefunc(bar, "SetStatusBarTexture", OnTexture)
			side.hooked = true
		end
		if side.color == nil then
			local fill = bar:GetStatusBarTexture()
			side.texture = fill and fill:GetTexture() or false
			side.color = { bar:GetStatusBarColor() }
			owned[bar] = true
		end
		side.owner, side.piece = owner, piece
		if again or not side.on then
			side.on = nil
			side.on = Paint(bar, side, true) or nil
		end
		return side.on == true
	elseif side.color ~= nil then
		side.on = nil
		if not Paint(bar, side, false) then
			return false
		end
		side.color, side.texture = nil, nil
		owned[bar] = nil
	end
	return true
end

local function Face(text, want, again)
	local side = Safe.Side(text)
	if want then
		if side.font == nil then
			side.font = { object = text:GetFontObject(), text:GetFont() }
		end
		if again or not side.on then
			side.on = nil
			local size = Plain(side.font[2]) and side.font[2] or NAME_SIZE
			side.on = Widgets.ApplyFont(text, Widgets.LabelFace(), size * K.Theme.FontScale(), "OUTLINE", true) and true or nil
		end
		return side.on == true
	elseif side.font ~= nil then
		local font = side.font
		if font.object then
			text:SetFontObject(font.object)
		elseif font[1] and text:SetFont(font[1], font[2], font[3]) == false then
			return false
		end
		side.font, side.on = nil, nil
	end
	return true
end

local function Backing(owner, want, again)
	local backing = backings[owner]
	if want and not backing then
		backing = CreateFrame("Frame", nil, owner)
		backing:Hide()
		backings[owner] = backing
	end
	if backing and (backingOn[backing] ~= want or want and again) then
		backingOn[backing] = nil
		if want then
			backing:SetFrameStrata("BACKGROUND")
			backing:SetAllPoints(owner)
		end
		backing:SetShown(want)
		Widgets.Bare(backing, nil, want)
		backingOn[backing] = want
	end
end

local function Piece(ok, fn, ...)
	local done, took = K.Call(fn, ...)
	return ok and done and took ~= false
end

local function Keep(name)
	local unit = Unit(name)
	local want = active and Shows(unit)
	if not want and not owned[unit] then
		return true
	end
	owned[unit] = true
	local side = Safe.Side(unit)
	local again = side.stale
	local ok = true
	for _, piece in ipairs(ART) do
		local art = _G[name .. piece]
		if type(art) == "table" and type(art.SetAlpha) == "function" then
			ok = Piece(ok, Fade, art, want)
		end
	end
	for _, piece in ipairs(BARS) do
		local bar = _G[name .. piece]
		if type(bar) == "table" and type(bar.SetStatusBarTexture) == "function" and type(bar.SetStatusBarColor) == "function" then
			ok = Piece(ok, Bar, bar, unit, piece, want, again)
		end
	end
	local text = _G[name .. "Name"]
	if type(text) == "table" and type(text.SetFont) == "function" then
		ok = Piece(ok, Face, text, want, again)
	end
	ok = Piece(ok, Backing, unit, want, again)
	if ok then
		side.stale = nil
		owned[unit] = want or nil
	end
	return ok
end

local function Extent(bar)
	local width, height, scale = bar:GetWidth(), bar:GetHeight(), bar:GetEffectiveScale()
	if Plain(width) and Plain(height) and Plain(scale) then
		return width * scale, height * scale
	end
end

local function KeepCapture(bar)
	local want = active and Shows(bar) and bar:GetParent() == CaptureRow()
	if not want and not owned[bar] then
		return true
	end
	owned[bar] = true
	local side = Safe.Side(bar)
	if not side.hooked then
		if type(bar.OnReset) == "function" and type(bar.SetParent) == "function" then
			hooksecurefunc(bar, "OnReset", OnRelease)
			hooksecurefunc(bar, "SetParent", OnParent)
		else
			Log("a capture bar has no OnReset on this client, so a released bar keeps Birg's look until the next pass")
		end
		side.hooked = true
	end
	local ok = true
	for _, piece in ipairs(CAPTURE_ART) do
		local art = bar[piece]
		if type(art) == "table" and type(art.SetAlpha) == "function" then
			ok = Piece(ok, Fade, art, want)
		end
	end
	ok = Piece(ok, Backing, bar, want)
	if ok then
		side.width, side.height = Extent(bar)
		if not want then
			owned[bar], side.released = nil, nil
		end
	end
	return ok
end

local function KeepTrying(keep, subject)
	for _ = 1, RETRIES do
		local done, kept = K.Call(keep, subject)
		if done and kept then
			return true
		end
	end
	pieceTries = Again(pieceTries)
	return false
end

local function Unwear(bar)
	return KeepTrying(KeepCapture, bar)
end

function OnRelease(bar)
	if not owned[bar] then
		return
	end
	if Waiting() then
		Safe.Side(bar).released = true
	elseif not Unwear(bar) then
		Safe.Side(bar).released = true
	end
end

function OnParent(bar, parent)
	if not owned[bar] or not Safe.Side(bar).released then
		return
	end
	if parent == nil or not Waiting() then
		Unwear(bar)
	end
end

local function Carriers()
	local found, ok = false, true
	for _, name in ipairs(UNITS) do
		if Unit(name) then
			found = true
			local done, kept = K.Call(Keep, name)
			ok = ok and done and kept
		end
	end
	if active and not found and not told then
		told = true
		Log("no flag carrier frames on this client, so only the column moves")
	end
	return ok
end

local function Captures()
	local row = CaptureRow()
	if not row then
		return true
	end
	local ok = true
	for frame in pairs(owned) do
		if IsCaptureBar(frame) and frame:GetParent() ~= row then
			local done, kept = K.Call(KeepCapture, frame)
			ok = ok and done and kept
		end
	end
	for _, frame in pairs(row.widgetFrames) do
		if IsCaptureBar(frame) then
			local done, kept = K.Call(KeepCapture, frame)
			ok = ok and done and kept
		end
	end
	return ok
end

local function Vacate()
	for _, name in ipairs(UNITS) do
		local unit = Unit(name)
		if unit and owned[unit] then
			local shown = unit:IsShown()
			if Plain(shown) and shown == false then
				KeepTrying(Keep, name)
			end
		end
	end
end

local function OnManaged()
	handBack, anchorTries = nil, 0
	if Waiting() then
		if next(owned) ~= nil then
			Vacate()
		end
		if On() then
			Defer()
		end
	elseif On() or next(owned) ~= nil then
		K.Call(Request)
	end
end

local function OnWidget(row, widgetID)
	if not On() then
		return
	end
	local frame = row.widgetFrames[widgetID]
	if not IsCaptureBar(frame) then
		return
	end
	if owned[frame] then
		local side = Safe.Side(frame)
		local width, height = Extent(frame)
		if not side.released and side.width == width and side.height == height then
			return
		end
	end
	if Waiting() then
		Defer()
	else
		K.Call(Request)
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
	local ok = Carriers()
	ok = Captures() and ok
	if ok then
		pieceTries = 0
	else
		pieceTries = Again(pieceTries)
	end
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
		if unit and owned[unit] then
			Safe.Side(unit).stale = true
		end
	end
end

local function OnLayoutExit()
	if On() or Owed() then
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
