-- Swing.lua: the swing timer: one bar per hand from PLAYER_SWING, in place of Blizzard's swing timers, which it holds at alpha 0 while it runs.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Theme = K.Widgets, K.Tokens, K.Theme
local Logic = ns.Logic

local KEY = "meters.swing"
local OUT_OF_RANGE_ALPHA = 0.4
local LINGER = 1.5
local LIMITS = { minWidth = 40, maxWidth = 800, minHeight = 2, maxHeight = 64 }
local EVENTS = {
	"PLAYER_SWING", "PLAYER_SWING_RANGE_UPDATE", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"PLAYER_ENTERING_WORLD", "WEAPON_SLOT_CHANGED",
}
local BLIZZARD = { "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame" }

local types = Enum and Enum.PlayerSwingType or {}
local MAIN, OFF, RANGED = types.MainHand or 0, types.OffHand or 1, types.Ranged or 2
local SLOTS = {
	{ type = MAIN, key = "mainHand", name = K.L["Main hand"] },
	{ type = OFF, key = "offHand", name = K.L["Off hand"] },
	{ type = RANGED, key = "ranged", name = K.L["Ranged"] },
}
local SLOT = {}
for _, slot in ipairs(SLOTS) do
	SLOT[slot.type] = slot
end

local Swing = { section = "swing", key = KEY, bars = {}, state = {}, weapons = {}, count = 0, dirty = true }
ns.defaults.swing.attached = true
Swing.LINGER = LINGER
ns.Swing = Swing

local WEAK = { __mode = "k" }
local held = setmetatable({}, WEAK)
local hooked = setmetatable({}, WEAK)
local wanted = setmetatable({}, WEAK)
local busy = false

local function Rehold(frame, alpha)
	if busy then
		return
	end
	if not Logic.IsSecret(alpha) then
		wanted[frame] = alpha
	end
	if not held[frame] or not Logic.IsSecret(alpha) and alpha == 0 then
		return
	end
	busy = true
	pcall(frame.SetAlpha, frame, 0)
	busy = false
end

local function Hold(name)
	local frame = _G[name]
	if frame == nil then
		ns.LogOnce("noBlizzard:" .. name, name .. " is missing on this client; nothing to replace")
		return
	end
	if held[frame] then
		return
	end
	local alpha = Logic.Plain(frame:GetAlpha())
	if alpha then
		wanted[frame] = alpha
	end
	held[frame] = true
	if not hooked[frame] then
		hooked[frame] = true
		hooksecurefunc(frame, "SetAlpha", Rehold)
		ns.LogOnce("swingHold:" .. name, name .. " is held at alpha 0 while KstyleUI's swing timer runs")
	end
	busy = true
	pcall(frame.SetAlpha, frame, 0)
	busy = false
end

local function Release(name)
	local frame = _G[name]
	if frame == nil or not held[frame] then
		return
	end
	held[frame] = nil
	busy = true
	pcall(frame.SetAlpha, frame, wanted[frame] or 1)
	busy = false
end

local function Enabled(slot)
	return ns.Get("swing." .. slot.key) == true
end

local function Speed(slotType)
	if type(UnitAttackSpeed) ~= "function" then
		return nil
	end
	local main, off, ranged = UnitAttackSpeed("player")
	local speed = main
	if slotType == OFF then
		speed = off
	elseif slotType == RANGED then
		speed = ranged
	end
	if Logic.IsSecret(speed) then
		return nil, true
	end
	speed = Logic.Plain(speed)
	if speed and speed > 0 then
		return speed
	end
	return nil
end

local function UpdateWeapons()
	local weapons = Swing.weapons
	weapons[MAIN] = true
	weapons[OFF] = Speed(OFF) ~= nil
	weapons[RANGED] = Speed(RANGED) ~= nil
end

local function Now()
	if type(GetTime) == "function" then
		return Logic.Plain(GetTime())
	end
	return nil
end

local function Lingering(st, now)
	return st.idleAt ~= nil and now ~= nil and now - st.idleAt < LINGER
end

local function AnyRunning(now)
	for _, slot in ipairs(SLOTS) do
		local st = Swing.state[slot.type]
		if st.running or st.engine or Lingering(st, now) then
			return true
		end
	end
	return false
end

local function Visible(slot, now)
	if not Enabled(slot) then
		return false
	end
	local st = Swing.state[slot.type]
	if st.running or st.engine or Lingering(st, now) then
		return true
	end
	if ns.Get("swing.hideIdle") then
		return false
	end
	return not AnyRunning(now) and Swing.weapons[slot.type] == true
end

local function Arrange()
	local holder = Swing.holder
	local now = Now()
	local mask = 0
	for _, slot in ipairs(SLOTS) do
		if Visible(slot, now) then
			mask = mask + 2 ^ slot.type
		end
	end
	if mask == Swing.mask and not Swing.dirty then
		return
	end
	Swing.mask, Swing.dirty = mask, false
	local width, height = ns.Footprint(KEY)
	width = Logic.Plain(holder:GetWidth()) or width
	height = Logic.Plain(holder:GetHeight()) or height
	local vertical = ns.Get("swing.orientation") == "VERTICAL"
	local gap = Widgets.Snap(holder, ns.Get("swing.spacing"))
	local count = 0
	for _, slot in ipairs(SLOTS) do
		if Visible(slot, now) then
			count = count + 1
		end
	end
	Swing.count = count
	for _, slot in ipairs(SLOTS) do
		Swing.bars[slot.type].label:SetText(count > 1 and slot.name or K.L["Swing timer"])
	end
	local attached = ns.Get("swing.attached")
	local across = attached and not vertical
	local size = Logic.Split((vertical or across) and width or height, count, gap)
	local index = 0
	for _, slot in ipairs(SLOTS) do
		local bar = Swing.bars[slot.type]
		if Visible(slot, now) then
			local offset = Widgets.Snap(holder, index * (size + gap))
			index = index + 1
			bar.opts.width = (vertical or across) and size or width
			bar.opts.height = (vertical or across) and height or size
			local line = Swing.line and not vertical
			local room = bar.opts.height
			if line then bar.opts.height = math.max(Widgets.Border(bar), Widgets.Snap(holder, Widgets.LINE_BAR)) end
			bar:Restyle()
			bar:ClearAllPoints()
			if vertical or across then
				bar:SetPoint("BOTTOMLEFT", Swing.content, "BOTTOMLEFT", offset, 0)
			else
				bar:SetPoint("TOPLEFT", Swing.content, "TOPLEFT", 0, -offset - (line and Widgets.Snap(holder, size) - bar.opts.height or 0))
			end
			bar:Show()
			if across then
				for _, text in ipairs({ bar.label, bar.time }) do
					local path, fontSize, flags = text:GetFont()
					Widgets.ApplyFont(text, path, math.min(fontSize, room - 4), flags)
					text:SetWordWrap(false)
				end
				local pad, inset = Widgets.Snap(bar, 1), Widgets.Snap(bar, Tokens.Size("gapSmall"))
				local air = Widgets.Snap(bar, Tokens.Size("gapTiny"))
				local textHeight = Widgets.Snap(bar, math.max(1, line and room - bar.opts.height - air or room - 2))
				Widgets.Size(bar.time, 26, textHeight)
				bar.time:ClearAllPoints()
				Widgets.Size(bar.label, math.max(1, bar.opts.width - 26 - 2 * inset), textHeight)
				bar.label:ClearAllPoints()
				if line then
					bar.time:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, air)
					bar.label:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, air)
				else
					bar.time:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -inset, -pad)
					bar.label:SetPoint("TOPLEFT", bar, "TOPLEFT", inset, -pad)
				end
			end
			local fits = not attached or (not vertical and room >= 10 and bar.opts.width >= 90)
			bar.time:SetShown(Swing.showTime and fits)
			bar.label:SetShown((Swing.showTime or attached) and fits and not vertical and ns.Get("swing.label") ~= false)
		else
			bar:Hide()
		end
	end
end

local function PaintRange()
	local check = ns.Get("swing.range")
	for _, slot in ipairs(SLOTS) do
		local st = Swing.state[slot.type]
		local dim = check and st.outOfRange and not st.running
		Swing.bars[slot.type]:SetAlpha(dim and OUT_OF_RANGE_ALPHA or 1)
	end
end

local function Refresh()
	if not Swing.holder then
		return
	end
	Arrange()
	local shown = ns.Get("swing.shown") and Swing.count > 0
	if shown and ns.Get("swing.hideIdle") then
		shown = AnyRunning(Now())
	end
	Swing.content:SetShown(shown)
	PaintRange()
end

local function SetTimeText(bar, value)
	if value ~= bar.lastTimeText then
		bar.time:SetText(value)
		bar.lastTimeText = value
	end
end

local function Clear(slot, linger)
	local st, bar = Swing.state[slot.type], Swing.bars[slot.type]
	st.running, st.engine = false, false
	st.idleAt = linger and Now() or nil
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(linger and 1 or 0)
	SetTimeText(bar, "")
end

local function OnUpdate()
	local now = GetTime()
	local any = false
	local showTime = Swing.showTime
	for _, slot in ipairs(SLOTS) do
		local st = Swing.state[slot.type]
		if st.running then
			local fraction, left, done = Logic.SwingProgress(st.start, st.duration, now)
			if not fraction or done then
				Clear(slot, true)
				any = any or Lingering(st, now)
			else
				local bar = Swing.bars[slot.type]
				bar:SetValue(fraction)
				if showTime then
					SetTimeText(bar, Logic.FormatSeconds(left))
				end
				any = true
			end
		elseif Lingering(st, now) then
			any = true
		elseif st.idleAt then
			st.idleAt = nil
			Swing.bars[slot.type]:SetValue(0)
			Swing.dirty = true
		end
	end
	if not any then
		Swing.driver:SetScript("OnUpdate", nil)
	end
	if not any or Swing.dirty then
		Refresh()
	end
end

local function StartEngine(slot, duration)
	local st, bar = Swing.state[slot.type], Swing.bars[slot.type]
	local util = C_DurationUtil
	if not (util and type(util.CreateDuration) == "function") then
		ns.LogOnce("swingSecret", "a swing arrived with a secret duration and C_DurationUtil is missing; that swing is not shown")
		return
	end
	st.durationObject = st.durationObject or util.CreateDuration()
	local ok = pcall(st.durationObject.SetTimeFromStart, st.durationObject, GetTime(), duration)
	if ok and bar:SetBarDuration(st.durationObject) then
		st.running, st.engine = false, true
		SetTimeText(bar, "")
		ns.LogOnce("swingEngine", "a swing arrived with a secret duration; the engine fills the bar from a duration object")
	else
		ns.LogOnce("swingEngineFailed", "a swing arrived with a secret duration that a duration object refused; that swing is not shown")
	end
end

local function OnSwing(duration, swingType)
	if Logic.IsSecret(swingType) then
		ns.LogOnce("swingType", "PLAYER_SWING sent a secret swing type; that swing is not shown")
		return
	end
	local slot = SLOT[swingType]
	if not slot or not Enabled(slot) then
		return
	end
	local st = Swing.state[slot.type]
	st.outOfRange, st.idleAt = false, nil
	local bar = Swing.bars[slot.type]
	if ns.Get("swing.attached") and K.Motion.Level() ~= "off" then
		K.Motion.Stop(bar.resetMotion)
		bar.reset:SetAlpha(0.24)
		bar.resetMotion = K.Motion.Tween(bar.reset, "SetAlpha", 0.24, 0, Tokens.Duration("hover"), "outQuad")
	end
	if Logic.IsSecret(duration) then
		StartEngine(slot, duration)
		Refresh()
		return
	end
	duration = Logic.Plain(duration)
	if not duration or duration <= 0 then
		return
	end
	st.start, st.duration, st.running, st.engine = GetTime(), duration, true, false
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	if Swing.showTime then
		SetTimeText(bar, Logic.FormatSeconds(duration))
	end
	Swing.driver:SetScript("OnUpdate", OnUpdate)
	Refresh()
end

local function RestartForWeapons()
	local now = GetTime()
	for _, slot in ipairs(SLOTS) do
		local st = Swing.state[slot.type]
		if st.running then
			local speed = Speed(slot.type)
			if speed then
				st.start, st.duration = now, speed
			else
				Clear(slot)
			end
		end
	end
end

local function ClearUnarmed()
	for _, slot in ipairs(SLOTS) do
		local st = Swing.state[slot.type]
		if slot.type ~= MAIN and (st.running or st.engine) then
			local speed, secret = Speed(slot.type)
			if not speed and not secret then
				Clear(slot)
			end
		end
	end
end

local function CheckRange()
	local timer = C_SwingTimer
	local query = timer and timer.IsTargetWithinSwingRange
	for _, slot in ipairs(SLOTS) do
		local st = Swing.state[slot.type]
		st.outOfRange = false
		if type(query) == "function" then
			local ok, inRange = pcall(query, slot.type)
			st.outOfRange = ok and not Logic.IsSecret(inRange) and inRange == false
		end
	end
end

local rangeAsked = {}

local function EnableRangeChecks()
	local timer = C_SwingTimer
	if not (timer and type(timer.EnableRangeCheck) == "function") then
		ns.LogOnce("noRangeCheck", "C_SwingTimer.EnableRangeCheck is missing; the swing timer checks range on target changes only")
		return
	end
	for _, slot in ipairs(SLOTS) do
		if Enabled(slot) and not rangeAsked[slot.type] then
			rangeAsked[slot.type] = true
			pcall(timer.EnableRangeCheck, slot.type, true)
		end
	end
end

function Swing:OnEvent(event, ...)
	if event == "PLAYER_SWING" then
		OnSwing(...)
	elseif event == "PLAYER_SWING_RANGE_UPDATE" then
		local swingType, inRange, checks = ...
		if Logic.IsSecret(swingType) or Logic.IsSecret(inRange) or Logic.IsSecret(checks) then
			return
		end
		local slot = SLOT[swingType]
		if slot then
			self.state[slot.type].outOfRange = checks == true and inRange == false
			PaintRange()
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		CheckRange()
		PaintRange()
	elseif event == "PLAYER_REGEN_DISABLED" then
		Refresh()
	elseif event == "PLAYER_REGEN_ENABLED" then
		for _, slot in ipairs(SLOTS) do
			if self.state[slot.type].engine then
				Clear(slot)
			end
		end
		Refresh()
	elseif event == "WEAPON_SLOT_CHANGED" then
		UpdateWeapons()
		RestartForWeapons()
		Refresh()
	else
		UpdateWeapons()
		ClearUnarmed()
		Refresh()
	end
end

local function Style()
	local orientation = ns.Get("swing.orientation")
	local reverse = ns.Get("swing.reverse")
	local showTime = ns.Get("swing.time")
	local attached = ns.Get("swing.attached")
	local line = ns.Get("lineBars") and orientation ~= "VERTICAL"
	Swing.showTime, Swing.line = showTime, line
	Swing.dirty = true
	local r, g, b = ns.BarColor("swing", Theme.Class(), "friendly")
	for _, slot in ipairs(SLOTS) do
		local bar = Swing.bars[slot.type]
		bar:SetBarTexture(attached and "Flat" or ns.Get("swing.texture"))
		bar:SetOrientation(orientation)
		bar.vertical = orientation == "VERTICAL"
		bar:SetReverseFill(reverse)
		bar:SetBarColor(r, g, b)
		if not attached then
			K.Motion.Stop(bar.resetMotion)
			bar.reset:SetAlpha(0)
			bar.time:SetSize(0, 0)
			bar.label:SetSize(0, 0)
		end
		bar:SetInnerEdge(attached and not line, "castEdge")
		bar:SetTrackBacking(attached and not line)
		bar:SetLine(line)
		bar.barEdge:SetShown(not line)
		ns.ApplyFont(bar.time, "swing", nil, attached and "time" or nil)
		bar.time:ClearAllPoints()
		if bar.vertical then
			bar.time:SetPoint("BOTTOM", bar, "TOP", 0, Widgets.Snap(bar, Tokens.Size("gapTiny")))
		elseif line then
			bar.time:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, Widgets.Snap(bar, Tokens.Size("gapTiny")))
		else
			bar.time:SetPoint("RIGHT", bar, "RIGHT", -Widgets.Snap(bar, Tokens.Size("gapSmall")), 0)
		end
		bar.time:SetShown(showTime)
		if not showTime then
			SetTimeText(bar, "")
		end
		ns.ApplyFont(bar.label, "swing", nil, attached and "caps" or nil)
		Widgets.TextColor(bar.label, "text")
		Widgets.TextColor(bar.time, "white")
		if attached and Widgets.Readability("readableBars") then
			Widgets.InkText(bar.label, Tokens.Color("track"))
			Widgets.InkText(bar.time, Tokens.Color("track"))
		end
		bar.label:ClearAllPoints()
		bar.label:SetPoint("RIGHT", bar.time, "LEFT", -Widgets.Snap(bar, Tokens.Size("gapSmall")), 0)
		bar.label:SetShown(showTime and not bar.vertical and ns.Get("swing.label") ~= false)
		bar.label:SetJustifyH(attached and "LEFT" or "RIGHT")
	end
end

local function Build()
	local width, height = ns.Footprint(KEY)
	local holder = CreateFrame("Frame", nil, K.Scale.Root())
	holder:SetSize(width or 260, height or 8)
	local content = CreateFrame("Frame", nil, holder)
	content:SetAllPoints(holder)
	content:Hide()
	Swing.content = content
	Swing.driver = CreateFrame("Frame")
	for _, slot in ipairs(SLOTS) do
		local bar = Widgets.StatusBar(content, {
			texture = ns.Get("swing.texture"), background = "track", border = true, min = 0, max = 1, value = 0,
			width = width or 260, height = height or 8,
		})
		bar.time = Widgets.FontString(bar, "OVERLAY")
		bar.time:SetJustifyH("RIGHT")
		bar.label = Widgets.FontString(bar, "OVERLAY")
		bar.label:SetJustifyH("RIGHT")
		bar.label:SetText(K.L["Swing timer"])
		bar.reset = bar:CreateTexture(nil, "OVERLAY")
		bar.reset:SetAllPoints(bar)
		bar.reset:SetColorTexture(Tokens.Color("textEmphasis"))
		bar.reset:SetAlpha(0)
		bar:Hide()
		Swing.bars[slot.type] = bar
		Swing.state[slot.type] = { running = false, engine = false, outOfRange = false }
	end
	Swing.holder = holder
	holder:HookScript("OnSizeChanged", function()
		Swing:Resized()
	end)
	ns.Place(holder, KEY, LIMITS)
end

function Swing:Resized()
	self.dirty = true
	Refresh()
end

function Swing:Start()
	if not self.holder then
		Build()
	end
	self:Apply()
end

function Swing:Apply()
	if not self.holder or not ns.IsRunning() then
		return
	end
	local el = K.Layout.Element(KEY)
	if el then
		self.holder:SetSize(ns.Footprint(KEY) or 260, ns.Get("swing.attached") and 14 or 8)
		K.Layout.Register(el.frame, KEY, el.base, el.opts)
	end
	ns.SetLive(KEY, ns.Get("swing.shown"))
	if not ns.Get("swing.shown") then
		self:Stop()
		return
	end
	self.holder:Show()
	for _, name in ipairs(BLIZZARD) do
		Hold(name)
	end
	for _, event in ipairs(EVENTS) do
		ns.Watch(self, event)
	end
	ns.Watch(self, "UNIT_ATTACK_SPEED", "player")
	ns.Watch(self, "UNIT_INVENTORY_CHANGED", "player")
	EnableRangeChecks()
	for _, slot in ipairs(SLOTS) do
		if not Enabled(slot) and self.state[slot.type].running then
			Clear(slot)
		end
	end
	Style()
	UpdateWeapons()
	CheckRange()
	Refresh()
end

function Swing:Stop()
	if not self.holder then
		return
	end
	ns.UnwatchAll(self)
	self.driver:SetScript("OnUpdate", nil)
	rangeAsked = {}
	for _, slot in ipairs(SLOTS) do
		Clear(slot)
		K.Motion.Stop(self.bars[slot.type].resetMotion)
		self.bars[slot.type].reset:SetAlpha(0)
	end
	self.content:Hide()
	self.holder:Hide()
	for _, name in ipairs(BLIZZARD) do
		Release(name)
	end
end
