-- ClassPip.lua: one class-themed resource pip, an art set (lit, dormant, shape, glow) seen along an axis; every lit layer is a one-point status bar fed the raw count now, before, or at the maximum, so the engine compares and Lua never reads a secret: a gain slides the art out along its axis under a flare, a spend holds, slashes and cools to the dormant art, and the maximum runs a glint up the axis. Widgets.FedCrown builds the crowns the game feeds instead: an aura's stacks through Blizzard's aura slots, each piece's glow and lit art an application bar (the art sweeping up from its base on a gain and draining on a loss), with a gate shown only at the maximum; STORM is a shaman's Lightning Shield charges as storm orbs, a kind no class maps to, so only the Frames row asks for it. Every piece of either kind burns by one rule: its steady lit art is drawn black and its figure's Blender aura (auraPip<Name><angle>, the hunter's arrow figures) burns over it, looping only on a piece the readable count or stacks light, at Full with the crest awake and the piece visible, and never while the count or auras are secret. A combo pip shows one aura texture on each piece a readable count lights and none on a dark one, and for a secret count each piece's aura first frame in a frame clipped to a one-point bar the count feeds. A fed piece keeps its still first frame under a gate in a frame clipped to its own container's application bar, with the looping copy over it, and loads its aura pictures only once its spell is known. Art a caller lights at a fed crown's maximum (fed:AtMax) fills a frame of its own on the maximum's slot, hidden when it is anchored at build, so it is anchored again as it shows and on each re-read while auras are readable, as the game does not draw a texture anchored while hidden. While the crest's crown shows a class's points it hands SetClassCrown a seat just above its tips, so the unit frames hand the points over only then and seat the druid bar there.
local _, ns = ...

local Widgets, Tokens = ns.Widgets, ns.Tokens
local cos, sin, rad = math.cos, math.sin, math.rad
local IsSecret = Widgets.IsSecret

local HALO, SLIDE, SLASH_W, SLASH_H, GLINT, RUN = 1.2, 0.35, 0.55, 0.16, 0.3, 0.42
local ALPHA = 0.7
local RISE, FALL, DRAIN, FADE = 0.03, 0.09, 0.18, 0.2
local HOLD = RISE + FALL
local CUT, SWEEP, STAGGER, REST = 0.16, 0.3, 0.05, 3.5
local LAYERS = {
	{ key = "halo", feed = "now", art = "glow", tint = "glowColor", add = true },
	{ key = "haloWas", feed = "was", art = "glow", tint = "glowColor", add = true, transient = true },
	{ key = "rise", feed = "now", art = "lit", mask = true, transient = true },
	{ key = "flare", feed = "now", art = "shape", tint = "coreColor", add = true, transient = true },
	{ key = "ember", feed = "was", art = "lit", transient = true },
	{ key = "slash", feed = "was", art = "spot", tint = "coreColor", add = true, mask = true, transient = true },
	{ key = "blade", feed = "now", art = "lit" },
	{ key = "shine", feed = "max", art = "spot", tint = "coreColor", add = true, transient = true },
}

local CLASSES = {
	ROGUE = { art = "pipBlade", aura = "auraPipBlade", glowColor = "jewelCombo", coreColor = "jewelComboCore" },
	DRUID = { art = "pipClaw", aura = "auraPipClaw", glowColor = "pipDruidGlow", coreColor = "pipDruidCore" },
	WARRIOR = { art = "pipBanner", aura = "auraPipBanner", glowColor = "pipWarriorGlow", count = 5, unit = "target", filter = "HARMFUL", spells = { 7386, 7405, 8380, 11596, 11597, 20243 } },
	PRIEST = { art = "pipCandle", aura = "auraPipCandle", glowColor = "pipPriestGlow", count = 5, unit = "target", filter = "HARMFUL", spells = { 15258 }, known = { 15257 } },
	MAGE = {
		art = "pipShard", aura = "auraPipShard", glowColor = "pipMageGlow", count = 4, unit = "player", filter = "HELPFUL",
		spells = { 400573, 1300176, 1300177, 400586 }, known = { 400574, 1239696, 1239697, 1239699, 1239700 },
	},
	HUNTER = { art = "pipArrow", aura = "auraFigureArrow", glowColor = "jewelHawk", count = 3, unit = "player", filter = "HELPFUL", spells = ns.SpellFamilies.HUNTER.sniper.spells },
	BEAR = { art = "pipTalon", aura = "auraPipTalon", glowColor = "pipBearGlow", count = 5, unit = "target", filter = "HARMFUL|PLAYER", spells = { 1328617, 1328616, 414644, 1235826, 1235827 } },
	STORM = { art = "pipStorm", aura = "auraPipStorm", glowColor = "pipStormGlow", count = 3, unit = "player", filter = "HELPFUL", spells = { 10432, 10431, 8134, 945, 905, 325, 324 } },
	PALADIN = {
		art = "pipShard", aura = "auraPipShardHoly", glowColor = "jewelHoly", count = 5, unit = "player", filter = "HELPFUL", spells = { 20050, 20925, 20927, 20928, 1239570, 1326084 },
		known = { 20049, 20056, 20057, 20058, 20059, 20925, 20927, 20928, 1239570, 20177, 20179, 20180, 20181, 20182 },
	},
}

local Pip = {}
local crown, follower = nil, nil

local function Copy(owner, fill, size, rows, columns)
	local clip = CreateFrame("Frame", nil, owner)
	clip:SetClipsChildren(true)
	clip:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
	clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	local t = clip:CreateTexture(nil, "ARTWORK")
	t:SetBlendMode("ADD")
	t:SetAllPoints(size)
	t:SetTexCoord(0, 1 / columns, 0, 1 / rows)
	return t, clip
end

local function Burn(bar, token, over, gate, whole)
	local rows, columns, frames, seconds, span = Tokens.Flipbook(token)
	local fill = bar:GetStatusBarTexture()
	fill:SetAlpha(0)
	local a = { span = span or 1, bars = { bar }, gate = gate, token = token, size = bar }
	a.still = Copy(bar, fill, bar, rows, columns)
	a.moving, a.lit = Copy(over, whole and bar or fill, bar, rows, columns)
	a.lit:Hide()
	a.loop = a.moving:CreateAnimationGroup()
	a.loop:SetLooping("REPEAT")
	local flip = a.loop:CreateAnimation("FlipBook")
	flip:SetFlipBookRows(rows)
	flip:SetFlipBookColumns(columns)
	flip:SetFlipBookFrames(frames)
	flip:SetDuration(seconds)
	return a
end

local function Dress(a)
	if not a.dressed then
		local file = Tokens.Texture(a.token)
		a.still:SetTexture(file)
		a.moving:SetTexture(file)
		a.dressed = true
	end
end

local function Anchor(t, to)
	if t:IsVisible() and not Widgets.Restricted(t) and not t:IsRectValid() then
		t:ClearAllPoints()
		t:SetAllPoints(to)
	end
end

local function Light(a, lit)
	a.lit:SetShown(lit)
	a.gate:SetAlpha(lit and 0 or 1)
	if not lit then
		a.loop:Stop()
	elseif not a.loop:IsPlaying() then
		a.loop:Play()
	end
end

local function Create(bar, kind, order, duration, smoothing)
	bar.anim = bar.anim or bar:CreateAnimationGroup()
	local a = bar.anim:CreateAnimation(kind)
	a:SetOrder(order)
	a:SetDuration(duration)
	a:SetSmoothing(smoothing or "NONE")
	return a
end

local function Fade(bar, order, duration, from, to, smoothing)
	local a = Create(bar, "Alpha", order, duration, smoothing)
	a:SetFromAlpha(from)
	a:SetToAlpha(to)
	return a
end

local function Restart(bar)
	bar:Show()
	bar.anim:Play()
end

local function Empty(value, top)
	return not IsSecret(value) and type(value) == "number" and value < top
end

function Pip:Idle(wait)
	self.shineWait:SetDuration(wait)
	Restart(self.shine)
end

function Pip:Layout(size)
	local px = Widgets.Snap(self.frame, size)
	self.frame:SetSize(px, px)
	local halo = Widgets.Snap(self.frame, px * HALO)
	self.halo:SetSize(halo, halo)
	self.haloWas:SetSize(halo, halo)
	self.slash:SetSize(Widgets.Snap(self.frame, px * SLASH_W), Widgets.Snap(self.frame, px * SLASH_H))
	local glint = Widgets.Snap(self.frame, px * GLINT)
	self.shine:SetSize(glint, glint)
	local x, y = cos(rad(self.axis)) * px, sin(rad(self.axis)) * px
	self.slideFrom:SetOffset(-x * SLIDE, -y * SLIDE)
	self.slideTo:SetOffset(x * SLIDE, y * SLIDE)
	self.shineFrom:SetOffset(-x * RUN, -y * RUN)
	self.shineTo:SetOffset(2 * x * RUN, 2 * y * RUN)
	if self.aura then
		local side = Widgets.Snap(self.frame, px * self.aura.span)
		self.aura.bars[1]:SetSize(side, side)
	end
end

function Pip:Light()
	local now, a = self.now, self.aura
	if a then
		local secret = IsSecret(now)
		local lit = not secret and type(now) == "number" and now >= self.i
		a.bars[1]:SetShown(secret)
		a.lit:SetShown(lit)
		if lit and self.burning == true and self.frame:IsVisible() then
			if not a.loop:IsPlaying() then
				a.loop:Play()
			end
		else
			a.loop:Stop()
		end
	end
end

function Pip:SetBurning(burning)
	self.burning = burning
	self:Light()
end

function Pip:Set(now, was, moving, idle, burning)
	self.idle, self.now, self.burning = idle, now, burning
	if self.aura then
		self.aura.bars[1]:SetValue(now)
	end
	local readable = moving and not IsSecret(now) and not IsSecret(was) and type(now) == "number" and type(was) == "number"
	local changed = readable and (now >= self.i) ~= (was >= self.i)
	if moving then
		self.shineWait:SetDuration(HOLD + (self.i - 1) * STAGGER)
	end
	for _, layer in ipairs(LAYERS) do
		local bar, value = self[layer.key], now
		if layer.feed == "was" then
			value = was
		end
		local empty = Empty(value, layer.feed == "max" and self.count or self.i)
		local plays = moving and not empty and (not readable or changed or layer.feed == "max")
		local stops = plays or not readable or changed or layer.transient and empty
		if stops then
			bar.anim:Stop()
			if layer.transient then
				bar:Hide()
			end
		end
		if stops or not layer.transient then
			bar:SetValue(value)
		end
		if plays then
			Restart(bar)
		end
	end
	if idle and not moving then
		self:Idle(REST + (self.i - 1) * STAGGER)
	end
	self:Light()
end

function Widgets.SetClassCrown(seat)
	if seat ~= crown then
		crown = seat
		if follower then
			follower()
		end
	end
end

function Widgets.ClassCrown(follow)
	follower = follow or follower
	return crown
end

local sets = {}

function Widgets.ClassPipSet(kind, angle)
	local c = CLASSES[kind]
	if not c then
		return nil
	end
	sets[kind] = sets[kind] or {}
	local set = sets[kind][angle]
	if not set then
		set = {
			lit = c.art .. angle, steel = c.art .. "Steel" .. angle, shape = c.art .. "Shape" .. angle, glow = c.art .. "Glow" .. angle,
			glowColor = c.glowColor, coreColor = c.coreColor, axis = angle, aura = c.aura and c.aura .. angle,
		}
		sets[kind][angle] = set
	end
	return set
end

function Widgets.ClassPip(parent, set, i, count)
	local frame = CreateFrame("Frame", nil, parent)
	local level = parent:GetFrameLevel() + 2
	frame:SetFrameLevel(level)
	local p = setmetatable({ frame = frame, i = i, count = count, axis = set.axis }, { __index = Pip })
	p.steel = frame:CreateTexture(nil, "BACKGROUND")
	p.steel:SetTexture((Tokens.Texture(set.steel)))
	p.steel:SetAllPoints(frame)
	p.mask = frame:CreateMaskTexture()
	p.mask:SetTexture((Tokens.Texture(set.shape)), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	p.mask:SetAllPoints(frame)
	for n, layer in ipairs(LAYERS) do
		local bar = CreateFrame("StatusBar", nil, frame)
		bar:SetFrameLevel(level + n)
		bar:SetStatusBarTexture((Tokens.Texture(set[layer.art] or "glow")))
		bar:SetStatusBarColor(Tokens.Color(layer.tint and set[layer.tint] or "white"))
		bar:SetPoint("CENTER", frame, "CENTER", 0, 0)
		local texture = bar:GetStatusBarTexture()
		if layer.add then
			texture:SetBlendMode("ADD")
		end
		if layer.mask then
			texture:AddMaskTexture(p.mask)
		end
		local top = layer.feed == "max" and count or i
		bar:SetMinMaxValues(top - 1, top)
		bar:SetValue(0)
		p[layer.key] = bar
	end
	for _, key in ipairs({ "rise", "flare", "ember", "blade" }) do
		p[key]:SetAllPoints(frame)
	end
	if set.aura then
		p.blade:SetStatusBarColor(Tokens.Color("black"))
		local gate = CreateFrame("Frame", nil, p.blade)
		gate:SetAllPoints(frame)
		local bar = CreateFrame("StatusBar", nil, gate)
		bar:SetPoint("CENTER", frame, "CENTER", 0, 0)
		bar:SetStatusBarTexture((Tokens.Texture("barFlat")))
		bar:SetOrientation("VERTICAL")
		bar:SetMinMaxValues(i - 1, i)
		bar:SetValue(0)
		p.aura = Burn(bar, set.aura, p.blade, gate, true)
		Dress(p.aura)
		local function Relight() p:Light() end
		frame:SetScript("OnShow", Relight)
		frame:SetScript("OnHide", Relight)
	end
	p.halo:SetAlpha(ALPHA)
	p.haloWas:SetAlpha(ALPHA)
	Fade(p.halo, 1, FADE, 0, ALPHA)
	Fade(p.haloWas, 1, FADE, ALPHA, 0)
	p.slideFrom = Create(p.rise, "Translation", 1, 0)
	p.slideTo = Create(p.rise, "Translation", 2, HOLD, "OUT")
	Fade(p.rise, 1, 0, 0, 0)
	Fade(p.rise, 2, RISE, 0, 1)
	Fade(p.rise, 3, RISE, 1, 1)
	Fade(p.flare, 1, RISE, 0, 1)
	Fade(p.flare, 2, FALL, 1, 0)
	Fade(p.ember, 1, HOLD, 1, 1)
	Fade(p.ember, 2, DRAIN, 1, 0)
	Fade(p.slash, 1, HOLD, 0, 0)
	Fade(p.slash, 2, RISE, 0, 1)
	Fade(p.slash, 3, CUT, 1, 0, "IN")
	Fade(p.blade, 1, HOLD, 0, 0)
	Fade(p.blade, 2, 0, 1, 1)
	p.shineFrom = Create(p.shine, "Translation", 1, 0)
	p.shineWait = Fade(p.shine, 1, HOLD, 0, 0)
	p.shineTo = Create(p.shine, "Translation", 2, SWEEP, "IN_OUT")
	Fade(p.shine, 2, SWEEP, 1, 1)
	for _, layer in ipairs(LAYERS) do
		local bar = p[layer.key]
		if layer.transient then
			bar:Hide()
			bar.anim:SetScript("OnFinished", function()
				if bar == p.shine and p.idle then
					p:Idle(REST)
				else
					bar:Hide()
				end
			end)
		end
	end
	return p
end

local function Known(ids)
	local book = C_SpellBook
	if not (book and type(book.IsSpellKnown) == "function") then
		return false
	end
	for _, id in ipairs(ids) do
		local known = book.IsSpellKnown(id)
		if not IsSecret(known) and known == true then
			return true
		end
	end
	return false
end

function Widgets.CrownKind(class)
	if class == "DRUID" then
		local form, types = UnitPowerType and UnitPowerType("player"), Enum and Enum.PowerType or {}
		if IsSecret(form) then
			return nil
		elseif form == (types.Energy or 3) then
			return "DRUID"
		end
		class = form == (types.Rage or 1) and "BEAR" or nil
	end
	local c = CLASSES[class]
	if not c or c.spells and not Known(c.known or c.spells) then
		return nil
	end
	return class
end

function Widgets.CrownCount(kind)
	return CLASSES[kind] and CLASSES[kind].count
end

function Widgets.CrownOpen()
	local secrets = C_Secrets
	if not (secrets and type(secrets.ShouldAurasBeSecret) == "function") then
		return true
	end
	local ok, secret = pcall(secrets.ShouldAurasBeSecret)
	return ok and not IsSecret(secret) and secret ~= true
end

local Crown = {}

local function Interpolation(moving)
	local modes = Enum and Enum.StatusBarInterpolation or {}
	return moving and (modes.ExponentialEaseOut or 1) or (modes.Immediate or 0)
end

local function Slot(fed, key, anchor, level, low, ease, texture, color, add, container)
	local button = (container or fed.container):AddAuraSlot(key, fed.c.filter, fed.options)
	pcall(button.EnableMouse, button, false)
	button:SetFrameLevel(level)
	button:SetAllPoints(anchor)
	local bar = CreateFrame("StatusBar", nil, button)
	bar:SetAllPoints(button)
	if texture then
		bar:SetStatusBarTexture((Tokens.Texture(texture)))
		bar:SetStatusBarColor(Tokens.Color(color))
		bar:SetOrientation("VERTICAL")
		if add then
			bar:GetStatusBarTexture():SetBlendMode("ADD")
		end
	end
	fed.feeds[#fed.feeds + 1] = { button = button, bar = bar, low = low, ease = ease }
	return bar
end

local function Gate(fed, level)
	local gate = CreateFrame("Frame", nil, fed.holder)
	gate:SetAllPoints(fed.holder)
	gate:SetFrameLevel(level)
	local container = CreateFrame("AuraContainer", nil, gate, "CustomAuraContainerTemplate")
	Widgets.KeepOut(container)
	container:SetFrameLevel(level)
	container:SetUnit(fed.c.unit)
	gate.container = container
	fed.containers[#fed.containers + 1] = container
	return gate
end

local function Ember(fed, p, token, level)
	local gate = Gate(fed, level)
	local bar = Slot(fed, "lit" .. p.i, p.frame, level + 1, p.i - 1, true, nil, nil, nil, gate.container)
	bar:ClearAllPoints()
	bar:SetPoint("CENTER", p.frame, "CENTER", 0, 0)
	bar:SetStatusBarTexture((Tokens.Texture("barFlat")))
	bar:SetOrientation("VERTICAL")
	local a = Burn(bar, token, fed.burn, gate)
	bar:SetScript("OnShow", function()
		if Widgets.CrownOpen() then
			Anchor(a.still, a.size)
		end
	end)
	fed.auras[#fed.auras + 1] = a
	p.aura = a
end

local function Bind(feeds, moving)
	for _, f in ipairs(feeds) do
		f.button:SetApplicationBar(f.bar, { minApplications = f.low, maxApplications = f.low + 1, interpolation = Interpolation(f.ease and moving) })
	end
end

local function Stacks(c, open)
	local auras = C_UnitAuras
	if not (auras and open) then
		return nil
	end
	local harmful = c.filter:find("HARMFUL", 1, true) ~= nil
	local mine = c.filter:find("PLAYER", 1, true) ~= nil
	local read = harmful and auras.GetAuraDataBySpellName or auras.GetUnitAuraBySpellID
	local name = harmful and C_Spell and C_Spell.GetSpellName
	if type(read) ~= "function" or harmful and type(name) ~= "function" then
		return nil
	end
	local last
	for _, id in ipairs(c.spells) do
		local key = id
		if harmful then
			local ok, spell = pcall(name, id)
			key = ok and not IsSecret(spell) and type(spell) == "string" and spell ~= last and spell or nil
			last = key or last
		end
		if key then
			local ok, aura = pcall(read, c.unit, key, harmful and c.filter or nil)
			if not ok or IsSecret(aura) then
				return nil
			end
			if type(aura) == "table" then
				local n, from = aura.applications, aura.sourceUnit
				if IsSecret(n) or IsSecret(from) or type(n) ~= "number" then
					return nil
				end
				if not mine or from == "player" then
					return n
				end
			end
		end
	end
	return 0
end

function Crown:Pace()
	local open = Widgets.CrownOpen()
	if open then
		for _, t in ipairs(self.peaks) do
			Anchor(t, t:GetParent())
		end
	end
	if not self.burn then
		return
	end
	local n = self.burning and self.holder:IsVisible() and Stacks(self.c, open) or 0
	for i, a in ipairs(self.auras) do
		Light(a, i <= n)
		if open then
			Anchor(a.still, a.size)
			Anchor(a.moving, a.size)
		end
	end
end

function Crown:SetBurning(burning)
	self.burning = burning == true and self.auras[1] ~= nil
	self:Pace()
	return self.burning
end

function Crown:SetMotion(moving, burning)
	self:SetBurning(burning)
	if moving ~= self.moving and pcall(Bind, self.feeds, moving) then
		self.moving = moving
	end
	return moving == self.moving
end

function Crown:Listen(owner, on)
	if self.listening == on then
		return
	end
	self.listening = on
	local Events = ns.Events
	Events.UnregisterAll(owner)
	local function Pace() self:Pace() end
	if on and self.c.unit == "target" then
		Events.Register(owner, "PLAYER_TARGET_CHANGED", function()
			for _, container in ipairs(self.containers) do container:UpdateAllAuras() end
			Pace()
		end)
	end
	if on and (self.burn or self.peaks[1]) then
		Events.RegisterUnit(owner, "UNIT_AURA", Pace, self.c.unit)
		Events.Register(owner, "ADDON_RESTRICTION_STATE_CHANGED", Pace)
	end
end

function Crown:Layout(size)
	for _, p in ipairs(self.pips) do
		local px = Widgets.Snap(p.frame, size)
		p.frame:SetSize(px, px)
		if p.aura then
			local side = Widgets.Snap(p.frame, px * p.aura.span)
			for _, bar in ipairs(p.aura.bars) do bar:SetSize(side, side) end
		end
		local halo = Widgets.Snap(p.frame, px * HALO)
		p.haloFrame:SetSize(halo, halo)
	end
end

function Crown:Dress()
	if not self.dressed and Widgets.CrownOpen() then
		self.dressed = pcall(function()
			for _, a in ipairs(self.auras) do Dress(a) end
		end)
	end
	return self.dressed == true
end

function Crown:AtMax(level)
	local frame = CreateFrame("Frame", nil, self.max)
	frame:SetFrameLevel(level)
	local t = frame:CreateTexture(nil, "ARTWORK")
	t:SetAllPoints(frame)
	t:SetBlendMode("ADD")
	frame:SetScript("OnShow", function()
		if Widgets.CrownOpen() then
			Anchor(t, frame)
		end
	end)
	self.peaks[#self.peaks + 1] = t
	return t
end

function Crown:SetShown(on)
	self.holder:SetShown(on)
	for _, container in ipairs(self.containers) do container:SetEnabled(on) end
	self:Pace()
end

function Widgets.FedCrown(parent, kind, angles, size, moving)
	local c = CLASSES[kind]
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetAllPoints(parent)
	local made, container = pcall(CreateFrame, "AuraContainer", nil, holder, "CustomAuraContainerTemplate")
	if not made or type(container) ~= "table" or type(container.AddAuraSlot) ~= "function" then
		holder:Hide()
		return nil
	end
	local level = parent:GetFrameLevel() + 2
	Widgets.KeepOut(container)
	container:SetFrameLevel(level + 1)
	container:SetUnit(c.unit)
	local ids = {}
	for _, id in ipairs(c.spells) do
		ids[id] = true
	end
	local fed = setmetatable({ c = c, holder = holder, container = container, options = { candidateFilters = { includeSpellIDs = ids } }, pips = {}, feeds = {}, auras = {}, peaks = {}, containers = { container } }, { __index = Crown })
	if c.aura then
		fed.burn = CreateFrame("Frame", nil, holder)
		fed.burn:SetAllPoints(holder)
		fed.burn:SetFrameLevel(level + 6)
		local function Pace() fed:Pace() end
		holder:SetScript("OnShow", Pace)
		holder:SetScript("OnHide", Pace)
	end
	for i, angle in ipairs(angles) do
		local set = Widgets.ClassPipSet(kind, angle)
		local frame = CreateFrame("Frame", nil, holder)
		frame:SetFrameLevel(level)
		local p = { frame = frame, i = i, axis = angle }
		p.steel = frame:CreateTexture(nil, "BACKGROUND")
		p.steel:SetTexture((Tokens.Texture(set.steel)))
		p.steel:SetAllPoints(frame)
		p.haloFrame = CreateFrame("Frame", nil, frame)
		p.haloFrame:SetPoint("CENTER", frame, "CENTER", 0, 0)
		p.halo = Slot(fed, "halo" .. i, p.haloFrame, level + 2, i - 1, false, set.glow, set.glowColor, true)
		p.blade = Slot(fed, "lit" .. i, frame, level + 3, i - 1, true, set.lit, c.aura and "black" or "white")
		if c.aura then
			Ember(fed, p, c.aura .. angle, level + 4)
		end
		fed.pips[i] = p
	end
	fed.max = Slot(fed, "max", holder, level + 1, #angles)
	if Known(c.known or c.spells) then
		fed:Dress()
	end
	fed:Layout(size)
	if not fed:SetMotion(moving) then
		holder:Hide()
		return nil
	end
	return fed
end
