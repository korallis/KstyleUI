-- GameMenu.lua: the game menu skin: GameMenuFrame's glass panel, its title set inside the header band as every window's title cap (a gilt diamond, the title at the left, a rule to the right), and the buttons Blizzard draws from a pool.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Kit = ns.PartBKit

local KEY = "gameMenu"
local ACTIVE = ns.Skins.StillOn(KEY)
local TITLE_TOP = 6
local TITLE_END = 16

local WEAK = { __mode = "k" }
local dressed = setmetatable({}, WEAK)
local tweens = setmetatable({}, WEAK)
local unhooked = setmetatable({}, WEAK)
local waiting = false

local function Hover(button, on)
	local parts = ACTIVE() and K.Skin.Parts(button)
	if parts then
		tweens[parts] = K.Widgets.TweenHover(parts, on)
	end
end

local function HoverOn(button)
	Hover(button, true)
end

local function HoverOff(button)
	Hover(button, false)
end

local function StartsNothing()
end

local HOVER_HANDLERS = { OnEnter = HoverOn, OnLeave = HoverOff }

local function HookAfterCombat(button, script)
	local scripts = unhooked[button]
	if not scripts then
		scripts = {}
		unhooked[button] = scripts
		K.Combat.Queue(function()
			unhooked[button] = nil
			for name in pairs(scripts) do
				button:HookScript(name, HOVER_HANDLERS[name])
			end
		end)
	end
	scripts[script] = true
end

local function Rehook(button, script)
	local handler = HOVER_HANDLERS[script]
	if not handler then
		return
	elseif Kit.Locked(button) then
		HookAfterCombat(button, script)
	else
		button:HookScript(script, handler)
	end
end

local function AtRest(parts, repaint)
	local tween = tweens[parts]
	if tween then
		K.Motion.Stop(tween)
		tweens[parts] = nil
	end
	if repaint or parts.hoverT ~= 0 then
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
		fn(button, menu)
	end
end

local Sweep

local function DressAfterCombat(menu)
	if waiting then
		return
	end
	waiting = true
	K.Combat.Queue(function()
		waiting = false
		if ACTIVE() then
			Sweep(menu)
		end
	end)
end

local function Dress(button, menu)
	if Kit.Locked(button) then
		DressAfterCombat(menu)
		return false
	end
	if not Kit.Button(button) then
		return false
	end
	dressed[button] = true
	K.Skin.Parts(button).AnimateHover = StartsNothing
	button:HookScript("OnEnter", HoverOn)
	button:HookScript("OnLeave", HoverOff)
	hooksecurefunc(button, "SetScript", Rehook)
	ns.WindowMetrics.Child(menu, button)
	ns.Style.KeepButtonFont(button, menu)
	return true
end

local function DressNew(button, menu)
	if not dressed[button] then
		Dress(button, menu)
	end
end

local function FollowLabel(parts, button)
	local label = button:GetFontString()
	if parts.text == label then
		return false
	end
	parts.text = label
	return true
end

function Sweep(menu, repaint)
	EachButton(menu, function(button)
		if dressed[button] or Dress(button, menu) then
			ns.Style.KeepButtonFont(button, menu)
			local parts = K.Skin.Parts(button)
			AtRest(parts, FollowLabel(parts, button) or repaint)
		end
	end)
end

local function Added(menu)
	if ACTIVE() then
		EachButton(menu, DressNew)
	end
end

local function LaidOut(menu)
	if ACTIVE() then
		Sweep(menu)
	end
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
	if type(menu.AddButton) == "function" then
		hooksecurefunc(menu, "AddButton", Added)
	else
		Kit.LogOnce("gameMenu.add", "GameMenuFrame:AddButton is missing; its buttons are skinned when the menu lays them out")
	end
	if type(menu.Layout) == "function" then
		hooksecurefunc(menu, "Layout", LaidOut)
	else
		Kit.LogOnce("gameMenu.layout", "GameMenuFrame:Layout is missing; its buttons are skinned when the menu shows")
		menu:HookScript("OnShow", LaidOut)
	end
	LaidOut(menu)
	return true
end

local function Switch(_, on)
	if not on then
		for button in pairs(dressed) do
			AtRest(K.Skin.Parts(button))
		end
		ns.Style.RestoreButtonFonts(GameMenuFrame)
	elseif ACTIVE() then
		Sweep(GameMenuFrame, true)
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
