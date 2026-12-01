-- test-setup-rerun-lift.lua: running setup again from Medallions with bar 1 in two rows, choosing Frames or Medallions in the window, saves no position, so bar 2, the unit frames, the cast bars, the swing timer and combat text stand where a first-run setup puts them and still move when bar 1 takes two rows again (KSTY-326).
local Suite = dofile("Tools/regression/suite_env.lua")

-- The elements this re-run saved as placed before the fix, the same twelve for DPS, Tank and Healer at 1920x1080 at Button sizes 45 and 64.
local LIFTED = {
	"actionbars.bar2", "combattext.player", "meters.swing", "unitframes.castbar.player", "unitframes.castbar.target", "unitframes.focus",
	"unitframes.focustarget", "unitframes.pet", "unitframes.player", "unitframes.resource", "unitframes.target", "unitframes.targettarget",
}

local function Boot(style)
	local env, K = Suite.New(nil, 1920, 1080, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = style, "DPS"
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	return env, K
end

local function Click(frame)
	frame:GetScript("OnClick")(frame, "LeftButton", false)
end

local function Bottoms(K)
	local out = {}
	for _, key in ipairs(LIFTED) do
		out[key] = select(2, K.Layout.Rect(key))
	end
	return out
end

local function Same(label, got, want)
	for _, key in ipairs(LIFTED) do
		assert(math.abs(got[key] - want[key]) < 0.01, label .. ": " .. key .. " must stand where a first-run setup puts it, its bottom edge at " .. want[key] .. ", got " .. got[key])
	end
end

for _, pick in ipairs({ "frames", "medallions" }) do
	local label = "setup run again from Medallions with bar 1 in two rows, choosing " .. pick
	local env, K = Boot("medallions")
	K.Options.Write("ActionBars", "bar1.rows", 2)
	env.RunTimers()
	K.Setup.Open()
	env.RunTimers()
	K.Setup.Go(2)
	Click(K.Setup.window.styleCards[pick])
	K.Setup.Go(5)
	Click(K.Setup.window.apply)
	env.RunTimers()
	assert(K.HudStyle.Current() == pick, label .. ": the HUD style must be " .. pick .. ", got " .. tostring(K.HudStyle.Current()))
	assert(K.Store.Module("ActionBars").bar1.rows == 1, label .. ": the setup puts bar 1 back in one row")
	local stored = K.Store.Layout()
	for _, key in ipairs(LIFTED) do
		for _, entry in ipairs({ key, "medallions:" .. key }) do
			assert(type(stored[entry]) ~= "table" or stored[entry].anchor == nil, label .. ": " .. entry .. " must not be saved as placed by hand")
		end
	end
	local fenv, fresh = Boot(pick)
	Same(label, Bottoms(K), Bottoms(fresh))
	K.Options.Write("ActionBars", "bar1.rows", 2)
	fresh.Options.Write("ActionBars", "bar1.rows", 2)
	env.RunTimers()
	fenv.RunTimers()
	Same(label .. ", then bar 1 in two rows again", Bottoms(K), Bottoms(fresh))
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error, got " .. tostring(env._errors[1]))
end

print("setup rerun lift ok")
