-- test-birg-late-sizes.lua: picking Birg, leaving it and picking it again ends when the game reports a size change only
-- as the frame is next measured (LATE_SIZES). Birg's crest keeps its usual places with Widgets.Keep, which resizes the
-- hub and back; a report that came after the guard let the hub's places be worked out inside themselves without end.
-- At 5120x1440 with the Spread arrangement, as a tester whose game stopped when Birg was picked.
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local DEEPEST = 150
local edit = { saved = {}, active = 1 }
local env, K = Suite.New(nil, 5120, 1440, function(e)
	e.SetQuiet(true)
	e.SetCallLog(false)
	EditModeFake.Install(e, edit)
end)
env.FireEvent("PLAYER_ENTERING_WORLD", true, false)
env.RunTimers()
K.Options.Write("Layout", "arrangement", "spread")
env.RunTimers()
rawset(_G, "LATE_SIZES", true)

local function Guarded(what, fn)
	local looped
	debug.sethook(function()
		if debug.getinfo(DEEPEST, "l") then
			looped = true
			error(what .. ": runs inside itself without end", 0)
		end
		if looped then error(what .. ": runs inside itself without end", 0) end
	end, "", 5000)
	local ok, err = pcall(fn)
	debug.sethook()
	assert(ok and not looped, what .. ": " .. (looped and "runs inside itself without end" or tostring(err)))
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": the addon raised " .. tostring(env._errors[1]))
end

local function Apply(layout)
	Guarded("picking " .. layout, function()
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", layout
		assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
		env.RunTimers()
	end)
	assert(K.Layout.Setting("preset") == layout, layout .. " is picked")
end

for _, layout in ipairs({ "Birg", "DPS", "Birg" }) do Apply(layout) end
Guarded("changing the interface size under Birg", function()
	K.Options.Write("Appearance", "uiScale", 0.8)
	env.RunTimers()
end)
Guarded("changing the bars' button size under Birg", function()
	K.Options.Write("ActionBars", "bar1.size", 44)
	env.RunTimers()
end)
rawset(_G, "LATE_SIZES", nil)
print("birg late sizes ok: Birg, DPS, Birg, an interface size and a button size end")
