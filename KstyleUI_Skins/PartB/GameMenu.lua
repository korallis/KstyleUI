-- GameMenu.lua: the game menu skin: GameMenuFrame's glass panel, its title set inside the header band as every window's title cap (a gilt diamond, the title at the left, a rule to the right), and the buttons Blizzard draws from a pool.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Kit = ns.PartBKit

local KEY = "gameMenu"
local ACTIVE = ns.Skins.StillOn(KEY)
local TITLE_TOP = 6
local TITLE_END = 16

local build = 0
local hooked = setmetatable({}, { __mode = "k" })

local function Hover(button, on)
	local parts = ACTIVE() and K.Skin.Parts(button)
	if parts and parts.Paint then
		K.Widgets.Hover(parts, on)
	end
end

local function HoverOn(button)
	Hover(button, true)
end

local function HoverOff(button)
	Hover(button, false)
end

local function Rehover(button)
	if hooked[button] == build then
		return
	end
	hooked[button] = build
	button:HookScript("OnEnter", HoverOn)
	button:HookScript("OnLeave", HoverOff)
end

local function Dress(button)
	if K.Skin.IsSkinned(button, "Button") then
		Rehover(button)
	elseif Kit.Button(button) then
		hooked[button] = build
	else
		return nil
	end
	ns.Style.KeepButtonFont(button, GameMenuFrame)
	return K.Skin.Parts(button)
end

local function DressDimmed(button)
	local parts = Dress(button)
	if parts and parts.Paint and parts.hoverT ~= 0 then
		parts.hoverT = 0
		parts:Paint()
	end
end

local function DressRepainted(button)
	local parts = Dress(button)
	if parts and parts.Paint then
		parts.hoverT = 0
		parts:Paint()
	end
end

local function EachButton(menu, fn)
	local pool = menu.buttonPool
	if type(pool) ~= "table" or type(pool.EnumerateActive) ~= "function" then
		Kit.LogOnce("gameMenu.pool", "GameMenuFrame has no button pool; its buttons keep Blizzard's art")
		return
	end
	for button in pool:EnumerateActive() do
		fn(button)
	end
end

local function SkinButtons(menu)
	if ACTIVE() then
		EachButton(menu, DressDimmed)
	end
end

local function Rebuilt(menu)
	build = build + 1
	SkinButtons(menu)
end

local function Apply()
	local menu = GameMenuFrame
	if not Kit.Have(menu, "GameMenuFrame") then
		return false
	end
	ns.Style.Own(menu, ACTIVE)
	K.Skin.Strip(menu, { children = { "Border", "Header" } })
	K.Skin.Backdrop(menu, { shape = "window", fill = "surface", shadow = true, popup = true })
	local header = menu.Header
	if type(header) == "table" and type(header.Text) == "table" then
		ns.Style.Title(header.Text)
		local text = header.Text
		local function Place()
			local top = -K.Widgets.Snap(menu, TITLE_TOP)
			text:ClearAllPoints()
			text:SetPoint("TOPLEFT", menu, "TOPLEFT", K.Widgets.Snap(menu, ns.Parts.CAP_INDENT), top)
			text:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -K.Widgets.Snap(menu, TITLE_END), top)
			ns.Parts.Realign(text)
		end
		Place()
		ns.Parts.TitleCap(menu, text)
		if type(header.Setup) == "function" then
			hooksecurefunc(header, "Setup", Place)
		end
		if type(header.SetHeaderFont) == "function" then
			hooksecurefunc(header, "SetHeaderFont", Place)
		end
	end
	if type(menu.InitButtons) == "function" then
		hooksecurefunc(menu, "InitButtons", Rebuilt)
	else
		Kit.LogOnce("gameMenu.init", "GameMenuFrame:InitButtons is missing; only the buttons shown now are skinned")
	end
	menu:HookScript("OnShow", SkinButtons)
	SkinButtons(menu)
	return true
end

local function Switch(_, on)
	if not on then
		ns.Style.RestoreButtonFonts(GameMenuFrame)
	elseif ACTIVE() then
		EachButton(GameMenuFrame, DressRepainted)
	end
end

ns.Skins.Add({
	key = KEY,
	label = L["Game menu"],
	help = L["Restyles the game menu that Escape opens."],
	addon = "Blizzard_GameMenu",
	frame = "GameMenuFrame",
	metrics = true,
	Apply = Apply,
	OnSwitch = Switch,
})
