-- Uptime.lua: Debuff timers, the time left on the player's own debuff on the target from a mirrored cooldown icon's spell, drawn by Blizzard's aura engine over the icon while the spell is not cooling, and kept hidden after each target reread until the engine has rebuilt its slot.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Auras, Rules = ns.Auras, ns.Rules

local Uptime = {}
ns.Uptime = Uptime

local OWNER = ns.MODULE .. ":uptime"
local TEMPLATE = "CustomAuraContainerTemplate"
local FILTER = "HARMFUL|PLAYER"
local SLOT = "uptime"
local SWIPE_ALPHA = 0.65
local SETTLE_UPDATES = 2
local EMPTY = Rules.EMPTY

local layers, holders, waiting = {}, {}, {}
local listening, thawing, available = false, false, true
local Live, Broken

local function Spells(entry)
	local ids, list = {}, {}
	local function Add(id)
		if type(id) == "number" and not ns.IsSecret(id) and not ids[id] then
			ids[id] = true
			list[#list + 1] = id
		end
	end
	Add(entry.spellID)
	Add(entry.overrideSpellID)
	Add(entry.tooltipSpellID)
	for _, id in ipairs(entry.linked or EMPTY) do Add(id) end
	if #list == 0 then return nil end
	table.sort(list)
	return table.concat(list, ","), ids
end

local function Wanted(row, icon)
	local cfg, entry = row.cfg, icon.entry
	if not (entry and cfg.debuffTimers and Live and Live(row.group)) or cfg.onlyCooling or cfg.countOnly then return nil end
	if entry.equipSlot or entry.categoryID or entry.hideAura then return nil end
	return Spells(entry)
end

local function Current(layer)
	return layer.on and layer.key == layer.icon.uptimeWant
end

local function Covered(icon)
	return icon.onCooldown or icon.recharging and icon.rechargeTimed and (icon.rechargeNumbers or icon.rechargeSwipe)
end

local function Reveal(layer, shown)
	layer.shown = shown
	layer.gate:SetAlpha(shown and not layer.settling and 1 or 0)
end

local function Unhold(layer)
	layer.settling = nil
	layer.gate:SetScript("OnUpdate", nil)
end

function Uptime.Gate(icon)
	local layer = layers[icon]
	if not layer then return end
	local current = available and Current(layer)
	if layer.settling and not current then Unhold(layer) end
	local shown = current and not Covered(icon) or false
	if layer.shown ~= shown then Reveal(layer, shown) end
end

local function Guarded(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then Broken(err) end
end

local function Settle(gate)
	local layer = layers[gate:GetParent()]
	if layer.settling > 1 then
		layer.settling = layer.settling - 1
		return
	end
	Unhold(layer)
	Reveal(layer, layer.shown)
end

local function Reread(layer)
	layer.settling = SETTLE_UPDATES
	layer.gate:SetAlpha(0)
	layer.gate:SetScript("OnUpdate", Settle)
	Guarded(layer.container.UpdateAllAuras, layer.container)
end

local function OnTarget()
	for _, layer in pairs(layers) do
		if available and Current(layer) and layer.gate:IsVisible() then Reread(layer) end
	end
end

local function Relisten()
	local on = false
	if available then
		for _, layer in pairs(layers) do on = on or layer.on and layer.icon.uptimeWant ~= nil end
	end
	if on == listening then return end
	listening = on
	if on then
		K.Events.Register(OWNER, "PLAYER_TARGET_CHANGED", OnTarget)
	else
		K.Events.Unregister(OWNER, "PLAYER_TARGET_CHANGED")
	end
end

local Thaw

local function Defer()
	if thawing then return end
	thawing = true
	K.Events.Register(OWNER, "PLAYER_REGEN_ENABLED", Thaw)
	K.Events.Register(OWNER, "ADDON_RESTRICTION_STATE_CHANGED", Thaw)
end

local function Wait(row, icon)
	Defer()
	waiting[icon] = row
end

local function Release()
	Relisten()
	if Auras.Secret() then
		Defer()
		return
	end
	local refused = false
	for _, layer in pairs(layers) do
		if pcall(layer.container.SetEnabled, layer.container, false) then
			layer.on = false
		else
			refused = true
		end
	end
	if refused then Defer() end
end

local function Stop(key, message)
	available = false
	ns.LogOnce(key, message)
	for _, layer in pairs(layers) do
		Unhold(layer)
		Reveal(layer, false)
	end
	Release()
end

function Broken(err)
	Stop("uptime-error", "debuff timers stopped after an error: " .. tostring(err))
end

local function Holder(icon)
	local gate = holders[icon]
	if not gate then
		gate = CreateFrame("Frame", nil, icon)
		gate:SetAllPoints(icon)
		gate:SetFrameLevel(icon.cooldown:GetFrameLevel() + 1)
		gate:SetAlpha(0)
		holders[icon] = gate
	end
	return gate
end

local function Assemble(icon, gate, container, ids)
	local level = gate:GetFrameLevel()
	Widgets.KeepOut(container)
	container:SetAllPoints(gate)
	container:SetFrameLevel(level)
	container:SetUnit("target")
	local button = container:AddAuraSlot(SLOT, FILTER, { candidateFilters = { includeSpellIDs = ids } })
	pcall(button.EnableMouse, button, false)
	button:SetAllPoints(icon)
	button:SetFrameLevel(level)
	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints(icon.icon)
	cooldown:SetFrameLevel(level)
	cooldown:SetSwipeColor(Widgets.Rgba("black", SWIPE_ALPHA))
	cooldown:SetReverse(true)
	cooldown:SetDrawEdge(false)
	cooldown:SetDrawBling(false)
	button:SetDurationCooldown(cooldown)
	return cooldown
end

local function Build(row, icon, ids)
	local gate = Holder(icon)
	local made, container = pcall(CreateFrame, "AuraContainer", nil, gate, TEMPLATE)
	if not made or type(container) ~= "table" or type(container.AddAuraSlot) ~= "function" then
		if InCombatLockdown() then
			ns.LogOnce("uptime-combat", "a debuff timer could not be made in combat; it waits for combat to end")
			Wait(row, icon)
		else
			Stop("uptime-missing", "the AuraContainer engine (" .. TEMPLATE .. ") is unavailable, so cooldown icons show no debuff timers: " .. tostring(container))
		end
		return nil
	end
	return { icon = icon, gate = gate, container = container, cooldown = Assemble(icon, gate, container, ids), shown = false }
end

local function Rekey(layer, ids)
	local container = layer.container
	container:SetAuraSlotEnabled(SLOT, false)
	container:SetAuraSlotCandidateFilters(SLOT, { includeSpellIDs = ids })
	container:SetAuraSlotEnabled(SLOT, true)
end

local function Style(row, icon, layer)
	local cfg, rule = row.cfg, icon.rule or EMPTY
	local cooldown = layer.cooldown
	cooldown:SetDrawSwipe(cfg.swipe and not rule.noSwipe and not cfg.numbersOnly)
	cooldown:SetSwipeTexture((Tokens.Texture(icon.medRound and "dot" or "iconMask")))
	cooldown:SetHideCountdownNumbers(not cfg.timer)
	row:StyleTimer(cooldown, icon)
	layer.styled = true
end

local function Apply(row, icon, key, ids)
	local layer = layers[icon]
	if not layer then
		if not key then return end
		layer = Build(row, icon, ids)
		if not layer then return end
		layers[icon] = layer
	elseif key and layer.key ~= key then
		Rekey(layer, ids)
	end
	layer.key = key
	local on = key ~= nil
	if layer.on ~= on then
		layer.container:SetEnabled(on)
		layer.on = on
		Relisten()
	end
	if on and not layer.styled then Style(row, icon, layer) end
end

function Uptime.Sync(row, icon)
	local key, ids = Wanted(row, icon)
	local was = icon.uptimeWant
	icon.uptimeWant = key
	local layer = layers[icon]
	local owed, missed
	if layer then
		owed = layer.key ~= key or key ~= nil and not layer.styled
		missed = was ~= key and layer.on and layer.key == key
	else
		owed = key ~= nil
	end
	if available and owed then
		if Auras.Secret() then
			Wait(row, icon)
		else
			Guarded(Apply, row, icon, key, ids)
		end
	end
	if was ~= key then Relisten() end
	if available and missed then Reread(layer) end
	Uptime.Gate(icon)
end

function Uptime.Look(row, icon)
	local layer = layers[icon]
	if not (layer and available) then return end
	layer.styled = false
	if not (layer.on and Wanted(row, icon) == layer.key) then return end
	if Auras.Secret() then
		Wait(row, icon)
	else
		Guarded(Style, row, icon, layer)
	end
	Uptime.Gate(icon)
end

function Uptime.SyncRow(row)
	for _, icon in ipairs(row.icons) do Uptime.Sync(row, icon) end
end

function Thaw()
	if Auras.Secret() then return end
	thawing = false
	K.Events.Unregister(OWNER, "PLAYER_REGEN_ENABLED")
	K.Events.Unregister(OWNER, "ADDON_RESTRICTION_STATE_CHANGED")
	local work = waiting
	waiting = {}
	if not available then
		Release()
		return
	end
	for icon, row in pairs(work) do Uptime.Sync(row, icon) end
end

function Uptime.Start(live)
	Live = live
end
