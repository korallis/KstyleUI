-- Init.lua: the KstyleUI_DataBars addon table, which the module's files share, with its log, event and callback hubs.
local addonName, ns = ...

local K = KstyleUI

ns.addonName = addonName
ns.MODULE = "DataBars"
ns.K = K
ns.L = K.L
ns.parts = {}
ns.defaults = {}

local MODULE = ns.MODULE
local events, callbacks = {}, {}
local eventOrder, callbackOrder = {}, {}

ns.Log, ns.LogOnce = K.Logger(MODULE)
ns.IsSecret = K.IsSecret

function ns.IsNumber(value)
	return not ns.IsSecret(value) and type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function ns.Footprint(key)
	local layouts = K.Setup.Layouts
	local element = layouts.Element(key)
	return element.width, element.height, element.label, layouts.Default(key)
end

function ns.GameFrame(name)
	local frame = _G[name]
	if type(frame) == "table" and type(frame.GetObjectType) == "function" then
		return frame
	end
	return nil
end

function ns.Flag(value, default)
	if ns.IsSecret(value) or value == nil then
		return default
	end
	return value == true
end

function ns.QuietCall(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b = pcall(fn, ...)
	if ok then
		return a, b
	end
	return nil
end

function ns.Settings()
	return K.Store.Module(MODULE)
end

function ns.Accent()
	local s = ns.Settings()
	local c = s.accentColor
	if s.accentSource == "custom" and type(c) == "table" and ns.IsNumber(c.r) and ns.IsNumber(c.g) and ns.IsNumber(c.b) then
		return c.r, c.g, c.b
	end
	return K.Theme.Accent()
end

function ns.AddPart(part)
	ns.parts[#ns.parts + 1] = part
end

function ns.AddRows(rows)
	for _, row in ipairs(rows) do
		ns.schema[#ns.schema + 1] = row
	end
end

local function add(store, order, name, fn)
	local list = store[name]
	if not list then
		list = {}
		store[name] = list
		order[#order + 1] = name
	end
	list[#list + 1] = fn
end

function ns.Listen(event, fn)
	add(events, eventOrder, event, fn)
end

function ns.Subscribe(callback, fn)
	add(callbacks, callbackOrder, callback, fn)
end

local function dispatch(list)
	return function(...)
		for i = 1, #list do
			K.Call(list[i], ...)
		end
	end
end

function ns.StartListening()
	for _, event in ipairs(eventOrder) do
		K.Events.Register(MODULE, event, dispatch(events[event]))
	end
	for _, callback in ipairs(callbackOrder) do
		local run = dispatch(callbacks[callback])
		K.Callbacks.Register(callback, MODULE, function(_, ...)
			run(...)
		end)
	end
end
