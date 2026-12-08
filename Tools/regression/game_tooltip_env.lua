-- game_tooltip_env.lua: GameTooltip and Blizzard's default tooltip anchor as Forever has them, for envs whose frames
-- open GameTooltip on hover. The unit frames env uses it.
--
--   local GT = dofile("Tools/regression/game_tooltip_env.lua")
--   GT.Install(env)                GameTooltip, both default containers and GameTooltip_SetDefaultAnchor
--   GT.Shown(tooltip) -> shown     { owner, unit, hideStatus, lines, anchor } while the tooltip shows, nil while closed
--
-- GameTooltip_SetDefaultAnchor follows Blizzard_SharedXML/SharedTooltipTemplates.lua:87-114 at wow-ui-source 9dc84f0 line
-- for line: SetOwner, SharedTooltipDefaultContainer's first point, then GameTooltipDefaultContainer's, the Edit Mode
-- frame Forever has (Blizzard_GameTooltip/Mainline/GameTooltip.xml:242), the nearest corner, then SetPoint. With one of
-- them taken away it raises the error Blizzard's helper raises, so a hover path that trusts it fails here as in game.
-- Both containers sit where the XML puts them, at BOTTOMRIGHT -9, 85.
--
-- GameTooltip is a stub frame, as the client's is, so other modules can parent to it and skin it. It keeps its owner,
-- its unit and its lines. SetUnit is Lua in the client, a data accessor (TooltipDataHandler.lua:446-453, 582) that the
-- tooltip's mixin puts on the tooltip itself, and whose processor calls the tooltip's own Hide when there is no unit
-- data and its own Show when there is (Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:264-306). So the stand-in
-- calls self:Hide() and self:Show(), whatever they are at the time: a test that takes one away sees SetUnit raise, as
-- it does in game. It keeps the hideStatus argument Blizzard's unit frames pass (UnitFrame.lua:398). SetOwner,
-- GetOwner, IsOwned, Hide, FadeOut, AddLine and ClearLines are engine methods with no Lua definition in wow-ui-source
-- 9dc84f0: they live on the GameTooltip widget type, getmetatable(GameTooltip).__index, as Blizzard's own code reaches
-- a frame's methods there (Blizzard_AchievementUI/Cata/Blizzard_AchievementUI.lua:516). A test that takes a method away
-- writes false on the tooltip itself, which shadows the type's method for every caller that indexes the tooltip, as it
-- would in game. SetOwner closes the frame without going through its Lua Hide field. GetOwner and IsOwned answer from
-- the owner. Hide and FadeOut close it and drop the owner; ClearLines empties its lines and keeps it open with its
-- owner; Show, IsShown, SetPoint and GetPoint are the stub frame's own.
local GT = {}

local function container(env, name)
	local frame = env.CreateFrame("Frame", name, env.UIParent)
	frame:SetPoint("BOTTOMRIGHT", env.UIParent, "BOTTOMRIGHT", -9, 85)
	frame:Hide()
	return frame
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
	function methods:Hide()
		self._owner = nil
		hide(self)
	end
	function methods:FadeOut()
		self._owner = nil
		hide(self)
	end
	setmetatable(tip, { __index = methods })
	function tip:SetUnit(unit, hideStatus)
		local name = env.UnitName and env.UnitName(unit)
		if name == nil then
			self:Hide()
			return false
		end
		self._unit, self._hideStatus, self._lines = unit, hideStatus, { name }
		self:Show()
		return true
	end
	env.GameTooltip = tip
end

function GT.Install(env)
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
