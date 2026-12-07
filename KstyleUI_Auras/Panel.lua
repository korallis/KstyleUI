-- Panel.lua: the buff and debuff rows, and the optional extra rows built only once switched on: one AuraContainer each on the engine, each its own Layout element that the rows grow from, weapon enchantments on the buff row, the aura-secrecy gate that holds button restyles until auras are readable, and Blizzard's frames, which return in the gamepad interface; Row.lua sets what each row's engine shows.
local _, ns = ...

local K = KstyleUI
local Widgets = K.Widgets
local Model, Button, Tracked, Row = ns.Model, ns.Button, ns.Tracked, ns.Row
local format, concat = string.format, table.concat

local Panel = {}
ns.Panel = Panel

local MODULE = Model.MODULE
local TEMPLATE = "CustomAuraContainerTemplate"
local HOST_LEVEL = 2
local GATE_EVENTS = { "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }
local ENCHANT_EVENTS = { "WEAPON_ENCHANT_CHANGED", "WEAPON_SLOT_CHANGED", "PLAYER_ENTERING_WORLD" }
local INPUT_EVENT = "INPUT_DEVICE_INTERFACE_TRANSITION"
local CALLBACKS = { "SettingChanged", "ThemeChanged", "ScaleChanged", "ProfileChanged", "LayoutChanged", "HudStyleChanged" }
local KIND = Model.KIND
local LAYOUT_TEMPLATE = "DisableUntrustedLayoutScriptsTemplate"
local FALLBACK = {
	buffs = { position = { anchor = "TOPRIGHT", x = -28, y = -390 }, label = K.L["Buffs"] },
	debuffs = { position = { anchor = "TOPRIGHT", x = -28, y = -494 }, label = K.L["Debuffs"] },
	extraBuffs = { position = { anchor = "TOPRIGHT", x = -350, y = -390 }, label = K.L["Extra buff row"] },
	extraDebuffs = { position = { anchor = "TOPRIGHT", x = -350, y = -494 }, label = K.L["Extra debuff row"] },
}

local groups = {}
local listeners = {}
local running, pending, waiting, gamepad = false, false, false, false
local logged = {}

local function Log(message)
	K.DevTest.Log(MODULE, message)
end

local function LogOnce(key, message)
	if not logged[key] then
		logged[key] = true
		Log(message)
	end
end

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

local function Answer(fn)
	local ok, value = pcall(fn)
	if ok and not IsSecret(value) then
		return true, value
	end
	return false
end

function Panel.Gamepad()
	local input = InputUtil
	if type(input) == "table" and type(input.IsGamepadUIEnabled) == "function" then
		local ok, enabled = Answer(input.IsGamepadUIEnabled)
		if ok then
			return enabled == true
		end
	end
	local style, types = C_InputInterfaceStyle, Enum and Enum.InputDeviceInterfaceType
	if type(style) == "table" and type(style.GetCurrentStyle) == "function" and types and types.Gamepad ~= nil then
		local ok, current = Answer(style.GetCurrentStyle)
		if ok then
			return current == types.Gamepad
		end
	end
	LogOnce("input", "the interface style cannot be read; the auras take the keyboard and mouse path")
	return false
end

local function SetGamepad(now)
	if now == gamepad then
		return
	end
	gamepad = now
	if now then
		Log("gamepad interface on: Blizzard's buff frames return for the gamepad's View buffs, and KstyleUI's aura rows hide")
	else
		Log("gamepad interface off: KstyleUI's aura rows return, and Blizzard's buff frames follow the hide setting")
	end
end

function Panel.Open()
	if InCombatLockdown() then
		return false
	end
	local secrets = C_Secrets
	if secrets and type(secrets.ShouldAurasBeSecret) == "function" then
		local ok, secret = pcall(secrets.ShouldAurasBeSecret)
		if not ok or IsSecret(secret) then
			return false
		end
		return secret ~= true
	end
	LogOnce("gate", "C_Secrets.ShouldAurasBeSecret is missing; aura buttons restyle only out of combat")
	return true
end

local function Dispatch(event, ...)
	local list = listeners[event]
	if not list then
		return
	end
	for i = 1, #list do
		K.Call(list[i], event, ...)
	end
end

local function Listen(event, fn)
	local list = listeners[event]
	if list then
		list[#list + 1] = fn
		return true
	end
	local ok, err = pcall(K.Events.Register, MODULE, event, Dispatch)
	if not ok then
		LogOnce("event:" .. event, "could not listen for " .. event .. ": " .. tostring(err))
		return false
	end
	listeners[event] = { fn }
	return true
end

local function StopWaiting()
	waiting = false
end

local function RestyleButtons(desc)
	if not Panel.Open() then
		Panel.Wait()
		return
	end
	for _, entry in ipairs(desc.buttons) do
		K.Call(Button.Style, entry, desc.ctx)
	end
end

function Panel.Flush()
	if not (running and pending) then
		StopWaiting()
		return
	end
	if not Panel.Open() then
		return
	end
	pending = false
	StopWaiting()
	for _, name in ipairs(Model.GROUPS) do
		local desc = groups[name]
		if desc and not desc.failed and not desc.off then
			RestyleButtons(desc)
		end
	end
end

local flushQueued, enchantsQueued = false, false

local function QueuedFlush()
	flushQueued = false
	Panel.Flush()
end

local function OnGateEvent()
	if waiting and not flushQueued then
		flushQueued = true
		C_Timer.After(0, QueuedFlush)
	end
end

function Panel.Wait()
	pending = true
	if waiting or not running then
		return
	end
	waiting = true
	Log("restyling the aura buttons waits until aura data is no longer secret")
end

local function Init(desc, button)
	local entry = Button.Create(button, KIND[desc.name] == "debuffs")
	desc.buttons[#desc.buttons + 1] = entry
	Button.Style(entry, desc.ctx)
end

function Panel.Group(name)
	return groups[name]
end

local function ShowHost(desc)
	local shown = desc.holder:IsShown()
	local faded = not shown and running and desc.ctx.hiddenAlpha or 0
	desc.host:SetShown((shown or faded > 0) and not gamepad and not desc.off)
	if faded > 0 then
		desc.host:SetAlpha(faded)
	end
end

local function LayoutFrame(parent)
	local ok, frame = pcall(CreateFrame, "Frame", nil, parent, LAYOUT_TEMPLATE)
	if ok and type(frame) == "table" then
		return frame
	end
	LogOnce("layout-template", LAYOUT_TEMPLATE .. " is missing; the rows anchor to the engine's containers without it")
	return CreateFrame("Frame", nil, parent)
end

local function Fade(desc)
	desc.host:SetAlpha(desc.holder:GetAlpha())
	ShowHost(desc)
end

local function Follow(desc)
	local host, holder = desc.host, desc.holder
	host:SetScale(holder:GetScale())
	host:SetFrameStrata(holder:GetFrameStrata())
	host:SetFrameLevel(holder:GetFrameLevel() + HOST_LEVEL)
	Fade(desc)
end

local function Mirror(desc)
	local host, holder = desc.host, desc.holder
	host:ClearAllPoints()
	host:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	host:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
	Follow(desc)
	hooksecurefunc(holder, "SetScale", function() Follow(desc) end)
	hooksecurefunc(holder, "SetFrameStrata", function() Follow(desc) end)
	for _, method in ipairs({ "SetAlpha", "Show", "Hide", "SetShown" }) do
		hooksecurefunc(holder, method, function() Fade(desc) end)
	end
end

local function AddEnchants(desc)
	local container, slots = desc.container, AuraContainerItemEnchantmentSlot
	if type(container.AddItemEnchantment) ~= "function" or type(slots) ~= "table" then
		Log("weapon enchantments are not available on this client")
		return
	end
	local wanted = {
		{ "MainHand", INVSLOT_MAINHAND },
		{ "OffHand", INVSLOT_OFFHAND },
		{ "Ranged", INVSLOT_RANGED },
	}
	for _, slot in ipairs(wanted) do
		local id = slots[slot[1]]
		if id ~= nil then
			local ok, err = pcall(container.AddItemEnchantment, container, id, {
				initializeFrame = function(button)
					K.Call(Init, desc, button)
				end,
			})
			if ok then
				desc.enchants[#desc.enchants + 1] = { slot = id, inventory = slot[2] }
			else
				Log("the " .. slot[1] .. " weapon enchantment slot failed: " .. tostring(err))
			end
		end
	end
	Log(format("%d weapon enchantment slots join the buffs", #desc.enchants))
end

local function Register(desc)
	local key = Model.KEYS[desc.name]
	local Layouts = K.Setup and K.Setup.Layouts
	local position, label = FALLBACK[desc.name].position, FALLBACK[desc.name].label
	if Layouts and Layouts.Default and Layouts.Element then
		local ok, default = pcall(Layouts.Default, key)
		local element = Layouts.Element(key)
		if ok and default then
			position = default
		end
		if element and element.label then
			label = element.label
		end
	end
	desc.holder:SetSize(desc.ctx.footWidth, desc.ctx.footHeight)
	Widgets.Place(desc.holder, key, position, { label = label, module = MODULE, scalable = true })
end

local function Build(name)
	local root = K.Scale.Root()
	local host = LayoutFrame(root)
	local desc = { name = name, host = host, buttons = {}, enchants = {} }
	local ok, container = pcall(CreateFrame, "AuraContainer", nil, host, TEMPLATE)
	if ok and container then
		Widgets.KeepOut(container)
	end
	if not ok or type(container) ~= "table" or type(container.AddAuraGroup) ~= "function" then
		host:Hide()
		desc.failed = true
		Log("the AuraContainer engine is not available for " .. name .. " (" .. tostring(ok and "no " .. TEMPLATE or container) .. "); Blizzard's frame stays")
		return desc
	end
	desc.container = container
	desc.ctx = Row.Context(desc)
	local added, err = Row.AddGroup(desc, function(button)
		K.Call(Init, desc, button)
	end)
	if not added then
		host:Hide()
		desc.failed = true
		Log("AuraContainer refused the " .. name .. " group (" .. tostring(err) .. "); Blizzard's frame stays")
		return desc
	end
	if name == "buffs" then
		AddEnchants(desc)
	end
	desc.holder = CreateFrame("Frame", nil, root)
	desc.chip = Row.NewChip(desc)
	Mirror(desc)
	Register(desc)
	Log(format("%s: %d aura buttons on the AuraContainer engine", name, #desc.buttons))
	return desc
end

local function Apply(desc, relayout)
	desc.ctx = Row.Context(desc)
	local ctx, holder = desc.ctx, desc.holder
	K.Call(Row.ApplyContainer, desc)
	local w, h = holder:GetSize()
	if w ~= ctx.footWidth or h ~= ctx.footHeight then
		holder:SetSize(ctx.footWidth, ctx.footHeight)
		relayout = true
	end
	if relayout and K.Layout and K.Layout.Restore then
		K.Layout.Restore(Model.KEYS[desc.name])
	end
	RestyleButtons(desc)
	ShowHost(desc)
end

local function ApplyAll(relayout)
	for _, name in ipairs(Model.GROUPS) do
		local desc = groups[name]
		if desc and not desc.failed and not desc.off then
			Apply(desc, relayout)
		end
	end
	ns.Reminder.Sync(running)
end

local function BlizzardFrame(name)
	if name == "buffs" then
		return BuffFrame
	end
	return DebuffFrame
end

local function Blizzard()
	local hide = running and not gamepad and K.Store.Module(MODULE).hideBlizzard ~= false
	for i = 1, 2 do
		local name = Model.GROUPS[i]
		local desc = groups[name]
		local frame = BlizzardFrame(name)
		if hide and desc and not desc.failed then
			K.Safe.HideBlizzard(frame)
		else
			K.Safe.RestoreBlizzard(frame)
		end
	end
end

local function OnSetting(_, module, key)
	if module ~= MODULE or key == "enabled" then
		return
	end
	if key == "hideBlizzard" then
		Blizzard()
		return
	end
	local row = key:match("^(%a+)%.enabled$")
	if row and KIND[row] then
		K.Combat.Queue(Panel.SyncRows)
		return
	end
	ApplyAll(false)
end

local OWN_KEYS = {}
for _, key in pairs(Model.KEYS) do
	OWN_KEYS[key] = true
end

local HANDLERS = {
	HudStyleChanged = function() ApplyAll(false) end,
	SettingChanged = OnSetting,
	ThemeChanged = function()
		ApplyAll(false)
	end,
	ScaleChanged = function()
		ApplyAll(true)
	end,
	ProfileChanged = function()
		K.Combat.Queue(Panel.SyncRows)
		ApplyAll(true)
		Blizzard()
	end,
	LayoutChanged = function(_, key)
		if OWN_KEYS[key] then
			ApplyAll(false)
		end
	end,
}

local function ApplyEnchants()
	enchantsQueued = false
	local desc = groups.buffs
	if not (running and desc and not desc.failed) then
		return
	end
	Row.Recount(desc)
end

local function OnEnchant()
	local desc = groups.buffs
	if enchantsQueued or not desc or desc.failed or Row.EnchantSlots(desc) == 0 then
		return
	end
	enchantsQueued = true
	C_Timer.After(0, ApplyEnchants)
end

local function OnTracked()
	local read, key
	for name, desc in pairs(groups) do
		if running and KIND[name] == "buffs" and not desc.failed and not desc.off and desc.tracked ~= false then
			if not read then
				read = { Tracked.Set() }
				key = Row.TrackedKey(read)
			end
			if desc.tracked ~= key then K.Call(Row.ApplyGroup, desc, read) end
		end
	end
end

local function Refresh()
	if not running then
		return
	end
	SetGamepad(Panel.Gamepad())
	for _, name in ipairs(Model.GROUPS) do
		local desc = groups[name]
		if desc and not desc.failed then
			ShowHost(desc)
		end
	end
	Blizzard()
end

local function Active(name)
	local s = K.Store.Module(MODULE)[name]
	return KIND[name] == name or (type(s) == "table" and s.enabled == true)
end

local function SetRow(name)
	local on = running and Active(name)
	local desc = groups[name]
	if on and not desc then
		desc = Build(name)
		groups[name] = desc
	end
	if not desc or desc.failed then
		return desc
	end
	desc.off = not on
	desc.holder:SetShown(on)
	if K.Layout and K.Layout.SetLive then
		K.Layout.SetLive(Model.KEYS[name], on)
	end
	return desc
end

function Panel.SyncRows()
	for _, name in ipairs(Model.GROUPS) do
		if KIND[name] ~= name then
			local before = groups[name] and groups[name].off
			local desc = SetRow(name)
			if desc and not desc.failed and desc.off ~= before then
				if desc.off then ShowHost(desc) else Apply(desc, true) end
			end
		end
	end
end

local function OnTransition()
	K.Combat.Queue(Refresh)
end

function Panel.Enable()
	running = true
	pending = false
	listeners = {}
	SetGamepad(Panel.Gamepad())
	for _, name in ipairs(Model.GROUPS) do
		SetRow(name)
	end
	ApplyAll(true)
	Blizzard()
	for _, event in ipairs(ENCHANT_EVENTS) do
		Listen(event, OnEnchant)
	end
	Listen(INPUT_EVENT, OnTransition)
	for _, event in ipairs(GATE_EVENTS) do
		Listen(event, OnGateEvent)
	end
	Tracked.Listen(OnTracked, Listen)
	for _, name in ipairs(CALLBACKS) do
		K.Callbacks.Register(name, MODULE, HANDLERS[name])
	end
end

function Panel.Disable()
	running = false
	ns.Reminder.Sync(false)
	StopWaiting()
	for _, name in ipairs(Model.GROUPS) do
		local desc = groups[name]
		if desc and not desc.failed then
			desc.holder:Hide()
		end
	end
	Blizzard()
end

function Panel.Status()
	local built, failed = {}, {}
	for _, name in ipairs(Model.GROUPS) do
		local desc = groups[name]
		if desc and desc.failed then
			failed[#failed + 1] = name
		elseif desc and not desc.off then
			built[#built + 1] = format("%s %d", name, #desc.buttons)
		end
	end
	if #failed > 0 then
		return false, "no AuraContainer for " .. concat(failed, ", ") .. "; Blizzard's frames kept"
	end
	local path = gamepad and "; gamepad interface, so Blizzard's frames show" or ""
	return true, "aura buttons: " .. concat(built, ", ") .. path
end
