-- Callbacks.lua: the dispatcher for ThemeChanged, ClassChanged, ScaleChanged, ProfileChanged, ProfileDeleted, PlayerRoleChanged, SettingChanged, ReloadNeeded, LayoutChanged, LayoutApplied, ModuleStarting, ModuleChanged, HudStyleChanged, ReadabilityChanged, EffectsLevelChanged, BundleChanged, BarClockChanged, DockChanged, TrayChanged and RowRulesChanged (live state a settings row's shown or greyed rule reads has changed, so the settings window redraws its rows), and the settle that runs work asked for during a change once, as the outermost dispatch or Change returns, and at once outside one, phase by phase: layout, then state, the window, the preview and the draw.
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
	ModuleStarting = true,
	ModuleChanged = true,
	HudStyleChanged = true,
	EffectsLevelChanged = true,
	BundleChanged = true,
	BarClockChanged = true,
	DockChanged = true,
	TrayChanged = true,
	RowRulesChanged = true,
}

local PHASES = { "layout", "state", "window", "preview", "draw" }
local RANK = {}
for rank, phase in ipairs(PHASES) do
	RANK[phase] = rank
end
local MAX_SETTLE_RUNS = 10
local MAX_SETTLE_TOTAL = 200

local lists = {}
local firing = 0
local dirty = false
local changing = 0
local settling = false
local settleQueues, settleWork, waiting = {}, {}, 0
for rank = 1, #PHASES do
	settleQueues[rank] = {}
end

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

local function OwnerName(owner)
	local kind = type(owner)
	if kind == "string" or kind == "number" or getmetatable(owner) == nil then
		return tostring(owner)
	end
	return kind
end

local function NextOwner()
	for _, queue in ipairs(settleQueues) do
		if queue[1] then
			waiting = waiting - 1
			return table.remove(queue, 1)
		end
	end
end

local function DropWaiting(dropped)
	for _, queue in ipairs(settleQueues) do
		for i = 1, #queue do
			dropped[#dropped + 1] = OwnerName(queue[i])
			settleWork[queue[i]] = nil
			queue[i] = nil
		end
	end
	waiting = 0
end

local function Report(stuck, dropped)
	local parts = {}
	if stuck[1] then
		parts[#parts + 1] = table.concat(stuck, ", ") .. " kept asking to settle again after " .. MAX_SETTLE_RUNS .. " runs, so its last request was dropped"
	end
	if dropped[1] then
		parts[#parts + 1] = "the settle stopped after " .. MAX_SETTLE_TOTAL .. " runs and dropped the work still waiting: " .. table.concat(dropped, ", ")
	end
	if parts[1] then
		ns.Call(error, "KstyleUI.Callbacks.Settle: " .. table.concat(parts, "; "), 0)
	end
end

local function Settle()
	settling = true
	local runs, total, stuck, dropped = {}, 0, {}, {}
	local owner = NextOwner()
	while owner do
		local fn = settleWork[owner]
		settleWork[owner] = nil
		local count = (runs[owner] or 0) + 1
		runs[owner] = count
		if count <= MAX_SETTLE_RUNS then
			total = total + 1
			ns.Call(fn, owner)
		elseif count == MAX_SETTLE_RUNS + 1 then
			stuck[#stuck + 1] = OwnerName(owner)
		end
		if total >= MAX_SETTLE_TOTAL and waiting > 0 then
			DropWaiting(dropped)
		end
		owner = NextOwner()
	end
	settling = false
	Report(stuck, dropped)
end

local function Leave()
	changing = changing - 1
	if changing == 0 and not settling and waiting > 0 then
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

function Callbacks.Settle(owner, fn, phase)
	if owner == nil or owner == false or owner ~= owner then
		error("KstyleUI.Callbacks.Settle: an owner is required to merge its work", 2)
	end
	if type(fn) ~= "function" then
		error("KstyleUI.Callbacks.Settle: fn must be a function, got " .. type(fn), 2)
	end
	local rank = RANK[phase == nil and "state" or phase]
	if not rank then
		error("KstyleUI.Callbacks.Settle: phase must be one of " .. table.concat(PHASES, ", ") .. ", got " .. tostring(phase), 2)
	end
	if settleWork[owner] == nil then
		local queue = settleQueues[rank]
		queue[#queue + 1] = owner
		waiting = waiting + 1
	end
	settleWork[owner] = fn
	if changing == 0 and not settling then
		Settle()
	end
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
