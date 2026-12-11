-- test-databars-stop-own-frames.lua: DC-20261211-6, turning Data Bars off places, sizes and restyles none of its frames
-- when its micro and bag menus show, a case test-modules-stop-own-frames.lua's default setup does not reach. Under
-- Frames the micro menu sits docked in the data bar; under Medallions both menus stand on their own. The stop hides
-- them where they are instead of undocking and arranging them again, and the start shows them where they were. While
-- Data Bars runs on without its strip, as after the strip fails to start, the menus still leave the hidden strip.
local M = dofile("Tools/regression/module_off_lib.lua")
local D = dofile("Tools/regression/databars_env.lua")

local function Place(frame)
	local point, relative, relativePoint, x, y = frame:GetPoint(1)
	return string.format("%s %s %s %.4f %.4f, %.4f x %.4f", tostring(point), tostring(relative), tostring(relativePoint),
		x or 0, y or 0, frame:GetWidth(), frame:GetHeight())
end

local function Menus(ns)
	local menus = {}
	for _, id in ipairs({ "micro", "bags" }) do
		local content = ns.Menus.Content(id)
		if content:IsVisible() then menus[#menus + 1] = { id = id, content = content, parent = content:GetParent(), place = Place(content) } end
	end
	return menus
end

local function StopAndStart(env, K, ns, style, docked)
	K.Options.Write("HudStyle", "style", style)
	env.RunTimers()
	local menus = Menus(ns)
	assert(#menus > 0, "under " .. style .. " a menu shows, so the stop has one to leave alone")
	local micro = ns.Menus.Content("micro")
	assert((micro:GetParent() == ns.Strip.view.frame) == docked, "under " .. style .. " the micro menu is " .. (docked and "docked" or "on its own"))
	M.Forget(env)
	M.Stop(env, K, "DataBars", {}, "under " .. style .. " with its menus shown")
	for _, menu in ipairs(menus) do
		assert(not menu.content:IsVisible(), "with Data Bars off, the " .. menu.id .. " menu is hidden")
	end
	M.Cycle(env, K, "DataBars", true)
	for _, menu in ipairs(menus) do
		assert(menu.content:IsVisible() and menu.content:GetParent() == menu.parent, "started again, the " .. menu.id .. " menu shows where it was")
		assert(Place(menu.content) == menu.place, "started again, the " .. menu.id .. " menu sits as it did: " .. Place(menu.content) .. ", not " .. menu.place)
	end
end

do
	local env, K, ns = D.New({ setup = D.Menus })
	StopAndStart(env, K, ns, "frames", true)
	StopAndStart(env, K, ns, "medallions", false)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	local micro = ns.Menus.Content("micro")
	assert(micro:GetParent() == ns.Strip.view.frame, "under Frames the micro menu docks in the data bar again")
	ns.Strip.Disable()
	env.RunTimers()
	assert(K.Modules.IsRunning("DataBars") and micro:GetParent() ~= ns.Strip.view.frame,
		"with Data Bars running on without its strip, the micro menu leaves the hidden strip")
	M.Settled(env, K, "Data Bars off and on with its menus shown")
end

print("ok: turning Data Bars off places and restyles none of its menus, and they come back where they were")
