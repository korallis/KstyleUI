-- Meters.lua: registers the Meters module, runs its parts through KstyleUI.Parts and shares one event frame between them.
local _, ns = ...

local K = KstyleUI
local MODULE = ns.MODULE

local function Start(part)
	part:Start()
end

local function Stop(part)
	ns.UnwatchAll(part)
	part:Stop()
end

local parts = K.Parts.New({ ns.Damage, ns.Damage2, ns.Threat, ns.Swing, ns.Timer, ns.History }, Start, Stop)
local watchers = {}
local running = false

local scratch, depth = {}, 0

local function Dispatch(event, ...)
	local list = watchers[event]
	if not list then
		return
	end
	depth = depth + 1
	local copy = scratch[depth]
	if not copy then
		copy = {}
		scratch[depth] = copy
	end
	local n = #list
	for i = 1, n do
		copy[i] = list[i]
	end
	for i = 1, n do
		local part = copy[i]
		copy[i] = nil
		K.Call(part.OnEvent, part, event, ...)
	end
	depth = depth - 1
end

function ns.Watch(part, event, unit)
	if not running then
		return
	end
	local list = watchers[event]
	if not list then
		list = {}
		watchers[event] = list
	end
	for i = 1, #list do
		if list[i] == part then
			return
		end
	end
	list[#list + 1] = part
	if #list == 1 and unit then
		K.Events.RegisterUnit(MODULE, event, Dispatch, unit)
	elseif #list == 1 then
		K.Events.Register(MODULE, event, Dispatch)
	end
end

function ns.Unwatch(part, event)
	local list = watchers[event]
	if not list then
		return
	end
	for i = #list, 1, -1 do
		if list[i] == part then
			table.remove(list, i)
		end
	end
	if #list == 0 then
		watchers[event] = nil
		if running then
			K.Events.Unregister(MODULE, event)
		end
	end
end

function ns.UnwatchAll(part)
	local events = {}
	for event in pairs(watchers) do
		events[#events + 1] = event
	end
	for _, event in ipairs(events) do
		ns.Unwatch(part, event)
	end
end

function ns.IsRunning()
	return running
end

local function YieldDamage()
	local settings = K.Store.Module(MODULE)
	ns.damageOverlap = #K.Setup.Integrations.Detected(MODULE) > 0
	if not settings.overlapDamage and ns.damageOverlap then
		settings.damage.shown = false
		settings.overlapDamage = true
	end
end

local function Apply(part, section)
	if section == nil or section == part.section then
		part:Apply()
	end
end

local function ApplyAll()
	YieldDamage()
	parts.Each(Apply)
end

local function OnSetting(_, module, key)
	if module ~= MODULE or not running then
		return
	end
	local section = type(key) == "string" and key:match("^(%w+)%.") or nil
	if section == "roles" or section == "damage" or section == "damage2" then
		section = nil
	end
	parts.Each(Apply, section)
end

local function Resize(part, key)
	if part.Resized and (part.key == key or key == "meters.damage" and part == ns.Threat) then
		part:Resized()
	end
end

local function OnLayout(_, key)
	parts.Each(Resize, key)
end

local function Docked(part, key)
	if key == "meters.damage" and part.DamageDockChanged then
		part:DamageDockChanged()
	end
end

local function OnDock(_, key)
	parts.Each(Docked, key)
end

_G.BINDING_HEADER_KSTYLEUI_ACTIONBARS = "KstyleUI"
_G["BINDING_NAME_CLICK KstyleUI_MetersReset:LeftButton"] = K.L["Reset meter data"]
_G["BINDING_NAME_CLICK KstyleUI_MetersToggle:LeftButton"] = K.L["Show or hide meters"]

local keys
local function Keys()
	if keys then return end
	keys = true
	CreateFrame("Button", "KstyleUI_MetersReset"):SetScript("OnClick", function()
		if running then ns.ResetMeters() end
	end)
	CreateFrame("Button", "KstyleUI_MetersToggle"):SetScript("OnClick", function()
		if not running then return end
		ns.windowsHidden = not ns.windowsHidden
		ApplyAll()
	end)
end

local function Enable()
	YieldDamage()
	running = true
	Keys()
	parts.Start()
	K.Callbacks.Register("SettingChanged", MODULE, OnSetting)
	K.Callbacks.Register("ThemeChanged", MODULE, ApplyAll)
	K.Callbacks.Register("ScaleChanged", MODULE, ApplyAll)
	K.Callbacks.Register("ProfileChanged", MODULE, ApplyAll)
	K.Callbacks.Register("PlayerRoleChanged", MODULE, ApplyAll)
	K.Callbacks.Register("LayoutChanged", MODULE, OnLayout)
	K.Callbacks.Register("DockChanged", MODULE, OnDock)
end

local function Disable()
	parts.Stop()
	running = false
	ns.windowsHidden = nil
end

K.Modules.Register({ name = MODULE, defaults = ns.defaults, Enable = Enable, Disable = Disable })
K.Options.Register(MODULE, ns.Schema)
