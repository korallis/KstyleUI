-- unit_tooltip_staging.lua: staging's unit frame tooltip handlers, copied verbatim from KstyleUI 8c8c2f85
-- (KstyleUI_UnitFrames/Frames.lua lines 239-264, and the statements at lines 1019, 1157 and 1162), as the reference the
-- unit frame tooltip tests hold the unit frames to (DC-20261207-14).
--
--   local Staging = dofile("Tools/regression/unit_tooltip_staging.lua")
--   Staging.HANDLERS                 lines 239-264, as text
--   local s = Staging.New(env, ns)   an env from unitframes_env.lua's U.New
--   s.Frame(unit) -> frame           a frame of Blizzard's own for the unit, made on first use, with a view as staging's
--                                    buttons had
--   s.Enter(frame), s.Leave(frame)   staging's OnEnter and OnLeave, which its buttons hooked
--   s.Setting()                      staging's settings callback after unitTooltip changes (line 1019)
--   s.CombatStart(), s.CombatEnd()   staging's PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED handlers (1157, 1162)
--   Staging.NAMES                    the 20 names staging's tooltip path or the unit frames' reach: globals, a
--                                    method as "GameTooltip:Show" or "GREEN_FONT_COLOR:GetRGB"
--   Staging.STRINGS[name]            true for a name that is a string, which a test takes away by removing it, where
--                                    it writes false over a function or an object
--   Staging.Field(env, tooltip, name) -> owner, key   where the name lives: the tooltip for a "GameTooltip:" method,
--                                    the env's object for another method, the env for a global
--
-- The handlers run with Settings as the module's settings and every other name read from env when they run, so a name a
-- test takes away is missing for staging's code as it is for the unit frames. One name is not staging's: Frames.Edge,
-- the hover highlight, which here sets view.lit from view.hovered, as the real one shows the frame's edge while the
-- pointer is on it. test-unitframes-tooltip-missing-names.lua checks that the unit frames' OnEnter and OnLeave are still
-- these lines, word for word.
local Staging = {}

Staging.NAMES = { "GameTooltip_SetDefaultAnchor", "GameTooltip", "UnitFrame_OnEnter", "UnitFrame_OnLeave",
	"UnitFrame_UpdateTooltip", "GameTooltip_AddBlankLineToTooltip", "GameTooltip_AddBlankLinesToTooltip",
	"GameTooltip_AddInstructionLine", "GameTooltip_AddColoredLine", "GREEN_FONT_COLOR", "UNIT_POPUP_RIGHT_CLICK",
	"GREEN_FONT_COLOR:GetRGB", "GameTooltip:SetUnit", "GameTooltip:Show", "GameTooltip:GetOwner", "GameTooltip:FadeOut",
	"GameTooltip:SetOwner", "GameTooltip:Hide", "GameTooltip:ClearLines", "GameTooltip:AddLine" }
Staging.STRINGS = { UNIT_POPUP_RIGHT_CLICK = true }

function Staging.Field(env, tooltip, name)
	local owner, key = name:match("^(.-):([%a_]+)$")
	if owner == "GameTooltip" then
		return tooltip, key
	elseif owner then
		return env[owner], key
	end
	return env, name
end

Staging.HANDLERS = [==[
local hovered
local function Tooltip(button, combat)
	local mode = Settings.Module().unitTooltip
	local show = mode == "always" or mode == "noCombat" and not combat
	if show ~= button.tip then
		button.tip = show
		local fn = show and UnitFrame_OnEnter or UnitFrame_OnLeave
		if fn then fn(button) end
	end
end

local function OnEnter(button)
	hovered, button.tip = button, false
	Tooltip(button, InCombatLockdown())
	button.view.hovered = true
	Frames.Edge(button.view)
end

local function OnLeave(button)
	if UnitFrame_OnLeave then
		UnitFrame_OnLeave(button)
	end
	hovered, button.tip = nil, nil
	button.view.hovered = false
	Frames.Edge(button.view)
end
]==]

local GLUE = [==[
return {
	Enter = OnEnter,
	Leave = OnLeave,
	Setting = function()
		if hovered then Tooltip(hovered, InCombatLockdown()) end
	end,
	CombatStart = function()
		if hovered then Tooltip(hovered, true) end
	end,
	CombatEnd = function()
		if hovered then Tooltip(hovered, false) end
	end,
}
]==]

function Staging.New(env, ns)
	local chunk = assert(loadstring(Staging.HANDLERS .. GLUE, "=staging Frames.lua:239-264"))
	local Frames = {
		Edge = function(view)
			view.lit = view.hovered
		end,
	}
	setfenv(chunk, setmetatable({ Settings = ns.Settings, Frames = Frames }, { __index = env }))
	local handlers = chunk()
	local frames = {}
	local s = {}
	function s.Frame(unit)
		local frame = frames[unit]
		if not frame then
			frame = env.CreateFrame("Button", nil, env.UIParent)
			frame.unit, frame.view = unit, {}
			frames[unit] = frame
		end
		return frame
	end
	s.Enter, s.Leave = handlers.Enter, handlers.Leave
	s.Setting, s.CombatStart, s.CombatEnd = handlers.Setting, handlers.CombatStart, handlers.CombatEnd
	return s
end

return Staging
