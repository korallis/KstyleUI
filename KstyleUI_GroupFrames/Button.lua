-- Button.lua: dresses each secure unit button a header makes: a plain content frame with the look, hooks that follow the unit, hover and the unit tooltip.
local _, ns = ...

local K = KstyleUI
local Style, Unit, Settings = ns.Style, ns.Unit, ns.Settings
local L, Tokens = K.L, K.Tokens

local Button = {}
ns.Button = Button

local contents = setmetatable({}, { __mode = "k" })

function Button.Content(button)
	return contents[button]
end

local function OnAttributeChanged(button, name, value)
	if name == "unit" then
		local f = contents[button]
		if f then
			Unit.Set(f, value)
		end
	end
end

local function OnShow(button)
	local f = contents[button]
	if f and f.unit and Unit.running then
		Unit.Refresh(f)
	end
	Style.LiveRulesMayChange()
end

local issecretvalue = issecretvalue or function()
	return false
end

local function ClickSpellsBound()
	local api = C_ClickBindings
	local kinds = Enum and Enum.ClickBindingType
	if not (api and type(api.GetProfileInfo) == "function" and kinds) then
		return nil
	end
	local ok, list = pcall(api.GetProfileInfo)
	if not ok or type(list) ~= "table" then
		return nil
	end
	for _, info in ipairs(list) do
		local kind = type(info) == "table" and info.type
		if not issecretvalue(kind) and (kind == kinds.Spell or kind == kinds.Macro or kind == kinds.PetAction) then
			return true
		end
	end
	return false
end
Button.ClickSpellsBound = ClickSpellsBound

local function ClickHint(tooltip)
	if not Settings.current.clickCast.hint or InCombatLockdown() or ClickSpellsBound() ~= false then
		return
	end
	local r, g, b = Tokens.Color("text")
	local path = K.Locale.Path(GAMEMENU_OPTIONS, "Options", SETTING_GROUP_GAMEPLAY, "Gameplay", SETTINGS_KEYBINDINGS_LABEL, "Keybindings", CLICK_BIND_MODE, "Click Casting")
	tooltip:AddLine(L["Bind spells to clicks on these frames in %s."]:format(path), r, g, b, true)
end

local function Calm(fn, ...)
	if type(fn) ~= "function" then
		return false
	end
	local value = fn(...)
	return not issecretvalue(value) and value == false
end

local function TooltipAllowed()
	local mode = Settings.current.tooltip.mode
	if mode == "COMBAT" then
		return Calm(UnitAffectingCombat, "player")
	elseif mode == "BOSS" then
		return Calm(C_InstanceEncounter and C_InstanceEncounter.IsEncounterInProgress)
	end
	return mode ~= "NEVER"
end

local function HideOwned(button)
	local tooltip = GameTooltip
	if tooltip and tooltip.IsOwned and tooltip:IsOwned(button) then
		tooltip:Hide()
	end
end

local held
local STARTS = { PLAYER_REGEN_DISABLED = "COMBAT", ENCOUNTER_START = "BOSS" }
function Button.Starting(event)
	if held and STARTS[event] == Settings.current.tooltip.mode then
		HideOwned(held)
	end
end

local function OnEnter(button)
	local f = contents[button]
	if not f then
		return
	end
	Style.SetHovered(f, true)
	local tooltip = GameTooltip
	if f.unit and tooltip and GameTooltip_SetDefaultAnchor and tooltip.SetUnit and TooltipAllowed() then
		GameTooltip_SetDefaultAnchor(tooltip, button)
		tooltip:SetUnit(f.unit)
		ClickHint(tooltip)
		tooltip:Show()
		held = button
	end
end

local function OnLeave(button)
	local f = contents[button]
	if not f then
		return
	end
	Style.SetHovered(f, false)
	HideOwned(button)
end

local function Clicks(button)
	button:RegisterForClicks("AnyUp")
end

function Button.Adopt(button, kind)
	local f = contents[button]
	if f then
		return f
	end
	f = CreateFrame("Frame", nil, button)
	f:SetAllPoints(button)
	Style.Build(f, kind)
	for _, hook in ipairs(Button.built) do
		hook(f)
	end
	f:SetScript("OnEvent", Unit.OnEvent)
	contents[button] = f
	f.owner = button
	Unit.Track(f)
	button:HookScript("OnAttributeChanged", OnAttributeChanged)
	button:HookScript("OnShow", OnShow)
	button:HookScript("OnHide", Style.LiveRulesMayChange)
	button:HookScript("OnEnter", OnEnter)
	button:HookScript("OnLeave", OnLeave)
	if InCombatLockdown() then
		K.Combat.Queue(function()
			Clicks(button)
		end)
	else
		Clicks(button)
	end
	Style.Apply(f)
	local unit = button:GetAttribute("unit")
	if unit then
		Unit.Set(f, unit)
	end
	return f
end

Button.built = {}
