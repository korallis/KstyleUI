-- Row.lua: what one aura row's engine shows and how it lays the row out: the row's context from its settings (element sizes, gaps, the timer and count text, the timer's formatter, the dispel colour and type icon), the engine group's filter and candidates (the Cooldown Manager's tracked buffs left out through the engine's spell filter, timed auras only, the spell lists), its sort and flow layout, the weapon enchantment places and the capacity they leave, and a "+N" tile the size of the others over the last cell, counted by the engine's own layout (so it stays true in combat); the engine takes all of it at any time, so none of it waits for the aura-secrecy gate.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Overflow = Widgets.Overflow
local Model, Button, Tracked = ns.Model, ns.Button, ns.Tracked
local concat, min = table.concat, math.min

local Row = {}
ns.Row = Row

local MODULE = Model.MODULE
local UNIT = "player"
local CHIP_LEVEL = 4
local TILE_EDGE = "black"
local EDGE_TOKENS = { buffs = "edgeInner", debuffs = "hostile" }
local KIND = Model.KIND

local logged = {}

local function LogOnce(key, message)
	if not logged[key] then
		logged[key] = true
		K.DevTest.Log(MODULE, message)
	end
end

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

local function Units(base)
	local units = {}
	for key, seconds in pairs({ s = 2, m = 120, h = 7200, d = 172800 }) do
		local ok, text = pcall(base.Format, base, seconds)
		if not ok or type(text) ~= "string" or IsSecret(text) then
			return nil
		end
		local unit, hits = text:gsub("%%", "%%%%"):gsub("2", "%%d", 1)
		if hits ~= 1 then
			return nil
		end
		units[key] = unit
	end
	return units
end

local rules = {}

function Row.RuleFormatter(timer)
	if Model.PlainTimer(timer) then
		return nil
	end
	local endings = K.Appearance.Get("auraEndings")
	local key = concat({ timer.format, tostring(timer.seconds), timer.precise, tostring(endings) }, ":")
	if rules[key] == nil then
		local util, R, base = C_StringUtil, Enum and Enum.NumericRuleFormatRounding, Widgets.Duration.Formatter("short")
		local units = util and type(util.CreateNumericRuleFormatter) == "function" and R and base and Units(base)
		local ok, formatter = pcall(function()
			local f = util.CreateNumericRuleFormatter()
			f:SetBreakpoints(Model.Breakpoints(timer, units, R, endings))
			return f
		end)
		rules[key] = units and ok and formatter or false
		if not rules[key] then
			LogOnce("rules", "C_StringUtil.CreateNumericRuleFormatter is missing or refused the timer rules; timers keep the plain format")
		end
	end
	return rules[key] or nil
end

local function Formatter(timer)
	local custom = Row.RuleFormatter(timer)
	if custom then
		return custom
	end
	local timerFormat, endings = timer.format, K.Appearance.Get("auraEndings")
	if timerFormat == "short" and not endings then
		return nil
	end
	local formatter = Widgets.Duration.Formatter(timerFormat, endings)
	if formatter then
		LogOnce("formatter:" .. timerFormat, "the " .. timerFormat .. " timer format uses the kit's seconds formatter")
	else
		LogOnce("formatter:" .. timerFormat, "C_StringUtil.CreateSecondsFormatter is missing or failed; timers use the engine's default format")
	end
	return formatter
end

local MISSING_STYLE = {
	PreserveAsset = { "dispel", "Enum.CustomAuraButtonDispelTypeTextureStyle is missing; debuffs show no dispel colour" },
	Icon = { "type-icon", "Enum.CustomAuraButtonDispelTypeTextureStyle.Icon is missing; debuffs show no type icon" },
}

local function DispelOptions(style, withoutType)
	local styles = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
	if not (styles and styles[style]) then
		LogOnce(MISSING_STYLE[style][1], MISSING_STYLE[style][2])
		return nil
	end
	return { style = styles[style], showWhenHarmful = true, showWithoutDispelType = withoutType }
end

local function EdgeColor()
	local r, g, b = Tokens.Color(TILE_EDGE)
	return { r, g, b, 1 }
end

local function TimerReach(desc, group, timer, snap)
	if timer.format == "none" then
		return 0
	end
	local text = desc.measure
	if not text then
		text = Widgets.FontString(desc.host, "OVERLAY")
		text:Hide()
		desc.measure = text
	end
	Button.StyleText(text, timer, "timerText", "timer")
	local asked, drawn = snap(timer.size), Widgets.FontSize(text, timer.size)
	if drawn <= asked then
		return 0
	end
	local rule, wide = Row.RuleFormatter(timer), 0
	for _, seconds in ipairs(Model.TimerSamples(timer)) do
		local ok, label
		if rule then
			ok, label = pcall(rule.FormatNumber, rule, seconds)
		else
			ok, label = true, Model.FormatTime(seconds, timer.format)
		end
		if ok and type(label) == "string" and not IsSecret(label) then
			text:SetText(label)
			wide = math.max(wide, Widgets.TextWidth(text, 0))
		end
	end
	return Model.TimerReach(group, wide, asked, drawn, snap)
end

local function Context(desc)
	local settings = K.Store.Module(MODULE)
	local group, count = Model.Group(settings, desc.name), Model.Count(settings)
	local timer = Model.RowTimer(group, Model.Timer(settings))
	local textScale = Model.TextScale()
	timer.size, count.size = timer.size * textScale, count.size * textScale
	local host = desc.host
	local function snap(units)
		return Widgets.Snap(host, units)
	end
	timer.reach = TimerReach(desc, group, timer, snap)
	local ctx = {
		group = group,
		timer = timer,
		count = count,
		iconZoom = Model.IconZoom(settings),
		icon = snap(group.iconSize),
		lineSize = Model.LineSize(group, timer, snap),
		edge = EdgeColor(),
		timerOptions = { textFormatter = Formatter(timer), textColor = Widgets.Duration.ExpiringColor(timer.expiring, timer.color) },
		dispelOptions = group.dispel and DispelOptions("PreserveAsset", true) or nil,
		typeIconOptions = group.typeIcon and group.typeIcon ~= "none" and DispelOptions("Icon") or nil,
		hiddenAlpha = Model.HiddenAlpha(settings),
	}
	ctx.width, ctx.height = Model.ElementSize(group, timer, snap)
	ctx.spacing, ctx.rowSpacing = Model.Gaps(group, timer, snap)
	ctx.foot = ctx.height - ctx.icon
	ctx.footWidth, ctx.footHeight = Model.Footprint(group, timer, snap)
	return ctx
end

local function GroupLayout(ctx)
	return {
		elementSpacing = ctx.spacing,
		lineSpacing = ctx.rowSpacing,
		groupSpacing = ctx.spacing,
		groupLineSpacing = ctx.rowSpacing,
		elementWidth = ctx.width,
		elementHeight = ctx.height,
	}
end

local function Filter(desc)
	local filter = K.Options.AuraFilterString(K.Store.Module(MODULE)[desc.name], Model.FILTERS[desc.name])
	local token = Model.SHOW_TOKENS[desc.ctx.group.show]
	if not token then
		return filter
	end
	local util = AuraUtil
	local ok, valid = false, false
	if type(util) == "table" and type(util.IsValidFilterString) == "function" then
		ok, valid = pcall(util.IsValidFilterString, filter .. "|" .. token)
	end
	if ok and not IsSecret(valid) and valid == true then
		return filter .. "|" .. token
	end
	LogOnce("show:" .. token, "the " .. token .. " aura filter cannot be checked on this client; the " .. desc.name .. " row shows every aura")
	return filter
end

local TIMED = 2147483647

local function Key(read)
	if not read[1] then
		return read[2]
	end
	local ids = {}
	for id in pairs(read[1]) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

local function Candidates(desc, read)
	local group, base = desc.ctx.group, nil
	desc.tracked = false
	if group.tracked == "cdm" then
		read = read or { Tracked.Set() }
		desc.tracked = Key(read)
		local set, why = read[1], read[2]
		if set then
			base = { excludeSpellIDs = set }
		else
			LogOnce("tracked:" .. tostring(why), "the buff row shows every buff: " .. tostring(why))
		end
	end
	if group.timed then
		base = base or {}
		base.maxDuration = TIMED
	end
	if KIND[desc.name] == "buffs" then
		base = K.Options.AuraCandidates(K.Store.Module(MODULE)[desc.name] or {}, base)
	end
	return base
end

local function EnchantLayout(ctx)
	local layout = GroupLayout(ctx)
	local placement = CustomAuraContainerItemEnchantmentPlacement
	if type(placement) == "table" then
		layout.placement = placement.BeforeAuraGroups
	end
	return layout
end

local function SortEnums(group)
	local methods, directions = AuraContainerSortMethod, AuraContainerSortDirection
	if type(methods) ~= "table" or type(directions) ~= "table" then
		LogOnce("sort", "AuraContainerSortMethod is missing; auras keep the engine's order")
		return nil, nil
	end
	local method, direction = Model.Sort(group.sort, group.reverse)
	return methods[method] or methods.Default, directions[direction] or directions.Normal
end

local function EnchantSlots(desc)
	local group = desc.ctx.group
	if not group.enchants then
		return 0
	end
	return min(#desc.enchants, Model.Capacity(group, 0))
end

local function ActiveEnchants(desc)
	local slots = EnchantSlots(desc)
	if slots == 0 then
		return 0
	end
	local api = C_PaperDollInfo
	if not (api and type(api.GetTemporaryEnchantmentInfo) == "function") then
		return 0
	end
	local n = 0
	for i = 1, slots do
		local enchant = desc.enchants[i]
		if type(enchant.inventory) == "number" then
			local ok, info = pcall(api.GetTemporaryEnchantmentInfo, enchant.inventory)
			if ok and (IsSecret(info) or info ~= nil) then
				n = n + 1
			end
		end
	end
	return n
end

local function Capacity(desc)
	return Model.Capacity(desc.ctx.group, ActiveEnchants(desc))
end

local function ChipStyle(ctx)
	return function(text)
		Button.StyleText(text, ctx.count, nil, nil, false)
		text:SetJustifyH("CENTER")
		text:SetJustifyV("MIDDLE")
	end
end

local function ApplyChip(desc)
	local chip = desc.chip
	if not chip then
		return
	end
	local ctx, host = desc.ctx, desc.host
	local corner = Model.LastCell(ctx.group.growth)
	Overflow.Apply(chip, {
		enabled = true,
		groups = { { filter = desc.filter, candidates = desc.candidates, cap = desc.capacity, labels = Model.LABELS[desc.name] } },
		cap = desc.capacity, cell = ctx.icon, width = ctx.icon,
		point = corner, rel = host, relPoint = corner, x = 0, y = corner:find("BOTTOM", 1, true) and ctx.foot or 0,
		level = host:GetFrameLevel() + CHIP_LEVEL, style = ChipStyle(ctx),
		accent = function()
			return Tokens.Color(EDGE_TOKENS[KIND[desc.name]])
		end,
	})
end

local function ApplyCapacity(desc, capacity)
	desc.capacity = capacity
	desc.container:SetAuraGroupMaxFrameCount(desc.name, capacity)
	ApplyChip(desc)
end

local function ApplyGroup(desc, read)
	local ctx, container, key = desc.ctx, desc.container, desc.name
	local method, direction = SortEnums(ctx.group)
	container:SetAuraGroupLayout(key, GroupLayout(ctx))
	if method ~= nil and direction ~= nil then
		container:SetAuraGroupSortMethod(key, method, direction)
	end
	desc.filter, desc.candidates = Filter(desc), Candidates(desc, read)
	container:SetAuraGroupFilterString(key, desc.filter)
	if type(container.SetAuraGroupCandidateFilters) == "function" then
		container:SetAuraGroupCandidateFilters(key, desc.candidates)
	end
	ApplyCapacity(desc, Capacity(desc))
end

local function NewChip(desc)
	local capacity = Capacity(desc)
	local spec = { filter = Filter(desc), candidates = Candidates(desc), cap = capacity, labels = Model.LABELS[desc.name] }
	local chip, why = Overflow.New(desc.host, UNIT, { spec }, capacity)
	if not chip then
		LogOnce("chip", "the " .. desc.name .. " row has no counting container (" .. tostring(why) .. "); a full row shows no +N")
	end
	return chip
end

local function ApplyContainer(desc)
	local ctx, container = desc.ctx, desc.container
	local anchor, horizontal, vertical = Model.Growth(ctx.group.growth)
	local directions = AnchorUtil.FlowDirection
	container:SetFlowLayoutAnchorPoint(anchor)
	container:SetFlowLayoutGrowthDirection(directions[horizontal], directions[vertical])
	container:SetFlowLayoutMaximumLineSize(ctx.lineSize)
	container:ClearAllPoints()
	local hang = Model.Hang(ctx.group.growth)
	container:SetPoint(hang, desc.host, hang, 0, 0)
	ApplyGroup(desc)
	local slots = EnchantSlots(desc)
	for i, enchant in ipairs(desc.enchants) do
		container:SetItemEnchantmentEnabled(enchant.slot, i <= slots)
	end
	if #desc.enchants > 0 then
		container:SetItemEnchantmentLayout(EnchantLayout(ctx))
	end
end

function Row.AddGroup(desc, initializeFrame)
	local container = desc.container
	container:SetUnit(UNIT)
	local method, direction = SortEnums(desc.ctx.group)
	return pcall(container.AddAuraGroup, container, desc.name, Filter(desc), {
		maxFrameCount = Model.Capacity(desc.ctx.group, 0),
		sortMethod = method,
		sortDirection = direction,
		layout = GroupLayout(desc.ctx),
		candidateFilters = Candidates(desc),
		initializeFrame = initializeFrame,
	})
end

function Row.Recount(desc)
	local capacity = Capacity(desc)
	if capacity ~= desc.capacity then
		K.Call(ApplyCapacity, desc, capacity)
	end
end

Row.Context = Context
Row.TrackedKey = Key
Row.EnchantSlots = EnchantSlots
Row.ApplyGroup = ApplyGroup
Row.NewChip = NewChip
Row.ApplyContainer = ApplyContainer
