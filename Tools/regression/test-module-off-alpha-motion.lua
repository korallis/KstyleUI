-- test-module-off-alpha-motion.lua: DC-20261211-7, with a module off, Layout's alpha on the re-apply a HUD style or a
-- scale change makes, the motion settings, combat calm, the clean screen, the kit's pixel-grid follow, its combat key pass and
-- work queued just before the stop make no call on that module's frames, nor does Action Bars' crown on the unit frames'
-- class resource row. Each module turned on again shows its frames at the alpha, size and place they have when it stays on
-- through the same changes: its root frames for every module, every frame for QoL and Meters. Shown state is compared
-- only there, as the suite's unit watch never shows a restarted unit button. The client's own secure state drivers,
-- which keep Action Bars' hidden bars hidden, are left out.
local M = dofile("Tools/regression/module_off_lib.lua")

local ALPHA = { "DataBars", "Minimap", "UnitFrames", "ActionBars" }
local QUEUED = { "DataBars", "Meters", "UnitFrames" }
local IDLE = { "databars.xp", "minimap.main", "unitframes.player" }
local WHOLE = { QoL = true, Meters = true }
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

local function Flip(env, K)
	K.Options.Write("HudStyle", "style", K.HudStyle.Current() == "frames" and "medallions" or "frames")
	Settle(env)
end

local function Queue(env, K)
	assert(K.HudStyle.Current() == "medallions", "the setup starts under Medallions")
	K.Options.Write("HudStyle", "style", "frames")
	assert(K.Scale.SetUserScale(1.15))
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
	env.FireEvent("UNIT_AURA", "target", { isFullUpdate = true })
end

local CHANGES = {
	{ "a HUD style change", function(env, K)
		Flip(env, K)
		Flip(env, K)
	end },
	{ "a scale change", function(env, K)
		assert(K.Scale.SetUserScale(1))
		Settle(env)
	end },
	{ "an element's idle alpha", function(env, K)
		for _, key in ipairs(IDLE) do
			assert(K.Layout.Set(key, "alphaIdle", 0.6))
		end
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

local function Place(K, roots, whole)
	local list, paths = M.Tree(roots)
	if not whole then
		list, paths = {}, {}
		for i, at in ipairs(roots) do
			list[i], paths[at.frame] = at.frame, at.path
		end
	end
	local root = K.Scale.Root()
	local place = {}
	for _, object in ipairs(list) do
		local path = paths[object]
		place[path .. " alpha"] = Number(object:GetAlpha())
		if whole then
			place[path .. " shown"] = tostring(rawget(object, "_shown"))
		end
		place[path .. " size"] = Number(rawget(object, "_width")) .. " x " .. Number(rawget(object, "_height"))
		place[path .. " scale"] = Number(rawget(object, "_scale"))
		for _, p in ipairs(rawget(object, "_points") or {}) do
			local to = p[2]
			local named = tostring(to)
			if type(to) == "table" then
				named = paths[to] or to == root and "root" or rawget(to, "_name") or to:GetSourceLocation() or "elsewhere"
			end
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

local function Sheens(env, K, reskins)
	local file, shown = K.Tokens.Texture("medPortraitSheen"), 0
	for _, object in ipairs((M.Tree(M.Roots(env, K, "UnitFrames", reskins)))) do
		local texture = object._state.Texture
		if texture and texture[1] == file and rawget(object, "_shown") then
			shown = shown + 1
		end
	end
	return shown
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
		stayedOn[module] = Place(K, M.Roots(env, K, module, {}), WHOLE[module])
	end
	M.Settled(env, K, "the changes with every module on")
end

local function OffThrough(env, K, reskins, off, changes)
	for _, module in ipairs(off) do
		assert(K.Modules.Disable(module))
		assert(not K.Modules.IsRunning(module), module .. " is off")
	end
	M.Forget(env)
	M.Watch(env, function() Settle(env) end)
	Each(env, K, off, reskins, function(module, list)
		local made, by = M.Writes(list)
		assert(made == 0, "work queued just before " .. module .. " stops makes no call on its frames: " .. by)
	end)
	M.Forget(env)
	for _, change in ipairs(changes) do
		M.Watch(env, function() change[2](env, K) end)
		Each(env, K, off, reskins, function(module, list)
			local made, by = M.Writes(list)
			assert(made == 0, "with " .. module .. " off, " .. change[1] .. " makes no call on its frames: " .. by)
		end)
		M.Forget(env)
	end
	for _, module in ipairs(off) do
		M.Cycle(env, K, module, true)
	end
end

local function Same(module, want, got, what)
	local differences = M.Differences(want, got)
	assert(#differences == 0, module .. " turned on " .. what .. ": " .. #differences .. " differ, first " .. tostring(differences[1]))
end

do
	local env, K, reskins = M.Boot()
	Prepare(env)
	Queue(env, K)
	OffThrough(env, K, reskins, modules, CHANGES)
	for _, module in ipairs(modules) do
		Same(module, stayedOn[module], Place(K, M.Roots(env, K, module, {}), WHOLE[module]), "after the changes shows its frames as one that stayed on through them")
	end
	M.Settled(env, K, "the changes with every module off")

	assert(K.Modules.IsRunning("ActionBars"), "Action Bars runs, so its crown can move the unit frames' row")
	Flip(env, K)
	assert(K.HudStyle.Current() == "medallions", "the Unit Frames pass runs under Medallions, where the portrait sheen runs")
	local row = M.Elements(K, { "unitframes.resource" })
	local before, sheens = Place(K, row, true), Sheens(env, K, reskins)
	assert(sheens > 0, "the unit frames' portrait sheen runs, so finding it again after a restart means something")
	M.Cycle(env, K, "UnitFrames", false)
	M.Forget(env)
	M.Watch(env, function() CHANGES[1][2](env, K) end)
	local made, by = WritesOn(env, K, "UnitFrames", reskins)
	assert(made == 0, "with Unit Frames off and Action Bars on, a HUD style change makes no call on its frames: " .. by)
	M.Forget(env)
	M.Cycle(env, K, "UnitFrames", true)
	Same("UnitFrames", before, Place(K, row, true), "after two HUD style changes shows its class resource row as before")
	assert(Sheens(env, K, reskins) == sheens, "Unit Frames turned on again runs its portrait sheen as before")
	K.Options.Write("Appearance", "motion", "off")
	assert(Sheens(env, K, reskins) == 0, "Unit Frames turned on again stops its portrait sheen when Motion turns off")
	K.Options.Write("Appearance", "motion", "full")
	assert(Sheens(env, K, reskins) == sheens, "Unit Frames turned on again runs its portrait sheen when Motion turns back on")
	M.Settled(env, K, "a HUD style change with Unit Frames off")
end

print("ok: a module that is off takes no alpha, motion, follow or queued work, and comes back at the alpha and place it would have")
