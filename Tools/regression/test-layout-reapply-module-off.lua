-- test-layout-reapply-module-off.lua: DC-20261211-3, turning Bags or Chat off places none of that module's windows,
-- nor does a profile, HUD style, readability or scale change, a saved change to a window's place or resetting every
-- position while it is off, and each window takes the place the change gives it when the module turns on again, the
-- place it takes when the module stays on through the same change.
local B = dofile("Tools/regression/bags_env.lua")
local C = dofile("Tools/regression/chat_env.lua")
local W = B.W

local GEOMETRY = { "ClearAllPoints", "SetPoint", "SetSize", "SetScale" }
local PROFILE = "Elsewhere"
local ELSEWHERE = { anchor = "TOPLEFT", x = 120, y = -140 }

local function Calls(frame)
	local n = 0
	for _, method in ipairs(GEOMETRY) do
		n = n + #W.Calls(frame, method)
	end
	return n
end

local function Geometry(K, frame)
	local anchor, relative, point, x, y = frame:GetPoint(1)
	relative = relative == K.Scale.Root() and "root" or tostring(relative)
	return string.format("%s %s %s %.6f %.6f %.6f %.6f %.6f", anchor, relative, point, x, y, frame:GetWidth(), frame:GetHeight(), frame:GetScale())
end

local function Settle(env)
	env.RunTimers()
	W.Settle(env)
end

local CHANGES = {
	{ "a profile change", function(env, K, keys)
		assert(K.Store.CopyProfile(K.Store.ProfileName(), PROFILE))
		env.KstyleUIDB.layouts[PROFILE][keys[1]] = ELSEWHERE
		assert(K.Store.SetProfile(PROFILE))
	end },
	{ "a HUD style change", function(_, K)
		K.Options.Write("HudStyle", "style", K.HudStyle.Current() == "frames" and "medallions" or "frames")
	end },
	{ "a readability change", function(_, K)
		K.Options.Write("Appearance", "textFloor", not K.Appearance.Readability("textFloor"))
	end },
	{ "a scale change", function(_, K)
		assert(K.Scale.SetUserScale(1.15))
	end },
	{ "a saved change to its place", function(_, K, keys)
		for _, key in ipairs(keys) do
			assert(K.Layout.Set(key, "x", 80))
		end
	end },
	{ "resetting every position", function(_, K)
		assert(K.Layout.ResetAll())
	end },
}

local function Windows(K, module, keys)
	local frames = {}
	for _, key in ipairs(keys) do
		local el = assert(K.Layout.Element(key), key .. " is registered")
		assert(el.module == module, key .. " belongs to " .. module)
		frames[key] = el.frame
	end
	return frames
end

local function Places(K, frames, keys)
	local places = {}
	for _, key in ipairs(keys) do
		places[key] = Geometry(K, frames[key])
	end
	return places
end

local function StaysOn(open, module, keys)
	local env, K = open()
	local frames = Windows(K, module, keys)
	local places, moved = { start = Places(K, frames, keys) }, {}
	local last = places.start
	for _, change in ipairs(CHANGES) do
		change[2](env, K, keys)
		Settle(env)
		places[change[1]] = Places(K, frames, keys)
		for _, key in ipairs(keys) do
			moved[key] = moved[key] or places[change[1]][key] ~= last[key]
		end
		last = places[change[1]]
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
	return places, moved
end

local function OffThroughEachChange(open, module, keys)
	local want, moved = StaysOn(open, module, keys)
	local env, K = open()
	local frames = Windows(K, module, keys)
	for _, key in ipairs(keys) do
		assert(Geometry(K, frames[key]) == want.start[key], key .. " starts where it does with " .. module .. " on: " .. Geometry(K, frames[key]) .. ", not " .. want.start[key])
	end
	for _, change in ipairs(CHANGES) do
		local label = change[1]
		local before = {}
		for _, key in ipairs(keys) do
			before[key] = Calls(frames[key])
		end
		assert(K.Modules.Disable(module))
		Settle(env)
		assert(not K.Modules.IsRunning(module), module .. " is off")
		for _, key in ipairs(keys) do
			local made = Calls(frames[key]) - before[key]
			assert(made == 0, "turning " .. module .. " off makes no geometry call on " .. key .. ": " .. made)
			before[key] = Calls(frames[key])
		end
		change[2](env, K, keys)
		Settle(env)
		for _, key in ipairs(keys) do
			local made = Calls(frames[key]) - before[key]
			assert(made == 0, "with " .. module .. " off, " .. label .. " makes no geometry call on " .. key .. ": " .. made)
		end
		assert(K.Modules.Enable(module))
		Settle(env)
		for _, key in ipairs(keys) do
			local got = Geometry(K, frames[key])
			assert(got == want[label][key], "after " .. label .. ", " .. key .. " takes the place it would have with " .. module .. " on: " .. got .. ", not " .. want[label][key])
		end
	end
	for _, key in ipairs(keys) do
		assert(moved[key], "the changes move " .. key .. " while " .. module .. " runs, so its place after turning on is checked")
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

OffThroughEachChange(function()
	local env, K, ns = B.New({ bags = { [0] = { size = 16, items = { [1] = B.Item("potion") } } } })
	env.ToggleAllBags()
	Settle(env)
	return env, K, ns
end, "Bags", { "bags.inventory", "bags.bank" })

OffThroughEachChange(function()
	local env, K, ns = C.New()
	assert(K.Modules.Enable("Chat"))
	Settle(env)
	assert(ns.Copy.Open(env.ChatFrame1), "the copy chat window opens")
	Settle(env)
	return env, K, ns
end, "Chat", { "chat.copy", "chat.main" })

print("layout reapply module off ok")
