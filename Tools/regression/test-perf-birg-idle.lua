-- test-perf-birg-idle.lua: once idle, with every per-frame script settled, the Birg HUD runs as many OnUpdate scripts as DPS's (test-perf-birg.lua measures Birg's event paths; this half is in its own file for the CPU budget).
local Suite = dofile("Tools/regression/suite_env.lua")

-- Idle: after the per-frame scripts settle, Birg runs as many OnUpdate scripts as DPS.
local SETTLE = 600
local function Idle(layout)
	local env, K = Suite.New(nil, 1920, 1080, function(e)
		e.SetQuiet(true)
		e.SetCallLog(false)
	end)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
	local running
	for _ = 1, SETTLE do
		env._now = env._now + 1 / 60
		env.RunTimers()
		running = 0
		for _, frame in ipairs(env._frames) do
			local update = frame._scripts.OnUpdate
			if update and frame:IsVisible() then
				running = running + 1
				update(frame, 1 / 60)
			end
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, layout .. ": the addon raised " .. tostring(env._errors[1]))
	return running
end
local birg, dps = Idle("Birg"), Idle("DPS")
assert(birg == dps, string.format("idle, Birg runs %d OnUpdate scripts, DPS %d", birg, dps))

print(string.format("perf Birg idle ok: %d OnUpdate scripts idle, as DPS", birg))
