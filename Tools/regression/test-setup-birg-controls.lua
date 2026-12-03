-- test-setup-birg-controls.lua: the Controls choice (Keyboard or Gamepad bars) and Birg's settings bundle, which detaches the slab and so turns both splits off (the Birg build specification, step 29, review round 2): into Birg, out of it, and through the HUD style under it, out of combat and in combat, the bars wear the set picked when the waiting work runs (Action Bars off in between too, and a relog before it is switched on), and a set picked on the settings page meanwhile wins; with Birg never picked, applying Light or a role saves, byte for byte, what it saves with no such repair, and Light in Medallions still turns both splits off. Its twins run the rest through this file, each inside its CPU budget: -combat (the same journeys picked in combat) and -never (Birg never picked).
local AB = dofile("Tools/regression/actionbars_env.lua")
local W = AB.W

local RUN = rawget(_G, "BIRG_CONTROLS") or { journeys = true, combat = false }

local function Settle(env)
	env.RunTimers(); W.Settle(env); env.RunTimers()
end

local function Bars()
	local env, K = AB.New({ setup = function(e)
		e.UnitPowerType = function() return 1, "RAGE" end
		e.UnitPower = function() return 40 end
		e.UnitPowerMax = function() return 100 end
		e.UnitPowerPercent = function() return 0.4 end
		e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
		e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
	end })
	AB.Enable(env, K)
	env.RunTimers()
	return env, K
end

-- Pick(env, K, options): Setup.Apply with a layout (or Light) and a Controls choice, in combat or not; after(K) runs
-- between Apply and the end of combat.
local function Pick(env, K, options)
	local choice = K.Setup.NewChoice()
	choice.controls, choice.hudStyle = options.controls, options.style or "medallions"
	if options.layout == "Light" then choice.light = true else choice.layout = options.layout end
	if options.bars ~= nil then choice.modules.ActionBars = options.bars end
	if options.combat then env.SetCombat(true) end
	assert(K.Setup.Apply(choice), "Apply takes " .. options.layout)
	if options.after then options.after(K) end
	Settle(env)
	if options.combat then
		env.SetCombat(false)
		Settle(env)
	end
end

-- Wears(K, set, what): the bars wear one whole Controls set, read as the settings page reads it.
local function Wears(K, set, what)
	local cfg, pad = K.Store.Module("ActionBars"), set == "Gamepad"
	local found = string.format("%s, bars %d and %d, split %s and %s", tostring((K.Setup.Looks.Controls())), cfg.bar1.buttons, cfg.bar2.buttons, cfg.bar1.split, cfg.bar2.split)
	assert(K.Setup.Looks.Controls() == set, what .. ": Controls reads " .. set .. ", got " .. found)
	assert(cfg.bar1.buttons == (pad and 8 or 12) and cfg.bar2.buttons == cfg.bar1.buttons and cfg.bar1.split == (pad and "on" or "off") and cfg.bar2.split == cfg.bar1.split, what .. ": both bars wear it, got " .. found)
end

-- 6b. In combat too: the set is the one picked when the waiting work runs, into Birg and out of it -------------------

if RUN.journeys then
	local combat = RUN.combat
	do
		local set, other = "Gamepad", "Keyboard"
		local where = combat and "in combat" or "out of combat"
		local env, K = Bars()
		local cfg = K.Store.Module("ActionBars")
		local function Other(k) k.Setup.Looks.ApplyControls(other) end
		Pick(env, K, { layout = "Birg", controls = set, combat = combat })
		assert(cfg.slab == false and cfg.slabApplied == "detached", where .. ": Birg's bundle detached the bars")
		Wears(K, set, where .. ": into Birg")
		Pick(env, K, { layout = "DPS", controls = other, combat = combat })
		assert(cfg.slab ~= false and cfg.slabApplied == "joined", where .. ": leaving Birg joined the bars")
		Wears(K, other, where .. ": out of Birg with another set picked")
		Pick(env, K, { layout = "Birg", combat = combat })
		Wears(K, other, where .. ": into Birg with no set picked")
		K.Setup.Looks.ApplyControls(set)
		Settle(env)
		Pick(env, K, { layout = "Tank", combat = combat })
		Wears(K, set, where .. ": out of Birg with the set picked under it on the settings page")
		Pick(env, K, { layout = "Birg", controls = set, combat = combat, after = Other })
		Wears(K, other, where .. ": into Birg, with another set picked before the waiting work ran")
		Pick(env, K, { layout = "DPS", controls = other, combat = combat, after = function(k) k.Setup.Looks.ApplyControls(set) end })
		Wears(K, set, where .. ": out of Birg, with another set picked before the waiting work ran")
		-- The HUD style takes the bundle off and puts it back.
		Pick(env, K, { layout = "Birg", controls = set, style = "frames", combat = combat })
		Wears(K, set, where .. ": into Birg from Frames")
		for _, style in ipairs({ "frames", "medallions" }) do
			if combat then env.SetCombat(true) end
			K.Options.Write("HudStyle", "style", style)
			Settle(env)
			if combat then
				env.SetCombat(false)
				Settle(env)
			end
			Wears(K, set, where .. ": under Birg, the HUD style to " .. style)
			set, other = other, set
			K.Setup.Looks.ApplyControls(set)
			Settle(env)
		end
		Wears(K, set, where .. ": a set picked under Birg after the round trip")
		assert(#env._blocked == 0, where .. ": nothing protected was touched in combat, " .. tostring(env._blocked[1]))
		assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
		collectgarbage("collect")
	end
	-- Action Bars off while the bundle comes off: the bars join when it is switched on, after the set was picked.
	local where = "Action Bars off" .. (combat and ", in combat" or "")
	do
		local on = combat
		local env, K = Bars()
		Pick(env, K, { layout = "Birg", controls = "Gamepad" })
		K.Modules.Disable("ActionBars")
		Settle(env)
		Pick(env, K, { layout = "DPS", controls = "Keyboard", bars = on, combat = combat })
		if not on then
			assert(K.Store.Module("Bundle").controls == "Keyboard", where .. ": the set is owed until Action Bars is on")
			-- A relog in between: the listener is gone, and the login pass takes it up again from what is saved.
			K.Callbacks.Unregister("ModuleChanged", "Bundle")
			K.Setup.Bundle.Refresh()
			K.Modules.Enable("ActionBars")
			Settle(env)
		end
		Wears(K, "Keyboard", where .. ": out of Birg with Action Bars switched on " .. (on and "by setup" or "later"))
		assert(K.Store.Module("Bundle").controls == nil, where .. ": nothing is owed any more")
		assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
		collectgarbage("collect")
	end
end

-- 6c. With Birg never picked, Light and the roles save what they save with no repair at all -------------------------

local function Serial(value)
	if type(value) ~= "table" then return type(value) .. ":" .. tostring(value) end
	local keys, out = {}, {}
	for key in pairs(value) do keys[#keys + 1] = key end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for _, key in ipairs(keys) do out[#out + 1] = tostring(key) .. "=" .. Serial(value[key]) end
	return "{" .. table.concat(out, ",") .. "}"
end

for _, style in ipairs(RUN.never and { "medallions", "frames" } or {}) do
	for _, layout in ipairs(style == "medallions" and { "Light", "DPS", "Tank", "Healer" } or { "Light", "DPS" }) do
		local what = layout .. " with Gamepad, " .. style .. ", Birg never picked"
		local saved, worn, splits = {}, {}, {}
		for _, repair in ipairs({ true, false }) do
			local env, K = Bars()
			local at = #saved + 1
			worn[at] = 0
			local wear = K.Setup.Looks.ApplyControls
			K.Setup.Looks.ApplyControls = function(...)
				worn[at] = worn[at] + 1
				return wear(...)
			end
			if not repair then K.Setup.Looks.Controls = function() return nil end end
			Pick(env, K, { layout = layout, controls = "Gamepad", style = style })
			local cfg, bundle = K.Store.Module("ActionBars"), K.Store.Module("Bundle")
			assert(bundle.applied == "" and bundle.controls == nil and next(bundle.marks) == nil, what .. ": the bundle was never worn")
			splits[at] = table.concat({ cfg.bar1.buttons, cfg.bar2.buttons, cfg.bar1.split, cfg.bar2.split }, " ")
			saved[#saved + 1] = Serial(K.Store.Data())
			assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
			collectgarbage("collect")
		end
		assert(saved[1] == saved[2], what .. ": the saved settings are the same, byte for byte, with and without the repair")
		assert(worn[1] == 1 and worn[2] == 1, what .. ": Apply wears the set once, got " .. worn[1] .. " and " .. worn[2])
		-- Light in Medallions detaches the slab, which turns both splits off, as it did before Birg.
		local want = layout == "Light" and style == "medallions" and "8 8 off off" or "8 8 on on"
		assert(splits[1] == want and splits[2] == want, what .. ": the bars end at " .. want .. ", got " .. splits[1] .. " and " .. splits[2])
	end
end

print("setup birg controls ok" .. (RUN.never and ": Birg never picked" or RUN.combat and ": in combat" or ""))
