-- module_off_lib.lua: boots the whole suite from its default setup with every module on, finds every frame each module's
-- files made, and counts the calls and Restyle runs on them, for tests that turn one module off at a time. Stop turns
-- one module off and fails on any geometry call or Restyle its stop makes on those frames.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local Lib = {}
Lib.GEOMETRY = { ClearAllPoints = true, SetPoint = true, SetAllPoints = true, SetSize = true, SetWidth = true, SetHeight = true, SetScale = true }
local W, H = 1920, 1080
-- Frames a module makes that no Layout element holds and its files' frame list does not reach by name.
local NAMED = { ActionBars = { "KstyleUI_LeaveVehicleButton" } }

function Lib.Reader(method)
	return method:find("^Get") or method:find("^Is") or method:find("^Can") or method:find("^Has")
end

local function Prepare(e)
	e.SetCallLog(false)
	e.GetComboPoints = function() return 0 end
	e.Enum = e.Enum or {}
	e.Enum.ClubType = { BattleNet = 0, Character = 1, Guild = 2, Other = 3 }
	e.C_Club = { GetClubInfo = function() return { clubType = e.Enum.ClubType.Guild } end }
	local communities = e.CreateFrame("Frame", "CommunitiesFrame", e.UIParent)
	communities.Chat = e.CreateFrame("Frame", nil, communities)
	communities.Chat.MessageFrame = e.CreateFrame("Frame", nil, communities.Chat)
	communities.GetSelectedClubId = function() return 7 end
end

local saved

local function Saved()
	if not saved then
		local env, K = Suite.New(nil, W, H, Prepare)
		assert(K.Setup.Apply(K.Setup.NewChoice()), "Setup.Apply refused the default choice")
		K.Options.Write("QoL", "combatAlert", true)
		K.Options.Write("QoL", "guildCover", true)
		env.RunTimers()
		env.FireEvent("PLAYER_LOGOUT")
		saved = CoreEnv.DeepCopy(env.KstyleUIDB)
	end
	return CoreEnv.DeepCopy(saved)
end

-- Restyle runs per tracked widget, and the runs of an ornament whose owner was hidden, which draw nothing.
local restyled = setmetatable({}, { __mode = "k" })
local dark = setmetatable({}, { __mode = "k" })

local function Hidden(widget)
	local owner = rawget(widget, "owner")
	return rawget(widget, "textures") ~= nil and type(owner) == "table" and type(owner.IsVisible) == "function" and not owner:IsVisible()
end

local function CountRestyles(_, K)
	local track = K.Widgets.Track
	K.Widgets.Track = function(widget)
		local restyle = widget.Restyle
		if type(restyle) == "function" then
			widget.Restyle = function(...)
				restyled[widget] = (restyled[widget] or 0) + 1
				if Hidden(widget) then dark[widget] = (dark[widget] or 0) + 1 end
				return restyle(...)
			end
		end
		return track(widget)
	end
end

function Lib.Boot()
	local env, K = Suite.New(Saved(), W, H, Prepare, CountRestyles)
	env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	env.RunTimers()
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	local reskins = {}
	K.Callbacks.Register("ReloadNeeded", "test", function(_, name) reskins[name] = true end)
	return env, K, reskins
end

function Lib.Running(K)
	local names = { "QoL" }
	for _, name in ipairs(K.Modules.List()) do
		if name ~= "QoL" and K.Modules.IsRunning(name) then names[#names + 1] = name end
	end
	return names
end

function Lib.Keys(K, module)
	local keys = {}
	for _, e in ipairs(K.Layout.Elements()) do
		if e.module == module then keys[#keys + 1] = e.key end
	end
	table.sort(keys)
	return keys
end

function Lib.Made(env, folders)
	local roots, seen = {}, {}
	for _, frame in ipairs(env._frames) do
		local at = frame:GetSourceLocation() or ""
		for _, folder in ipairs(folders) do
			if at:sub(1, #folder) == folder then
				seen[at] = (seen[at] or 0) + 1
				roots[#roots + 1] = { frame = frame, path = at .. "#" .. seen[at] }
			end
		end
	end
	return roots
end

function Lib.Elements(K, keys)
	local roots = {}
	for _, key in ipairs(keys) do roots[#roots + 1] = { frame = K.Layout.Element(key).frame, path = key } end
	return roots
end

-- A module's Layout element frames and, unless it is a reskin module, every frame its files made.
function Lib.Roots(env, K, module, reskins)
	local roots = Lib.Elements(K, Lib.Keys(K, module))
	if reskins[module] then return roots end
	for _, name in ipairs(NAMED[module] or {}) do
		assert(env[name], name .. " exists, so its check means something")
		roots[#roots + 1] = { frame = env[name], path = name }
	end
	for _, root in ipairs(Lib.Made(env, { "KstyleUI_" .. module .. "/" })) do roots[#roots + 1] = root end
	return roots
end

function Lib.Tree(roots)
	local paths, list = {}, {}
	local function Walk(object, path)
		if paths[object] then return end
		paths[object] = path
		list[#list + 1] = object
		for i, kid in ipairs(rawget(object, "_kids") or {}) do Walk(kid, path .. "/" .. i) end
		for i, region in ipairs(rawget(object, "_regions") or {}) do Walk(region, path .. ":" .. i) end
	end
	for _, root in ipairs(roots) do Walk(root.frame, root.path) end
	return list, paths
end

local function Inside(widget, inside)
	if inside[widget] then return true end
	if type(widget.GetParent) == "function" then return false end
	for _, value in pairs(widget) do
		if inside[value] then return true end
	end
	return false
end

-- Restyle runs on the widgets in or holding a frame of the list; lit leaves out an ornament's runs while its owner was hidden.
function Lib.Restyled(list, lit)
	local inside, n = {}, 0
	for _, object in ipairs(list) do inside[object] = true end
	for widget, count in pairs(restyled) do
		if Inside(widget, inside) then n = n + count - (lit and dark[widget] or 0) end
	end
	return n
end

-- Calls that change a frame in the list, or only those whose method is a key of methods, and a summary by method.
function Lib.Writes(list, methods)
	local by, n = {}, 0
	for _, object in ipairs(list) do
		for _, call in ipairs(object._calls) do
			if methods and methods[call.method] or not methods and not Lib.Reader(call.method) then
				n = n + 1
				by[call.method] = (by[call.method] or 0) + 1
			end
		end
	end
	local names = {}
	for method, count in pairs(by) do names[#names + 1] = method .. " " .. count end
	table.sort(names)
	return n, table.concat(names, ", ")
end

local function Value(v, paths)
	if type(v) == "number" then return string.format("%.4f", v) end
	if type(v) == "table" then
		if rawget(v, "_type") then return paths[v] or tostring(rawget(v, "_name") or v._type) end
		local parts = {}
		for i = 1, v.n or #v do parts[i] = Value(v[i], paths) end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return tostring(v)
end

-- Every recorded state field of every frame and region under the roots, keyed by its path.
function Lib.Look(roots)
	local list, paths = Lib.Tree(roots)
	local look = {}
	for _, object in ipairs(list) do
		for field, value in pairs(object._state) do
			look[paths[object] .. "." .. field] = Value(value, paths)
		end
	end
	return look
end

function Lib.Differences(a, b)
	local out = {}
	for key, value in pairs(a) do
		if b[key] ~= value then out[#out + 1] = key .. ": " .. tostring(b[key]) .. ", not " .. value end
	end
	for key, value in pairs(b) do
		if a[key] == nil then out[#out + 1] = key .. ": " .. value .. ", not unset" end
	end
	table.sort(out)
	return out
end

-- Runs change with the call log on and the Restyle counts cleared.
function Lib.Watch(env, change)
	for widget in pairs(restyled) do restyled[widget] = nil end
	for widget in pairs(dark) do dark[widget] = nil end
	env.SetCallLog(true)
	change()
	env.SetCallLog(false)
end

function Lib.Forget(env)
	for _, frame in ipairs(env._frames) do
		frame._calls = {}
		for _, region in ipairs(rawget(frame, "_regions") or {}) do region._calls = {} end
	end
end

function Lib.Cycle(env, K, module, on)
	assert((on and K.Modules.Enable or K.Modules.Disable)(module))
	env.RunTimers()
	assert(K.Modules.IsRunning(module) == on, module .. (on and " is on" or " is off"))
end

-- The module's frames are found after the stop, so those it makes while it stops count too. Restyles of every widget
-- count while the module's Disable runs, before Modules announces it off; after that, a scale the module switch
-- changes may restyle the others.
function Lib.Stop(env, K, module, reskins, when)
	local everywhere, announced = 0, false
	local restyleAll, fire = K.Widgets.RestyleAll, K.Callbacks.Fire
	K.Widgets.RestyleAll = function(...)
		if not announced then everywhere = everywhere + 1 end
		return restyleAll(...)
	end
	K.Callbacks.Fire = function(event, ...)
		announced = announced or event == "ModuleChanged"
		return fire(event, ...)
	end
	Lib.Watch(env, function() Lib.Cycle(env, K, module, false) end)
	K.Widgets.RestyleAll, K.Callbacks.Fire = restyleAll, fire
	assert(announced, "Modules announces " .. module .. " off")
	local list = Lib.Tree(Lib.Roots(env, K, module, reskins))
	local placed, by = Lib.Writes(list, Lib.GEOMETRY)
	assert(placed == 0, "turning " .. module .. " off " .. when .. " places and sizes none of its frames: " .. by)
	local restyles = Lib.Restyled(list, true)
	assert(restyles == 0, "turning " .. module .. " off " .. when .. " restyles none of its widgets: " .. restyles)
	assert(everywhere == 0, "turning " .. module .. " off " .. when .. " restyles no widget while its Disable runs: " .. everywhere)
	Lib.Forget(env)
end

function Lib.Settled(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " raised: " .. tostring(env._errors[1]))
end

return Lib
