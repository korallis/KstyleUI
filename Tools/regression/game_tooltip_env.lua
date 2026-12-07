-- game_tooltip_env.lua: GameTooltip and Blizzard's default tooltip anchor as Forever has them, shared by the envs whose
-- frames open GameTooltip on hover: unit frames, group frames and action bar buttons and flyouts.
--
--   local GT = dofile("Tools/regression/game_tooltip_env.lua")
--   GT.Install(env)                   GameTooltip, both default containers and GameTooltip_SetDefaultAnchor
--   GT.Shown(tooltip) -> shown        { owner, unit, lines, anchor } while the tooltip shows, nil while it is closed
--   GT.WithoutEach(env, methods, fn)  takes each need away in turn, calls fn(label), puts it back
--   GT.Logged(env, label) -> boolean  KstyleUI logged that label is missing
--   GT.CheckSkips(env, K, methods, hover)  each need missing skips the tooltip and nothing else
--
-- GameTooltip_SetDefaultAnchor follows Blizzard_SharedXML/SharedTooltipTemplates.lua:87-114 at wow-ui-source 9dc84f0 line
-- for line: SetOwner, SharedTooltipDefaultContainer's first point, then GameTooltipDefaultContainer's, the Edit Mode
-- frame Forever has (Blizzard_GameTooltip/Mainline/GameTooltip.xml:242), the nearest corner, then SetPoint. With one of
-- them taken away it raises the error Blizzard's helper raises, so a hover path that trusts it fails here as in game.
-- Both containers sit where the XML puts them, at BOTTOMRIGHT -9, 85.
--
-- GameTooltip is a stub frame, as the client's is, so other modules can parent to it and skin it. It keeps its owner,
-- its unit and its lines. SetOwner clears and closes it. SetUnit writes UnitName(unit), shows it and answers whether
-- there is such a unit; the other Set methods write their call as the line ("SetAction:1") and show it, as the
-- client's Set methods do. Hide and FadeOut close it and drop the owner; Show, IsShown, SetPoint and GetPoint are the
-- stub frame's own.
local GT = {}

local function container(env, name)
	local frame = env.CreateFrame("Frame", name, env.UIParent)
	frame:SetPoint("BOTTOMRIGHT", env.UIParent, "BOTTOMRIGHT", -9, 85)
	frame:Hide()
	return frame
end

local function installTooltip(env)
	local tip = env.CreateFrame("GameTooltip", "GameTooltip", env.UIParent)
	local show, hide = tip.Show, tip.Hide
	hide(tip)
	tip._lines = {}
	local function fill(self, line)
		self._lines = { line }
		show(self)
	end
	function tip:SetOwner(owner, anchor)
		self._owner, self._anchor, self._unit, self._lines = owner, anchor, nil, {}
		hide(self)
	end
	function tip:GetOwner()
		return self._owner
	end
	function tip:IsOwned(frame)
		return self._owner ~= nil and self._owner == frame
	end
	function tip:SetUnit(unit)
		local name = env.UnitName and env.UnitName(unit)
		if name == nil then
			return false
		end
		self._unit = unit
		fill(self, name)
		return true
	end
	for _, method in ipairs({ "SetAction", "SetPetAction", "SetShapeshift", "SetSpellByID", "SetItemByID" }) do
		tip[method] = function(self, id)
			fill(self, method .. ":" .. tostring(id))
		end
	end
	function tip:SetInventoryItem(unit, slot)
		fill(self, "SetInventoryItem:" .. unit .. ":" .. slot)
	end
	function tip:AddLine(text)
		self._lines[#self._lines + 1] = text
	end
	function tip:Hide()
		self._owner = nil
		hide(self)
	end
	function tip:FadeOut()
		self._owner = nil
		hide(self)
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
	if not rawget(tooltip, "_shown") then
		return nil
	end
	local lines = {}
	for i, line in ipairs(tooltip._lines) do
		lines[i] = line
	end
	local points = tooltip._points
	local point = points[#points]
	return { owner = tooltip._owner, unit = tooltip._unit, lines = lines, anchor = point and point[2] }
end

-- Each need is taken away on its own and named as KstyleUI.Safe.DefaultTooltip logs it: what Blizzard's helper needs,
-- then each GameTooltip method in methods, the ones the hover path itself calls. A need is replaced with false, not
-- nil, so a frame method the stub frame would otherwise answer is gone too.
function GT.WithoutEach(env, methods, visit)
	local tip = env.GameTooltip
	local needs = {
		{ env, "GameTooltip_SetDefaultAnchor", "GameTooltip_SetDefaultAnchor" },
		{ env, "SharedTooltipDefaultContainer", "SharedTooltipDefaultContainer" },
		{ env.SharedTooltipDefaultContainer, "GetPoint", "SharedTooltipDefaultContainer:GetPoint" },
		{ env.GameTooltipDefaultContainer, "GetPoint", "GameTooltipDefaultContainer:GetPoint" },
		{ env, "GameTooltip", "GameTooltip" },
		{ tip, "SetOwner", "GameTooltip:SetOwner" },
		{ tip, "SetPoint", "GameTooltip:SetPoint" },
	}
	for _, method in ipairs(methods) do
		needs[#needs + 1] = { tip, method, "GameTooltip:" .. method }
	end
	for _, need in ipairs(needs) do
		local holder, key, label = need[1], need[2], need[3]
		local kept = rawget(holder, key)
		rawset(holder, key, false)
		visit(label)
		rawset(holder, key, kept)
	end
end

-- CheckSkips(env, K, methods, hover) takes each need away in turn, the hover path's own GameTooltip methods included, and
-- checks it skips the tooltip and nothing else: hover.enter, hover.held (what happens while the pointer stays, when
-- given) and hover.leave raise no Lua error, no tooltip shows after any of them, hover.lit() (when given) reads true
-- while hovered and false after leaving, and KstyleUI logged the missing need. hover.name names the path in failures.
function GT.CheckSkips(env, K, methods, hover)
	local tip = env.GameTooltip
	GT.WithoutEach(env, methods, function(label)
		local where = hover.name .. ", " .. label .. " missing"
		local function closed(step)
			assert(GT.Shown(tip) == nil, where .. ": a tooltip is left open after " .. step)
		end
		hover.enter()
		assert(not hover.lit or hover.lit(), where .. ": hovering still lights the frame")
		closed("hovering")
		if hover.held then
			hover.held()
			closed("the pointer stayed")
		end
		hover.leave()
		assert(not hover.lit or not hover.lit(), where .. ": leaving clears the highlight")
		closed("leaving")
		assert(GT.Logged(env, label), where .. ": KstyleUI logs the skipped tooltip")
		assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
		assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
	end)
end

function GT.Logged(env, label)
	local message = label .. " is missing"
	for _, entry in ipairs(env.KstyleUIDB and env.KstyleUIDB.devlog or {}) do
		if entry.module == "Safe" and entry.message:sub(1, #message) == message then
			return true
		end
	end
	return false
end

return GT
