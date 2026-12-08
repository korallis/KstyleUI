-- game_tooltip_env.lua: GameTooltip and Blizzard's default tooltip anchor as Forever has them, for envs whose frames
-- open GameTooltip on hover. The unit frames env uses it.
--
--   local GT = dofile("Tools/regression/game_tooltip_env.lua")
--   GT.Install(env)                GameTooltip, both default containers, GameTooltip_SetDefaultAnchor,
--                                  GameTooltip_AddColoredLine and the two font colours it uses
--   GT.Shown(tooltip) -> shown     { owner, unit, hideStatus, lines, anchor } while the tooltip shows, nil while closed
--   GT.Refuse(tooltip, refused)    makes C_RestrictedActions.CheckAllowProtectedFunctions refuse the tooltip, or not
--
-- GameTooltip_SetDefaultAnchor follows Blizzard_SharedXML/SharedTooltipTemplates.lua:87-114 at wow-ui-source 9dc84f0 line
-- for line: SetOwner, SharedTooltipDefaultContainer's first point, then GameTooltipDefaultContainer's, the Edit Mode
-- frame Forever has (Blizzard_GameTooltip/Mainline/GameTooltip.xml:242), the nearest corner, then SetPoint. With one of
-- them taken away it raises the error Blizzard's helper raises, so a hover path that trusts it fails here as in game.
-- Both containers sit where the XML puts them, at BOTTOMRIGHT -9, 85. GameTooltip_AddColoredLine follows
-- SharedTooltipTemplates.lua:166-171, and the colours are built as CreateColor builds them, with ColorMixin's GetRGB
-- copied onto each (Blizzard_SharedXMLBase/Color.lua:3-7, 23-25).
--
-- GameTooltip is a stub frame, as the client's is, so other modules can parent to it and skin it. It keeps its owner,
-- its unit and its lines. SetUnit is Lua in the client: Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua puts it on
-- the tooltip through AddTooltipDataAccessorDelegate (:484-517, installed at :578-612), and the stand-in follows that
-- path through the tooltip's own fields as they are at the time of the call:
--   - the caller's permission, C_RestrictedActions.CheckAllowProtectedFunctions, taken when GT.Install runs as the file
--     takes it at load (:11); a refusal returns false and leaves the tooltip as it was;
--   - the secret-argument check (:457-472) through the env's issecretvalue, then the arguments through the global
--     mapvalues (:479-481), an engine function with no Lua definition, given here when the env has none;
--   - the secure delegate, then self:ProcessInfo (:241-243). Whether securecallfunction hands an error back to the
--     caller is not in the source; here it does;
--   - self.InternalProcessInfo (:245-306): no unit data, self:Hide() and false; unit data, self:ClearLines(), then
--     self:ProcessLines(), self:ProcessLineData and self:AddLineDataText for each line (:309-349), which write it through
--     GameTooltip_AddColoredLine with NORMAL_FONT_COLOR and self:AddLine, then self:NumLines(), then self:Show() and
--     true.
-- A test that takes a field away writes false on the tooltip, so SetUnit raises where the client's would. The unit
-- data is the unit's name from UnitName, one line, where the client asks C_TooltipInfo.GetUnit. Not modelled: the
-- tooltip pre- and post-calls of TooltipDataProcessor (:284, :298), the right-hand column (:345-346), and GameTooltip's
-- own scripts (OnShow, OnHide, OnTooltipCleared); see FU-DC14.
--
-- SetOwner, GetOwner, IsOwned, Hide, FadeOut, AddLine, ClearLines and NumLines are engine methods with no Lua
-- definition in wow-ui-source 9dc84f0: they live on the GameTooltip widget type, getmetatable(GameTooltip).__index, as
-- Blizzard's own code reaches a frame's methods there (Blizzard_AchievementUI/Cata/Blizzard_AchievementUI.lua:516). A
-- test that takes a method away writes false on the tooltip itself, which shadows the type's method for every caller
-- that indexes the tooltip, as it would in game. SetOwner closes the frame without going through its Lua Hide field.
-- GetOwner and IsOwned answer from the owner. Hide and FadeOut close it at once and drop the owner; ClearLines empties
-- its lines and keeps it open with its owner; Show, IsShown, SetPoint and GetPoint are the stub frame's own.
local GT = {}

local function container(env, name)
	local frame = env.CreateFrame("Frame", name, env.UIParent)
	frame:SetPoint("BOTTOMRIGHT", env.UIParent, "BOTTOMRIGHT", -9, 85)
	frame:Hide()
	return frame
end

local refused = setmetatable({}, { __mode = "k" })

local function Color(r, g, b)
	return { r = r, g = g, b = b, GetRGB = function(self) return self.r, self.g, self.b end }
end

local function installTooltip(env)
	local tip = env.CreateFrame("GameTooltip", "GameTooltip", env.UIParent)
	local frameMeta = getmetatable(tip)
	local hide = tip.Hide
	hide(tip)
	tip._lines = {}
	local methods = setmetatable({}, { __index = function(_, key) return frameMeta.__index(tip, key) end })
	function methods:SetOwner(owner, anchor)
		self._owner, self._anchor, self._unit, self._hideStatus, self._lines = owner, anchor, nil, nil, {}
		hide(self)
	end
	function methods:GetOwner()
		return self._owner
	end
	function methods:IsOwned(frame)
		return self._owner ~= nil and self._owner == frame
	end
	function methods:AddLine(text)
		self._lines[#self._lines + 1] = text
	end
	function methods:ClearLines()
		self._lines = {}
	end
	function methods:NumLines()
		return #self._lines
	end
	function methods:Hide()
		self._owner = nil
		hide(self)
	end
	function methods:FadeOut()
		self._owner = nil
		hide(self)
	end
	setmetatable(tip, { __index = methods })

	env.C_RestrictedActions = env.C_RestrictedActions or {}
	env.C_RestrictedActions.CheckAllowProtectedFunctions = env.C_RestrictedActions.CheckAllowProtectedFunctions
		or function(object) return not refused[object] end
	local CheckAllowProtectedFunctions = env.C_RestrictedActions.CheckAllowProtectedFunctions
	local function canaccessallvalues(...)
		for i = 1, select("#", ...) do
			if env.issecretvalue and env.issecretvalue((select(i, ...))) then
				return false
			end
		end
		return true
	end
	if env.mapvalues == nil then
		function env.mapvalues(func, ...)
			local count, mapped = select("#", ...), {}
			for i = 1, count do
				mapped[i] = func((select(i, ...)))
			end
			return unpack(mapped, 1, count)
		end
	end
	local function GetUnit(unit, hideStatus)
		local name = env.UnitName and env.UnitName(unit)
		if name == nil then
			return nil
		end
		return { unit = unit, hideStatus = hideStatus, lines = { { leftText = name } } }
	end
	local function SanitizeTooltipDataArgument(value)
		if type(value) == "function" then
			return nil
		end
		return value
	end
	local function TooltipDataAccessorSecure(self, ...)
		return self:ProcessInfo({ getterName = "GetUnit", getterArgs = { n = select("#", ...), ... } })
	end
	function tip:SetUnit(...)
		if not CheckAllowProtectedFunctions(self) then
			return false
		end
		if not canaccessallvalues(...) then
			GetUnit(...)
		end
		return TooltipDataAccessorSecure(self, env.mapvalues(SanitizeTooltipDataArgument, ...))
	end
	function tip:ProcessInfo(info)
		return self.InternalProcessInfo(self, info)
	end
	function tip:InternalProcessInfo(info)
		if not info then
			return false
		end
		if not info.tooltipData then
			info.tooltipData = GetUnit(unpack(info.getterArgs, 1, info.getterArgs.n))
		end
		local tooltipData = info.tooltipData
		if not tooltipData then
			self:Hide()
			return false
		end
		self.infoList = {}
		self:ClearLines()
		self._unit, self._hideStatus = tooltipData.unit, tooltipData.hideStatus
		table.insert(self.infoList, info)
		self.processingInfo = info
		self:ProcessLines()
		self:Show()
		return true
	end
	function tip:ProcessLines()
		for _, lineData in ipairs(self.processingInfo.tooltipData.lines) do
			self:ProcessLineData(lineData)
		end
	end
	function tip:ProcessLineData(lineData)
		self:AddLineDataText(lineData)
		lineData.lineIndex = self:NumLines()
	end
	function tip:AddLineDataText(lineData)
		local leftColor = lineData.leftColor or env.NORMAL_FONT_COLOR
		env.GameTooltip_AddColoredLine(self, lineData.leftText, leftColor, lineData.wrapText or false, lineData.leftOffset)
	end
	env.GameTooltip = tip
end

function GT.Install(env)
	env.NORMAL_FONT_COLOR = env.NORMAL_FONT_COLOR or Color(1, 0.82, 0)
	env.GREEN_FONT_COLOR = env.GREEN_FONT_COLOR or Color(0.1, 1, 0.1)
	function env.GameTooltip_AddColoredLine(tooltip, text, color, wrap, leftOffset)
		local r, g, b = color:GetRGB()
		if wrap == nil then
			wrap = true
		end
		tooltip:AddLine(text, r, g, b, wrap, leftOffset)
	end
	installTooltip(env)
	env.SharedTooltipDefaultContainer = container(env, "SharedTooltipDefaultContainer")
	env.GameTooltipDefaultContainer = container(env, "GameTooltipDefaultContainer")
	function env.GameTooltip_SetDefaultAnchor(tooltip, parent)
		tooltip:SetOwner(parent, "ANCHOR_NONE")
		local point, _, _, offsetX, offsetY = env.SharedTooltipDefaultContainer:GetPoint(1)
		if env.GameTooltipDefaultContainer then
			point, _, _, offsetX, offsetY = env.GameTooltipDefaultContainer:GetPoint(1)
		end
		if not (point == "BOTTOMRIGHT" or point == "BOTTOMLEFT" or point == "TOPRIGHT" or point == "TOPLEFT") then
			if point == "TOP" or point == "BOTTOM" then
				point = offsetX > 0 and point .. "RIGHT" or point .. "LEFT"
			elseif point == "LEFT" or point == "RIGHT" then
				point = offsetY > 0 and "TOP" .. point or "BOTTOM" .. point
			else
				local topBottom = offsetY > 0 and "TOP" or "BOTTOM"
				local rightLeft = offsetX > 0 and "RIGHT" or "LEFT"
				point = topBottom .. rightLeft
			end
		end
		if env.GameTooltipDefaultContainer then
			tooltip:SetPoint(point, env.GameTooltipDefaultContainer)
		else
			tooltip:SetPoint(point, env.SharedTooltipDefaultContainer)
		end
	end
end

function GT.Refuse(tooltip, isRefused)
	refused[tooltip] = isRefused or nil
end

function GT.Shown(tooltip)
	if not tooltip._shown then
		return nil
	end
	local lines = {}
	for i, line in ipairs(tooltip._lines) do
		lines[i] = line
	end
	local points = tooltip._points
	local point = points[#points]
	return { owner = tooltip._owner, unit = tooltip._unit, hideStatus = tooltip._hideStatus, lines = lines,
		anchor = point and point[2] }
end

return GT
