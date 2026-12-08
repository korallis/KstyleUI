-- Totems.lua: the shaman's Spirit Poles, KstyleUI's own secure totem bar in place of Blizzard's MultiCastActionBarFrame: four element sockets in the game's bar order (earth, fire, water, air) drop the chosen totem from its multi-cast action slot, right click fans out that element's totems on a shallow arc between the crest's sockets and the cooldown row to choose one, one fan at a time (shift right click dismisses the totem), each fan choice wears its element's edge and tab, an open fan sits on a dark forged band rimmed in the element's colour, and each socket carries a crown spire that lights and burns down over the totem's life from the slot's own boolean and duration object, so Lua never reads a secret, and flickers through its last fifth at Full while the slot is readable; a chosen totem's icon rests at 82% until that totem is up, a fan unfolds from its socket over 0.12 s at Full and Calm, and with all four totems up the bezel catches the shaman's class colour, a halo under the crest and the glyphs over it as on the hawks' ring, and breathes at Full; Ghost Wolf and Call of the Elements (right click: Totemic Recall) ride as medals on the Medallions crest ring's shoulders, the lone Ghost Wolf stance bar hides, and a vehicle or override bar hides the bar as it hides Blizzard's. Under Frames the same pieces stand upright in a row at the stance bar's place beside the tray, sized as its buttons, the medals after the sockets and each fan a column rising from its socket above its spire, with no bezel; under Medallions without the crest Blizzard's bar stays.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Effects, L = K.Widgets, K.Tokens, K.Effects, K.L
local cos, sin, rad, deg, acos, sqrt, max, min = math.cos, math.sin, math.rad, math.deg, math.acos, math.sqrt, math.max, math.min
local IsSecret = Widgets.IsSecret
local Medals = ns.SlabMedals
local Known = Medals.Known

local Totems = {}
ns.Totems = Totems

local OWNER, LEARN = "ActionBars.Totems", "ActionBars.TotemsLearn"
local ELEMENTS = {
	{ slot = 2, name = "Earth", angle = 126, label = L["Earth totem"] },
	{ slot = 1, name = "Fire", angle = 102, label = L["Fire totem"] },
	{ slot = 3, name = "Water", angle = 78, label = L["Water totem"] },
	{ slot = 4, name = "Air", angle = 54, label = L["Air totem"] },
}
local CALL, RECALLS = 66842, { 36936, 437009 }
local SOCKET, RADIUS, SPIRE, SPIRE_LIFT, HALO = 26, 98, 34, 3, 1.5
local MEDAL, MEDAL_RADIUS, MEDAL_RISE, CALLED = Medals.SIZE, 84, 32, { 135, 45, 225, 315 }
local FAN, FAN_RADIUS, FAN_DROP, FAN_STEP, FAN_SPAN = 26, 330, 200, 5.2, 32
local FLARE_RISE, FLARE_FALL, IGNITE = 0.05, 0.4, 0.3
local UNFOLD, FIFTH, IDLE_ICON, RING_HALO = 0.12, 0.2, 0.82, 1.6
local ROW_GAP = 8
local BAND, LIFT, PAD, RIM, JOIN, EDGE = 19, 2, 22, 2, 1.5, 0.6
local OVERRIDDEN = "[vehicleui][overridebar] hide; show"

local OPEN = [[
	if button ~= "RightButton" or IsShiftKeyDown() then return nil end
	local open = control:IsShown()
	for i = 1, 4 do control:GetFrameRef("fan" .. i):Hide() end
	if not open then
		control:Show()
		control:RegisterAutoHide(1.5)
		control:AddToAutoHide(self)
	end
	return false
]]

local state = { sockets = {} }
Totems.state = state

local function Supported()
	local index = C_ActionBar ~= nil and type(C_ActionBar.GetMultiCastBarIndex) == "function" and C_ActionBar.GetMultiCastBarIndex()
	return type(index) == "number" and not IsSecret(index) and index > 0 and type(GetMultiCastTotemSpells) == "function"
		and type(GetTotemInfo) == "function" and type(SecureHandlerWrapScript) == "function" and type(SecureHandlerSetFrameRef) == "function"
		and type(RegisterStateDriver) == "function"
end

local function Spells(slot)
	local list = { GetMultiCastTotemSpells(slot) }
	for i = #list, 1, -1 do
		if IsSecret(list[i]) or type(list[i]) ~= "number" then table.remove(list, i) end
	end
	return list
end

local function Wolf()
	if type(GetShapeshiftFormInfo) ~= "function" then return nil end
	for i = 1, ns.NumForms() do
		local spell = select(4, GetShapeshiftFormInfo(i))
		if not IsSecret(spell) and type(spell) == "number" then return i, spell end
	end
end

local function Seat()
	local hub = ns.Slab.hub
	if ns.Slab.CrestShown() and not ns.Slab.CrestCanHide() and not ns.Slab.Flat() then return hub end
	local stance = K.HudStyle.Current() == "frames" and ns.bars.stance
	return stance and stance.holder or nil
end

local function Wanted()
	if not (state.enabled and ns.running and not ns.gamepad and ns.Config("totemBar") ~= false and ns.class == "SHAMAN" and Seat() and Supported()) then
		return false
	end
	for _, e in ipairs(ELEMENTS) do
		if #Spells(e.slot) > 0 then return true end
	end
	return false
end

local function Gate(frame, value)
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

local function Art(parent, layer, name, color, blend)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture((Tokens.Texture(name)))
	t:SetVertexColor(Tokens.Color(color))
	if blend then t:SetBlendMode(blend) end
	return t
end

local function Burning(parent, name, color)
	local parts = {}
	local fire = Medals.Mark({ lazy = true, add = function(part) parts[#parts + 1] = part return part end }, parent, name, 1, color)
	for _, t in ipairs({ fire, fire.still }) do
		t:SetVertexColor(Tokens.Color(color))
	end
	return fire, parts
end

local function Band(holder, anchor, path, outer, inner)
	local used = 0
	for k, layer in ipairs({ { 0, 2 * BAND, "medSocket" }, { BAND - RIM / 2, RIM, outer }, { RIM / 2 - BAND, RIM, inner } }) do
		local r, g, bl, alpha = Tokens.Color(layer[3])
		for i = 1, #path - 1 do
			local a, z, off = path[i], path[i + 1], layer[1]
			local ax, ay, zx, zy = a[1] + a[3] * off, a[2] + a[4] * off, z[1] + z[3] * off, z[2] + z[4] * off
			local len = sqrt((zx - ax) ^ 2 + (zy - ay) ^ 2)
			local ux, uy = (zx - ax) / len * JOIN, (zy - ay) / len * JOIN
			used = used + 1
			local line = holder.lines[used] or holder:CreateLine()
			holder.lines[used] = line
			line:SetDrawLayer(k == 1 and "BACKGROUND" or "BORDER")
			line:SetStartPoint("CENTER", anchor, ax - ux, ay - uy)
			line:SetEndPoint("CENTER", anchor, zx + ux, zy + uy)
			line:SetThickness(layer[2])
			line:SetColorTexture(r, g, bl, alpha)
			line:Show()
		end
	end
	for i = used + 1, #holder.lines do holder.lines[i]:Hide() end
end

local function Bar(parent, color, texture, blend)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetOrientation("VERTICAL")
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(1)
	bar:SetStatusBarTexture((Tokens.Texture(texture)))
	if blend then bar:GetStatusBarTexture():SetBlendMode(blend) end
	bar:SetStatusBarColor(Tokens.Color(color))
	return bar
end

local function Fade(target, from, to, duration, order)
	target.anim = target.anim or target:CreateAnimationGroup()
	local a = target.anim:CreateAnimation("Alpha")
	a:SetFromAlpha(from)
	a:SetToAlpha(to)
	a:SetDuration(duration)
	a:SetOrder(order or 1)
	a:SetSmoothing(ns.Slab.Ease(target.anim, from, to))
	return a
end

local function Spire(parent, e)
	local s = CreateFrame("Frame", nil, parent)
	local color, angle = "totem" .. e.name, e.angle
	s.angle = angle
	s.steel = s:CreateTexture(nil, "BACKGROUND")
	s.steel:SetTexture((Tokens.Texture("pipSpireSteel" .. angle)))
	s.steel:SetAllPoints(s)
	s.gate = CreateFrame("Frame", nil, s)
	s.gate:SetAllPoints(s)
	s.flicker = CreateFrame("Frame", nil, s.gate)
	s.flicker:SetAllPoints(s)
	s.flicker.anim = ns.Slab.Flicker(s.flicker)
	s.glow = Bar(s.flicker, color, "pipSpireGlow" .. angle, "ADD")
	s.glow:SetPoint("CENTER", s, "CENTER", 0, 0)
	s.lit = Bar(s.flicker, "black", "pipSpire" .. angle)
	s.lit:SetAllPoints(s)
	s.core = Bar(s.flicker, color, "pipSpireCore" .. angle, "ADD")
	s.core:SetAllPoints(s)
	local token = "auraPipSpire" .. e.name .. angle
	local clip = Medals.Clip(s.lit, SPIRE * (select(5, Tokens.Flipbook(token)) - 1) / 2)
	s.name, s.parts = e.name, {}
	s.fire = Medals.Aura({ lazy = true, add = function(part) s.parts[#s.parts + 1] = part return part end }, clip, token, 1)
	clip:HookScript("OnShow", function()
		for _, t in ipairs(s.parts) do
			if t:IsVisible() and not Widgets.Restricted(t) and not t:IsRectValid() then
				t:ClearAllPoints()
				t:SetPoint("CENTER", s, "CENTER", 0, 0)
			end
		end
	end)
	s.ignite = s.gate:CreateAnimationGroup()
	local scale = s.ignite:CreateAnimation("Scale")
	scale:SetScaleFrom(1, 0.1)
	scale:SetScaleTo(1, 1)
	scale:SetOrigin("BOTTOM", 0, 0)
	scale:SetDuration(IGNITE)
	scale:SetSmoothing("OUT")
	s.flareGate = CreateFrame("Frame", nil, s)
	s.flareGate:SetAllPoints(s)
	s.flareGate:SetFrameLevel(s.gate:GetFrameLevel() + 3)
	s.flare = CreateFrame("Frame", nil, s.flareGate)
	s.flare:SetAllPoints(s)
	s.flareArt = Art(s.flare, "ARTWORK", "pipSpireCore" .. angle, "totemCore", "ADD")
	s.flareArt:SetAllPoints(s.flare)
	Fade(s.flare, 0, 1, FLARE_RISE)
	Fade(s.flare, 1, 0, FLARE_FALL, 2)
	s.flare.anim:SetScript("OnFinished", function() s.flare:Hide() end)
	s.flare:Hide()
	s.rim = Art(s.gate, "OVERLAY", "medSlotChecked", color, "ADD")
	return s
end

local function Skin(s, angle)
	if s.angle == angle then return end
	s.angle = angle
	s.steel:SetTexture((Tokens.Texture("pipSpireSteel" .. angle)))
	s.flareArt:SetTexture((Tokens.Texture("pipSpireCore" .. angle)))
	s.fire.sheet = "auraPipSpire" .. s.name .. angle
	s.fire.token = s.fire.sheet
	for bar, art in pairs({ [s.glow] = "pipSpireGlow", [s.lit] = "pipSpire", [s.core] = "pipSpireCore" }) do
		bar:SetStatusBarTexture((Tokens.Texture(art .. angle)))
		if bar ~= s.lit then bar:GetStatusBarTexture():SetBlendMode("ADD") end
	end
end

local function Flicker(s, slot, have, start, duration)
	ns.Slab.Warn(s.flicker.anim, false)
	if IsSecret(have) or IsSecret(start) or IsSecret(duration) or have ~= true or type(duration) ~= "number" or duration <= 0
		or type(GetTime) ~= "function" or not Effects.Allows("flare") then
		s.fifth = nil
		return
	end
	local due = start + duration * (1 - FIFTH)
	if due <= GetTime() then
		s.fifth = nil
		ns.Slab.Warn(s.flicker.anim, true)
	elseif s.fifth ~= due and C_Timer and C_Timer.After then
		s.fifth = due
		C_Timer.After(due - GetTime(), function()
			if s.fifth ~= due then return end
			s.fifth = nil
			local up = GetTotemInfo(slot)
			if state.listening and not IsSecret(up) and up == true then ns.Slab.Warn(s.flicker.anim, true) end
		end)
	end
end

local function Rest(b)
	local have, id = b.have, b.active
	if not IsSecret(have) then
		local other = b.chosen and not IsSecret(id) and type(id) == "number" and id ~= b.chosen
		b.icon:SetAlpha(have == true and not other and 1 or IDLE_ICON)
	elseif b.icon.SetAlphaFromBoolean then
		b.icon:SetAlphaFromBoolean(have, 1, IDLE_ICON)
	end
end

local function Hush()
	for _, b in ipairs(state.sockets) do
		local s = b.spire
		s.flare.anim:Stop()
		s.flare:Hide()
		s.ignite:Stop()
	end
end

local Claimed = Medals.Ensemble(Hush)

local function PaintSpire(b, moving)
	local s, slot = b.spire, b.element.slot
	local have, _, start, duration, _, _, id = GetTotemInfo(slot)
	b.have, b.active = have, id
	Gate(s.gate, have)
	Medals.Settle(s.fire, IsSecret(have))
	Rest(b)
	Flicker(s, slot, have, start, duration)
	local object = type(GetTotemDuration) == "function" and GetTotemDuration(slot)
	for _, bar in ipairs({ s.lit, s.core, s.glow }) do
		if object and bar.SetTimerDuration then
			local direction = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1
			local interpolation = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0
			bar:SetTimerDuration(object, interpolation, direction)
		else
			bar:SetMinMaxValues(0, 1)
			bar:SetValue(1)
		end
	end
	s.flare.anim:Stop()
	s.flare:Hide()
	s.ignite:Stop()
	if moving and (IsSecret(have) or have == true) and Claimed() then
		Gate(s.flareGate, have)
		s.flare:Show()
		s.flare.anim:Play()
		s.ignite:Play()
	end
end

local function PaintSocket(b)
	local api, slot = C_ActionBar, b.slot
	local action = slot ~= nil and ns.SlotValid(slot) and api.HasAction(slot)
	local has = IsSecret(action) or action == true or action == 1
	b.hasAction = has
	if has then
		b:SetIcon(api.GetActionTexture(slot))
	else
		b:SetIcon(nil)
	end
	b.rune:SetShown(not has)
	local kind, id
	if has and type(GetActionInfo) == "function" then kind, id = GetActionInfo(slot) end
	local chosen = not IsSecret(kind) and kind == "spell" and not IsSecret(id) and id or nil
	if chosen ~= b.chosen then b.gcd = nil end
	b.chosen = chosen
	Rest(b)
	ns.Button.UpdateCooldown(b)
	ns.Button.UpdateUsable(b)
	for _, f in ipairs(b.fan.buttons) do
		f:SetSelected(chosen ~= nil and f:GetAttribute("spell") == chosen)
	end
end

local function PaintRing()
	local ring, breathe = state.ring, Effects.Allows("pulse")
	if not ring[5]:IsShown() then return ring.breath:Stop() end
	for i, b in ipairs(state.sockets) do
		Gate(ring[i], b.have)
		breathe = breathe and not IsSecret(b.have) and b.have == true
	end
	if breathe then
		if not ring.breath:IsPlaying() then ring.breath:Play() end
	else
		ring.breath:Stop()
	end
end

local function PaintMedals()
	local wolf = state.wolf
	local i = wolf and wolf.form
	if i then
		Gate(wolf.spirit, select(2, GetShapeshiftFormInfo(i)))
	end
end

local function SocketTooltip(tip, b)
	local _, id = GetActionInfo(b.slot)
	local name = b.hasAction and not IsSecret(id) and C_Spell and type(C_Spell.GetSpellName) == "function" and C_Spell.GetSpellName(id)
	tip:AddTitle(type(name) == "string" and name or b.element.label)
	tip:AddLine(L["Left click: drop this totem"])
	tip:AddLine(L["Right click: choose a totem \194\183 Shift right click: dismiss it"])
end

local function FanTooltip(tip, f)
	local id = f:GetAttribute("spell")
	local name = id ~= 0 and C_Spell and type(C_Spell.GetSpellName) == "function" and C_Spell.GetSpellName(id)
	tip:AddTitle(type(name) == "string" and name or L["No totem"])
end

local function Choice(fan, e, first)
	local f = Widgets.Slot(fan, { template = "SecureActionButtonTemplate", size = FAN, silent = true })
	f.kind = "totem"
	f:RegisterForClicks("AnyUp")
	f:SetAttribute("useOnKeyDown", false)
	f:SetAttribute("type", "multispell")
	SecureHandlerWrapScript(f, "OnClick", fan, [[ return nil, true ]], [[ control:Hide() ]])
	Widgets.AttachTooltip(f, FanTooltip, "ANCHOR_TOP")
	Fade(f, 0, 1, UNFOLD, 2)
	f.from, f.to = f.anim:CreateAnimation("Translation"), f.anim:CreateAnimation("Translation")
	f.from:SetDuration(0)
	f.to:SetOrder(2)
	f.to:SetDuration(UNFOLD)
	f.to:SetSmoothing("OUT")
	f.edge = Art(f, "OVERLAY", "medSlotChecked", "totem" .. e.name)
	f.edge:SetAllPoints(f)
	f.edge:SetAlpha(EDGE)
	f.tab = Art(f, "OVERLAY", "dot", "totem" .. e.name)
	f.tab:SetPoint("TOP", f, "BOTTOM", 0, -1)
	if first then
		f.rune = Art(f.overlay, "OVERLAY", "totemRune" .. e.name, "totem" .. e.name)
		f.rune:SetAllPoints(f.icon)
	end
	return ns.Socket.Decorate(f)
end

local function Unfold(fan)
	if Effects.Allows("flare") then
		for _, f in ipairs(fan.buttons) do f.anim:Play() end
	end
end

local function Socket(header, i, e)
	local b = Widgets.Slot(header, { name = "KstyleUI_TotemSlot" .. i, template = "SecureActionButtonTemplate", size = SOCKET, silent = true })
	b.kind, b.element = "totem", e
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b:SetAttribute("*type2", "destroytotem")
	b:SetAttribute("totem-slot", e.slot)
	b.rune = Art(b.overlay, "OVERLAY", "totemRune" .. e.name, "totem" .. e.name)
	b.rune:SetAllPoints(b.icon)
	b.rune:SetAlpha(0.55)
	b.tab = Art(b, "OVERLAY", "dot", "totem" .. e.name)
	b.fan = CreateFrame("Frame", nil, header, "SecureHandlerBaseTemplate")
	b.fan:SetFrameStrata("HIGH")
	b.fan:Hide()
	b.fan.buttons, b.fan.lines = {}, {}
	b.fan:HookScript("OnShow", Unfold)
	SecureHandlerWrapScript(b, "OnClick", b.fan, OPEN)
	b.spire = Spire(header, e)
	Widgets.AttachTooltip(b, SocketTooltip, "ANCHOR_TOP")
	return ns.Socket.Decorate(b)
end

local function Medal(header, name, tooltip)
	local m = CreateFrame("Button", name, header, "SecureActionButtonTemplate")
	m:RegisterForClicks("AnyUp")
	m:SetAttribute("useOnKeyDown", false)
	m.shade = Art(m, "BACKGROUND", "glow", "black")
	m.shade:SetAlpha(0.7)
	local hover = Art(m, "HIGHLIGHT", "glow", "white", "ADD")
	hover:SetAllPoints(m)
	hover:SetAlpha(0.35)
	Widgets.AttachTooltip(m, tooltip, "ANCHOR_TOP")
	return m
end

local function CallTooltip(tip)
	tip:AddTitle(L["Call of the Elements"])
	tip:AddLine(L["Left click: Call of the Elements \194\183 Right click: Totemic Recall"])
end

local function WolfTooltip(tip, m)
	local name = C_Spell and type(C_Spell.GetSpellName) == "function" and C_Spell.GetSpellName(m:GetAttribute("spell"))
	tip:AddTitle(type(name) == "string" and name or "")
end

local function Build()
	local header = CreateFrame("Frame", "KstyleUI_Totems", ns.Slab.Gate(), "SecureHandlerBaseTemplate")
	header:SetFrameStrata("MEDIUM")
	header:Hide()
	state.header = header
	for i, e in ipairs(ELEMENTS) do
		state.sockets[i] = Socket(header, i, e)
	end
	for _, a in ipairs(state.sockets) do
		for i, b in ipairs(state.sockets) do SecureHandlerSetFrameRef(a.fan, "fan" .. i, b.fan) end
	end
	local ring, parent = {}, header
	for i = 1, 5 do
		parent = CreateFrame("Frame", nil, parent)
		parent:SetAllPoints(header)
		if i == 1 then parent:SetFrameStrata(ns.Slab.STRATA) end
		ring[i] = parent
	end
	ring.halo = Art(parent, "BACKGROUND", "glow", "white", "ADD")
	ring.halo:SetPoint("CENTER", header, "CENTER", 0, 0)
	ring.glyphs = CreateFrame("Frame", nil, parent)
	ring.glyphs:SetAllPoints(header)
	ring.art = Art(ring.glyphs, "ARTWORK", "crestBezelGlyphs", "white", "ADD")
	ring.art:SetAllPoints(header)
	Fade(parent, 1, ns.SlabEffects.CAP_LOW, ns.SlabEffects.CAP_BREATH):SetSmoothing("IN_OUT")
	ring.breath = parent.anim
	ring.breath:SetLooping("BOUNCE")
	state.ring = ring
	state.call = Medal(header, "KstyleUI_TotemCall", CallTooltip)
	state.call:SetAttribute("spell", CALL)
	state.call.runes, state.call.marks = {}, {}
	for i, e in ipairs(ELEMENTS) do
		state.call.runes[i], state.call.marks[i] = Burning(state.call, "totemRune" .. e.name, "totem" .. e.name)
	end
	local wolf = Medal(header, "KstyleUI_TotemWolf", WolfTooltip)
	wolf.figure, wolf.marks = Burning(wolf, "figureWolf", "white")
	wolf:SetAttribute("type", "spell")
	wolf.spirit = CreateFrame("Frame", nil, wolf)
	wolf.spirit:SetAllPoints(wolf)
	Art(wolf.spirit, "OVERLAY", "ring", "totemSpirit", "ADD"):SetAllPoints(wolf.spirit)
	wolf.spirit:Hide()
	state.wolf = wolf
end

local function Fill()
	local base = (C_ActionBar.GetMultiCastBarIndex() - 1) * ns.BUTTONS_PER_PAGE
	for _, b in ipairs(state.sockets) do
		local e, fan = b.element, b.fan
		local spells = Spells(e.slot)
		b.slot, b.known = base + e.slot, #spells > 0
		b:SetAttribute("type", "action")
		b:SetAttribute("action", b.slot)
		local count = #spells + 1
		fan.count = count
		for n = #fan.buttons + 1, count do fan.buttons[n] = Choice(fan, e, n == 1) end
		local step = min(FAN_STEP, FAN_SPAN / max(1, count - 1))
		local half = (count - 1) * step / 2
		local aim = deg(acos(RADIUS * cos(rad(e.angle)) / FAN_RADIUS))
		local centre = max(90 - FAN_SPAN / 2 + half, min(90 + FAN_SPAN / 2 - half, aim))
		for n, f in ipairs(fan.buttons) do
			local spell = n == 1 and 0 or spells[n - 1]
			f:SetAttribute("action", b.slot)
			f:SetAttribute("spell", spell)
			f:SetIcon(spell and spell ~= 0 and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell) or nil)
			f.angle = centre + half - (n - 1) * step
			f:SetShown(n <= count)
		end
	end
	local call, recall = Known({ CALL }), Known(RECALLS)
	state.call:SetAttribute("*type1", call and "spell")
	state.call:SetAttribute("*type2", recall and "spell")
	state.call:SetAttribute("*spell2", recall)
	state.call.known = call or recall
	local form, spell = Wolf()
	state.wolf.form = form
	if state.call.known then
		for _, fire in ipairs(state.call.runes) do Medals.Load(fire) end
	end
	if form then
		Medals.Load(state.wolf.figure)
	end
	state.wolf:SetAttribute("spell", spell)
end

local function Put(frame, anchor, x, y, size)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", anchor, "CENTER", Widgets.Snap(frame, x), Widgets.Snap(frame, y))
	if size then Widgets.Size(frame, size, size) end
end

local function Place()
	local header, seat, hub = state.header, Seat(), ns.Slab.hub
	local crest = seat == hub
	state.crest = crest
	local own = header:GetParent():GetEffectiveScale()
	header:SetScale(own > 0 and seat:GetEffectiveScale() / own * (crest and 1 or ns.bars.stance.buttons[1].opts.size / SOCKET) or 1)
	local half, pitch, w, h = SOCKET / 2, SOCKET + ROW_GAP, 4 * (SOCKET + ROW_GAP) + 2 * MEDAL + 2 * ROW_GAP, SOCKET + SPIRE_LIFT + SPIRE
	if crest then
		if not Widgets.CoverOnce(header, hub) then
			ns.LogOnce("totemCover", "The crest has no readable place yet; Blizzard's totem bar stays until it has one")
			return false
		end
	else
		header:ClearAllPoints()
		header:SetPoint("BOTTOMLEFT", seat, "BOTTOMLEFT", 0, 0)
		header:SetSize(w, h)
	end
	local anchor, step, rise = header, FAN + ROW_GAP / 2, half + SPIRE_LIFT + SPIRE + ROW_GAP
	for i, b in ipairs(state.sockets) do
		b:SetShown(b.known)
		b.spire:SetShown(b.known)
		local angle = crest and b.element.angle or 90
		local x, y = RADIUS * cos(rad(angle)), RADIUS * sin(rad(angle))
		if not crest then x, y = half + (i - 1) * pitch - w / 2, half - h / 2 end
		Put(b, anchor, x, y, SOCKET)
		b:Restyle()
		ns.Slab.Dress(b)
		Skin(b.spire, angle)
		local reach, size = half + SPIRE_LIFT + SPIRE / 2, Widgets.Snap(b.spire, SPIRE)
		b.spire:SetSize(size, size)
		b.spire.glow:SetSize(size * HALO, size * HALO)
		for _, t in ipairs(b.spire.parts) do Put(t, b.spire, 0, 0, size * t.units) end
		if b.known then Medals.Load(b.spire.fire) end
		Put(b.spire, anchor, x + reach * cos(rad(angle)), y + reach * sin(rad(angle)))
		b.spire.rim:ClearAllPoints()
		b.spire.rim:SetAllPoints(b)
		b.tab:ClearAllPoints()
		b.tab:SetPoint("TOP", b, "BOTTOM", 0, -1)
		Widgets.Size(b.tab, SOCKET * 0.6, 3)
		if crest then
			Put(b.fan, header, 0, FAN_RADIUS - FAN_DROP - FAN)
			Widgets.Size(b.fan, 2 * FAN_RADIUS * sin(rad(FAN_SPAN / 2)) + 2 * FAN, 3 * FAN)
		else
			Put(b.fan, header, x, y + rise + b.fan.count * step / 2)
			Widgets.Size(b.fan, FAN, b.fan.count * step)
		end
		for n, f in ipairs(b.fan.buttons) do
			local fx, fy = FAN_RADIUS * cos(rad(f.angle)), FAN_RADIUS * sin(rad(f.angle)) - FAN_DROP
			if not crest then fx, fy = x, y + rise + (n - 0.5) * step end
			f.from:SetOffset(x - fx, y - fy)
			f.to:SetOffset(fx - x, fy - y)
			Put(f, anchor, fx, fy, FAN)
			f:Restyle()
			ns.Slab.Dress(f)
			Widgets.Size(f.tab, FAN * 0.6, 3)
		end
		local count, colour, path = b.fan.count, "totem" .. b.element.name, {}
		if crest then
			local from, to = b.fan.buttons[1].angle + deg(PAD / FAN_RADIUS), b.fan.buttons[count].angle - deg(PAD / FAN_RADIUS)
			for k = 0, count do
				local a = rad(from + (to - from) * k / count)
				path[k + 1] = { (FAN_RADIUS + LIFT) * cos(a), (FAN_RADIUS + LIFT) * sin(a) - FAN_DROP, cos(a), sin(a) }
			end
		else
			path = { { x, y + rise + step / 2 - BAND + LIFT, 1, 0 }, { x, y + rise + (count - 0.5) * step + BAND + LIFT, 1, 0 } }
		end
		Band(b.fan, anchor, path, colour, crest and "medSocketLip" or colour)
	end
	state.ring[5]:SetShown(crest)
	if crest then
		for i = 1, 5 do state.ring[i]:SetFrameLevel(max(0, hub:GetFrameLevel() - 1)) end
		state.ring.glyphs:SetFrameLevel(hub:GetFrameLevel() + 1)
		Widgets.Size(state.ring.halo, ns.Slab.RING * RING_HALO, ns.Slab.RING * RING_HALO)
	end
	local c = K.Theme.Palette("SHAMAN")
	for _, t in ipairs(c and { state.ring.halo, state.ring.art } or {}) do t:SetVertexColor(c.r, c.g, c.b) end
	state.call:SetShown(state.call.known ~= nil)
	state.wolf:SetShown(state.wolf.form ~= nil)
	for side, m in pairs({ [-1] = state.wolf, [1] = state.call }) do
		local mx, my = side * MEDAL_RADIUS * cos(rad(MEDAL_RISE)), MEDAL_RADIUS * sin(rad(MEDAL_RISE))
		if not crest then mx, my = w / 2 - half - (side < 0 and MEDAL + ROW_GAP or 0), half - h / 2 end
		Put(m, anchor, mx, my, MEDAL)
		Widgets.Size(m.shade, MEDAL * 1.9, MEDAL * 1.9)
		m.shade:SetPoint("CENTER", m, "CENTER", 0, 0)
	end
	for i, parts in ipairs(state.call.marks) do
		for _, t in ipairs(parts) do
			Put(t, state.call, MEDAL * 0.34 * cos(rad(CALLED[i])), MEDAL * 0.34 * sin(rad(CALLED[i])), MEDAL * 0.46 * t.units)
		end
	end
	for _, t in ipairs(state.wolf.marks) do
		Put(t, state.wolf, 0, 0, MEDAL * t.units)
	end
	return true
end

local function Hotkeys()
	for i, b in ipairs(state.sockets) do
		b:SetHotkey(Widgets.ShortKey(ns.FirstKey("CLICK KstyleUI_TotemSlot" .. i .. ":LeftButton")))
	end
end

local function OnTotem(_, slot)
	local moving = Effects.Allows("flare")
	for _, b in ipairs(state.sockets) do
		if IsSecret(slot) or b.element.slot == slot then
			PaintSpire(b, moving)
		end
	end
	PaintRing()
end

local function OnSlot(_, slot)
	for _, b in ipairs(state.sockets) do
		if IsSecret(slot) or slot == nil or slot == 0 or b.slot == slot then
			PaintSocket(b)
		end
	end
end

local function OnCooldown(event)
	for _, b in ipairs(state.sockets) do
		ns.Button.UpdateCooldown(b, event == "SPELL_UPDATE_COOLDOWN")
	end
end

local function OnUsable()
	for _, b in ipairs(state.sockets) do
		ns.Button.UpdateUsable(b)
	end
end

local function OnReadable()
	for _, b in ipairs(state.sockets) do
		local have = GetTotemInfo(b.element.slot)
		Gate(b.spire.gate, have)
		Medals.Settle(b.spire.fire, IsSecret(have))
	end
end

local function OnMotion()
	local restless = Seat() ~= ns.Slab.hub
	for _, b in ipairs(state.sockets) do
		PaintSpire(b, false)
		Medals.Burn(b.spire.fire, restless)
	end
	PaintRing()
	for _, fire in ipairs(state.call.runes) do Medals.Burn(fire, restless) end
	Medals.Burn(state.wolf.figure, restless)
end

local function Listen(on)
	if on == state.listening then return end
	local Events = K.Events
	Events.UnregisterAll(OWNER)
	K.Callbacks.Unregister("EffectsLevelChanged", OWNER)
	state.listening = on
	if not on then return end
	K.Callbacks.Register("EffectsLevelChanged", OWNER, OnMotion)
	Events.Register(OWNER, "PLAYER_TOTEM_UPDATE", OnTotem)
	for _, event in ipairs({ "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		Events.Register(OWNER, event, OnReadable)
	end
	Events.Register(OWNER, "ACTIONBAR_SLOT_CHANGED", OnSlot)
	Events.Register(OWNER, "ACTIONBAR_UPDATE_COOLDOWN", OnCooldown)
	Events.Register(OWNER, "SPELL_UPDATE_COOLDOWN", OnCooldown)
	Events.Register(OWNER, "ACTIONBAR_UPDATE_USABLE", OnUsable)
	for _, event in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_USABLE" }) do
		Events.Register(OWNER, event, PaintMedals)
	end
	Events.Register(OWNER, "UPDATE_BINDINGS", Hotkeys)
end

local function Blizzard(on)
	if on == (state.hidBlizzard == true) then
		return
	end
	if on then
		state.hidBlizzard = true
		K.Safe.HideBlizzard(MultiCastActionBarFrame)
	else
		K.Safe.RestoreBlizzard(MultiCastActionBarFrame)
		state.hidBlizzard = false
	end
end

local function Detach()
	state.header:ClearAllPoints()
	for _, b in ipairs(state.sockets) do
		b:ClearAllPoints()
		b.spire:ClearAllPoints()
		b.fan:ClearAllPoints()
		for _, f in ipairs(b.fan.buttons) do f:ClearAllPoints() end
	end
	state.wolf:ClearAllPoints()
	state.call:ClearAllPoints()
	state.crest = false
end

local function Conceal()
	local header = state.header
	if not header then
		return
	end
	UnregisterStateDriver(header, "visibility")
	header:Hide()
	for _, b in ipairs(state.sockets) do
		b.fan:Hide()
		b:SetAttribute("type", nil)
	end
	state.call:SetAttribute("*type1", nil)
	state.call:SetAttribute("*type2", nil)
	Detach()
end

local function Retire()
	K.Call(Conceal)
	Listen(false)
end

local function Apply()
	state.pending = false
	local on, was = Wanted(), state.shown
	if on then
		if not state.header then Build() end
		state.header:SetAlpha(1)
		Fill()
		on = Place()
	end
	state.shown = on
	if not on then
		Retire()
	else
		RegisterStateDriver(state.header, "visibility", OVERRIDDEN)
		Listen(true)
		Hotkeys()
		for _, b in ipairs(state.sockets) do PaintSocket(b) end
		OnMotion()
		PaintMedals()
	end
	Blizzard(on)
	ns.SlabTrackers.Update()
	if on ~= (was == true) and ns.bars.stance then
		ns.bars.stance:Apply()
	end
end

local function GiveBack()
	state.shown = false
	K.Call(Retire)
	Blizzard(false)
end

local function Settle()
	if not K.Call(Apply) and not state.shown then
		GiveBack()
	end
end

function Totems.OnCrest()
	return state.crest == true
end

function Totems.Update()
	if InCombatLockdown() and state.shown and not Wanted() then
		state.header:SetAlpha(0)
		Listen(false)
	end
	if state.pending then return end
	state.pending = true
	K.Combat.Queue(Settle)
end

local function OnSetting(_, module, key)
	if module == "ActionBars" and key == "totemBar" then Totems.Update() end
end

function Totems.SetEnabled(on)
	state.enabled = on
	if ns.class ~= "SHAMAN" then return end
	K.Events.UnregisterAll(LEARN)
	if on then
		K.Callbacks.Register("SettingChanged", OWNER, OnSetting)
		for _, event in ipairs({ "UPDATE_MULTI_CAST_ACTIONBAR", "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORMS", "PLAYER_ENTERING_WORLD" }) do
			K.Events.Register(LEARN, event, Totems.Update)
		end
	else
		K.Callbacks.Unregister("SettingChanged", OWNER)
	end
	if on then
		Totems.Update()
	elseif not K.Call(Totems.Update) then
		K.Combat.Queue(GiveBack)
	end
end

_G["BINDING_NAME_CLICK KstyleUI_TotemSlot1:LeftButton"] = L["Earth totem"]
_G["BINDING_NAME_CLICK KstyleUI_TotemSlot2:LeftButton"] = L["Fire totem"]
_G["BINDING_NAME_CLICK KstyleUI_TotemSlot3:LeftButton"] = L["Water totem"]
_G["BINDING_NAME_CLICK KstyleUI_TotemSlot4:LeftButton"] = L["Air totem"]
_G["BINDING_NAME_CLICK KstyleUI_TotemCall:LeftButton"] = L["Call of the Elements"]
_G["BINDING_NAME_CLICK KstyleUI_TotemCall:RightButton"] = L["Totemic Recall"]
