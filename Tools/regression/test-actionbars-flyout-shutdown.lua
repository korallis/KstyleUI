-- test-actionbars-flyout-shutdown.lua: a flyout rebuild waiting for combat to end or for the next frame does no work once Action Bars is off, and a re-enable stores the current spells.
local AB = dofile("Tools/regression/actionbars_env.lua")

local function new()
	local env, K, ns = AB.New({
		setup = function(e)
			e._game.flyouts[9] = { name = "Portals", slots = { { spellID = 10059, name = "Portal: Stormwind" } } }
			e._game.slots[1] = { texture = 135744, type = "flyout", id = 9 }
		end,
	})
	AB.Enable(env, K)
	local scans = 0
	local read = env.GetFlyoutInfo
	env.GetFlyoutInfo = function(...)
		scans = scans + 1
		return read(...)
	end
	local function Scans()
		return scans
	end
	return env, K, ns, Scans
end

local function LearnSecondPortal(env)
	table.insert(env._game.flyouts[9].slots, { spellID = 11416, name = "Portal: Ironforge" })
end

-- Action Bars is switched off in combat, then a spell is learned: the switch-off runs first at combat end.
do
	local env, K, ns, Scans = new()
	local frame = ns.flyout.frame
	assert(frame:GetAttribute("flyout9n") == 1, "the flyout is stored at enable")
	env.SetCombat(true)
	K.Modules.Disable("ActionBars")
	LearnSecondPortal(env)
	env.FireEvent("SPELLS_CHANGED")
	env.RunTimers()
	local before = Scans()
	env.SetCombat(false)
	env.RunTimers()
	assert(not K.Modules.IsRunning("ActionBars"), "the module stopped at combat end")
	assert(Scans() == before, "the queued flyout rebuild must not scan after shutdown, scanned " .. (Scans() - before) .. " flyouts")
	assert(frame:GetAttribute("flyout9n") == 1, "the queued flyout rebuild must not write attributes after shutdown")
	K.Modules.Enable("ActionBars")
	env.RunTimers()
	assert(frame:GetAttribute("flyout9n") == 2, "a re-enable stores the spells learned while off")
	assert(#env._errors == 0, AB.Errors(env))
end

-- A rebuild queued for the next frame is outlived by a switch-off in the same frame.
do
	local env, K, ns, Scans = new()
	local frame = ns.flyout.frame
	LearnSecondPortal(env)
	env.FireEvent("SPELLS_CHANGED")
	K.Modules.Disable("ActionBars")
	local before = Scans()
	env.RunTimers()
	assert(Scans() == before, "the next-frame flyout rebuild must not scan after shutdown, scanned " .. (Scans() - before) .. " flyouts")
	assert(frame:GetAttribute("flyout9n") == 1, "the next-frame flyout rebuild must not write attributes after shutdown")
	K.Modules.Enable("ActionBars")
	env.RunTimers()
	assert(frame:GetAttribute("flyout9n") == 2, "a re-enable stores the spells learned while off")
	env.FireEvent("SPELLS_CHANGED")
	env.RunTimers()
	assert(Scans() > before, "flyout changes rebuild again once Action Bars is back on")
	assert(#env._errors == 0, AB.Errors(env))
end

-- The rebuild queued in combat still runs when Action Bars stays on.
do
	local env, _, ns, Scans = new()
	env.SetCombat(true)
	LearnSecondPortal(env)
	env.FireEvent("SPELLS_CHANGED")
	env.RunTimers()
	local before = Scans()
	env.SetCombat(false)
	assert(Scans() > before and ns.flyout.frame:GetAttribute("flyout9n") == 2, "combat end stores the spell learned in combat")
	assert(#env._errors == 0, AB.Errors(env))
end

print("ok actionbars flyout shutdown")
