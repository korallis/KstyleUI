-- test-widgets-theme-module-off.lua: DC-20261211-4, a theme change with a module off makes no call on that module's
-- frames, QoL's Target distance and loot feed among them, and each module turned on again draws as one that stayed on.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local W, H = 1920, 1080
local QOL_KEYS = { "qol.range", "qol.lootfeed" }
local THEMED = { "QoL", "Bags", "ActionBars" }
local THEME = {
	{ "Appearance", "fontScale", 1.3 },
	{ "Appearance", "accentSource", "custom" },
	{ "Widgets", "panelOpacity", 0.5 },
	{ "Widgets", "shadows", false },
}

local function Reader(method)
	return method:find("^Get") or method:find("^Is") or method:find("^Can") or method:find("^Has")
end

local saved
do
	local env, K = Suite.New(nil, W, H, function(e) e.SetCallLog(false) end)
	assert(K.Setup.Apply(K.Setup.NewChoice()), "Setup.Apply refused the default choice")
	env.RunTimers()
	env.FireEvent("PLAYER_LOGOUT")
	saved = CoreEnv.DeepCopy(env.KstyleUIDB)
end

local function Boot()
	local env, K = Suite.New(CoreEnv.DeepCopy(saved), W, H, function(e) e.SetCallLog(false) end)
	env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	env.RunTimers()
	return env, K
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

local function Tree(K, keys)
	local paths, list = {}, {}
	local function Walk(object, path)
		if paths[object] then return end
		paths[object] = path
		list[#list + 1] = object
		for i, kid in ipairs(rawget(object, "_kids") or {}) do Walk(kid, path .. "/" .. i) end
		for i, region in ipairs(rawget(object, "_regions") or {}) do Walk(region, path .. ":" .. i) end
	end
	for _, key in ipairs(keys) do Walk(K.Layout.Element(key).frame, key) end
	return list, paths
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

local function Look(K, keys)
	local list, paths = Tree(K, keys)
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
		K.Options.Write(change[1], change[2], step % 2 == 1 and change[3] or original[i])
		env.RunTimers()
	end
end

local function Watch(env, change)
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

local stayedOn, themed, modules, original = {}, {}, nil, nil
do
	local env, K = Boot()
	modules, original = Running(K), Read(K)
	for _, key in ipairs(QOL_KEYS) do
		assert(K.Layout.Element(key) and K.Layout.Live(key), key .. " is a live QoL element after the default setup")
	end
	for step, module in ipairs(modules) do
		Cycle(env, K, module, false)
		Cycle(env, K, module, true)
		local keys = Keys(K, module)
		local before = Look(K, keys)
		Watch(env, function() Theme(env, K, step, original) end)
		stayedOn[module] = Look(K, keys)
		themed[module] = #Differences(before, stayedOn[module]) > 0
		if module == "QoL" then
			for _, key in ipairs(QOL_KEYS) do
				assert(Writes((Tree(K, { key }))) > 0, "with QoL on, a theme change restyles " .. key)
			end
		end
		Forget(env)
	end
	for _, module in ipairs(THEMED) do
		assert(themed[module], "the theme change shows on " .. module .. "'s frames, so matching it after a restart means something")
	end
	Settled(env, K, "a theme change with every module on")
end

do
	local env, K = Boot()
	for step, module in ipairs(modules) do
		Cycle(env, K, module, false)
		local keys = Keys(K, module)
		Watch(env, function() Theme(env, K, step, original) end)
		if module == "QoL" then
			for _, key in ipairs(QOL_KEYS) do
				local made, by = Writes((Tree(K, { key })))
				assert(made == 0, "with QoL off, a theme change makes no call on " .. key .. ": " .. by)
			end
		end
		local made, by = Writes((Tree(K, keys)))
		assert(made == 0, "with " .. module .. " off, a theme change makes no call on its frames: " .. by)
		Forget(env)
		Cycle(env, K, module, true)
		local differences = Differences(stayedOn[module], Look(K, keys))
		assert(#differences == 0, module .. " turned on after a theme change draws as one that stayed on through it: "
			.. #differences .. " differ, first " .. tostring(differences[1]))
	end
	Settled(env, K, "a theme change with each module off in turn")
end

print("ok: a theme change makes no call on the frames of a module that is off, and the module takes the theme when it starts")
