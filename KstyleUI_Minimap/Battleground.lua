-- Battleground.lua: in the Birg layout, Blizzard's battleground column (capture bars, flag carriers) left of the map below the durability doll, its carriers and their pets in Birg's faces, bars and backing.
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
local NAME_SIZE = 10

local running, active, styled, hooked, queued, placed, painting = false, false, false, false, false, false, false
local handBack
local backings = {}

local function Log(message)
	K.DevTest.Log(ns.Settings.MODULE, "battleground column: " .. message)
end

local function Plain(value)
	return value ~= nil and not Widgets.IsSecret(value)
end

local function Column()
	local column = RightManagedFrameContainer
	if type(column) == "table" and type(column.SetPoint) == "function" and type(column.GetPoint) == "function" then
		return column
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

local function Remember(column)
	local point, relativeTo, relativePoint, x, y = column:GetPoint(1)
	if Plain(point) and Plain(relativeTo) and Plain(relativePoint) and Plain(x) and Plain(y) then
		handBack = { point, relativeTo, relativePoint, x, y }
	end
end

local function Place(column)
	local right, top = Corner()
	if not right then
		Log("the map has no place yet, so the column stays where Blizzard put it")
		return
	end
	if not placed then
		Remember(column)
	end
	column:ClearAllPoints()
	column:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
	placed = true
end

local function HandBack(column)
	placed = false
	if not handBack then
		Log("Blizzard's place was not readable; its next re-anchor puts the column back")
		return
	end
	column:ClearAllPoints()
	column:SetPoint(unpack(handBack))
end

local function Side(region, field, read)
	local side = Safe.Side(region)
	if side[field] == nil then
		side[field] = read()
	end
	return side
end

local function Fade(art, on)
	local side = Side(art, "alpha", function()
		local alpha = art:GetAlpha()
		return Plain(alpha) and alpha or 1
	end)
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

local function Paint(bar)
	local side = Safe.Side(bar)
	painting = true
	if styled then
		bar:SetStatusBarTexture((Tokens.Texture("barFlat")))
		bar:SetStatusBarColor(Birg(bar, side.color))
	else
		if side.texture then bar:SetStatusBarTexture(side.texture) end
		bar:SetStatusBarColor(side.color[1], side.color[2], side.color[3], side.color[4])
	end
	painting = false
end

local function OnColor(bar, r, g, b, a)
	if painting then
		return
	end
	Safe.Side(bar).color = { r, g, b, a }
	if styled then
		K.Call(Paint, bar)
	end
end

local function Bar(bar, owner, piece)
	local side = Safe.Side(bar)
	if not side.hooked then
		local fill = bar:GetStatusBarTexture()
		side.texture = fill and fill:GetTexture() or false
		side.color = { bar:GetStatusBarColor() }
		side.owner, side.piece, side.hooked = owner, piece, true
		hooksecurefunc(bar, "SetStatusBarColor", OnColor)
	end
	Paint(bar)
end

local function Face(text, on)
	local side = Side(text, "font", function()
		return { object = text:GetFontObject(), text:GetFont() }
	end)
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
			Bar(bar, unit, piece)
		end
	end
	local text = _G[name .. "Name"]
	if type(text) == "table" and type(text.SetFont) == "function" then
		Face(text, on)
	end
	Backing(unit, on)
	return true
end

local function Restyle(on)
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

local function Settle()
	queued = false
	if styled ~= active then
		styled = active
		Restyle(active)
	end
	local column = Column()
	if not column then
		return
	end
	if active then
		Place(column)
	elseif placed then
		HandBack(column)
	end
end

local function Request()
	if not InCombatLockdown() then
		Settle()
	elseif not queued then
		queued = true
		K.Combat.Queue(Settle)
	end
end

local function Managed()
	placed = false
	if active then
		Request()
	end
end

local function OnManaged()
	K.Call(Managed)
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
	hooked = true
	return true
end

function Battleground.Sync()
	active = running and K.Layout.Setting("preset") == PRESET and Column() ~= nil and Hook()
	if active or styled or placed then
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
