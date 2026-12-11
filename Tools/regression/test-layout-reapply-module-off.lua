-- test-layout-reapply-module-off.lua: DC-20261211-3, with Bags or Chat off, a profile, HUD style, readability or scale
-- change, a saved change to a window's place or resetting every position places none of that module's windows. Each
-- window takes the place the change gives it when the module turns on again, the place it takes when the module stays on
-- through the same change. While it is off, Layout already reports the place and size of a window it sizes, the chat
-- windows, so bar 4 stands clear of a hidden chat window at the height the current profile gives it, also when the chat
-- window matches bar 4's width. Bags sizes its own windows, and lays them out again when it starts.
local B = dofile("Tools/regression/bags_env.lua")
local C = dofile("Tools/regression/chat_env.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local W = B.W

local GEOMETRY = { "ClearAllPoints", "SetPoint", "SetSize", "SetScale" }
local PROFILE = "Elsewhere"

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
		local el = K.Layout.Element(keys[1])
		local place = { anchor = "TOPLEFT", x = 120, y = -140 }
		if el.opts.scalable then place.scale = 1.2 end
		if el.opts.resizable then place.height = el.settings.height + 40 end
		env.KstyleUIDB.layouts[PROFILE][keys[1]] = place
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

local function Reported(K, key)
	local left, bottom, width, height = K.Layout.Rect(key)
	local _, _, drawnWidth, drawnHeight = K.Layout.Resolved(key)
	return string.format("%.6f %.6f %.6f %.6f, drawn %s x %s", left, bottom, width, height, tostring(drawnWidth), tostring(drawnHeight))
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
		assert(K.Modules.Disable(module))
		Settle(env)
		assert(not K.Modules.IsRunning(module), module .. " is off")
		local before = {}
		for _, key in ipairs(keys) do
			before[key] = Calls(frames[key])
		end
		change[2](env, K, keys)
		Settle(env)
		local reported = {}
		for _, key in ipairs(keys) do
			local made = Calls(frames[key]) - before[key]
			assert(made == 0, "with " .. module .. " off, " .. label .. " makes no geometry call on " .. key .. ": " .. made)
			if K.Layout.Element(key).opts.resizable then
				reported[key] = Reported(K, key)
			end
		end
		assert(K.Modules.Enable(module))
		Settle(env)
		for _, key in ipairs(keys) do
			local got = Geometry(K, frames[key])
			assert(got == want[label][key], "after " .. label .. ", " .. key .. " takes the place it would have with " .. module .. " on: " .. got .. ", not " .. want[label][key])
			assert(not reported[key] or Reported(K, key) == reported[key], "with " .. module .. " off after " .. label .. ", Layout reports the rect and size " .. key .. " takes when it turns on: " .. tostring(reported[key]) .. ", not " .. Reported(K, key))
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

local function BarFourClearsHiddenChat(matchBar)
	local env, K = AB.New({
		width = 1920, height = 1080,
		setup = function(e) C.Install(e) end,
		beforeAddon = function(e) Load(C.Files(), e) end,
	})
	AB.Enable(env, K)
	C.Enable(env, K)
	assert(K.HudStyle.Current() == "medallions")
	assert(K.Layout.Update("chat.main", { anchor = "BOTTOMLEFT", x = 120, y = 18, height = 186 }))
	K.Options.Write("ActionBars", "extraBarsLayout", "beside")
	K.Options.Write("ActionBars", "bar4.showEmpty", true)
	if matchBar then
		assert(K.Layout.Update("chat.main", { matchWidth = true, link = { width = "actionbars.bar4" } }))
	end
	Settle(env)
	local bar, chat = K.Layout.Element("actionbars.bar4"), K.Layout.Element("chat.main").frame
	assert(bar.clear == "chat.main", "under Beside the slab, bar 4 stands clear of the saved chat window")
	local function Bottom()
		return bar.frame:GetBottom() * bar.frame:GetEffectiveScale() / K.Scale.Root():GetEffectiveScale()
	end
	local short = Bottom()
	assert(K.Modules.Disable("Chat"))
	Settle(env)
	assert(pcall(K.Layout.Rect, "chat.main"), "Layout measures the hidden chat window")
	assert(K.Store.CopyProfile(K.Store.ProfileName(), "TallChat"))
	env.KstyleUIDB.layouts.TallChat["chat.main"].height = 320
	local before = Calls(chat)
	assert(K.Store.SetProfile("TallChat"))
	Settle(env)
	assert(Calls(chat) == before, "with Chat off, the profile change makes no geometry call on the chat window")
	local off = Bottom()
	assert(K.Modules.Enable("Chat"))
	Settle(env)
	local on = Bottom()
	assert(on > short, "the taller chat window lifts bar 4 with Chat on: " .. on .. ", not above " .. short)
	assert(off == on, "with Chat off, bar 4 stands clear of the chat window at the height the profile gives it: " .. off .. ", not " .. on)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

BarFourClearsHiddenChat(false)
BarFourClearsHiddenChat(true)

print("layout reapply module off ok")
