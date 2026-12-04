-- SocketDress.lua: the Medallions socket and proc dressing on an action, pet, stance, travel, totem or vehicle slot: the well, the socket frame, the pressed, checked and hover overlays, the keybind, and the class proc loop.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Slab = ns.Slab
local Known, Region, Group, Fade, Grow, Flipbook, Cells, Play, Moving = Slab.Known, Slab.Region, Slab.Group, Slab.Fade, Slab.Grow, Slab.Flipbook, Slab.Cells, Slab.Play, Slab.Moving

local ICON_INSET, ICON_CROP = 3, 0.08
local PROC_START = 0.35
local FLIP = { rows = 4, columns = 4, frames = 16, seconds = 0.96 }

local function Plain(v)
	return type(v) == "number" and not ns.IsSecret(v)
end

local function Layouts()
	return K.Setup and K.Setup.Layouts or {}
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
	local path = Slab.ClassTexture("medProc")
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
	if Slab.ClassName() and path ~= Slab.Texture("medProc") then
		Flipbook(loop.anim, Cells("medProc" .. Slab.ClassName(), FLIP), ns.Config("procTransitions") and 2 * Tokens.Duration("glowBreath") or nil)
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
	Slab.NoteProc(b, on and active)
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
	Slab.LearnClass()
	local loop, start, edge = ProcParts(b)
	ProcLoop(loop)
	local r, g, bl = Slab.ClassRGB()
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
			local cells = Cells("medProc" .. Slab.ClassName(), FLIP)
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
	if Slab.ExtraApplied() and slot and b.kbar and (b.kbar.def.key == "bar4" or b.kbar.def.key == "bar5") then
		return ICON_INSET * b.opts.size / slot.size
	end
	if not (slot and b.kbar and Slab.Grouped(b.kbar.def)) then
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
