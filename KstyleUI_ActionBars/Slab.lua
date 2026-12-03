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
local ICON_INSET, ICON_CROP, KEYBIND = 3, 0.08, 10
local PARTICLES, CALM_PARTICLES, PARTICLE_SIZE, PARTICLE_RISE = 10, 5, 7, 30
local RUNE_TURN, COMBAT_SPEED, REST_SPEED = 90, 2.25, 0.5
local BREATH_LOW, BREATH_HIGH, COMBAT_GLOW, GLYPH_REST, RUNE_REST = 0.28, 0.43, 1.35, 0.35, 0.25
local BREATH = 4.2
local SHEEN_EVERY, SHEEN_RUN, SHEEN_W, SHEEN_ALPHA = 6, 1.2, 46, 0.5
local SWEEP_RUN, SWEEP_W, SWEEP_H = 0.5, 128, 16
local PULSE_RUN, PULSE_SCALE = 0.35, 1.05
local SHOCK_RUN, SHOCK_SCALE = 0.5, 1.6
local BURST_RUN, BURST_SHARE = 1.2, 2
local PROC_START = 0.35
local FLIP = { rows = 4, columns = 4, frames = 16, seconds = 0.96 }
local LEVEL_FLIP = { rows = 4, columns = 4, frames = 16, seconds = 1.2 }
local PARTICLE_CELLS = { rows = 2, columns = 2, frames = 4 }

local FALLBACK = {
	medHubSocket = "dot", crestBezel = "ringBevel", crestBezelRim = "ring", crestBezelGlyphs = "ring", crestBezelWave = "ring",
	medLevelPlaque = "diamond", medPortraitSheen = "barSheen", medProcStart = "glow", medReadyFlash = "glow",
	medCombatSweep = "barSheen", medLevelUp = "glow", medProc = "glow", medParticle = "dot", medCrest = "logoLarge",
}

local CLASS_NAMES = {
	DEATHKNIGHT = "DeathKnight", DEMONHUNTER = "DemonHunter", DRUID = "Druid", HUNTER = "Hunter", MAGE = "Mage", MONK = "Monk",
	PALADIN = "Paladin", PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman", WARLOCK = "Warlock", WARRIOR = "Warrior", EVOKER = "Evoker",
}

Slab.RING, Slab.MARGIN, Slab.STRATA, Slab.RUNE_TURN = RING, MARGIN, STRATA, RUNE_TURN

local state = { combat = false, built = false, class = nil, procs = {}, enabled = false, crest = false, waiting = false }
local faded = {}

local function IsSecret(v)
	return ns.IsSecret(v)
end

local function Plain(v)
	return type(v) == "number" and not IsSecret(v)
end

function Slab.Active()
	return ns.running == true and K.HudStyle.Current() == STYLE
end

function Slab.CrestOff()
	return K.HudStyle.Current() == STYLE and ns.Config("crest") == false
end

function Slab.CrestLive()
	return state.crest == true
end

function Slab.HubShown()
	return state.built and Slab.hub:IsShown() and not faded[Slab.hub]
end

local function Layouts()
	return K.Setup and K.Setup.Layouts or {}
end

function Slab.Spec()
	return Layouts().MEDALLIONS_SLAB or SLAB
end

local function Grouped(def)
	return (def.key == "bar1" or def.key == "bar2") and K.HudStyle.Current() == STYLE and Layouts().SlabJoined(K.Store.Module("ActionBars"))
end
Slab.Grouped = Grouped

local function Paired(def)
	return (def.key == "bar1" or def.key == "bar2") and K.HudStyle.Current() == STYLE
end

function Slab.Side()
	return Layouts().MEDALLIONS_SIDE or SIDE
end

function Slab.Shape(def, cfg, count)
	local _, rows, _, _, _, _, _, _, perRow = Layouts().ActionBarGrid(K.Scale.Aspect(), def.element, cfg)
	return Layouts().BarShape(count, perRow, rows, not Grouped(def) and cfg.orientation or nil)
end

function Slab.Size(def, cfg)
	if not Paired(def) then return cfg.size end
	return select(3, Layouts().ActionBarGrid(K.Scale.Aspect(), def.element, cfg))
end

function Slab.Spacing(def, cfg)
	if not Paired(def) and cfg.spacing >= 0 then return cfg.spacing end
	return select(4, Layouts().ActionBarGrid(K.Scale.Aspect(), def.element, cfg))
end

function Slab.TextSize(key, cfg, size, text)
	local bar = ns.bars and ns.bars[key]
	if not (bar and Plain(cfg.size) and cfg.size > 0) then
		return size
	end
	if text == "hotkey" and K.HudStyle.Current() == STYLE then
		return (ns.Config("readableCountdown") and K.Scale.TEXT_FLOOR or KEYBIND) * K.Theme.FontScale()
	end
	local cell = Grouped(bar.def) and bar.buttons[1] and bar.buttons[1].opts.size or cfg.size
	if text == "cooldown" and ns.Config("readableCountdown") then
		return max(K.Scale.TEXT_FLOOR, cell * 0.42) * K.Theme.FontScale()
	end
	local fit = cell / cfg.size
	if not (Plain(fit) and fit < 1) then
		return size
	end
	if text == "cooldown" then
		return min(size, max(K.Scale.TEXT_FLOOR, size * fit * fit))
	end
	return max(ns.Config("readableCountdown") and K.Scale.TEXT_FLOOR or 9, size * fit)
end

function Slab.TextFlags(text, flags)
	if text == "cooldown" and ns.Config("readableCountdown") then return "OUTLINE" end
	if text == "hotkey" and K.HudStyle.Current() == STYLE then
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

function Slab.Texture(name, fallback)
	return Known(name) or (Tokens.Texture(FALLBACK[fallback or name]))
end

local function ClassName()
	return CLASS_NAMES[state.class or ""]
end

local function ClassTexture(prefix)
	local class = ClassName()
	return class and Known(prefix .. class) or Slab.Texture(prefix)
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

local function ClassRGB()
	local file = state.class
	if not file or IsSecret(file) then
		return Tokens.Color("text")
	end
	local r, g, b = K.Theme.ClassColor(file)
	if not (Plain(r) and Plain(g) and Plain(b)) then
		return Tokens.Color("text")
	end
	return r, g, b
end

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

local function Flipbook(g, cells, duration)
	local f = g:CreateAnimation("FlipBook")
	f:SetFlipBookRows(cells.rows)
	f:SetFlipBookColumns(cells.columns)
	f:SetFlipBookFrames(cells.frames)
	f:SetDuration(duration or cells.seconds)
	return f
end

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

local function Each(list, fn)
	for _, item in ipairs(list) do
		fn(item)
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

local function Plate(parent)
	local plate = CreateFrame("Frame", nil, parent)
	plate:SetFrameStrata(STRATA)
	plate:Hide()
	local ok, slice = pcall(Widgets.NineSlice, plate, "medActionSlab", "BACKGROUND")
	if ok and slice then
		plate.slice = slice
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
	local canvas = ns.Config("seatedCrest") and 123 or CREST
	local crest, bloom = min(canvas, texels / PULSE_SCALE), min(canvas * BLOOM_SHARE, texels)
	Widgets.Size(hub.crest, crest, crest)
	Widgets.Size(hub.bloom, bloom, bloom)
	if hub.seat then
		hub.seat:SetShown(ns.Config("seatedCrest") == true)
		Widgets.ShowSlice(hub.seatRing, ns.Config("seatedCrest") == true)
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
		local layouts = Layouts()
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
	return Layouts().CrestPlace(K.Scale.Aspect(), K.Layout.Setting("preset"))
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
	local slab = BuildSlab(K.Scale.Root())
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
			ns.SlabCrown.Update()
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
			if Slab.RailFree() and not ns.SlabMedals.Locked() then ns.SlabTrackers.Update() end
		end)
		Slab.rail = rail
	end
	local hub = CreateFrame("Frame", nil, root)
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

local function BadgeAlpha(hub)
	local alpha = ns.Config("hubBadge") ~= false and 1 or 0
	hub.plaque:SetAlpha(alpha)
	hub.level:SetAlpha(alpha)
end

local function SizeBadge(hub)
	BadgeAlpha(hub)
	ns.SlabPower.Size()
	ns.SlabEnergy.Size()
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

local function PlayerLevel()
	local level = type(UnitLevel) == "function" and UnitLevel("player")
	if not Plain(level) then
		return nil
	end
	return level
end

local function PaintLevel(level)
	level = level or PlayerLevel()
	Slab.hub.level:SetText(level and tostring(level) or "")
end

local function Crest()
	local medallions = K.Medallions
	if medallions and type(medallions.Crest) == "function" then
		local ok, crest, glow = pcall(medallions.Crest, "player")
		if ok and crest and not IsSecret(crest) then
			return crest, not IsSecret(glow) and glow or nil
		end
	end
	return Slab.Texture("medCrest"), nil
end

local function PaintParticles(r, g, b)
	local path = ClassTexture("medParticle")
	local cells = ClassName() and Known("medParticle" .. ClassName()) and Cells("medParticle" .. ClassName(), PARTICLE_CELLS)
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

local function Paint()
	local hub = Slab.hub
	local crest, glow = Crest()
	glow = glow or Slab.Texture("glow", "medProc")
	local r, g, b = ClassRGB()
	if hub.crestPath == crest and hub.bloomPath == glow and hub.r == r and hub.g == g and hub.b == b then
		return
	end
	if hub.crestPath ~= crest then hub.crest:SetTexture(crest) end
	hub.crest:SetVertexColor(CREST_REST, CREST_REST, CREST_REST, 1)
	if hub.bloomPath ~= glow then hub.bloom:SetTexture(glow) end
	hub.crestPath, hub.bloomPath, hub.r, hub.g, hub.b = crest, glow, r, g, b
	hub.tinted = hub.tinted or { hub.glow, hub.bloom, hub.glyphs, hub.runes, hub.shock, hub.wave, hub.flash }
	for _, region in ipairs(hub.tinted) do
		region:SetVertexColor(r, g, b, region:GetAlpha())
	end
	for _, sweep in ipairs(Slab.frame.sweeps) do
		sweep:SetVertexColor(r, g, b, sweep:GetAlpha())
	end
	PaintParticles(r, g, b)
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
		ns.SlabMedals.Rest()
	end
	ns.SlabEnergy.Update()
	if not (Slab.Allows("ambient") and K.Store.Module("Medallions").ambient ~= false and Slab.HubShown()) then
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

function Slab.Relisten()
	local live = Slab.CrestVisible()
	local listen = live and K.Events.Register or K.Events.Unregister
	listen(OWNER, "PLAYER_TARGET_CHANGED", Wake)
	if live then
		Wake()
	end
	if state.built then
		ns.SlabJewels.Update()
		ns.SlabStorm.Update()
	end
	ns.SlabTrackers.Relisten()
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
	ns.CrestShow.Keep(K.Layout.Saved(CREST_KEY) or place, before)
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
	if ns.SlabCrown then ns.SlabCrown.Update() end
	Slab.Relisten()
end

function Slab.Gate()
	if not state.gate then
		local gate = CreateFrame("Frame", "KstyleUI_CrestGate", K.Scale.Root(), "SecureHandlerStateTemplate")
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
	if not state.built or state.split == split then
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

-- Leave(hub): an own layout hands the crest back to the layout it came from, before the hub takes that layout's parent
-- and scale. The hub takes its built size and plain anchors again, and every placement under it, and the seat ring,
-- comes back as the kit kept it: as that layout would have it had it never left, placed again only when Layout placed
-- the crest again (a change of Interface Size) and as the kit was asked to place it (Core/Widgets/Base.lua Keep,
-- Mirror and Return). Nothing is placed again at the new scale, as without an own layout.
function Leave(hub)
	if not state.crisp then
		return
	end
	state.crisp = false
	ns.SlabEnergy.Size()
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

-- Crisp(hub): an own layout's crest on whole pixels at the hub's own scale. On entering, the kit keeps the placements
-- under the hub and the seat ring's layout for Leave; this pass is the own layout's alone (Widgets.Own), and the kept
-- placements do not take it.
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
		Widgets.PlaceAgain({ [hub] = true }, true)
		Centred(hub, true)
		Widgets.LayoutSlice(hub.seatRing, hub.seat, OPENING / 2, 0)
	end)
end

local function SplitScale(hub)
	local layouts = Layouts()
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
	ns.Totems.Update()
	if state.split then
		ns.SlabCrown.Update()
		if ns.Travel then ns.Travel.Refresh() end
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
	ns.SlabTrackers.Update()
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

local function HideHub()
	K.Events.Unregister(OWNER, "PLAYER_TARGET_CHANGED")
	RailLive(false)
	if not state.built then
		ns.Totems.Update()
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
	if ns.Travel then ns.Travel.Refresh() end
	if K.Effects and K.Effects.Ambient then
		K.Effects.Ambient("hub", nil, nil)
	end
	if K.Effects and K.Effects.Stop then
		K.Effects.Stop("hub")
	end
	Motionless()
	Each(Slab.frame.sweeps, function(sweep)
		sweep.anim:Stop()
		sweep:SetAlpha(0)
	end)
	ns.SlabRings.Update()
	ns.SlabEffects.UpdateCap()
	ns.SlabJewels.Update()
	ns.SlabHawks.Update()
	ns.SlabStorm.Update()
	ns.SlabTrackers.Update()
	ns.SlabTarget.Update()
	ns.SlabCrown.Update()
	ns.Totems.Update()
	ns.SlabPower.Update()
	ns.SlabEnergy.Update()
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
	Paint()
	SizeCrest(hub)
	PaintLevel()
	SizeBadge(hub)
	if not pinned then
		Unfaded(hub)
		hub:Show()
	end
	if K.Effects and K.Effects.Ambient then
		K.Effects.Ambient("hub", Animate, Yield)
	end
	Animate()
	Slab.PlaceSides(true, cfg)
	ns.SlabEffects.UpdateCap()
	ns.SlabJewels.Update()
	ns.SlabHawks.Update()
	ns.SlabStorm.Update()
	ns.SlabTrackers.Update()
	ns.SlabTarget.Update()
	ns.SlabCrown.Update()
	ns.Totems.Update()
	ns.SlabRings.Update()
	ns.SlabPower.Update()
	if ns.Travel then ns.Travel.Refresh() end
	local listen = Slab.CrestVisible() and K.Events.Register or K.Events.Unregister
	listen(OWNER, "PLAYER_TARGET_CHANGED", Wake)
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

function Slab.Refresh()
	if not Slab.Active() then
		Hide()
		return false
	end
	local cfg = K.Store.Module("ActionBars")
	state.extra = cfg.extraBarsApplied ~= "off"
	local left, right, gapWidth, l1, r2
	local joined = Layouts().SlabJoined(cfg)
	if joined then
		left, right, gapWidth, l1, r2 = Slab.Pair(cfg)
	end
	local free = left and Layouts().CrestFree(cfg) or false
	local hold = left and (state.split or free and state.built) and InCombatLockdown()
	if hold then
		Later()
	end
	if not left then
		if ns.gamepad or not (cfg.bar1.enabled == true or cfg.bar2.enabled == true) then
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
	local spec = Slab.Spec()
	local pad = Widgets.Snap(slab, spec.pad)
	local rise, covered = 0, true
	Slab.joined = Slab.joined or {}
	for key in pairs(Slab.joined) do Slab.joined[key] = nil end
	if cfg.extraBarsApplied == "rows" or cfg.extraBarsApplied == "fives" then
		for i, key in ipairs({ "bar4", "bar5" }) do
			local bar, base = ns.bars[key], i == 1 and left or right
			if bar and bar:Shown() and not bar.holderHidden and not bar.gateHidden then
				local l, r, t, b = Edges(bar.holder)
				local bl, br, bt = Edges(base.holder)
				local _, _, _, spacing = Layouts().ActionBarGrid(K.Scale.Aspect(), base.def.element, nil, STYLE)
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
	local pinned, gap = Pinned(), slab.gap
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
	if not hub then
		Slab.PlaceSides(true, cfg)
		return true
	end
	local slabScale = slab:GetEffectiveScale()
	PlaceSweeps(slab, (r2 - l1) / 2 / (Plain(slabScale) and slabScale > 0 and slabScale or 1))
	local unit = K.Scale.Root():GetEffectiveScale()
	if not (Plain(unit) and unit > 0) then
		unit = 1
	end
	if not (hold or pinned) and state.split then
		OnCrest(hub)
	elseif not (hold or pinned) then
		Leave(hub)
		hub:SetScale(max(0.01, min(Look(), (gapWidth / unit - 2 * MARGIN) / RING)))
		hub:ClearAllPoints()
		local lift = rise > 0 and (rise - left.holder:GetHeight() * Widgets.ScaleFactor(left.holder)) / 2 or 0
		hub:SetPoint("CENTER", gap, "TOP", 0, Widgets.Snap(hub, lift))
		hub:SetFrameLevel(slab:GetFrameLevel() + HUB_LIFT)
		hub.top:SetFrameLevel(hub:GetFrameLevel() + 2)
		LiftBadge(hub)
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
	if on and Moving() then
		local hub = Slab.hub
		Play(hub.wave.anim)
		Play(hub.flash.anim)
		Each(Slab.frame.sweeps, function(sweep)
			Play(sweep.anim)
		end)
	end
	Animate()
	if on then ns.SlabEnergy.Surge("combat") end
end

function Slab.InCombat()
	return state.combat
end

function Slab.Pulse()
	if not Slab.HubShown() then
		return
	end
	Play(Slab.hub.crest.pulse)
	Play(Slab.hub.glyphs.flash)
	ns.SlabEnergy.Kick()
end

function Slab.LevelUp(level)
	if not Slab.HubShown() then
		return
	end
	local hub = Slab.hub
	level = Plain(level) and level or PlayerLevel()
	PaintLevel(level)
	if level then
		hub.caption:SetText(string.format(L["Level %d"], level))
	end
	if Moving() then
		Slab.PaintPlaque(true)
		ns.SlabEffects.LevelUp(hub, hub.burst.play, hub.burst.stop)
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

local function SocketMask()
	return Known("medSlotMask") or (Tokens.Texture("iconMask"))
end

local function ProcParts(b)
	if not b.medProc then
		local mask = b.overlay:CreateMaskTexture()
		mask:SetTexture(SocketMask(), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(b.icon)
		local frame = CreateFrame("Frame", nil, b.overlay)
		frame:SetAllPoints(b)
		frame.body = CreateFrame("Frame", nil, frame)
		frame.body:SetAllPoints(frame)
		Widgets.ProcMotion(frame, frame.body)
		b.medProcFrame = frame
		local loop = Region(frame.body, "OVERLAY", 6, nil, true)
		loop:SetAllPoints(b.icon)
		loop:AddMaskTexture(mask)
		loop:Hide()
		local start = Region(b.overlay, "OVERLAY", 7, Slab.Texture("medProcStart"), true)
		start:SetAllPoints(b.icon)
		start:AddMaskTexture(mask)
		start:SetAlpha(0)
		start.anim = Group(start)
		Grow(start.anim, 0.7, 1.1, PROC_START)
		Fade(start.anim, 1, 0, PROC_START)
		local edge = Region(b.medProcFrame.body, "OVERLAY", 7, Slab.Texture("medSlotChecked"), true)
		edge:SetAllPoints(b)
		edge:Hide()
		b.medProc, b.medProcStart, b.medProcEdge = loop, start, edge
		b.medProcFrame.onProcHidden = function()
			loop.anim:Stop()
			loop:Hide()
			edge:Hide()
		end
	end
	return b.medProc, b.medProcStart, b.medProcEdge
end

local function ProcLoop(loop)
	local path = ClassTexture("medProc")
	local polished = ns.Config("procTransitions") == true
	if loop.path == path and loop.polished == polished then
		return
	end
	loop.path, loop.polished = path, polished
	loop:SetTexture(path)
	loop:SetTexCoord(0, 1, 0, 1)
	if loop.anim then
		loop.anim:Stop()
	end
	loop.anim = Group(loop, "REPEAT")
	if ClassName() and path ~= Slab.Texture("medProc") then
		Flipbook(loop.anim, Cells("medProc" .. ClassName(), FLIP), ns.Config("procTransitions") and 2 * Tokens.Duration("glowBreath") or nil)
	else
		Fade(loop.anim, 0.5, 1, FLIP.seconds / 2)
		Fade(loop.anim, 1, 0.5, FLIP.seconds / 2, 2)
	end
end

function Slab.SetProc(b, on, refresh)
	if b.kind ~= "action" then
		return
	end
	local active = Slab.Active()
	state.procs[b] = on and active or nil
	Wake()
	ns.SlabEffects.SlotProc(b, on and active)
	if b.lumenGlow then
		b.slabProc = active
		local glowing = b.proc == true and not active
		if b.opts.procTransitions then
			Widgets.ShowProc(b.lumenGlow, glowing, true, glowing and not K.Motion.ReducedMotion())
			if active then b.lumenGlow:Hide() end
		else
			b.lumenGlow:SetShown(glowing)
		end
	end
	if not (on and active) then
		if b.medProc then
			Widgets.ShowProc(b.medProcFrame, false, ns.Config("procTransitions") and active and Moving(), false)
			if not b.medProcFrame.leave:IsPlaying() then
				b.medProc.anim:Stop()
				b.medProc:Hide()
			end
			b.medProcStart.anim:Stop()
			b.medProcStart:SetAlpha(0)
			if not b.medProcFrame.leave:IsPlaying() then b.medProcEdge:Hide() end
		end
		return
	end
	if b.procGlow then
		b.procGlow:Stop()
	end
	state.class = state.class or select(2, UnitClass("player"))
	local loop, start, edge = ProcParts(b)
	ProcLoop(loop)
	local r, g, bl = ClassRGB()
	if loop.path == Slab.Texture("medProc") then
		loop:SetVertexColor(r, g, bl, 1)
	else
		Widgets.Tint(loop, "white")
	end
	start:SetVertexColor(r, g, bl, start:GetAlpha())
	edge:SetVertexColor(r, g, bl, 1)
	edge:Show()
	loop:Show()
	local polished = ns.Config("procTransitions") == true and Moving()
	local fresh = not b.medProcFrame.procShown
	Widgets.ShowProc(b.medProcFrame, true, polished, Slab.Allows("pulse"))
	if Slab.Allows("pulse") then
		if not loop.anim:IsPlaying() then
			loop:SetTexCoord(0, 1, 0, 1)
			loop.anim:Play()
		end
	else
		loop.anim:Stop()
		if not Moving() then start.anim:Stop() end
		if loop.path ~= Slab.Texture("medProc") then
			local cells = Cells("medProc" .. ClassName(), FLIP)
			loop:SetTexCoord(0, 1 / cells.columns, 0, 1 / cells.rows)
		end
	end
	if not refresh and (fresh or not polished) then
		Play(start.anim)
		if Slab.HubShown() then
			local holder = K.Effects.Holder and K.Effects.Holder("hub")
			if not polished or not holder or holder >= K.Effects.PRIORITY.proc then Slab.Pulse() end
			if ns.SlabEffects.Proc(Slab.hub) then ns.SlabEnergy.Surge(nil, true) end
		end
	end
end

local function OnCombat(event)
	Slab.SetCombat(event == "PLAYER_REGEN_DISABLED")
end

local function OnLevel(_, level)
	Slab.LevelUp(not IsSecret(level) and level or nil)
end

local function SlotLayer(parent, layer, sublevel, name, owner)
	local t = parent:CreateTexture(nil, layer, nil, sublevel)
	t:SetTexture((Tokens.Texture(name)))
	t:SetAllPoints(owner)
	return t
end

local DRESSED = { action = true, pet = true, stance = true, travel = true, totem = true, vehicle = true }

function Slab.Keybind(b, wanted)
	local cfg = K.Store.Module("ActionBars")
	if wanted == nil then
		wanted = b.kbar and cfg[b.kbar.def.key].hotkey == true or b.kind == "totem"
	end
	b.hotkey:SetShown(wanted and not (b.hasAction == false and Slab.Active() and DRESSED[b.kind] == true))
	b.hotkey:SetAlpha(cfg.readableCountdown and b.realCooldown and 0.6 or 1)
end

local function Inset(b)
	local slot = Layouts().MEDALLIONS_SLOT
	if state.extra and slot and b.kbar and (b.kbar.def.key == "bar4" or b.kbar.def.key == "bar5") then
		return ICON_INSET * b.opts.size / slot.size
	end
	if not (slot and b.kbar and Grouped(b.kbar.def)) then
		return ICON_INSET
	end
	local _, _, _, _, size = Layouts().MedallionsGroup(K.Scale.Aspect())
	return Plain(size) and ICON_INSET * size / slot.size or ICON_INSET
end

local function Socket(b, on)
	local inset = on and Inset(b) or nil
	if (b.medSocketOn == true) == on and b.opts.iconInset == inset then
		return
	end
	b.medSocketOn = on
	if not b.medCoords then
		b.medCoords = { b.icon:GetTexCoord() }
	end
	b.chrome:SetShown(not on)
	b.opts.iconInset = inset
	if on then
		b.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	else
		b.icon:SetTexCoord(unpack(b.medCoords))
	end
	b.placedOffset = nil
	b:Paint()
	ns.PlaceTexts(b)
end

local function Press(b)
	if b.medSocketOn and b.pressHeld then
		b.medPushed.release:Stop()
		b.medPushed:SetAlpha(ns.Config("inputContinuity") and 0.6 or 1)
		b.medPushed:Show()
	elseif b.medSocketOn and ns.Config("inputContinuity") and Moving() and b.medPushed:IsShown() then
		if not b.medPushed.release:IsPlaying() then b.medPushed.release:Play() end
	else
		b.medPushed:Hide()
	end
end

function Slab.Dress(b)
	local on = Slab.Active() and DRESSED[b.kind] == true and Known("medSlot") ~= nil
	if not b.medFrame then
		if not on then
			return
		end
		b.medWell = b:CreateTexture(nil, "BACKGROUND", nil, 2)
		b.medWell:SetAllPoints(b)
		local well = Known("medSlotSocket")
		if well then
			b.medWell:SetTexture(well)
		else
			b.medWell:SetColorTexture(Tokens.Color("medSocket"))
		end
		b.medFrame = SlotLayer(b, "OVERLAY", 2, "medSlot", b)
		b.medChecked = SlotLayer(b, "OVERLAY", 3, "medSlotChecked", b)
		b.medChecked:SetBlendMode("ADD")
		b.medHover = b.hoverLayer and SlotLayer(b.hoverLayer, "OVERLAY", 2, "medSlotHighlight", b)
		if b.medHover then
			b.medHover:SetBlendMode("ADD")
		end
		b.medPushed = SlotLayer(b, "OVERLAY", 3, "medSlotPushed", b)
		b.medPushed:Hide()
		b.medPushed.release = Group(b.medPushed)
		Fade(b.medPushed.release, 0.6, 0, 0.1):SetSmoothing("IN")
		b.medPushed.release:SetScript("OnFinished", function() b.medPushed:Hide() end)
		if type(hooksecurefunc) == "function" then
			hooksecurefunc(b, "SetSelected", Slab.Dress)
			hooksecurefunc(b, "AnimatePress", Press)
		end
	end
	if b.SetSlabDress then b:SetSlabDress(on) end
	Socket(b, on)
	if b.chrome.visible ~= (not on) then b.chrome:SetShown(not on) end
	b.medFrame:SetShown(on)
	b.medWell:SetShown(on)
	b.medChecked:SetShown(on and b.selected == true)
	if b.medHover then
		b.medHover:SetShown(on)
	end
	Press(b)
	Slab.Keybind(b)
end

local CREST_OWNERS = { "SlabUnleashed", "SlabJewels", "SlabHawks", "SlabStorm", "SlabTrackers", "SlabRings", "SlabCrown", "SlabHeat", "SlabTarget", "SlabRanged", "SlabPopoffs", "SlabOrb", "SlabPower", "SlabEnergy" }

local function Waited()
	state.waiting = false
	Slab.SyncCrest()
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
	state.crest = on
	if on then
		state.combat = InCombatLockdown() == true
		Slab.Refresh()
		K.Events.Register(OWNER, "PLAYER_REGEN_DISABLED", OnCombat)
		K.Events.Register(OWNER, "PLAYER_REGEN_ENABLED", OnCombat)
		K.Events.Register(OWNER, "PLAYER_LEVEL_UP", OnLevel)
		ns.Travel.Enable()
		ns.SlabEffects.Enable()
	else
		for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP", "PLAYER_TARGET_CHANGED" }) do
			K.Events.Unregister(OWNER, event)
		end
		ns.SlabEffects.Disable()
	end
	for _, name in ipairs(CREST_OWNERS) do
		ns[name].SetEnabled(on)
	end
	if not on then
		HideHub()
		ns.Travel.Disable()
		if state.built and state.enabled and ns.running then
			K.Widgets.ReloadPrompt(L["The crest is hidden. Reload to free its memory."])
		end
	end
	ns.SlabGlyphs.Update()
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
	Slab.SyncCrest()
	K.Events.UnregisterAll(OWNER)
	K.Callbacks.Unregister("HudStyleChanged", OWNER)
	K.Callbacks.Unregister("SettingChanged", OWNER)
	if K.Effects then
		K.Callbacks.Unregister("EffectsLevelChanged", OWNER)
	end
	Hide()
end
