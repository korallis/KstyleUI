-- test-layout-theme-module-off.lua: DC-20261211-2, a theme change with Bags or Chat off places none of that module's
-- resizable or scalable panels, the bag and bank windows and the copy chat window, and each comes back where it stood
-- when the module turns on again.
local B = dofile("Tools/regression/bags_env.lua")
local C = dofile("Tools/regression/chat_env.lua")
local W = B.W

local GEOMETRY = { "ClearAllPoints", "SetPoint", "SetSize", "SetScale" }

local function Calls(frame)
	local n = 0
	for _, method in ipairs(GEOMETRY) do
		n = n + #W.Calls(frame, method)
	end
	return n
end

local function Geometry(frame)
	local anchor, relative, point, x, y = frame:GetPoint(1)
	return string.format("%s %s %s %.6f %.6f %.6f %.6f %.6f", anchor, tostring(relative), point, x, y, frame:GetWidth(), frame:GetHeight(), frame:GetScale())
end

local function Settle(env)
	env.RunTimers()
	W.Settle(env)
end

local function ThemeChangeWhileOff(env, K, module, keys)
	local panels, placed = {}, {}
	for _, key in ipairs(keys) do
		local el = assert(K.Layout.Element(key), key .. " is registered")
		assert(el.module == module and (el.opts.resizable or el.opts.scalable), key .. " is a resizable or scalable " .. module .. " panel")
		panels[key] = el.frame
	end
	local before = {}
	for _, key in ipairs(keys) do
		before[key] = #W.Calls(panels[key], "SetPoint")
	end
	K.Callbacks.Fire("ThemeChanged")
	Settle(env)
	for _, key in ipairs(keys) do
		assert(#W.Calls(panels[key], "SetPoint") > before[key], "with " .. module .. " on, a theme change places " .. key)
		placed[key] = Geometry(panels[key])
	end
	assert(K.Modules.Disable(module))
	Settle(env)
	assert(not K.Modules.IsRunning(module), module .. " is off")
	for _, key in ipairs(keys) do
		before[key] = Calls(panels[key])
	end
	K.Callbacks.Fire("ThemeChanged")
	Settle(env)
	for _, key in ipairs(keys) do
		local made = Calls(panels[key]) - before[key]
		assert(made == 0, "with " .. module .. " off, a theme change makes no geometry call on " .. key .. ": " .. made)
	end
	for _, key in ipairs(keys) do
		before[key] = #W.Calls(panels[key], "SetPoint")
	end
	assert(K.Modules.Enable(module))
	Settle(env)
	for _, key in ipairs(keys) do
		assert(#W.Calls(panels[key], "SetPoint") - before[key] == 1, module .. " turned on places " .. key .. " once")
		assert(Geometry(panels[key]) == placed[key], key .. " comes back where it stood: " .. Geometry(panels[key]) .. ", not " .. placed[key])
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K, ns = B.New({ bags = { [0] = { size = 16, items = { [1] = B.Item("potion") } } } })
	env.ToggleAllBags()
	Settle(env)
	ThemeChangeWhileOff(env, K, "Bags", { ns.Inventory.KEY, ns.Bank.KEY })
end

do
	local env, K, ns = C.New()
	assert(K.Modules.Enable("Chat"))
	Settle(env)
	assert(ns.Copy.Open(env.ChatFrame1), "the copy chat window opens")
	Settle(env)
	ThemeChangeWhileOff(env, K, "Chat", { "chat.copy" })
end

print("layout theme module off ok")
