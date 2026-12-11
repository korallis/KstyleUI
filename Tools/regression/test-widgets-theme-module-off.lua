-- test-widgets-theme-module-off.lua: DC-20261211-4, a theme change with a module off makes no call on that module's
-- frames, QoL's Target distance and loot feed among them, nor on any frame its files made outside Layout, such as QoL's
-- combat notice and guild chat cover or Action Bars' leave-vehicle button, and each module turned on again draws as
-- one that stayed on. A reskin module's own frames are left out: they stay on Blizzard's frames until a reload, so they
-- keep taking the theme.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local W, H = 1920, 1080
local QOL_KEYS = { "qol.range", "qol.lootfeed" }
local QOL_MADE = { "KstyleUI_QoL/Notices.lua", "KstyleUI_QoL/Windows.lua" }
local NAMED = { ActionBars = { "KstyleUI_LeaveVehicleButton" } }
local THEMED = { "QoL", "Bags", "ActionBars" }
local RESTYLED = { "QoL", "ActionBars", "Auras", "Bags", "UnitFrames" }
local THEME = {
	{ "Appearance", "fontScale", 1.3 },
	{ "Appearance", "accentSource", "custom" },
	{ "Widgets", "panelOpacity", 0.5 },
	{ "Widgets", "shadows", false },
}

local function Reader(method)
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
do
	local env, K = Suite.New(nil, W, H, Prepare)
	assert(K.Setup.Apply(K.Setup.NewChoice()), "Setup.Apply refused the default choice")
	K.Options.Write("QoL", "combatAlert", true)
	K.Options.Write("QoL", "guildCover", true)
	env.RunTimers()
	env.FireEvent("PLAYER_LOGOUT")
	saved = CoreEnv.DeepCopy(env.KstyleUIDB)
end

local restyled = setmetatable({}, { __mode = "k" })

local function CountRestyles(_, K)
	local track = K.Widgets.Track
	K.Widgets.Track = function(widget)
		local restyle = widget.Restyle
		if type(restyle) == "function" then
			widget.Restyle = function(self, ...)
				restyled[self] = (restyled[self] or 0) + 1
				return restyle(self, ...)
			end
		end
		return track(widget)
	end
end

local function Boot()
	local env, K = Suite.New(CoreEnv.DeepCopy(saved), W, H, Prepare, CountRestyles)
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

local function Running(K)
	local names = { "QoL" }
	for _, name in ipairs(K.Modules.List()) do
		if name ~= "QoL" and K.Modules.IsRunning(name) then names[#names + 1] = name end
	end
	return names
end

local function Keys(K, module)
	local keys = {}
	for _, e in ipairs(K.Layout.Elements()) do
		if e.module == module then keys[#keys + 1] = e.key end
	end
	table.sort(keys)
	return keys
end

local function Made(env, folders)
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

local function Roots(env, K, module, reskins)
	local roots = {}
	for _, key in ipairs(Keys(K, module)) do roots[#roots + 1] = { frame = K.Layout.Element(key).frame, path = key } end
	if reskins[module] then return roots end
	for _, name in ipairs(NAMED[module] or {}) do
		assert(env[name], name .. " exists, so its check means something")
		roots[#roots + 1] = { frame = env[name], path = name }
	end
	for _, root in ipairs(Made(env, { "KstyleUI_" .. module .. "/" })) do roots[#roots + 1] = root end
	return roots
end

local function Tree(roots)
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

local function Elements(K, keys)
	local roots = {}
	for _, key in ipairs(keys) do roots[#roots + 1] = { frame = K.Layout.Element(key).frame, path = key } end
	return roots
end

local function Inside(widget, inside)
	if inside[widget] then return true end
	if type(widget.GetParent) == "function" then return false end
	for _, value in pairs(widget) do
		if inside[value] then return true end
	end
	return false
end

local function Restyled(list)
	local inside, n = {}, 0
	for _, object in ipairs(list) do inside[object] = true end
	for widget, count in pairs(restyled) do
		if Inside(widget, inside) then n = n + count end
	end
	return n
end

local function Writes(list)
	local by, n = {}, 0
	for _, object in ipairs(list) do
		for _, call in ipairs(object._calls) do
			if not Reader(call.method) then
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

local function Look(roots)
	local list, paths = Tree(roots)
	local look = {}
	for _, object in ipairs(list) do
		for field, value in pairs(object._state) do
			look[paths[object] .. "." .. field] = Value(value, paths)
		end
	end
	return look
end

local function Differences(a, b)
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

local function Read(K)
	local look = {}
	for i, change in ipairs(THEME) do look[i] = K.Options.Read(change[1], change[2]) end
	return look
end

local function Theme(env, K, step, original)
	for i, change in ipairs(THEME) do
		local value = original[i]
		if step % 2 == 1 then value = change[3] end
		K.Options.Write(change[1], change[2], value)
		env.RunTimers()
		assert(K.Options.Read(change[1], change[2]) == value, change[2] .. " takes " .. tostring(value))
	end
end

local function Watch(env, change)
	for widget in pairs(restyled) do restyled[widget] = nil end
	env.SetCallLog(true)
	change()
	env.SetCallLog(false)
end

local function Forget(env)
	for _, frame in ipairs(env._frames) do
		frame._calls = {}
		for _, region in ipairs(rawget(frame, "_regions") or {}) do region._calls = {} end
	end
end

local function Cycle(env, K, module, on)
	assert((on and K.Modules.Enable or K.Modules.Disable)(module))
	env.RunTimers()
	assert(K.Modules.IsRunning(module) == on, module .. (on and " is on" or " is off"))
end

local function Settled(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " raised: " .. tostring(env._errors[1]))
end

local function QoLParts(env, K)
	local parts = Elements(K, QOL_KEYS)
	for _, root in ipairs(Made(env, QOL_MADE)) do parts[#parts + 1] = root end
	return parts
end

local stayedOn, themed, restyles, modules, original = {}, {}, {}, nil, nil
do
	local env, K, reskins = Boot()
	modules, original = Running(K), Read(K)
	for _, key in ipairs(QOL_KEYS) do
		assert(K.Layout.Element(key) and K.Layout.Live(key), key .. " is a live QoL element after the default setup")
	end
	for _, folder in ipairs(QOL_MADE) do
		assert(#Made(env, { folder }) > 0, folder .. " made its frames, the combat notice and guild chat cover")
	end
	for step, module in ipairs(modules) do
		Cycle(env, K, module, false)
		Cycle(env, K, module, true)
		local roots = Roots(env, K, module, reskins)
		local before = Look(roots)
		Watch(env, function() Theme(env, K, step, original) end)
		stayedOn[module] = Look(roots)
		themed[module] = #Differences(before, stayedOn[module]) > 0
		restyles[module] = Restyled((Tree(roots)))
		if module == "QoL" then
			for _, part in ipairs(QoLParts(env, K)) do
				assert(Writes((Tree({ part }))) > 0, "with QoL on, a theme change restyles " .. part.path)
			end
		end
		Forget(env)
	end
	for _, module in ipairs(THEMED) do
		assert(themed[module], "the theme change shows on " .. module .. "'s frames, so matching it after a restart means something")
	end
	for _, module in ipairs(RESTYLED) do
		assert((restyles[module] or 0) > 0, "with " .. module .. " on, a theme change restyles its widgets, so counting none while off means something")
	end
	Settled(env, K, "a theme change with every module on")
end

do
	local env, K, reskins = Boot()
	for step, module in ipairs(modules) do
		Cycle(env, K, module, false)
		local roots = Roots(env, K, module, reskins)
		Watch(env, function() Theme(env, K, step, original) end)
		if module == "QoL" then
			for _, part in ipairs(QoLParts(env, K)) do
				local made, by = Writes((Tree({ part })))
				assert(made == 0, "with QoL off, a theme change makes no call on " .. part.path .. ": " .. by)
			end
		end
		local list = Tree(roots)
		local made, by = Writes(list)
		assert(made == 0, "with " .. module .. " off, a theme change makes no call on its frames: " .. by)
		local count = Restyled(list)
		assert(count == 0, "with " .. module .. " off, a theme change restyles none of its widgets: " .. count)
		Forget(env)
		Cycle(env, K, module, true)
		local differences = Differences(stayedOn[module], Look(Roots(env, K, module, reskins)))
		assert(#differences == 0, module .. " turned on after a theme change draws as one that stayed on through it: "
			.. #differences .. " differ, first " .. tostring(differences[1]))
	end
	Settled(env, K, "a theme change with each module off in turn")
end

print("ok: a theme change makes no call on the frames of a module that is off, and the module takes the theme when it starts")
