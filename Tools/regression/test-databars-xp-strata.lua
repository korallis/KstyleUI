-- test-databars-xp-strata.lua: Elements > Experience bar > Strata reads the layer the bar draws in (Low on the Medallions slab, Medium under Frames) from login on; a chosen layer applies, survives a reload and a join or split of bars 1 and 2, and a reset gives the slab's layer back.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local KEY = "databars.xp"

local function eq(a, b, what) assert(a == b, what .. ": " .. tostring(a) .. " differs from " .. tostring(b)) end

local function Boot(style, saved)
	local env, K = Suite.New(saved, 1920, 1080, nil, not saved and function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = style, "DPS"
		assert(K.Setup.Apply(choice))
	end or nil)
	env.RunTimers()
	return env, K
end

local function Check(env, K, want, when)
	env.RunTimers()
	eq(K.Layout.Get(KEY).strata, want, when .. ": the Strata setting")
	eq(K.Layout.Element(KEY).frame:GetFrameStrata() or "MEDIUM", want, when .. ": the layer the bar draws in")
end

local function Choose(env, K, strata)
	assert(K.Layout.Set(KEY, "strata", strata))
	env.RunTimers()
end

local function Reload(env)
	env.FireEvent("PLAYER_LOGOUT")
	return Boot(nil, CoreEnv.DeepCopy(env.KstyleUIDB))
end

do
	local env, K = Boot("medallions")
	Check(env, K, "LOW", "Medallions after login")
	Choose(env, K, "MEDIUM")
	Check(env, K, "MEDIUM", "Medium chosen on the slab")
	env, K = Reload(env)
	Check(env, K, "MEDIUM", "Medium chosen on the slab, after a reload")
	Choose(env, K, "LOW")
	Check(env, K, "LOW", "Low chosen again")
	env, K = Reload(env)
	Check(env, K, "LOW", "Low chosen again, after a reload")
	Choose(env, K, "HIGH")
	for _, slab in ipairs({ false, true }) do
		K.Options.Write("ActionBars", "slab", slab)
		Check(env, K, "HIGH", "High chosen, then bars 1 and 2 " .. (slab and "joined" or "split"))
	end
	assert(K.Layout.Reset(KEY))
	Check(env, K, "LOW", "High chosen, bars split and joined, then reset")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

do
	local env, K = Boot("frames")
	Check(env, K, "MEDIUM", "Frames after login")
	K.Options.Write("HudStyle", "style", "medallions")
	Check(env, K, "LOW", "switched to Medallions")
	K.Options.Write("HudStyle", "style", "frames")
	Check(env, K, "MEDIUM", "back to Frames")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

print("ok databars xp strata")
