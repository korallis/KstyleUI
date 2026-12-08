-- SlabPower.lua: the Medallions crest's power readout (ActionBars.crestPower, off by default): the player's power as an outlined number in the crest's middle, dropped 5 hub units, or further where the text floor grows it at a small crest scale or a small Centrepiece size shrinks the glass, so its cap top (0.7 of the font) stays a hub unit and a pixel under the lowest bright row of the shown glass's baked key glint (0.066 of the glass over its centre: the orb piece's at its own scale, else the stand-in's), worked out only while the number shows, lifted halfway to the emphasis ink when the power colour is dark, and a thin gauge on the bezel's dark band, a status bar in the engine's Radial render mode over the crestGauge ring whose 80 degree gap sits at the foot, fed UnitPower raw so a secret value passes to SetValue, SetText and SetFormattedText unchanged, with a stand-in glass body while no orb piece shows; built when first switched on and listening only while the crest is visible.
local _, ns = ...

local K = KstyleUI
local Tokens, Widgets, Effects = K.Tokens, K.Widgets, K.Effects
local IsSecret = Widgets.IsSecret

local Power = {}
ns.SlabPower = Power

local OWNER = "ActionBars.SlabPower"
local GAUGE, BODY, GLASS, NUMBER, NUMBER_DROP = 148, 120, 119, 26, 5
local DISC = 150
local GLINT, CAP = 0.066, 0.7
local GAP = 40 / 360
local PERCENT, WHOLE, SHORT = "%.0f", "%d", 1000
local LIFT_BELOW, LIFT = 0.19, 0.5
local SHOWS = { both = true, number = true, line = true }
local NUMBERS = { auto = true, value = true, percent = true }
local state = { enabled = false, shown = false, listening = false }
Power.state = state

local function Curve(top)
	local util = C_CurveUtil
	if not (util and type(util.CreateCurve) == "function" and type(UnitPowerPercent) == "function") then
		return nil
	end
	local curve = util.CreateCurve()
	curve:AddPoint(0, 0)
	curve:AddPoint(1, top)
	return curve
end

local function Curves()
	if state.curved == nil then
		state.hundred, state.unit = Curve(100), Curve(1)
		state.curved = state.hundred ~= nil
		if not state.curved then
			K.DevTest.Log("ActionBars", "C_CurveUtil.CreateCurve or UnitPowerPercent is missing; the crest's power number shows the value")
		end
	end
	return state.curved
end

local function Interpolation(moving)
	local modes = Enum and Enum.StatusBarInterpolation or {}
	return moving and (modes.ExponentialEaseOut or 1) or (modes.Immediate or 0)
end

local function Art(parent, layer, sublevel, token, units, blend, anchor)
	local t = parent:CreateTexture(nil, layer, nil, sublevel)
	t:SetTexture((Tokens.Texture(token)))
	if blend then
		t:SetBlendMode(blend)
	end
	Widgets.Size(t, units, units)
	Widgets.Point(t, "CENTER", anchor or parent, "CENTER", 0, 0)
	return t
end

local function Reanchor(frame)
	Widgets.Reanchor(frame)
end

local function Gaps(fill)
	return type(fill.SetRadialProgressBarStartOffset) == "function" and type(fill.SetRadialProgressBarEndOffset) == "function"
		and type(fill.SetRadialProgressBarReverse) == "function"
end

local function Radial(bar)
	local modes = Enum and Enum.StatusBarRenderMode
	local fill = bar:GetStatusBarTexture()
	return modes ~= nil and modes.Radial ~= nil and type(bar.SetRenderMode) == "function" and fill ~= nil and Gaps(fill)
end

local function Gap(fill)
	fill:SetRadialProgressBarStartOffset(GAP)
	fill:SetRadialProgressBarEndOffset(GAP)
	fill:SetRadialProgressBarReverse(false)
end

local function BuildGauge(hub)
	local path = (Tokens.Texture("crestGauge"))
	local bar = CreateFrame("StatusBar", nil, hub)
	Widgets.Size(bar, GAUGE, GAUGE)
	Widgets.Point(bar, "CENTER", hub, "CENTER", 0, 0)
	bar:SetStatusBarTexture(path)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	state.track = Art(bar, "BACKGROUND", 0, "crestGauge", GAUGE, nil, hub)
	Widgets.Tint(state.track, "medSocketLip")
	bar:GetStatusBarTexture():SetDrawLayer("ARTWORK", 0)
	if Radial(bar) then
		bar:SetRenderMode(Enum.StatusBarRenderMode.Radial)
		Gap(bar:GetStatusBarTexture())
		state.fill, state.radial = bar:GetStatusBarTexture(), true
	else
		bar:GetStatusBarTexture():SetAlpha(0)
		local fill = Art(bar, "ARTWORK", 1, "crestGauge", GAUGE, nil, hub)
		if type(fill.SetRadialProgressBarPercent) == "function" and Gaps(fill) and Curves() then
			Gap(fill)
			fill:SetRadialProgressBarPercent(0)
			state.fill = fill
		else
			fill:Hide()
			K.DevTest.Log("ActionBars", "the status bar's Radial render mode is missing; the crest's power readout draws its number only")
		end
	end
	bar:Hide()
	bar:HookScript("OnShow", Reanchor)
	state.bar = bar
end

local function BuildBody(hub)
	local body = CreateFrame("Frame", nil, hub)
	body:SetAllPoints(hub)
	local well = Art(body, "BACKGROUND", -1, "dot", BODY)
	Widgets.Tint(well, "black")
	local glass = Art(body, "BORDER", -1, "glassOrb", GLASS)
	Widgets.Tint(glass, "white")
	local sheen = Art(body, "OVERLAY", 0, "glassSheen", GLASS, "ADD")
	Widgets.Tint(sheen, "white")
	body:Hide()
	body:HookScript("OnShow", Reanchor)
	state.body = body
end

local function BuildFlat(hub)
	local flat = CreateFrame("Frame", nil, hub)
	flat:SetAllPoints(hub)
	local disc = Art(flat, "BACKGROUND", -1, "dot", DISC)
	Widgets.Tint(disc, "black")
	state.edge = Art(flat, "BORDER", 0, "crestGauge", GAUGE)
	flat:Hide()
	flat:HookScript("OnShow", Reanchor)
	state.flat = flat
end

local function Build(hub)
	BuildGauge(hub)
	BuildBody(hub)
	local text = Widgets.FontString(hub.badge, "OVERLAY")
	text:SetJustifyH("CENTER")
	text:Hide()
	state.text, state.hub = text, hub
	Power.Size()
end

local function Glass()
	local piece = ns.SlabOrb.Showing() and ns.SlabOrb.piece
	local light = piece and piece.light
	if type(light) ~= "number" then
		return GLASS
	end
	local own, hub = piece:GetEffectiveScale(), state.hub:GetEffectiveScale()
	if IsSecret(own) or IsSecret(hub) or type(own) ~= "number" or type(hub) ~= "number" or own <= 0 or hub <= 0 then
		return GLASS
	end
	return light * own / hub
end

local function Hang()
	if not (state.shown and state.number) then
		state.drop = nil
		return
	end
	local text = state.text
	local _, height = text:GetFont()
	local f = Widgets.ScaleFactor(text)
	if type(height) ~= "number" or type(f) ~= "number" or f <= 0 then
		height, f = NUMBER, 1
	end
	local drop = state.flat and state.flat:IsShown() and 0 or math.max(NUMBER_DROP, CAP * height / 2 + 1 + K.Scale.Pixel(1) / f - GLINT * Glass())
	if drop ~= state.drop then
		state.drop = drop
		Widgets.Point(text, "CENTER", state.hub, "CENTER", 0, -drop)
	end
end

function Power.Size()
	local text = state.text
	if not text then
		return
	end
	local path = Tokens.Font("number")
	Widgets.ApplyFont(text, path, NUMBER * K.Theme.FontScale(), "OUTLINE")
	state.drop = nil
	Hang()
	local moving = Effects.Allows("flare")
	local ease = Interpolation(moving)
	local snap = not moving and state.ease ~= nil and ease ~= state.ease
	state.ease = ease
	if snap and state.listening and state.line and state.radial then
		state.bar:SetValue(UnitPower("player", state.kind), ease)
	end
end

local function Paint()
	local r, g, b
	if state.token ~= nil then
		r, g, b = ns.SlabGlyphs.PowerRGB(state.token)
	else
		r, g, b = Tokens.Color("medSocketLip")
	end
	if state.fill then
		state.fill:SetVertexColor(r, g, b, 1)
	end
	if state.edge then
		state.edge:SetVertexColor(ns.Slab.ClassRGB())
	end
	local luminance = Widgets.InkLuminance(r, g, b)
	if luminance and luminance < LIFT_BELOW then
		local er, eg, eb = Tokens.Color("textEmphasis")
		r, g, b = Widgets.Mix(r, g, b, 1, er, eg, eb, 1, LIFT)
	end
	state.text:SetTextColor(r, g, b, 1)
end

local function Retype()
	local kind, token
	if type(UnitPowerType) == "function" then
		kind, token = UnitPowerType("player")
	end
	if IsSecret(kind) or IsSecret(token) or type(kind) ~= "number" then
		return
	end
	state.kind, state.token = kind, type(token) == "string" and token or nil
end

local function Feed(event, _, token)
	if event == "UNIT_POWER_FREQUENT" and state.token and not IsSecret(token) and token ~= state.token then
		return
	end
	local kind = state.kind
	if state.line and state.fill then
		if state.radial then
			local bar = state.bar
			if event ~= "UNIT_POWER_FREQUENT" then
				bar:SetMinMaxValues(0, UnitPowerMax("player", kind))
			end
			bar:SetValue(UnitPower("player", kind), event and state.ease or Interpolation(false))
		else
			state.fill:SetRadialProgressBarPercent(UnitPowerPercent("player", kind, false, state.unit))
		end
	end
	if state.number then
		if state.percent then
			state.text:SetFormattedText(PERCENT, Widgets.WholePercent(UnitPowerPercent("player", kind, false, state.hundred)))
		else
			local value = UnitPower("player", kind)
			if issecretvalue and not issecretvalue(value) and type(value) == "number" and value >= 0 and value < SHORT then
				state.text:SetFormattedText(WHOLE, value)
			else
				state.text:SetText(Widgets.ShortNumber(value))
			end
		end
	end
end

local function Redisplay()
	Retype()
	Power.Lay()
	Feed("UNIT_DISPLAYPOWER")
end

local function Listen(on)
	if on == state.listening then
		return false
	end
	state.listening = on
	if not on then
		K.Events.UnregisterAll(OWNER)
		return false
	end
	K.Events.RegisterUnit(OWNER, "UNIT_POWER_FREQUENT", Feed, "player")
	K.Events.RegisterUnit(OWNER, "UNIT_MAXPOWER", Feed, "player")
	K.Events.RegisterUnit(OWNER, "UNIT_DISPLAYPOWER", Redisplay, "player")
	return true
end

local function Shows()
	local shows = K.Store.Defaults("Crest") and K.Store.Module("Crest").powerShows
	return SHOWS[shows] and shows or "both"
end

local function Number()
	local number = K.Store.Defaults("Crest") and K.Store.Module("Crest").powerNumber
	return NUMBERS[number] and number or "auto"
end

local function Body()
	return not ns.Slab.Flat() and not ns.SlabOrb.Showing()
end

function Power.Lay()
	local hub = state.hub
	if not (hub and state.shown) then
		return
	end
	local flat = ns.Slab.Flat()
	if flat and not state.flat then
		BuildFlat(hub)
	end
	local shows, number = Shows(), Number()
	local gauge = state.fill ~= nil
	state.line = gauge and shows ~= "number"
	state.number = shows ~= "line" or not gauge
	state.percent = (number == "percent" or number == "auto" and state.token == "MANA") and Curves()
	local level = hub:GetFrameLevel() + 1
	state.bar:SetFrameLevel(level)
	state.body:SetFrameLevel(level)
	Paint()
	state.bar:SetShown(state.line)
	state.text:SetShown(state.number)
	state.body:SetShown(Body())
	if state.flat then
		state.flat:SetFrameLevel(hub:GetFrameLevel())
		state.flat:SetShown(flat)
		state.edge:SetShown(not state.line)
	end
	Hang()
end

local function Hide()
	state.shown, state.drop = false, nil
	Listen(false)
	if state.flat then
		state.flat:Hide()
	end
	if state.hub then
		state.bar:Hide()
		state.body:Hide()
		state.text:Hide()
	end
end

function Power.Relisten()
	if not state.shown then
		Listen(false)
		return
	end
	state.body:SetShown(Body())
	if Listen(ns.Slab.CrestVisible()) then
		Retype()
		Power.Lay()
		Feed()
	else
		Hang()
	end
end

function Power.Update()
	local hub = ns.Slab.hub
	local on = state.enabled and ns.running == true and hub ~= nil and ns.Slab.HubShown() and (ns.Slab.Flat() or ns.Config("crestPower") == true)
	if not on then
		Hide()
		return
	end
	if not state.hub then
		Build(hub)
	end
	state.shown = true
	Retype()
	Power.Lay()
	Listen(ns.Slab.CrestVisible())
	Feed()
end

function Power.SetEnabled(on)
	state.enabled = on == true
	Power.Update()
end
