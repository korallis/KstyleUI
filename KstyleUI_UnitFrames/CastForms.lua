-- CastForms.lua: the cast bar's forms: which look each bar takes (Medallions slab, thin line, caption above, below or inside the bar, frame line or glass panel) and where its icon, bar, spell name, timer and Casting label sit in it.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Settings = ns.Settings

local CastForms = {}
ns.CastForms = CastForms

local GAP_SHARE = 0.21
local GAP_MIN = 2
local TEXT_PAD = 4
local PAD_SHARE = 0.5
local PAD_LIMIT = 0.1
local BOTTOM_SHARE = 0.22
local LINES = 2
local ROW_GAP = 1
local BAR_MIN = 3
local BAR_SHARE = 0.22
local TEXT_EXTRA = 3
local TIMER_COLUMN = 3
local LAG_EM = 3.5
local CAPTION_BAR = { above = 14, below = 14, inside = 14 }
local CAPTION_OFFSET = { above = 0, below = 0.5, inside = 0 }
local CAPTION_GAP = { above = 1, below = 3.5, inside = 0 }
local CAPTION_TIMER_EM = { elapsed = 6.2, remaining = 3 }
local THIN_GAP = 4
local LINE_BAR = 4
local LINE_BAR_SHARE = 0.375
local LINE_LABEL_GAP = 5
local LINE_BAR_GAP = 8
local LINE_BAR_MIN = 24
local LINE_LABEL_EM = 4.2
local LINE_NAME_EM, LINE_NAME_FLOOR = 12, 7.2
local CAPTION_ICON_GAP = 7
local LIT_ALPHA, SHADE_ALPHA = 0.6, 0.45
local MEDAL_INSET, MEDAL_TEXT_PAD, MEDAL_CAP, RING_CLEAR = 3, 5, 9, 0.35
local SPARK = { 227 / 255, 232 / 255, 238 / 255, 1 }
CastForms.GAP_MIN, CastForms.TEXT_PAD, CastForms.LINE_BAR_GAP = GAP_MIN, TEXT_PAD, LINE_BAR_GAP
CastForms.LIT_ALPHA, CastForms.SHADE_ALPHA = LIT_ALPHA, SHADE_ALPHA

local function Snap(cb, units)
	return Widgets.Snap(cb.frame, units)
end
CastForms.Snap = Snap

local function Grid(cb)
	return cb.grid or cb.frame
end

local function Caption(kind, attached)
	local form = Settings.Form(kind)
	if form == "column" then
		if Settings.Value(kind, "castbarInside") and (attached or K.HudStyle.Current() == "frames") then
			return "inside"
		end
		return attached and "below" or "above"
	end
	if form ~= "plate" and not attached then
		return "above"
	end
	return nil
end
CastForms.Caption = Caption

local function Elapsed(cb)
	return cb.showTotal or cb.mode == "above" or cb.mode == "inside" and not cb.attached
end
CastForms.Elapsed = Elapsed

local function Rect(x, y, w, h)
	return { x = x, y = y, w = math.max(0, w), h = math.max(0, h) }
end

local function TextRect(x, w, slotY, slotH, size)
	local h = size + TEXT_EXTRA
	return Rect(x, slotY + slotH / 2 - h / 2, w, h)
end

local function Inline(out, bar, tall, timer, size, em)
	local h = size + TEXT_EXTRA
	if tall then
		out.text = Rect(bar.x, bar.y + TEXT_PAD, bar.w, h)
		out.timer = Rect(bar.x, bar.y + bar.h - TEXT_PAD - h, bar.w, h)
		return
	end
	local x, w = bar.x + TEXT_PAD, bar.w - 2 * TEXT_PAD
	local timerW = timer and math.min(math.ceil(em * size), math.floor(w / 2)) or 0
	out.timer = TextRect(x + w - timerW, timerW, bar.y, bar.h, size)
	out.text = TextRect(x, w - (timer and timerW + TEXT_PAD or 0), bar.y, bar.h, size)
end

local function Least(grid)
	return 1 + 2 * Widgets.Border(grid)
end

local function GenericIcon(width, height, own, least)
	local tall = height > width
	local thick = tall and width or height
	return math.max(least or 0, (own or 0) > 0 and math.min(own, thick) or thick), thick, tall
end

local function MedalRoom(inline, height)
	return inline == true and (type(height) ~= "number" or height >= 2 * MEDAL_INSET + 1)
end

function CastForms.Geometry(width, height, icon, timer, size, em, right, iconSize, least)
	em = em or TIMER_COLUMN
	local side, thick, tall = GenericIcon(width, height, iconSize, least)
	local out = { tall = tall }
	local offset = 0
	if icon and thick >= (least or 0) then
		local across = (thick - side) / 2
		out.icon = Rect(out.tall and across or right and width - side or 0, out.tall and 0 or across, side, side)
		offset = side + math.max(GAP_MIN, math.floor(side * GAP_SHARE + 0.5))
	end
	local panel
	if out.tall then
		panel = Rect(0, offset, width, height - offset)
	else
		panel = Rect(right and 0 or offset, 0, width - offset, height)
	end
	out.panel = panel
	local bottom = math.max(LINES, math.floor(panel.h * BOTTOM_SHARE + 0.5))
	local room = panel.h - LINES - bottom
	if out.tall or room < size + ROW_GAP + BAR_MIN then
		out.stacked = false
		out.bar = Rect(panel.x + LINES, panel.y + LINES, panel.w - 2 * LINES, panel.h - 2 * LINES)
		Inline(out, out.bar, out.tall, timer, size, em)
		return out
	end
	out.stacked = true
	local barH = math.min(room - size - ROW_GAP, math.max(BAR_MIN, math.floor(panel.h * BAR_SHARE)))
	local pad = math.max(LINES, math.min(math.floor(panel.h * PAD_SHARE + 0.5), math.floor(panel.w * PAD_LIMIT)))
	local x, w = panel.x + pad, panel.w - 2 * pad
	local barY = panel.y + panel.h - bottom - barH
	out.bar = Rect(x, barY, w, barH)
	local rowY = panel.y + LINES
	local rowH = barY - ROW_GAP - rowY
	local timerW = timer and math.min(math.ceil(em * size), math.floor(w / 2)) or 0
	out.timer = TextRect(x + w - timerW, timerW, rowY, rowH, size)
	out.text = TextRect(x, w - (timer and timerW + TEXT_PAD or 0), rowY, rowH, size)
	return out
end

local function Place(cb, region, rect, dx, dy)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", cb.frame, "TOPLEFT", Snap(cb, rect.x) + (dx or 0), (dy or 0) - Snap(cb, rect.y))
	region:SetSize(Snap(cb, rect.w), Snap(cb, rect.h))
end

local function Nudge(cb, part)
	local x, y = Settings.Value(cb.kind, part .. "X"), Settings.Value(cb.kind, part .. "Y")
	return x ~= 0 and Snap(cb, x) or 0, y ~= 0 and Snap(cb, y) or 0
end
CastForms.Nudge = Nudge

local function Lined(kind, attached)
	if attached ~= true then
		return false
	end
	local form = Settings.Form(kind)
	return form ~= "plate" and form ~= "column"
end

local function Thin(kind, attached, medallions)
	if medallions and attached and kind == "focus" and Settings.Module().lineFrames == true then
		return true
	end
	return medallions and not attached and Settings.LINE[kind] == true and Settings.CAST_ELEMENTS[kind] ~= nil and Settings.Form(kind) == "line"
end

local function ThinRoom(kind, height, scaled)
	if issecretvalue(height) or type(height) ~= "number" then
		return true
	end
	local slack = scaled and K.Scale.Pixel(1) / Widgets.ScaleFactor(scaled) / 2 or 0
	return height - THIN_GAP - (Settings.FontSize(kind, "cast") + TEXT_EXTRA) >= Widgets.LINE_BAR - slack
end

local function Path(kind, attached, height, scaled)
	local medallions = K.HudStyle.Current() == "medallions"
	local thin = Thin(kind, attached, medallions)
	local medal = medallions and not thin
	local mode
	if thin then
		mode = (Settings.Value(kind, "castbarInside") or not ThinRoom(kind, height, scaled)) and "inside" or "below"
	else
		mode = not medal and Caption(kind, attached) or nil
	end
	return medal, thin, not medallions and Lined(kind, attached), mode
end
CastForms.Path = Path

local function Form(cb)
	local height = cb.layoutH
	if height == nil and cb.holder then
		height = select(2, cb.holder:GetSize())
	end
	cb.medal, cb.thin, cb.line, cb.mode = Path(cb.kind, cb.attached, height, cb.holder)
	cb.bar:SetLine(cb.thin and cb.mode == "below")
	cb.iconRight, cb.showTotal = Settings.Value(cb.kind, "castbarIconRight"), cb.kind == "player" and Settings.Value(cb.kind, "castbarTotal")
	cb.lagText = cb.kind == "player" and Settings.Value(cb.kind, "castbarLagText")
	if cb.medalOn == cb.medal then
		return
	end
	cb.medalOn = cb.medal
	cb.iconChrome:SetShown(not cb.medal)
	if cb.slab and not cb.medal then
		Widgets.ShowSlice(cb.slab, false)
	end
	cb.bar:SetLitShade(cb.medal and 0 or LIT_ALPHA, cb.medal and 0 or SHADE_ALPHA)
end
CastForms.Form = Form

local function Anchor(cb, region, point, relative, relPoint, x, dx, dy)
	region:ClearAllPoints()
	region:SetPoint(point, relative, relPoint, Snap(cb, x) + (dx or 0), dy or 0)
end

local function Slot(cb)
	local slot = cb.caster and not cb.line and not cb.iconFrame:IsShown() and Settings.Module().castCaster ~= false
		and Snap(cb, Settings.FontSize(cb.kind, "cast") + GAP_MIN) or nil
	cb.slot = slot
	return slot and slot + Snap(cb, GAP_MIN) or 0
end

local function ShowLock(cb)
	local label, lock, value = cb.label, cb.lock, cb.locked
	if not cb.line or cb.empty then
		label:Hide()
		lock:Hide()
		return
	end
	if issecretvalue(value) then
		label:Show()
		lock:Show()
		label:SetAlphaFromBoolean(value, 0, cb.interruptLeft and 0 or 1)
		lock:SetAlphaFromBoolean(value, 1, 0)
		return
	end
	label:SetAlpha(1)
	lock:SetAlpha(1)
	label:SetShown(value ~= true and not cb.interruptLeft)
	lock:SetShown(value == true)
end
CastForms.ShowLock = ShowLock

local function LayoutLine(cb, width, height, column)
	cb.geometry = { line = true }
	cb.iconFrame:Hide()
	cb.chrome:SetShadow(false)
	cb.chrome:SetShown(false)
	cb.panel:ClearAllPoints()
	cb.panel:SetAllPoints(cb.frame)
	local frame, timerOn = cb.frame, Settings.Value(cb.kind, "castbarTimer")
	local h = Snap(cb, height)
	Anchor(cb, cb.label, "LEFT", frame, "LEFT", 0)
	cb.label:SetHeight(h)
	cb.label:SetWidth(0)
	Anchor(cb, cb.lock, "LEFT", frame, "LEFT", 0)
	cb.lock:SetHeight(h)
	cb.lock:SetWidth(0)
	ShowLock(cb)
	local tx, ty = Nudge(cb, "castbarText")
	local mx, my = Nudge(cb, "castbarTimer")
	Anchor(cb, cb.text, "LEFT", cb.label, "RIGHT", LINE_LABEL_GAP, tx, ty)
	cb.text:SetHeight(h)
	cb.text:SetJustifyH("LEFT")
	cb.text:SetShown(Settings.Value(cb.kind, "castbarText"))
	local size = Settings.FontSize(cb.kind, "cast")
	local timerW = timerOn and math.min(math.ceil(column * size), math.floor(width / 3)) or 0
	local room = width - math.ceil(LINE_LABEL_EM * size) - LINE_LABEL_GAP - LINE_BAR_GAP - LINE_BAR_MIN
	if timerOn and room - timerW - LINE_LABEL_GAP < LINE_NAME_EM * size then
		timerOn, timerW = false, 0
	elseif timerOn then
		room = room - timerW - LINE_LABEL_GAP
	end
	cb.nameRoom, cb.nameFree = Snap(cb, math.max(0, room)), room >= LINE_NAME_EM * size
	cb.textW = cb.nameFree and cb.nameRoom or Snap(cb, math.min(cb.nameRoom, LINE_NAME_FLOOR * size))
	cb.text:SetWidth(cb.nameFree and not cb.longName and 0 or cb.textW)
	Anchor(cb, cb.timer, "RIGHT", frame, "RIGHT", 0, mx, my)
	cb.timer:SetSize(Snap(cb, timerW), h)
	cb.timer:SetJustifyH("RIGHT")
	cb.timer:SetShown(timerOn)
	local bar = cb.bar
	bar.opts.width, bar.opts.height = width, math.min(height, math.max(LINE_BAR, math.floor(height * LINE_BAR_SHARE)))
	bar:Restyle()
	bar:ClearAllPoints()
	if cb.text:IsShown() then
		bar:SetPoint("LEFT", cb.text, "RIGHT", Snap(cb, LINE_BAR_GAP) - tx, -ty)
	else
		bar:SetPoint("LEFT", cb.label, "RIGHT", Snap(cb, LINE_BAR_GAP), 0)
	end
	if timerOn then
		bar:SetPoint("RIGHT", cb.timer, "LEFT", -Snap(cb, LINE_LABEL_GAP) - mx, -my)
	else
		bar:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
	end
	bar:SetSparkShown(false)
	bar.keyline:Hide()
	bar:SetTrackBacking(true)
end

local function CaptionRoom(kind, mode, width, height, grid)
	local base, own = mode == "inside" and math.min(CAPTION_BAR.inside, height) or height, Settings.Value(kind, "castbarIconSize")
	local gap, step, least = Widgets.Snap(grid, CAPTION_ICON_GAP), Settings.CAST_ICON_STEP, Least(grid)
	local largest = math.min(base, math.ceil((width - gap) / step) * step)
	while largest >= least and Widgets.Snap(grid, largest) + gap >= width do
		largest = largest - step
	end
	if largest < least then
		return false
	end
	return "free", math.max(least, math.min(own > 0 and own or base, largest)), base, Widgets.Snap(grid, least) < Widgets.Snap(grid, largest)
end

function CastForms.IconRoom(kind, attached, inline, width, height, scaled)
	local medal, _, line, mode = Path(kind, attached, height, scaled)
	if line then
		return false
	end
	if medal then
		return MedalRoom(inline, height) and "fixed"
	end
	if not width then
		return "free", true, true
	end
	if mode then
		local room, _, _, sized = CaptionRoom(kind, mode, width, height, scaled)
		return room, sized, room ~= false
	end
	local least = Least(scaled)
	local side, thick, tall = GenericIcon(width, height, Settings.Value(kind, "castbarIconSize"), least)
	if thick < least then
		return false
	end
	return "free", Widgets.Snap(scaled, least) < Widgets.Snap(scaled, thick), not tall and Widgets.Snap(scaled, width - side) > 0
end

local function LayoutCaption(cb, width, height)
	local mode, frame = cb.mode, cb.frame
	local above, inside = mode == "above", mode == "inside"
	cb.geometry = { caption = mode }
	local lead = 0
	local iconRoom, iconSize, base = CaptionRoom(cb.kind, mode, width, height, Grid(cb))
	if Settings.Value(cb.kind, "castbarIcon") and iconRoom then
		local side, iconGap = Snap(cb, iconSize), Snap(cb, CAPTION_ICON_GAP)
		lead = side + iconGap
		cb.geometry.icon = { x = cb.iconRight and width - side or 0, y = side < base and (inside and height - (base + side) / 2 or (base - side) / 2) or inside and height - side or 0, w = side, h = side }
		Place(cb, cb.iconFrame, cb.geometry.icon, Nudge(cb, "castbarIcon"))
		cb.iconChrome:Restyle()
		local inset = math.min(Widgets.Border(cb.frame), side / 2)
		cb.icon:ClearAllPoints()
		cb.icon:SetPoint("TOPLEFT", cb.iconFrame, "TOPLEFT", inset, -inset)
		cb.icon:SetPoint("BOTTOMRIGHT", cb.iconFrame, "BOTTOMRIGHT", -inset, inset)
		cb.iconFrame:Show()
	else
		cb.iconFrame:Hide()
	end
	width = math.max(0, width - lead)
	local trail = cb.iconRight and lead or 0
	lead = lead - trail
	cb.chrome:SetShadow(false)
	cb.chrome:SetShown(false)
	cb.panel:ClearAllPoints()
	cb.panel:SetAllPoints(frame)
	ShowLock(cb)
	local size = Settings.FontSize(cb.kind, "cast")
	local rowH = size + TEXT_EXTRA
	local thin = cb.thin and mode == "below"
	local gap = thin and THIN_GAP or CAPTION_GAP[mode]
	local spare = height - gap - rowH
	local lineH = thin and math.max(K.Scale.Pixel(1) / Widgets.ScaleFactor(frame), Snap(cb, Widgets.LINE_BAR))
	local labelOn = inside or thin or spare >= (lineH or BAR_MIN)
	local barOffset = thin and 0 or Snap(cb, CAPTION_OFFSET[mode])
	if above then
		barOffset = barOffset + Widgets.Snap(frame, K.Scale.Pixel(1) / Widgets.ScaleFactor(frame))
	end
	local barH = lineH or math.min(CAPTION_BAR[mode], labelOn and not inside and spare or height - barOffset)
	local timerOn = labelOn and Settings.Value(cb.kind, "castbarTimer")
	local em = CAPTION_TIMER_EM[Elapsed(cb) and "elapsed" or "remaining"] + (cb.lagText and LAG_EM or 0)
	local timerW = timerOn and math.min(math.ceil(em * size), math.floor(width / (thin and 3 or 2))) or 0
	local bar = cb.bar
	bar.opts.width, bar.opts.height = width, barH
	bar:Restyle()
	bar:ClearAllPoints()
	bar:SetPoint((above or inside) and "BOTTOMLEFT" or "TOPLEFT", frame, (above or inside) and "BOTTOMLEFT" or "TOPLEFT", lead, -barOffset)
	bar:SetSparkShown(false)
	bar.keyline:Hide()
	bar:SetTrackBacking(true)
	bar:SetInnerEdge(bar:FlatTexture(), "castEdge")
	bar:SetFillCursor(cb.kind == "player" and not (cb.thin and cb.empty) and Settings.Value(cb.kind, "castbarSpark"))
	local y = Snap(cb, barH + gap)
	local point = above and "BOTTOM" or "TOP"
	local offset = above and y or -y
	local pad = inside and Snap(cb, TEXT_PAD) or 0
	cb.textRoom = inside and Snap(cb, barH) or nil
	for _, text in ipairs({ cb.text, cb.timer }) do
		text:ClearAllPoints()
		text:SetHeight(Snap(cb, inside and barH or rowH))
		text:SetJustifyV(inside and "MIDDLE" or above and "BOTTOM" or "TOP")
	end
	local tx, ty = Nudge(cb, "castbarText")
	local mx, my = Nudge(cb, "castbarTimer")
	local slot = Slot(cb)
	local room = width - timerW - 2 * pad - (timerOn and TEXT_PAD or 0) - slot
	local mirror = thin and timerOn and Snap(cb, timerW) + Snap(cb, TEXT_PAD) or 0
	local twin = thin and slot or 0
	if room - mirror - twin < size then
		mirror, twin = 0, 0
	end
	if inside then
		cb.text:SetPoint("LEFT", bar, "LEFT", pad + tx + slot, ty)
	else
		cb.text:SetPoint(point .. "LEFT", frame, point .. "LEFT", lead + tx + slot + mirror, offset + ty)
	end
	local textW = math.max(0, room - mirror - twin)
	cb.textW = Snap(cb, textW)
	cb.text:SetWidth(cb.textW)
	cb.text:SetJustifyH(thin and "CENTER" or "LEFT")
	cb.text:SetShown(labelOn and not (cb.thin and cb.textW <= 0) and Settings.Value(cb.kind, "castbarText"))
	if inside then
		cb.timer:SetPoint("RIGHT", bar, "RIGHT", mx - pad, my)
	else
		cb.timer:SetPoint(point .. "RIGHT", frame, point .. "RIGHT", -trail + mx, offset + my)
	end
	cb.timer:SetWidth(Snap(cb, timerW))
	cb.timer:SetJustifyH("RIGHT")
	cb.timer:SetShown(timerOn)
end

local function Spark(cb)
	if cb.medal then
		cb.bar:SetFillCursorColor(unpack(SPARK))
	else
		cb.bar:SetFillCursorColor()
	end
end
CastForms.Spark = Spark

local function LayoutMedal(cb, width, height, column)
	local frame = cb.frame
	cb.geometry = { medal = true }
	cb.chrome:SetShadow(false)
	cb.chrome:SetShown(false)
	cb.panel:ClearAllPoints()
	cb.panel:SetAllPoints(frame)
	cb.slab = ns.Slab.Material(frame, cb.slab)
	Widgets.ShowSlice(cb.slab, true)
	Widgets.LayoutSlice(cb.slab, frame, select(3, Tokens.Texture("medUnitSlab")))
	ShowLock(cb)
	local inset, pad = Snap(cb, MEDAL_INSET), Snap(cb, MEDAL_TEXT_PAD)
	local fit, spec, medal = Settings.Fitted(cb.kind), ns.Geometry.SLAB[cb.kind], cb.view and cb.view.geometry and cb.view.geometry.medal
	local edge = cb.slab.texture == "medUnitSlabCap" and (fit and ns.Geometry.SLAB_FIT.cap or MEDAL_CAP) or MEDAL_INSET
	local clear = fit and cb.inline == true and medal and math.max(0, medal.w * RING_CLEAR - edge) or 0
	local medalLeft = clear > 0 and spec.side == "LEFT"
	local barW, barH = math.max(0, width - 2 * edge - clear), math.max(0, height - 2 * MEDAL_INSET)
	local icon = Settings.Value(cb.kind, "castbarIcon") == true and MedalRoom(cb.inline, height)
	local right = icon and spec.side == "LEFT"
	if icon then
		barW = math.max(0, barW - barH - MEDAL_INSET)
		Place(cb, cb.iconFrame, { x = right and width - edge - barH or edge, y = MEDAL_INSET, w = barH, h = barH })
		cb.icon:ClearAllPoints()
		cb.icon:SetAllPoints(cb.iconFrame)
	end
	cb.iconFrame:SetShown(icon)
	local bar = cb.bar
	bar.opts.width, bar.opts.height = barW, barH
	bar:Restyle()
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", Snap(cb, edge + (medalLeft and clear or 0) + (icon and not right and barH + MEDAL_INSET or 0)), -inset)
	bar:SetSparkShown(false)
	bar.keyline:Hide()
	bar:SetTrackBacking(true)
	bar:SetInnerEdge(true, "black")
	bar:SetFillCursor(not cb.empty and Settings.Value(cb.kind, "castbarSpark"))
	Spark(cb)
	local size = Settings.FontSize(cb.kind, "cast")
	local timerOn = Settings.Value(cb.kind, "castbarTimer")
	local timerW = timerOn and math.min(math.ceil(column * size), math.floor(barW / 2)) or 0
	cb.textRoom = Snap(cb, barH)
	for _, text in ipairs({ cb.text, cb.timer }) do
		text:ClearAllPoints()
		text:SetHeight(cb.textRoom)
		text:SetJustifyV("MIDDLE")
	end
	local tx, ty = Nudge(cb, "castbarText")
	local mx, my = Nudge(cb, "castbarTimer")
	local slot = Slot(cb)
	cb.text:SetPoint("LEFT", bar, "LEFT", pad + tx + slot, ty)
	cb.textW = Snap(cb, math.max(0, barW - timerW - 2 * MEDAL_TEXT_PAD - (timerOn and TEXT_PAD or 0) - slot))
	cb.text:SetWidth(cb.textW)
	cb.text:SetJustifyH("LEFT")
	cb.text:SetShown(Settings.Value(cb.kind, "castbarText"))
	cb.timer:SetPoint("RIGHT", bar, "RIGHT", mx - pad, my)
	cb.timer:SetWidth(Snap(cb, timerW))
	cb.timer:SetJustifyH("RIGHT")
	cb.timer:SetShown(timerOn)
end

function CastForms.Layout(cb, width, height)
	cb.layoutH = height
	Form(cb)
	cb.textRoom = nil
	local column = (cb.showTotal and CAPTION_TIMER_EM.elapsed or TIMER_COLUMN) + (cb.lagText and LAG_EM or 0)
	if cb.medal then
		LayoutMedal(cb, width, height, column)
		return
	end
	if cb.mode then
		LayoutCaption(cb, width, height)
		return
	end
	cb.bar:SetFillCursor(false)
	cb.bar.keyline:Show()
	cb.bar:SetTrackBacking(false)
	if cb.line then
		LayoutLine(cb, width, height, column)
		return
	end
	ShowLock(cb)
	cb.chrome:SetShadow(true)
	cb.chrome:SetShown(true)
	cb.bar:SetSparkShown(Settings.Value(cb.kind, "castbarSpark"))
	local g = CastForms.Geometry(width, height, Settings.Value(cb.kind, "castbarIcon"), Settings.Value(cb.kind, "castbarTimer"), Settings.FontSize(cb.kind, "cast"), column, cb.iconRight, Settings.Value(cb.kind, "castbarIconSize"), Least(Grid(cb)))
	cb.geometry = g
	if g.icon then
		local inset = math.min(Widgets.Border(cb.frame), g.icon.w / 2)
		Place(cb, cb.iconFrame, g.icon, Nudge(cb, "castbarIcon"))
		cb.iconChrome:Restyle()
		cb.icon:ClearAllPoints()
		cb.icon:SetPoint("TOPLEFT", cb.iconFrame, "TOPLEFT", inset, -inset)
		cb.icon:SetPoint("BOTTOMRIGHT", cb.iconFrame, "BOTTOMRIGHT", -inset, inset)
		cb.iconFrame:Show()
	else
		cb.iconFrame:Hide()
	end
	Place(cb, cb.panel, g.panel)
	cb.chrome:Restyle()
	local bar = cb.bar
	bar.opts.width, bar.opts.height = g.bar.w, g.bar.h
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", cb.frame, "TOPLEFT", Snap(cb, g.bar.x), -Snap(cb, g.bar.y))
	bar:Restyle()
	local slot, tx, ty = Slot(cb), Nudge(cb, "castbarText")
	Place(cb, cb.text, slot > 0 and Rect(g.text.x + slot, g.text.y, g.text.w - slot, g.text.h) or g.text, tx, ty)
	cb.textW = Snap(cb, g.text.w - slot)
	Place(cb, cb.timer, g.timer, Nudge(cb, "castbarTimer"))
	cb.text:SetJustifyH(g.tall and "CENTER" or "LEFT")
	cb.timer:SetJustifyH(g.tall and "CENTER" or "RIGHT")
	cb.text:SetShown(Settings.Value(cb.kind, "castbarText"))
	cb.timer:SetShown(Settings.Value(cb.kind, "castbarTimer"))
end
