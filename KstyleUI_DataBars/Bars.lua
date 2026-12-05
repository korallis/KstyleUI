-- Bars.lua: the experience, reputation and honour bars: a track that shows rested experience, the fill, segment ticks, a label in a glass plate on the line, and a tooltip; clean bars with no ornament around them (the overhaul's bible). Thin line (xp.line, Birg's) draws a sideways experience bar under Medallions as the thin-line frames' 2-unit line through the middle of its place, with no black frame, over the dark track.
local _, ns = ...

local K, L = ns.K, ns.L
local Widgets, Tokens, Motion, Theme = K.Widgets, K.Tokens, K.Motion, K.Theme
local Format, Sources, Font = ns.Format, ns.Sources, ns.Font
local floor, min, max = math.floor, math.min, math.max

local Bars = {}
ns.Bars = Bars

Bars.TOKENS = { gilt = "gilt", muted = "muted", cool = "hudRested" }
local GILT_DIM, GILT_LIT = 0.4, 0.45

local MAX_SEGMENTS = 20
local HIT_PAD = 4
local TEXT_GAP, XP_TEXT_GAP = 2, 6
local XP_CAPTION_RAISE = 1.15
local MEDAL_SEGMENTS, MEDAL_FONT_SIZE, MEDAL_TEXT_GAP = 10, 10, 3
local SLAB_STRATA = "LOW"
local CHAR_WIDTH_SHARE = 0.5
local MIN_SIZE = 2
local MAX_WIDTH, MAX_HEIGHT = 1920, 1080
local FALLBACK_WIDTH, FALLBACK_HEIGHT = 441, 5
local FALLBACK_POSITION = { anchor = "BOTTOM", x = 0, y = 0 }

local TEXT_POINTS = {
	CENTER = { "CENTER", "CENTER", 0, 0 },
	TOP = { "BOTTOM", "TOP", 0, 1 },
	BOTTOM = { "TOP", "BOTTOM", 0, -1 },
	LEFT = { "RIGHT", "LEFT", -1, 0 },
	RIGHT = { "LEFT", "RIGHT", 1, 0 },
}

local DEFS = {
	{
		id = "xp", key = "databars.xp", title = L["Experience"], read = Sources.XP,
		events = { "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED", "PLAYER_UPDATE_RESTING", "ENABLE_XP_GAIN", "DISABLE_XP_GAIN" },
	},
	{
		id = "rep", key = "databars.rep", title = L["Reputation"], read = Sources.Reputation,
		events = { "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED" },
	},
	{
		id = "honor", key = "databars.honor", title = L["Honour"], read = Sources.Honor,
		events = { "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "HONOR_XP_UPDATE", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA" },
	},
}
Bars.DEFS = DEFS
Bars.views = {}

local byId, byKey = {}, {}
for _, def in ipairs(DEFS) do
	byId[def.id], byKey[def.key] = def, def
end

local running = false

local function Size(frame)
	local w, h = frame:GetWidth(), frame:GetHeight()
	return ns.IsNumber(w) and w or 0, ns.IsNumber(h) and h or 0
end

local function SetFill(bar, value)
	bar.kValue = value
	bar:SetValue(value)
end

function Bars.GiltStops()
	local r, g, b = Tokens.Color(Bars.TOKENS.gilt)
	local kr, kg, kb, ka = Tokens.Color("black")
	local wr, wg, wb, wa = Tokens.Color("white")
	local dr, dg, db = Widgets.Mix(r, g, b, 1, kr, kg, kb, ka, GILT_DIM)
	local lr, lg, lb = Widgets.Mix(r, g, b, 1, wr, wg, wb, wa, GILT_LIT)
	return dr, dg, db, lr, lg, lb
end

local function Gradient(fill, gilt)
	local texture = fill:GetStatusBarTexture()
	if not (texture and type(texture.SetGradient) == "function" and type(CreateColor) == "function") then
		return
	end
	if gilt then
		local dr, dg, db, lr, lg, lb = Bars.GiltStops()
		texture:SetGradient("HORIZONTAL", CreateColor(dr, dg, db, 1), CreateColor(lr, lg, lb, 1))
	elseif fill.kGilt then
		local wr, wg, wb, wa = Tokens.Color("white")
		texture:SetGradient("HORIZONTAL", CreateColor(wr, wg, wb, wa), CreateColor(wr, wg, wb, wa))
	end
	fill.kGilt = gilt
end

local function Color(view, s, info)
	local fill = view.fill
	local source = s.colorSource
	local gilt = source == "gilt"
	if not gilt then
		Gradient(fill, false)
	end
	if gilt then
		fill:SetBarColor(Tokens.Color("white"))
		Gradient(fill, true)
	elseif source == "class" then
		fill:SetColorToken("accent")
	elseif source == "reaction" then
		local kind = info and info.kind
		if kind == "major" or kind == "paragon" then
			fill:SetColorToken("rare")
		elseif info and info.reaction then
			fill:SetBarColor(Theme.ReactionColor(info.reaction))
		else
			fill:SetColorToken("neutral")
		end
	else
		local c = s.color
		fill:SetBarColor(c.r, c.g, c.b, c.a or 1)
	end
	local rested = s.restedColor
	if type(rested) == "table" then
		view.track:SetBarColor(rested.r, rested.g, rested.b, rested.a or 1)
	end
end

local function LayoutTicks(view, s)
	local count = ns.IsNumber(s.segments) and floor(s.segments) or 0
	count = max(0, min(MAX_SEGMENTS, count))
	local holder, overlay = view.holder, view.overlay
	local w, h = Size(holder)
	local vertical = s.orientation == "VERTICAL"
	local border = Widgets.Border(holder)
	for i, tick in ipairs(view.ticks) do
		if count > 1 and i < count then
			tick:Show()
			tick:ClearAllPoints()
			if vertical then
				local y = Widgets.Snap(holder, h * i / count)
				Widgets.Point(tick, "BOTTOMLEFT", overlay, "BOTTOMLEFT", 0, y)
				Widgets.Point(tick, "BOTTOMRIGHT", overlay, "BOTTOMRIGHT", 0, y)
				tick:SetHeight(border)
			else
				local x = Widgets.Snap(holder, w * i / count)
				Widgets.Point(tick, "TOPLEFT", overlay, "TOPLEFT", x, 0)
				Widgets.Point(tick, "BOTTOMLEFT", overlay, "BOTTOMLEFT", x, 0)
				tick:SetWidth(border)
			end
			Widgets.Tint(tick, "edgeOuter")
		else
			tick:Hide()
		end
	end
end

local function PlaceText(view, position, medal)
	if medal then
		view.text:ClearAllPoints()
		Widgets.Point(view.text, "TOPRIGHT", view.holder, "BOTTOMRIGHT", 0, -Widgets.Snap(view.holder, MEDAL_TEXT_GAP))
		return
	end
	local p = TEXT_POINTS[position] or TEXT_POINTS.CENTER
	local gap = Widgets.Snap(view.holder, view.def.id == "xp" and position == "BOTTOM" and XP_TEXT_GAP or TEXT_GAP)
	if view.def.id == "xp" and position == "BOTTOM" then
		gap = gap - Widgets.Snap(view.holder, XP_CAPTION_RAISE)
	end
	view.text:ClearAllPoints()
	Widgets.Point(view.text, p[1], view.holder, p[2], p[3] * gap, p[4] * gap)
end

local function PlacePlate(view, s)
	local plate, text = view.plate, view.text
	local onLine = (TEXT_POINTS[s.textPosition] or TEXT_POINTS.CENTER) == TEXT_POINTS.CENTER and s.orientation ~= "VERTICAL"
	local captionColor = view.def.id == "xp" and "text" or Bars.TOKENS.muted
	if view.def.id == "xp" and s.medal and s.instrumentText ~= false then captionColor = "medTextMuted" end
	Widgets.TextColor(text, onLine and "textEmphasis" or captionColor)
	onLine = onLine and text:IsShown()
	plate:SetShown(onLine)
	if not onLine then
		return
	end
	local _, size = text:GetFont()
	size = ns.IsNumber(size) and size or s.fontSize
	local holder = view.holder
	local label = text:GetText()
	local guess = type(label) == "string" and not ns.IsSecret(label) and #label * size * CHAR_WIDTH_SHARE or 0
	local width = Widgets.TextWidth(text, guess) + 2 * Widgets.Snap(holder, Tokens.Size("gapMedium"))
	local height = size + 2 * Widgets.Snap(holder, Tokens.Size("gapTiny"))
	plate:ClearAllPoints()
	Widgets.Point(plate, "CENTER", text, "CENTER")
	plate:SetSize(Widgets.Snap(holder, width), Widgets.Snap(holder, height))
end

local function TextFor(s, info)
	if not info or s.text == "none" then
		return nil
	end
	if info.capped then
		return info.label
	end
	local text = Format.BarText(s.text, info.current, info.max, info.label, info.short, info.rested, info.kind == "paragon")
	return text and info.rewardPending and s.rewardMarker and text .. Format.DOT .. "*" or text
end

local function UpdateText(view, s, info)
	local value = TextFor(s, info)
	if value then
		view.text:SetText(value)
	end
	local shown = value ~= nil and (not s.textHover or view.hovered == true)
	view.text:SetShown(shown)
	PlacePlate(view, s)
	Widgets.TextScrim(view.text, shown and not view.plate:IsShown())
	if view.onCaption then view.onCaption(view) end
end

local function Values(view, s, info, instant)
	local fill, track = view.fill, view.track
	local rangeChanged = view.max ~= info.max or view.level ~= info.level or view.kind ~= info.kind
	view.max, view.level, view.kind = info.max, info.level, info.kind
	fill:SetMinMaxValues(0, info.max)
	track:SetMinMaxValues(0, info.max)
	local from = fill.kValue
	if instant or rangeChanged or from == nil then
		if view.tween then
			Motion.Stop(view.tween)
			view.tween = nil
		end
		SetFill(fill, info.current)
	else
		view.tween = Motion.Tween(fill, SetFill, from, info.current, Tokens.Duration("fade"), Tokens.Easing("fade"))
	end
	local rested = 0
	if s.rested and ns.IsNumber(info.rested) and info.rested > 0 then
		rested = min(info.current + info.rested, info.max)
	end
	track:SetValue(rested)
	Bars.Quest(view, s, info)
end

local QUEST_POINTS = {
	HORIZONTAL = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }, REVERSE = { "TOPRIGHT", "TOPLEFT", "BOTTOMRIGHT", "BOTTOMLEFT" },
	VERTICAL = { "BOTTOMLEFT", "TOPLEFT", "BOTTOMRIGHT", "TOPRIGHT" }, VERTICALREVERSE = { "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT" },
}
local questXP = 0
function Bars.Quest(view, s, info)
	local xp = view.def.id == "xp" and s.questXP == true and info and (info.quest or questXP) or 0
	local room = info and info.max > 0 and min(xp, info.max - info.current) / info.max or 0
	if room <= 0 then
		if view.questSig then
			view.quest:Hide()
			view.questSig = nil
		end
		return
	end
	view.quest = view.quest or view.fill:CreateTexture(nil, "ARTWORK")
	local quest, vertical, c = view.quest, s.orientation == "VERTICAL", s.questColor
	local direction = (vertical and "VERTICAL" or "") .. (s.reverse and "REVERSE" or "")
	local points = QUEST_POINTS[direction] or QUEST_POINTS.HORIZONTAL
	local fill, w, h = view.fill:GetStatusBarTexture(), Size(view.fill)
	local sig = table.concat({ room, w, h, direction, s.texture, c.r, c.g, c.b, c.a or 1 }, ":")
	if view.questSig == sig then return end
	view.questSig = sig
	quest:ClearAllPoints()
	Widgets.Point(quest, points[1], fill, points[2])
	Widgets.Point(quest, points[3], fill, points[4])
	if vertical then quest:SetHeight(Widgets.Snap(quest, h * room)) else quest:SetWidth(Widgets.Snap(quest, w * room)) end
	quest:SetTexture(s.texture)
	quest:SetVertexColor(c.r, c.g, c.b, c.a or 1)
	quest:Show()
end

local function Footprint(key)
	local layouts = K.Setup and K.Setup.Layouts
	local element = layouts and layouts.Element(key)
	if element then
		return element.width, element.height, element.label, layouts.Default(key)
	end
	ns.LogOnce("footprint:" .. key, key .. " has no footprint in Setup.Layouts; using the fallback size and position")
	return FALLBACK_WIDTH, FALLBACK_HEIGHT, key, { anchor = FALLBACK_POSITION.anchor, x = FALLBACK_POSITION.x, y = FALLBACK_POSITION.y }
end

local function Register(view)
	local key = view.def.key
	local width, height, label, position = Footprint(key)
	view.holder:SetSize(width, height)
	K.Layout.Register(view.holder, key, position, {
		label = label, module = ns.MODULE, resizable = true,
		minWidth = MIN_SIZE, minHeight = MIN_SIZE, maxWidth = MAX_WIDTH, maxHeight = MAX_HEIGHT,
	})
end

local function Style(view, s)
	local fill, track = view.fill, view.track
	local orientation = s.orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL"
	local line = view.def.id == "xp" and s.line == true and orientation == "HORIZONTAL" and Widgets.Medallions()
	local lineH = line and max(Widgets.Border(view.holder), Widgets.Snap(view.holder, Widgets.LINE_BAR)) or nil
	fill.opts.height, track.opts.height = lineH, lineH
	fill:SetLine(line)
	track:SetLine(line)
	fill:SetBarTexture(s.texture)
	track:SetBarTexture(s.texture)
	fill:SetOrientation(orientation)
	track:SetOrientation(orientation)
	fill:SetReverseFill(s.reverse == true)
	track:SetReverseFill(s.reverse == true)
	track.barEdge:SetShown(s.border ~= false and not line)
	local strip = view.def.id == "xp" or s.medal == true
	if view.stripped and not strip then
		view.stripped = false
		for _, bar in ipairs({ track, fill }) do
			bar:ClearAllPoints()
			bar:SetAllPoints(view.content)
		end
		view.edge:Hide()
		fill:SetInnerEdge(false)
		track.lit:Show()
		track.shade:Show()
	end
	if strip then
		view.stripped = true
		local edge = Widgets.Border(view.holder)
		for _, bar in ipairs({ track, fill }) do
			bar:ClearAllPoints()
			if line then
				Widgets.Point(bar, "LEFT", view.content, "LEFT")
				Widgets.Point(bar, "RIGHT", view.content, "RIGHT")
				bar:SetHeight(lineH)
			else
				Widgets.Point(bar, "TOPLEFT", view.content, "TOPLEFT", edge, -edge)
				Widgets.Point(bar, "BOTTOMRIGHT", view.content, "BOTTOMRIGHT", -edge, edge)
			end
		end
		view.edge:SetColorTexture(Widgets.Rgba("black", 1))
		view.edge:SetShown(not line)
		fill:SetInnerEdge(fill:FlatTexture(), "barEdge")
		if fill.barEdge then
			fill.barEdge:SetShown(false)
		end
		track.lit:Hide()
		track.shade:Hide()
	end
	if orientation == "VERTICAL" then
		view.holder:SetHitRectInsets(-HIT_PAD, -HIT_PAD, 0, 0)
	else
		view.holder:SetHitRectInsets(0, 0, -HIT_PAD, -HIT_PAD)
	end
	LayoutTicks(view, s)
	Font.Caption(view.text, s, view.def.id == "xp" and s.medal)
	PlaceText(view, s.textPosition, s.medal)
end

function Bars.PaintValues(view, s, info, instant)
	Color(view, s, info)
	if info then
		Values(view, s, info, instant)
	end
	UpdateText(view, s, info)
end

function Bars.Paint(view, s, info, instant)
	Style(view, s)
	view.styled = true
	Bars.PaintValues(view, s, info, instant)
end

local function AddTooltip(view, tip)
	local info = view.info
	tip:AddTitle(view.def.title)
	if not info then
		tip:AddLine(L["Nothing to show right now."], "textDisabled")
		return
	end
	local id = view.def.id
	if id == "rep" then
		tip:AddLine(info.name, "textEmphasis")
		tip:AddDoubleLine(L["Standing"], info.standing)
	else
		tip:AddLine(info.label, "textEmphasis")
	end
	if info.capped then
		tip:AddLine(L["Fully earned."], "text")
		return
	end
	tip:AddDivider()
	tip:AddDoubleLine(L["Progress"], Format.BarText("valuePercent", info.current, info.max, nil, nil, nil, info.kind == "paragon"))
	tip:AddDoubleLine(L["Remaining"], Format.Number(max(0, info.max - info.current)))
	if id == "xp" and info.rested > 0 then
		tip:AddDoubleLine(info.restName or L["Rested"], Format.Number(info.rested) .. " (" .. Format.Percent(info.rested, info.max, true) .. "%)")
	elseif id == "rep" and info.rewardPending then
		tip:AddLine(L["A paragon reward is waiting for you."], "friendly")
	elseif id == "honor" and info.kind == "rank" then
		tip:AddLine(L["Rank points earned toward your next PvP rank."], "text")
	end
	local quest = id == "xp" and ns.Settings().xp.questXP and questXP or 0
	if quest > 0 then tip:AddDoubleLine(L["Completed quests"], Format.Number(quest)) end
end

local function Settings(view)
	local s = ns.Settings()[view.def.id]
	if K.HudStyle.Current() ~= "medallions" or s.matchBars == false then
		return s
	end
	local medal = view.medalSettings or {}
	view.medalSettings = medal
	for key, value in pairs(s) do
		medal[key] = value
	end
	medal.medal, medal.border, medal.textPosition = true, false, "BOTTOM"
	if view.def.id == "xp" then
		medal.textHover = false
		local caption = Bars.captionHeld
		if caption == nil then caption = s.caption ~= false end
		view.caption = caption
		if not caption then
			medal.text = "none"
		end
	else
		medal.texture, medal.segments, medal.fontSize = Tokens.Texture("barFlat"), MEDAL_SEGMENTS, MEDAL_FONT_SIZE
	end
	return medal
end
Bars.Settings = Settings

local function OnEnter(holder)
	local view = holder.kView
	if not view.info then return end
	view.hovered = true
	if running then
		UpdateText(view, Settings(view), view.info)
	end
	local tip = Widgets.Tooltip()
	tip:SetOwner(holder, "ANCHOR_TOP")
	K.Call(AddTooltip, view, tip)
	tip:Show()
end

local function OnLeave(holder)
	local view = holder.kView
	view.hovered = false
	if running then
		UpdateText(view, Settings(view), view.info)
	end
	local tip = Widgets.Tooltip()
	if tip:IsOwned(holder) then
		tip:Hide()
	end
end

function Bars.NewView(parent, def)
	local view = { def = def, ticks = {} }
	local holder = CreateFrame("Frame", nil, parent)
	holder.kView = view
	view.holder = holder
	local content = CreateFrame("Frame", nil, holder)
	content:SetAllPoints(holder)
	content:HookScript("OnShow", Widgets.Reanchor)
	view.content = content
	view.edge = content:CreateTexture(nil, "BACKGROUND")
	view.edge:SetAllPoints(content)
	view.edge:Hide()
	local track = Widgets.StatusBar(content, { background = "track", border = true, glass = false, min = 0, max = 1, value = 0 })
	track:SetAllPoints(content)
	local fill = Widgets.StatusBar(content, { background = false, border = def.id == "xp", min = 0, max = 1, value = 0 })
	fill:SetAllPoints(content)
	fill:SetFrameLevel(track:GetFrameLevel() + 1)
	local overlay = CreateFrame("Frame", nil, content)
	overlay:SetAllPoints(content)
	overlay:SetFrameLevel(fill:GetFrameLevel() + 1)
	view.track, view.fill, view.overlay = track, fill, overlay
	for i = 1, MAX_SEGMENTS - 1 do
		local tick = overlay:CreateTexture(nil, "OVERLAY")
		tick:SetColorTexture(Tokens.Color("white"))
		tick:Hide()
		view.ticks[i] = tick
	end
	local plate = CreateFrame("Frame", nil, overlay)
	plate:SetFrameLevel(overlay:GetFrameLevel() + 1)
	plate.chrome = Widgets.Chrome(plate, { shape = "tile", fill = "surface", shadow = false, edge = "edgeBar" })
	plate:Hide()
	view.plate = plate
	local label = CreateFrame("Frame", nil, overlay)
	label:SetAllPoints(overlay)
	label:SetFrameLevel(plate:GetFrameLevel() + 1)
	view.text = Widgets.FontString(label, "OVERLAY")
	Widgets.TextColor(view.text, "textEmphasis")
	view.text:Hide()
	return view
end

local function Lower(view, lowered)
	if lowered == view.lowered then
		return
	end
	view.lowered = lowered
	view.holder:SetFrameStrata(lowered and SLAB_STRATA or view.strata)
	Register(view)
end

local function Build(def)
	local view = Bars.NewView(K.Scale.Root(), def)
	local holder = view.holder
	holder:EnableMouse(true)
	holder:HookScript("OnEnter", OnEnter)
	holder:HookScript("OnLeave", OnLeave)
	view.strata, view.lowered = holder:GetFrameStrata(), false
	Register(view)
	Bars.views[def.id] = view
	return view
end

function Bars.Update(id, instant)
	local view = Bars.views[id]
	if not view or not running then
		return
	end
	local s = Settings(view)
	Lower(view, view.def.id == "xp" and s.medal == true)
	local info, why = view.def.read()
	if info and id == "honor" and s.show == "pvp" and not Sources.InPvP() then
		info, why = nil, "not in PvP"
	end
	if not info and view.why ~= why then
		ns.Log(id .. " bar hidden: " .. tostring(why))
	end
	view.info, view.why = info, why
	local shown = info ~= nil
	view.shown = shown
	view.content:SetShown(shown)
	view.holder:EnableMouse(shown)
	if view.hovered then
		if not shown then OnLeave(view.holder)
		elseif Widgets.Tooltip():IsOwned(view.holder) then OnEnter(view.holder) end
	end
	if instant or not view.styled then
		Bars.Paint(view, s, info, instant)
	else
		Bars.PaintValues(view, s, info, instant)
	end
end

function Bars.UpdateAll(instant)
	for _, def in ipairs(DEFS) do
		Bars.Update(def.id, instant)
	end
end

local function MatchOrientation(def)
	local s = ns.Settings()[def.id]
	local layout = K.Layout.Get(def.key)
	if not layout then
		return
	end
	local w, h = layout.width, layout.height
	local vertical = s.orientation == "VERTICAL"
	if (vertical and w > h) or (not vertical and h > w) then
		local ok, why = K.Layout.Update(def.key, { width = h, height = w })
		if not ok then
			ns.Log("could not turn " .. def.key .. ": " .. tostring(why))
		end
	end
end

local function MatchAll()
	for _, def in ipairs(DEFS) do
		MatchOrientation(def)
	end
end

local questEvents = false
local function QuestChanged()
	questXP = Sources.QuestXP()
	Bars.Update("xp")
end
local function QuestEvents()
	local on = running and ns.Settings().xp.questXP == true
	if on == questEvents then return end
	questEvents = on
	if on then
		questXP = Sources.QuestXP()
		K.Events.Register("DataBars.QuestXP", "QUEST_LOG_UPDATE", QuestChanged)
		K.Events.Register("DataBars.QuestXP", "PLAYER_LEVEL_UP", QuestChanged)
	else
		K.Events.UnregisterAll("DataBars.QuestXP")
	end
end

function Bars.Enable()
	running = true
	for _, def in ipairs(DEFS) do
		local view = Bars.views[def.id] or Build(def)
		view.holder:Show()
	end
	MatchAll()
	QuestEvents()
	Bars.UpdateAll(true)
end

function Bars.Running()
	return running
end

function Bars.Disable()
	running = false
	QuestEvents()
	for _, view in pairs(Bars.views) do
		if view.tween then
			Motion.Stop(view.tween, true)
			view.tween = nil
		end
		view.hovered = false
		view.holder:Hide()
		local tip = Widgets.Tooltip()
		if tip:IsOwned(view.holder) then
			tip:Hide()
		end
	end
end

local function HoldCaption(refresh)
	local view = Bars.views.xp
	local Strip = ns.Strip
	if Bars.captionHeld ~= nil or not view or not (InCombatLockdown() and Strip and (refresh and Strip.Docked() or Strip.Pending())) then
		return
	end
	Bars.captionHeld = Strip.Caption()
	K.Combat.Queue(function()
		Bars.captionHeld = nil
		Bars.Update("xp", true)
		ns.Strip.Refresh()
	end)
end

function Bars.Setting(key)
	local id, field = key:match("^(%a+)%.(.+)$")
	local def = id and byId[id]
	if not def then
		return
	end
	if key == "xp.caption" then
		HoldCaption()
	end
	if field == "orientation" then
		MatchOrientation(def)
	end
	QuestEvents()
	Bars.Update(id, true)
end

for _, def in ipairs(DEFS) do
	local id = def.id
	local function update()
		Bars.Update(id)
	end
	for _, event in ipairs(def.events) do
		ns.Listen(event, update)
	end
	ns.Listen("PLAYER_ENTERING_WORLD", update)
end

ns.Subscribe("LayoutChanged", function(key)
	local def = byKey[key]
	if running and def then
		Bars.Update(def.id, true)
	end
end)

ns.Subscribe("HudStyleChanged", function()
	Bars.UpdateAll(true)
end)

ns.AddPart({ Enable = Bars.Enable, Disable = Bars.Disable, Setting = Bars.Setting, Refresh = function()
	HoldCaption(true)
	MatchAll()
	QuestEvents()
	Bars.UpdateAll(true)
end })
