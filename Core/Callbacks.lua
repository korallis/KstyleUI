-- Callbacks.lua: the dispatcher for ThemeChanged, ClassChanged, ScaleChanged, ProfileChanged, ProfileDeleted, PlayerRoleChanged, SettingChanged, ReloadNeeded, LayoutChanged, LayoutApplied, ModuleChanged, HudStyleChanged, ReadabilityChanged, EffectsLevelChanged, BundleChanged, BarClockChanged, DockChanged and TrayChanged, and the settle that runs work asked for during a change once, as the outermost dispatch or Change returns.
local _, ns = ...

local Callbacks = {}
ns.Callbacks = Callbacks

local EVENTS = {
	PlayerRoleChanged = true,
	ReadabilityChanged = true,
	ThemeChanged = true,
	ClassChanged = true,
	ScaleChanged = true,
	ProfileChanged = true,
	ProfileDeleted = true,
	SettingChanged = true,
	ReloadNeeded = true,
	LayoutChanged = true,
	LayoutApplied = true,
	ModuleChanged = true,
	HudStyleChanged = true,
	EffectsLevelChanged = true,
	BundleChanged = true,
	BarClockChanged = true,
	DockChanged = true,
	TrayChanged = true,
}

local MAX_SETTLE_PASSES = 10

local lists = {}
local firing = 0
local dirty = false
local changing = 0
local settling = false
local settleOrder, settleWork = {}, {}

local function checkEvent(fnName, event)
	if not EVENTS[event] then
		error("KstyleUI.Callbacks." .. fnName .. ": unknown callback " .. tostring(event), 3)
	end
end

local function compact()
	for _, list in pairs(lists) do
		local write = 0
		for read = 1, #list do
			local entry = list[read]
			list[read] = nil
			if not entry.dead then
				write = write + 1
				list[write] = entry
			end
		end
	end
	dirty = false
end

local function remove(list, entry)
	entry.dead, entry.fn = true, nil
	if firing > 0 then
		dirty = true
		return
	end
	for i = #list, 1, -1 do
		if list[i] == entry then
			table.remove(list, i)
		end
	end
end

local function Settle()
	settling = true
	local passes = 0
	while settleOrder[1] do
		passes = passes + 1
		if passes > MAX_SETTLE_PASSES then
			local stuck = {}
			for i, owner in ipairs(settleOrder) do
				stuck[i] = tostring(owner)
				settleWork[owner] = nil
			end
			settleOrder = {}
			ns.Call(error, "KstyleUI.Callbacks.Settle: " .. table.concat(stuck, ", ") .. " kept asking to settle again after " .. MAX_SETTLE_PASSES .. " passes, so its last request was dropped", 0)
			break
		end
		local owners = settleOrder
		settleOrder = {}
		for _, owner in ipairs(owners) do
			local fn = settleWork[owner]
			settleWork[owner] = nil
			ns.Call(fn, owner)
		end
	end
	settling = false
end

local function Leave()
	changing = changing - 1
	if changing == 0 and not settling and settleOrder[1] then
		Settle()
	end
end

local function Finish(ok, ...)
	Leave()
	if not ok then
		error((...), 0)
	end
	return ...
end

function Callbacks.Settle(owner, fn)
	if owner == nil then
		error("KstyleUI.Callbacks.Settle: an owner is required to merge its work", 2)
	end
	if type(fn) ~= "function" then
		error("KstyleUI.Callbacks.Settle: fn must be a function, got " .. type(fn), 2)
	end
	if changing == 0 and not settling then
		ns.Call(fn, owner)
		return
	end
	if settleWork[owner] == nil then
		settleOrder[#settleOrder + 1] = owner
	end
	settleWork[owner] = fn
end

function Callbacks.Change(fn, ...)
	if type(fn) ~= "function" then
		error("KstyleUI.Callbacks.Change: fn must be a function, got " .. type(fn), 2)
	end
	changing = changing + 1
	return Finish(pcall(fn, ...))
end

function Callbacks.Register(event, owner, fn)
	checkEvent("Register", event)
	if owner == nil then
		error("KstyleUI.Callbacks.Register: an owner is required to unregister later", 2)
	end
	if type(fn) ~= "function" then
		error("KstyleUI.Callbacks.Register: fn must be a function, got " .. type(fn), 2)
	end
	local list = lists[event]
	if not list then
		list = {}
		lists[event] = list
	end
	for _, entry in ipairs(list) do
		if entry.owner == owner and not entry.dead then
			entry.fn = fn
			return
		end
	end
	list[#list + 1] = { owner = owner, fn = fn }
end

function Callbacks.Unregister(event, owner)
	checkEvent("Unregister", event)
	local list = lists[event]
	if not list then
		return
	end
	for _, entry in ipairs(list) do
		if entry.owner == owner and not entry.dead then
			remove(list, entry)
			return
		end
	end
end

function Callbacks.UnregisterAll(owner)
	for event in pairs(lists) do
		Callbacks.Unregister(event, owner)
	end
end

function Callbacks.Fire(event, ...)
	checkEvent("Fire", event)
	local list = lists[event]
	if not list then
		return
	end
	firing = firing + 1
	changing = changing + 1
	local n = #list
	for i = 1, n do
		local entry = list[i]
		if entry and not entry.dead then
			ns.Call(entry.fn, entry.owner, ...)
		end
	end
	firing = firing - 1
	if firing == 0 and dirty then
		compact()
	end
	Leave()
end
