-- Geometry.lua: where a unit frame's portrait, glass panel, bars and texts sit, as pure maths over its settings and size.
local _, ns = ...

local Format, Settings = ns.Format, ns.Settings

local Geometry = {}
ns.Geometry = Geometry

local max, min, ceil, floor = math.max, math.min, math.ceil, math.floor
local MOCK_PX = 1 / KstyleUI.Scale.DEFAULT_USER_SCALE
local TEXT_FLOOR = KstyleUI.Scale.TEXT_FLOOR

local PORTRAIT_GAP = 0
local PAD_X, PAD_TOP, PAD_BOTTOM = 6, 4, 2
local GAP_SHARE, BOTTOM_SHARE = 0.1, 0.14
local POWER_SHARE = 0.37
local LINE_GAP = 2
local PAD_LIMIT = 0.4
local COMPACT_PAD = 3
local GAP = 2
local ROW_GAP = 1
local TEXT_GAP = 4
local NAME_EXTRA = 3
local ROW_SHARE = 0.85
local GLYPH_SHARE = 0.7
local SNAP_SLACK = 1.5
local DETAIL_SHARE = 0.85
local ROW_DETAIL_EM = 6.4
local NAME_SHOWN_EM = 2
local FULL_MIN_HEIGHT = 36
local BADGE_MIN = 14
local SHAPE = {
	chamfered = { share = 0.36, across = 0.19, up = 0.125, inner = 0.147, outer = 0.2, inset = 2, top = 0.15 },
	round = { share = 0.37, across = 0.196, up = 0.196, inner = 0.085, outer = 0.15, insetShare = 0.06, top = 0.095, textShare = 0.28 },
}

local function Shape(s)
	return SHAPE[s.portraitShape] or SHAPE.chamfered
end

local function HealthH(s, own)
	return (s.healthHeight or 0) > 0 and s.healthHeight or own
end
local LEVEL_COLUMN = 2.6
local MIN_HEALTH = 2
local MAX_COLUMN_SHARE = 0.5
local VALUES_SHARE = 0.6

Geometry.TEXT_GAP = TEXT_GAP
Geometry.FULL_MIN_HEIGHT = FULL_MIN_HEIGHT
Geometry.DETAIL_SHARE = DETAIL_SHARE
Geometry.BOSS_COUNT, Geometry.BOSS_GAP = 5, 6

local function Rect(x, y, w, h)
	return { x = x, y = y, w = max(0, w), h = max(0, h) }
end

local function Size(s, element, scale)
	local fonts = s.fonts and s.fonts[element]
	return (fonts and fonts.size or 11) * scale
end

local SIZE_OF = { sub = "health", caption = "level" }

local function DrawnSize(s, element, scale)
	local drawn = s.drawn and s.drawn[element]
	return max(drawn or Size(s, SIZE_OF[element] or element, scale), s.textFloor or TEXT_FLOOR)
end

local function TextH(size)
	return size + NAME_EXTRA
end

local function NumberWidths(s, scale)
	local n = s.number
	if n then return s.powerPercentSign and n.signed or n.bare, n.bare, n.size, n.first, n.least end
	local size = DrawnSize(s, s.form == "slab" and "level" or "power", scale)
	local bare = Format.FitWidth(s.powerText, size, true)
	return s.powerPercentSign and Format.FitWidth(s.powerText, size) or bare, bare, size, Format.FitWidth("current", size)
end

local PERCENT_FORMATS = { auto = true, percent = true }

local function NumberSpot(s, scale, places, last)
	local signed, bare, _, first = NumberWidths(s, scale)
	for _, need in ipairs({ signed, bare }) do
		for _, spot in ipairs(places) do
			if spot.w >= need and (need == bare or not spot.bareOnly) then return spot, need < signed, need end
		end
	end
	local need = last.w >= signed and not last.bareOnly and signed or bare
	local least = PERCENT_FORMATS[s.powerText] and need or min(need, first)
	if last.w < least then
		local x, room = last.x + (last.w - least) * (last.grow or 0.5), last.room
		if room and least <= room.w then x = max(room.x, min(x, room.x + room.w - least)) end
		last.x, last.w = x, least
	end
	return last, need < signed, min(need, last.w)
end

local function Column(s, format, size, room)
	return min(Format.ColumnWidth(format or "none", size, s.healthDecimal, s.healthValues), max(0, floor(room * (s.healthValues and VALUES_SHARE or MAX_COLUMN_SHARE))))
end

local function Portrait(out, s, width, height)
	if not s.portrait then
		return 0, width
	end
	local size = max(0, min(height, width / 2))
	if s.portraitSide == "RIGHT" then
		out.portrait = Rect(width - size, 0, size, size)
		return 0, width - size - PORTRAIT_GAP
	end
	out.portrait = Rect(0, 0, size, size)
	return size + PORTRAIT_GAP, width
end

local function Glass(out, s, width, height)
	local portrait = out.portrait
	if not portrait then
		return Rect(0, 0, width, height)
	end
	local shape = Shape(s)
	local inset = out.compact and 0 or min(shape.inset or shape.insetShare * height, height / 4)
	local centre = portrait.x + portrait.w / 2
	if s.portraitSide == "RIGHT" then
		return Rect(0, inset, centre, height - 2 * inset)
	end
	return Rect(centre, inset, width - centre, height - 2 * inset)
end

local function Badge(out, s)
	local portrait = out.portrait
	if not (portrait and s.level) then
		return
	end
	local shape = Shape(s)
	local size = max(BADGE_MIN, ceil(portrait.w * shape.share))
	local across, up = shape.across * portrait.w, shape.up * portrait.h
	local x = portrait.x + across - size / 2
	if s.portraitSide == "RIGHT" then
		x = portrait.x + portrait.w - across - size / 2
	end
	out.badge = Rect(x, portrait.y + portrait.h - up - size / 2, size, size)
end

local function PowerHeight(s, room)
	if not s.power then
		return 0
	end
	return max(0, min(s.powerHeight or 0, room - MIN_HEALTH - GAP))
end

local function PowerRoom(powerH)
	return powerH > 0 and powerH + GAP or 0
end

local function TextRow(x, w, slotY, slotH, size, height)
	local h = min(size + NAME_EXTRA, height)
	local y = max(0, min(slotY + slotH / 2 - h / 2, height - h))
	return Rect(x, y, w, h)
end

local function ColumnX(out, s, height)
	local shape = Shape(s)
	local inner, outer = max(PAD_X, shape.inner * height), max(PAD_X, shape.outer * height)
	local left, right = outer, outer
	if out.portrait and s.portraitSide == "RIGHT" then
		right = inner
	elseif out.portrait then
		left = inner
	end
	local limit = PAD_LIMIT * out.panel.w
	if left + right > limit then
		left, right = left * limit / (left + right), right * limit / (left + right)
	end
	return out.panel.x + left, max(0, out.panel.w - left - right)
end

local function BelowPortrait(out, y, h)
	local portrait, panel = out.portrait, out.panel
	if not (portrait and y >= portrait.y + portrait.h) then return nil end
	local l, r = min(panel.x, portrait.x), max(panel.x + panel.w, portrait.x + portrait.w)
	return Rect(l, y, max(0, r - l), h)
end

local function Full(out, s, scale, height)
	local glass, shape = out.glass, Shape(s)
	local ix, iw = ColumnX(out, s, height)
	local top = glass.y
	local bottom = glass.y + glass.h - max(PAD_BOTTOM, floor(BOTTOM_SHARE * glass.h + 0.5))
	local room = max(0, bottom - top)
	local powerH = PowerHeight(s, max(0, room - PAD_TOP))
	local healthSize, powerSize = Size(s, "health", scale), Size(s, "power", scale)
	local healthText = (s.healthText or "none") ~= "none"
	local trackMin = healthText and max(MIN_HEALTH, ceil(healthSize * ROW_SHARE)) or MIN_HEALTH
	local detail = s.healthText == "both"
	local powerText = powerH > 0 and (s.powerText or "none") ~= "none"
	local rowH = max(ceil(max(detail and healthSize * DETAIL_SHARE or 0, powerText and powerSize or 0) * ROW_SHARE), powerH)
	local nameSize = s.name and Size(s, "name", scale) or 0
	local nameH = ceil(nameSize * ROW_SHARE)
	local function Need(pad, gap, name, row)
		local n = pad + trackMin
		if name > 0 then
			n = n + name + gap
		end
		if row > 0 then
			n = n + row + gap
		end
		return n
	end
	local nameNeed = powerH > 0 and nameH > 0 and ceil(nameSize * GLYPH_SHARE) or nameH
	if rowH > 0 and Need(PAD_TOP, ROW_GAP, nameNeed, rowH) > room then
		if powerH > 0 and s.powerChosen then return false end
		rowH = 0
	end
	if nameH > 0 and Need(PAD_TOP, ROW_GAP, nameH, rowH) > room then
		nameH = room - Need(PAD_TOP, ROW_GAP, 0, rowH) - ROW_GAP
		if nameH < ceil(nameSize * GLYPH_SHARE) then
			nameH = 0
		end
	end
	local pad, gap = max(PAD_TOP, shape.top * glass.h), max(ROW_GAP, GAP_SHARE * glass.h)
	local over = Need(pad, gap, nameH, rowH) - room
	if over > 0 then
		local gaps = (nameH > 0 and 1 or 0) + (rowH > 0 and 1 or 0)
		local slack = pad - PAD_TOP + gaps * (gap - ROW_GAP)
		local t = slack > 0 and max(0, 1 - over / slack) or 0
		pad, gap = PAD_TOP + (pad - PAD_TOP) * t, ROW_GAP + (gap - ROW_GAP) * t
	end
	local y, displaced = bottom, false
	if rowH > 0 then
		local rowY = y - rowH
		local left, right = ix, ix + iw
		if powerH > 0 then
			local powerW = floor(iw * POWER_SHARE)
			out.power = Rect(ix, rowY + (rowH - powerH) / 2, powerW, powerH)
			left = ix + powerW + TEXT_GAP
		end
		local rest = max(0, right - left)
		local half = max(0, (rest - TEXT_GAP) / 2)
		local detailSize = healthSize * DETAIL_SHARE
		local detailMin = ROW_DETAIL_EM * detailSize
		local detailW = detail and rest or 0
		if powerText then
			local bar = out.power
			local sharing = (not detail or half >= detailMin) and { x = left, w = detail and half or rest }
			local lane = { x = bar.x + TEXT_GAP, w = max(0, bar.w - 2 * TEXT_GAP) }
			local onBar = { x = bar.x + TEXT_GAP, w = max(0, bar.w - TEXT_GAP) }
			local alone = { x = left, w = rest, bareOnly = true }
			local whole = { x = bar.x + TEXT_GAP, w = max(0, right - bar.x - TEXT_GAP), bareOnly = true }
			local across = { x = ix, w = iw, room = BelowPortrait(out, rowY, rowH) }
			local spot, bare, need = NumberSpot(s, scale, { sharing or lane, onBar, alone, whole }, across)
			out.numberSpot, out.powerBare = spot, bare
			if spot == sharing and detail then
				detailW = half
			elseif spot == alone and detail then
				local remaining = rest - need - TEXT_GAP
				detailW = remaining >= detailMin and remaining or 0
				if detailW > 0 then alone.w = need end
			elseif spot == whole or spot == across then
				detailW = 0
			end
			displaced = detail and detailW == 0
		end
		if detailW > 0 then
			out.healthSub = TextRow(right - detailW, detailW, rowY, rowH, detailSize, height)
		end
		y = rowY - gap
	end
	out.healthMain = out.healthSub ~= nil or displaced
	local trackTop = top + pad
	if nameH > 0 then
		local nameW = iw
		if s.level and not out.portrait then
			local levelSize = Size(s, "level", scale)
			local levelCol = ceil(LEVEL_COLUMN * levelSize)
			nameW = iw - levelCol - TEXT_GAP
			out.levelText = TextRow(ix + iw - levelCol, levelCol, trackTop, nameH, levelSize, height)
		end
		out.name = TextRow(ix, nameW, trackTop, nameH, nameSize, height)
		trackTop = trackTop + nameH + gap
	end
	local trackW = iw
	if healthText then
		local col = Column(s, Format.Shown(s.healthText, out.healthMain), healthSize, iw)
		if shape.textShare then
			col = max(col, floor(iw * shape.textShare))
		end
		if iw - col - TEXT_GAP >= iw * MAX_COLUMN_SHARE then
			trackW = iw - col - TEXT_GAP
			out.healthText = TextRow(ix + iw - col, col, trackTop, y - trackTop, healthSize, height)
		else
			out.healthText = TextRow(ix, iw, trackTop, y - trackTop, healthSize, height)
		end
	end
	out.health = Rect(ix, trackTop, trackW, y - trackTop)
	if rowH > 0 and gap >= LINE_GAP + 1 then
		out.trackLine = Rect(ix, y + LINE_GAP, iw, 1)
	end
	return true
end

local function BarNumber(s)
	local format = s.powerText or "none"
	return s.power and format ~= "none" and format ~= "legacy"
end

local function NumberBox(out, s, scale, spot)
	local _, _, size = NumberWidths(s, scale)
	local power, glass = out.power, out.glass
	local on = spot.row or power
	local h = spot.row and max(on.h, size) or max(on.h, TextH(Size(s, "power", scale)), size)
	local inside = out.chrome and power.y >= glass.y and power.y + power.h <= glass.y + glass.h
	if inside then
		h = max(min(h, glass.h), size)
	end
	local y = on.y + (on.h - h) / 2
	if inside and h <= glass.h then
		y = max(glass.y, min(y, glass.y + glass.h - h))
	end
	return Rect(spot.x, y, spot.w, h)
end

local function Reach(s, scale, element)
	local _, _, size = NumberWidths(s, scale)
	return GLYPH_SHARE / 2 * (size + DrawnSize(s, element, scale)) + SNAP_SLACK * (s.pixel or 1)
end

local function NumberMid(out, s, scale, spot)
	local box = NumberBox(out, s, scale, spot)
	return box.y + box.h / 2
end

local MARKER_EXTRA, MARKER_GAP = 4, 4
Geometry.MARKER_EXTRA, Geometry.MARKER_GAP = MARKER_EXTRA, MARKER_GAP

local function MarkerCut(s, rowTop)
	if not s.raidMarker then return 0 end
	local size = (s.markerSize or 0) > 0 and s.markerSize or (s.iconSize or 12) + MARKER_EXTRA
	return size / 2 > rowTop and size + MARKER_GAP or 0
end

local function Compact(out, s, scale, left, right, height, lead)
	local ix, iw = left + COMPACT_PAD, right - left - 2 * COMPACT_PAD
	local top, bottom = COMPACT_PAD, height - COMPACT_PAD
	local powerH = PowerHeight(s, max(0, bottom - top))
	local healthH = max(0, bottom - top - PowerRoom(powerH))
	out.health = Rect(ix, top, iw, healthH)
	local nameX, textRight = ix + COMPACT_PAD + (lead or 0), ix + iw - COMPACT_PAD
	local span = max(0, textRight - nameX)
	local healthW = min(Column(s, s.healthText, Size(s, "health", scale), iw), span)
	if powerH > 0 then
		out.power = Rect(ix, top + healthH + GAP, iw, powerH)
		local nameFloor = NAME_SHOWN_EM * DrawnSize(s, "name", scale)
		if s.name then healthW = min(healthW, max(0, span - nameFloor - GAP)) end
		if BarNumber(s) then
			local healthCost = healthW > 0 and healthW + GAP or 0
			local nameCost = s.name and min(span - healthCost, nameFloor) + GAP or 0
			local room = span - nameCost
			local across = { x = ix, w = iw, room = BelowPortrait(out, out.power.y, out.power.h) }
			local column = { x = nameX + nameCost, w = max(0, room), grow = 0 }
			local reach = max(Reach(s, scale, "health"), s.name and Reach(s, scale, "name") or 0)
			local clear = NumberMid(out, s, scale, across) >= top + healthH / 2 + reach
			local spot, bare, need = NumberSpot(s, scale, { { w = room - healthCost }, { w = room, bareOnly = true } }, clear and across or column)
			if spot ~= across and healthW > 0 and room - need - GAP <= 0 and NumberMid(out, s, scale, across) >= top + healthH / 2 + (s.name and Reach(s, scale, "name") or 0) then
				spot, bare, need = NumberSpot(s, scale, {}, across)
				healthW = 0
			end
			if spot == across then
				out.numberSpot, out.powerBare = across, bare
			else
				local edge = spot == column and column.x + column.w or textRight
				out.numberSpot, out.powerBare = { x = edge - need, w = need }, bare
				textRight = edge - need - GAP
				healthW = min(healthW, max(0, room - need - GAP))
			end
		end
	end
	if healthW > 0 then
		out.healthText = Rect(textRight - healthW, top, healthW, healthH)
		textRight = textRight - healthW - GAP
	end
	if s.name then
		out.name = Rect(nameX, top, max(0, textRight - nameX), healthH)
	end
end

local V = { ring = 62, ringGap = 16 / 62, disc = 22 / 62, discOut = 4 / 62, health = 12, pillGap = 4, nameGap = 7, captionMin = 300 }
local CAST_LINE, CAST_GAP, BOLD_LINE = 12, 6, 16
local GEM = 7
local SIGIL = { line = 1, bar = 8, cast = 8, castShare = 0.6 }
local CARD = { padX = 18, top = 16, bottom = 14, capGap = 10, nameGap = 6, health = 10, powerGap = 3, powerMax = 6, castGap = 10, gemGap = 8, compact = 84 }
local ROW = { pill = 6, gap = 1, power = 3 }

Geometry.CAST_LINE, Geometry.BOLD_LINE, Geometry.GEM = CAST_LINE, BOLD_LINE, GEM

local function Above(x, w, bottom, size)
	local h = TextH(size)
	local y = max(0, bottom - h)
	return Rect(x, y, w, max(0, bottom - y))
end

local function ValueFormats(format)
	if format == "both" or format == "currentMax" then
		return "current", true
	end
	return format or "none", false
end

local function Vitals(out, s, width, height, scale)
	local castRoom = s.castbar and CAST_LINE + CAST_GAP or 0
	local foot = max(0, height - castRoom)
	local x0 = 0
	if s.portrait then
		local size = max(0, min(foot, floor(width / 3)))
		out.portrait = Rect(0, 0, size, size)
		x0 = size + floor(size * V.ringGap + 0.5)
		if s.level then
			local disc = max(BADGE_MIN, ceil(size * V.disc))
			local edge = size + size * V.discOut
			out.badge = Rect(edge - disc, edge - disc, disc, disc)
		end
		foot = size
	end
	local colW = max(0, width - x0)
	out.panel = Rect(x0, 0, colW, foot)
	local y = foot
	local powerH = PowerHeight(s, max(0, foot - MIN_HEALTH - V.pillGap))
	if powerH > 0 then
		out.power = Rect(x0, y - powerH, colW, powerH)
		y = y - powerH - V.pillGap
	end
	local healthH = max(0, min(HealthH(s, V.health), y))
	out.health = Rect(x0, y - healthH, colW, healthH)
	local nameSize, valueSize, captionSize = Size(s, "name", scale), Size(s, "health", scale), Size(s, "level", scale)
	local rowBottom = max(0, y - healthH - V.nameGap)
	rowBottom = max(rowBottom, min(out.health.y, TextH(max(nameSize, valueSize))))
	local main, split = ValueFormats(s.healthText)
	local valueW = 0
	if main ~= "none" then
		local subW = split and Format.ColumnWidth("current", captionSize, nil, s.healthValues) or 0
		local curW = Format.ColumnWidth(main, valueSize, s.healthDecimal, s.healthValues)
		if split then
			out.healthSub = Above(x0 + colW - subW, subW, rowBottom, captionSize)
		end
		out.healthText = Above(x0 + colW - subW - curW, curW, rowBottom, valueSize)
		valueW = subW + curW + TEXT_GAP
	end
	local nameW = max(0, colW - valueW)
	if s.name then
		out.name = Above(x0, nameW, rowBottom, nameSize)
		if colW >= V.captionMin then
			out.nameAuto = true
			out.caption = Above(x0, nameW, rowBottom, captionSize)
		end
	end
	if s.castbar then
		out.cast = Rect(x0, height - CAST_LINE, colW, CAST_LINE)
	end
end

local function Sigil(out, s, width, height, scale)
	local nameH = s.name and TextH(Size(s, "name", scale)) or 0
	local captionH = s.level and TextH(Size(s, "level", scale)) or 0
	local healthH = min(HealthH(s, V.health), height)
	local castH = s.castbar and BOLD_LINE or 0
	local barGap, castGap = SIGIL.bar, castH > 0 and SIGIL.cast or 0
	local text = nameH + (nameH > 0 and SIGIL.line or 0) + captionH
	local over = text + barGap + healthH + castGap + castH - height
	if over > 0 then
		local slack = barGap + castGap - 2 * SIGIL.line
		local t = slack > 0 and max(0, 1 - over / slack) or 0
		barGap = SIGIL.line + (barGap - SIGIL.line) * t
		castGap = castH > 0 and SIGIL.line + (castGap - SIGIL.line) * t or 0
	end
	local y = 0
	if nameH > 0 then
		out.name = Rect(0, 0, width, min(nameH, height))
		y = nameH + SIGIL.line
	end
	if captionH > 0 then
		out.caption = Rect(0, min(y, max(0, height - captionH)), width, min(captionH, height))
		y = y + captionH
	end
	y = min(y + barGap, height - healthH)
	out.health = Rect(0, y, width, healthH)
	y = y + healthH + castGap
	if castH > 0 and y + castH <= height + 1e-6 then
		local w = floor(width * SIGIL.castShare)
		out.cast = Rect((width - w) / 2, y, w, castH)
	end
end

local function Card(out, s, width, height, scale)
	local padX = min(CARD.padX, floor(width * 0.08))
	local colW = max(0, width - 2 * padX)
	local nameSize, valueSize, capSize = Size(s, "name", scale), Size(s, "health", scale), Size(s, "level", scale)
	local capH, rowH, healthH = TextH(capSize), TextH(max(nameSize, valueSize)), HealthH(s, CARD.health)
	if height < CARD.compact then
		capH = 0
	end
	local powerH = s.power and min(s.powerHeight or 0, CARD.powerMax) or 0
	local castH = s.castbar and (s.cardCast or BOLD_LINE) or 0
	local gaps = { CARD.top, capH > 0 and CARD.capGap or 0, CARD.nameGap, powerH > 0 and CARD.powerGap or 0, castH > 0 and CARD.castGap or 0, CARD.bottom }
	local fixed = capH + rowH + healthH + powerH + castH
	local sum = 0
	for _, g in ipairs(gaps) do
		sum = sum + g
	end
	if fixed + sum > height and castH > 0 and fixed > height - 2 then
		fixed = fixed - castH
		castH, gaps[5] = 0, 0
	end
	if fixed > height then
		fixed, capH, gaps[2] = fixed - capH, 0, 0
	end
	if fixed > height and powerH > 0 and s.powerChosen then
		local give = min(max(0, healthH - MIN_HEALTH), fixed - height)
		fixed, healthH = fixed - give, healthH - give
	end
	if fixed > height then
		fixed, rowH, gaps[3] = fixed - rowH, 0, 0
	end
	if fixed > height and not s.powerChosen then
		fixed, powerH, gaps[4] = fixed - powerH, 0, 0
	end
	healthH = max(0, min(healthH, height - powerH))
	local t = 1
	if fixed + sum > height and sum > 0 then
		t = max(0, (height - min(fixed, height)) / sum)
	end
	local function gap(i)
		return gaps[i] * t
	end
	local y = gap(1)
	if capH > 0 then
		out.cap = Rect(padX, y, colW, capH)
		out.capGem = Rect(padX, y + capH / 2 - GEM / 2, GEM, GEM)
		out.capLabel = Rect(padX + GEM + CARD.gemGap, y, floor(colW / 2), capH)
		out.caption = Rect(padX + floor(colW / 2), y, colW - floor(colW / 2), capH)
	end
	y = y + capH + gap(2)
	local main = Format.Main(s.healthText)
	local pctW = main ~= "none" and Column(s, main, valueSize, colW) or 0
	if rowH > 0 and pctW > 0 then
		out.healthText = Rect(padX + colW - pctW, y, pctW, rowH)
	end
	if rowH > 0 and s.name then
		out.name = Rect(padX, y, max(0, colW - pctW - (pctW > 0 and TEXT_GAP or 0)), rowH)
	end
	y = min(y + rowH + gap(3), height - healthH)
	out.health = Rect(padX, y, colW, healthH)
	y = y + healthH
	if powerH > 0 then
		y = y + gap(4)
		out.power = Rect(padX, y, colW, powerH)
		y = y + powerH
	end
	if castH > 0 then
		out.rest = min(height, y + gap(6))
		y = y + gap(5)
		out.cast = Rect(padX, y, (s.castbarWidth or 0) > 0 and min(s.castbarWidth, colW) or colW, castH)
	end
	out.panel = Rect(padX, 0, colW, height)
end

local function PillRow(out, s, width, height, scale)
	local powerH = s.power and min(s.powerHeight or 0, ROW.power) or 0
	local pill = HealthH(s, min(ROW.pill, floor(height / 3)))
	local bottom = height
	if powerH > 0 then
		out.power = Rect(0, height - powerH, width, powerH)
		bottom = height - powerH - ROW.gap
	end
	pill = min(pill, max(0, bottom))
	out.health = Rect(0, bottom - pill, width, pill)
	local textH = max(0, out.health.y - ROW.gap)
	local col = 0
	if (s.healthText or "none") ~= "none" then
		col = Column(s, s.healthText, Size(s, "health", scale), width)
		out.healthText = Rect(width - col, 0, col, textH)
	end
	if s.name then
		out.name = Rect(0, 0, max(0, width - col - (col > 0 and GAP or 0)), textH)
	end
end

local COLUMN = {
	ring = 70, ringGap = 21.5, disc = 33.5 / 70, discAlong = 30 / 70, discDrop = 22 / 70,
	health = 21.5, healthMirror = 19, power = 8, gap = 3.44, nameGap = 11.5, nameDrop = 0.24, captionLift = 0.105, valueDrop = 0.13, bottom = 5.78,
	castBar = 14, castGap = 9, labelGap = 4.5, labelExtra = 3, nameMin = 2,
	auraGap = 16.5, auraTop = 14.5, auraBare = 14, captionEm = 7.5,
}
Geometry.COLUMN = COLUMN

local function Clamp(rect, height)
	rect.y = max(0, min(rect.y, height))
	rect.h = max(0, min(rect.h, height - rect.y))
end

local function ColumnBars(out, s, width, height, cast, nameH, castH)
	local healthH = HealthH(s, s.portraitSide == "RIGHT" and COLUMN.healthMirror or COLUMN.health)
	local bottom = height - COLUMN.bottom
	out.cast = nil
	if cast then
		out.cast = Rect(0, height - castH, width, castH)
		bottom = out.cast.y - COLUMN.castGap
	end
	local powerH = 0
	if s.power then
		powerH = max(0, min(COLUMN.power, max(0, bottom - healthH - COLUMN.gap)))
	end
	out.power = nil
	if powerH > 0 then
		out.power = Rect(0, bottom - powerH, width, powerH)
		bottom = bottom - powerH - COLUMN.gap
	end
	out.health = Rect(0, bottom - healthH, width, healthH)
	return out.health.y - COLUMN.nameGap - nameH
end

local function ColumnTexts(out, s, width, scale, right)
	local nameSize, valueSize, captionSize = Size(s, "name", scale), Size(s, "health", scale), Size(s, "level", scale)
	local rowBottom = out.health.y - COLUMN.nameGap
	local main, split = ValueFormats(s.healthText)
	local captionW = ceil(COLUMN.captionEm * captionSize)
	local valueW = 0
	if right then
		main = Format.Main(s.healthText)
		local pctW = main ~= "none" and Column(s, main, valueSize, width) or 0
		if pctW > 0 then
			out.healthText = Above(0, pctW, rowBottom, valueSize)
			valueW = pctW + TEXT_GAP
		end
	elseif main ~= "none" then
		local subW = split and Format.ColumnWidth("current", captionSize, nil, s.healthValues) or 0
		local curW = Format.ColumnWidth(main, valueSize, s.healthDecimal, s.healthValues)
		if split then
			out.healthSub = Above(width - subW, subW, rowBottom, captionSize)
		end
		out.healthText = Above(width - subW - curW, curW, rowBottom, valueSize)
		valueW = subW + curW + TEXT_GAP
	end
	if not s.name then
		return
	end
	local room = max(0, width - valueW - captionW)
	if room < COLUMN.nameMin * nameSize then
		return
	end
	out.nameAuto, out.nameRoom = true, room
	out.nameDrop, out.captionLift, out.valueDrop = COLUMN.nameDrop * nameSize, COLUMN.captionLift * nameSize, COLUMN.valueDrop * nameSize
	out.name = Above(right and width - room or 0, room, rowBottom, nameSize)
	out.caption = Above(right and width - room or 0, captionW, rowBottom, captionSize)
end

local function ColumnPortrait(out, s, width, height, right)
	if not s.portrait then
		return
	end
	local size = min(COLUMN.ring, height)
	local x = right and width + COLUMN.ringGap or -(size + COLUMN.ringGap)
	out.portrait = Rect(x, 0, size, size)
	if not s.level then
		return
	end
	local disc = max(BADGE_MIN, ceil(size * COLUMN.disc))
	local along, drop = COLUMN.discAlong * size, COLUMN.discDrop * size
	local cx, cy = x + size / 2, out.portrait.y + size / 2
	out.badge = Rect((right and cx - along or cx + along) - disc / 2, cy + drop - disc / 2, disc, disc)
end

local function ColumnFrame(out, s, width, height, scale)
	local right = s.portraitSide == "RIGHT"
	out.mirror = right
	local nameH = s.name and TextH(Size(s, "name", scale)) or 0
	local wantCast = s.inlineCast == true and s.castbar == true
	local castH = COLUMN.castBar + COLUMN.labelGap + Size(s, "cast", scale) + COLUMN.labelExtra
	local fitted
	for _, try in ipairs({ { wantCast, nameH }, { false, nameH }, { false, 0 } }) do
		fitted = ColumnBars(out, s, width, height, try[1], try[2], castH) >= 0
		if fitted then
			break
		end
	end
	if out.cast and s.castbarInside then
		out.cast.h = min(out.cast.h, COLUMN.castBar)
	end
	for _, key in ipairs({ "health", "power", "cast" }) do
		if out[key] then
			Clamp(out[key], height)
		end
	end
	ColumnTexts(out, s, width, scale, right)
	ColumnPortrait(out, s, width, height, right)
	if right and s.auras then
		local x = width + (out.portrait and COLUMN.ringGap + out.portrait.w + COLUMN.auraGap or COLUMN.auraBare)
		out.aura = Rect(x, COLUMN.auraTop, 0, 0)
	end
end

local BAR = { health = 18 * MOCK_PX, nameGap = 6 * MOCK_PX, subGap = 4 * MOCK_PX, auraGap = 12 * MOCK_PX, disc = 34, discOut = 26 * MOCK_PX, textPad = 8 }
Geometry.BAR = BAR

local function BarFrame(out, s, width, _, scale)
	local nameH = s.name and TextH(Size(s, "name", scale)) or 0
	local top, barH = nameH > 0 and nameH + BAR.nameGap or 0, HealthH(s, BAR.health)
	out.health = Rect(0, top, width, barH)
	if s.name then
		out.name = Rect(0, 0, width, nameH)
	end
	if (s.healthText or "none") ~= "none" then
		out.healthText = Rect(BAR.textPad, top, width - 2 * BAR.textPad, barH)
		out.healthSub = Rect(width / 2, top + barH + BAR.subGap, width / 2, TextH(Size(s, "health", scale)))
	end
	out.caption = Rect(0, top + barH + BAR.subGap, width / 2, TextH(Size(s, "level", scale)))
	if s.level then
		local cy = top + barH / 2
		out.badge = Rect(-BAR.discOut - BAR.disc / 2, cy - BAR.disc / 2, BAR.disc, BAR.disc)
	end
	if s.auras then
		out.aura = { x = width / 2, y = top + barH + BAR.auraGap, w = 0, h = 0, centred = true }
	end
end

local SLAB = {
	player = { h = 58, d = 86, bar = 26, power = 6, name = 14, side = "LEFT", extra = "health" },
	target = { h = 58, d = 86, bar = 26, power = 6, name = 14, side = "RIGHT", extra = "caption" },
	focus = { h = 44, d = 62, bar = 15, side = "LEFT" },
	pet = { h = 34, d = 56, bar = 14, power = 3, side = "LEFT" },
	boss = { h = 48, d = 62, bar = 16, side = "RIGHT" },
	targettarget = { h = 34, bar = 14 },
	focustarget = { h = 34, bar = 14 },
}
local SLAB_PAD = { top = 5, outer = 9, inner = 6, centre = 2, power = 5, powerGap = 2, nameGap = 2, powerNameGap = 2, auraGap = 16, nameShare = 0.7, levelGap = 6, levelEm = 1.9, valuePad = 7, edgeShare = 0.5 }
local SLAB_FIT = { top = 6.5, cap = 10.5, tuck = 4, powerGap = 3, trim = 2.5, textPad = 6, socket = 3, across = math.cos(math.rad(30)), rise = 0.5 }
Geometry.SLAB, Geometry.SLAB_PAD, Geometry.SLAB_FIT = SLAB, SLAB_PAD, SLAB_FIT

local function LevelColumn(s, scale)
	return max(ceil(SLAB_PAD.levelEm * Size(s, "level", scale)), s.levelWidth or 0)
end

local function SlabFrame(out, s, width, height, scale)
	local spec = SLAB[s.kind] or SLAB.targettarget
	local k = height / spec.h
	local top, barH = SLAB_PAD.top * k, spec.bar * k
	local nameSize = Size(s, "name", scale)
	if not spec.d then
		local pad = SLAB_PAD.top * k
		out.health = Rect(pad, top, width - 2 * pad, barH)
		if s.name then
			out.name = Rect(pad, top + barH, width - 2 * pad, max(0, height - top - barH))
			out.nameAuto, out.levelGap = true, SLAB_PAD.levelGap
			out.nameRoom = s.level and s.singleSlabLevel and max(0, out.name.w - ceil(SLAB_PAD.levelEm * Size(s, "level", scale)) - SLAB_PAD.levelGap) or out.name.w
		end
		return
	end
	local fit = s.fittedSlabs and SLAB_FIT
	local edge = fit and SLAB_PAD.centre + spec.d / 2 + fit.cap + fit.textPad + SLAB_PAD.valuePad or spec.d / 2 + SLAB_PAD.inner + SLAB_PAD.outer
	local wide, oy = width * SLAB_PAD.edgeShare / edge, 0
	if wide < k then
		k, oy = wide, (height - spec.h * wide) / 2
		top, barH = oy + SLAB_PAD.top * k, spec.bar * k
	end
	if fit then
		top, barH = oy + fit.top * k, (spec.bar - (s.power and fit.trim or 0)) * k
	end
	local d = spec.d * k
	local right = spec.side == "RIGHT"
	local cx = right and width - SLAB_PAD.centre * k or SLAB_PAD.centre * k
	out.medal = Rect(cx - d / 2, height / 2 - d / 2, d, d)
	out.medalSide = spec.side
	out.mirror = right
	local inner = fit and (SLAB_PAD.centre - fit.tuck) * k + d / 2 or d / 2 + SLAB_PAD.inner * k
	local outer = (fit and fit.cap or SLAB_PAD.outer) * k
	local left = right and outer or inner
	local barW = max(0, width - inner - outer)
	out.health = Rect(left, top, barW, barH)
	local lead, tail = fit and (fit.tuck + fit.textPad) * k or 0, fit and SLAB_PAD.valuePad * k or 0
	out.lane = Rect(right and left + tail or left + lead, top, barW - lead - tail, barH)
	local tx, tw = out.lane.x, out.lane.w
	local y = top + barH + SLAB_PAD.nameGap * k
	if s.power then
		local powerTop, powerH = top + barH + (fit and fit.powerGap or SLAB_PAD.powerGap) * k, (spec.power or SLAB_PAD.power) * k
		out.power = Rect(left, powerTop, barW, powerH)
		y = powerTop + powerH + SLAB_PAD.powerNameGap * k
	end
	if (s.healthText or "none") ~= "none" then
		local pad = SLAB_PAD.valuePad * k
		out.healthText = fit and Rect(tx, top, tw, barH) or Rect(left + pad, top, max(0, barW - 2 * pad), barH)
	end
	local rowH = max(TextH(nameSize), (spec.name or 0) * k)
	local powerText = s.power and (s.powerText or "none") ~= "none" and s.powerText ~= "legacy"
	if powerText and s.name and y + rowH > height then
		local shift = max(0, y + rowH - height - SLAB_PAD.powerNameGap * k)
		out.health.y, out.power.y = out.health.y - shift, out.power.y - shift
		if out.healthText then out.healthText.y = out.healthText.y - shift end
		y = height - rowH
	end
	local extra = powerText or spec.extra == "health" and s.healthText == "both"
	local room = extra and floor(tw * SLAB_PAD.nameShare) or tw + (fit and 0 or outer)
	local extraW = max(0, tw - room - TEXT_GAP)
	if powerText then
		local bar, row = out.power, Rect(tx, y, tw, rowH)
		local level = s.name and not s.singleSlabLevel and LevelColumn(s, scale) + SLAB_PAD.levelGap or 0
		local roomOff = spec.extra == "health" and s.healthText == "both" and room or tw + (fit and 0 or outer)
		local nameFloor = s.name and min(NAME_SHOWN_EM * DrawnSize(s, "name", scale), max(0, roomOff - level)) or 0
		local keep = s.name and nameFloor + level or 0
		local cut = keep > 0 and keep + TEXT_GAP or 0
		local barX = right and bar.x + TEXT_GAP or tx
		local below = out.healthText and out.healthText.y + out.healthText.h / 2 + Reach(s, scale, "health") or -math.huge
		local above = s.name and row.y + row.h / 2 - max(Reach(s, scale, "name"), level > 0 and Reach(s, scale, "level") or 0) or math.huge
		local own = { x = right and tx or tx + tw - extraW, w = room - level >= nameFloor and extraW or 0, row = row }
		local column = { w = tw - keep - TEXT_GAP, row = row }
		local onBar = { x = barX, w = max(0, (right and tx + tw or bar.x + bar.w - TEXT_GAP) - barX), bareOnly = true }
		local across = { x = bar.x, w = bar.w }
		local nameRow = { x = right and tx or tx + cut, w = max(0, tw - cut), row = row, bareOnly = true, grow = right and 1 or 0 }
		local mid = NumberMid(out, s, scale, across)
		local onTheBar = mid >= below and mid <= above
		local spot, need
		spot, out.powerBare, need = NumberSpot(s, scale, onTheBar and { own, column, onBar } or { own, column }, (onTheBar or nameRow.w <= 0) and across or nameRow)
		out.numberSpot = spot
		if (spot == column or spot == nameRow) and need <= tw - cut then
			spot.x, spot.w = right and tx or tx + tw - need, need
			extraW, room = need, max(0, tw - need - TEXT_GAP)
		elseif spot == nameRow then
			extraW, room = spot.w, keep
		elseif spot == onBar or spot == across then
			extraW, room = 0, tw + (fit and 0 or outer)
		end
	end
	if s.name then
		out.name = Rect(right and tx + tw - room or tx, y, room, rowH)
		out.nameAuto, out.levelGap = true, SLAB_PAD.levelGap
		out.nameRoom = s.singleSlabLevel and room or max(0, room - LevelColumn(s, scale) - SLAB_PAD.levelGap)
	end
	local extraX = right and tx or tx + tw - extraW
	if extra and not powerText then
		out.healthSub = Rect(extraX, y, extraW, rowH)
	elseif not extra and spec.extra == "caption" then
		out.caption = Rect(extraX, y, extraW, rowH)
	end
	if (s.rowsAbove or s.auras) and s.auraPosition == "ABOVE" then
		local x = s.rowsAbove and (right and out.medal.x + out.medal.w or out.medal.x) or 0
		out.aura = { outer = true, right = s.rowsAbove and right, x = x, y = out.medal.y - 8 }
	elseif s.auras and s.auraPosition == "SIDE" then
		local line = s.auraColumns * s.auraSize + (s.auraColumns - 1) * s.auraSpacing
		out.aura = Rect(right and left + barW - line or left, oy - (s.auraSize + SLAB_PAD.auraGap), 0, 0)
	end
end

local LINE = {
	player = { h = 36, d = 70, side = "LEFT", power = 0.41, name = "above", badge = 0.4, font = 0.42 },
	target = { h = 36, d = 70, side = "RIGHT", power = 0.41, name = "above", badge = 0.46, font = 0.36 },
	pet = { h = 12, d = 45, side = "LEFT", name = "below" },
	targettarget = { h = 12, d = 45, side = "RIGHT", name = "below" },
}
local LINE_PAD = { centre = 2, line = 2, power = 4, nameGap = 4, namePad = 4, auraGap = 38, grow = 1.22 }
Geometry.LINE, Geometry.LINE_PAD = LINE, LINE_PAD

local function LineFrame(out, s, width, height, scale)
	local spec = LINE[s.kind] or LINE.targettarget
	local d = spec.d * min(LINE_PAD.grow, max(1, height / spec.h))
	local right, mid = spec.side == "RIGHT", height / 2
	local cx = right and width - LINE_PAD.centre or LINE_PAD.centre
	out.medal = Rect(cx - d / 2, mid - d / 2, d, d)
	out.medalSide = spec.badge and s.level and spec.side or nil
	out.mirror = right
	local laneW = max(0, width - LINE_PAD.centre - d / 2)
	local laneX = right and 0 or width - laneW
	out.health = Rect(laneX, mid - LINE_PAD.line / 2, laneW, LINE_PAD.line)
	if spec.power and s.power then
		local w = laneW * spec.power
		out.power = Rect(right and laneX + laneW - w or laneX, mid + LINE_PAD.power, w, LINE_PAD.line)
	end
	if s.name then
		local h, w = TextH(Size(s, "name", scale)), max(0, laneW - LINE_PAD.namePad)
		local y = spec.name == "above" and out.health.y - LINE_PAD.nameGap - h or out.health.y + out.health.h + LINE_PAD.nameGap
		out.name = Rect(right and laneX or laneX + LINE_PAD.namePad, y, w, h)
		out.nameAuto, out.nameRoom = true, w
	end
	if right and s.auras and s.auraPosition == "SIDE" then
		out.aura = Rect(cx + d / 2 + LINE_PAD.auraGap, mid - (s.auraSize or 0) / 2, 0, 0)
		out.aura.follows = true
	end
end

function Geometry.Reach(s, height)
	if Settings.MEDAL[s.form] then
		local line = s.form == "line"
		local spec = (line and LINE or SLAB)[s.kind]
		if not (spec and spec.d) then
			return 0, 0
		end
		local d = line and spec.d * min(LINE_PAD.grow, max(1, (height or spec.h) / spec.h)) or spec.d
		local over = d / 2 - (line and LINE_PAD or SLAB_PAD).centre
		if spec.side == "RIGHT" then
			if line and s.auras and s.auraPosition == "SIDE" and (s.auraColumns or 0) > 0 then
				over = over + LINE_PAD.auraGap + s.auraColumns * (s.auraSize or 0) + (s.auraColumns - 1) * (s.auraSpacing or 0)
			end
			return 0, over
		end
		return over, 0
	end
	if s.form == "bar" then
		return s.level and BAR.discOut + BAR.disc / 2 or 0, 0
	end
	if s.form ~= "column" then
		return 0, 0
	end
	local ring = s.portrait and COLUMN.ring + COLUMN.ringGap or 0
	if s.portraitSide ~= "RIGHT" then
		return ring, 0
	end
	local aura = 0
	if s.auras and s.auraPosition == "SIDE" then
		aura = (s.portrait and COLUMN.auraGap or COLUMN.auraBare) + s.auraColumns * s.auraSize + (s.auraColumns - 1) * s.auraSpacing
	end
	return 0, ring + aura
end

local LUMEN = { vitals = Vitals, sigil = Sigil, card = Card, row = PillRow, column = ColumnFrame, bar = BarFrame, slab = SlabFrame, line = LineFrame }


function Geometry.Overlaps(a, b)
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function Marker(out, s)
	if not s.raidMarker then
		return
	end
	local size = (s.markerSize or 0) > 0 and s.markerSize or (s.iconSize or 12) + MARKER_EXTRA
	local medal = Settings.MEDAL[out.form] and out.medal
	if medal and (s.fittedSlabs or out.form == "line") then
		local r = medal.w / 2
		local cx, cy = medal.x + r + (out.mirror and r or -r) * SLAB_FIT.across, medal.y + r - r * SLAB_FIT.rise
		out.marker = Rect(cx - size / 2, cy - size / 2, size, size)
		return
	elseif medal then
		local x = out.mirror and medal.x + medal.w + MARKER_GAP or medal.x - size - MARKER_GAP
		out.marker = Rect(x, medal.y - MARKER_GAP, size, size)
		return
	end
	local anchor = out.portrait or out.panel
	local spot = Rect(anchor.x + anchor.w / 2 - size / 2, -size / 2, size, size)
	local name = out.name
	out.marker = spot
	if not (name and name.w > 0 and Geometry.Overlaps(spot, name)) then
		return
	end
	local cut = size + MARKER_GAP
	local centred = out.form == "sigil"
	out.marker = Rect(name.x, name.y + name.h / 2 - size / 2, size, size)
	local lanes = out.marked
	if lanes then
		out.markedName, out.markedHealth, out.markedPower, out.markedBare = lanes.name, lanes.healthText, lanes.powerText, lanes.powerBare
		out.markedLanes, out.markerCentred = true, false
		return
	end
	out.markedName = Rect(name.x + cut, name.y, name.w - (centred and 2 or 1) * cut, name.h)
	out.markerCentred = centred
end

local NEIGHBOURS = { { "name", "name" }, { "healthText", "health" }, { "healthSub", "sub" }, { "levelText", "level" }, { "caption", "caption" }, { "cast", "cast" } }

local function ClearOfTexts(out, s, scale, height, box, detached)
	local _, _, size = NumberWidths(s, scale)
	local slack, shown, all = SNAP_SLACK * (s.pixel or 1), {}, {}
	for _, neighbour in ipairs(NEIGHBOURS) do
		local r, element = out[neighbour[1]], neighbour[2]
		if r and r.w > 0 and r.h > 0 and r.x < box.x + box.w and box.x < r.x + r.w then
			local drawn = DrawnSize(s, element, scale)
			if element == "name" and out.form == "slab" and not s.singleSlabLevel then drawn = max(drawn, DrawnSize(s, "level", scale)) end
			local text = { mid = r.y + r.h / 2, reach = GLYPH_SHARE / 2 * (size + drawn) }
			all[#all + 1] = text
			if element ~= "cast" then shown[#shown + 1] = text end
		end
	end
	local lane, bottom = s.castLane, height
	if lane then
		bottom = height + lane.gap + lane.h
		all[#all + 1] = { mid = height + lane.gap + lane.h / 2, reach = GLYPH_SHARE / 2 * (size + DrawnSize(s, "cast", scale)) }
	end
	local power, topEdge = detached and out.power, 0
	if power then topEdge, bottom = min(0, power.y), max(bottom, power.y + power.h) end
	local band, mid = GLYPH_SHARE / 2 * size, box.y + box.h / 2
	local function Meets(texts, at)
		for _, other in ipairs(texts) do
			if math.abs(at - other.mid) < other.reach + slack - 1e-6 then return true end
		end
		return false
	end
	local function Nearest(texts, half)
		local low, high = topEdge + slack, bottom - slack
		if not Meets(texts, mid) and (not half or mid >= low - 1e-6 and mid <= high + 1e-6) then return mid end
		local safe = min(max(mid, low), high)
		if half and low <= high and mid >= topEdge - 1e-6 and mid <= bottom + 1e-6 and not Meets(texts, safe) then return safe end
		local best
		local function Try(at)
			local inside = not half or at - half >= topEdge - 1e-6 and at + half <= bottom + 1e-6
			if inside and not Meets(texts, at) and (not best or math.abs(at - mid) < math.abs(best - mid)) then best = at end
		end
		if half then Try(min(max(mid, topEdge + half), bottom - half)) end
		for _, other in ipairs(texts) do
			Try(other.mid - other.reach - slack)
			Try(other.mid + other.reach + slack)
		end
		return best
	end
	local at = Nearest(all, band) or Nearest(shown, band) or Nearest(shown, slack) or Nearest(shown) or mid
	if at ~= mid then box.y = at - box.h / 2 end
	return box
end

local function InsideFrame(s, scale, box, left, right)
	if PERCENT_FORMATS[s.powerText] then return box end
	local _, _, size, _, least = NumberWidths(s, scale)
	local x0, x1 = max(box.x, left), min(box.x + box.w, right)
	box.x, box.w = x0, max(x1 - x0, min(box.w, least or 1.5 * size))
	return box
end

local function PowerLane(out, s, scale, width, height, beside)
	local spot, power = out.numberSpot, out.power
	out.numberSpot = nil
	if out.form == "line" or not (power and BarNumber(s)) then return end
	if spot == nil then
		local panel, after = out.panel, power.x + power.w + TEXT_GAP
		local places = { { x = power.x + TEXT_GAP, w = max(0, power.w - 2 * TEXT_GAP) } }
		if beside then
			places[2] = { x = after, w = max(0, panel.x + panel.w - after) }
			places[3] = { x = panel.x, w = max(0, power.x - TEXT_GAP - panel.x) }
		end
		spot, out.powerBare = NumberSpot(s, scale, places, { x = panel.x, w = panel.w })
	end
	out.powerText = ClearOfTexts(out, s, scale, height, InsideFrame(s, scale, NumberBox(out, s, scale, spot), min(0, power.x), max(width, power.x + power.w)), beside)
end

local SWAP = { "name", "healthText", "healthSub", "powerText", "levelText", "caption", "trackLine" }

local function PowerAbove(out, s)
	local h, p = out.health, out.power
	if not (s.powerAbove and h and p and not Settings.MEDAL[out.form]) or p.y < h.y then return end
	local gap = p.y - h.y - h.h
	local down, up = p.h + gap, h.h + gap
	for _, key in ipairs(SWAP) do
		local r = out[key]
		local mid = r and r.y + r.h / 2
		if mid and mid >= p.y and mid <= p.y + p.h then
			r.y = r.y - up
		elseif mid and mid > h.y and mid < h.y + h.h then
			r.y = r.y + down
		elseif mid and mid >= h.y + h.h and mid < p.y then
			r.y = r.y + down - up
		end
	end
	h.y, p.y = h.y + down, p.y - up
end

local DETACH_GAP, DETACH_BODY = 4, 12

local function Detached(s, width, height, scale)
	local h = max(0, min(s.powerHeight or 0, height - DETACH_GAP - DETACH_BODY))
	s.power = false
	local out = Geometry.Frame(s, width, height - h - DETACH_GAP, scale)
	s.power = true
	local top, seen = s.powerDetach == "ABOVE", {}
	for key, r in pairs(top and out or seen) do
		if type(r) == "table" and type(r.y) == "number" and not seen[r] and (key ~= "aura" or r.centred) then
			seen[r], r.y = true, r.y + h + DETACH_GAP
		end
	end
	local panel = out.panel
	local w = s.powerDetachWidth > 0 and s.powerDetachWidth or panel.w
	if h > 0 then
		out.power = Rect(panel.x + (panel.w - w) / 2 + s.powerDetachX, (top and 0 or height - h) - s.powerDetachY, w, h)
		PowerLane(out, s, scale, width, height, true)
	end
	return out
end

local function Plate(s, width, height, scale, compact)
	local out = { compact = compact, form = "plate", chrome = true }
	local left, right = Portrait(out, s, width, height)
	out.panel = Rect(left, 0, right - left, height)
	out.glass = Glass(out, s, width, height)
	if compact then
		Compact(out, s, scale, left, right, height)
		local cut = s.name and BarNumber(s) and MarkerCut(s, COMPACT_PAD) or 0
		if cut > 0 then
			out.marked = { compact = true, form = "plate", chrome = true, panel = out.panel, glass = out.glass, portrait = out.portrait }
			Compact(out.marked, s, scale, left, right, height, cut)
		end
		return out
	end
	Badge(out, s)
	return Full(out, s, scale, height) and out or nil
end

function Geometry.Frame(s, width, height, fontScale)
	local scale = fontScale or 1
	if s.power and (s.powerDetach or "") ~= "" and not Settings.MEDAL[s.form] then
		return Detached(s, width, height, scale)
	end
	local lumen = LUMEN[s.form]
	if lumen then
		local out = { form = s.form, compact = s.form == "row", chrome = false }
		out.glass = Rect(0, 0, width, height)
		out.panel = Rect(0, 0, width, height)
		lumen(out, s, width, height, scale)
		PowerAbove(out, s)
		PowerLane(out, s, scale, width, height)
		Marker(out, s)
		return out
	end
	local out = Plate(s, width, height, scale, height < FULL_MIN_HEIGHT) or Plate(s, width, height, scale, true)
	PowerAbove(out, s)
	PowerLane(out, s, scale, width, height)
	if out.marked then
		PowerAbove(out.marked, s)
		PowerLane(out.marked, s, scale, width, height)
	end
	Marker(out, s)
	return out
end

function Geometry.Slots(count, gap, width, height, up)
	local slot = max(0, (height - gap * (count - 1)) / count)
	local out = {}
	for i = 1, count do
		local row = up and count - i or i - 1
		out[i] = Rect(0, row * (slot + gap), width, slot)
	end
	return out
end
