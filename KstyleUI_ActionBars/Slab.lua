-- Slab.lua: Medallions action slabs, editable extra rows, crest hub, per-bar panels, sockets and effects.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Motion, L = K.Widgets, K.Tokens, K.Motion, K.L
local min, max, floor, sin, cos, rad, abs = math.min, math.max, math.floor, math.sin, math.cos, math.rad, math.abs

local Slab = {}
ns.Slab = Slab

local STYLE = "medallions"
local OWNER = "ActionBars.Slab"
local CREST_KEY, RAIL_KEY = "actionbars.crest", "actionbars.rail"
local RAIL_W, RAIL_H, RAIL_RISE = 330, 72, 165
local STRATA = "LOW"
local RING, CREST, OPENING = 150, 150, 118
local MARGIN, HUB_LIFT = 4, 8
local SLAB = { pad = 9, stripGap = 3, strip = 3, bottom = 3 }
local SIDE = { rows = 2, gap = 4, pad = 6, clear = 12 }
local GLOW_SHARE, BLOOM_SHARE = 1.5, 1.08
local BADGE, BADGE_RISE, BADGE_LIFT = 18, 4, 40
local CREST_REST = 1
local KEYBIND = 10
local PARTICLES, CALM_PARTICLES, PARTICLE_SIZE, PARTICLE_RISE = 10, 5, 7, 30
local RUNE_TURN, COMBAT_SPEED, REST_SPEED = 90, 2.25, 0.5
local BREATH_LOW, BREATH_HIGH, COMBAT_GLOW, GLYPH_REST, RUNE_REST = 0.28, 0.43, 1.35, 0.35, 0.25
local BREATH = 4.2
local SHEEN_EVERY, SHEEN_RUN, SHEEN_W, SHEEN_ALPHA = 6, 1.2, 46, 0.5
local SWEEP_RUN, SWEEP_W, SWEEP_H = 0.5, 128, 16
local PULSE_RUN, PULSE_SCALE = 0.35, 1.05
local SHOCK_RUN, SHOCK_SCALE = 0.5, 1.6
local BURST_RUN, BURST_SHARE = 1.2, 2
local LEVEL_FLIP = { rows = 4, columns = 4, frames = 16, seconds = 1.2 }
local PARTICLE_CELLS = { rows = 2, columns = 2, frames = 4 }
local UNKNOWN_LEVEL = "??"

local FALLBACK = {
	medHubSocket = "dot", crestBezel = "ringBevel", crestBezelRim = "ring", crestBezelGlyphs = "ring", crestBezelWave = "ring",
	medLevelPlaque = "diamond", medPortraitSheen = "barSheen", medProcStart = "glow", medReadyFlash = "glow",
	medCombatSweep = "barSheen", medLevelUp = "glow", medProc = "glow", medParticle = "dot", medCrest = "logoLarge",
}

local CLASS_NAMES = {
	DEATHKNIGHT = "DeathKnight", DEMONHUNTER = "DemonHunter", DRUID = "Druid", HUNTER = "Hunter", MAGE = "Mage", MONK = "Monk",
	PALADIN = "Paladin", PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman", WARLOCK = "Warlock", WARRIOR = "Warrior", EVOKER = "Evoker",
}

Slab.RING, Slab.STRATA, Slab.RUNE_TURN = RING, STRATA, RUNE_TURN

local state = { combat = false, built = false, class = nil, procs = {}, enabled = false, crest = false, waiting = false }
local faded = {}
local shaped = setmetatable({}, { __mode = "k" })

local IsSecret, Plain = K.IsSecret, ns.PlainNumber

function Slab.Active()
	return ns.running == true and K.HudStyle.Current() == STYLE
end

function Slab.CrestOff()
	return K.HudStyle.Current() == STYLE and ns.Config("crest") == false
end

function Slab.Flanked(cfg)
	return not ns.gamepad and K.Setup.Layouts.CrestFlanked(cfg)
end

function Slab.Builds(cfg)
	return K.HudStyle.Current() == STYLE and not ns.gamepad and K.Setup.Layouts.CrestBuilt(cfg)
end

function Slab.CrestLive()
	return state.crest == true
end

function Slab.ExtraApplied()
	return state.extra
end

function Slab.HubShown()
	return state.built and Slab.hub:IsShown() and not faded[Slab.hub]
end

local function ReadFlat()
	local look = K.Setup.Layouts.CrestLook
	local was = state.flat
	state.flat = look ~= nil and look() == "light"
	if was ~= nil and was ~= state.flat then K.Callbacks.Fire("RowRulesChanged") end
end

function Slab.Light()
	if ns.running then return Slab.Flat() end
	local look = K.Setup.Layouts.CrestLook
	return look ~= nil and look() == "light"
end

function Slab.Pieces(cfg)
	return Slab.Builds(cfg) and not Slab.Light()
end

function Slab.Flat()
	if state.flat == nil then ReadFlat() end
	return state.flat
end

function Slab.SyncFlat()
	if not InCombatLockdown() then ReadFlat() end
	return Slab.Flat()
end

function Slab.Spec()
	return K.Setup.Layouts.MEDALLIONS_SLAB or SLAB
end

local function Grouped(def)
	return (def.key == "bar1" or def.key == "bar2") and K.HudStyle.Current() == STYLE and K.Setup.Layouts.SlabJoined(K.Store.Module("ActionBars"))
end
Slab.Grouped = Grouped

local function Paired(def)
	return (def.key == "bar1" or def.key == "bar2") and K.HudStyle.Current() == STYLE
end

function Slab.Side()
	return K.Setup.Layouts.MEDALLIONS_SIDE or SIDE
end

function Slab.Shape(def, cfg, count)
	local _, rows, _, _, _, _, _, _, perRow = K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), def.element, cfg)
	return K.Setup.Layouts.BarShape(count, perRow, rows, not Grouped(def) and cfg.orientation or nil)
end

function Slab.Size(def, cfg)
	if not Paired(def) then return cfg.size end
	return select(3, K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), def.element, cfg))
end

function Slab.Spacing(def, cfg)
	if not Paired(def) and cfg.spacing >= 0 then return cfg.spacing end
	return select(4, K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), def.element, cfg))
end

function Slab.TextRule(def, cfg, sample)
	if not (def and Plain(cfg.size) and cfg.size > 0) then
		return nil
	end
	local cell = Grouped(def) and sample and sample.opts.size or cfg.size
	local fit = cell / cfg.size
	return {
		readable = ns.Config("readableCountdown"),
		scale = K.Theme.FontScale(),
		cell = cell,
		fit = Plain(fit) and fit < 1 and fit or nil,
	}
end

function Slab.Fixes(text)
	return text == "hotkey" and K.HudStyle.Current() == STYLE or text == "cooldown" and ns.Config("readableCountdown") == true
end

function Slab.TextSize(rule, size, text)
	if not rule then
		return size
	end
	if Slab.Fixes(text) then
		if text == "hotkey" then
			return (rule.readable and K.Scale.TEXT_FLOOR or KEYBIND) * rule.scale
		end
		return max(K.Scale.TEXT_FLOOR, rule.cell * 0.42) * rule.scale
	end
	local fit = rule.fit
	if not fit then
		return size
	end
	if text == "cooldown" then
		return min(size, max(K.Scale.TEXT_FLOOR, size * fit * fit))
	end
	return max(rule.readable and K.Scale.TEXT_FLOOR or 9, size * fit)
end

function Slab.TextFlags(text, flags)
	if Slab.Fixes(text) then
		return "OUTLINE"
	end
	return flags
end

local function Known(name)
	local ok, path = pcall(Tokens.Texture, name)
	if ok and path then
		return path
	end
	return nil
end
Slab.Known = Known

function Slab.Texture(name, fallback)
	return Known(name) or (Tokens.Texture(FALLBACK[fallback or name]))
end

local function ClassName(class)
	return CLASS_NAMES[class or state.class or ""]
end

local function ClassTexture(prefix, class)
	local name = ClassName(class)
	return name and Known(prefix .. name) or Slab.Texture(prefix)
end

function Slab.LearnClass()
	state.class = state.class or select(2, UnitClass("player"))
end

local CELLS = {}

local function Cells(name, default)
	if CELLS[name] then return CELLS[name] end
	if type(Tokens.Flipbook) ~= "function" then
		return default
	end
	local ok, rows, columns, frames, seconds = pcall(Tokens.Flipbook, name)
	if not ok or not (Plain(rows) and Plain(columns) and Plain(frames)) then
		return default
	end
	CELLS[name] = { rows = rows, columns = columns, frames = frames, seconds = Plain(seconds) and seconds or default.seconds }
	return CELLS[name]
end
Slab.Cells = Cells

local function ClassRGB(class)
	local file = class or state.class
	if not file or IsSecret(file) then
		return Tokens.Color("text")
	end
	local r, g, b = K.Theme.ClassColor(file)
	if not (Plain(r) and Plain(g) and Plain(b)) then
		return Tokens.Color("text")
	end
	return r, g, b
end
Slab.ClassName, Slab.ClassTexture, Slab.ClassRGB = ClassName, ClassTexture, ClassRGB

local function Region(parent, layer, sublevel, path, additive)
	local t = parent:CreateTexture(nil, layer, nil, sublevel or 0)
	if path then
		t:SetTexture(path)
	end
	if additive then
		t:SetBlendMode("ADD")
	end
	return t
end
Slab.Region = Region

local function LiftBadge(hub)
	hub.badge:SetFrameLevel(hub.top:GetFrameLevel() + BADGE_LIFT)
end

local function Group(region, looping)
	local g = region:CreateAnimationGroup()
	if looping then
		g:SetLooping(looping)
	end
	return g
end

local function Fade(g, from, to, duration, order, delay)
	local a = g:CreateAnimation("Alpha")
	a:SetFromAlpha(from)
	a:SetToAlpha(to)
	a:SetDuration(duration)
	a:SetOrder(order or 1)
	if delay then
		a:SetStartDelay(delay)
	end
	a:SetSmoothing(Slab.Ease(g, from, to))
	return a
end
Slab.Fade, Slab.Group = Fade, Group

function Slab.Ease(g, from, to)
	local loop = g:GetLooping()
	local s = Tokens.Smoothing
	return (loop == "REPEAT" or loop == "BOUNCE") and s.loop or to < from and s.exit or s.enter
end

function Slab.Flicker(target, alpha)
	local f, g = Tokens.Flicker, Group(target, "REPEAT")
	alpha = alpha or 1
	Fade(g, alpha, alpha * f.low, f.step, 1)
	Fade(g, alpha * f.low, alpha, f.step, 2)
	g.target, g.low = target, alpha * f.low
	return g
end

function Slab.Still(g)
	if not g.still then
		g.still = Group(g.target, "REPEAT")
		Fade(g.still, g.low, g.low, 1)
	end
	return g.still
end

function Slab.Warn(g, on)
	local move = on and K.Effects.Allows("pulse")
	local hold = on and not move and K.Effects.Allows("flare")
	if not move then
		g:Stop()
	elseif not g:IsPlaying() then
		g:Play()
	end
	if not hold then
		if g.still then g.still:Stop() end
	elseif not Slab.Still(g):IsPlaying() then
		g.still:Play()
	end
end

local function Grow(g, from, to, duration, order, smoothing)
	local s = g:CreateAnimation("Scale")
	s:SetScaleFrom(from, from)
	s:SetScaleTo(to, to)
	s:SetDuration(duration)
	s:SetOrder(order or 1)
	s:SetSmoothing(smoothing or Slab.Ease(g, from, to))
	return s
end
Slab.Grow = Grow

function Slab.Move(g, dx, dy, duration, order, smoothing)
	local t = g:CreateAnimation("Translation")
	t:SetOffset(dx, dy)
	t:SetDuration(duration)
	t:SetOrder(order or 1)
	if smoothing then
		t:SetSmoothing(smoothing)
	end
	return t
end

function Slab.ShowFromBoolean(frame, value)
	frame:SetAlpha(1)
	if not IsSecret(value) then
		frame:SetShown(value == true)
	elseif frame.SetAlphaFromBoolean then
		frame:Show()
		frame:SetAlphaFromBoolean(value, 1, 0)
	else
		frame:Hide()
	end
end

local function Flipbook(g, cells, duration)
	local f = g:CreateAnimation("FlipBook")
	f:SetFlipBookRows(cells.rows)
	f:SetFlipBookColumns(cells.columns)
	f:SetFlipBookFrames(cells.frames)
	f:SetDuration(duration or cells.seconds)
	return f
end
Slab.Flipbook = Flipbook

local function Turn(region)
	local g = Group(region, "REPEAT")
	local r = g:CreateAnimation("Rotation")
	r:SetDegrees(-360)
	r:SetDuration(RUNE_TURN)
	return g
end

local LEVELS = { full = true, calm = true, off = true }

function Slab.Level()
	local effects = K.Effects
	if effects and type(effects.Level) == "function" then
		local ok, level = pcall(effects.Level)
		if ok and type(level) == "string" and not IsSecret(level) and LEVELS[level:lower()] then
			return level:lower()
		end
	end
	return Motion.Level() == "full" and "full" or "off"
end

local ALLOWED = { full = { ambient = true, flare = true, particle = true, pulse = true }, calm = { ambient = true, flare = true }, off = {} }

function Slab.Allows(kind)
	local effects = K.Effects
	if effects and type(effects.Allows) == "function" then
		local ok, on = pcall(effects.Allows, kind)
		if ok and type(on) == "boolean" then
			return on
		end
	end
	return ALLOWED[Slab.Level()][kind] == true
end

local function Moving()
	return Slab.Allows("flare")
end

local function Play(g, kind)
	if g and Slab.Allows(kind or "flare") then
		g:Stop()
		g:Play()
	end
end
Slab.Moving, Slab.Play = Moving, Play

local function Each(list, fn)
	for _, item in ipairs(list) do
		fn(item)
	end
end

local function Piece(owner, method, ...)
	K.Call(ns[owner][method], ...)
end

local function Pieces(calls)
	for _, call in ipairs(calls) do
		Piece(call[1], call[2])
	end
end

local function BuildParticles(hub)
	local list = {}
	for i = 1, PARTICLES do
		local p = Region(hub.top, "OVERLAY", 2, nil, true)
		Widgets.Size(p, PARTICLE_SIZE, PARTICLE_SIZE)
		local angle = rad((i - 1) * 360 / PARTICLES + 18)
		local radius = CREST * (0.22 + 0.06 * (i % 3))
		p:SetPoint("CENTER", hub, "CENTER", Widgets.Snap(hub, cos(angle) * radius), Widgets.Snap(hub, sin(angle) * radius * 0.6))
		p:SetAlpha(0)
		local g = Group(p, "REPEAT")
		local run, delay = 2.4 + (i % 4) * 0.4, (i - 1) * 0.37
		local lift = g:CreateAnimation("Translation")
		lift:SetOffset(0, PARTICLE_RISE)
		lift:SetDuration(run)
		lift:SetStartDelay(delay)
		Fade(g, 0, 0.9, run * 0.3, 1, delay)
		Fade(g, 0.9, 0, run * 0.7, 1, delay + run * 0.3)
		p.cell = (i - 1) % PARTICLE_CELLS.frames
		p.anim = g
		list[i] = p
	end
	return list
end

local function ReanchorPlate(plate)
	Widgets.ReanchorSlice(plate.slice)
end

local function Plate(parent)
	local plate = CreateFrame("Frame", nil, parent)
	plate:SetFrameStrata(STRATA)
	plate:Hide()
	local ok, slice = pcall(Widgets.NineSlice, plate, "medActionSlab", "BACKGROUND")
	if ok and slice then
		plate.slice = slice
		plate:HookScript("OnShow", ReanchorPlate)
	else
		local fill = pcall(Tokens.Color, "medFillBottom") and "medFillBottom" or "buttonFill"
		plate.chrome = Widgets.Chrome(plate, { shape = "tile", fill = fill, shadow = false })
	end
	return plate
end

local function Tint(plate)
	local alpha = ns.BackdropAlpha()
	if plate.tint == alpha then
		return
	end
	plate.tint = alpha
	if plate.slice then
		for i = 1, #plate.slice do
			plate.slice[i]:SetAlpha(alpha)
		end
	else
		plate.chrome:SetFill(plate.chrome.fillName, alpha < 1 and alpha or nil)
		plate.chrome:SetEdge("edgeInner", alpha)
	end
end

local function LayPlate(plate)
	if plate.slice then
		local _, _, corner = Tokens.Texture("medActionSlab")
		Widgets.LayoutSlice(plate.slice, plate, corner or Slab.Spec().pad)
	else
		plate.chrome:Restyle()
	end
	Tint(plate)
end

local function BuildSlab(root)
	local slab = Plate(root)
	slab.gap = CreateFrame("Frame", nil, slab)
	return slab
end

local function BuildSweeps(slab)
	slab.sweeps = {}
	for i = 1, 2 do
		local sweep = Region(slab, "OVERLAY", 0, Slab.Texture("medCombatSweep"), true)
		if i == 1 then
			sweep:SetTexCoord(1, 0, 0, 1)
		end
		Widgets.Size(sweep, SWEEP_W, SWEEP_H)
		sweep:SetAlpha(0)
		sweep.side = i == 1 and -1 or 1
		local g = Group(sweep)
		sweep.move = g:CreateAnimation("Translation")
		sweep.move:SetDuration(SWEEP_RUN)
		Fade(g, 0, 1, SWEEP_RUN * 0.25)
		Fade(g, 1, 0, SWEEP_RUN * 0.75, 1, SWEEP_RUN * 0.25)
		sweep.anim = g
		slab.sweeps[i] = sweep
	end
end

local function BuildRing(hub)
	local glow = Region(hub, "BACKGROUND", 0, Slab.Texture("glow", "medProc"), true)
	Widgets.Size(glow, RING * GLOW_SHARE, RING * GLOW_SHARE)
	glow:SetPoint("CENTER", hub, "CENTER", 0, 0)
	glow.breath = Group(glow, "BOUNCE")
	Fade(glow.breath, BREATH_LOW, BREATH_HIGH, BREATH / 2)
	hub.glow = glow

	local ring = Region(hub, "ARTWORK", 3, Slab.Texture("crestBezel"))
	ring:SetAllPoints(hub)
	if not Known("crestBezel") then
		Widgets.Tint(ring, "deep")
	end
	hub.ring = ring

	local glyphs = Region(hub, "ARTWORK", 4, Slab.Texture("crestBezelRim"))
	glyphs:SetAllPoints(hub)
	glyphs:SetAlpha(GLYPH_REST)
	glyphs.flash = Group(glyphs)
	Fade(glyphs.flash, GLYPH_REST, 1, PULSE_RUN)
	Fade(glyphs.flash, 1, GLYPH_REST, PULSE_RUN, 2)
	hub.glyphs = glyphs

	local runes = Region(hub, "ARTWORK", 5, Slab.Texture("crestBezelGlyphs"), true)
	runes:SetAllPoints(hub)
	runes:SetAlpha(RUNE_REST)
	runes.turn = Turn(runes)
	hub.runes = runes
end

local function OpeningMask(parent, hub)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture((Tokens.Texture("orbMask")), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	Widgets.Size(mask, OPENING, OPENING)
	mask:SetPoint("CENTER", hub, "CENTER", 0, 0)
	return mask
end

local function Centred(hub, crisp)
	local unit = K.Scale.Pixel(1) / Widgets.ScaleFactor(hub)
	local ring = floor(hub:GetWidth() / unit + 0.5)
	for _, art in ipairs({ hub.crest, hub.bloom }) do
		local nudge = crisp and (ring - floor(art:GetWidth() / unit + 0.5)) % 2 * unit / 2 or 0
		art:ClearAllPoints()
		art:SetPoint("CENTER", hub, "CENTER", nudge, 0 - nudge)
	end
end

local function SizeCrest(hub)
	local texels = K.Scale.Pixel(256 - 1)
	local canvas = (Slab.Flat() or ns.Config("seatedCrest")) and 123 or CREST
	local crest, bloom = min(canvas, texels / PULSE_SCALE), min(canvas * BLOOM_SHARE, texels)
	Widgets.Size(hub.crest, crest, crest)
	Widgets.Size(hub.bloom, bloom, bloom)
	if hub.seat then
		local seated = ns.Config("seatedCrest") == true and not Slab.Flat()
		hub.seat:SetShown(seated)
		Widgets.ShowSlice(hub.seatRing, seated)
	end
	if state.crisp then
		Centred(hub, true)
	end
end

local function BuildCrest(hub)
	local socket = Region(hub, "ARTWORK", -4, Slab.Texture("medHubSocket"))
	Widgets.Size(socket, OPENING, OPENING)
	socket:SetPoint("CENTER", hub, "CENTER", 0, 0)
	if not Known("medHubSocket") then
		Widgets.Tint(socket, "deep")
	end
	hub.socket = socket
	local seat = Region(hub, "ARTWORK", -3)
	Widgets.Size(seat, OPENING, OPENING)
	seat:SetPoint("CENTER", hub, "CENTER", 0, 0)
	hub.seat = seat
	hub.seatRing = Widgets.NineSlice(hub, "ringLine32", "ARTWORK", -3)
	Widgets.ColorSlice(hub.seatRing, Tokens.Color("medSocketLip"))
	Widgets.LayoutSlice(hub.seatRing, seat, OPENING / 2, 0)

	local mask = OpeningMask(hub, hub)
	local crest = Region(hub, "ARTWORK", 0)
	crest:SetPoint("CENTER", hub, "CENTER", 0, 0)
	crest:AddMaskTexture(mask)
	crest.pulse = Group(crest)
	Grow(crest.pulse, 1, PULSE_SCALE, PULSE_RUN)
	Grow(crest.pulse, 1, 1 / PULSE_SCALE, PULSE_RUN, 2)
	crest:SetVertexColor(CREST_REST, CREST_REST, CREST_REST, 1)
	hub.crest = crest

	local bloom = Region(hub, "ARTWORK", 1, nil, true)
	bloom:SetPoint("CENTER", hub, "CENTER", 0, 0)
	bloom:AddMaskTexture(mask)
	bloom.breath = Group(bloom, "BOUNCE")
	Fade(bloom.breath, BREATH_LOW, BREATH_HIGH, BREATH / 2)
	hub.bloom = bloom
	SizeCrest(hub)

	local sheen = Region(hub, "OVERLAY", 0, Slab.Texture("medPortraitSheen"), true)
	Widgets.Size(sheen, SHEEN_W, OPENING)
	sheen:SetPoint("RIGHT", hub, "CENTER", Widgets.Snap(hub, -OPENING / 2), 0)
	sheen:AddMaskTexture(mask)
	sheen:SetAlpha(SHEEN_ALPHA)
	sheen.run = Group(sheen, "REPEAT")
	local pass = sheen.run:CreateAnimation("Translation")
	pass:SetOffset(OPENING + SHEEN_W, 0)
	pass:SetDuration(SHEEN_RUN)
	pass:SetStartDelay(SHEEN_EVERY - SHEEN_RUN)
	hub.sheen = sheen
end

local function BuildMoments(hub)
	local flash = Region(hub.top, "OVERLAY", 0, Slab.Texture("medReadyFlash"), true)
	Widgets.Size(flash, OPENING, OPENING)
	flash:SetPoint("CENTER", hub, "CENTER", 0, 0)
	flash:AddMaskTexture(OpeningMask(hub.top, hub))
	flash:SetAlpha(0)
	flash.anim = Group(flash)
	Fade(flash.anim, 0, 0.8, SHOCK_RUN * 0.3)
	Fade(flash.anim, 0.8, 0, SHOCK_RUN * 0.7, 2)
	hub.flash = flash

	local shock = Region(hub.top, "OVERLAY", 1, Slab.Texture("ring", "medProc"), true)
	Widgets.Size(shock, RING, RING)
	shock:SetPoint("CENTER", hub, "CENTER", 0, 0)
	shock:SetAlpha(0)
	shock.anim = Group(shock)
	Grow(shock.anim, 1, SHOCK_SCALE, SHOCK_RUN)
	Fade(shock.anim, 0.8, 0, SHOCK_RUN)
	hub.shock = shock

	local wave = Region(hub.top, "OVERLAY", 1, Slab.Texture("crestBezelWave"), true)
	Widgets.Size(wave, RING, RING)
	wave:SetPoint("CENTER", hub, "CENTER", 0, 0)
	wave:SetAlpha(0)
	wave.anim = Group(wave)
	Grow(wave.anim, 1, SHOCK_SCALE, SHOCK_RUN)
	Fade(wave.anim, 0.8, 0, SHOCK_RUN)
	hub.wave = wave

	local burst = Region(hub, "BACKGROUND", 1, Slab.Texture("medLevelUp"), true)
	Widgets.Size(burst, RING * BURST_SHARE, RING * BURST_SHARE)
	burst:SetPoint("CENTER", hub, "CENTER", 0, 0)
	burst:SetAlpha(0)
	burst.anim = Group(burst)
	if Known("medLevelUp") then
		Flipbook(burst.anim, Cells("medLevelUp", LEVEL_FLIP), BURST_RUN)
	else
		Grow(burst.anim, 0.6, 1.2, BURST_RUN)
	end
	Fade(burst.anim, 0, 1, BURST_RUN * 0.2)
	Fade(burst.anim, 1, 0, BURST_RUN * 0.8, 1, BURST_RUN * 0.2)
	burst.anim:SetScript("OnFinished", function(_, requested)
		if not requested then
			Slab.PaintPlaque(false)
		end
	end)
	burst.play = function()
		Play(burst.anim)
	end
	burst.stop = function()
		burst.anim:Stop()
		burst:SetAlpha(0)
		Slab.PaintPlaque(false)
	end
	hub.burst = burst

	local plaque = Region(hub.badge, "OVERLAY", 3, Slab.Texture("medLevelPlaque"))
	Widgets.Size(plaque, BADGE, BADGE)
	plaque:SetPoint("CENTER", hub, "BOTTOM", 0, Widgets.Snap(hub, BADGE_RISE))
	hub.plaque = plaque
	local level = Widgets.Text(hub.badge, "caption", "text")
	level:SetDrawLayer("OVERLAY", select(2, plaque:GetDrawLayer()) + 1)
	level:SetPoint("CENTER", plaque, "CENTER", 0, 0)
	level:SetJustifyH("CENTER")
	hub.level = level
	local caption = Widgets.Text(hub.top, "caps", "text")
	caption:SetPoint("BOTTOM", hub, "TOP", 0, Widgets.Snap(hub, 4))
	caption:SetAlpha(0)
	caption.anim = Group(caption)
	Fade(caption.anim, 0, 1, BURST_RUN * 0.2)
	Fade(caption.anim, 1, 0, BURST_RUN * 0.4, 1, BURST_RUN * 0.6)
	hub.caption = caption
end

local function Look()
	if not (state.look and InCombatLockdown()) then
		local layouts = K.Setup.Layouts
		state.look = layouts.CrestScale and layouts.CrestScale() or 1
	end
	return state.look
end

local function CrestSide()
	return RING * Look() + 2 * MARGIN
end

local function SizeElement()
	if Slab.crest then Widgets.Size(Slab.crest, CrestSide(), CrestSide()) end
end

local function CrestPlace()
	return K.Setup.Layouts.CrestPlace(K.Scale.Aspect(), K.Layout.Setting("preset"))
end

local function RailPlace()
	local place = CrestPlace()
	return { anchor = "BOTTOM", x = place.x, y = place.y + RAIL_RISE + CrestSide() - (RING + 2 * MARGIN) }
end

local function Again()
	state.later = false
	Slab.Refresh()
end

local function Later()
	if not state.later then
		state.later = true
		K.Combat.Queue(Again)
	end
end

local function Pinned()
	if not (InCombatLockdown() and ns.Totems.OnCrest()) then
		return false
	end
	Later()
	return true
end

local function FadeOut(frame)
	faded[frame] = true
	Motion.Tween(frame, "SetAlpha", 0, 0, 0)
end

local function Unfaded(frame)
	if faded[frame] then
		faded[frame] = nil
		frame:SetAlpha(frame == Slab.hub and state.split and 1 or K.Layout.Rest.Level("actionbars.bar1"))
	end
end

local function BuildPlate()
	local slab = Widgets.ModuleRoot(BuildSlab(K.Scale.Root()), "ActionBars")
	Slab.frame = slab
	K.Layout.Rest.Follow("actionbars.bar1", slab)
end

local function Build()
	local root = K.Scale.Root()
	local crest = CreateFrame("Frame", nil, root)
	crest:SetFrameStrata(STRATA)
	Widgets.Size(crest, CrestSide(), CrestSide())
	K.Layout.Register(crest, CREST_KEY, CrestPlace(), {
		label = L["Crest"], module = "ActionBars", scalable = true, defaultPosition = CrestPlace,
		fields = { "shown", "anchor", "x", "y", "scale", "alphaCombat", "alphaIdle" },
	})
	K.Layout.SetLive(CREST_KEY, false)
	Slab.crest = crest
	local function Crowned()
		if state.split then
			Piece("SlabCrown", "Update")
			Slab.Relisten()
		end
	end
	crest:HookScript("OnShow", function()
		Slab.Relay()
		Crowned()
	end)
	crest:HookScript("OnHide", Crowned)
	if ns.SlabRail.data then
		local rail = CreateFrame("Frame", nil, root)
		rail:SetFrameStrata(STRATA)
		Widgets.Size(rail, RAIL_W, RAIL_H)
		K.Layout.Register(rail, RAIL_KEY, RailPlace(), {
			label = L["Cooldown rail"], module = "ActionBars", scalable = true, defaultPosition = RailPlace,
			fields = { "shown", "anchor", "x", "y", "scale", "alphaCombat", "alphaIdle" },
		})
		K.Layout.SetLive(RAIL_KEY, false)
		rail:HookScript("OnShow", function()
			if Slab.RailFree() and not ns.SlabMedals.Locked() then Piece("SlabTrackers", "Update") end
		end)
		Slab.rail = rail
	end
	local hub = Widgets.ModuleRoot(CreateFrame("Frame", nil, root), "ActionBars")
	hub:SetFrameStrata(STRATA)
	local ring = Widgets.Snap(hub, RING)
	hub:SetSize(ring, ring)
	state.ring = ring
	hub:Hide()
	hub.top = CreateFrame("Frame", nil, hub)
	hub.top:SetAllPoints(hub)
	hub.badge = CreateFrame("Frame", nil, hub.top)
	hub.badge:SetAllPoints(hub)
	LiftBadge(hub)
	hub:HookScript("OnShow", function()
		Widgets.Reanchor(hub)
	end)
	hub:HookScript("OnHide", function()
		if K.Effects.StopModels then K.Effects.StopModels("hub") end
	end)
	BuildRing(hub)
	BuildCrest(hub)
	hub.particles = BuildParticles(hub)
	BuildMoments(hub)
	BuildSweeps(Slab.frame)
	Slab.hub = hub
	Slab.PaintPlaque(false)
	state.built = true
end

local function Loops()
	local hub = Slab.hub
	hub.loops = hub.loops or { hub.glow.breath, hub.bloom.breath, hub.runes.turn, hub.sheen.run }
	return hub.loops
end

local function StopSweeps()
	Each(Slab.frame.sweeps, function(sweep)
		sweep.anim:Stop()
		sweep:SetAlpha(0)
	end)
end

local function Flatten(hub)
	local flat = Slab.Flat()
	hub.art = hub.art or { hub.glow, hub.ring, hub.glyphs, hub.runes, hub.socket, hub.crest, hub.bloom, hub.flash, hub.shock, hub.wave, hub.burst, hub.caption }
	local revealed = false
	for _, region in ipairs(hub.art) do
		revealed = revealed or not (flat or region:IsShown())
		region:SetShown(not flat)
	end
	if flat then
		K.Effects.Stop("hub")
		K.Effects.StopModels("hub")
		StopSweeps()
	elseif revealed and hub:IsVisible() then
		Widgets.Reanchor(hub)
	end
end

local function BadgeAlpha(hub)
	local alpha = ns.Config("hubBadge") ~= false and 1 or 0
	hub.plaque:SetAlpha(alpha)
	hub.level:SetAlpha(alpha)
end

local function SizeBadge(hub)
	BadgeAlpha(hub)
	Piece("SlabPower", "Size")
	Piece("SlabEnergy", "Size")
	local numbered = ns.Config("hubNumber") ~= false
	if not numbered and Pinned() then
		return
	end
	local scale = hub:GetScale()
	if not numbered then hub:SetScale(1) end
	Widgets.Size(hub.plaque, numbered and 20 or BADGE, numbered and 20 or BADGE)
	local path, size, flags = Tokens.Font(numbered and "number" or "caption")
	Widgets.ApplyFont(hub.level, path, numbered and 10 * K.Theme.FontScale() or size, flags)
	if not numbered then hub:SetScale(scale) end
	Widgets.StyleText(hub.caption)
end

function Slab.PaintPlaque(gold)
	local hub = Slab.hub
	if not hub then
		return
	end
	SizeBadge(hub)
	if gold then
		Widgets.Tint(hub.plaque, "capsGold")
		hub.level:SetTextColor(Tokens.Color("capsGold"))
	else
		Widgets.Tint(hub.plaque, Known("medLevelPlaque") and "white" or "buttonFill")
		hub.level:SetTextColor(Tokens.Color("text"))
	end
	BadgeAlpha(hub)
end

local function Level(unit)
	local level = type(UnitLevel) == "function" and UnitLevel(unit)
	if not Plain(level) then
		return nil
	end
	return level
end

local function PaintLevel(unit, level)
	level = level or Level(unit)
	Slab.hub.level:SetText(level and (level > 0 and tostring(level) or UNKNOWN_LEVEL) or "")
end

local function Following()
	local crest = K.Store.Defaults("Crest") and K.Store.Module("Crest")
	return crest ~= nil and crest.face == "target" and not Slab.Flat()
end

local function Seen()
	return Slab.CrestVisible() and Slab.hub:IsVisible()
end

local function Face()
	if not (Following() and Seen()) then
		return "player", state.class
	end
	local medallions, player = K.Medallions, UnitIsPlayer and UnitIsPlayer("target")
	if not IsSecret(player) and player == true and medallions and type(medallions.Identity) == "function" then
		local ok, race, class = pcall(medallions.Identity, "target")
		if ok and race then
			return "target", class
		end
	end
	return "player", state.class
end

local function Crest(unit)
	local medallions = K.Medallions
	if medallions and type(medallions.Crest) == "function" then
		local ok, crest, glow = pcall(medallions.Crest, unit)
		if ok and crest and not IsSecret(crest) then
			return crest, not IsSecret(glow) and glow or nil
		end
	end
	return Slab.Texture("medCrest"), nil
end

local function Wear(region)
	local shape, path = shaped[region], Slab.hub.crestPath or Slab.Texture("medCrest")
	if shape.path ~= path then
		shape.path = path
		region[shape.method](region, path)
	end
end

local function WearOnShow(region)
	local shape = shaped[region]
	if not shape.waiting then
		shape.waiting = true
		shape.frame:HookScript("OnShow", function()
			Wear(region)
		end)
	end
end

function Slab.WearCrest(region, method, frame)
	shaped[region] = { method = method, frame = frame }
	Wear(region)
end

local function PaintParticles(r, g, b, class)
	local path, name = ClassTexture("medParticle", class), ClassName(class)
	local cells = name and Known("medParticle" .. name) and Cells("medParticle" .. name, PARTICLE_CELLS)
	if cells then r, g, b = Tokens.Color("white") end
	local fresh = Slab.hub.particlePath ~= path
	Slab.hub.particlePath = path
	for _, p in ipairs(Slab.hub.particles) do
		if fresh then p:SetTexture(path) end
		if cells then
			local col, row = p.cell % cells.columns, floor(p.cell / cells.columns) % cells.rows
			p:SetTexCoord(col / cells.columns, (col + 1) / cells.columns, row / cells.rows, (row + 1) / cells.rows)
		end
		p:SetVertexColor(r, g, b, p:GetAlpha())
	end
end

local function Paint(unit, class)
	local hub = Slab.hub
	local crest, glow = Crest(unit)
	glow = glow or Slab.Texture("glow", "medProc")
	local r, g, b = ClassRGB(class)
	if hub.crestPath == crest and hub.bloomPath == glow and hub.r == r and hub.g == g and hub.b == b then
		return
	end
	local fresh = hub.crestPath ~= crest
	if fresh then hub.crest:SetTexture(crest) end
	if hub.bloomPath ~= glow then hub.bloom:SetTexture(glow) end
	hub.crestPath, hub.bloomPath, hub.r, hub.g, hub.b = crest, glow, r, g, b
	if fresh then
		for region in pairs(shaped) do
			if region:IsVisible() then Wear(region) else WearOnShow(region) end
		end
	end
	hub.tinted = hub.tinted or { hub.glow, hub.bloom, hub.glyphs, hub.shock, hub.wave, hub.flash }
	for _, region in ipairs(hub.tinted) do
		region:SetVertexColor(r, g, b, region:GetAlpha())
	end
	if not ns.SlabGlyphs.Tints() then
		hub.runes:SetVertexColor(r, g, b, hub.runes:GetAlpha())
	end
	local pr, pg, pb = ClassRGB()
	for _, sweep in ipairs(Slab.frame.sweeps) do
		sweep:SetVertexColor(pr, pg, pb, sweep:GetAlpha())
	end
	PaintParticles(r, g, b, class)
end

local function Repaint()
	local unit, class = Face()
	Paint(unit, class)
	PaintLevel(unit)
	Slab.hub.face = unit
end

local function PaintFace()
	if Seen() and (Following() or Slab.hub.face == "target") then
		Repaint()
	end
end

local function Motionless()
	local hub = Slab.hub
	Each(Loops(), function(g)
		g:Stop()
	end)
	Each(hub.particles, function(p)
		p.anim:Stop()
		p:SetAlpha(0)
		p:Hide()
	end)
	hub.sheen:Hide()
	hub.glow:SetAlpha(BREATH_HIGH)
	hub.bloom:SetAlpha(BREATH_LOW)
end

local function Held()
	local effects = K.Effects
	return effects ~= nil and effects.Holder ~= nil and effects.Holder("hub") ~= nil
end

local function Resting(held)
	local cfg = K.Store.Module("Medallions")
	if held or state.combat or next(state.procs) or cfg.restingCrest == false or cfg.ambient == false or not Slab.Allows("ambient") then
		return false
	end
	local target = UnitExists and UnitExists("target")
	return not IsSecret(target) and not target
end

function Slab.Resting()
	return state.rest == true
end

local function Animate()
	local hub = Slab.hub
	local held = Held()
	local rest = Resting(held)
	local changed = rest ~= state.rest
	state.rest = rest
	if changed then
		Piece("SlabMedals", "Rest")
	end
	Piece("SlabEnergy", "Update")
	if Slab.Flat() or not (Slab.Allows("ambient") and K.Store.Module("Medallions").ambient ~= false and Slab.HubShown()) then
		Motionless()
		return
	end
	local speed = state.combat and COMBAT_SPEED or rest and REST_SPEED or 1
	hub.sheen:Show()
	for _, g in ipairs(Loops()) do
		g:SetAnimationSpeedMultiplier(speed)
		if rest and g == hub.runes.turn then
			g:Pause()
		elseif rest and g == hub.sheen.run then
			if g:IsPlaying() then g:Finish() end
		elseif not (held and g == hub.sheen.run) then
			if g.IsPendingFinish and g:IsPendingFinish() then g:Stop() end
			if not g:IsPlaying() then g:Play() end
		end
	end
	local alive = (held or rest or not Slab.Allows("particle")) and 0 or state.combat and PARTICLES or CALM_PARTICLES
	for i, p in ipairs(hub.particles) do
		p:SetShown(i <= alive)
		if i <= alive then
			if not p.anim:IsPlaying() then
				p.anim:Play()
			end
		else
			p.anim:Stop()
			p:SetAlpha(0)
		end
	end
	hub.glow:SetAlpha(state.combat and min(1, BREATH_HIGH * COMBAT_GLOW) or BREATH_HIGH)
	hub.bloom:SetAlpha(1)
end

local function Wake()
	if state.built and Resting(Held()) ~= state.rest and Slab.HubShown() then Animate() end
end

function Slab.NoteProc(b, lit)
	state.procs[b] = lit or nil
	Wake()
end

local function OnTarget()
	Wake()
	PaintFace()
end

local function OnRestriction(_, _, phase)
	local states = Enum and Enum.AddOnRestrictionState
	if states and Plain(phase) and phase == states.Activating and C_Timer and C_Timer.After then
		C_Timer.After(0, PaintFace)
		return
	end
	PaintFace()
end

local function ListenTarget(live)
	local follow = live and Following() and Seen()
	local listen = live and K.Events.Register or K.Events.Unregister
	listen(OWNER, "PLAYER_TARGET_CHANGED", follow and OnTarget or Wake)
	if follow then
		K.Events.RegisterUnit(OWNER, "UNIT_LEVEL", PaintFace, "target")
		K.Events.Register(OWNER, "ADDON_RESTRICTION_STATE_CHANGED", OnRestriction)
	else
		K.Events.Unregister(OWNER, "UNIT_LEVEL")
		K.Events.Unregister(OWNER, "ADDON_RESTRICTION_STATE_CHANGED")
	end
end

function Slab.Follow()
	ListenTarget(Slab.CrestVisible())
	PaintFace()
end

function Slab.Relisten()
	local live = Slab.CrestVisible()
	ListenTarget(live)
	if live then
		Wake()
		PaintFace()
	end
	if state.built then
		Piece("SlabJewels", "Update")
		Piece("SlabStorm", "Update")
	end
	Piece("SlabTrackers", "Relisten")
end

local function Edges(frame)
	local left, right, top, bottom = Widgets.Edges(frame)
	local s = frame:GetEffectiveScale()
	if not (Plain(left) and Plain(right) and Plain(top) and Plain(bottom) and Plain(s)) then
		return nil
	end
	return left * s, right * s, top * s, bottom * s
end

local function Lined(left, right)
	local l1, r1, t1, b1 = Edges(left.holder)
	local l2, r2, t2, b2 = Edges(right.holder)
	if not (l1 and l2) then
		return nil
	end
	local unit = K.Scale.Root():GetEffectiveScale()
	local slack = 2 * K.Scale.Pixel(1) * (Plain(unit) and unit or 1)
	return not (abs(b1 - b2) > slack or abs(t1 - t2) > slack or r1 >= l2), l1, r1, l2, r2
end

function Slab.Pair(cfg)
	local bars = ns.bars
	local left, right = bars and bars.bar1, bars and bars.bar2
	cfg = cfg or K.Store.Module("ActionBars")
	if not (left and right and ns.running and not ns.gamepad and cfg.bar1.enabled == true and cfg.bar2.enabled == true) or left.holderHidden or right.holderHidden or left.gateHidden or right.gateHidden or left.headerHidden or right.headerHidden then
		return nil
	end
	local lined, l1, r1, l2, r2 = Lined(left, right)
	if not lined then
		return nil
	end
	return left, right, l2 - r1, l1, r2
end

function Slab.Lined()
	local bars = ns.bars
	if not (bars and bars.bar1 and bars.bar2) then
		return nil
	end
	return (Lined(bars.bar1, bars.bar2))
end

function Slab.Covered()
	local hub = Slab.hub
	if not (state.built and state.split and hub:IsVisible()) then
		return nil
	end
	local l, r, t, b = Edges(hub)
	if not l then
		return nil
	end
	for _, key in ipairs({ "bar1", "bar2" }) do
		local bar = ns.bars and ns.bars[key]
		for _, button in ipairs(bar and bar.buttons or {}) do
			if button:IsVisible() and button:GetAlpha() > 0 then
				local bl, br, bt, bb = Edges(button)
				if not bl then
					return nil
				end
				if bl < r and l < br and bb < t and b < bt then
					return true
				end
			end
		end
	end
	return false
end

function Slab.KeepCrest()
	local hub, crest, root = Slab.hub, Slab.crest, K.Scale.Root()
	if not (state.built and not state.split and hub:IsShown()) then
		return
	end
	local x, y = hub:GetCenter()
	local hs, rs, rl, rb = hub:GetEffectiveScale(), root:GetEffectiveScale(), root:GetLeft(), root:GetBottom()
	if not (Plain(x) and Plain(y) and Plain(hs) and Plain(rs) and Plain(rl) and Plain(rb) and rs > 0) then
		return
	end
	local look = Look()
	SizeElement()
	local scale = min(2, max(0.5, hs / rs / look))
	local w, h = crest:GetWidth() * scale, crest:GetHeight() * scale
	local place = K.Layout.Movement(CREST_KEY, x * hs / rs - rl - w / 2, y * hs / rs - rb - h / 2, w, h)
	place.scale = scale
	local before = K.Layout.Saved(CREST_KEY)
	K.Layout.Update(CREST_KEY, place)
	Piece("CrestShow", "Keep", K.Layout.Saved(CREST_KEY) or place, before)
	local shrink = hs / rs / look / scale
	if shrink < 1 then return shrink end
end

local function Yield()
	local hub = Slab.hub
	hub.sheen.run:Pause()
	for _, p in ipairs(hub.particles) do
		p.anim:Pause()
	end
end

local GATE = [[
	local split = self:GetAttribute("state-split") == "split"
	if not split then
		local a, b = self:GetFrameRef("bar1"), self:GetFrameRef("bar2")
		split = not (a and b and a:IsVisible() and b:IsVisible())
	end
	if split and self:GetAttribute("state-crest") == "hide" then self:Hide() else self:Show() end
]]
local BAR_GATE = "local self = control\n" .. GATE

local function Gated(gate)
	state.gated = not gate:IsShown()
	if ns.SlabCrown then Piece("SlabCrown", "Update") end
	Slab.Relisten()
end

function Slab.Gate()
	if not state.gate then
		local gate = Widgets.ModuleRoot(CreateFrame("Frame", "KstyleUI_CrestGate", K.Scale.Root(), "SecureHandlerStateTemplate"), "ActionBars")
		gate:SetAttribute("_onstate-crest", GATE)
		gate:SetAttribute("_onstate-split", GATE)
		gate:HookScript("OnShow", Gated)
		gate:HookScript("OnHide", Gated)
		state.gate = gate
	end
	return state.gate
end

local function Watch(gate)
	state.watched = state.watched or {}
	for i, key in ipairs({ "bar1", "bar2" }) do
		local bar = ns.bars and ns.bars[key]
		if bar and not state.watched[bar] then
			state.watched[bar] = true
			SecureHandlerSetFrameRef(gate, "bar" .. i, bar.header)
			for _, frame in ipairs({ bar.gate, bar.header }) do
				SecureHandlerWrapScript(frame, "OnShow", gate, BAR_GATE)
				SecureHandlerWrapScript(frame, "OnHide", gate, BAR_GATE)
			end
		end
	end
end

local function Rule()
	state.ruling = false
	if type(RegisterStateDriver) ~= "function" or type(UnregisterStateDriver) ~= "function"
		or type(SecureHandlerWrapScript) ~= "function" or type(SecureHandlerSetFrameRef) ~= "function" then
		return
	end
	local gate = Slab.Gate()
	Watch(gate)
	local driver = K.Layout.Rules.Driver(K.Layout.Get(CREST_KEY).shown) or "show"
	if driver ~= state.driver then
		state.driver = driver
		RegisterStateDriver(gate, "crest", driver)
	end
	gate:SetAttribute("state-split", state.split and "split" or "joined")
end

local function Ruled()
	if not state.ruling then
		state.ruling = true
		K.Combat.Queue(Rule)
	end
end

local function Parent()
	local hub = Slab.hub
	local parent = state.split and Slab.crest or Slab.CrestCanHide() and Slab.Gate() or K.Scale.Root()
	if hub:GetParent() ~= parent then
		hub:SetParent(parent)
		hub:SetFrameStrata(STRATA)
	end
end

local Leave

local function Seat(split)
	if not state.built or state.split == split or not ns.running then
		return
	end
	state.split = split
	local hub, rest = Slab.hub, K.Layout.Rest
	if not split then
		Leave(hub)
	end
	Parent()
	if split then
		rest.Unfollow("actionbars.bar1", hub)
	else
		rest.Follow("actionbars.bar1", hub)
	end
	K.Layout.SetLive(CREST_KEY, split)
	rest.Regather()
	Ruled()
end

function Slab.CrestShown()
	return Slab.HubShown() and not (state.split and K.Layout.Element(CREST_KEY).settings.shown == "never")
end

function Slab.CrestVisible()
	return not state.gated and Slab.CrestShown() and not (state.split and not Slab.crest:IsShown())
end

function Slab.CrestCanHide()
	return K.Layout.Rules.Driver(K.Layout.Get(CREST_KEY).shown) ~= nil
end

function Slab.Crisp()
	return state.crisp == true
end

function Leave(hub)
	if not state.crisp then
		return
	end
	state.crisp, state.placed = false, nil
	Piece("SlabEnergy", "Size")
	Widgets.Own(function()
		hub:SetSize(state.ring, state.ring)
		if hub:GetParent() == Slab.crest then
			hub:ClearAllPoints()
			hub:SetPoint("CENTER", Slab.crest, "CENTER", 0, 0)
		end
		Centred(hub, false)
	end)
	local kept = state.kept
	state.kept = nil
	if kept then
		Widgets.Return(kept)
	end
end

local function Crisp(hub)
	if not state.crisp then
		state.kept = Widgets.Keep({ [hub] = true }, { hub.seatRing })
	end
	state.crisp = true
	Widgets.Own(function()
		local crest, pixel = Slab.crest, K.Scale.Pixel(1)
		local unit = pixel / Widgets.ScaleFactor(hub)
		local ring = floor(RING / unit + 0.5)
		ring = ring - (ring - floor(OPENING / unit + 0.5)) % 2
		local side = ring * unit
		local nudge = (floor(crest:GetWidth() * Widgets.ScaleFactor(crest) / pixel + 0.5) - ring) % 2 * unit / 2
		hub:SetSize(side, side)
		if hub:GetParent() == crest then
			hub:ClearAllPoints()
			hub:SetPoint("CENTER", crest, "CENTER", nudge, -nudge)
		end
		if state.placed ~= unit or state.placedSide ~= side then
			state.placed, state.placedSide = unit, side
			Widgets.PlaceAgain(state.kept.roots, state.kept)
		end
		Centred(hub, true)
		Widgets.LayoutSlice(hub.seatRing, hub.seat, OPENING / 2, 0)
	end)
end

local function SplitScale(hub)
	local layouts = K.Setup.Layouts
	local own = layouts.IsOwn ~= nil and layouts.IsOwn(K.Layout.Setting("preset"))
	if not own then
		Leave(hub)
	end
	local look = Look()
	SizeElement()
	hub:SetScale(min(1, (2 * Widgets.Snap(Slab.crest, RING * look / 2 + MARGIN) - 2 * MARGIN) / RING / look) * look * (K.Store.Module("ActionBars").slabPrevious.crest or 1))
	if own then
		Crisp(hub)
	end
end

function Slab.CrestMoved()
	if state.built then
		Ruled()
		if not InCombatLockdown() then
			Parent()
			if state.split then
				SplitScale(Slab.hub)
				SizeCrest(Slab.hub)
				SizeBadge(Slab.hub)
			end
		end
	end
	Piece("Totems", "Update")
	if state.split then
		Piece("SlabCrown", "Update")
		Piece("Travel", "Refresh")
	end
end

local function OnCrest(hub)
	local crest = Slab.crest
	hub:ClearAllPoints()
	hub:SetPoint("CENTER", crest, "CENTER", 0, 0)
	SplitScale(hub)
	crest:SetFrameLevel(K.Scale.Root():GetFrameLevel())
	hub:SetFrameLevel(crest:GetFrameLevel() + HUB_LIFT)
	hub.top:SetFrameLevel(hub:GetFrameLevel() + 2)
	LiftBadge(hub)
end

function Slab.Relay()
	if not (state.built and state.split and Slab.hub:IsShown()) then
		return
	elseif InCombatLockdown() then
		Later()
		return
	end
	OnCrest(Slab.hub)
	SizeCrest(Slab.hub)
	SizeBadge(Slab.hub)
	Piece("SlabTrackers", "Update")
end

function Slab.Badge()
	if state.built then SizeBadge(Slab.hub) end
end

local function RailLive(live)
	local el = Slab.rail and K.Layout.Element(RAIL_KEY)
	if el and (el.live ~= false) ~= live then
		K.Layout.SetLive(RAIL_KEY, live)
		K.Layout.Rest.Regather()
	end
end

function Slab.RailFree()
	local crest = K.Store.Defaults("Crest") and K.Store.Module("Crest")
	return Slab.rail ~= nil and crest ~= nil and crest.rail == "free" and ns.Stored("crestRail") ~= false and state.built and not faded[Slab.hub]
end

local HIDDEN_PIECES = {
	{ "SlabRings", "Update" }, { "SlabEffects", "UpdateCap" }, { "SlabJewels", "Update" }, { "SlabHawks", "Update" }, { "SlabStorm", "Update" },
	{ "SlabTrackers", "Update" }, { "SlabTarget", "Update" }, { "SlabCrown", "Update" }, { "Totems", "Update" }, { "SlabPower", "Update" },
	{ "SlabEnergy", "Update" }, { "SlabLight", "Update" },
}
local SHOWN_PIECES = {
	{ "SlabEffects", "UpdateCap" }, { "SlabJewels", "Update" }, { "SlabHawks", "Update" }, { "SlabStorm", "Update" }, { "SlabTrackers", "Update" },
	{ "SlabTarget", "Update" }, { "SlabCrown", "Update" }, { "Totems", "Update" }, { "SlabRings", "Update" }, { "SlabPower", "Update" },
	{ "SlabLight", "Update" },
}

local function HideHub()
	ListenTarget(false)
	RailLive(false)
	if not state.built then
		Piece("Totems", "Update")
		return
	end
	Seat(false)
	local hub = Slab.hub
	if Pinned() then
		FadeOut(hub)
	else
		Unfaded(hub)
		hub:Hide()
	end
	Piece("Travel", "Refresh")
	if K.Effects and K.Effects.Ambient then
		K.Effects.Ambient("hub", nil, nil)
	end
	if K.Effects and K.Effects.Stop then
		K.Effects.Stop("hub")
	end
	Motionless()
	StopSweeps()
	Pieces(HIDDEN_PIECES)
end

local function Hide()
	state.apart = false
	Seat(false)
	for key in pairs(Slab.joined or {}) do Slab.joined[key] = nil end
	Slab.PlaceSides(false)
	if Slab.frame and Pinned() then
		FadeOut(Slab.frame)
	elseif Slab.frame then
		Unfaded(Slab.frame)
		Slab.frame:Hide()
	end
	HideHub()
end

local function PlaceSweeps(slab, half)
	local inset = Widgets.Snap(slab, Slab.Spec().pad)
	for _, sweep in ipairs(slab.sweeps) do
		sweep:ClearAllPoints()
		sweep:SetPoint(sweep.side < 0 and "RIGHT" or "LEFT", slab, "TOP", 0, -inset)
		sweep.move:SetOffset(sweep.side * max(0, half - SWEEP_W), 0)
	end
end

local function Light(cfg, pinned)
	local hub = Slab.hub
	RailLive(Slab.RailFree())
	SizeCrest(hub)
	SizeBadge(hub)
	if not pinned then
		Unfaded(hub)
		hub:Show()
	end
	Repaint()
	Flatten(hub)
	if K.Effects and K.Effects.Ambient then
		K.Effects.Ambient("hub", Animate, Yield)
	end
	Animate()
	Slab.PlaceSides(true, cfg)
	Pieces(SHOWN_PIECES)
	Piece("Travel", "Refresh")
	ListenTarget(Slab.CrestVisible())
end

local function Split(cfg)
	if not Slab.frame then
		BuildPlate()
	end
	local on = state.crest and not Slab.CrestOff()
	if on and not state.built then
		Build()
	end
	state.class = select(2, UnitClass("player"))
	for key in pairs(Slab.joined or {}) do Slab.joined[key] = nil end
	local pinned = Pinned()
	if pinned then
		FadeOut(Slab.frame)
	else
		Unfaded(Slab.frame)
		Slab.frame:Hide()
	end
	state.apart = true
	if not on then
		HideHub()
		Slab.PlaceSides(true, cfg)
		return
	end
	local hub = Slab.hub
	if pinned or not state.split and InCombatLockdown() and hub:GetNumPoints() > 0 then
		Later()
		Light(cfg, pinned)
		return
	end
	Seat(true)
	OnCrest(hub)
	Light(cfg)
end

local function JoinExtraRows(cfg, left, right)
	local rise, covered = 0, true
	Slab.joined = Slab.joined or {}
	for key in pairs(Slab.joined) do Slab.joined[key] = nil end
	if cfg.extraBarsApplied == "rows" or cfg.extraBarsApplied == "fives" then
		for i, key in ipairs({ "bar4", "bar5" }) do
			local bar, base = ns.bars[key], i == 1 and left or right
			if bar and bar:Shown() and not bar.holderHidden and not bar.gateHidden then
				local l, r, t, b = Edges(bar.holder)
				local bl, br, bt = Edges(base.holder)
				local _, _, _, spacing = K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), base.def.element, nil, STYLE)
				local unit = K.Scale.Root():GetEffectiveScale()
				local slack = 2 * K.Scale.Pixel(1) * unit
				if l and abs(l - bl) <= slack and abs(r - br) <= slack and abs(b - bt - spacing * (cfg.extraBarsApplied == "fives" and base.holder:GetEffectiveScale() or unit)) <= slack then
					Slab.joined[key], rise = true, max(rise, (t - bt) / unit)
					covered = covered and Slab.Panel(key, cfg) == "fit" and not cfg[key].backing
				end
			end
		end
	end
	if not covered then
		for key in pairs(Slab.joined) do Slab.joined[key] = nil end
	end
	return rise, covered
end

local function LayJoinedPlate(slab, left, right, rise, covered, pinned)
	local spec = Slab.Spec()
	local pad, gap = Widgets.Snap(slab, spec.pad), slab.gap
	state.drawn = state.drawn or {}
	if not pinned or faded[slab] or not slab:IsShown() then
		for key in pairs(state.drawn) do state.drawn[key] = nil end
		for key in pairs(Slab.joined) do state.drawn[key] = true end
		slab:ClearAllPoints()
		slab:SetPoint("TOPLEFT", left.holder, "TOPLEFT", -pad, pad + Widgets.Snap(slab, covered and rise or 0))
		slab:SetPoint("BOTTOMRIGHT", right.holder, "BOTTOMRIGHT", pad, -Widgets.Snap(slab, spec.stripGap + spec.strip + spec.bottom))
		gap:ClearAllPoints()
		gap:SetPoint("TOPLEFT", left.holder, "TOPRIGHT", 0, 0)
		gap:SetPoint("BOTTOMRIGHT", right.holder, "BOTTOMLEFT", 0, 0)
		slab:SetFrameLevel(K.Scale.Root():GetFrameLevel())
		Unfaded(slab)
		slab:Show()
	else
		for key in pairs(Slab.joined) do Slab.joined[key] = nil end
		for key in pairs(state.drawn) do Slab.joined[key] = true end
	end
	LayPlate(slab)
end

local function SeatJoinedHub(hub, slab, gapWidth, rise, left)
	if state.split then
		OnCrest(hub)
		return
	end
	local unit = K.Scale.Root():GetEffectiveScale()
	if not (Plain(unit) and unit > 0) then
		unit = 1
	end
	Leave(hub)
	hub:SetScale(max(0.01, min(Look(), (gapWidth / unit - 2 * MARGIN) / RING)))
	hub:ClearAllPoints()
	local lift = rise > 0 and (rise - left.holder:GetHeight() * Widgets.ScaleFactor(left.holder)) / 2 or 0
	hub:SetPoint("CENTER", slab.gap, "TOP", 0, Widgets.Snap(hub, lift))
	hub:SetFrameLevel(slab:GetFrameLevel() + HUB_LIFT)
	hub.top:SetFrameLevel(hub:GetFrameLevel() + 2)
	LiftBadge(hub)
end

function Slab.Refresh()
	Slab.SyncFlat()
	if not Slab.Active() then
		Hide()
		local layouts = K.Setup.Layouts
		if ns.running and layouts.IsOwn ~= nil and layouts.IsOwn(K.Layout.Setting("preset")) then SizeElement() end
		return false
	end
	local cfg = K.Store.Module("ActionBars")
	state.extra = cfg.extraBarsApplied ~= "off"
	local left, right, gapWidth, l1, r2
	local joined = K.Setup.Layouts.SlabJoined(cfg)
	if joined then
		left, right, gapWidth, l1, r2 = Slab.Pair(cfg)
	end
	local free = left and K.Setup.Layouts.CrestFree(cfg) or false
	local hold = left and (state.split or free and state.built) and InCombatLockdown()
	if hold then
		Later()
	end
	if not left then
		if not Slab.Flanked(cfg) then
			Hide()
			if not joined then Slab.PlaceSides(true, cfg) end
		else
			Split(cfg)
		end
		return false
	end
	if not Slab.frame then
		BuildPlate()
	end
	local crest = state.crest and not Slab.CrestOff()
	if crest and not state.built then
		Build()
	elseif not crest then
		HideHub()
	end
	SizeElement()
	local slab, hub = Slab.frame, crest and Slab.hub or nil
	state.class = select(2, UnitClass("player"))
	state.apart = false
	if not hold then
		Seat(free and crest or false)
	end
	local rise, covered = JoinExtraRows(cfg, left, right)
	local pinned = Pinned()
	LayJoinedPlate(slab, left, right, rise, covered, pinned)
	if not hub then
		Slab.PlaceSides(true, cfg)
		return true
	end
	local slabScale = slab:GetEffectiveScale()
	PlaceSweeps(slab, (r2 - l1) / 2 / (Plain(slabScale) and slabScale > 0 and slabScale or 1))
	if not (hold or pinned) then
		SeatJoinedHub(hub, slab, gapWidth, rise, left)
	end
	Light(cfg, pinned)
	return true
end

function Slab.SetCombat(on)
	on = on == true
	if state.combat == on then
		return
	end
	state.combat = on
	if not Slab.HubShown() then
		return
	end
	if on and Moving() and not Slab.Flat() then
		local hub = Slab.hub
		Play(hub.wave.anim)
		Play(hub.flash.anim)
		Each(Slab.frame.sweeps, function(sweep)
			Play(sweep.anim)
		end)
	end
	Animate()
	if on then Piece("SlabEnergy", "Surge", "combat") end
end

function Slab.InCombat()
	return state.combat
end

function Slab.Pulse()
	if not Slab.HubShown() or Slab.Flat() then
		return
	end
	Play(Slab.hub.crest.pulse)
	Play(Slab.hub.glyphs.flash)
	Piece("SlabEnergy", "Kick")
end

function Slab.LevelUp(level)
	if not Slab.HubShown() then
		return
	end
	local hub = Slab.hub
	level = Plain(level) and level or Level("player")
	local unit = hub.face == "target" and Face() or "player"
	PaintLevel(unit, unit == "player" and level or nil)
	if level then
		hub.caption:SetText(string.format(L["Level %d"], level))
	end
	if Moving() and not Slab.Flat() then
		Slab.PaintPlaque(true)
		Piece("SlabEffects", "LevelUp", hub, hub.burst.play, hub.burst.stop)
		Play(hub.caption.anim)
		Play(hub.shock.anim)
	end
end

local sides, panels, fits = {}, {}, {}
local SIDE_BARS = { "pet", "stance", "bar1", "bar2", "bar3", "bar4", "bar5", "bar6", "consumables" }
local PANEL_MIN = 24
local PANEL_FIELDS = { "anchor", "x", "y", "width", "height", "attachTo" }
local CHOICES = { fit = true, free = true, none = true }

function Slab.PanelDefault(key, cfg)
	if key == "bar6" or key == "consumables" then
		return "none"
	elseif key == "bar4" or key == "bar5" then
		return cfg.extraBarsApplied ~= "off" and "fit" or "none"
	elseif key == "bar3" then
		return cfg.bar3.finished and "fit" or "none"
	end
	return "fit"
end

function Slab.Panel(key, cfg)
	cfg = cfg or K.Store.Module("ActionBars")
	local choice = cfg[key] and cfg[key].panel
	return CHOICES[choice] and choice or Slab.PanelDefault(key, cfg)
end

local function PanelKey(key)
	return "actionbars." .. key .. ".panel"
end

local function Side(key)
	if key == "consumables" then return ns.Consumables.header and ns.Consumables end
	return ns.bars and ns.bars[key]
end

local function Fit(key, bar, plate)
	local small = key == "pet" or key == "stance" or key == "consumables"
	local pad = Widgets.Snap(plate, small and Slab.Side().pad or Slab.Spec().pad)
	local level = key ~= "bar4" and key ~= "bar5" and key ~= "bar6" and key ~= "consumables"
	local vertical = pad - (level and K.Scale.Aspect() == "16:9" and Widgets.Border(plate) or 0)
	local anchor = key == "consumables" and bar.header or bar.holder
	return anchor, (bar.insetLeft or 0) - pad, vertical, pad - (bar.insetRight or 0), vertical
end

local function FitRect(key, bar, plate)
	local root = K.Scale.Root()
	local unit = root:GetEffectiveScale()
	local own = plate:GetEffectiveScale()
	local left, bottom, width, height
	if key == "consumables" then
		local l, r, t, b = Edges(bar.header)
		local rl, _, _, rb = Edges(root)
		if l and rl and Plain(unit) and unit > 0 then
			left, bottom, width, height = (l - rl) / unit, (b - rb) / unit, (r - l) / unit, (t - b) / unit
		end
	else
		left, bottom, width, height = K.Layout.Rect(bar.def.element)
	end
	if not (left and Plain(unit) and unit > 0 and Plain(own)) then return end
	local k = own / unit
	local _, l, t, r, b = Fit(key, bar, plate)
	return left + l * k, bottom - b * k, max(PANEL_MIN, width + (r - l) * k), max(PANEL_MIN, height + (t + b) * k)
end

local function PanelFrame(key, bar, plate)
	local left, bottom, width, height = FitRect(key, bar, plate)
	local frame, fit = panels[key], fits[key]
	if frame and (not left or fit and abs(fit[1] - left) < 0.01 and abs(fit[2] - bottom) < 0.01 and abs(fit[3] - width) < 0.01 and abs(fit[4] - height) < 0.01) then
		return frame
	end
	frame = frame or CreateFrame("Frame", nil, K.Scale.Root())
	panels[key], fits[key] = frame, left and { left, bottom, width, height } or nil
	frame:SetSize(width or PANEL_MIN, height or PANEL_MIN)
	K.Layout.Register(frame, PanelKey(key), { anchor = "BOTTOMLEFT", x = left or 0, y = bottom or 0 }, {
		label = string.format(L["%s panel"], ns.Label(bar.def)), module = "ActionBars",
		resizable = true, minWidth = PANEL_MIN, minHeight = PANEL_MIN, fields = PANEL_FIELDS,
	})
	return frame
end

local function Place(key, on, cfg, active)
	local bar = Side(key)
	local plate = sides[key]
	local gate = on
	if key == "bar1" or key == "bar2" then
		gate = on and state.apart == true
	elseif key == "bar3" or key == "bar6" or key == "consumables" then
		gate = active
	elseif not on then
		gate = active and cfg[key].panel ~= ""
	end
	local choice = gate and Slab.Panel(key, cfg) or "none"
	local onSlab = (key == "bar4" or key == "bar5") and Slab.joined and Slab.joined[key] and Slab.frame:IsShown()
	local wanted = not onSlab and (choice == "free" or choice == "fit")
	local free = bar and wanted and choice == "free" and bar:Shown()
	if free or panels[key] then
		K.Layout.SetLive(PanelKey(key), free and true or false)
	end
	if bar and wanted and not plate then
		plate = Plate(bar.header)
		sides[key] = plate
	end
	if plate then
		local shown = wanted and bar:Shown() and not bar.holderHidden and not bar.gateHidden and not bar.headerHidden and not cfg[key].backing
		if free then
			local frame = PanelFrame(key, bar, plate)
			plate:ClearAllPoints()
			plate:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
			plate:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
			LayPlate(plate)
		elseif shown then
			local anchor, l, t, r, b = Fit(key, bar, plate)
			plate:ClearAllPoints()
			plate:SetPoint("TOPLEFT", anchor, "TOPLEFT", l, t)
			plate:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", r, -b)
			LayPlate(plate)
		end
		plate:SetShown(shown)
	end
end

function Slab.PlaceSides(on, cfg)
	local active = Slab.Active()
	cfg = cfg or (on or active) and K.Store.Module("ActionBars")
	for _, key in ipairs(SIDE_BARS) do Place(key, on, cfg, active) end
	Slab.sides = sides
end

function Slab.Tint()
	if Slab.frame then
		Tint(Slab.frame)
	end
	for _, plate in pairs(sides) do
		Tint(plate)
	end
end

function Slab.PlaceConsumables()
	local active = Slab.Active()
	if active or sides.consumables then
		Place("consumables", nil, active and K.Store.Module("ActionBars"), active)
		Slab.sides = sides
	end
end

local function OnCombat(event)
	Slab.SetCombat(event == "PLAYER_REGEN_DISABLED")
end

local function OnLevel(_, level)
	Slab.LevelUp(not IsSecret(level) and level or nil)
end

local CREST_OWNERS = { "SlabUnleashed", "SlabJewels", "SlabHawks", "SlabStorm", "SlabTrackers", "SlabRings", "SlabCrown", "SlabHeat", "SlabTarget", "SlabRanged", "SlabPopoffs", "SlabOrb", "SlabPower", "SlabEnergy", "SlabLight" }

local function Waited()
	state.waiting = false
	Slab.SyncCrest()
end

local function Unlisten()
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP" }) do
		K.Events.Unregister(OWNER, event)
	end
	ListenTarget(false)
end

local function Switch(on)
	state.crest = on
	if on then
		state.combat = InCombatLockdown() == true
		Slab.Refresh()
		K.Events.Register(OWNER, "PLAYER_REGEN_DISABLED", OnCombat)
		K.Events.Register(OWNER, "PLAYER_REGEN_ENABLED", OnCombat)
		K.Events.Register(OWNER, "PLAYER_LEVEL_UP", OnLevel)
		Piece("Travel", "Enable")
		Piece("SlabEffects", "Enable")
	else
		K.Call(Unlisten)
		Piece("SlabEffects", "Disable")
	end
	for _, name in ipairs(CREST_OWNERS) do
		Piece(name, "SetEnabled", on)
	end
	if not on then
		K.Call(HideHub)
		Piece("Travel", "Disable")
		if state.built and state.enabled and ns.running then
			K.Widgets.ReloadPrompt(L["The crest is hidden. Reload to free its memory."])
		end
	end
	Piece("SlabGlyphs", "Update")
end

function Slab.SyncCrest()
	local on = state.enabled and ns.running == true and not Slab.CrestOff()
	if on == state.crest then
		return
	end
	if on and InCombatLockdown() then
		if not state.waiting then
			state.waiting = true
			K.Combat.Queue(Waited)
		end
		return
	end
	Switch(on)
end

local function OnStyle()
	Slab.Refresh()
	Slab.SyncCrest()
	for _, list in ipairs({ ns.actionButtons, ns.petButtons, ns.stanceButtons, { ns.leaveButton } }) do
		for _, b in ipairs(list or {}) do
			Slab.Dress(b)
			Slab.SetProc(b, b.proc == true)
		end
	end
end

local function OnMotion(_, module, key)
	local restyle = module == "ActionBars" and (key == "procTransitions" or key == "inputContinuity")
	if restyle or module == nil then
		for _, list in ipairs({ ns.actionButtons, ns.petButtons, ns.stanceButtons }) do
			for _, b in ipairs(list or {}) do
				b.opts.procTransitions = ns.Config("procTransitions") == true
				b.opts.inputContinuity = ns.Config("inputContinuity") == true
				if restyle then b:Restyle() end
				Slab.Dress(b)
				Slab.SetProc(b, b.proc == true, true)
			end
		end
	end
	if Slab.HubShown() then
		SizeBadge(Slab.hub)
		Animate()
	end
end

function Slab.Enable()
	state.enabled = true
	K.Events.Register(OWNER, "PLAYER_ENTERING_WORLD", OnStyle)
	K.Callbacks.Register("HudStyleChanged", OWNER, OnStyle)
	K.Callbacks.Register("SettingChanged", OWNER, OnMotion)
	if K.Effects then
		K.Callbacks.Register("EffectsLevelChanged", OWNER, function() OnMotion() end)
	end
	OnStyle()
end

function Slab.Disable()
	state.enabled = false
	if not K.Call(Slab.SyncCrest) and state.crest then
		K.Call(Switch, false)
	end
	K.Call(K.Events.UnregisterAll, OWNER)
	K.Callbacks.Unregister("HudStyleChanged", OWNER)
	K.Callbacks.Unregister("SettingChanged", OWNER)
	if K.Effects then
		K.Callbacks.Unregister("EffectsLevelChanged", OWNER)
	end
	Hide()
end
