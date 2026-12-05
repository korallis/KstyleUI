-- Transforms.lua: the costume, food and toy transforms in TRANSFORMS taken off while their switch is on, only out of combat while the game shows auras, so one that lands in combat or while auras are secret comes off when combat ends or the restriction lifts; once auras were seen secret, reads wait for the restriction-change event however soon the game's answer turns false. It listens for auras only while the switch is on. It is a QoL part of its own: it starts and stops with QoL, after the combat log and container opening, and a setting change runs it again only for Hide item transforms.
local _, ns = ...

local K = ns.K

local OWNER = "QoL.transforms"
local GATES = { "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_ENTERING_WORLD" }
local TRANSFORMS = { [24708] = true, [24709] = true, [24710] = true, [24711] = true, [24712] = true, [24713] = true, [24723] = true, [24735] = true, [24736] = true,
	[8213] = true, [8219] = true, [8220] = true, [8221] = true, [8222] = true, [1252576] = true, [30167] = true, [435986] = true, [446098] = true, [446104] = true,
	[1213145] = true, [1214179] = true, [1214281] = true, [1214284] = true, [1220560] = true, [1220561] = true, [1220562] = true, [1220563] = true, [1220564] = true }

local pending, frozen
local listening = false

local function Landed(info)
	if ns.IsSecret(info) or type(info) ~= "table" or ns.IsSecret(info.isFullUpdate) or info.isFullUpdate then return true end
	local added = info.addedAuras
	if ns.IsSecret(added) then return true elseif type(added) ~= "table" then return false end
	for i = 1, #added do
		local aura = added[i]
		if ns.IsSecret(aura) or type(aura) == "table" and (ns.IsSecret(aura.spellId) or TRANSFORMS[aura.spellId]) then return true end
	end
	return false
end

local function AurasSecret()
	local secrets = C_Secrets
	return type(secrets) ~= "table" or select(2, pcall(ns.Ask, secrets.ShouldAurasBeSecret)) ~= false
end

local function Untransform(event, _, info)
	if event == "ADDON_RESTRICTION_STATE_CHANGED" or not frozen then frozen = AurasSecret() end
	if event == "UNIT_AURA" and not (frozen or Landed(info)) or event ~= nil and event ~= "UNIT_AURA" and not pending then return end
	pending = true
	local auras = C_UnitAuras
	if frozen or ns.Ask(InCombatLockdown) ~= false or type(CancelUnitBuff) ~= "function" or type(auras) ~= "table"
		or type(auras.GetBuffDataByIndex) ~= "function" then return end
	pending = false
	local found, i = {}, 0
	repeat
		i = i + 1
		local aura = auras.GetBuffDataByIndex("player", i)
		if ns.IsSecret(aura) or type(aura) == "table" and ns.IsSecret(aura.spellId) then pending = true
		elseif type(aura) == "table" and TRANSFORMS[ns.Number(aura.spellId)] then found[#found + 1] = i end
	until type(aura) == "nil"
	for n = #found, 1, -1 do CancelUnitBuff("player", found[n], "HELPFUL") end
end

local function Transforms()
	local on = ns.running and ns.Get("hideTransforms") or false
	if on ~= listening then
		listening = on
		if on then
			for _, event in ipairs(GATES) do K.Events.Register(OWNER, event, Untransform) end
			K.Events.RegisterUnit(OWNER, "UNIT_AURA", Untransform, "player")
		else
			K.Events.UnregisterAll(OWNER)
			frozen = false
		end
	end
	if on then Untransform() end
end

ns.AddPart({
	name = "transforms",
	Start = Transforms,
	Stop = Transforms,
	Setting = function(key)
		if key == nil or key == "hideTransforms" then Transforms() end
	end,
})
