-- SlabEnergy.lua: the Medallions crest's class energy (ActionBars.crestEnergy, off by default): light in the talent tree's colour round the crest from the Blender-baked crestEnergy flow sheets and stills, drawn additively under the bezel on a 335 hub-unit quad clamped inside a split cooldown row's centre gap, quiet at rest, turning out of combat, flowing in combat and surging on a proc, the start of combat and the tree's great cooldown, each surge a claim on the hub; engine animation groups only, driven by the hub's own Animate with no listener of its own, and still at Calm and Off.
local _, ns = ...

local K = KstyleUI
local Tokens, Effects = K.Tokens, K.Effects

local Energy = {}
ns.SlabEnergy = Energy

local QUAD, TURN = 335, 48
local REST, AWAKE, COMBAT, COMBAT_STILL = 0.2, 0.35, 0.8, 0.6
local SURGE, SURGE_GROW, SURGE_FROM, SURGE_TURN = 0.7, 1.55, 0.9, -40
local CALM, CALM_GROW, CALM_FROM = 0.3, 1.25, 0.8
local KICK_UP, KICK_DOWN, KICK = 0.08, 0.17, 0.3
local LAYER = "BACKGROUND"
local FLOW, ARCS, FLARE = -3, -2, -1
local CHARACTERS = {
	schoolFire = "Embers", schoolPhysical = "Embers", schoolArcane = "Sparks", schoolFrost = "Sparks",
	schoolHoly = "Rays", schoolShadow = "Wisps", schoolNature = "Wisps",
}
local state = { enabled = false, shown = false }
Energy.state = state

local function Layouts()
	return K.Setup and K.Setup.Layouts or {}
end

local function Plain(v)
	return type(v) == "number" and not K.Widgets.IsSecret(v)
end

local function Art(hub, sublevel)
	local t = hub:CreateTexture(nil, LAYER, nil, sublevel)
	t:SetBlendMode("ADD")
	t:SetPoint("CENTER", hub, "CENTER", 0, 0)
	t:Hide()
	return t
end

local function Reveal(t)
	t:Show()
	if not t:IsRectValid() then
		t:ClearAllPoints()
		t:SetPoint("CENTER", state.hub, "CENTER", 0, 0)
	end
end

local function Turning(t)
	local g = ns.Slab.Group(t, "REPEAT")
	local turn = g:CreateAnimation("Rotation")
	turn:SetDegrees(-360)
	turn:SetDuration(TURN)
	return g
end

local function Once(t, duration, grow, from, degrees)
	local g = ns.Slab.Group(t)
	ns.Slab.Grow(g, 1, grow, duration)
	ns.Slab.Fade(g, from, 0, duration)
	if degrees then
		local turn = g:CreateAnimation("Rotation")
		turn:SetDegrees(degrees)
		turn:SetDuration(duration)
	end
	g:SetScript("OnFinished", function()
		t:Hide()
	end)
	return g
end

local function StopSurge()
	local t = state.surge
	if t then
		t.full:Stop()
		t.calm:Stop()
		t:Hide()
	end
	local claim = state.claim
	if claim then
		state.claim = nil
		Effects.Release("hub", claim)
	end
end

local function Build(hub)
	state.hub = hub
	local flow = Art(hub, FLOW)
	flow.loop = ns.Slab.Group(flow, "REPEAT")
	flow.flip = flow.loop:CreateAnimation("FlipBook")
	local arcs = Art(hub, ARCS)
	arcs.turn = Turning(arcs)
	arcs.kick = ns.Slab.Group(arcs)
	arcs.up = ns.Slab.Fade(arcs.kick, AWAKE, AWAKE + KICK, KICK_UP)
	arcs.down = ns.Slab.Fade(arcs.kick, AWAKE + KICK, AWAKE, KICK_DOWN, 2)
	local surge = Art(hub, FLARE)
	surge.full = Once(surge, SURGE, SURGE_GROW, SURGE_FROM, SURGE_TURN)
	surge.calm = Once(surge, CALM, CALM_GROW, CALM_FROM)
	state.flow, state.arcs, state.surge = flow, arcs, surge
end

local function Character(tree)
	local name = type(tree.energy) == "string" and tree.energy or CHARACTERS[tree.color]
	return name or "Embers"
end

local function Paint()
	local tree = ns.SlabOrb.Tree()
	local name, color = Character(tree), tree.color or "schoolPhysical"
	if name ~= state.name then
		state.name = name
		local sheet, still = "crestEnergy" .. name, "crestEnergyArcs" .. name
		local rows, columns, frames, seconds = Tokens.Flipbook(sheet)
		state.flow:SetTexture((Tokens.Texture(sheet)))
		local flip = state.flow.flip
		flip:SetFlipBookRows(rows)
		flip:SetFlipBookColumns(columns)
		flip:SetFlipBookFrames(frames)
		flip:SetDuration(seconds)
		state.rows, state.columns = rows, columns
		state.arcs:SetTexture((Tokens.Texture(still)))
		state.surge:SetTexture((Tokens.Texture(still)))
		state.mode = nil
	end
	if color ~= state.color then
		state.color = color
		state.r, state.g, state.b = Tokens.Color(color)
		state.surge:SetVertexColor(state.r, state.g, state.b, SURGE_FROM)
		state.alpha = nil
	end
end

-- Quad(quad): the class energy's three textures at quad units a side. Energy.Size sizes them at the plain size, which
-- an own layout keeps for the layout it came from (KstyleUI_ActionBars/Slab.lua Crisp), and then, under Slab.Crisp(),
-- at the hub's pixel parity, for the own layout alone.
local function Quad(quad)
	K.Widgets.Size(state.flow, quad, quad)
	K.Widgets.Size(state.arcs, quad, quad)
	K.Widgets.Size(state.surge, quad, quad)
end

function Energy.Size()
	local hub = state.hub
	if not hub then
		return
	end
	local quad = QUAD
	local grid = Layouts().CooldownGrid
	local gap = grid and select(5, grid("cooldowns.essential"))
	if Plain(gap) and gap > 0 then
		local own, root = hub:GetEffectiveScale(), K.Scale.Root():GetEffectiveScale()
		if Plain(own) and Plain(root) and own > 0 and root > 0 then
			quad = math.min(QUAD, gap * root / own)
		end
	end
	if quad ~= state.plain then
		state.plain, state.quad = quad, quad
		Quad(quad)
	end
	if ns.Slab.Crisp() then
		local unit = K.Scale.Pixel(1) / K.Widgets.ScaleFactor(hub)
		local pixels = math.floor(quad / unit + 0.5)
		quad = (pixels - (pixels - math.floor(hub:GetWidth() / unit + 0.5)) % 2) * unit
		if quad ~= state.quad then
			state.quad = quad
			K.Widgets.Own(Quad, quad)
		end
	else
		state.quad = state.plain
	end
end

local function Moving()
	return ns.Slab.Allows("ambient") and K.Store.Module("Medallions").ambient ~= false
end

local function Mode()
	local slab = ns.Slab
	if not slab.CrestVisible() then
		return "hidden"
	elseif slab.Resting() then
		return "rest"
	elseif slab.InCombat() then
		return "combat"
	end
	return "awake"
end

local function Still(t)
	t:SetTexCoord(0, 1 / state.columns, 0, 1 / state.rows)
end

local function Alpha(alpha)
	if alpha == state.alpha then
		return
	end
	state.alpha = alpha
	local r, g, b = state.r, state.g, state.b
	state.flow:SetVertexColor(r, g, b, alpha)
	state.arcs:SetVertexColor(r, g, b, alpha)
end

local function Quiet()
	local flow, arcs = state.flow, state.arcs
	flow.loop:Stop()
	arcs.turn:Stop()
	arcs.kick:Stop()
	flow:Hide()
	arcs:Hide()
	StopSurge()
end

local function Apply()
	local mode, full, flare = Mode(), Moving(), ns.Slab.Allows("flare")
	local changed = mode ~= state.mode or full ~= state.full or flare ~= state.flare
	state.mode, state.full, state.flare = mode, full, flare
	if mode == "hidden" then
		if changed then Quiet() end
		return
	end
	local flow, arcs = state.flow, state.arcs
	local combat = mode == "combat"
	Alpha(mode == "rest" and REST or combat and (full and COMBAT or COMBAT_STILL) or AWAKE)
	if combat and full then
		if not flow.loop:IsPlaying() then
			flow:SetTexCoord(0, 1, 0, 1)
			flow.loop:Play()
		end
	else
		flow.loop:Stop()
		Still(flow)
	end
	if combat then
		Reveal(flow)
	else
		flow:Hide()
	end
	Reveal(arcs)
	local turn = arcs.turn
	if not full then
		turn:Stop()
	elseif mode == "rest" then
		if turn:IsPlaying() then turn:Pause() end
	elseif not turn:IsPlaying() then
		turn:Play()
	end
	if changed then
		arcs.kick:Stop()
		local surge = state.surge
		if surge.full:IsPlaying() and not full or surge.calm:IsPlaying() and not flare then
			StopSurge()
		end
	end
end

local function Hide()
	state.shown, state.mode, state.pending = false, nil, nil
	if state.hub then
		Quiet()
	end
end

function Energy.Update()
	local hub = ns.Slab.hub
	local on = state.enabled and ns.running == true and hub ~= nil and ns.Slab.HubShown() and ns.Config("crestEnergy") == true
	if not on then
		Hide()
		return
	end
	if not state.hub then
		Build(hub)
	end
	state.shown = true
	Paint()
	if not state.quad then Energy.Size() end
	Apply()
	if state.pending then
		state.pending = nil
		if state.mode == "combat" then Energy.Surge("combat") end
	end
end

function Energy.Relisten()
	if state.shown then
		Paint()
		Apply()
	end
end

function Energy.Surge(priority, owned)
	local t = state.surge
	if not (state.shown and state.mode ~= nil and state.mode ~= "hidden" and ns.Slab.Allows("flare")) then
		if priority == "combat" and not state.shown and ns.crestHidden.crestEnergy then
			state.pending = true
		end
		return false
	end
	local full, claim = state.full, nil
	if not owned then
		claim = Effects.ClaimFor("hub", Effects.PRIORITY[priority or "proc"], full and SURGE or CALM, StopSurge)
		if not claim then
			return false
		end
	end
	t.full:Stop()
	t.calm:Stop()
	state.claim = claim
	Reveal(t)
	if full then
		t.full:Play()
	else
		t.calm:Play()
	end
	return true
end

function Energy.Kick()
	local arcs = state.arcs
	if not (state.shown and state.full and state.alpha and state.mode ~= "hidden") then
		return false
	end
	local low, high = state.alpha, math.min(1, state.alpha + KICK)
	arcs.kick:Stop()
	arcs.up:SetFromAlpha(low)
	arcs.up:SetToAlpha(high)
	arcs.down:SetFromAlpha(high)
	arcs.down:SetToAlpha(low)
	arcs.kick:Play()
	return true
end

function Energy.SetEnabled(on)
	state.enabled = on == true
	Energy.Update()
end
