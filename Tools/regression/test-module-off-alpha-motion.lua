-- test-module-off-alpha-motion.lua: DC-20261211-7, with a module off, Layout's alpha on a re-apply, a HUD style or a
-- scale change, the motion settings, combat calm, the clean screen, the kit's pixel-grid follow, its combat key pass and
-- work queued just before the stop make no call on that module's frames, nor does Action Bars' crown on the unit frames'
-- class resource row. Each module turned on again shows its frames at the alpha and place, and with the shown state, they
-- have when it stays on through the same changes. The client's own secure state drivers, which keep Action Bars' hidden
-- bars hidden, are left out.
local M = dofile("Tools/regression/module_off_lib.lua")

local ALPHA = { "DataBars", "Minimap", "UnitFrames", "ActionBars" }
local QUEUED = { "DataBars", "Meters", "UnitFrames" }
local SETTLED, RESTING = 4000, 2000

local function Settle(env)
	env.RunTimers()
end

local function Prepare(env)
	env.GetTime = function() return 0 end
	local run = env.RunStateDrivers
	env.RunStateDrivers = function()
		local logging = not env._callLogOff
		env.SetCallLog(false)
		run()
		env.SetCallLog(logging)
	end
end

local function Queue(env, K)
	K.Options.Write("HudStyle", "style", K.HudStyle.Current() == "frames" and "medallions" or "frames")
	assert(K.Scale.SetUserScale(1.15))
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
	env.FireEvent("UNIT_AURA", "target", { isFullUpdate = true })
end

local CHANGES = {
	{ "a readability change", function(env, K)
		K.Options.Write("Appearance", "textFloor", not K.Appearance.Readability("textFloor"))
		Settle(env)
	end },
	{ "a HUD style change", function(env, K)
		K.Options.Write("HudStyle", "style", K.HudStyle.Current() == "frames" and "medallions" or "frames")
		Settle(env)
	end },
	{ "a scale change", function(env, K)
		assert(K.Scale.SetUserScale(1))
		Settle(env)
	end },
	{ "combat calm", function(env, K)
		env.SetCombat(true)
		Settle(env)
		K.Options.Write("Layout", "calm", false)
		K.Options.Write("Layout", "calm", true)
		env.SetCombat(false)
		K.Options.Write("Layout", "calm", false)
		K.Options.Write("Layout", "calm", true)
		Settle(env)
	end },
	{ "the clean screen", function(env, K)
		env.UnitPower = function() return SETTLED end
		env.FireEvent("UNIT_HEALTH", "player")
		Settle(env)
		assert(K.Layout.Rest.Quiet(), "the clean screen rests")
		env.SetTarget(true)
		Settle(env)
		assert(not K.Layout.Rest.Quiet(), "a target wakes the clean screen")
		env.UnitPower = function() return RESTING end
		env.SetTarget(false)
		Settle(env)
		assert(not K.Layout.Rest.Quiet(), "power short of full keeps the clean screen awake")
	end },
	{ "the Motion setting", function(env, K)
		K.Options.Write("Appearance", "motion", "off")
		K.Options.Write("Appearance", "motion", "full")
		Settle(env)
	end },
	{ "the Medallions motion setting", function(env, K)
		K.Options.Write("Medallions", "motion", "calm")
		K.Options.Write("Medallions", "motion", "full")
		Settle(env)
	end },
}

local function Number(v)
	return type(v) == "number" and string.format("%.4f", v) or tostring(v)
end

local function Place(K, roots)
	local list, paths = M.Tree(roots)
	local root = K.Scale.Root()
	local place = {}
	for _, object in ipairs(list) do
		local path = paths[object]
		place[path .. " alpha"] = Number(object:GetAlpha())
		place[path .. " shown"] = tostring(rawget(object, "_shown"))
		place[path .. " size"] = Number(rawget(object, "_width")) .. " x " .. Number(rawget(object, "_height"))
		place[path .. " scale"] = Number(rawget(object, "_scale"))
		for _, p in ipairs(rawget(object, "_points") or {}) do
			local to = p[2]
			local named = type(to) == "table" and (paths[to] or to == root and "root" or rawget(to, "_name")) or tostring(to)
			place[path .. " " .. p[1]] = tostring(named) .. " " .. tostring(p[3]) .. " " .. Number(p[4]) .. " " .. Number(p[5])
		end
	end
	return place
end

local function Each(env, K, modules, reskins, fn)
	for _, module in ipairs(modules) do
		fn(module, M.Tree(M.Roots(env, K, module, reskins)))
	end
end

local function WritesOn(env, K, module, reskins)
	return M.Writes((M.Tree(M.Roots(env, K, module, reskins))))
end

local stayedOn, modules = {}, nil
do
	local env, K, reskins = M.Boot()
	Prepare(env)
	modules = M.Running(K)
	Queue(env, K)
	M.Watch(env, function() Settle(env) end)
	for _, module in ipairs(QUEUED) do
		assert(WritesOn(env, K, module, reskins) > 0, "with " .. module .. " on, the work a HUD style or scale change queues reaches its frames, so counting none after a stop means something")
	end
	M.Forget(env)
	M.Watch(env, function()
		for _, change in ipairs(CHANGES) do change[2](env, K) end
	end)
	for _, module in ipairs(ALPHA) do
		assert(WritesOn(env, K, module, reskins) > 0, "with " .. module .. " on, the changes reach its frames, so counting none while off means something")
	end
	M.Forget(env)
	for _, module in ipairs(modules) do
		stayedOn[module] = Place(K, M.Roots(env, K, module, reskins))
	end
	M.Settled(env, K, "the changes with every module on")
end

do
	local env, K, reskins = M.Boot()
	Prepare(env)
	Queue(env, K)
	for _, module in ipairs(modules) do
		assert(K.Modules.Disable(module))
		assert(not K.Modules.IsRunning(module), module .. " is off")
	end
	M.Forget(env)
	M.Watch(env, function() Settle(env) end)
	Each(env, K, modules, reskins, function(module, list)
		local made, by = M.Writes(list)
		assert(made == 0, "work queued just before " .. module .. " stops makes no call on its frames: " .. by)
	end)
	M.Forget(env)
	for _, change in ipairs(CHANGES) do
		M.Watch(env, function() change[2](env, K) end)
		Each(env, K, modules, reskins, function(module, list)
			local made, by = M.Writes(list)
			assert(made == 0, "with " .. module .. " off, " .. change[1] .. " makes no call on its frames: " .. by)
		end)
		M.Forget(env)
	end
	for _, module in ipairs(modules) do
		M.Cycle(env, K, module, true)
	end
	for _, module in ipairs(modules) do
		local differences = M.Differences(stayedOn[module], Place(K, M.Roots(env, K, module, reskins)))
		assert(#differences == 0, module .. " turned on after the changes shows its frames as one that stayed on through them: "
			.. #differences .. " differ, first " .. tostring(differences[1]))
	end
	M.Settled(env, K, "the changes with every module off")

	assert(K.Modules.IsRunning("ActionBars"), "Action Bars runs, so its crown can move the unit frames' row")
	local before = Place(K, M.Roots(env, K, "UnitFrames", reskins))
	M.Cycle(env, K, "UnitFrames", false)
	M.Forget(env)
	M.Watch(env, function()
		CHANGES[2][2](env, K)
		CHANGES[2][2](env, K)
	end)
	local made, by = WritesOn(env, K, "UnitFrames", reskins)
	assert(made == 0, "with Unit Frames off and Action Bars on, a HUD style change makes no call on its frames: " .. by)
	M.Forget(env)
	M.Cycle(env, K, "UnitFrames", true)
	local differences = M.Differences(before, Place(K, M.Roots(env, K, "UnitFrames", reskins)))
	assert(#differences == 0, "Unit Frames turned on after two HUD style changes shows its frames as before: "
		.. #differences .. " differ, first " .. tostring(differences[1]))
	M.Settled(env, K, "a HUD style change with Unit Frames off")
end

print("ok: a module that is off takes no alpha, motion, follow or queued work, and comes back at the alpha and place it would have")
