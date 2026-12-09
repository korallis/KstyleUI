-- Refresh.lua: what each mirrored cooldown icon shows, read from its spell or item: the texture, the sweep and whether it is cooling (proven by the cooldown event, carried across a list change, or its own sweep when it leaves out the global cooldown), an item timer it cannot read keeping it out of an Only while cooling row, charges and counts, usability, the proc and ready glows (only in combat when asked), crafted quality, its keybind, the range tint and the swing rules; a read that fails hands the group to the reskin.
local _, ns = ...

local Settings, Data, Row, Style, Rules, Keys, Uptime = ns.Settings, ns.Data, ns.Row, ns.Style, ns.Rules, ns.Keys, ns.Uptime

local Refresh = {}
ns.Refresh = Refresh

local COOLDOWN_GROUPS = Settings.COOLDOWN_GROUPS
local EMPTY = Rules.EMPTY

local fighting = false
local swingStart, swingDuration, swingLate, swingStamp = nil, 0, false, 0
local carried, itemLogged = {}, {}
local Fail, Live, Each

local pcall = pcall
local Present, Finite = ns.Present, ns.Finite

local function SetDuration(group, cooldown, duration)
	local set = cooldown.SetCooldownFromDurationObject
	if type(set) ~= "function" then
		Fail(group, "Cooldown:SetCooldownFromDurationObject is missing")
		return false
	end
	local ok, err = pcall(set, cooldown, duration)
	if not ok then
		Fail(group, "SetCooldownFromDurationObject failed: " .. tostring(err))
		return false
	end
	return true
end

local function Texture(texture, entry)
	if not entry then
		return
	end
	local fileID
	if entry.categoryID then
		fileID = Data.CATEGORY_ICONS[entry.categoryID] or Data.UNKNOWN_ICON
	elseif entry.equipSlot and GetInventoryItemTexture then
		local ok, file = pcall(GetInventoryItemTexture, "player", entry.equipSlot)
		if ok then
			fileID = file
		end
	else
		local _, iconSpell = Data.Shown(entry)
		if iconSpell and C_Spell and C_Spell.GetSpellTexture then
			local ok, file = pcall(C_Spell.GetSpellTexture, iconSpell)
			if ok then
				fileID = file
			end
		end
	end
	local plain = not ns.IsSecret(fileID)
	if plain and texture.mirrorSet and texture.mirrorFile == fileID then return end
	texture.mirrorSet, texture.mirrorFile = plain, plain and fileID or nil
	texture:SetTexture(fileID)
end

local function SpellCooling(spell, cooldownEvent)
	local api = C_Spell
	if not (Present(spell) and api and api.GetSpellCooldown) then
		return nil
	end
	local ok, info = pcall(api.GetSpellCooldown, spell)
	if not ok or type(info) ~= "table" or ns.IsSecret(info) then
		return nil
	end
	local active = info.isActive
	if ns.IsSecret(active) then
		return nil
	end
	if active ~= true then
		return false
	end
	if cooldownEvent then
		local gcd = info.isOnGCD
		if ns.IsSecret(gcd) then
			return nil
		end
		return gcd ~= true
	end
	return true
end

local function Glows()
	return fighting or not Settings.current.glowsInCombat
end

local function Ready(row, icon)
	local ready = icon.entry ~= nil and row.cfg.readyGlow and not icon.onCooldown and icon.usable ~= false and Glows() and not icon.hushed
	Style.SetReady(icon, ready)
end

local function Cooling(row, icon, cooling, trusted)
	local only, was = row.cfg.onlyCooling == true, icon.coolingTrusted
	if cooling then
		if icon.coolingEntry ~= icon.entry or not icon.onCooldown then
			icon.coolingEntry, icon.coolingTrusted = icon.entry, only and carried[icon.entry] == true
		end
		icon.coolingTrusted = icon.coolingTrusted or trusted == true
	end
	if icon.onCooldown ~= cooling then
		if not cooling and icon.onCooldown and icon.coolingTrusted and icon.coolingEntry == icon.entry and icon.FlashReady then
			if not only then icon:FlashReady() end
			local kit = (icon.rule or EMPTY).sound and SOUNDKIT and SOUNDKIT[Settings.SOUNDS[Settings.current.readySound]]
			if kit and type(PlaySound) == "function" then pcall(PlaySound, kit, "Master") end
		end
		if not cooling then
			icon.coolingEntry, icon.coolingTrusted = nil, false
		end
		icon.onCooldown = cooling
		icon:Paint()
		row:Recharge(icon)
		row:Visible(icon)
	elseif only and was ~= icon.coolingTrusted then
		row:Recharge(icon)
		row:Visible(icon)
	end
	Uptime.Gate(icon)
	Ready(row, icon)
end

local function IgnoresGCD(row, icon)
	return not row.cfg.gcd or (icon.rule or EMPTY).noGcd ~= nil
end

local function SetCooldownState(row, icon, spell, cooldownEvent)
	local cooling, trusted = SpellCooling(spell, cooldownEvent), cooldownEvent
	if cooling == nil then
		cooling = icon.cooling == true
		if not IgnoresGCD(row, icon) then
			trusted = false
			if row.cfg.onlyCooling then ns.LogOnce("onlyCooling sweep", row.group .. ": a spell's cooldown flags cannot be read and its sweep includes the global cooldown, so it waits for proof before it shows") end
		end
	end
	Cooling(row, icon, cooling, trusted)
end

local function CategorySpell(entry)
	local api = C_Spell
	if not (entry.categoryID and api and api.GetLastCategoryCooldownSource) then
		return nil, nil, false
	end
	local ok, spell, item = pcall(api.GetLastCategoryCooldownSource, entry.categoryID)
	return spell, item, ok
end

local function CooldownSpell(entry)
	if not entry then
		return nil, nil, true
	end
	if entry.categoryID then
		return CategorySpell(entry)
	end
	return (Data.Shown(entry)), nil, true
end

local function ItemFail(row, icon, why)
	if not row.cfg.onlyCooling then
		Fail(row.group, why)
		return
	end
	if not itemLogged[why] then
		itemLogged[why] = true
		ns.Log(row.group .. ": " .. why .. ", so that item stays out of the row")
	end
	icon.cooldown:Clear()
	icon.coolingTrusted = false
	Cooling(row, icon, false)
end

local function ItemTimer(row, icon, start, duration, rate, enabled, active, gcd, cooldownEvent)
	if not (Finite(start) and Finite(duration) and Finite(rate)) or start < 0 or duration < 0 or rate <= 0 then
		ItemFail(row, icon, "item cooldown timing is secret or invalid")
		return
	end
	if ns.IsSecret(enabled) or type(enabled) ~= "boolean" or ns.IsSecret(active) or type(active) ~= "boolean" then
		ItemFail(row, icon, "item cooldown flags cannot be read")
		return
	end
	local onGCD = false
	if cooldownEvent then
		if ns.IsSecret(gcd) or (gcd ~= nil and type(gcd) ~= "boolean") then
			ItemFail(row, icon, "item cooldown GCD flag cannot be read")
			return
		end
		onGCD = gcd == true
	end
	if not enabled and duration > 0 then
		ItemFail(row, icon, "an item cooldown on hold needs the native viewer")
		return
	end
	local ok, now = false, nil
	if type(GetTime) == "function" then
		ok, now = pcall(GetTime)
	end
	local finish = start + duration
	if not ok or not Finite(now) or not Finite(finish) then
		ItemFail(row, icon, "item cooldown expiration cannot be read")
		return
	end
	active = enabled and active and start > 0 and duration > 0 and finish > now
	if active and (row.cfg.gcd and not (icon.rule or EMPTY).noGcd or not onGCD) then
		local set = icon.cooldown.SetCooldown
		if type(set) ~= "function" then
			Fail(row.group, "Cooldown:SetCooldown is missing")
			return
		end
		icon.settingDuration = true
		local applied = pcall(set, icon.cooldown, start, duration, rate)
		icon.settingDuration = nil
		if not applied then
			Fail(row.group, "SetCooldown failed for an item")
			return
		end
	else
		icon.cooldown:Clear()
	end
	local cooling = active and not onGCD
	local proven = row.cfg.onlyCooling and cooling and icon.provenEntry == icon.entry and icon.provenStart == start and icon.provenDuration == duration
	Cooling(row, icon, cooling, cooldownEvent or proven)
	if not cooling then
		icon.provenEntry = nil
	elseif icon.coolingTrusted then
		icon.provenEntry, icon.provenStart, icon.provenDuration = icon.entry, start, duration
	end
end

local function EquippedCooldown(row, icon, cooldownEvent)
	if type(GetInventoryItemCooldown) ~= "function" then
		Fail(row.group, "GetInventoryItemCooldown is missing")
		return
	end
	local ok, start, duration, enable, gcd = pcall(GetInventoryItemCooldown, "player", icon.entry.equipSlot)
	if not ok or not Finite(enable) or (enable ~= 0 and enable ~= 1) then
		ItemFail(row, icon, "equipped item cooldown cannot be read")
		return
	end
	ItemTimer(row, icon, start, duration, 1, enable == 1, true, gcd, cooldownEvent)
end

local function Cooldown(row, icon, cooldownEvent)
	local entry = icon.entry
	if entry and entry.equipSlot then
		EquippedCooldown(row, icon, cooldownEvent)
		return
	end
	local spell, item, resolved = CooldownSpell(entry)
	if not resolved then
		Fail(row.group, "the category cooldown source cannot be read")
		return
	end
	if Present(item) then
		local get = C_Spell and C_Spell.GetItemCooldown
		if type(get) ~= "function" then
			Fail(row.group, "C_Spell.GetItemCooldown is missing")
			return
		end
		local ok, info = pcall(get, item)
		if not ok or ns.IsSecret(info) or (info ~= nil and type(info) ~= "table") then
			ItemFail(row, icon, "the category item cooldown cannot be read")
			return
		end
		if info then
			ItemTimer(row, icon, info.startTime, info.duration, info.modRate, info.isEnabled, info.isActive, info.isOnGCD, cooldownEvent)
			return
		end
	end
	local cooldown = icon.cooldown
	local getter = C_Spell and C_Spell.GetSpellCooldownDuration
	if not Present(spell) then
		cooldown:Clear()
		Cooling(row, icon, false)
		return
	end
	if type(getter) ~= "function" then
		Fail(row.group, "GetSpellCooldownDuration is missing")
		return
	end
	local ok, duration = pcall(getter, spell, IgnoresGCD(row, icon))
	if not ok then
		Fail(row.group, "GetSpellCooldownDuration failed: " .. tostring(duration))
		return
	end
	if not Present(duration) then
		cooldown:Clear()
		Cooling(row, icon, false)
		return
	end
	icon.settingDuration = true
	local set = SetDuration(row.group, cooldown, duration)
	icon.settingDuration = nil
	if not set then
		return
	end
	SetCooldownState(row, icon, spell, cooldownEvent)
end

local function Recharge(icon, on)
	if icon.recharging ~= on then
		icon.recharging = on
		icon.cooldownsRow:Visible(icon)
		Uptime.Gate(icon)
	end
end

local function ChargeText(icon, count)
	local format = icon.cooldownsRow.cfg.hideZero and C_StringUtil and C_StringUtil.TruncateWhenZero
	if type(format) == "function" then
		local ok, text = pcall(format, count)
		if ok and (ns.IsSecret(text) or type(text) == "string") then
			return text
		end
	end
	return count
end

local function Charges(icon)
	local entry = icon.entry
	local api = C_Spell
	local spell = entry and Data.Shown(entry)
	if entry and entry.charges and Present(spell) and api and api.GetSpellCharges then
		local ok, info = pcall(api.GetSpellCharges, spell)
		if ok and not ns.IsSecret(info) and type(info) == "table" then
			local maxCharges = info.maxCharges
			if Finite(maxCharges) and maxCharges > 1 then
				icon:SetCount(ChargeText(icon, info.currentCharges))
				if not ns.IsSecret(info.isActive) then Recharge(icon, info.isActive == true) end
				local getter = api.GetSpellChargeDuration
				if getter then
					local okDuration, duration = pcall(getter, spell)
					if okDuration and Present(duration) then
						local set, drawn = pcall(icon.SetChargeCooldownFromDuration, icon, duration)
						icon.rechargeTimed = set and drawn == true
						if not icon.rechargeTimed then icon:ClearChargeCooldown() end
						icon.cooldownsRow:Recharge(icon)
					else
						icon.rechargeTimed = false
						icon:ClearChargeCooldown()
					end
					Uptime.Gate(icon)
				end
				return
			end
		end
	end
	icon:ClearChargeCooldown()
	Recharge(icon, false)
	local countSpell, _, resolved = CooldownSpell(entry)
	if not resolved then
		icon:SetCount(nil)
		return
	end
	local row = icon.cooldownsRow
	local shows = not (entry and (entry.categoryID or entry.equipSlot)) or row.cfg.itemCount
	if Present(countSpell) and api and type(api.GetSpellCastCount) == "function" then
		local ok, count = pcall(api.GetSpellCastCount, countSpell)
		if ok and ns.IsSecret(count) then
			local format = C_StringUtil and C_StringUtil.TruncateWhenZero
			if type(format) == "function" then
				local formatted, text = pcall(format, count)
				if formatted and (ns.IsSecret(text) or type(text) == "string") then
					if shows then icon:SetCount(text) else icon:SetCount(nil) end
					return
				end
			end
			Fail(row.group, "secret cast count cannot be formatted")
			return
		elseif ok and Finite(count) then
			if entry.categoryID and (icon.missing or false) ~= (count <= 0) then
				icon.missing = count <= 0
				row:Visible(icon)
			end
			if count > 0 then
				icon:SetCount(shows and count or nil)
				return
			end
		end
	end
	icon:SetCount(nil)
end

local function Usable(row, icon)
	local entry, rule = icon.entry, icon.rule or EMPTY
	local spell = entry and Data.Shown(entry)
	local usable, castable = true, true
	local api = C_Spell
	if (row.cfg.usable or rule.hideUnusable) and spell and api and api.IsSpellUsable then
		local ok, isUsable, noMana = pcall(api.IsSpellUsable, spell)
		if ok and not ns.IsSecret(isUsable) then
			local short = not ns.IsSecret(noMana) and noMana == true
			usable, castable = isUsable == true or short and rule.noCost ~= nil, isUsable == true or short
		else
			usable, castable = icon.usable ~= false, icon.castable ~= false
		end
	end
	usable = usable or not row.cfg.usable
	if icon.usable ~= usable then
		icon:SetUsable(usable)
	end
	if icon.castable ~= castable then
		icon.castable = castable
		row:Visible(icon)
	end
	Ready(row, icon)
end

local function Overlayed(spell)
	local api = C_SpellActivationOverlay
	if not (spell and api and api.IsSpellOverlayed) then
		return false
	end
	local ok, on = pcall(api.IsSpellOverlayed, spell)
	return ok and not ns.IsSecret(on) and on == true
end

local function ProcAllowed(row, icon)
	return row.cfg.procGlow and Glows() and not icon.hushed
end

local function Proc(row, icon)
	local entry = icon.entry
	local on = false
	if ProcAllowed(row, icon) and entry ~= nil then
		local spell, _, standing = Data.Shown(entry)
		on = Overlayed(spell) or (not standing and entry.spellID ~= spell and Overlayed(entry.spellID))
	end
	Style.SetProc(icon, on)
end

local function Quality(row, icon)
	local entry, rank = icon.entry, nil
	if row.cfg.itemQuality and entry and (entry.categoryID or entry.equipSlot) then
		local item
		if entry.equipSlot then
			local ok, id = pcall(GetInventoryItemID, "player", entry.equipSlot)
			item = ok and id or nil
		else
			item = select(2, CategorySpell(entry))
		end
		if ns.IsSecret(item) then return end
		local get = C_TradeSkillUI and C_TradeSkillUI.GetItemCraftedQualityByItemInfo
		if Finite(item) and type(get) == "function" then
			local ok, quality = pcall(get, item)
			rank = ok and Finite(quality) and quality > 0 and math.min(quality, 5) or nil
		end
	end
	if icon.rank ~= rank then Style.Rank(icon, rank) end
end

local function Hotkey(row, icon)
	local entry, key = icon.entry, nil
	if row.cfg.keybind and entry then
		local spell, _, standing = Data.Shown(entry)
		key = Keys.For(standing and spell or entry.spellID)
	end
	if icon.keyText ~= key then
		icon.keyText = key
		icon:SetHotkey(key)
	end
end

local function Hush(row, icon)
	Row.Face(icon)
	Proc(row, icon)
	Ready(row, icon)
end

local function RefreshCooldownIcon(row, icon)
	Texture(icon.icon, icon.entry)
	Row.Face(icon)
	Usable(row, icon)
	Charges(icon)
	Proc(row, icon)
	Cooldown(row, icon)
	Quality(row, icon)
end

local function OnCooldownDone(cooldown)
	local icon = cooldown:GetParent()
	local row = icon and icon.cooldownsRow
	if row and icon.entry and COOLDOWN_GROUPS[row.group] and Live(row.group) then
		local only = row.cfg.onlyCooling
		if only and icon.settingDuration then
			return
		elseif only and icon.coolingTrusted then
			Cooling(row, icon, false)
		elseif icon.entry.equipSlot or icon.entry.categoryID then
			Cooldown(row, icon)
		else
			SetCooldownState(row, icon, CooldownSpell(icon.entry))
		end
		row:Settle()
	end
end

local function Tint(icon, out, again)
	if out == (icon.outOfRange == true) and not again then return end
	if out then
		local current = Settings.current
		icon:SetTint(current.rangeR, current.rangeG, current.rangeB)
	elseif icon.outOfRange then
		icon:SetTint(1)
	end
	icon.outOfRange = out
end

local function Range(icon)
	local api = C_Spell
	local spell, _, standing
	if icon.entry then spell, _, standing = Data.Shown(icon.entry) end
	local fed = not standing or api and type(api.EnableSpellRangeCheck) == "function"
	local out = false
	if (icon.rule or EMPTY).range and spell and fed and api and type(api.IsSpellInRange) == "function" then
		local ok, inRange = pcall(api.IsSpellInRange, spell)
		out = ok and not ns.IsSecret(inRange) and inRange == false
	end
	Tint(icon, out, true)
end

local function Queued(entry)
	local api, spell = C_Spell, entry and Data.Shown(entry)
	if not (spell and api and type(api.IsCurrentSpell) == "function") then return false end
	local ok, on = pcall(api.IsCurrentSpell, spell)
	return ok and not ns.IsSecret(on) and on == true
end

local function SwingGlow(_, icon)
	local glow = (icon.rule or EMPTY).swingGlow
	if glow and swingLate and not Queued(icon.entry) then
		Style.Glow(icon, icon, "lateGlow", true, Rules.Colour(glow, "glow"))
	elseif icon.lateGlow then
		icon.lateGlow:Stop()
	end
end

local function Sweep(row, icon)
	row:Swing(icon, (icon.rule or EMPTY).swing and swingStart, swingDuration)
end

local function Rule(row, icon, entry)
	local rule = Rules.For(entry)
	if icon.rule ~= rule then
		icon.rule = rule
		row:Look(icon)
	end
end

local function Match(row, icon)
	Rule(row, icon, icon.entry)
	RefreshCooldownIcon(row, icon)
	Range(icon)
	if icon.rule.swing or icon.swingSweep then Sweep(row, icon) end
	if icon.rule.swingGlow or icon.lateGlow then SwingGlow(row, icon) end
	Hotkey(row, icon)
	Uptime.Sync(row, icon)
	row:Visible(icon)
end

local function AssignCooldowns(row, list)
	local only = row.cfg.onlyCooling == true
	for i = 1, only and row.count or 0 do
		local icon = row.icons[i]
		if icon.entry and icon.onCooldown and icon.coolingTrusted and icon.coolingEntry == icon.entry then carried[icon.entry] = true end
	end
	local count = row:SetCount(#list)
	for i = 1, count do
		local icon = row.icons[i]
		if not icon.cooldownsRow then
			icon.cooldownsRow = row
			icon.cooldown:HookScript("OnCooldownDone", OnCooldownDone)
		end
		if icon.entry ~= list[i] then icon.entry, icon.missing = list[i], nil end
		Match(row, icon)
	end
	if only then
		for entry in pairs(carried) do carried[entry] = nil end
	end
	row:Settle()
end

local function GlowIcon(row, icon)
	Ready(row, icon)
	Proc(row, icon)
end

local function OnCombat(event)
	fighting = event == "PLAYER_REGEN_DISABLED"
	if Settings.current.glowsInCombat then
		Each(GlowIcon)
	end
end

local function Late(on)
	swingLate = on
	Each(SwingGlow)
end

local function OnSwing(_, duration, kind)
	local rules, kinds = Settings.current.rules, Enum and Enum.PlayerSwingType
	if not Finite(duration) or duration <= 0 or ns.IsSecret(kind) or kind ~= (kinds and kinds.MainHand or 0) then return end
	swingStart, swingDuration = GetTime(), duration
	Each(Sweep)
	swingStamp = swingStamp + 1
	if rules.swingGlow == "" then return end
	local stamp = swingStamp
	Late(false)
	C_Timer.After(math.max(0, duration - Settings.current.swingWindow), function() if stamp == swingStamp then Late(true) end end)
	C_Timer.After(duration, function() if stamp == swingStamp then Late(false) end end)
end

local function OnQueue()
	if swingLate then Each(SwingGlow) end
end

function Refresh.Start(fail, live, each)
	Fail, Live, Each = fail, live, each
	fighting = InCombatLockdown and InCombatLockdown() == true or false
end

function Refresh.Stop()
	swingStart, swingLate, swingStamp = nil, false, swingStamp + 1
end

Refresh.SetDuration = SetDuration
Refresh.Texture = Texture
Refresh.SpellCooling = SpellCooling
Refresh.Rule = Rule
Refresh.ProcAllowed = ProcAllowed
Refresh.Proc = Proc
Refresh.Tint = Tint
Refresh.Cooldown = Cooldown
Refresh.Charges = Charges
Refresh.Usable = Usable
Refresh.Hotkey = Hotkey
Refresh.Hush = Hush
Refresh.Icon = RefreshCooldownIcon
Refresh.Match = Match
Refresh.Assign = AssignCooldowns
Refresh.OnCombat = OnCombat
Refresh.OnSwing = OnSwing
Refresh.OnQueue = OnQueue
