-- Uptime.lua: Debuff timers, the time left on the player's own debuff on the target from a mirrored cooldown icon's spell, drawn by Blizzard's aura engine over the icon while the spell is not cooling.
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
local EMPTY = Rules.EMPTY

local layers = {}
local waiting = {}
local listening, available = false, true
local Live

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
	if not (entry and cfg.debuffTimers) or cfg.onlyCooling or cfg.countOnly then return nil end
	if entry.equipSlot or entry.categoryID or entry.hideAura then return nil end
	return Spells(entry)
end

local function OnTarget()
	for _, layer in pairs(layers) do
		if layer.on then layer.container:UpdateAllAuras() end
	end
end

local function Relisten()
	local on = false
	for _, layer in pairs(layers) do on = on or layer.on end
	if on == listening then return end
	listening = on
	if on then
		K.Events.Register(OWNER, "PLAYER_TARGET_CHANGED", OnTarget)
	else
		K.Events.Unregister(OWNER, "PLAYER_TARGET_CHANGED")
	end
end

local Thaw

local function Wait(row, icon)
	if next(waiting) == nil then
		K.Events.Register(OWNER, "PLAYER_REGEN_ENABLED", Thaw)
		K.Events.Register(OWNER, "ADDON_RESTRICTION_STATE_CHANGED", Thaw)
	end
	waiting[icon] = row
end

local function Build(row, icon, ids)
	local made, container = pcall(CreateFrame, "AuraContainer", nil, icon, TEMPLATE)
	if not made or type(container) ~= "table" or type(container.AddAuraSlot) ~= "function" then
		if InCombatLockdown() then
			ns.LogOnce("uptime-combat", "a debuff timer could not be made in combat; it waits for combat to end")
			Wait(row, icon)
		else
			available = false
			ns.LogOnce("uptime-missing", "the AuraContainer engine (" .. TEMPLATE .. ") is unavailable, so cooldown icons show no debuff timers: " .. tostring(container))
		end
		return nil
	end
	local level = icon.cooldown:GetFrameLevel() + 1
	local gate = CreateFrame("Frame", nil, icon)
	gate:SetAllPoints(icon)
	gate:SetFrameLevel(level)
	gate:SetAlpha(0)
	Widgets.KeepOut(container)
	container:SetParent(gate)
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
	return { gate = gate, container = container, cooldown = cooldown, shown = false }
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
	if key and not layer then
		if not available then return end
		layer = Build(row, icon, ids)
		if not layer then return end
		layers[icon] = layer
	elseif layer and key and layer.key ~= key then
		layer.container:SetAuraSlotCandidateFilters(SLOT, { includeSpellIDs = ids })
	end
	if not layer then return end
	layer.key = key
	if layer.on ~= (key ~= nil) then
		layer.on = key ~= nil
		layer.container:SetEnabled(layer.on)
		Relisten()
	end
	if not layer.styled then Style(row, icon, layer) end
end

function Uptime.Gate(icon)
	local layer = layers[icon]
	if not layer then return end
	local shown = layer.on == true and layer.key == icon.uptimeWant and not icon.onCooldown
	if layer.shown ~= shown then
		layer.shown = shown
		layer.gate:SetAlpha(shown and 1 or 0)
	end
end

function Uptime.Sync(row, icon)
	local key, ids = Wanted(row, icon)
	local layer = layers[icon]
	icon.uptimeWant = key
	if layer and layer.key == key and layer.styled then
		Uptime.Gate(icon)
		return
	end
	if not layer and not key then return end
	if Auras.Secret() then
		Wait(row, icon)
	else
		Apply(row, icon, key, ids)
	end
	Uptime.Gate(icon)
end

function Uptime.Look(row, icon)
	local layer = layers[icon]
	if not layer then return end
	layer.styled = false
	if Auras.Secret() then
		Wait(row, icon)
	else
		Style(row, icon, layer)
	end
end

function Thaw()
	if Auras.Secret() then return end
	K.Events.Unregister(OWNER, "PLAYER_REGEN_ENABLED")
	K.Events.Unregister(OWNER, "ADDON_RESTRICTION_STATE_CHANGED")
	local work = waiting
	waiting = {}
	for icon, row in pairs(work) do
		if Live(row.group) then Uptime.Sync(row, icon) end
	end
end

function Uptime.Start(live)
	Live = live
	Relisten()
end

function Uptime.Stop()
	K.Events.UnregisterAll(OWNER)
	listening = false
	waiting = {}
	if Auras.Secret() then return end
	for _, layer in pairs(layers) do
		if layer.on then
			layer.on = false
			layer.key = nil
			layer.container:SetEnabled(false)
		end
	end
end
