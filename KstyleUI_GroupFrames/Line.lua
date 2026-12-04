-- Line.lua: the thin-line party row under Medallions: the medallion disc, the name in capitals in the label face over a 2-unit health line, a thin power line under it and a round threat halo on the disc.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Theme = K.Widgets, K.Tokens, K.Theme
local Settings, Style, Geometry, Unit, Medallions = ns.Settings, ns.Style, ns.Geometry, ns.Unit, ns.Medallions

local Line = {}
ns.Line = Line

local LINE = Widgets.LINE_BAR
local NAME_GAP = 4
local POWER_GAP = 3
local POWER_SHARE = 0.41
local LANE_GAP, LANE_MIN = 3, 1
local HALO_SHARE, HALO_ALPHA = 1.7, 0.9
local HALO_SUBLEVEL = 1
local CENTRE_PIECE = 5
local OUTLINE = "OUTLINE"
local NAME_SLACK = 1
local RUN_KEEP = 0.5
local EPS = 1e-6
Line.LINE, Line.NAME_GAP, Line.POWER_GAP, Line.POWER_SHARE, Line.LANE_GAP, Line.HALO_SHARE = LINE, NAME_GAP, POWER_GAP, POWER_SHARE, LANE_GAP, HALO_SHARE
Line.NAME_SLACK, Line.RUN_KEEP = NAME_SLACK, RUN_KEEP

local switched = nil
function Line.Wanted(f)
	local cfg = Settings.current
	local k = cfg.party
	if switched == nil or not InCombatLockdown() then
		switched = k.line == true
	end
	return f.kind == "party" and switched and k.portrait == true and k.textLayout == "ABOVE"
		and cfg.health.orientation ~= "VERTICAL" and Medallions.Active() == true
end

function Line.Sides()
	local p = Settings.current.prediction
	local shield = p.shieldPlace == "TOP" and "TOP" or "BOTTOM"
	return shield, shield == "TOP" and "BOTTOM" or "TOP"
end

local function Thickness(f, lines)
	return math.min(lines * Widgets.Border(f), Widgets.Snap(f, LINE))
end

function Line.Room(f, side)
	local p = Settings.current.prediction
	local shield, eaten = Line.Sides()
	local px, room = Widgets.Border(f), 0
	if p.shield and shield == side then
		room = px + Thickness(f, p.shieldLines)
	end
	if p.healAbsorbLine and eaten == side then
		room = math.max(room, px + Thickness(f, p.healAbsorbLines > 0 and p.healAbsorbLines or p.shieldLines))
	end
	return room
end

local function Disc(rect, disc)
	return rect.left + rect.width <= disc.left + disc.width + EPS
end

local function Overlap(a, b)
	return b.top < a.top + a.height - EPS and b.top + b.height > a.top + EPS
		and b.left < a.left + a.width - EPS and b.left + b.width > a.left + EPS
end

local function Run(top, left, right, share, block, above, under)
	local full = (right - left) * share
	local rect = { left = left, top = top, width = full, height = LINE }
	above, under = above or 0, under or 0
	if block and Overlap({ left = left, top = top - above, width = full, height = LINE + above + under }, block) then
		local gap = Tokens.Size("gapTiny")
		local before, after = math.min(full, block.left - gap - left), block.left + block.width + gap
		local beyond = (right - after) * share
		if beyond > before then
			rect.left, rect.width = after, beyond
		else
			rect.width = before
		end
	end
	return rect.width >= full * RUN_KEEP - EPS and rect or nil
end

function Line.Parts(out, w, h, o, f)
	local disc, bar, name = out.portrait, out.health, out.name
	local below = Settings.current.names.bottom == true
	local left, right = disc.left + disc.width, w - Geometry.PAD
	local nameGap = NAME_GAP + Line.Room(f, below and "BOTTOM" or "TOP")
	local far = Line.Room(f, below and "TOP" or "BOTTOM")
	local block, heals = out.block, out.healRow
	local timed, healTimed = block and ns.Auras.TimerRoom(f, block.size) or 0, heals and ns.Auras.TimerRoom(f, heals.height) or 0
	local function Height(rect)
		return rect.height + (rect == block and timed or rect == heals and healTimed or 0)
	end
	local function OnName(rect)
		return not Disc(rect, disc) and rect.top < name.top + name.height - EPS and rect.top + rect.height <= bar.top + EPS
	end
	local icons, shown = out.icons or {}, Settings.current.icons
	local role, marker = shown.role and icons.role or nil, shown.marker and not out.tidyLanes and icons.marker or nil
	local riders = {}
	for _, rect in pairs({ heals, out.lane, out.indicatorLane, block, role, marker }) do
		if OnName(rect) then
			riders[#riders + 1] = rect
		end
	end
	local nameSize = Settings.current.party.nameSize
	local text = math.max(name.height + math.max(0, Widgets.FontSize(f.name, nameSize) - nameSize), o.rowSize and o.rowSize + Style.NAME_LINE_EXTRA or 0)
	local toLine, outward = below and 0 or text, (below and text or 0) - NAME_SLACK
	local reach = NAME_GAP - LANE_MIN
	for _, rect in ipairs(riders) do
		local rise, fall = name.top - rect.top, rect.top - name.top + Height(rect)
		toLine = math.max(toLine, (below and rise or fall) + NAME_SLACK - reach)
		outward = math.max(outward, (below and fall or rise) - NAME_SLACK)
	end
	local need = nameGap + toLine + outward
	local top = disc.top + disc.height / 2 - LINE / 2
	top = below and math.min(top, h - need - LINE) or math.max(top, need)
	local power
	if out.power then
		local drop = POWER_GAP + far
		power = below and top - drop - LINE or top + LINE + drop
	end
	local drawn, nudge = Widgets.Snap(f, LINE), Widgets.Border(f) / 2
	local high, low = (below and top - far or top) - nudge, (below and top + drawn or top + drawn + far) + nudge
	if high < 0 or low > h or (power and (power - nudge < 0 or power + drawn + nudge > h)) then
		return out
	end
	local nameTop = below and top + LINE + nameGap + toLine or top - nameGap - toLine
	local dy = nameTop - name.top
	local function Far(rect)
		if below then
			local at = math.max(0, top - LANE_GAP - far - Height(rect))
			return at + Height(rect) <= top - far - LANE_MIN + EPS and at or nil
		end
		local at = math.min(top + LINE + LANE_GAP + far, h - Height(rect))
		return at >= top + LINE + far + LANE_MIN - EPS and at or nil
	end
	local function Inside(rect, at)
		return math.max(0, math.min(at, h - Height(rect)))
	end
	local function End(rect)
		return Inside(rect, top + LINE / 2 - Height(rect) / 2)
	end
	local plan = {}
	local k = Settings.current.party
	local function Drawn(rect, at)
		local x = rect == block and k.auraX or rect == heals and k.buffX or 0
		local y = rect == block and k.auraY or rect == heals and k.buffY or 0
		return { left = rect.left + x, top = at - y, width = rect.width, height = Height(rect) }
	end
	local placed = { { left = name.left, top = nameTop, width = name.width, height = name.height } }
	local textLeft = name.left + name.width
	if o.rowSize and out.healthText.right > textLeft then
		placed[2] = { left = textLeft, top = nameTop, width = out.healthText.right - textLeft, height = o.rowSize }
	end
	local function Place(rect, at)
		plan[rect] = at
		placed[#placed + 1] = Drawn(rect, at)
	end
	local onName = {}
	for _, rect in ipairs(riders) do
		Place(rect, Inside(rect, rect.top + dy))
		onName[rect] = true
	end
	local function Clear(rect, at)
		if not at then
			return nil
		end
		local moved = Drawn(rect, at)
		if timed > 0 and rect == block and moved.top + moved.height > h + EPS then
			return nil
		end
		for _, other in ipairs(placed) do
			if Overlap(moved, other) then
				return nil
			end
		end
		return at
	end
	for _, rect in pairs({ out.lane, out.indicatorLane, block, role, marker }) do
		if not Disc(rect, disc) and not onName[rect] then
			local at = Clear(rect, Far(rect)) or (rect == block and Clear(rect, rect.top)) or Clear(rect, End(rect))
			if not at then
				return out
			end
			Place(rect, at)
		end
	end
	local moved = block and Drawn(block, plan[block] or block.top)
	local healthRect = Run(top, left, right, 1, moved, Line.Room(f, "TOP"), Line.Room(f, "BOTTOM"))
	if not healthRect then
		return out
	end
	local powerRect
	if power then
		powerRect = Run(power, left, right, POWER_SHARE, moved)
		if not (powerRect and Clear(powerRect, powerRect.top)) then
			return out
		end
		placed[#placed + 1] = powerRect
	end
	if heals and not onName[heals] then
		local beyond = power and (below and power - LANE_GAP - Height(heals) or power + LINE + LANE_GAP)
		local at = Clear(heals, Far(heals)) or (beyond and beyond >= 0 and beyond + Height(heals) <= h and Clear(heals, beyond))
		if not at then
			return out
		end
		Place(heals, at)
	end
	if heals then
		local drawnHeals, above = Drawn(heals, plan[heals]), Line.Room(f, "TOP")
		local hull = { left = healthRect.left, top = healthRect.top - above, width = healthRect.width, height = healthRect.height + above + Line.Room(f, "BOTTOM") }
		if Overlap(drawnHeals, hull) or (powerRect and Overlap(drawnHeals, powerRect)) then
			return out
		end
	end
	for rect, at in pairs(plan) do
		rect.top = at
	end
	if out.healthText and out.healthText.top then
		out.healthText.top = out.healthText.top + dy
	end
	out.name = placed[1]
	out.health = healthRect
	if powerRect then
		out.power = powerRect
	end
	local pinTop = below and 0 or top - nameGap
	out.line, out.pinTop, out.rowText = true, pinTop, text
	out.pinRoom = (below and top + LINE + nameGap or h) - pinTop
	return out
end

local namesBelow = Geometry.NamesBelow
function Geometry.NamesBelow(out, h)
	if not out.line then
		return namesBelow(out, h)
	end
	out.below = true
end

local function LinePower(o)
	local own = {}
	for key, value in pairs(o) do
		own[key] = value
	end
	own.powerHeight = LINE
	return own
end

local lining = nil
local button = Geometry.Button
function Geometry.Button(w, h, o)
	local out = button(w, h, o)
	if not lining then
		return out
	end
	local slab = o.power and button(w, h, LinePower(o)) or out
	if slab.portrait and slab.name and not slab.nameInside and not slab.overlay then
		local lined = Line.Parts(slab, w, h, o, lining)
		if lined.line then
			return lined
		end
	end
	return out
end

local function Finish(f, parts)
	local on = parts.line == true
	if on or f.lineFinish then
		f.lineFinish = on or nil
		local finish = on and "line" or nil
		f.health:SetFinish(finish)
		f.power:SetFinish(finish)
	end
end
table.insert(Style.appliers, 2, Finish)

local function PinBox(f, parts)
	if f.linePinFor == parts then
		return
	end
	f.linePinFor = parts
	local on = parts.line == true
	if on and not f.linePin then
		f.linePin = CreateFrame("Frame", nil, f)
	end
	f.pinBox = on and f.linePin or nil
	if on then
		local box, health, Snap = f.linePin, parts.health, Widgets.Snap
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", f, "TOPLEFT", Snap(f, health.left), -Snap(f, parts.pinTop))
		box:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", Snap(f, health.left + health.width), -Snap(f, parts.pinTop + parts.pinRoom))
	end
end

local placeRowEnd = Style.PlaceRowEnd
function Style.PlaceRowEnd(f, ...)
	if f.parts then
		PinBox(f, f.parts)
	end
	return placeRowEnd(f, ...)
end

local apply = Style.Apply
function Style.Apply(f, ...)
	lining = Line.Wanted(f) and f or nil
	apply(f, ...)
	lining = nil
end

local function Cased(f)
	local name = f.lineName
	return f.parts and f.parts.line and K.Locale.Upper(name) or name
end

local setName = ns.Names.Set
function ns.Names.Set(f, name, ...)
	f.lineName = type(name) == "string" and not Unit.IsSecret(name) and name or nil
	return setName(f, f.lineName and Cased(f) or name, ...)
end

local function Recase(f)
	if f.lineName and f.rawName ~= Cased(f) then
		ns.Names.Set(f, f.lineName)
	end
end

local function Pieces(glow, shown)
	local slice = glow.slice
	for i = 1, 9 do
		local piece = rawget(slice, i)
		if piece then piece:SetShown(shown and i ~= CENTRE_PIECE) end
	end
end

local function Plain(v)
	return type(v) == "number" and not Unit.IsSecret(v)
end

local function Tint(f)
	local own = f.threatGlow.colorRGB
	if own and Plain(own[1]) and Plain(own[2]) and Plain(own[3]) then
		f.lineHalo:SetVertexColor(own[1], own[2], own[3], HALO_ALPHA)
	end
end

local function Place(f)
	local halo = f.lineHalo
	halo:ClearAllPoints()
	halo:SetAllPoints(f.threat)
end

local function NewHalo(f)
	local glow, threat = f.threatGlow, f.threat
	local halo = glow.holder:CreateTexture(nil, "BACKGROUND", nil, HALO_SUBLEVEL)
	halo:SetTexture((Tokens.Texture("glow")))
	halo:SetBlendMode("ADD")
	halo:Hide()
	f.lineHalo = halo
	local paint = glow.SetColorRGB
	glow.SetColorRGB = function(self, r, g, b)
		paint(self, r, g, b)
		if f.lineHaloOn then Tint(f) end
	end
	threat:HookScript("OnShow", function()
		if f.lineHaloOn and not halo:IsRectValid() then Place(f) end
	end)
	return halo
end

local function HaloOff(f)
	if not f.lineHaloOn then
		return
	end
	f.lineHaloOn = nil
	f.lineHalo:Hide()
	f.threat:ClearAllPoints()
	f.threat:SetAllPoints(f)
	Pieces(f.threatGlow, true)
end

local function HaloOn(f, disc)
	local halo = f.lineHalo or NewHalo(f)
	local threat, Snap = f.threat, Widgets.Snap
	local size = Snap(f, disc.width * HALO_SHARE)
	threat:ClearAllPoints()
	threat:SetPoint("CENTER", f, "TOPLEFT", Snap(f, disc.left + disc.width / 2), -Snap(f, disc.top + disc.height / 2))
	threat:SetSize(size, size)
	Place(f)
	if not f.lineHaloOn then
		f.lineHaloOn = true
		Pieces(f.threatGlow, false)
		halo:Show()
	end
	Tint(f)
end

local function Face(f)
	local fit = f.nameFit
	if not fit then
		return
	end
	local text = Settings.current.text
	local face = Theme.FollowsKit(text.nameFont) and Widgets.LabelFace() or fit.path
	local outline = text.nameOutline == "NONE" and (Widgets.Readability("worldText") and OUTLINE or "NONE") or text.nameOutline
	fit.set = function(region, size)
		Style.SetFont(region, face, size, outline)
	end
	fit.set(f.name, fit.size)
	ns.Names.Apply(f)
end

local function Shown(f)
	local shown = f:IsVisible()
	return not Unit.IsSecret(shown) and shown == true
end

local function OnShow(f)
	if f.lineStale then
		f.lineStale = nil
		Widgets.Reanchor(f)
	end
end

local function Settle(f)
	if not f.lineHooked then
		f.lineHooked = true
		f:HookScript("OnShow", OnShow)
	end
	f.lineStale = not Shown(f) or nil
end

local function Applied(f, parts)
	if not parts.line then
		if f.lineOn then
			f.lineOn = nil
			HaloOff(f)
			Recase(f)
			f.lineStale = not Shown(f) or nil
		end
		return
	end
	f.lineOn = true
	if f.medPartyScrim then
		Widgets.ShowSlice(f.medPartyScrim, false)
	end
	Widgets.Halo(f.name, false)
	Face(f)
	Recase(f)
	HaloOn(f, parts.portrait)
	Settle(f)
end
Style.appliers[#Style.appliers + 1] = Applied
