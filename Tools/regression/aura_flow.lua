-- aura_flow.lua: lays a stand-in aura container's filled buttons out as the client's aura engine does, for the test envs
-- that stand in for Blizzard's AuraContainer (unitframes_env.lua, auras_env.lua). The engine places only the frames an
-- aura fills; an empty button keeps no anchor, so it has no rect and draws nothing, as in the game.
--
--   local Flow = dofile("Tools/regression/aura_flow.lua")
--   Flow.Apply(container, groups, flow)
--
-- groups lists the container's enabled aura groups, each { elements = { filled button, ... } in index order,
-- layout = the group's layout options or nil, index = its registration order }; flow is the container's flow layout,
-- { axis, anchor, horizontal, vertical, lineSize } with nil for the engine's default. Everything follows
-- Gethe/wow-ui-source at 9dc84f0, the build Tools/data/forever_api_contracts.json pins:
--   the defaults: Blizzard_AuraContainer/Blizzard_AuraContainerShared.lua:114-125 (horizontal, TOPLEFT, growing right
--     and down, no padding, no line limit);
--   the group order and options: Blizzard_AuraContainer/Blizzard_CustomAuraContainer.lua:675-753 (each enabled group's
--     frames by index, sorted by layoutIndex, else registration order, with its spacing, new-line and element sizes);
--   the element size, its anchor and the container's size: Blizzard_CustomAuraContainer.lua:789-800;
--   the pass itself: Blizzard_SharedXMLBase/AnchorUtil.lua:637-746 (AnchorUtil.ApplyFlowLayout).
local Flow = {}

local HORIZONTAL, VERTICAL = 0, 1
local RIGHT, DOWN = 1, -1

local function Order(groups)
	local sorted = {}
	for i, group in ipairs(groups) do sorted[i] = group end
	table.sort(sorted, function(a, b)
		local ia = a.layout and a.layout.layoutIndex or a.index or math.huge
		local ib = b.layout and b.layout.layoutIndex or b.index or math.huge
		if ia ~= ib then return ia < ib end
		return (a.index or math.huge) < (b.index or math.huge)
	end)
	return sorted
end

-- Apply(container, groups, flow) anchors each filled button to the container at the flow's anchor point, line by line,
-- and sizes the container to what it laid out, never under one unit.
function Flow.Apply(container, groups, flow)
	flow = flow or {}
	local anchor = flow.anchor or "TOPLEFT"
	local isVertical = flow.axis == VERTICAL
	local horizontal, vertical = flow.horizontal or RIGHT, flow.vertical or DOWN
	local primaryDirection = isVertical and vertical or horizontal
	local crossDirection = isVertical and horizontal or vertical
	local maximumLineSize = flow.lineSize or math.huge
	local cursorPrimary, cursorCross = 0, 0
	local lineIndex, linePrimarySize, lineCrossSize = 1, 0, 0
	local layoutPrimarySize, layoutCrossSize = 0, 0
	local placed = false
	local function NextLine(gap)
		cursorPrimary = 0
		cursorCross = cursorCross + (lineCrossSize + gap) * crossDirection
		lineIndex, linePrimarySize, lineCrossSize = lineIndex + 1, 0, 0
	end
	for _, group in ipairs(Order(groups)) do
		local options = group.layout or {}
		local elements = group.elements
		local elementSpacing, lineSpacing = options.elementSpacing or 0, options.lineSpacing or 0
		local groupSpacing = options.groupSpacing or 0
		local groupLineSpacing = options.groupLineSpacing or lineSpacing
		if placed and #elements > 0 then
			if options.forceNewLine then
				NextLine(groupLineSpacing)
			elseif groupSpacing > 0 then
				if linePrimarySize > 0 and linePrimarySize + groupSpacing > maximumLineSize then
					NextLine(groupLineSpacing)
				else
					cursorPrimary = cursorPrimary + groupSpacing * primaryDirection
					linePrimarySize = linePrimarySize + groupSpacing
				end
			end
		end
		for _, element in ipairs(elements) do
			local width, height = element:GetSize()
			width, height = options.elementWidth or width or 0, options.elementHeight or height or 0
			local primarySize = isVertical and height or width
			local crossSize = isVertical and width or height
			local nextLinePrimarySize = linePrimarySize > 0 and linePrimarySize + primarySize or primarySize
			if linePrimarySize > 0 and nextLinePrimarySize > maximumLineSize then
				NextLine(lineSpacing)
				nextLinePrimarySize = primarySize
			end
			local x = isVertical and cursorCross or cursorPrimary
			local y = isVertical and cursorPrimary or cursorCross
			element:ClearAllPoints()
			element:SetPoint(anchor, container, anchor, x, y)
			cursorPrimary = cursorPrimary + (primarySize + elementSpacing) * primaryDirection
			linePrimarySize = nextLinePrimarySize + elementSpacing
			lineCrossSize = math.max(lineCrossSize, crossSize)
			layoutPrimarySize = math.max(layoutPrimarySize, linePrimarySize - elementSpacing)
			layoutCrossSize = math.max(layoutCrossSize, math.abs(cursorCross) + crossSize)
			placed = true
		end
	end
	local width = isVertical and layoutCrossSize or layoutPrimarySize
	local height = isVertical and layoutPrimarySize or layoutCrossSize
	container:SetSize(math.max(width, 1), math.max(height, 1))
end

Flow.HORIZONTAL, Flow.VERTICAL = HORIZONTAL, VERTICAL
return Flow
