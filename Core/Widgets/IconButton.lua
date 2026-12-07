-- IconButton.lua: the square socket icon button with hover, pressed, cooldown, ready, proc, selected and disabled states, and the icon chrome every square icon shares, with the Medallions round medal's proc aura and spell aura face.
local _, ns = ...

local Widgets = ns.Widgets
local Tokens, Scale, Motion = ns.Tokens, ns.Scale, ns.Motion

local REST_LIFT, HOVER_LIFT = 0.15, 0.25
local COOLING_EDGE_ALPHA = 0.62
local PRESSED_EDGE_ALPHA = 0.77
local PRESS_DIM = 0.45
local DIM_FILL_LIFT = 0.75
local UNUSABLE_BRIGHTNESS = 0.45
local COOLING_BRIGHTNESS = 0.4
local SWIPE_ALPHA = 0.65
local HOVER_GLOW_SPREAD, HOVER_GLOW_ALPHA, HOVER_WASH = 10, 0.3, 0.2
local PROC_HALO_ALPHA = 0.1
local COUNTDOWN_RISE = 0.25
local COUNTDOWN_CORNER_X, COUNTDOWN_CORNER_Y = 0.2, 0.1
local TEXT_INSET = 3
local ICON_CROP = 0.07
local ROUND_INSET, PROC_AURA_PAD = 0.09, 0.15
local OVERLAY_LEVEL = 2
local READY_ALPHA = 0.35

Widgets.SECONDARY_RIM = 1

local IconButton = {}

local function Plain(v)
	return type(v) == "number" and not Widgets.IsSecret(v)
end

function Widgets.IconRim(r, g, b, strength, lift)
	if not (Plain(r) and Plain(g) and Plain(b)) then
		r, g, b = Tokens.Color("accent")
	end
	local wr, wg, wb = Tokens.Color("textHover")
	r, g, b = Widgets.Mix(r, g, b, 1, wr, wg, wb, 1, lift or REST_LIFT)
	if Plain(strength) and strength < 1 then
		local er, eg, eb, ea = Widgets.Rgba("edgeInner")
		return Widgets.Mix(er, eg, eb, ea, r, g, b, 1, strength)
	end
	return r, g, b, 1
end

local function PaintRim(chrome)
	local r, g, b, a
	if chrome.rimAccent then
		local own = chrome.rimOwn
		r, g, b, a = Widgets.IconRim(own and own[1], own and own[2], own and own[3], chrome.rimStrength)
	elseif chrome.rimSet then
		local c = chrome.rimColor
		r, g, b, a = c[1], c[2], c[3], c[4]
	else
		chrome:SetEdge("edgeInner")
		return
	end
	chrome:SetEdgeRGBA(r, g, b, a)
end

local function SetRim(chrome, r, g, b, a, defer)
	chrome.rimAccent = false
	if Plain(r) and Plain(g) and Plain(b) then
		local c = chrome.rimColor
		c[1], c[2], c[3], c[4] = r, g, b, Plain(a) and a or 1
		chrome.rimSet = true
	else
		chrome.rimSet = false
	end
	if not defer then
		PaintRim(chrome)
	end
end

local function SetRimAccent(chrome, r, g, b, strength)
	chrome.rimAccent = true
	if Plain(r) and Plain(g) and Plain(b) then
		local own = chrome.rimOwn or {}
		own[1], own[2], own[3] = r, g, b
		chrome.rimOwn = own
	else
		chrome.rimOwn = nil
	end
	chrome.rimStrength = Plain(strength) and strength or nil
	PaintRim(chrome)
end

function Widgets.IconChrome(owner, opts)
	opts = opts or {}
	local chrome = Widgets.Chrome(owner, { shape = "socket", fill = "buttonFill", shadow = opts.shadow == true })
	chrome.rimColor = { 0, 0, 0, 0 }
	chrome.rimSet, chrome.rimAccent = false, false
	local paint = chrome.Paint
	chrome.Paint = function(self)
		paint(self, true)
		PaintRim(self)
	end
	chrome.SetRim, chrome.SetRimAccent = SetRim, SetRimAccent
	return chrome
end

local function PlaceIcon(self)
	if not Widgets.MayMove(self) then
		return
	end
	local offset = Widgets.PressOffset(self)
	if self.placedOffset == offset then
		return
	end
	self.placedOffset = offset
	local line = Widgets.Border(self)
	local inset = 2 * line
	if (self.opts.size or Tokens.Size("actionButton")) < 20 * line then
		inset = line
	end
	if type(self.opts.iconInset) == "number" then
		inset = Widgets.Snap(self, self.opts.iconInset)
	end
	self.icon:SetPoint("TOPLEFT", self, "TOPLEFT", inset, -inset - offset)
	self.icon:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -inset, inset - offset)
end

local function Accent(self)
	local own = self.accent
	if own then
		return own[1], own[2], own[3]
	end
	local r, g, b = Tokens.Color("accent")
	return r, g, b
end

function IconButton:Paint(rim)
	local hover, press = self.hoverT or 0, self.pressT or 0
	local usable = self.usable and self:IsEnabled() ~= false
	local cooling = self.cooling and self.realCooldown
	local chrome = self.chrome
	local r, g, b, a
	local lift = 0
	if not usable then
		r, g, b, a = Tokens.Color("textDisabled")
		lift = DIM_FILL_LIFT
	elseif self.proc or self.selected then
		r, g, b = Accent(self)
		a = 1
	elseif cooling then
		r, g, b, a = Widgets.Rgba("text", COOLING_EDGE_ALPHA)
		lift = DIM_FILL_LIFT
	else
		local ar, ag, ab = Accent(self)
		local strength = self.opts.primary and 1 or Widgets.SECONDARY_RIM
		r, g, b, a = Widgets.IconRim(ar, ag, ab, strength, REST_LIFT + (HOVER_LIFT - REST_LIFT) * hover)
		local pr, pg, pb, pa = Widgets.Rgba("text", PRESSED_EDGE_ALPHA)
		r, g, b, a = Widgets.Mix(r, g, b, a, pr, pg, pb, pa, press)
		lift = DIM_FILL_LIFT * press
	end
	if rim then
		r, g, b, a = Tokens.Color(rim)
	end
	SetRim(chrome, r, g, b, a, true)
	local fr, fg, fb, fa = Tokens.Color(self.opts.fill or "buttonFill")
	if lift > 0 then
		local xr, xg, xb, xa = Tokens.Color("raised")
		fr, fg, fb, fa = Widgets.Mix(fr, fg, fb, fa, xr, xg, xb, xa, lift)
	end
	chrome:SetFillRGBA(fr, fg, fb, fa)
	local v, desaturated = UNUSABLE_BRIGHTNESS, not usable
	if usable then
		if cooling then
			v = self.opts.quietCooldown and 0.65 or COOLING_BRIGHTNESS
		else
			v = 1 - PRESS_DIM * press
			desaturated = press >= 0.5
		end
	end
	local tint = self.tint
	Widgets.ShadeButton(self, v * tint[1], v * tint[2], v * tint[3], desaturated)
	self.hoverGlow:SetIntensity(usable and hover or 0)
	PlaceIcon(self)
end

local function ColorGlow(self, glow)
	local own = self.accent
	if own then
		glow:SetColorRGB(own[1], own[2], own[3])
	else
		glow:SetColorRGB()
	end
end

function IconButton:SetAccent(r, g, b)
	if Plain(r) and Plain(g) and Plain(b) then
		local own = self.accent or {}
		own[1], own[2], own[3] = r, g, b
		self.accent = own
	else
		self.accent = nil
	end
	ColorGlow(self, self.hoverGlow)
	self:Paint()
end

function IconButton:SetTint(r, g, b)
	local tint = self.tint
	g, b = g or r, b or r
	if Plain(r) and Plain(g) and Plain(b) then
		tint[1], tint[2], tint[3] = r, g, b
	else
		tint[1], tint[2], tint[3] = 1, 1, 1
	end
	self:Paint()
end

function IconButton:SetIcon(texture)
	self.icon:SetTexture(texture)
end

function Widgets.ShadeIcon(texture, r, g, b, desaturated)
	if desaturated ~= nil then
		texture:SetDesaturated(desaturated)
	end
	texture:SetVertexColor(r, g, b, select(4, texture:GetVertexColor()))
end

function Widgets.ShadeButton(button, r, g, b, desaturated)
	Widgets.ShadeIcon(button.icon, r, g, b, desaturated)
	local face = button.medFace
	if face then
		Widgets.ShadeIcon(face.still, r, g, b, desaturated)
		Widgets.ShadeIcon(face.moving, r, g, b, desaturated)
	end
end

function IconButton:StyleCooldown(real)
	local quiet, cooldown = self.opts.quietCooldown, self.cooldown
	if real == nil then real = self.realCooldown end
	local key = quiet and (real == true and 2 or 1) or (self.slotEdge == true and 4 or 3)
	if self.cooldownStyleKey == key and self.cooldownStyleCharge == self.chargeCooldown then return end
	self.cooldownStyleKey, self.cooldownStyleCharge = key, self.chargeCooldown
	cooldown:SetDrawEdge(quiet and real == true or not quiet and self.slotEdge == true)
	cooldown:SetSwipeColor(Widgets.Rgba("black", quiet and not real and 0.4 or SWIPE_ALPHA))
	if type(cooldown.SetEdgeColor) == "function" then
		cooldown:SetEdgeColor(Tokens.Color(quiet and "slotEdge" or "slotEdgeLegacy"))
	end
	if type(cooldown.SetEdgeScale) == "function" then cooldown:SetEdgeScale(quiet and 0.75 or 1) end
	local charge = self.chargeCooldown
	if charge then
		if type(charge.SetEdgeColor) == "function" then charge:SetEdgeColor(Tokens.Color(quiet and "slotEdge" or "white")) end
		if type(charge.SetEdgeScale) == "function" then charge:SetEdgeScale(quiet and 0.75 or 1) end
	end
end

local countdownFormatters = {}
function Widgets.CountdownFormat(cooldown, tenths, colour, below)
	if type(cooldown.SetCountdownFormatter) ~= "function" then return end
	local util, rounding = C_StringUtil, Enum and Enum.NumericRuleFormatRounding
	local key = colour and (tenths or 0) .. ":" .. colour .. ":" .. below or tenths or 0
	if countdownFormatters[key] == nil and util and type(util.CreateNumericRuleFormatter) == "function" and rounding then
		local ok, formatter = pcall(function()
			local made = util.CreateNumericRuleFormatter()
			local cuts = { 0 }
			if tenths then cuts[#cuts + 1] = tenths end
			if colour and below < 60 then cuts[#cuts + 1] = below end
			table.sort(cuts)
			for i, from in ipairs(cuts) do
				if from ~= cuts[i - 1] then
					local fine = tenths and from < tenths
					local format = fine and "%.1f" or "%d"
					if colour and from < below then format = "|cff" .. colour .. format .. "|r" end
					made:AddBreakpoint({ threshold = from, step = fine and 0.1 or 1, rounding = rounding.Up, min = not fine and 1 or nil, format = format })
				end
			end
			made:AddBreakpoint({ threshold = 60, format = "%dm", components = { { div = 60, step = 1, rounding = rounding.Up } } })
			made:AddBreakpoint({ threshold = 3600, max = 32400, format = "%dh", components = { { div = 3600, step = 1, rounding = rounding.Up } } })
			return made
		end)
		countdownFormatters[key] = ok and formatter or false
	end
	cooldown:SetCountdownFormatter(countdownFormatters[key] or nil)
end

function Widgets.MedallionsFrame(button, on, overlay, round)
	if not button.medIconFrame and on then
		button.medIconWell = button:CreateTexture(nil, "BACKGROUND", nil, 2)
		button.medIconWell:SetAllPoints(button)
		button.medIconFrame = (overlay or button):CreateTexture(nil, "OVERLAY", nil, 2)
		button.medIconFrame:SetAllPoints(button)
	end
	if button.medIconFrame and on then
		button.medIconWell:SetTexture((Tokens.Texture(round and "dot" or "medSlotSocket")))
		button.medIconWell:SetVertexColor(Tokens.Color(round and "medSocket" or "white"))
		button.medIconFrame:SetTexture((Tokens.Texture(round and "medRing" or "medSlot")))
	end
	if button.medIconFrame then
		button.medIconFrame:SetShown(on)
		button.medIconWell:SetShown(on)
	end
	button.chrome:SetShown(not on)
	Widgets.MedallionsProc(button)
end

local auras = setmetatable({}, { __mode = "k" })
local Burn

local function Track(button)
	if not next(auras) then
		ns.Callbacks.Register("EffectsLevelChanged", "IconButtonProcAura", function()
			for each in pairs(auras) do
				Widgets.MedallionsProc(each)
				if each.medFace then Burn(each) end
			end
		end)
	end
	auras[button] = true
end

local function ProcAura(button)
	local rows, columns, frames, seconds = Tokens.Flipbook("procAura")
	local pad = Widgets.Snap(button, (button.opts.size or Tokens.Size("actionButton")) * PROC_AURA_PAD)
	local aura = {}
	for i = 1, 2 do
		local t = button.medIconFrame:GetParent():CreateTexture(nil, "OVERLAY", nil, 3)
		t:SetTexture((Tokens.Texture("procAura")))
		t:SetVertexColor(Tokens.Color("giltLit"))
		t:SetBlendMode("ADD")
		t:SetPoint("TOPLEFT", button, "TOPLEFT", -pad, pad)
		t:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", pad, -pad)
		t:Hide()
		aura[i] = t
	end
	aura.still, aura.moving = aura[1], aura[2]
	aura.still:SetTexCoord(0, 1 / columns, 0, 1 / rows)
	aura.loop = aura.moving:CreateAnimationGroup()
	aura.loop:SetLooping("REPEAT")
	local flip = aura.loop:CreateAnimation("FlipBook")
	flip:SetFlipBookRows(rows)
	flip:SetFlipBookColumns(columns)
	flip:SetFlipBookFrames(frames)
	flip:SetDuration(seconds)
	Motion.TrackGroup(aura.loop, function() Widgets.MedallionsProc(button) end)
	Track(button)
	return aura
end

function Widgets.MedallionsProc(button)
	local lit = button.medRound and button.proc and button.medIconFrame and button.medIconFrame:IsShown()
	if lit and not button.medIconProc then button.medIconProc = ProcAura(button) end
	local aura = button.medIconProc
	if not aura then return end
	local moving = lit == true and (ns.Effects and ns.Effects.Allows("ambient") or not ns.Effects and Motion.Slides())
	aura.still:SetShown(lit == true and not moving)
	aura.moving:SetShown(moving)
	if not moving then
		aura.loop:Stop()
	elseif not aura.loop:IsPlaying() then
		aura.loop:Play()
	end
end

local function Moving()
	return ns.Effects and ns.Effects.Allows("ambient") or not ns.Effects and Motion.Slides()
end

local function Load(button, face, token)
	local rows, columns, frames, seconds = Tokens.Flipbook(token)
	local file = Tokens.Texture(token)
	face.still:SetTexture(file)
	face.moving:SetTexture(file)
	face.still:SetTexCoord(0, 1 / columns, 0, 1 / rows)
	face.flip:SetFlipBookRows(rows)
	face.flip:SetFlipBookColumns(columns)
	face.flip:SetFlipBookFrames(frames)
	face.flip:SetDuration(seconds)
	face.token, face.pad = token, nil
end

local function Pad(button, face)
	local span = select(5, Tokens.Flipbook(face.token)) or 1
	local pad = Widgets.Snap(button, (button.opts.size or Tokens.Size("actionButton")) * (1 - 2 * ROUND_INSET) * (span - 1) / 2)
	if face.pad == pad then return end
	face.pad = pad
	for _, t in ipairs({ face.still, face.moving }) do
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", button.icon, "TOPLEFT", -pad, pad)
		t:SetPoint("BOTTOMRIGHT", button.icon, "BOTTOMRIGHT", pad, -pad)
	end
end

function Burn(button)
	local face, token = button.medFace, button.medFaceToken
	local on = token ~= nil and button.medRound == true and button.medFaceShown ~= false
	local visible = on and button:IsVisible()
	if visible then
		if face.token ~= token then Load(button, face, token) end
		Pad(button, face)
	end
	on = on and face.token == token
	local moving = on and visible and Moving()
	face.cover:SetShown(on)
	face.still:SetShown(on and not moving)
	face.moving:SetShown(moving)
	if not moving then
		face.loop:Stop()
	elseif not face.loop:IsPlaying() then
		face.loop:Play()
	end
end

local function Face(button)
	local face = {}
	face.cover = button:CreateTexture(nil, "ARTWORK", nil, 5)
	face.cover:SetTexture((Tokens.Texture("dot")))
	face.cover:SetVertexColor(Tokens.Color("medSocket"))
	face.cover:SetAllPoints(button.icon)
	face.still = button:CreateTexture(nil, "ARTWORK", nil, 6)
	face.moving = button:CreateTexture(nil, "ARTWORK", nil, 6)
	for _, t in ipairs({ face.still, face.moving }) do
		t:SetBlendMode("ADD")
	end
	face.loop = face.moving:CreateAnimationGroup()
	face.loop:SetLooping("REPEAT")
	face.flip = face.loop:CreateAnimation("FlipBook")
	Motion.TrackGroup(face.loop, function() Burn(button) end)
	button:HookScript("OnShow", Burn)
	button:HookScript("OnHide", Burn)
	Track(button)
	return face
end

function Widgets.MedallionsFace(button, token, shown)
	button.medFaceToken, button.medFaceShown = token, shown
	if button.medFace then
		Burn(button)
	elseif token and button.medRound == true and shown ~= false then
		button.medFace = Face(button)
		button:Paint()
		Burn(button)
	end
end

function Widgets.MedallionsIcon(button, on, round)
	if not on and not button.medIconFrame then return end
	if not button.medIconShown then
		button.medIconShown = {}
		for _, region in ipairs({ button.well, button.bevelTop, button.bevelBottom }) do button.medIconShown[region] = region:IsShown() end
	end
	round = on and round == true
	button.medRound = round
	if button.procHalo then button.procHalo.holder:SetShown(not round) end
	Widgets.MedallionsFrame(button, on, nil, round)
	for region, shown in pairs(button.medIconShown) do region:SetShown(not on and shown) end
	Widgets.ShowSlice(button.innerLine, not on)
	local mask = Tokens.Texture(round and "dot" or on and "medSlotMask" or "iconMask")
	button.mask:SetTexture(mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	button.cooldown:SetSwipeTexture((Tokens.Texture(round and "dot" or "iconMask")))
	button.opts.iconInset = round and (button.opts.size or Tokens.Size("actionButton")) * ROUND_INSET or on and 3 or nil
	button.placedOffset = nil
	PlaceIcon(button)
	Widgets.MedallionsFace(button, button.medFaceToken, button.medFaceShown)
end

local function SetRealCooldown(self, real)
	if self.realCooldown ~= real then
		self.realCooldown = real
		self:StyleCooldown()
		self:Paint()
	end
end

function IconButton:SetCooldown(start, duration, gcd)
	if Widgets.IsSecret(start) or Widgets.IsSecret(duration) then
		Widgets.LogOnce("cooldown-secret", "IconButton refused a secret cooldown; pass a duration object to SetCooldownFromDuration")
		return false
	end
	self.cooldown:SetCooldown(start, duration)
	self.cooldownCleared = false
	SetRealCooldown(self, gcd ~= true)
	return true
end

function IconButton:SetCooldownFromDuration(durationObject, gcd)
	local cooldown = self.cooldown
	if type(cooldown.SetCooldownFromDurationObject) ~= "function" then
		Widgets.LogOnce("cooldown-object", "Cooldown:SetCooldownFromDurationObject is missing; the cooldown is not shown")
		return false
	end
	cooldown:SetCooldownFromDurationObject(durationObject)
	self.cooldownCleared = false
	SetRealCooldown(self, gcd ~= true)
	return true
end

function IconButton:ClearCooldown()
	self.cooldown:Clear()
	self.cooldownCleared = true
	SetRealCooldown(self, false)
end

function IconButton:ChargeCooldown()
	local charge = self.chargeCooldown
	if not charge then
		charge = CreateFrame("Cooldown", nil, self, "CooldownFrameTemplate")
		charge:SetAllPoints(self.icon)
		charge:SetDrawSwipe(false)
		charge:SetDrawEdge(true)
		charge:SetDrawBling(false)
		charge:SetHideCountdownNumbers(true)
		charge:SetFrameLevel(self.cooldown:GetFrameLevel() + 1)
		self.chargeCooldown = charge
		self:StyleCooldown()
	end
	return charge
end

function IconButton:SetChargeCooldownFromDuration(durationObject)
	local charge = self:ChargeCooldown()
	if type(charge.SetCooldownFromDurationObject) ~= "function" then
		Widgets.LogOnce("charge-object", "Cooldown:SetCooldownFromDurationObject is missing; charge recharges are not shown")
		return false
	end
	charge:SetCooldownFromDurationObject(durationObject)
	self.chargeCooldownCleared = false
	return true
end

function IconButton:ClearChargeCooldown()
	if self.chargeCooldown then
		self.chargeCooldown:Clear()
	end
	self.chargeCooldownCleared = true
end

function IconButton:SetProc(on)
	self.proc = on and true or false
	self.chrome:SetProc(self.proc)
	if self.proc and not self.procGlow then
		self.procGlow = Widgets.Glow(self, { kind = "proc", alpha = PROC_HALO_ALPHA })
		self.procGlow:SetColorRGB(Widgets.Rgba("giltLit"))
	end
	if self.procGlow then
		if self.proc then
			self.procGlow:Start()
		else
			self.procGlow:Stop()
		end
	end
	self:Paint()
end

function IconButton:SetUsable(on)
	self.usable = on and true or false
	self:Paint()
end

function IconButton:SetSelected(on)
	self.selected = on and true or false
	self:Paint()
end

function IconButton:SetHotkey(text)
	if type(text) == "string" and not Widgets.IsSecret(text) then
		text = text:upper()
	end
	Widgets.SetText(self.hotkey, text)
end

function IconButton:SetCount(text)
	Widgets.SetText(self.count, text)
end

function IconButton:Restyle()
	if Widgets.MayMove(self) then
		local size = self.opts.size or Tokens.Size("actionButton")
		Widgets.Size(self, size, size)
		self.placedOffset = nil
		PlaceIcon(self)
		local inset = Widgets.Snap(self, self.opts.readableCountdown and 2 or TEXT_INSET)
		self.hotkey:ClearAllPoints()
		self.hotkey:SetPoint("TOPRIGHT", self, "TOPRIGHT", -inset, -inset)
		self.count:ClearAllPoints()
		self.count:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -inset, inset)
		if self.countdown then
			self.countdown:ClearAllPoints()
			if self.opts.countdownCorner then
				self.countdown:SetPoint("TOPRIGHT", self, "TOPRIGHT", -Widgets.Snap(self, size * COUNTDOWN_CORNER_X), -Widgets.Snap(self, size * COUNTDOWN_CORNER_Y))
				self.countdown:SetJustifyH("RIGHT")
			else
				Widgets.Point(self.countdown, "CENTER", self.cooldown, "BOTTOM", 0, size * COUNTDOWN_RISE)
				self.countdown:SetJustifyH("CENTER")
			end
		end
		self.hoverGlow:Restyle()
		if self.procGlow then
			self.procGlow:Restyle()
		end
	end
	self:Paint()
end

function IconButton:FlashReady()
	if not self:IsVisible() then
		return
	end
	local effect = self.readyEffect
	if effect and effect(self) then
		return
	end
	if not Motion.Fades() then
		return
	end
	self.readyWash:SetAlpha(0)
	self.readyWash:Show()
	self.readyFlash:Stop()
	self.readyFade:SetDuration(Motion.FadeDuration(Tokens.Duration("castSheen")))
	self.readyFlash:Play()
end

local function WatchCooldown(button, cooldown)
	local function started()
		button.cooling = true
		button:Paint()
	end
	local function ended()
		if not button.cooling then return end
		button.cooling = false
		button:Paint()
	end
	local function done()
		ended()
		if button.realCooldown then
			button:FlashReady()
		end
	end
	cooldown:HookScript("OnShow", started)
	cooldown:HookScript("OnHide", ended)
	cooldown:HookScript("OnCooldownDone", done)
end

function Widgets.IconButton(parent, opts)
	opts = opts or {}
	local button = CreateFrame("Button", opts.name, parent or Scale.Root(), opts.template)
	for k, fn in pairs(IconButton) do
		button[k] = fn
	end
	button.opts = opts
	button.onClick = opts.onClick
	button.silent = opts.silent == true
	button.usable = true
	button.tint = { 1, 1, 1 }
	local size = opts.size or Tokens.Size("actionButton")
	button.chrome = Widgets.IconChrome(button, { size = size, shadow = true })
	local maskPath = Tokens.Texture("iconMask")
	local icon = button:CreateTexture(nil, "ARTWORK")
	if opts.crop ~= false then
		icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	end
	local mask = button:CreateMaskTexture()
	mask:SetTexture(maskPath, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(icon)
	icon:AddMaskTexture(mask)
	button.icon, button.mask = icon, mask
	local ready = button:CreateTexture(nil, "OVERLAY")
	ready:SetColorTexture(Tokens.Color("textHover"))
	ready:SetBlendMode("ADD")
	ready:SetAllPoints(icon)
	ready:AddMaskTexture(mask)
	ready:Hide()
	local flash = ready:CreateAnimationGroup()
	local fade = flash:CreateAnimation("Alpha")
	fade:SetFromAlpha(READY_ALPHA)
	fade:SetToAlpha(0)
	fade:SetDuration(Tokens.Duration("castSheen"))
	fade:SetSmoothing(Tokens.Smoothing.enter)
	flash:SetScript("OnFinished", function()
		ready:Hide()
	end)
	Motion.TrackGroup(flash)
	button.readyWash, button.readyFlash, button.readyFade = ready, flash, fade
	button.hoverGlow = Widgets.Glow(button, { kind = "selection", spread = HOVER_GLOW_SPREAD, alpha = HOVER_GLOW_ALPHA, core = HOVER_WASH })
	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints(icon)
	cooldown:SetSwipeTexture(maskPath)
	cooldown:SetSwipeColor(Widgets.Rgba("black", SWIPE_ALPHA))
	cooldown:SetDrawEdge(false)
	cooldown:SetDrawBling(false)
	cooldown:SetHideCountdownNumbers(opts.hideNumbers == true)
	local countdown = cooldown:GetCountdownFontString()
	if countdown then
		Widgets.StyleText(countdown, "number")
		Widgets.TextColor(countdown, "textEmphasis")
	end
	WatchCooldown(button, cooldown)
	button.cooldown, button.countdown = cooldown, countdown
	local overlay = CreateFrame("Frame", nil, button)
	overlay:SetAllPoints(button)
	overlay:SetFrameLevel(cooldown:GetFrameLevel() + OVERLAY_LEVEL)
	button.overlay = overlay
	button.hotkey = Widgets.Text(overlay, "number", "textEmphasis")
	button.count = Widgets.Text(overlay, "number", "textEmphasis")
	Widgets.HookPointer(button)
	if opts.icon then
		button:SetIcon(opts.icon)
	end
	if opts.tooltip and Widgets.AttachTooltip then
		Widgets.AttachTooltip(button, opts.tooltip)
	end
	button:Restyle()
	return Widgets.Track(button)
end
