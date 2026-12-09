-- Frames.lua: the module's Enable and Disable: builds the headers once, applies the settings out of combat, places the holders with Layout, listens for group events and stands down for the gamepad interface.
local _, ns = ...

local K = KstyleUI
local Settings, Headers, Unit, Style, Blizzard = ns.Settings, ns.Headers, ns.Unit, ns.Style, ns.Blizzard

local Frames = { running = false, gamepad = false }
ns.Frames = Frames

local MODULE = Settings.MODULE
local KINDS = { "party", "raid" }
local KEYS = Headers.KEYS
local BLIZZARD_ADDON = "Blizzard_CompactRaidFrames"

local registered = false
local queued = false
local settling = false

local function Log(message)
	K.DevTest.Log(MODULE, message)
end

function Frames.Active()
	return Frames.running and not Frames.gamepad
end

local function Register()
	local Layouts = K.Setup and K.Setup.Layouts
	local scale = Layouts and Layouts.PartyScale() or 1
	if registered == scale then return end
	local first = not registered
	registered = scale
	for _, kind in ipairs(KINDS) do
		local key = KEYS[kind]
		local holder = Headers.holders[kind]
		local element = Layouts and Layouts.Element(key)
		local position = Layouts and Layouts.Default(key) or { anchor = "TOPLEFT", x = 0, y = 0 }
		if kind == "party" and scale ~= holder:GetScale() then holder:SetScale(scale) end
		if first or kind == "party" then
			K.Widgets.Place(holder, key, position, {
				label = element and element.label or key,
				module = MODULE,
				scalable = true,
			})
		end
	end
end

local function Restore()
	if K.Layout and K.Layout.Restore then
		for _, kind in ipairs(KINDS) do
			K.Layout.Restore(KEYS[kind])
		end
	end
end

local function ApplySecure()
	local cfg = Settings.Refresh()
	Register()
	Restore()
	Style.BeginPass()
	Headers.ApplyParty(cfg.party)
	Headers.ApplyRaid(cfg.raid)
	Unit.ForEach(Style.ApplyIfMissed)
	Restore()
	Unit.RefreshAll()
end

local function ApplyFrames()
	if not Frames.Active() then
		return
	end
	if InCombatLockdown() then
		if not queued then
			queued = true
			K.Combat.Queue(function()
				queued = false
				if Frames.Active() then
					ApplySecure()
				end
			end)
		end
		return
	end
	ApplySecure()
end

function Frames.Apply()
	ApplyFrames()
	ns.Readouts.Refresh()
end

local function Restyle()
	Settings.Refresh()
	Unit.ForEach(Style.Apply)
	Unit.RefreshAll()
end

local function Rescale()
	if InCombatLockdown() then
		Restyle()
	end
	Frames.Apply()
end

local function OnSetting(_, module, key)
	if module ~= MODULE then
		return
	end
	Settings.Refresh()
	if type(key) == "string" and key:match("^blizzard%.") then
		Blizzard.Apply(Frames.Active())
		return
	end
	if ns.Reminders.Decides(key) then
		ns.Reminders.Refresh()
		return
	end
	ns.Reminders.Sync(type(key) == "string" and key:match("^reminders%.") ~= nil)
	Frames.Apply()
end

local function OnProfile()
	Settings.Refresh()
	ns.Reminders.Sync(true)
	Blizzard.Apply(Frames.Active())
	Frames.Apply()
end

local function OnLayout(_, key)
	if key == KEYS.party or key == KEYS.raid then
		Rescale()
	end
end

local function FlushRoster()
	local sizes = Unit.FlushRoster()
	ns.Readouts.Refresh()
	ns.Slots.RolesChanged()
	ns.AutoLayout.Check(sizes)
	ns.Extras.RosterChanged()
end

local function Listen()
	local Events, Callbacks = K.Events, K.Callbacks
	Events.Register(MODULE, "GROUP_ROSTER_UPDATE", function()
		Unit.RosterChanged(FlushRoster)
		ns.Reminders.Refresh()
		Headers.Resort()
	end)
	Events.Register(MODULE, "PLAYER_ENTERING_WORLD", function()
		Unit.RefreshAll()
		ns.Reminders.Refresh()
	end)
	Events.Register(MODULE, "PLAYER_TARGET_CHANGED", Unit.TargetAll)
	Events.Register(MODULE, "ADDON_LOADED", function(_, addon)
		if addon == BLIZZARD_ADDON then
			Blizzard.Apply(Frames.Active())
		end
	end)
	Events.Register(MODULE, "INPUT_DEVICE_INTERFACE_TRANSITION", Frames.OnTransition)
	local extras, order = {}, {}
	for _, extra in ipairs(Frames.events) do
		local list = extras[extra.event]
		if not list then
			list = {}
			extras[extra.event] = list
			order[#order + 1] = extra.event
		end
		list[#list + 1] = extra.fn
	end
	for _, event in ipairs(order) do
		local list = extras[event]
		Events.Register(MODULE, event, #list == 1 and list[1] or function(...)
			for i = 1, #list do
				K.Call(list[i], ...)
			end
		end)
	end
	Callbacks.Register("SettingChanged", MODULE, OnSetting)
	Callbacks.Register("ProfileChanged", MODULE, OnProfile)
	Callbacks.Register("ThemeChanged", MODULE, Restyle)
	Callbacks.Register("ScaleChanged", MODULE, Rescale)
	Callbacks.Register("LayoutChanged", MODULE, OnLayout)
end

Frames.events = { { event = "PLAYER_ROLES_ASSIGNED", fn = Unit.RolesChanged }, { event = "PLAYER_ROLES_ASSIGNED", fn = Headers.Resort },
	{ event = "ZONE_CHANGED_NEW_AREA", fn = Headers.Resort }, { event = "UNIT_NAME_UPDATE", fn = function(_, unit)
		if not Unit.IsSecret(unit) and type(unit) == "string" and (unit == "player" or unit:find("^party%d") or unit:find("^raid%d")) then Headers.Resort() end
	end } }

local function Start()
	Headers.Show()
	ApplySecure()
end

local function FollowUnits(on)
	Unit.running = on
	Unit.ListenAll()
	local changed = Unit.changed
	Unit.ForEach(function(f)
		for i = 1, #changed do
			changed[i](f)
		end
	end)
	ns.Reminders.Sync()
end

local function Settle()
	settling = false
	if Frames.running then
		Headers.Build()
	end
	if Frames.Active() then
		FollowUnits(true)
		Start()
	else
		Headers.Stop()
		FollowUnits(false)
	end
end

local function Converge()
	if not InCombatLockdown() then
		Settle()
	elseif not settling then
		settling = true
		K.Combat.Queue(Settle)
	end
end

local function Follow()
	Blizzard.Apply(Frames.Active())
	Converge()
end

local function FollowGamepad()
	local gamepad = Blizzard.GamepadStyle()
	if gamepad == Frames.gamepad then
		return
	end
	Frames.gamepad = gamepad
	ns.Reminders.Sync()
	if gamepad then
		Log("the gamepad interface is on: Blizzard's party and raid frames return for gamepad group targeting and KstyleUI's group frames hide")
	else
		Log("keyboard and mouse again: KstyleUI's group frames return and Blizzard's hide")
	end
	Follow()
end

function Frames.OnTransition()
	FollowGamepad()
	ns.Readouts.Refresh()
end

function Frames.Enable()
	ns.AutoLayout.ReadRoster()
	ns.Medallions.Start()
	Frames.running = true
	ns.Auras.Start()
	Frames.gamepad = Blizzard.GamepadStyle()
	Settings.Refresh()
	if InCombatLockdown() then
		Log("enabled in combat; the frames are built when combat ends")
	end
	Follow()
	Listen()
	if Frames.gamepad then
		Log("the gamepad interface is on: KstyleUI's group frames wait and Blizzard's stay for gamepad group targeting")
	end
	Log("party and raid headers are on SecureGroupHeaderTemplate")
	ns.Readouts.Refresh()
	ns.AutoLayout.Start()
end

function Frames.Disable()
	ns.AutoLayout.Stop()
	ns.Medallions.Stop()
	Frames.running = false
	ns.Reminders.Sync()
	Follow()
	ns.Auras.Stop()
	ns.Readouts.Refresh()
end

K.DevTest.AddCheck("GroupFrames", function()
	if not Frames.running then
		return true, "off"
	end
	if Frames.gamepad then
		return true, "standing down for the gamepad interface"
	end
	if not Headers.built then
		return false, "the headers were not built"
	end
	local missing = {}
	for _, name in ipairs({ "UnitHealthPercent", "UnitInRange", "RegisterStateDriver", "AbbreviateNumbers" }) do
		if _G[name] == nil then
			missing[#missing + 1] = name
		end
	end
	if #missing > 0 then
		return false, "missing " .. table.concat(missing, ", ")
	end
	return true, "party and raid headers built"
end)
