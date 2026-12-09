-- aura_fixture_engine.lua: native aura filtering, sorting, binding (a timer formats with its textFormatter and takes its textColor step curve's colour), dispel edges (aura.dispel, aura.stealable) and the engine's flow layout of the filled buttons only (aura_flow.lua) at the test boundary; fixtures stay outside addon Lua.
local Flow = dofile("Tools/regression/aura_flow.lua")
local Engine = {}
local GAME = { Magic = { 0.2, 0.6, 1 }, Curse = { 0.6, 0, 1 }, Disease = { 0.6, 0.4, 0 }, Poison = { 0, 0.6, 0 }, Bleed = { 0.8, 0.1, 0.1 } }
-- CustomAsset textures stay white unless a custom colour map tints them (Blizzard_CustomAuraButton.lua, ApplyDispelTypeTextureStyle).
local WHITE = { 1, 1, 1 }

local function Matches(aura, filter)
	for part in filter:gmatch("[^| ]+") do
		if part == "HARMFUL" and not aura.harmful or part == "HELPFUL" and aura.harmful
			or part == "PLAYER" and not aura.mine or part == "!PLAYER" and aura.mine then
			return false
		end
	end
	return true
end

function Engine.Refresh(env)
	if env._refreshingAuraFixtures then return end
	env._refreshingAuraFixtures = true
	local restricted = env._restricted
	env._restricted = false
	for _, container in ipairs(env._containers) do
		local unit = env._units[container._unit]
		local filled = {}
		for index, key in ipairs(container._order) do
			local group, matches = container._groups[key], {}
			if unit and container._enabled ~= false and group.enabled then
				local include = group.candidates and group.candidates.includeSpellIDs
				for _, aura in ipairs(unit.auras or {}) do
					if Matches(aura, group.filter) and not (include and not include[aura.id]) then matches[#matches + 1] = aura end
				end
			end
			local method = group.sort and group.sort[1] or group.options.sortMethod
			if method == env.AuraContainerSortMethod.ExpirationOnly or method == env.AuraContainerSortMethod.Expiration then
				table.sort(matches, function(a, b)
					if method == env.AuraContainerSortMethod.Expiration and a.mine ~= b.mine then return a.mine end
					if a.left ~= b.left then return a.left < b.left end
					return a.id < b.id
				end)
			end
			local count = math.min(#matches, group.max)
			container:_Acquire(key, count)
			group.assigned = {}
			local layout = group.layout
			local elements = {}
			if group.enabled then filled[#filled + 1] = { elements = elements, layout = layout, index = index } end
			for i, button in ipairs(group.buttons) do
				button:SetShown(i <= count)
				button:ClearAllPoints()
				if i <= count then
					local aura = matches[i]
					group.assigned[i] = aura.id
					elements[i] = button
					button:SetSize(layout.elementWidth, layout.elementHeight)
					local bindings = button._aura
					if bindings.SetIcon then bindings.SetIcon[1]:SetTexture(env.Secret(aura.icon)) end
					local timer = bindings.SetDurationText
					local f = timer and timer[2] and timer[2].textFormatter
					if timer then timer[1]:SetText(env.Secret(f and f:Format(aura.left) or aura.left .. "s")) end
					Engine.Ink(bindings, aura.left)
					if bindings.SetApplicationCount then bindings.SetApplicationCount[1]:SetText(env.Secret(aura.count or "")) end
					if bindings.SetDurationCooldown then bindings.SetDurationCooldown[1]:SetCooldown(env._time - 4, aura.left + 4) end
					if bindings.AddPandemicRegion then bindings.AddPandemicRegion[1]:SetShown(aura.pandemic == true) end
					local o = bindings.dispelOptions
					if o and (aura.dispel or bindings.dispelShown) then
						local show = aura.dispel ~= nil and (aura.harmful and o.showWhenHarmful or not aura.harmful and o.showWhenHelpful)
							and (o.stealableFilter == nil or aura.stealable) and true or false
						for _, texture in ipairs(bindings.dispel) do
							texture:SetShown(show)
							if show then texture:SetVertexColor(0.2, 0.6, 1) end
						end
						bindings.dispelShown = show
					end
				end
			end
		end
		local growth = container._growth or {}
		Flow.Apply(container, filled, { anchor = container._anchor, horizontal = growth[1], vertical = growth[2], lineSize = container._line })
		for _, slot in pairs(container._slots or {}) do
			local aura
			for _, each in ipairs(unit and container._enabled ~= false and slot.enabled and unit.auras or {}) do
				if each.dispel and Matches(each, slot.filter) then aura = aura or each end
			end
			slot.frame:SetShown(aura ~= nil)
			for _, texture in ipairs(aura and slot.frame._aura.dispel or {}) do
				local o = slot.frame._aura.dispelFor[texture]
				local c = o.customDispelColorMap and o.customDispelColorMap[aura.dispel]
				local asset = o.customDispelAssetMap and o.customDispelAssetMap[aura.dispel]
				if o.customDispelAssetMap then texture:SetTexture(asset and asset.asset) end
				texture:SetShown(true)
				local game = o.customDispelAssetMap and WHITE or GAME[aura.dispel] or GAME.Magic
				texture:SetVertexColor(c and c.r or game[1], c and c.g or game[2], c and c.b or game[3])
			end
		end
	end
	env._restricted = restricted
	env._refreshingAuraFixtures = false
end

-- Ink(bindings, seconds) colours a bound timer as the engine's step colour curve does at that many seconds left.
function Engine.Ink(bindings, seconds)
	local timer = bindings.SetDurationText
	local ink = timer and timer[2] and timer[2].textColor
	if not (ink and seconds) then return end
	local color
	for _, point in ipairs(ink.curve.points) do if seconds >= point[1] then color = point[2] end end
	timer[1]:SetTextColor(color.r, color.g, color.b)
end

function Engine.Install(env)
	local listener = env.CreateFrame("Frame")
	for _, event in ipairs({ "UNIT_AURA", "PLAYER_TARGET_CHANGED", "UNIT_HEALTH" }) do listener:RegisterEvent(event) end
	listener:SetScript("OnEvent", function() Engine.Refresh(env) end)
	Engine.Refresh(env)
end

return Engine
