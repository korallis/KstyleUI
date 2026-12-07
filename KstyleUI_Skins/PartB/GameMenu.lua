-- GameMenu.lua: the game menu skin: GameMenuFrame's glass panel, its title set inside the header band as every window's title cap (a gilt diamond, the title at the left, a rule to the right), and the buttons Blizzard draws from a pool.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Kit = ns.PartBKit

local KEY = "gameMenu"
local ACTIVE = ns.Skins.StillOn(KEY)
local TITLE_TOP = 6
local TITLE_END = 16
local POINTER_SCRIPTS = { "OnEnter", "OnLeave" }
local STOCK_FONTS = { normal = "GameFontHighlightLarge", highlight = "GameFontHighlightLarge", disabled = "GameFontDisableLarge" }

local WEAK = { __mode = "k" }
local rows = setmetatable({}, WEAK)
local tweens = setmetatable({}, WEAK)
local waiting = false

local function AtRest(parts, repaint)
	local tween = tweens[parts]
	if tween then
		K.Motion.Stop(tween)
		tweens[parts] = nil
	end
	if repaint or (parts.hoverT or 0) ~= 0 then
		parts.hoverT = 0
		parts:Paint()
	end
end

local function HoverOn(button)
	local row = ACTIVE() and rows[button]
	if row and row.parts.enabledState == "enabled" then
		tweens[row.parts] = K.Widgets.TweenHover(row.parts, true)
	end
end

local function HoverOff(button)
	local row = ACTIVE() and rows[button]
	if not row then
		return
	end
	if (row.parts.hoverT or 0) == 0 then
		AtRest(row.parts)
	else
		tweens[row.parts] = K.Widgets.TweenHover(row.parts, false)
	end
end

local HOVER_HANDLERS = { OnEnter = HoverOn, OnLeave = HoverOff }

local HookPointer

local function HookAfterCombat(button, row)
	if row.waiting then
		return
	end
	row.waiting = true
	K.Combat.Queue(function()
		row.waiting = false
		HookPointer(button)
	end)
end

function HookPointer(button)
	local row = rows[button]
	if not ACTIVE() or row.hooked.OnEnter and row.hooked.OnLeave then
		return
	end
	if Kit.Locked(button) then
		HookAfterCombat(button, row)
		return
	end
	for _, script in ipairs(POINTER_SCRIPTS) do
		if not row.hooked[script] then
			button:HookScript(script, HOVER_HANDLERS[script])
			row.hooked[script] = true
		end
	end
end

local function ScriptSet(button, script)
	local row = rows[button]
	if row.hooked[script] == nil then
		return
	end
	row.hooked[script] = false
	AtRest(row.parts)
	HookPointer(button)
end

local function KnownState(enabled)
	if K.Widgets.IsSecret(enabled) then
		return "unknown"
	end
	return enabled and "enabled" or "disabled"
end

local function Learn(button, enabled)
	local parts = rows[button].parts
	local state = KnownState(enabled)
	if parts.enabledState ~= state then
		parts.enabledState = state
		if ACTIVE() then
			parts:Paint()
		end
	end
end

local function Enabled(button)
	Learn(button, true)
end

local function Disabled(button)
	Learn(button, false)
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
	if not Kit.Button(button, { hover = false }) then
		return false
	end
	rows[button] = { parts = K.Skin.Parts(button), hooked = { OnEnter = false, OnLeave = false }, waiting = false }
	Learn(button, button:IsEnabled())
	hooksecurefunc(button, "SetScript", ScriptSet)
	hooksecurefunc(button, "Enable", Enabled)
	hooksecurefunc(button, "Disable", Disabled)
	hooksecurefunc(button, "SetEnabled", Learn)
	HookPointer(button)
	ns.WindowMetrics.Child(menu, button)
	ns.Style.KeepButtonFont(button, menu, STOCK_FONTS)
	return true
end

local function DressNew(button, menu)
	if not rows[button] then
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
		if rows[button] or Dress(button, menu) then
			HookPointer(button)
			ns.Style.KeepButtonFont(button, menu, STOCK_FONTS)
			local parts = rows[button].parts
			if FollowLabel(parts, button) or repaint then
				AtRest(parts, true)
			end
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

local function LeaveUndressedRows(menu)
	local pool = menu.buttonPool
	if type(pool) ~= "table" or type(pool.DoesObjectBelongToPool) ~= "function" then
		Kit.LogOnce("gameMenu.rows", "GameMenuFrame's button pool cannot name its rows; the text sweep and window spacing reach rows the skin has not dressed")
		return
	end
	ns.Style.SkipChildren(menu, function(child)
		return rows[child] == nil and pool:DoesObjectBelongToPool(child)
	end)
end

local function Apply()
	local menu = GameMenuFrame
	if not Kit.Have(menu, "GameMenuFrame") then
		return false
	end
	ns.Style.Own(menu, ACTIVE, STOCK_FONTS)
	LeaveUndressedRows(menu)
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
		for _, row in pairs(rows) do
			AtRest(row.parts)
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
