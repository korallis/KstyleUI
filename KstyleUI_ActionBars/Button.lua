-- Button.lua: one action, pet or stance button: a secure icon button from the widget kit, and every visual update it gets.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens

local Button = {}
ns.Button = Button
local itemButtons = {}

local TEXT_INSET = 2
local AUTOCAST_SIZE = 6
local ARROW_SIZE = 10
local ARROWS = {
	UP = { "TOP", math.pi },
	DOWN = { "BOTTOM", 0 },
	LEFT = { "LEFT", -math.pi / 2 },
	RIGHT = { "RIGHT", math.pi / 2 },
}

function Button.PlaceArrow(b, direction)
	local arrow = b.flyoutArrow
	local place = ARROWS[direction] or ARROWS.UP
	Widgets.Size(arrow, ARROW_SIZE, ARROW_SIZE)
	arrow:ClearAllPoints()
	Widgets.Point(arrow, "CENTER", b, place[1])
	arrow:SetRotation(place[2])
end
local NOOP = ""

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end
ns.IsSecret = IsSecret

local function Plain(v)
	if IsSecret(v) then
		return nil
	end
	return v
end

local function Flag(v, secretValue)
	if IsSecret(v) then
		return secretValue
	end
	return v == true or v == 1
end

local function Log(message)
	K.DevTest.Log("ActionBars", message)
end
ns.Log = Log

local logged = {}
local function LogOnce(key, message)
	if not logged[key] then
		logged[key] = true
		Log(message)
	end
end
ns.LogOnce = LogOnce

local valid = {}

function ns.SlotValid(slot)
	local known = valid[slot]
	if known ~= nil then
		return known
	end
	local bar = C_ActionBar
	local ok = type(slot) == "number" and bar ~= nil and type(bar.HasAction) == "function" and pcall(bar.HasAction, slot)
	valid[slot] = ok == true
	if not ok then
		LogOnce("slot" .. tostring(slot), "slot " .. tostring(slot) .. " is not an action slot on this client; its button stays empty")
	end
	return valid[slot]
end

local function Config(b)
	return ns.Config(b.kbar.def.key)
end

local function RangeCheck(b, slot, on)
	local bar = C_ActionBar
	if bar and type(bar.EnableActionRangeCheck) == "function" then
		bar.EnableActionRangeCheck(slot, on)
	end
	b.rangeSlot = on and slot or nil
end

function Button.ApplyTint(b, force)
	local key
	if b.outOfRange then
		key = "rangeColor"
	elseif b.lacksPower then
		key = "powerColor"
	end
	if key == b.tintKey and not force then
		return
	end
	b.tintKey = key
	local color = key and ns.Config(key)
	if color then
		b:SetTint(color.r, color.g, color.b)
	else
		b:SetTint()
	end
	ns.Socket.Tint(b, key)
end

function Button.UpdateAlpha(b)
	if ns.UpdateHotkey and b.keyHasAction ~= b.hasAction then ns.UpdateHotkey(b) end
	local cfg = Config(b)
	local shown = b.hasAction or b.kind == "stance" or ns.grid > 0 or ns.layout or cfg.showEmpty == true or ns.Slab.Grouped(b.kbar.def)
	local quiet = ns.Config("quietSockets") and ns.Slab.Active() and not b.hasAction and ns.grid == 0 and not ns.layout and not ns.Keybind.active
	b:SetAlpha(shown and (quiet and 0.4 or 1) or 0)
	ns.Slab.Keybind(b, cfg.hotkey == true)
end

local function CooldownInfo(bar, slot)
	if type(bar.GetActionCooldown) ~= "function" then
		return nil
	end
	local info = bar.GetActionCooldown(slot)
	return type(info) == "table" and info or nil
end

local function ClearCooldown(b)
	if not b.cooldownCleared then
		b:ClearCooldown()
	end
end

local function ClearChargeCooldown(b)
	if not b.chargeCooldownCleared then
		b:ClearChargeCooldown()
	end
end

local function SpellOnGlobalCooldown(b, spell, spellID, trusted)
	if b.gcdSpell ~= spellID then
		b.gcdSpell, b.gcd = spellID, nil
	end
	if trusted and type(spell.GetSpellCooldown) == "function" then
		local info = spell.GetSpellCooldown(spellID)
		b.gcd = type(info) == "table" and Flag(info.isOnGCD, false)
	end
	return b.gcd == true
end
Button.SpellOnGlobalCooldown = SpellOnGlobalCooldown

local function SpellCooldown(b, spellID, start, duration, trusted)
	local spell = C_Spell
	if spellID and not IsSecret(spellID) and spell and type(spell.GetSpellCooldownDuration) == "function" then
		local object = spell.GetSpellCooldownDuration(spellID)
		if object then
			b:SetCooldownFromDuration(object, SpellOnGlobalCooldown(b, spell, spellID, trusted))
		else
			ClearCooldown(b)
		end
		return
	end
	start, duration = Plain(start), Plain(duration)
	if type(start) == "number" and type(duration) == "number" and duration > 0 then
		b:SetCooldown(start, duration)
	else
		ClearCooldown(b)
	end
end

local function PetOrStanceCooldown(b, trusted)
	if not b.hasAction then
		return ClearCooldown(b)
	end
	local pet, start, duration = b.kind == "pet"
	local get = GetShapeshiftFormCooldown
	if pet then
		get = GetPetActionCooldown
	end
	if type(get) == "function" then
		start, duration = get(b.index)
	end
	SpellCooldown(b, pet and b.petSpell or b.formSpell, start, duration, trusted)
end

function Button.UpdateCooldown(b, trusted)
	if not b.hasAction then
		ClearCooldown(b)
		ClearChargeCooldown(b)
		return
	elseif b.kind == "pet" or b.kind == "stance" then
		return PetOrStanceCooldown(b, trusted)
	end
	local slot, bar = b.slot, C_ActionBar
	local info = CooldownInfo(bar, slot)
	if trusted and info then
		b.gcd = Flag(info.isOnGCD, false)
	end
	local gcd = b.gcd == true
	if type(bar.GetActionCooldownDuration) == "function" then
		local duration = bar.GetActionCooldownDuration(slot)
		if duration then
			b:SetCooldownFromDuration(duration, gcd)
		else
			ClearCooldown(b)
		end
	elseif info then
		LogOnce("cooldownPath", "C_ActionBar.GetActionCooldownDuration is missing; cooldowns use GetActionCooldown when it is not secret")
		local start, duration = Plain(info.startTime), Plain(info.duration)
		if type(start) == "number" and type(duration) == "number" and duration > 0 then
			b:SetCooldown(start, duration, gcd)
		else
			ClearCooldown(b)
		end
	end
	local charges = b.hasCharges and type(bar.GetActionCharges) == "function" and bar.GetActionCharges(slot)
	local active = type(charges) == "table" and Flag(charges.isActive, false)
	if active and type(bar.GetActionChargeDuration) == "function" then
		local duration = bar.GetActionChargeDuration(slot)
		if duration then
			b:SetChargeCooldownFromDuration(duration)
			return
		end
	end
	ClearChargeCooldown(b)
end

function Button.UpdateCount(b)
	local bar = C_ActionBar
	if b.hasAction and type(bar.GetActionDisplayCount) == "function" then
		b:SetCount(bar.GetActionDisplayCount(b.slot))
	else
		b:SetCount(nil)
	end
end

local function SetUsable(b, usable)
	if b.usable ~= usable then
		b:SetUsable(usable)
	end
end

function Button.UpdateUsable(b, usable, noPower)
	if not b.hasAction then
		b.lacksPower = false
		SetUsable(b, true)
		Button.ApplyTint(b)
		return
	end
	if usable == nil then
		usable, noPower = C_ActionBar.IsUsableAction(b.slot)
	end
	usable, noPower = Flag(usable, true), Flag(noPower, false)
	local lacked = b.lacksPower
	b.lacksPower = not usable and noPower
	SetUsable(b, usable or noPower)
	local key = b.tintKey
	Button.ApplyTint(b)
	if lacked ~= b.lacksPower and key == b.tintKey then
		b:Paint()
	end
end

function Button.UpdateRange(b, inRange, checksRange)
	local out = false
	if b.hasAction then
		if checksRange == nil then
			local bar = C_ActionBar
			if type(bar.IsActionInRange) == "function" then
				inRange = bar.IsActionInRange(b.slot)
				checksRange = not IsSecret(inRange) and inRange ~= nil
			end
		end
		out = Flag(checksRange, false) and not IsSecret(inRange) and inRange == false
	end
	if out ~= b.outOfRange then
		if out and not b.rangeMark then
			b.rangeMark = Widgets.Text(b.overlay, "caption", "textEmphasis", "OVERLAY")
			b.rangeMark:SetPoint("LEFT", b, "LEFT", 4, -3)
			b.rangeMark:SetText("!")
		end
		if b.rangeMark then b.rangeMark:SetShown(out) end
		b.outOfRange = out
		Button.ApplyTint(b)
	end
end

function Button.UpdateState(b)
	local bar = C_ActionBar
	local on = false
	if b.hasAction then
		on = Flag(bar.IsCurrentAction(b.slot), false) or Flag(bar.IsAutoRepeatAction(b.slot), false)
	end
	if on ~= (b.selected == true) then
		b:SetSelected(on)
	end
end

function Button.SetProc(b, on)
	if on ~= (b.proc == true) then
		b:SetProc(on)
		ns.Slab.SetProc(b, on)
	end
end

function Button.UpdateProc(b)
	local id = b.spellID
	local overlay = C_SpellActivationOverlay
	local on = false
	if id and overlay and type(overlay.IsSpellOverlayed) == "function" then
		on = Flag(overlay.IsSpellOverlayed(id), false)
	end
	Button.SetProc(b, on)
end

function Button.UpdateMacroText(b)
	local bar, text = C_ActionBar, nil
	if b.hasAction and Config(b).macro and type(bar.UsesActionText) == "function" and Flag(bar.UsesActionText(b.slot), true) then
		text = bar.GetActionText(b.slot)
	end
	b.macroText:SetText(text or "")
end

function Button.UpdateRarity(b)
	local item, id = C_Item
	if Config(b).rarityBorder and b.hasAction and type(GetActionInfo) == "function" then
		local kind, value, subType = GetActionInfo(b.slot)
		if not IsSecret(kind) and not IsSecret(value) and not IsSecret(subType) and (kind == "item" or kind == "macro" and subType == "item") then id = value end
	end
	if type(id) ~= "number" then id = nil end
	if b.rarityItemID ~= id then
		local previous = b.rarityItemID and itemButtons[b.rarityItemID]
		if previous then
			previous[b] = nil
			if not next(previous) then itemButtons[b.rarityItemID] = nil end
		end
		b.rarityItemID = id
		if id then
			itemButtons[id] = itemButtons[id] or {}
			itemButtons[id][b] = true
		end
	end
	local quality
	if id and item and type(item.GetItemQualityByID) == "function" then
		quality = Plain(item.GetItemQualityByID(id))
	end
	local r, g, bl
	if type(quality) == "number" and quality >= 2 and item and type(item.GetItemQualityColor) == "function" then r, g, bl = item.GetItemQualityColor(quality) end
	if IsSecret(r) or IsSecret(g) or IsSecret(bl) or type(r) ~= "number" or type(g) ~= "number" or type(bl) ~= "number" then quality = nil end
	local color = b.itemColor
	if quality then
		if b.itemQuality == quality and color and color[1] == r and color[2] == g and color[3] == bl then return end
		color = color or {}
		color[1], color[2], color[3] = r, g, bl
		b.itemColor = color
	elseif not b.itemQuality then return
	else b.itemColor = nil end
	b.itemQuality = quality
	b:Paint()
end

function Button.ItemInfoReceived(_, id)
	local buttons = not IsSecret(id) and itemButtons[id]
	if buttons then for b in pairs(buttons) do Button.UpdateRarity(b) end end
end

local function SetIcon(b, texture)
	local plain = not IsSecret(texture)
	if plain and b.iconSet and b.iconTexture == texture then
		return
	end
	b.iconSet, b.iconTexture = plain, plain and texture or nil
	b:SetIcon(texture)
end

local function SpellOf(slot)
	if type(GetActionInfo) ~= "function" then
		return nil
	end
	local actionType, id, subType = GetActionInfo(slot)
	if IsSecret(actionType) or IsSecret(id) or IsSecret(subType) then
		return nil
	end
	if actionType == "spell" or (actionType == "macro" and subType == "spell") then
		return id
	end
end

local function UpdateAction(b)
	local slot = b.slot
	local bar = C_ActionBar
	local has = slot ~= nil and ns.SlotValid(slot) and Flag(bar.HasAction(slot), true)
	b.hasAction = has
	if has then
		SetIcon(b, bar.GetActionTexture(slot))
		local spellID = SpellOf(slot)
		if b.spellID ~= spellID then
			b.gcd = nil
		end
		b.spellID = spellID
		b.isFlyout = ns.Flyout.FlyoutOf(slot) ~= nil
		local charges = type(bar.GetActionCharges) == "function" and bar.GetActionCharges(slot)
		local most = type(charges) == "table" and Plain(charges.maxCharges)
		b.hasCharges = type(most) == "number" and most > 1
	else
		SetIcon(b, nil)
		b.gcd = nil
		b.spellID, b.hasCharges, b.isFlyout = nil, false, false
	end
	local wantRange = has and b.index <= b.kbar.count and b.kbar:Shown()
	if b.rangeSlot and (not wantRange or b.rangeSlot ~= slot) then
		RangeCheck(b, b.rangeSlot, false)
	end
	if wantRange and b.rangeSlot ~= slot then
		RangeCheck(b, slot, true)
	end
	b.flyoutArrow:SetShown(b.isFlyout == true)
	Button.UpdateRarity(b)
	Button.UpdateMacroText(b)
	Button.UpdateCount(b)
	Button.UpdateCooldown(b)
	Button.UpdateUsable(b)
	Button.UpdateRange(b)
	Button.UpdateState(b)
	Button.UpdateProc(b)
	Button.UpdateAlpha(b)
end

function Button.UpdateForm(b)
	if not b.hasAction then
		return
	end
	local spellID = SpellOf(b.slot)
	if spellID == nil or spellID ~= b.spellID then
		return UpdateAction(b)
	end
	SetIcon(b, C_ActionBar.GetActionTexture(b.slot))
end

local function UpdatePet(b, trusted, target)
	local i = b.index
	local name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID
	if type(GetPetActionInfo) == "function" then
		name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID = GetPetActionInfo(i)
	end
	local had, spell = b.hasAction, b.petSpell
	b.hasAction = IsSecret(name) or name ~= nil
	if Flag(isToken, false) and not IsSecret(texture) and type(texture) == "string" then
		texture = _G[texture]
	end
	if not b.hasAction then
		texture = nil
	end
	SetIcon(b, texture)
	b.petSpell = Plain(spellID)
	b.autoCastAllowed = Flag(autoCastAllowed, false)
	local autocast = b.hasAction and Flag(autoCastEnabled, false)
	if b.autocastShown ~= autocast then
		b.autocastShown = autocast
		b.autocast:SetShown(autocast)
	end
	local selected = b.hasAction and Flag(isActive, false)
	if selected ~= (b.selected == true) then
		b:SetSelected(selected)
	end
	local usable = true
	if b.hasAction and type(GetPetActionSlotUsable) == "function" then
		usable = Flag(GetPetActionSlotUsable(i), true)
	end
	SetUsable(b, usable)
	if target and had == b.hasAction and spell == b.petSpell then
		return
	end
	PetOrStanceCooldown(b, trusted)
	Button.UpdateAlpha(b)
end

local function UpdateStance(b, trusted)
	local i = b.index
	local texture, isActive, isCastable, spellID
	if type(GetShapeshiftFormInfo) == "function" then
		texture, isActive, isCastable, spellID = GetShapeshiftFormInfo(i)
	end
	b.hasAction = IsSecret(texture) or texture ~= nil
	SetIcon(b, texture)
	b.formSpell = Plain(spellID)
	local selected = b.hasAction and Flag(isActive, false)
	if selected ~= (b.selected == true) then
		b:SetSelected(selected)
	end
	SetUsable(b, not b.hasAction or Flag(isCastable, true))
	PetOrStanceCooldown(b, trusted)
end

function Button.Update(b, trusted, target)
	local kind = b.kind
	if kind == "action" then
		UpdateAction(b)
	elseif kind == "pet" then
		UpdatePet(b, trusted, target)
	else
		UpdateStance(b, trusted)
	end
end

function Button.KeyFor(slot)
	if not ns.running or ns.gamepad then return nil end
	for _, b in ipairs(ns.actionButtons) do
		local key = b.slot == slot and b.index <= b.kbar.count and b.kbar:Shown() and ns.FirstKey(b.commandName)
		if key then return key end
	end
	return false
end

function Button.SetSlot(b, slot)
	if b.slot == slot then
		return false
	end
	b.slot = slot
	b.gcd = nil
	UpdateAction(b)
	Widgets.SetActionKeys(Button.KeyFor)
	return true
end

function Button.Release(b)
	if b.rangeSlot then
		RangeCheck(b, b.rangeSlot, false)
	end
end

local function TextFor(b, key)
	if key == "hotkey" then
		return b.hotkey
	elseif key == "count" then
		return b.count
	elseif key == "macro" then
		return b.macroText
	end
	return b.cooldown.GetCountdownFontString and b.cooldown:GetCountdownFontString()
end

function ns.PlaceTexts(b)
	local cfg = b.textConfig
	if not cfg then return end
	if b.kind == "consumable" and b.opts.size < 30 then return end
	for _, spec in ipairs(ns.TEXTS) do
		local place = cfg.placement[spec.key]
		local fs = TextFor(b, spec.key)
		local corner = (spec.key == "count" or spec.key == "hotkey") and b.medSocketOn and b.opts.iconInset
		if fs and (corner or place.anchor ~= "" or place.x ~= 0 or place.y ~= 0 or b.placedTexts and b.placedTexts[spec.key]) then
			local anchor = place.anchor ~= "" and place.anchor or (spec.key == "hotkey" and "TOPLEFT" or spec.key == "count" and "BOTTOMRIGHT" or spec.key == "macro" and "BOTTOM" or "CENTER")
			local left, right, top, bottom = anchor:find("LEFT"), anchor:find("RIGHT"), anchor:find("TOP"), anchor:find("BOTTOM")
			local inset = (spec.key == "count" or spec.key == "hotkey") and not b.opts.readableCountdown and 3 or 2
			local across = corner and math.max(inset, Widgets.Snap(fs, corner) + Widgets.Snap(fs, 1)) or inset
			fs:ClearAllPoints()
			fs:SetWidth(spec.key == "macro" and math.max(1, b.opts.size - 2 * TEXT_INSET) or 0)
			local relative = spec.key == "cooldown" and place.anchor == "" and b.icon or b
			fs:SetPoint(anchor, relative, anchor, Widgets.Snap(fs, (left and across or right and -across or 0) + place.x), Widgets.Snap(fs, (top and -inset or bottom and inset or 0) + place.y))
			if spec.key == "macro" and place.anchor == "" then
				fs:ClearAllPoints()
				Widgets.Point(fs, "BOTTOMLEFT", b, "BOTTOMLEFT", TEXT_INSET + place.x, TEXT_INSET + place.y)
				Widgets.Point(fs, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -TEXT_INSET + place.x, TEXT_INSET + place.y)
			end
			fs:SetJustifyH(left and "LEFT" or right and "RIGHT" or "CENTER")
			b.placedTexts = b.placedTexts or {}
			b.placedTexts[spec.key] = true
		end
	end
end

function ns.ShowsKeyLabels(barKey, cfg, size)
	return cfg.hotkey == true and (barKey ~= "consumables" or size >= 30 or cfg.count == false)
end

function ns.StyleTextsFor(b, barKey)
	local cfg = ns.Config(barKey)
	b.textConfig = cfg
	b.opts.procTransitions = ns.Config("procTransitions") == true
	b.opts.inputContinuity = ns.Config("inputContinuity") == true
	local readable = b.opts.readableCountdown
	b.opts.quietCooldown = ns.Config("quietCooldown") == true
	b.opts.readableCountdown = ns.Config("readableCountdown") == true
	if readable ~= b.opts.readableCountdown then b:Restyle() end
	b:StyleCooldown()
	local text = ns.Config("text")
	local scale = K.Theme.FontScale()
	local bar = b.kbar or ns.bars[barKey]
	local rule = ns.Slab.TextRule(bar and bar.def or ns.BAR[barKey], cfg, bar and bar.buttons[1] or b)
	for _, spec in ipairs(ns.TEXTS) do
		local fs = TextFor(b, spec.key)
		local style = text[spec.key]
		if fs and style then
			Widgets.Fitted(fs, b.opts.size < 30 and (barKey == "consumables" or b.opts.readableCountdown and (spec.key == "cooldown" or spec.key == "count")))
			local rolePath, roleSize = Tokens.Font(spec.role)
			local path = style.font ~= "" and style.font or rolePath
			local size = ns.Slab.TextSize(rule, (type(style.size) == "number" and style.size or roleSize) * scale, spec.key)
			local compact = barKey == "consumables" and b.opts.size < 30
			if compact then size = math.max(9 * K.Scale.Pixel(1) / Widgets.ScaleFactor(fs), size * b.opts.size / ns.defaults.bar3.size) end
			local flags = compact and "OUTLINE" or ns.Slab.TextFlags(spec.key, ns.FontFlags(style.outline))
			if not Widgets.ApplyFont(fs, path, size, flags) and path ~= rolePath then
				Widgets.ApplyFont(fs, rolePath, size, flags)
				LogOnce("font:" .. tostring(path), "the font " .. tostring(path) .. " did not load; the action bars use the interface font")
			end
		end
	end
	local inset = Widgets.Snap(b.macroText, TEXT_INSET)
	b.macroText:ClearAllPoints()
	b.macroText:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", inset, inset)
	b.macroText:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
	if b.autocast then
		Widgets.Size(b.autocast, AUTOCAST_SIZE, AUTOCAST_SIZE)
		local markInset = Widgets.Snap(b.autocast, TEXT_INSET)
		b.autocast:ClearAllPoints()
		b.autocast:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMLEFT", markInset, markInset)
	end
	ns.Slab.Keybind(b, ns.ShowsKeyLabels(barKey, cfg, b.opts.size))
	b.count:SetShown(cfg.count ~= false)
	b.macroText:SetShown(cfg.macro == true)
	b.cooldown:SetHideCountdownNumbers(cfg.cooldown ~= true)
	b.count:SetJustifyH("RIGHT")
	ns.PlaceTexts(b)
end

function Button.StyleTexts(b)
	ns.StyleTextsFor(b, b.kbar.def.key)
end

function Button.SetAccent(b, r, g, b2)
	local mantle = b.mantle
	if mantle then
		r, g, b2 = mantle[1], mantle[2], mantle[3]
	end
	b:SetAccent(r, g, b2)
	if b.autocast then
		if r then
			b.autocast:SetVertexColor(r, g, b2)
		else
			Widgets.Tint(b.autocast, "accent")
		end
	end
end

local function ShowTooltip(b)
	local mode = ns.Config("tooltips")
	if mode == "never" or (mode == "noCombat" and InCombatLockdown()) then
		return
	end
	local tip = GameTooltip
	if not (tip and b.hasAction) then
		return
	end
	if type(GameTooltip_SetDefaultAnchor) == "function" then
		GameTooltip_SetDefaultAnchor(tip, b)
	else
		tip:SetOwner(b, "ANCHOR_RIGHT")
	end
	if b.kind == "action" then
		tip:SetAction(b.slot)
	elseif b.kind == "consumable" then
		if type(tip.SetItemByID) == "function" then tip:SetItemByID(b.itemID) end
		if b.key and type(tip.AddLine) == "function" then
			local key = b.glyphs or type(GetBindingText) == "function" and GetBindingText(b.key) or b.key
			if not ns.IsSecret(key) and type(key) == "string" then tip:AddLine(key); tip:Show() end
		end
	elseif b.kind == "pet" then
		tip:SetPetAction(b.index)
	else
		tip:SetShapeshift(b.index)
	end
	b.tooltipShown = true
end

local function HideTooltip(b)
	if not b.tooltipShown then
		return
	end
	b.tooltipShown = false
	local tip = GameTooltip
	if tip and tip:GetOwner() == b then
		tip:Hide()
	end
end

Button.ShowTooltip, Button.HideTooltip = ShowTooltip, HideTooltip

function ns.KeybindMode()
	return type(KeybindFrames_InQuickKeybindMode) == "function" and KeybindFrames_InQuickKeybindMode() == true
end

local function SelectKeybind(b, on)
	local frame = QuickKeybindFrame
	if not ns.KeybindMode() or type(frame) ~= "table" or type(frame.SetSelected) ~= "function" then
		return
	end
	if on then
		frame:SetSelected(b.commandName, b)
	else
		frame:SetSelected(nil, nil)
	end
end

local function OnEnter(b)
	b.kbar:SetHovered(true)
	ShowTooltip(b)
	SelectKeybind(b, true)
end

local function OnLeave(b)
	b.kbar:SetHovered(false)
	HideTooltip(b)
	SelectKeybind(b, false)
end

local function QuickKeybindTooltip(b)
	local mixin = QuickKeybindButtonTemplateMixin
	if type(mixin) == "table" and type(mixin.QuickKeybindButtonSetTooltip) == "function" then
		mixin.QuickKeybindButtonSetTooltip(b)
	end
end

local function MayPickUp()
	if InCombatLockdown() then
		return false
	end
	local locked = type(GetCVarBool) == "function" and GetCVarBool("lockActionBars")
	return not locked or (type(IsModifiedClick) == "function" and IsModifiedClick("PICKUPACTION") == true)
end

local function OnDragStart(b)
	if not MayPickUp() then
		return
	end
	HideTooltip(b)
	if b.kind == "action" and b.slot and ns.SlotValid(b.slot) then
		PickupAction(b.slot)
	elseif b.kind == "pet" then
		PickupPetAction(b.index)
	end
	Button.Update(b)
end

local function OnReceiveDrag(b)
	if InCombatLockdown() then
		return
	end
	if b.kind == "action" and b.slot and ns.SlotValid(b.slot) then
		PlaceAction(b.slot)
	elseif b.kind == "pet" and type(GetCursorInfo) == "function" and GetCursorInfo() == "petaction" then
		PickupPetAction(b.index)
	end
	Button.Update(b)
end

function Button.New(bar, index)
	local def = bar.def
	local cfg = ns.Config(def.key)
	local b = Widgets.Slot(bar.header, {
		name = "KstyleUI_" .. def.name .. "Button" .. index,
		template = "SecureActionButtonTemplate",
		size = cfg.size,
		quietCooldown = ns.Config("quietCooldown") == true,
		readableCountdown = ns.Config("readableCountdown") == true,
		procTransitions = ns.Config("procTransitions") == true,
		inputContinuity = ns.Config("inputContinuity") == true,
		silent = true,
		primary = true,
	})
	b.kbar, b.index, b.kind = bar, index, def.kind
	b.readyEffect = ns.SlabEffects.Ready
	b.commandName = def.binding .. index
	b.QuickKeybindButtonSetTooltip = QuickKeybindTooltip
	b.hasAction, b.outOfRange, b.lacksPower = false, false, false
	local paint = b.Paint
	b.Paint = function(self)
		paint(self)
		Button.UpdateAlpha(self)
	end
	b:RegisterForClicks("AnyUp", "AnyDown")
	if def.kind == "action" then
		b:SetID(index)
		b:SetAttribute("type", "action")
		b:SetAttribute("useparent-actionpage", true)
		b:SetAttribute("checkselfcast", true)
		b:SetAttribute("checkfocuscast", true)
		b:SetAttribute("checkmouseovercast", true)
	elseif def.kind == "pet" then
		b:SetAttribute("type", "pet")
		b:SetAttribute("action", index)
		local delegate = PetActionBar and PetActionBar.actionButtons and PetActionBar.actionButtons[index]
		if delegate then
			b:SetAttribute("type2", "click")
			b:SetAttribute("clickbutton", delegate)
		else
			b:SetAttribute("type2", NOOP)
		end
	end
	if def.kind ~= "stance" then
		b:RegisterForDrag("LeftButton", "RightButton")
		b:HookScript("OnDragStart", OnDragStart)
		b:HookScript("OnReceiveDrag", OnReceiveDrag)
	end
	local inset = Widgets.Snap(b, TEXT_INSET)
	local name = Widgets.Text(b.overlay, "caption", "textEmphasis")
	name:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", inset, inset)
	name:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
	name:SetJustifyH("CENTER")
	name:SetWordWrap(false)
	b.macroText = name
	if def.kind == "action" then
		local arrow = b.overlay:CreateTexture(nil, "OVERLAY")
		arrow:SetTexture((Tokens.Texture("glyphChevron")))
		Widgets.Size(arrow, ARROW_SIZE, ARROW_SIZE)
		Widgets.Tint(arrow, "textEmphasis")
		arrow:Hide()
		b.flyoutArrow = arrow
	end
	ns.Flyout.Wrap(b)
	if def.kind == "pet" then
		local mark = b.overlay:CreateTexture(nil, "OVERLAY")
		mark:SetTexture((Tokens.Texture("dot")))
		Widgets.Size(mark, AUTOCAST_SIZE, AUTOCAST_SIZE)
		mark:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", inset, inset)
		Widgets.Tint(mark, "accent")
		mark:Hide()
		b.autocast = mark
	end
	b:HookScript("OnEnter", OnEnter)
	b:HookScript("OnLeave", OnLeave)
	return ns.Socket.Decorate(b)
end
