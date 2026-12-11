-- test-modules-stop-own-frames.lua: DC-20261211-6, turning a module off places, sizes and restyles none of its own
-- frames beyond hiding them, Action Bars and Bags among them. Modules marks the module off and releases its listeners
-- before its Disable runs, so what the Disable sets off reaches neither its own listeners nor Layout's and the widget
-- kit's placing and restyling as if it still ran, and Action Bars hides its bars without laying them out again. Each
-- module stops as the suite runs, after the readability changed while it was off and it started again, after its frames
-- took a new scale while it was off and it started again, and in the other HUD style. Before the fix, Action Bars' stop
-- made thousands of geometry calls, and Bags' stop after a new scale restyled every widget through its own LayoutChanged
-- listener. A module started after the readability changed while it was off draws as one that stayed on through it. An
-- ornament whose owner is hidden as it restyles draws nothing, so its runs do not count.
local M = dofile("Tools/regression/module_off_lib.lua")

local GEOMETRY = { ClearAllPoints = true, SetPoint = true, SetAllPoints = true, SetSize = true, SetWidth = true, SetHeight = true, SetScale = true }
local PLACED = { "ActionBars", "Bags" }
local SCALE = 1.2

local function Readability(env, K)
	K.Options.Write("Appearance", "textFloor", not K.Appearance.Readability("textFloor"))
	env.RunTimers()
end

local function Rescale(env, K, module)
	for _, key in ipairs(M.Keys(K, module)) do
		if K.Layout.Element(key).opts.scalable then
			assert(K.Layout.Set(key, "scale", SCALE), key .. " takes a new scale")
		end
	end
	env.RunTimers()
end

-- Restyles of every widget while the module's Disable runs, before Modules announces it off; after that, a scale the
-- module switch changes may restyle the others.
local function Stop(env, K, module, reskins, when)
	local list = M.Tree(M.Roots(env, K, module, reskins))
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
	M.Watch(env, function() M.Cycle(env, K, module, false) end)
	K.Widgets.RestyleAll, K.Callbacks.Fire = restyleAll, fire
	assert(announced, "Modules announces " .. module .. " off")
	local placed, by = M.Writes(list, GEOMETRY)
	assert(placed == 0, "turning " .. module .. " off " .. when .. " places and sizes none of its frames: " .. by)
	local restyles = M.Restyled(list, true)
	assert(restyles == 0, "turning " .. module .. " off " .. when .. " restyles none of its widgets: " .. restyles)
	assert(everywhere == 0, "turning " .. module .. " off " .. when .. " restyles no widget while its Disable runs: " .. everywhere)
	M.Forget(env)
end

local stayedOn, modules = {}, nil
do
	local env, K, reskins = M.Boot()
	modules = M.Running(K)
	for _, module in ipairs(modules) do
		M.Cycle(env, K, module, false)
		M.Cycle(env, K, module, true)
		local roots = M.Roots(env, K, module, reskins)
		M.Watch(env, function() Readability(env, K) end)
		stayedOn[module] = M.Look(roots)
		M.Forget(env)
		M.Watch(env, function() Rescale(env, K, module) end)
		local placed = M.Writes((M.Tree(roots)), GEOMETRY)
		M.Forget(env)
		for _, name in ipairs(PLACED) do
			assert(name ~= module or placed > 0, "with " .. module .. " on, a new scale places its frames, so counting none while it stops means something")
		end
		M.Cycle(env, K, module, false)
		M.Cycle(env, K, module, true)
	end
	for _, name in ipairs(PLACED) do
		assert(stayedOn[name], name .. " runs in the suite")
	end
	M.Settled(env, K, "the changes with every module on")
end

do
	local env, K, reskins = M.Boot()
	for _, module in ipairs(modules) do
		Stop(env, K, module, reskins, "as the suite runs")
		Readability(env, K)
		M.Cycle(env, K, module, true)
		local differences = M.Differences(stayedOn[module], M.Look(M.Roots(env, K, module, reskins)))
		assert(#differences == 0, module .. " turned on after the readability changed draws as one that stayed on through it: "
			.. #differences .. " differ, first " .. tostring(differences[1]))
		Stop(env, K, module, reskins, "after it started again")
		Rescale(env, K, module)
		M.Cycle(env, K, module, true)
		Stop(env, K, module, reskins, "after its frames took a new scale while it was off")
		M.Cycle(env, K, module, true)
	end
	local style = K.HudStyle.Current() == "frames" and "medallions" or "frames"
	K.Options.Write("HudStyle", "style", style)
	env.RunTimers()
	assert(K.HudStyle.Current() == style, "the HUD style switches to " .. style)
	for _, module in ipairs(modules) do
		Stop(env, K, module, reskins, "under " .. style)
		M.Cycle(env, K, module, true)
	end
	M.Settled(env, K, "each module off and on again in turn")
end

print("ok: turning a module off places and restyles none of its frames, and it starts as one that stayed on")
