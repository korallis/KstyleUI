-- EditMode.lua: where Apply's Edit Mode layout puts Blizzard's frames: the objective tracker where the quest card stands (the story rail's column beside the slot under the map), Blizzard's damage meter on the damage card, Blizzard's own essential and utility rows on KstyleUI's rows when the Cooldowns module falls back to them (centred, else growing away from the other row, the essential row right-aligned in the left half of a row split round the orb, in one or two lines that fit clear, leaving a row the player placed or that fits nowhere where it was, and again in the active KstyleUI layout when the fallback comes later), its tracked buff icon and bar viewers where every tracked item fits whole (the slots beside the hands, else a column beside the cluster or the rail or a row over the focus frame, and the bars under the target of target, over the focus frame or beside the right rail or the threat card, keeping bar 2's column free when anything else fits) or leaves a viewer that fits nowhere where it was, the raid warnings, in a lane no wider than the room left of the boss column (beside the raid frames, else from the chat card), in the highest free band between the chat and the minimap from 15% under the top, over a low target or, when the target heads the screen as Orbs puts it, under or beside it in the upper half (a cluster gap from every card, else a tight gap at the sides, else across the right end of the group cards); EditModeWrite.lua writes them.
local _, ns = ...

local Setup = ns.Setup
local Layouts = Setup.Layouts

local EditMode = {}
Setup.EditMode = EditMode

local OWNER = "Setup"
local TRACKER_HEIGHT_MIN, TRACKER_HEIGHT_STEP, TRACKER_HEIGHT_STEPS = 400, 10, 60
local METER_WIDTH_MIN, METER_WIDTH_MAX = 200, 600
local METER_HEIGHT_MIN, METER_HEIGHT_MAX = 120, 400
local VIEWER_SIZE_MIN, VIEWER_SIZE_STEP, VIEWER_SIZE_MAX = 50, 10, 200
local BAR_WIDTH_MIN, BAR_WIDTH_MAX = 50, 200
local VIEWER_CLEAR, VIEWER_MIN_ITEMS, FOCUS_CLEAR, SLIDES = 2, 2, 16, 6
local WARNING_WIDTH, WARNING_HEIGHT, WARNING_TOP, WARNING_SIDE, WARNING_MIN = 800, 100, 0.15, 4, 400
local DURABILITY_TOP = 80
local DENSE_GAPS = { 4, 2 }
local VIEWERS = {
	buffs = { key = "cooldowns.buffs", index = "BuffIcon", width = 40, height = 40, offset = 4, fallback = 6, cap = 27.6, floor = 24 },
	bars = { key = "cooldowns.bars", index = "BuffBar", width = 220, height = 30, offset = 2, fallback = 2, cap = 24, floor = 18 },
}
local TRACKED = { ["cooldowns.buffs"] = true, ["cooldowns.bars"] = true }
local ROWS = {
	essential = { key = "cooldowns.essential", index = "Essential", size = 50, fallback = 6, spots = { "BOTTOM", "BOTTOMRIGHT" }, label = "Blizzard's essential cooldowns" },
	utility = { key = "cooldowns.utility", index = "Utility", size = 30, fallback = 4, spots = { "BOTTOMLEFT" }, label = "Blizzard's utility cooldowns" },
}
local ROW_ORDER = { "essential", "utility" }
local SPLIT_SPOTS = { "BOTTOMRIGHT" }
local ROW_LINES, ICON_LIMIT_MAX, PADDING_OFFSET, PADDING_MAX = 2, 20, 4, 14
local SPARE = { "actionbars.bar2", "actionbars.bar3", "actionbars.bar4", "actionbars.bar5" }

EditMode.TRACKER_LEFT = 16
EditMode.TRACKER_TOP = 34
EditMode.WARNING_LANE = 580

local abs, ceil, floor, max, min = math.abs, math.ceil, math.floor, math.max, math.min
local counter, native

local function log(message)
	ns.DevTest.Log(OWNER, message)
end

local function IsTable(value)
	return type(value) == "table"
end

local function Fn(holder, name)
	return IsTable(holder) and type(holder[name]) == "function"
end

local function Plain(value)
	return type(value) == "number" and not (issecretvalue and issecretvalue(value)) and value == value and value > 0
end

function EditMode.Available()
	local api, enum = C_EditMode, Enum
	if not (Fn(api, "GetLayouts") and Fn(api, "SaveLayouts") and Fn(api, "SetActiveLayout")) then
		return false
	end
	if not (IsTable(enum) and IsTable(enum.EditModeSystem) and IsTable(enum.EditModeLayoutType)) then
		return false
	end
	return enum.EditModeSystem.ObjectiveTracker ~= nil and Fn(EditModePresetLayoutManager, "GetCopyOfPresetLayouts")
end

local function Factor()
	local root, parent = ns.Scale.Root():GetEffectiveScale(), UIParent:GetEffectiveScale()
	if Plain(root) and Plain(parent) then
		return root / parent
	end
	return 1
end

EditMode.Factor = Factor
EditMode.DURABILITY_TOP = DURABILITY_TOP

function EditMode.TrackerPlace(band)
	return { x = band.left + EditMode.TRACKER_LEFT, y = band.top + EditMode.TRACKER_TOP }
end

local function Clamp(value, low, high)
	return max(low, min(high, value))
end

function EditMode.CountTracked(fn)
	counter = type(fn) == "function" and fn or nil
end

function EditMode.Tracked(group)
	if counter then
		local ok, n = pcall(counter, group)
		if ok and Plain(n) then
			return floor(n)
		end
	end
	return (VIEWERS[group] or ROWS[group]).fallback
end

function EditMode.NativeRows(fn)
	native = type(fn) == "function" and fn or nil
end

local function Native(group)
	if not native then
		return false
	end
	local ok, shown = pcall(native, group)
	return ok and shown == true
end

local function Positions(name)
	return Layouts.Positions(name, ns.HudStyle and ns.HudStyle.Current(), ns.Scale.Aspect(), ns.Scale.Band())
end

local function Box(name, key, rw, rh, bare)
	local position = Layouts.Place(name, ns.HudStyle.Current(), ns.Scale.Aspect(), key, ns.Scale.Band())
	local w, h, offsetX = Layouts.Footprint(name, key)
	local styled = Layouts.Style(name, key)
	local centre, framed, offsetY
	if styled and styled.width then
		w, h, offsetX = styled.width + (key == "unitframes.boss" and Layouts.BOSS_AURAS or 0), styled.height, nil
	else
		centre, framed = select(5, Layouts.CooldownGrid(key, ns.HudStyle.Current()))
	end
	if not (position and w) then
		return nil
	end
	if framed and bare then
		local tray = Layouts.COOLDOWN_TRAY
		w, h, offsetX = w - 2 * (tray.padX + tray.cap - tray.overlap), h - 2 * tray.padY - tray.text, nil
	elseif framed then
		offsetX, offsetY = Layouts.TrayOffsets(position.anchor)
	end
	local l, b, r, t = Layouts.Rect({ width = w, height = h, offsetX = offsetX, offsetY = offsetY }, position, rw, rh)
	if bare and centre and centre > 0 then
		l, r = Layouts.SplitSpan(l, r, centre, 1)
	end
	return { l = l, b = b, r = r, t = t, centre = not bare and centre and centre > 0 and centre or nil }
end

function EditMode.WarningLane()
	local rw, rh = Setup.RootSize()
	local clear, top, under = Layouts.SIGIL_CLEAR, math.huge, math.huge
	local names, section = Layouts.Roles(), ns.Store.IsLoaded() and ns.Store.Profile().Layout
	local saved = type(section) == "table" and section.preset
	if Layouts.IsOwn(saved) then names[#names + 1] = saved end
	for _, name in ipairs(names) do
		local chat, raid, boss = Box(name, "chat.main", rw, rh), Box(name, "groupframes.raid", rw, rh), Box(name, "unitframes.boss", rw, rh)
		if chat and raid and boss then
			top, under = min(top, floor(boss.l - raid.r - 2 * clear)), min(under, floor(boss.l - clear - chat.r))
		end
	end
	local room = top >= WARNING_MIN and top or under
	return room >= WARNING_MIN and min(room, EditMode.WARNING_LANE) or EditMode.WARNING_LANE
end

local function StoryBox(name, rw, rh, part)
	local story = Layouts.Story(name, rh, true, rw)
	local card = story and story[part or "guide"]
	if not card then
		return nil
	end
	card.x = Layouts.Band(card.key, card.anchor, card.x, ns.Scale.Band())
	local l, b, r, t = Layouts.Rect(card, card, rw, rh)
	return { l = l, b = b, r = r, t = t }
end

local function Others(name, rw, rh, skip)
	local out = {}
	skip = skip or TRACKED
	for key in pairs(Positions(name)) do
		if key ~= "consumables.bar" and not skip[key] and Layouts.Shown(name, key) ~= false then
			local box = Box(name, key, rw, rh)
			if box and box.centre then
				for part = 1, 2 do
					local l, r = Layouts.SplitSpan(box.l, box.r, box.centre, part)
					out[#out + 1] = { l = l, b = box.b, r = r, t = box.t }
				end
			elseif box then
				box.passing = key == "combattext.player" or nil
				box.group = (key == "groupframes.party" or key == "groupframes.raid") or nil
				out[#out + 1] = box
			end
		end
	end
	out[#out + 1] = StoryBox(name, rw, rh)
	local quests = StoryBox(name, rw, rh, "quests")
	if quests then
		quests.quests = true
		out[#out + 1] = quests
	end
	return out
end

local function Clear(rect, others, rw, rh)
	if rect.l < 0 or rect.b < 0 or rect.r > rw or rect.t > rh then
		return false
	end
	for _, o in ipairs(others) do
		if rect.l < o.r + VIEWER_CLEAR and o.l - VIEWER_CLEAR < rect.r and rect.b < o.t + VIEWER_CLEAR and o.b - VIEWER_CLEAR < rect.t then
			return false, o
		end
	end
	return true
end

local function Shape(spot, length, thick)
	local l = spot.center and spot.x - length / 2 or spot.right and spot.x - (spot.across and length or thick) or spot.x
	local w, h = thick, length
	if spot.across then
		w, h = length, thick
	end
	local bottom = spot.top and spot.top - h or spot.y
	return { l = l, b = bottom, r = l + w, t = bottom + h }
end

local function Spots(group, boxes, icons)
	local slot, focus = boxes[VIEWERS[group].key], boxes["unitframes.focus"]
	if group == "buffs" then
		local list, essential, cast = {}, boxes["cooldowns.essential"], boxes["unitframes.castbar.player"]
		if essential then
			local row = essential.t - essential.b
			local beside = cast and cast.t > essential.b - row and cast.b < essential.t + 2 * row
			local edge = beside and math.min(essential.l, cast.l) or essential.l
			list[1] = { x = edge - Layouts.GAP, y = essential.b, right = true, across = true, gaps = { 3 } }
		end
		list[#list + 1] = { x = slot.r, y = slot.b + 14, right = true, across = true, gaps = { 3 } }
		if ns.HudStyle.Current() == "medallions" then table.insert(list, 1, { x = (slot.l + slot.r) / 2, top = slot.t, center = true, across = true, gaps = { 3 } }) end
		local low = boxes["chat.main"] and boxes["chat.main"].b or slot.b
		local edges, rail = {}, boxes["meters.damage"]
		edges[#edges + 1] = focus and focus.l
		edges[#edges + 1] = rail and rail.l
		for _, edge in ipairs(edges) do
			list[#list + 1] = { x = edge - VIEWER_CLEAR, y = slot.b, right = true, slide = true, gaps = DENSE_GAPS }
			list[#list + 1] = { x = edge - VIEWER_CLEAR, y = low, right = true, slide = true, gaps = DENSE_GAPS }
		end
		local target = boxes["unitframes.target"]
		if focus and target then
			list[#list + 1] = { x = focus.r + VIEWER_CLEAR, y = target.t + VIEWER_CLEAR, gaps = DENSE_GAPS }
		end
		list[#list + 1] = { x = (slot.l + slot.r) / 2, y = max(slot.t, focus and focus.t or slot.t) + VIEWER_CLEAR, center = true, across = true, gaps = { 3 } }
		return list
	end
	local width = slot.r - slot.l
	local list = { { x = slot.l, y = slot.b, width = width, gaps = { 2 } } }
	local tot, utility = boxes["unitframes.targettarget"], boxes["cooldowns.utility"]
	if tot and utility then
		list[#list + 1] = { x = utility.r + Layouts.GAP, y = utility.b, width = width, gaps = { 2 } }
	end
	if focus then
		list[#list + 1] = { x = focus.l, y = focus.t + FOCUS_CLEAR, width = width, trim = true, gaps = { 2 } }
		if icons then
			list[#list + 1] = { x = icons.rect.r + VIEWER_CLEAR, y = focus.t + FOCUS_CLEAR, width = width, trim = true, gaps = { 2 } }
		end
	end
	for _, key in ipairs({ "meters.damage", "meters.threat" }) do
		local edge = boxes[key]
		if edge then
			list[#list + 1] = { x = edge.l - VIEWER_CLEAR, y = slot.b, right = true, width = width, trim = true, gaps = { 2 } }
		end
	end
	return list
end

local function Try(view, spot, n, scale, gap, k, others, rw, rh)
	local item = (spot.width and view.height or view.width) * scale / k
	gap = floor(gap / scale + 0.5) * scale
	local length = n * item + (n - 1) * gap / k
	local thick, least = item, item
	if spot.width then
		local base = view.width * scale / k
		least = base * BAR_WIDTH_MIN / 100
		thick = Clamp(spot.width, least, base * BAR_WIDTH_MAX / 100)
	end
	local rect = Shape(spot, length, thick)
	for _ = 1, SLIDES do
		local ok, hit = Clear(rect, others, rw, rh)
		if ok then
			return rect
		end
		if spot.trim and hit and hit.r + VIEWER_CLEAR > rect.l and hit.r + VIEWER_CLEAR < rect.r - least then
			rect.l = hit.r + VIEWER_CLEAR
		elseif spot.slide and hit and hit.l < rect.r and hit.l > rect.l - item then
			local shift = rect.r - (hit.l - VIEWER_CLEAR)
			rect.l, rect.r = rect.l - shift, rect.r - shift
		else
			return nil
		end
	end
end

local function Search(view, spots, n, k, others, rw, rh, least)
	for _, spot in ipairs(spots) do
		local base = spot.width and view.height or view.width
		local minimum = base * VIEWER_SIZE_MIN / 100 / k
		local cap = max(view.cap, minimum)
		if not spot.width then
			local step = floor((view.cap * k / base * 100 - VIEWER_SIZE_MIN) / VIEWER_SIZE_STEP + 0.5)
			cap = base * Clamp(VIEWER_SIZE_MIN + step * VIEWER_SIZE_STEP, VIEWER_SIZE_MIN, VIEWER_SIZE_MAX) / 100 / k
		end
		for step = VIEWER_SIZE_MAX, VIEWER_SIZE_MIN, -VIEWER_SIZE_STEP do
			local scale = step / 100
			local thick = (spot.width and view.height or view.width) * scale / k
			if thick <= cap + 0.01 and thick >= least - 0.01 then
				for _, gap in ipairs(spot.gaps) do
					local rect = Try(view, spot, n, scale, gap, k, others, rw, rh)
					if rect then
						return spot, step, gap, rect
					end
				end
			end
		end
	end
end

local function Most(view, spots, n, k, others, rw, rh)
	local best, most, rect = spots[1], 0, nil
	local scale = VIEWER_SIZE_MIN / 100
	for _, spot in ipairs(spots) do
		local gap = spot.gaps[#spot.gaps]
		for m = n - 1, most + 1, -1 do
			local fit = Try(view, spot, m, scale, gap, k, others, rw, rh)
			if fit then
				best, most, rect = spot, m, fit
				break
			end
		end
	end
	return best, most, rect
end

local function Viewer(group, k, rw, rh, boxes, others, notes, chosen)
	local enum = Enum
	local indices, setting = enum.EditModeCooldownViewerSystemIndices, enum.EditModeCooldownViewerSetting
	local view = VIEWERS[group]
	if not (boxes[view.key] and IsTable(indices) and IsTable(setting) and indices[view.index] ~= nil) then
		return nil
	end
	local bars = group == "bars"
	local n = max(VIEWER_MIN_ITEMS, EditMode.Tracked(group))
	local spots = Spots(group, boxes, chosen.buffs)
	local spot, percent, gap, rect = Search(view, spots, n, k, others, rw, rh, view.floor)
	if not spot then
		spot, percent, gap, rect = Search(view, spots, n, k, others, rw, rh, 0)
	end
	if not spot then
		local _, most = Most(view, spots, n, k, others, rw, rh)
		notes[#notes + 1] = { group = group, count = n, fits = most }
		return nil
	end
	others[#others + 1] = rect
	chosen[group] = { spot = spot, rect = rect }
	local settings = {}
	if setting.IconSize ~= nil then
		settings[setting.IconSize] = (percent - VIEWER_SIZE_MIN) / VIEWER_SIZE_STEP
	end
	if setting.IconPadding ~= nil then
		settings[setting.IconPadding] = view.offset + floor(gap / (percent / 100) + 0.5)
	end
	local orientation, direction = enum.CooldownViewerOrientation, enum.CooldownViewerIconDirection
	if not bars and IsTable(orientation) and setting.Orientation ~= nil then
		settings[setting.Orientation] = spot.across and orientation.Horizontal or orientation.Vertical
	end
	if not bars and IsTable(direction) and setting.IconDirection ~= nil then
		settings[setting.IconDirection] = direction.Right
	end
	if bars and setting.BarWidthScale ~= nil then
		local width = floor(Clamp((rect and rect.r - rect.l or spot.width) * k / (view.width * percent / 100) * 100, BAR_WIDTH_MIN, BAR_WIDTH_MAX) + 0.5)
		settings[setting.BarWidthScale] = width - BAR_WIDTH_MIN
	end
	local label = bars and "Blizzard's tracked buff bars" or "Blizzard's tracked buff icons"
	local x = rect and (spot.right and rect.r or rect.l) or spot.x
	return { label = label, system = enum.EditModeSystem.CooldownViewer, index = indices[view.index], point = spot.right and "BOTTOMRIGHT" or "BOTTOMLEFT", x = x * k, y = rect.b * k, settings = settings }
end

local function RowRect(point, slot, n, lines, item, pad)
	local across = ceil(n / lines)
	local w, h = across * item + (across - 1) * pad, lines * item + (lines - 1) * pad
	local l = point == "BOTTOM" and (slot.l + slot.r - w) / 2 or point == "BOTTOMRIGHT" and slot.r - w or slot.l
	return { l = l, b = slot.b, r = l + w, t = slot.b + h }, across
end

local function RowFit(row, slot, n, k, others, rw, rh)
	local height, gap, _, _, centre = Layouts.CooldownGrid(row.key, ns.HudStyle.Current())
	for lines = 1, ROW_LINES do
		for _, point in ipairs(centre > 0 and SPLIT_SPOTS or row.spots) do
			for step = VIEWER_SIZE_MAX, VIEWER_SIZE_MIN, -VIEWER_SIZE_STEP do
				local item = row.size * step / 100 / k
				if item <= height + 0.01 or step == VIEWER_SIZE_MIN then
					local wanted = Clamp(floor(gap * k * 100 / step + 0.5) + PADDING_OFFSET, PADDING_OFFSET, PADDING_MAX)
					for _, padding in ipairs({ wanted, PADDING_OFFSET }) do
						local rect, across = RowRect(point, slot, n, lines, item, (padding - PADDING_OFFSET) * step / 100 / k)
						if across <= ICON_LIMIT_MAX and Clear(rect, others, rw, rh) then
							return rect, step, padding, across, point
						end
					end
				end
			end
		end
	end
end

local function Rows(name, k, rw, rh, notes)
	local enum = Enum
	local indices, setting = enum.EditModeCooldownViewerSystemIndices, enum.EditModeCooldownViewerSetting
	local orientation, direction = enum.CooldownViewerOrientation, enum.CooldownViewerIconDirection
	local places, placed = {}, {}
	if enum.EditModeSystem.CooldownViewer == nil or not (IsTable(indices) and IsTable(setting)) then
		return places
	end
	for _, group in ipairs(ROW_ORDER) do
		local row = ROWS[group]
		local slot = Native(group) and indices[row.index] ~= nil and Box(name, row.key, rw, rh, true)
		if slot then
			local others = Others(name, rw, rh, { [row.key] = true, ["cooldowns.buffs"] = true, ["cooldowns.bars"] = true })
			for _, rect in ipairs(placed) do
				others[#others + 1] = rect
			end
			local n = max(VIEWER_MIN_ITEMS, EditMode.Tracked(group))
			local rect, percent, padding, across, point = RowFit(row, slot, n, k, others, rw, rh)
			if rect then
				placed[#placed + 1] = rect
				local settings = {}
				if setting.Orientation ~= nil and IsTable(orientation) then
					settings[setting.Orientation] = orientation.Horizontal
				end
				if setting.IconDirection ~= nil and IsTable(direction) then
					settings[setting.IconDirection] = direction.Right
				end
				if setting.IconLimit ~= nil then
					settings[setting.IconLimit] = across
				end
				if setting.IconSize ~= nil then
					settings[setting.IconSize] = (percent - VIEWER_SIZE_MIN) / VIEWER_SIZE_STEP
				end
				if setting.IconPadding ~= nil then
					settings[setting.IconPadding] = padding
				end
				local x = point == "BOTTOM" and (rect.l + rect.r) / 2 or point == "BOTTOMRIGHT" and rect.r or rect.l
				places[#places + 1] = { label = row.label, system = enum.EditModeSystem.CooldownViewer, index = indices[row.index], row = group, rect = rect, point = point, x = x * k, y = rect.b * k, settings = settings }
			else
				local most = 0
				for m = n - 1, VIEWER_MIN_ITEMS, -1 do
					if RowFit(row, slot, m, k, others, rw, rh) then
						most = m
						break
					end
				end
				log("Edit Mode: " .. n .. " " .. group .. " cooldowns fit nowhere clear; Blizzard's viewer keeps the place it had")
				notes[#notes + 1] = { group = group, count = n, fits = most }
			end
		end
	end
	return places
end

local function Sink(lane, rects, side, clear, height)
	local moved = true
	while moved do
		moved, lane.b = false, lane.t - height
		for _, o in ipairs(rects) do
			if lane.l < o.r + side and o.l - side < lane.r and lane.b < o.t + clear and o.b - clear < lane.t then
				lane.t, moved = o.b - clear, true
			end
		end
	end
	return lane
end

local function Warning(name, k, rw, rh, others, chosen)
	local system, sigil = Enum.EditModeSystem.RaidWarning, Box(name, "unitframes.target", rw, rh)
	local rects = {}
	local left, right = Box(name, "chat.main", rw, rh), Box(name, "minimap.main", rw, rh)
	if system == nil or not (sigil and left and right) then
		return nil
	end
	local frame = RaidWarningFrame
	local width = IsTable(frame) and Fn(frame, "GetWidth") and frame:GetWidth()
	local clear, half, height = Layouts.SIGIL_CLEAR, (Plain(width) and width or WARNING_WIDTH) / k / 2, WARNING_HEIGHT / k
	for _, rect in ipairs(others) do
		if not (rect.quests or rect.passing) then
			rects[#rects + 1] = rect
		end
	end
	for _, pick in pairs(chosen) do
		rects[#rects + 1] = pick.rect
	end
	local high = sigil.b > rh / 2
	if high then
		local place, own = Positions(name)["unitframes.target"], Layouts.Style(name, "unitframes.target")
		if own and own.width and own.height then
			local l, b, r, t = Layouts.Rect({ width = own.width, height = own.height }, place, rw, rh)
			rects[#rects + 1] = { l = l, b = b, r = r, t = t }
		end
		rects[#rects + 1] = Box(name, "unitframes.castbar.target", rw, rh)
	end
	local loose = {}
	for _, o in ipairs(rects) do
		if not o.group then
			loose[#loose + 1] = o
		end
	end
	local best
	local top, low = rh * (1 - WARNING_TOP), high and rh / 2 or sigil.t + clear
	for pass, list in ipairs(high and { rects, rects, loose } or { rects }) do
		local side = pass == 1 and clear or WARNING_SIDE
		local xs = { rw / 2 }
		for _, o in ipairs(list) do
			xs[#xs + 1], xs[#xs + 2] = o.r + side + half, o.l - side - half
		end
		for _, x in ipairs(xs) do
			if x - half >= left.r and x + half <= right.l then
				local lane = Sink({ l = x - half, r = x + half, t = top, x = x }, list, side, clear, height)
				if lane.b >= low and (not best or lane.t > best.t or (lane.t == best.t and abs(x - rw / 2) < abs(best.x - rw / 2))) then
					best = lane
				end
			end
		end
		if best then
			break
		end
	end
	if not best then
		log("Edit Mode: no free band between the rails holds the raid warnings; they stay where Edit Mode puts them")
		return nil
	end
	return { label = "the raid and boss warnings", system = system, stamp = "warnings", point = "TOP", x = best.x * k, y = best.t * k, settings = {} }
end

local function Places(name, story, notes)
	local enum, k = Enum, Factor()
	local places = {}
	local tracker = EditMode.TrackerPlace(story.tracker)
	local trackerSettings = {}
	local trackerSetting = IsTable(enum.EditModeObjectiveTrackerSetting) and enum.EditModeObjectiveTrackerSetting.Height
	if trackerSetting ~= nil and trackerSetting ~= false then
		local height = (story.tracker.top - story.tracker.bottom) * k
		trackerSettings[trackerSetting] = Clamp(floor((height - TRACKER_HEIGHT_MIN) / TRACKER_HEIGHT_STEP), 0, TRACKER_HEIGHT_STEPS)
	end
	places[#places + 1] = { label = "the objective tracker", system = enum.EditModeSystem.ObjectiveTracker, stamp = "tracker", x = tracker.x * k, y = tracker.y * k, settings = trackerSettings }
	local meterSystem = enum.EditModeSystem.DamageMeter
	local position = Positions(name)["meters.damage"]
	local w, h = Layouts.Footprint(name, "meters.damage")
	if meterSystem ~= nil and position and w then
		local rw, rh = Setup.RootSize()
		local l, _, _, t = Layouts.Rect({ width = w, height = h }, position, rw, rh)
		local settings = {}
		local meter = enum.EditModeDamageMeterSetting
		if IsTable(meter) and meter.FrameWidth ~= nil and meter.FrameHeight ~= nil then
			settings[meter.FrameWidth] = floor(Clamp(w * k, METER_WIDTH_MIN, METER_WIDTH_MAX) - METER_WIDTH_MIN + 0.5)
			settings[meter.FrameHeight] = floor(Clamp(h * k, METER_HEIGHT_MIN, METER_HEIGHT_MAX) - METER_HEIGHT_MIN + 0.5)
		end
		places[#places + 1] = { label = "Blizzard's damage meter", system = meterSystem, stamp = "meter", x = l * k, y = t * k, settings = settings }
	end
	local rw, rh = Setup.RootSize()
	local map = enum.EditModeSystem.DurabilityFrame and Box(name, "minimap.main", rw, rh)
	if map then
		places[#places + 1] = { label = "the durability doll", system = enum.EditModeSystem.DurabilityFrame, stamp = "durability", point = "TOPRIGHT", x = (map.l - Layouts.GAP) * k, y = (map.t - DURABILITY_TOP) * k, settings = {} }
	end
	local rows = Rows(name, k, rw, rh, notes)
	for _, place in ipairs(rows) do
		places[#places + 1] = place
	end
	local chosen = {}
	if enum.EditModeSystem.CooldownViewer ~= nil then
		local others, boxes = Others(name, rw, rh), {}
		for _, place in ipairs(rows) do
			others[#others + 1] = place.rect
		end
		for key in pairs(Positions(name)) do
			boxes[key] = Box(name, key, rw, rh)
		end
		for _, place in ipairs(rows) do
			boxes[ROWS[place.row].key] = place.rect
		end
		local function Arrange(spare, order)
			local list, out, told, picks = {}, {}, {}, {}
			for i, box in ipairs(others) do
				list[i] = box
			end
			for _, key in ipairs(spare and SPARE or {}) do
				list[#list + 1] = boxes[key]
			end
			for _, group in ipairs(order) do
				out[#out + 1] = Viewer(group, k, rw, rh, boxes, list, told, picks)
			end
			return out, told, picks
		end
		local viewers, told
		for _, spare in ipairs({ true, false }) do
			for _, order in ipairs({ { "buffs", "bars" }, { "bars", "buffs" } }) do
				local out, refused, picked = Arrange(spare, order)
				if #refused == 0 then
					viewers, told, chosen = out, refused, picked
					break
				end
			end
			if viewers then
				break
			end
		end
		if not viewers then
			viewers, told, chosen = Arrange(false, { "bars", "buffs" })
			table.sort(told, function(a, b) return a.group > b.group end)
		end
		for _, place in ipairs(viewers) do
			places[#places + 1] = place
		end
		for _, note in ipairs(told) do
			log("Edit Mode: " .. note.count .. " tracked " .. note.group .. " fit nowhere clear; Blizzard's viewer keeps the place it had")
			notes[#notes + 1] = note
		end
	end
	for _, place in ipairs(rows) do
		chosen[place.row] = { rect = place.rect }
	end
	places[#places + 1] = Warning(name, k, rw, rh, Others(name, rw, rh), chosen)
	return places
end

EditMode.Places, EditMode.Rows = Places, Rows
