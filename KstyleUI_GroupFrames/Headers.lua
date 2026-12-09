-- Headers.lua: the secure group headers: one party header and eight raid headers in holder frames, their attributes from the settings, buttons made out of combat and visibility drivers.
local _, ns = ...

local K = KstyleUI
local Geometry, Style = ns.Geometry, ns.Style

local Headers = { raid = {}, holders = {}, cards = {}, built = false }
ns.Headers = Headers

local issecretvalue = ns.Unit.IsSecret

local RAID_GROUPS = 8
local PARTY_BUTTONS = 5
local GROUP_BUTTONS = 5
local RAID_BUTTONS = 40
local TEMPLATE = "SecureGroupHeaderTemplate"
local BUTTON_TEMPLATE = "SecureUnitButtonTemplate"
local ROLE_ORDER = "TANK,HEALER,DAMAGER,NONE"
local DRIVER_PARTY = "[group:raid] hide; [group] show; hide"
local DRIVER_PARTY_SOLO = "[group:raid] hide; show"
local DRIVER_RAID = "[group:raid] show; hide"
local DRIVER_SMALL_RAID = "[group] show; hide"
local DRIVER_HIDE = "hide"
local GRID = { "width", "height", "spacing", "groupSpacing" }
local FACING = { TOP = "BOTTOM", BOTTOM = "TOP", LEFT = "RIGHT", RIGHT = "LEFT" }
Headers.FACING = FACING

local CONFIG = [[
	local header = self:GetParent()
	self:SetWidth(header:GetAttribute("kstyle-width"))
	self:SetHeight(header:GetAttribute("kstyle-height"))
	self:SetAttribute("*type1", "target")
	self:SetAttribute("*type2", "togglemenu")
]]

local kinds = setmetatable({}, { __mode = "k" })

local KEYS = { party = "groupframes.party", raid = "groupframes.raid" }
Headers.KEYS = KEYS

local function GridScale(kind)
	local holder = Headers.holders[kind]
	if holder and ns.Frames.running then
		return K.Widgets.ScaleFactor(holder)
	end
	local layouts = K.Setup and K.Setup.Layouts
	local base = kind == "party" and layouts and layouts.PartyScale() or 1
	return K.Layout.SavedScale(KEYS[kind], base)
end

local function Px(kind, units)
	local scale = GridScale(kind)
	return K.Scale.Snap(units * scale) / scale
end

local function OnGrid(kind, s)
	local g = {}
	for key, value in pairs(s) do
		g[key] = value
	end
	for _, key in ipairs(GRID) do
		if s[key] then
			g[key] = Px(kind, s[key])
		end
	end
	return g
end

local function OnHeaderAttribute(header, name, value)
	if type(name) == "string" and name:match("^child%d+$") and type(value) == "table" then
		ns.Button.Adopt(value, kinds[header])
	end
end

local function NewHeader(holder, kind, template)
	local header = CreateFrame("Frame", nil, holder, template or TEMPLATE)
	kinds[header] = kind
	header:HookScript("OnAttributeChanged", OnHeaderAttribute)
	header:SetAttribute("template", BUTTON_TEMPLATE)
	header:SetAttribute("templateType", "Button")
	header:SetAttribute("initialConfigFunction", CONFIG)
	return header
end
Headers.New = NewHeader

local function NewCard(parent, holder, shape, title)
	local card = CreateFrame("Frame", nil, parent)
	card:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	card:SetSize(1, 1)
	card:SetFrameLevel(parent:GetFrameLevel())
	card:HookScript("OnShow", K.Widgets.Reanchor)
	return { frame = card, chrome = K.Widgets.Chrome(card, shape), cap = K.Widgets.RailCap(card, { title = title }) }
end
Headers.NewCard = NewCard

local classOrder, classGeneration = {}, nil
local function ClassOrder(kind)
	local list = ns.Settings.ClassList(kind)
	if classGeneration ~= ns.Settings.generation then classOrder, classGeneration = {}, ns.Settings.generation end
	if classOrder[list] then return classOrder[list] end
	local sort, seen, out = ns.Settings.current.sort, {}, {}
	local function Add(class)
		if type(class) == "string" and not seen[class] then seen[class], out[#out + 1] = true, class end
	end
	for i = 1, #ns.Settings.CLASSES do Add(sort[list .. i]) end
	for _, class in ipairs(ns.Settings.CLASSES) do Add(class) end
	classOrder[list] = table.concat(out, ",")
	return classOrder[list]
end

function Headers.Build()
	if Headers.built then
		return
	end
	local root = K.Scale.Root()
	for _, kind in ipairs({ "party", "raid" }) do
		local holder = CreateFrame("Frame", nil, root)
		holder:SetSize(1, 1)
		Headers.holders[kind] = holder
	end
	Headers.party = NewHeader(Headers.holders.party, "party")
	Headers.cards.party = NewCard(Headers.party, Headers.holders.party, { shape = "panel" }, K.L["Party"])
	for g = 1, RAID_GROUPS do
		Headers.raid[g] = NewHeader(Headers.holders.raid, "raid")
	end
	Headers.cards.raid = NewCard(Headers.raid[1], Headers.holders.raid, { shape = "window", fill = "surface" }, K.L["Raid"])
	Headers.built = true
end

local function Driver(header, values)
	if RegisterStateDriver then
		RegisterStateDriver(header, "visibility", values)
	elseif values == DRIVER_HIDE then
		header:Hide()
	else
		Style.LogOnce("noDriver", "RegisterStateDriver is missing; group headers stay shown")
		header:Show()
	end
end

local function Quiet(header)
	if UnregisterStateDriver then
		UnregisterStateDriver(header, "visibility")
	end
	header:Hide()
end
Headers.Driver, Headers.Quiet = Driver, Quiet

local function Children(header, fn)
	local i = 1
	local child = header:GetAttribute("child1")
	while child do
		fn(child)
		i = i + 1
		child = header:GetAttribute("child" .. i)
	end
end
Headers.Children = Children

local function Resize(header, width, height)
	header:SetAttribute("kstyle-width", width)
	header:SetAttribute("kstyle-height", height)
	Children(header, function(child)
		child:SetSize(width, height)
		local f = ns.Button.Content(child)
		if f then
			Style.Apply(f, width, height)
		end
	end)
end
Headers.Resize = Resize

local function Precreate(header, count)
	if header:GetAttribute("child" .. count) then
		return
	end
	local raid, party, solo = header:GetAttribute("showRaid"), header:GetAttribute("showParty"), header:GetAttribute("showSolo")
	header:SetAttribute("showRaid", false)
	header:SetAttribute("showParty", false)
	header:SetAttribute("showSolo", false)
	header:SetAttribute("startingIndex", 1 - count)
	header:Show()
	header:SetAttribute("startingIndex", 1)
	header:Hide()
	header:SetAttribute("showRaid", raid)
	header:SetAttribute("showParty", party)
	header:SetAttribute("showSolo", solo)
end
Headers.Precreate = Precreate

local function Named(unit)
	local name, server = UnitName(unit)
	if issecretvalue(name) or issecretvalue(server) or type(name) ~= "string" then return nil end
	return type(server) == "string" and server ~= "" and name .. "-" .. server or name
end

local function Roster(kind, groups)
	if type(UnitName) ~= "function" or type(IsInRaid) ~= "function" or type(GetNumGroupMembers) ~= "function" or type(GetRaidRosterInfo) ~= "function" then return nil end
	local raid, count = IsInRaid(), GetNumGroupMembers()
	if issecretvalue(raid) or issecretvalue(count) or type(count) ~= "number" then return nil end
	if (kind == "raid") ~= (raid == true and not ns.AutoLayout.state.smallRaid) then return nil end
	local names, units = {}, {}
	if raid then
		local shown = {}
		for g in tostring(kind == "raid" and groups or "1"):gmatch("%d+") do shown[tonumber(g)] = true end
		for i = 1, count do
			local name, _, group = GetRaidRosterInfo(i)
			if issecretvalue(name) or issecretvalue(group) or type(name) ~= "string" or type(group) ~= "number" then return nil end
			if shown[group] then names[#names + 1], units["raid" .. i] = name, name end
		end
		return names, units
	end
	for i = 0, math.max(0, count - 1) do
		local unit = i == 0 and "player" or "party" .. i
		local name = Named(unit)
		if not name then return nil end
		names[#names + 1], units[unit] = name, name
	end
	return names, units
end

local function List(s, pass)
	local names, units = Roster(s.kind, s.groups)
	if not names then return nil end
	if pass.units == nil then
		local api = rawget(_G, "FrameSortApi")
		local sorting = type(api) == "table" and type(api.v3) == "table" and api.v3.Sorting
		local ok, got = pcall(function() return sorting:GetFriendlyUnits() end)
		pass.units = ok and type(got) == "table" and got or false
	end
	if not pass.units then return nil end
	local left, out = {}, {}
	for _, name in ipairs(names) do left[name] = true end
	for _, unit in ipairs(pass.units) do
		local name = type(unit) == "string" and (units[unit] or Named(unit))
		if name and left[name] then out[#out + 1], left[name] = name, nil end
	end
	for _, name in ipairs(names) do
		if left[name] then out[#out + 1] = name end
	end
	return table.concat(out, ",")
end

local frameSorted = {}

local function FrameSorted(header, s, names)
	local grouped = not names and s.kind == "raid" and s.groups or nil
	if grouped then header:SetAttribute("groupingOrder", grouped) end
	header:SetAttribute("groupBy", grouped and "GROUP" or nil)
	header:SetAttribute("groupingOrder", grouped)
	header:SetAttribute("sortMethod", names and "NAMELIST" or "INDEX")
	if names then header:SetAttribute("nameList", names) end
	header:SetAttribute("groupFilter", not names and s.filter or nil)
	header:SetAttribute("nameList", names)
end

local resortQueued = false
local function Resort()
	resortQueued = false
	if not next(frameSorted) or not ns.Frames.Active() or type(InCombatLockdown) ~= "function" then return end
	if InCombatLockdown() then
		resortQueued = true
		K.Combat.Queue(Resort)
		return
	end
	local pass = {}
	for header, s in pairs(frameSorted) do
		local names = List(s, pass)
		if names ~= header:GetAttribute("nameList") then FrameSorted(header, s, names) end
	end
end

function Headers.Resort()
	if resortQueued or not next(frameSorted) then return end
	resortQueued = true
	if C_Timer and C_Timer.After then C_Timer.After(0, Resort) else Resort() end
end

local hooked = false
local function Hook()
	local api = rawget(_G, "FrameSortApi")
	local v3 = not hooked and type(api) == "table" and type(api.v3) == "table" and api.v3
	if not v3 then return end
	hooked = true
	for _, call in ipairs({ { v3.Sorting, "RegisterPostSortCallback" }, { v3.Options, "RegisterConfigurationChangedCallback" } }) do
		if type(call[1]) == "table" and type(call[1][call[2]]) == "function" then pcall(call[1][call[2]], call[1], Headers.Resort) end
	end
end

local function Sort(header, sortBy, groups, kind)
	frameSorted[header] = nil
	header:SetAttribute("nameList", nil)
	header:SetAttribute("groupBy", nil)
	header:SetAttribute("groupingOrder", nil)
	header:SetAttribute("sortMethod", sortBy == "NAME" and "NAME" or "INDEX")
	if sortBy == "FRAMESORT" then
		Hook()
		local s = { kind = kind, groups = groups, filter = header:GetAttribute("groupFilter") }
		frameSorted[header] = s
		FrameSorted(header, s, List(s, {}))
	elseif sortBy == "ROLE" then
		header:SetAttribute("groupBy", "ASSIGNEDROLE")
		header:SetAttribute("groupingOrder", ROLE_ORDER)
	elseif sortBy == "GROUP" then
		header:SetAttribute("groupBy", "GROUP")
		header:SetAttribute("groupingOrder", groups)
	elseif sortBy == "CLASS" or ns.Settings.ClassFirst(kind) then
		header:SetAttribute("groupBy", "CLASS")
		header:SetAttribute("groupingOrder", ClassOrder(kind))
	end
end

local function Columns(header, perColumn, maxColumns, anchor, spacing)
	header:SetAttribute("unitsPerColumn", perColumn)
	header:SetAttribute("maxColumns", maxColumns)
	header:SetAttribute("columnAnchorPoint", anchor)
	header:SetAttribute("columnSpacing", spacing)
end

local function Grow(header, geo, kind)
	header:SetAttribute("point", geo.point)
	header:SetAttribute("xOffset", Px(kind, geo.xOffset))
	header:SetAttribute("yOffset", Px(kind, geo.yOffset))
end

local function Seat(card, s, geo, kind)
	card.settings = s
	card.anchor = geo.corner
	card.frame:SetShown(s.card == true)
	if not s.card then
		return Px(kind, geo.width), Px(kind, geo.height), 0, 0
	end
	local width, height, left, top = Geometry.Card(geo, K.Widgets.SECTION_CAP_HEIGHT)
	width, height, left, top = Px(kind, width), Px(kind, height), Px(kind, left), Px(kind, top)
	local cap = card.cap
	cap.frame:ClearAllPoints()
	cap.frame:SetPoint("TOPLEFT", card.frame, "TOPLEFT", left, -Px(kind, Geometry.CARD_PAD))
	cap.frame:SetPoint("TOPRIGHT", card.frame, "TOPRIGHT", -left, -Px(kind, Geometry.CARD_PAD))
	cap:Restyle()
	return width, height, left, top
end
Headers.Seat = Seat

local function Offset(geo, card, left, top, lane, kind)
	if not card.settings.card then
		local x = Px(kind, lane or 0)
		return geo.corner:find("RIGHT", 1, true) and -x or x, 0
	end
	local x, y = Geometry.CardOffset(geo.corner, left, top, lane)
	return Px(kind, x), Px(kind, y)
end
Headers.Offset = Offset

local function Separate(s)
	return s.sortBy == "GROUP" and not s.merge
end

local function PartyGrid(s)
	s = OnGrid("party", s)
	local geo = Geometry.Party(s)
	geo.frameWidth, geo.frameHeight = Px("party", geo.memberWidth), s.height
	return s, geo
end

function Headers.PartyFrameSize()
	local _, geo = PartyGrid(ns.Settings.current.party)
	return geo.frameWidth, geo.frameHeight
end

local function Me(place, s, geo, header, x, y)
	local me, holder = Headers.me, Headers.holders.party
	if place and not me then
		me = CreateFrame("Button", nil, holder, BUTTON_TEMPLATE)
		me:SetAttribute("*type1", "target")
		me:SetAttribute("*type2", "togglemenu")
		ns.Button.Adopt(me, "party")
		Headers.me = me
	end
	if me then
		Quiet(me)
		me:ClearAllPoints()
		me:SetAttribute("unit", place and "player" or nil)
	end
	if place ~= "FIRST" then header:SetPoint(geo.corner, holder, geo.corner, x, y) end
	if not place then return end
	local dx, dy = Px("party", geo.xOffset), Px("party", geo.yOffset)
	me:SetSize(geo.frameWidth, geo.frameHeight)
	me:SetFrameLevel(header:GetFrameLevel() + 1)
	Style.Apply(ns.Button.Content(me), geo.frameWidth, geo.frameHeight)
	if place == "FIRST" then
		me:SetPoint(geo.corner, holder, geo.corner, x, y)
		header:SetPoint(geo.point, me, FACING[geo.point], dx, dy)
	else
		me:SetPoint(geo.point, header, FACING[geo.point], dx, dy)
	end
	Driver(me, place == "FIRST" and s.showSolo and DRIVER_PARTY_SOLO or DRIVER_PARTY)
end

function Headers.ApplyParty(settings)
	local s, geo = PartyGrid(settings)
	local holder, header = Headers.holders.party, Headers.party
	local card = Headers.cards.party
	local width, height, left, top = Seat(card, s, geo, "party")
	holder:SetSize(width, height)
	local state = ns.AutoLayout.state
	local small, dx, dy = state.smallRaid == true, 0, 0
	if state.solo then
		local vertical = Geometry.IsVertical(s.growth)
		local step = vertical and s.height + math.abs(geo.yOffset) or geo.memberWidth + math.abs(geo.xOffset)
		dx, dy = Geometry.Offset(s.growth, (geo.count - 1) * step / 2)
	end
	card.shiftX, card.shiftY = Px("party", dx), Px("party", dy)
	Headers.SetPartyCount(card.members, true)
	geo.left, geo.top = left, top
	Quiet(header)
	header:SetAttribute("showRaid", small)
	header:SetAttribute("showParty", true)
	local place = s.showPlayer and not small and s.selfPosition ~= "SORTED" and s.selfPosition or nil
	header:SetAttribute("showPlayer", s.showPlayer and not place)
	header:SetAttribute("showSolo", s.showSolo and place ~= "FIRST")
	header:SetAttribute("groupFilter", small and "1" or nil)
	Sort(header, s.sortBy, nil, "party")
	Columns(header, nil, nil, nil, nil)
	Grow(header, geo, "party")
	header:ClearAllPoints()
	local side = geo.corner:find("RIGHT", 1, true) and "RIGHT" or "LEFT"
	local x, y = Offset(geo, card, left, top, (geo.laneSide == side and geo.lane or 0) + (geo.healSide == side and geo.heal or 0), "party")
	if geo.healSide == "TOP" then y = y - Px("party", geo.heal) end
	Me(place, s, geo, header, x + card.shiftX, y + card.shiftY)
	Resize(header, geo.frameWidth, geo.frameHeight)
	Precreate(header, PARTY_BUTTONS)
	Driver(header, small and DRIVER_SMALL_RAID or s.showSolo and DRIVER_PARTY_SOLO or DRIVER_PARTY)
	return geo
end

local function SetCardSize(frame, width, height)
	frame:SetSize(width, height)
end

local function SetCardHeight(frame, height)
	frame:SetHeight(height)
end

local function SetCardWidth(frame, width)
	frame:SetWidth(width)
end

local function Fit(card, holder, width, height, now, vertical)
	local frame = card.frame
	local corner, x, y = card.anchor or "TOPLEFT", card.shiftX or 0, card.shiftY or 0
	local point, _, _, px, py = frame:GetPoint(1)
	if point ~= corner or px ~= x or py ~= y then
		frame:ClearAllPoints()
		frame:SetPoint(corner, holder, corner, x, y)
	end
	if card.tween then
		K.Motion.Stop(card.tween)
		card.tween = nil
	end
	local from = vertical and frame:GetHeight() or frame:GetWidth()
	local to = vertical and height or width
	if now or not K.Motion.Slides() or type(from) ~= "number" or from <= 1 or from == to then
		SetCardSize(frame, width, height)
		return
	end
	if vertical then
		frame:SetWidth(width)
	else
		frame:SetHeight(height)
	end
	card.tween = K.Motion.Tween(frame, vertical and SetCardHeight or SetCardWidth, from, to, K.Tokens.Duration("panelOpen"), K.Tokens.Easing("panelOpen"))
end

function Headers.FitParty(members, now)
	local card = Headers.cards.party
	local s = card and card.settings
	if not s then
		return
	end
	local width, height = Geometry.PartyCard(s, K.Widgets.SECTION_CAP_HEIGHT, Geometry.PartyShown(s, members))
	Fit(card, Headers.holders.party, Px("party", width), Px("party", height), now, Geometry.IsVertical(s.growth))
end

function Headers.SetPartyCount(count, now)
	local card = Headers.cards.party
	if card then
		card.members = count
		local sizes = ns.AutoLayout.state.smallRaid and ns.Unit.GroupSizes(count)
		local shown = sizes and (sizes[1] or 0) or count
		card.cap:SetAside(shown and shown > 0 and tostring(shown) or nil)
		Headers.FitParty(shown, now)
	end
end

local function ShownGroups()
	local cfg, out, empty = ns.Settings.current.groups, {}, {}
	local filled = cfg.hideEmpty and ns.AutoLayout and ns.AutoLayout.state.filled
	for g = 1, RAID_GROUPS do
		if cfg["show" .. g] then
			local list = filled and not filled:find(g, 1, true) and empty or out
			list[#list + 1] = g
		end
	end
	for _, g in ipairs(empty) do out[#out + 1] = g end
	return out
end

local function RaidShown(s, members, sizes)
	local cfg, groups = ns.Settings.current.groups, nil
	for g = 1, sizes and RAID_GROUPS or 0 do
		if not cfg["show" .. g] and members then
			members = math.max(0, members - (sizes[g] or 0))
		end
	end
	for slot, g in ipairs(sizes and ShownGroups() or {}) do
		groups = (sizes[g] or 0) > 0 and slot or groups
	end
	if Separate(s) then
		return Geometry.RaidGroups(s, groups or (members and math.ceil(members / GROUP_BUTTONS)))
	end
	return Geometry.RaidFlow(s, members)
end

function Headers.FitRaid(members, groups, now)
	local card = Headers.cards.raid
	local s = card and card.settings
	if not s then
		return
	end
	card.members, card.groups = members, groups
	local width, height = Geometry.Card(RaidShown(s, members, groups), K.Widgets.SECTION_CAP_HEIGHT)
	Fit(card, Headers.holders.raid, Px("raid", width), Px("raid", height) + s.numberRoom, now, Geometry.IsVertical(Separate(s) and s.groupGrowth or Geometry.Perpendicular(s.growth, s.groupGrowth)))
end

function Headers.Numbers()
	local cfg, card = ns.Settings.current.numbers, Headers.cards.raid
	if not (cfg.show or Headers.numbered) then return end
	Headers.numbered = cfg.show
	local sizes, grouped = card and card.groups, card and card.settings and Separate(card.settings)
	local shown = ShownGroups()
	for g, header in ipairs(Headers.raid) do
		local group = shown[g]
		local on = cfg.show and grouped and group ~= nil and (not sizes or (sizes[group] or 0) > 0) or false
		local label = header.kstyleNumber
		if on and not label then
			label = K.Widgets.FontString(header, "OVERLAY")
			header.kstyleNumber = label
		end
		if label and (label.kstyleX ~= cfg.x or label.kstyleY ~= cfg.y) then
			label.kstyleX, label.kstyleY = cfg.x, cfg.y
			label:ClearAllPoints()
			label:SetPoint("BOTTOM", header, "TOP", Px("raid", cfg.x), Px("raid", 1 + cfg.y))
		end
		if label then
			label:SetShown(on)
			Style.SetFont(label, ns.Settings.current.text.healthFont, cfg.size, "OUTLINE")
			label:SetTextColor(K.Tokens.Color("text"))
			label:SetText(group or "")
		end
	end
end

function Headers.SetRaidCount(count, groups)
	local card = Headers.cards.raid
	if card then
		card.cap:SetAside(count and count > 0 and tostring(count) or nil)
		Headers.FitRaid(count, groups)
		Headers.Numbers()
	end
end

local function RaidHeader(header, holder, s)
	Quiet(header)
	header:SetAttribute("showRaid", true)
	header:SetAttribute("showParty", false)
	header:SetAttribute("showPlayer", false)
	header:SetAttribute("showSolo", false)
	Resize(header, s.width, s.height)
	header:ClearAllPoints()
	return header, holder
end

local function Centre(s, geo, shown)
	local filled, per, first, rows, last = ns.AutoLayout.state.filled, math.min(s.groupsPerRow, #shown), {}, {}, 0
	if not (s.center and Separate(s) and filled and per > 1) then return 0, 0, 0, rows end
	for slot, g in ipairs(shown) do
		local row, col = math.ceil(slot / s.groupsPerRow), (slot - 1) % s.groupsPerRow
		if filled:find(g, 1, true) then first[row], rows[row], last = first[row] or col, col, slot end
	end
	local card = last > 0 and (per - math.min(per, last)) / 2 or 0
	for row, col in pairs(rows) do rows[row] = (per - 1 - first[row] - col) / 2 - card end
	local a, b = geo.slots[1], geo.slots[2]
	return b.x - a.x, b.y - a.y, card, rows
end

function Headers.ApplyRaid(s)
	s = OnGrid("raid", s)
	local numbers = ns.Settings.current.numbers
	s.numberRoom = numbers.show and Separate(s) and Px("raid", numbers.size + 2) or 0
	s.groupSpacing = s.groupSpacing + s.numberRoom
	local holder, card = Headers.holders.raid, Headers.cards.raid
	local geo = Separate(s) and Geometry.RaidGroups(s) or Geometry.RaidFlow(s)
	geo.height = geo.height + s.numberRoom
	local width, height, left, top = Seat(card, s, geo, "raid")
	holder:SetSize(width, height)
	local shown, hidden = ShownGroups(), ns.AutoLayout.state.smallRaid
	local dx, dy, centre, rows = Centre(s, geo, shown)
	card.shiftX, card.shiftY = Px("raid", ns.AutoLayout.shiftX + dx * centre), Px("raid", ns.AutoLayout.shiftY + dy * centre)
	Headers.FitRaid(card.members, card.groups, true)
	geo.left, geo.top = left, top
	local x, y = Offset(geo, card, left, top, nil, "raid")
	x, y = x + card.shiftX, y + card.shiftY
	if Separate(s) then
		for g, header in ipairs(Headers.raid) do
			RaidHeader(header, holder, s)
			header:SetAttribute("groupFilter", tostring(shown[g] or g))
			Sort(header, "INDEX", nil, "raid")
			Columns(header, nil, nil, nil, nil)
			Grow(header, geo, "raid")
			local slot, row = geo.slots[g], rows[math.ceil(g / s.groupsPerRow)] or 0
			header:SetPoint(geo.corner, holder, geo.corner, slot.x + x + Px("raid", dx * row), slot.y + y + Px("raid", dy * row) - (geo.corner:find("TOP", 1, true) and s.numberRoom or 0))
			Precreate(header, GROUP_BUTTONS)
			Driver(header, shown[g] and not hidden and DRIVER_RAID or DRIVER_HIDE)
		end
		Headers.Numbers()
		ns.Extras.Apply()
		return geo
	end
	Headers.Numbers()
	for g, header in ipairs(Headers.raid) do
		RaidHeader(header, holder, s)
		if g == 1 then
			local joined = table.concat(shown, ",")
			header:SetAttribute("groupFilter", joined)
			Sort(header, s.sortBy, joined, "raid")
			Columns(header, geo.unitsPerColumn, geo.maxColumns, geo.columnAnchorPoint, geo.columnSpacing)
			Grow(header, geo, "raid")
			Precreate(header, RAID_BUTTONS)
			Driver(header, #shown > 0 and not hidden and DRIVER_RAID or DRIVER_HIDE)
		else
			Driver(header, DRIVER_HIDE)
		end
		header:SetPoint(geo.corner, holder, geo.corner, x, y)
	end
	ns.Extras.Apply()
	return geo
end

function Headers.Stop()
	if not Headers.built then
		return
	end
	Quiet(Headers.party)
	if Headers.me then Quiet(Headers.me) end
	for _, header in ipairs(Headers.raid) do
		Quiet(header)
	end
	for _, holder in pairs(Headers.holders) do
		holder:Hide()
	end
	ns.Extras.Stop()
end

function Headers.Show()
	for _, holder in pairs(Headers.holders) do
		holder:Show()
	end
end

function Headers.All(fn)
	if not Headers.built then
		return
	end
	fn(Headers.party)
	for _, header in ipairs(Headers.raid) do
		fn(header)
	end
end
