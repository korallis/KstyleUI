-- Line.lua: the thin-line unit frame, a portrait disc on a hairline health bar.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Theme = K.Widgets, K.Tokens, K.Theme
local Settings, Geometry, Format = ns.Settings, ns.Geometry, ns.Format

local Line = {}
ns.Line = Line

local LEVEL_MEDAL = 3
local SHEEN = { player = true, target = true }
local PORTRAIT_SHARE = 0.82
local READOUT_SHARE, WORD_SHARE, TEXT_FLOOR, WORD_STEPS = 0.3, 0.2, 9, 10
local HURT, STEP, DIM = 0.989, 0.001, 0.62
local VEIL_SUBLEVEL = 1
local UNKNOWN_LEVEL = "??"
local HOSTILE, FRIENDLY = 3, 5
local SHORT = { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
local OUTLINE = "OUTLINE"
local RANK_EDGE, RANK_SUBLEVEL, RANK_EPS = 0.625, -7, 1e-6
local RANK_CLEAR = RANK_EDGE * (1 + 2 * 9 / 70)
local RANK = {
	elite = { "medRankElite", "gilt" }, rareelite = { "medRankElite", "gilt" },
	rare = { "medRankElite", "steelLit" }, worldboss = { "medRankBoss", "giltLit" },
}

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

local function Plain(value, kind)
	return not IsSecret(value) and type(value) == kind
end

local curves, curvesTried

local function Curves()
	if curvesTried then
		return curves
	end
	curvesTried = true
	local util = C_CurveUtil
	if not (util and type(util.CreateCurve) == "function" and UnitHealthPercent) then
		K.DevTest.Log("UnitFrames", "line frames: no curve API; the disc shows no percent and no veil")
		return nil
	end
	local kinds, made = Enum and Enum.LuaCurveType, {}
	for key, top in pairs({ hurt = 1, dim = DIM }) do
		local ok, curve = pcall(util.CreateCurve)
		if not (ok and curve) then
			K.DevTest.Log("UnitFrames", "line frames: CreateCurve failed; the disc shows no percent and no veil")
			return nil
		end
		if kinds and kinds.Step and curve.SetType then
			curve:SetType(kinds.Step)
		end
		curve:AddPoint(0, top)
		curve:AddPoint(HURT, top)
		curve:AddPoint(HURT + STEP, 0)
		curve:AddPoint(1, 0)
		made[key] = curve
	end
	curves = made
	return curves
end

function Line.ResetCurves()
	curves, curvesTried = nil, false
end

local function Place(view, region, rect)
	local Snap = Widgets.Snap
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", view.parent, "TOPLEFT", Snap(view.parent, rect.x), -Snap(view.parent, rect.y))
	region:SetSize(Snap(view.parent, rect.w), Snap(view.parent, rect.h))
end

local function Parts(view)
	local m = view.medallion
	if not view.lineVeil then
		local veil = m:CreateTexture(nil, "ARTWORK", nil, VEIL_SUBLEVEL)
		veil:SetColorTexture(Tokens.Color("black"))
		veil:AddMaskTexture(m.mask)
		veil:SetAlpha(0)
		view.lineVeil = veil
		local readout = Widgets.FontString(m, "OVERLAY")
		readout:SetJustifyH("CENTER")
		readout:SetJustifyV("MIDDLE")
		readout:SetWordWrap(false)
		readout:SetAlpha(0)
		view.lineReadout = readout
		local ruler = Widgets.FontString(m, "OVERLAY")
		ruler:SetWordWrap(false)
		ruler:Hide()
		view.lineRuler = ruler
	end
	return view.lineVeil, view.lineReadout
end

local function FullRoom(g)
	return g.lineRoom or g.nameRoom or (g.name and g.name.w)
end

local function Name(view, g)
	local name, rect, Snap, parent = view.name, g.name, Widgets.Snap, view.parent
	name:SetJustifyH(g.mirror and "RIGHT" or "LEFT")
	if not rect then
		return
	end
	local full = FullRoom(g)
	local inset = math.min(view.lineInset or 0, full)
	local room = full - inset
	if g.nameRoom then
		g.lineRoom, g.nameRoom = full, room
	end
	name:ClearAllPoints()
	name:SetPoint(g.mirror and "RIGHT" or "LEFT", parent, "TOPLEFT", Snap(parent, rect.x + (g.mirror and rect.w - inset or inset)), -Snap(parent, rect.y + rect.h / 2))
	name:SetHeight(Snap(parent, rect.h))
	name:SetWidth(view.nameBound and math.max(Widgets.Border(name), Snap(parent, room)) or 0)
	name:SetShown(room > 0)
end

local function Number(view, readout)
	if view.lineMode ~= "number" then
		view.lineMode = "number"
		Widgets.ApplyFont(readout, (Tokens.Font("number")), math.max(TEXT_FLOOR, READOUT_SHARE * view.lineSize), OUTLINE)
	end
end

local function Fit(view, word)
	local ruler, face, start = view.lineRuler, Widgets.LabelFace(), WORD_SHARE * view.lineSize
	local room = PORTRAIT_SHARE * view.lineSize
	local least = math.min(start, math.ceil(TEXT_FLOOR / (K.Scale.AppliedUserScale() * K.Scale.Pixel(1)) - 1e-6) * Widgets.Border(ruler))
	local size = start
	while true do
		Widgets.ApplyFont(ruler, face, size, OUTLINE)
		ruler:SetText(word)
		local width = ruler:GetUnboundedStringWidth()
		if not Plain(width, "number") or width <= room then
			return size
		end
		if size <= least then
			return false
		end
		size = math.max(least, size - start / WORD_STEPS)
	end
end

local function Word(view, readout, word)
	local size = view.lineWords[word]
	if size == nil then
		size = Fit(view, word)
		view.lineWords[word] = size
	end
	view.lineMode, view.lineWord = "word", word
	if not size then
		return false
	end
	Widgets.ApplyFont(readout, Widgets.LabelFace(), size, OUTLINE)
	readout:SetText(word)
	return true
end

local function Refit(view, readout)
	local mode = view.lineMode
	view.lineWords, view.lineMode = {}, nil
	if mode == "number" then
		Number(view, readout)
	elseif mode == "word" then
		readout:SetAlpha(Word(view, readout, view.lineWord) and 1 or 0)
	end
end

local function RankSide(view)
	local d, px = view.lineSize, Widgets.Border(view.medallion)
	local side = math.floor(d / RANK_EDGE / px + 0.5)
	if (side - math.floor(Widgets.Snap(view.parent, d) / px + 0.5)) % 2 ~= 0 then
		side = side + 1
	end
	return side * px
end

local function PlaceRank(view, mark)
	local side = RankSide(view)
	mark:ClearAllPoints()
	mark:SetPoint("CENTER", view.medallion, "CENTER", 0, 0)
	mark:SetSize(side, side)
end

local function Clearance(view, g)
	local parent, Snap, rect = view.parent, Widgets.Snap, g.name
	local px = Widgets.Border(parent)
	local centre = Snap(parent, g.medal.x) + Snap(parent, g.medal.w) / 2
	local reach = RANK_CLEAR * RankSide(view) / 2
	if g.mirror then
		return math.max(0, rect.x + rect.w - math.floor((centre - reach) / px + RANK_EPS) * px)
	end
	return math.max(0, math.ceil((centre + reach) / px - RANK_EPS) * px - rect.x)
end

local function Inset(view, boss)
	local g = view.geometry
	local named = view.line and g and g.form == "line" and g.name and g.medal
	local inset = boss and named and view.lineSize and Clearance(view, g) or 0
	if (view.lineInset or 0) == inset then
		return
	end
	view.lineInset = inset
	if named then
		Name(view, g)
		ns.Unit.Refit(view)
	end
end

local function Mark(view, classification)
	local mark = view.lineRank
	local spec = view.kind ~= "player" and view.medallion and Settings.Module().lineRank ~= false and not IsSecret(classification) and RANK[classification]
	if not spec then
		if mark then
			mark:Hide()
		end
		view.lineRankShown = nil
		Inset(view, false)
		return
	end
	if not mark then
		mark = view.medallion:CreateTexture(nil, "BACKGROUND", nil, RANK_SUBLEVEL)
		view.lineRank = mark
	end
	if view.lineRankShown ~= classification then
		view.lineRankShown = classification
		mark:SetTexture((Tokens.Texture(spec[1])))
		mark:SetVertexColor(Tokens.Color(spec[2]))
	end
	local g = view.geometry
	local open = g and g.mirror and 0 or 1
	mark:SetTexCoord(open, 1 - open, 0, 1)
	PlaceRank(view, mark)
	mark:Show()
	local shown = view.parent:IsVisible()
	if IsSecret(shown) or shown ~= true then
		view.lineStale = view.line
	end
	Inset(view, spec[1] == "medRankBoss")
end

function Line.Rank(view, unit)
	if view.form ~= "line" or not view.medallion then
		return
	end
	if view.kind == "player" or Settings.Module().lineRank == false or type(UnitClassification) ~= "function" then
		Mark(view, nil)
		return
	end
	Mark(view, UnitClassification(unit))
end

function Line.Leave(view, g)
	if not view.line or g.form == "line" then
		return false
	end
	view.line, view.lineStale, view.lineBadge, view.lineShown, view.lineRoom = nil, nil, nil, nil, nil
	local m = view.medallion
	m:SetPlaque()
	m.levelText:SetTextColor(Tokens.Color("steelLit"))
	view.lineVeil:Hide()
	view.lineReadout:Hide()
	if view.lineRank then
		view.lineRank:Hide()
	end
	view.lineRankShown, view.lineInset = nil, nil
	m:Sheen(false)
	m:LowHealth(nil)
	m:Hide()
	return true
end

function Line.Layout(view, g)
	if g.form ~= "line" then
		return
	end
	local m = view.medallion or Widgets.Medallion(view.parent)
	view.medallion, view.line = m, true
	local spec, rect = Geometry.LINE[view.kind] or Geometry.LINE.targettarget, g.medal
	m:SetFrameLevel(view.parent:GetFrameLevel() + LEVEL_MEDAL)
	Place(view, m, rect)
	m:SetPlaque(spec.badge, spec.font)
	m:Layout(rect.w, g.medalSide)
	m:Show()
	m:Sheen(SHEEN[view.kind] == true)
	local veil, readout = Parts(view)
	veil:Show()
	veil:ClearAllPoints()
	veil:SetAllPoints(m.portrait)
	readout:Show()
	readout:ClearAllPoints()
	readout:SetPoint("CENTER", m.portrait, "CENTER")
	local full = FullRoom(g)
	local resized = view.lineSize ~= rect.w or view.lineRoom ~= full
	view.lineSize, view.lineRoom = rect.w, full
	Name(view, g)
	if view.lineRankShown then
		Mark(view, view.lineRankShown)
	end
	Refit(view, readout)
	if resized then ns.Unit.Refit(view) end
	view.lineLow = nil
end

function Line.Settle(view, left)
	if not (left or view.line) then
		return
	end
	local shown = view.parent:IsVisible()
	if IsSecret(shown) or shown ~= true then
		view.lineStale = view.line
		return
	end
	view.lineStale = nil
	Widgets.Reanchor(view.parent)
end

function Line.Shown(view)
	if view.lineStale then
		view.lineStale = nil
		Widgets.Reanchor(view.parent)
	end
end

local function ClassFile(unit)
	local _, file = UnitClass(unit)
	return IsSecret(file) or type(file) == "string", file
end

function Line.Colors(view, unit, hostile, player, file)
	local r, g, b
	if hostile then
		r, g, b = Tokens.Color("nameHostile")
	elseif view.kind == "pet" then
		local known, own = ClassFile("player")
		if known then
			r, g, b = Theme.ClassColorForWidget(own)
		else
			r, g, b = Tokens.Color("textEmphasis")
		end
	elseif player then
		r, g, b = Theme.ClassColorForWidget(file)
	else
		r, g, b = Tokens.Color("textEmphasis")
	end
	view.name:SetTextColor(r, g, b)
	if view.lineReadout then
		view.lineReadout:SetTextColor(r, g, b)
	end
end

local function LevelOf(unit)
	local level = UnitLevel(unit)
	local classification = UnitClassification and UnitClassification(unit)
	if not (IsSecret(level) or IsSecret(classification)) and (classification == "worldboss" or type(level) ~= "number" or level <= 0) then
		return UNKNOWN_LEVEL
	end
	return level
end

local function Badge(view, unit, recolor, gone)
	local m, g = view.medallion, view.geometry
	if not (m and g and g.medalSide) then
		return
	end
	local health = view.lineBadge == "health" and not gone and Format.Badge(m.levelText, unit)
	if not health then
		m:SetLevel(LevelOf(unit))
	end
	local shown = health and "health" or "level"
	if not recolor and view.lineShown == shown then
		return
	end
	view.lineShown = shown
	if shown == "level" and view.s.levelDifficulty then
		m.levelText:SetTextColor(ns.Unit.LevelColor(unit, "gilt", nil, view.s.levelFriendly))
	else
		m.levelText:SetTextColor(Tokens.Color("gilt"))
	end
end

local function LowRing(view)
	local m = view.medallion
	local shown = m.lowFrame:IsVisible()
	if IsSecret(shown) or shown ~= true then
		return
	end
	view.lineLow = true
	if not m.low:IsRectValid() then
		m.low:ClearAllPoints()
		m.low:SetAllPoints(m.lowFrame)
	end
end

function Line.Health(view, unit)
	local veil, readout = view.lineVeil, view.lineReadout
	if view.form ~= "line" or not veil then
		return
	end
	if not view.lineLow then
		LowRing(view)
	end
	local word, state = Format.Gone(unit)
	if word then
		readout:SetAlpha(Word(view, readout, word) and 1 or 0)
		veil:SetAlpha(state == "offline" and DIM or 0)
	elseif view.s.healthText == "none" then
		readout:SetAlpha(0)
		veil:SetAlpha(0)
	else
		local c = Curves()
		Number(view, readout)
		if c and Format.Hurt(readout, unit) then
			readout:SetAlpha(UnitHealthPercent(unit, true, c.hurt))
			veil:SetAlpha(UnitHealthPercent(unit, true, c.dim))
		else
			readout:SetAlpha(0)
			veil:SetAlpha(0)
		end
	end
	Badge(view, unit, false, word ~= nil)
end

function Line.Level(view, unit)
	if view.form ~= "line" or not view.medallion then
		return
	end
	view.lineBadge = view.kind == "target" and Settings.Module().lineTargetHealth ~= false and "health" or "level"
	Badge(view, unit, true, Format.Gone(unit) ~= nil)
	Line.Rank(view, unit)
end

local function Short(value)
	for _, step in ipairs(SHORT) do
		if value >= step[1] then
			local n = value / step[1]
			return (n >= 10 and math.floor(n) or math.floor(n * 10) / 10) .. step[2]
		end
	end
	return tostring(math.floor(value))
end

function Line.Sample(view, sample)
	local veil, readout, m = view.lineVeil, view.lineReadout, view.medallion
	if view.form ~= "line" or not veil then
		return
	end
	local share = sample.healthMax > 0 and sample.health / sample.healthMax or 0
	if view.s.healthText == "none" or share >= HURT + STEP then
		readout:SetAlpha(0)
		veil:SetAlpha(0)
	else
		Number(view, readout)
		readout:SetFormattedText("%.0f", Widgets.WholePercent(share * 100))
		readout:SetAlpha(1)
		veil:SetAlpha(DIM)
	end
	Line.Colors(view, nil, sample.reaction <= HOSTILE, sample.own == true, Theme.Class())
	Mark(view, sample.classification)
	if not (view.geometry and view.geometry.medalSide) then
		return
	end
	local level = sample.level > 0 and sample.level or UNKNOWN_LEVEL
	local health = view.kind == "target" and Settings.Module().lineTargetHealth ~= false
	if health then
		m.levelText:SetText(Short(sample.health))
	else
		m:SetLevel(level)
	end
	if not health and view.s.levelDifficulty and level ~= UNKNOWN_LEVEL and (sample.reaction < FRIENDLY or view.s.levelFriendly) then
		m.levelText:SetTextColor(ns.Unit.LevelColor(nil, "gilt", level))
	else
		m.levelText:SetTextColor(Tokens.Color("gilt"))
	end
end
