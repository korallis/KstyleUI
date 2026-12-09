-- Display.lua: emitters, one per place that shows numbers, and Spawn, which styles, places and animates one number from the emitter's pool.
local _, ns = ...

local K = KstyleUI
local Tokens = K.Tokens
local Format = ns.Format

local Display = {}
ns.Display = Display

local LANES = { 0, -1, 1 }
local CALM_LANES = { 0, -1, 1, -2, 2 }
local FIELD_LANE = 0.25
local FIELD_ARC = 0.35
local FIELD_START = 0.6
local FIELD_HEADROOM = 1.2
local FRAME_LANE = 1.6
local FRAME_ARC = 0.7
local TOP_START = 0.6
local DEBUFF_LANE = { medallions = 60, frames = 0 }
local GROUP_TRAVEL = 0.6
local ARC_APEX = 0.45
local ARC_RISE, ARC_FALL = 0.5, 0.8
local POP_FROM, CRIT_POP_FROM, POP_TIME = 1.8, 1.35, 0.18
local POP_DRIFT = 0.3
local RISE = { arc = { ARC_RISE, -ARC_FALL }, pop = { POP_DRIFT, 0 }, rise = { 1, 0 } }
local FADE_SHARE = 0.35
local OFF_FADE = 0.05
local LEVEL_BOOST = 20
local MAX_LEVEL = 9000
local MIN_FOLLOW, MAX_FOLLOW = 0.25, 4
local DEFAULT_STRATA = "MEDIUM"
local MOVE_SMOOTHING, FALL_SMOOTHING = "OUT", "IN"
local FOLLOWS = { unit = true, group = true }

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

local function Plain(v, default)
	if IsSecret(v) or type(v) ~= "number" or v ~= v then
		return default
	end
	return v
end

local logged = {}
local function LogOnce(key, message)
	if not logged[key] then
		logged[key] = true
		K.DevTest.Log("CombatText", message)
	end
end

function Display.NewEmitter(frame, kind, pool)
	return { frame = frame, kind = kind, pool = pool, active = {}, lane = 0, side = 1 }
end

function Display.Clear(emitter)
	local active, pool = emitter.active, emitter.pool
	while #active > 0 do
		pool:Release(active[#active])
	end
	for i = #pool.active, 1, -1 do
		if pool.active[i].emitter == emitter then pool:Release(pool.active[i]) end
	end
end

local function ApplyFont(text, cfg)
	if not K.Widgets.ApplyFont(text, cfg.fontPath, cfg.size, cfg.flags) then
		local fallback = Tokens.Font("number")
		K.Widgets.ApplyFont(text, fallback, cfg.size, cfg.flags)
		LogOnce("font:" .. cfg.fontPath, "the font " .. cfg.fontPath .. " did not load; numbers use " .. tostring(fallback))
	end
	if not cfg.shadow then
		text:SetShadowOffset(0, 0)
	end
end

function Display.Restyle(pool, cfg)
	for _, number in ipairs(pool.active) do
		ApplyFont(number.text, cfg)
	end
end

local function Layer(number, anchor)
	local strata = anchor:GetFrameStrata()
	if IsSecret(strata) or type(strata) ~= "string" or strata == "" then
		strata = DEFAULT_STRATA
	end
	local level = Plain(anchor:GetFrameLevel(), 0)
	number.frame:SetFrameStrata(strata)
	number.frame:SetFrameLevel(math.min(MAX_LEVEL, level + LEVEL_BOOST))
end

local function Follow(emitter)
	if not FOLLOWS[emitter.kind] then
		return 1
	end
	local own = Plain(emitter.frame:GetEffectiveScale(), 0)
	local base = Plain(emitter.pool.parent:GetEffectiveScale(), 0)
	if own <= 0 or base <= 0 then
		LogOnce("follow", "a frame's scale could not be read; its numbers keep their own size")
		return 1
	end
	return math.min(MAX_FOLLOW, math.max(MIN_FOLLOW, own / base))
end

local function Opacity(emitter)
	if emitter.kind == "field" then
		return 1
	end
	local frame = emitter.frame
	if type(frame.GetEffectiveAlpha) ~= "function" then
		return 1
	end
	local ok, alpha = pcall(frame.GetEffectiveAlpha, frame)
	if not ok then
		LogOnce("alpha", "a frame's opacity could not be read; its numbers show at full opacity")
		return 1
	end
	if IsSecret(alpha) then
		return alpha
	end
	if type(alpha) ~= "number" or alpha ~= alpha then
		return 1
	end
	return math.min(1, math.max(0, alpha))
end

local function NextLane(emitter, cfg)
	local lanes = cfg.calmNumbers and CALM_LANES or LANES
	local lane = lanes[emitter.lane % #lanes + 1]
	emitter.lane = emitter.lane + 1
	return lane
end

local function FieldGeometry(emitter, cfg)
	local frame = emitter.frame
	local width = Plain(frame:GetWidth(), 0)
	local height = Plain(frame:GetHeight(), 0)
	local size = cfg.size
	local lane = NextLane(emitter, cfg)
	local start = size * FIELD_START
	if cfg.calmNumbers then
		local active = emitter.active
		local level, occupied = 0, true
		while occupied do
			occupied = false
			for i = 1, #active - 1 do
				local other = active[i]
				if other.fieldLane == lane and other.fieldLevel == level then
					level, occupied = level + 1, true
					break
				end
			end
		end
		active[#active].fieldLane, active[#active].fieldLevel = lane, level
		start = start + level * size * FIELD_HEADROOM
	end
	local x = lane * width * FIELD_LANE
	local distance = math.min(cfg.rise, math.max(0, height - size * (FIELD_START + FIELD_HEADROOM)))
	local down = cfg.direction == "down"
	return down and "TOP" or "BOTTOM", x, start * (down and -1 or 1), distance, width * FIELD_ARC, 1
end

local function Rise(cfg)
	local legs = RISE[cfg.style] or RISE.rise
	local sign = cfg.direction == "down" and -1 or 1
	return legs[1] * sign, legs[2] * sign
end

local function Drop(cfg)
	local first, second = Rise(cfg)
	return -math.min(0, first, first + second)
end

function Display.KeptClear(emitter)
	return emitter.kind == "unit" and emitter.unit == "target"
end

local function FrameGeometry(emitter, cfg)
	local size, sizeScale, travel = cfg.size, 1, cfg.distance
	if emitter.kind == "group" then
		size = cfg.groupSize
		sizeScale = cfg.groupSize / cfg.size
		travel = travel * GROUP_TRAVEL
	end
	local point = cfg.framePoint
	local y = point == "TOP" and size * TOP_START or 0
	if cfg.clearLanes and Display.KeptClear(emitter) then
		point = "TOP"
		local pop = math.max(POP_FROM, CRIT_POP_FROM, 1)
		local fall = travel * Drop(cfg)
		y = DEBUFF_LANE[K.HudStyle.Current()] + size * math.max(1, cfg.critScale) * pop / 2 + fall
	end
	return point, NextLane(emitter, cfg) * size * FRAME_LANE, y, travel, travel * FRAME_ARC, sizeScale
end

local function Animate(number, emitter, cfg, emphasis, per, distance, spread)
	local duration = cfg.duration
	local level = K.Motion.Level()
	local dx1, dy1, dx2, dy2, from = 0, 0, 0, 0, 1
	local moveTime, fallDelay, fallTime = duration, 0, duration
	if level == "full" then
		local style = cfg.style
		if style == "arc" then
			local side = emitter.side
			emitter.side = -side
			local half = spread * 0.5 * side
			dx1, dx2 = half, half
			moveTime = duration * ARC_APEX
			fallDelay, fallTime = moveTime, duration - moveTime
		elseif style == "pop" then
			from = POP_FROM
		end
		local first, second = Rise(cfg)
		dy1, dy2 = distance * first, distance * second
		if emphasis == "crit" and cfg.critScale > 1 and from < CRIT_POP_FROM then
			from = CRIT_POP_FROM
		end
	end
	local move, fall, pop, fade = number.move, number.fall, number.pop, number.fade
	move:SetOffset(dx1 * per, dy1 * per)
	move:SetDuration(moveTime)
	move:SetSmoothing(MOVE_SMOOTHING)
	fall:SetOffset(dx2 * per, dy2 * per)
	fall:SetStartDelay(fallDelay)
	fall:SetDuration(fallTime)
	fall:SetSmoothing(FALL_SMOOTHING)
	pop:SetScaleFrom(from, from)
	pop:SetDuration(POP_TIME)
	pop:SetSmoothing(MOVE_SMOOTHING)
	if level == "off" then
		fade:SetStartDelay(duration - OFF_FADE)
		fade:SetDuration(OFF_FADE)
	else
		local fadeTime = cfg.fadeTime or duration * FADE_SHARE
		fade:SetStartDelay(duration - fadeTime)
		fade:SetDuration(fadeTime)
	end
end

function Display.Spawn(emitter, cfg, kind, emphasis, amount, word, school)
	local pool, active = emitter.pool, emitter.active
	local now = GetTime()
	local plain = not IsSecret(amount) and type(amount) == "number"
	local publicSchool = not IsSecret(school)
	if cfg.calmNumbers and plain and not word and publicSchool then
		for i = #active, 1, -1 do
			local number = active[i]
			if number.amount and number.kind == kind and number.emphasis == emphasis and number.school == school and now - number.stamp <= 0.25 then
				number.amount = number.amount + amount
				Format.Text(number.text, cfg, kind, number.amount)
				return number
			end
		end
	end
	while #active >= cfg.maxPerFrame do
		if cfg.calmNumbers and K.Motion.Level() ~= "off" then
			pool:Evict(active[1])
		else
			pool:Release(active[1])
		end
	end
	local number = pool:Acquire()
	number.emitter = emitter
	number.stamp, number.kind, number.emphasis = now, kind, emphasis
	number.amount = plain and publicSchool and not word and amount or nil
	number.school = publicSchool and school or nil
	active[#active + 1] = number
	local text = number.text
	Format.Text(text, cfg, kind, amount, word)
	text:SetTextColor(Format.Color(cfg, kind, emphasis, school))
	text:SetAlpha(Opacity(emitter))
	local point, x, y, distance, spread, sizeScale
	if emitter.kind == "field" then
		point, x, y, distance, spread, sizeScale = FieldGeometry(emitter, cfg)
	else
		point, x, y, distance, spread, sizeScale = FrameGeometry(emitter, cfg)
	end
	local follow = Follow(emitter)
	local scale = Format.Scale(cfg, emphasis) * sizeScale * follow
	local per = follow / scale
	local frame = number.frame
	Layer(number, emitter.frame)
	frame:SetScale(scale)
	ApplyFont(text, cfg)
	frame:SetAlpha(1)
	frame:ClearAllPoints()
	K.Widgets.Point(frame, "CENTER", emitter.frame, point, x * per, y * per)
	text:ClearAllPoints()
	K.Widgets.Point(text, "CENTER", frame, "CENTER")
	Animate(number, emitter, cfg, emphasis, per, distance, spread)
	frame:Show()
	number.group:Play()
	return number
end
