-- test-meters-swing-restyle.lua: switching the HUD style from Medallions to Frames, from General > HUD style or by running setup again, gives the swing timer the width and place a first-run Frames setup gives it, and switching back gives Medallions its own (the bug: Frames kept the Medallions width until a reload).
local Suite = dofile("Tools/regression/suite_env.lua")

-- Layout.Rect returns left, bottom, width and height; the width is checked first because it is what the bug changed.
local SIDES = { { 3, "width" }, { 1, "left" }, { 2, "bottom" }, { 4, "height" } }

local function Boot(style)
	local env, K = Suite.New(nil, 1920, 1080, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = style, "DPS"
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	return env, K
end

local function Rect(K)
	return { K.Layout.Rect("meters.swing") }
end

local function Click(frame)
	frame:GetScript("OnClick")(frame, "LeftButton", false)
end

local function Same(label, K, want)
	local got = Rect(K)
	for _, side in ipairs(SIDES) do
		local i = side[1]
		assert(math.abs(got[i] - want[i]) < 0.01, label .. ": the swing timer's " .. side[2] .. " must be " .. want[i] .. " as after a first-run setup, got " .. got[i])
	end
	local saved = K.Store.Layout()["meters.swing"]
	assert(type(saved) ~= "table" or saved.width == nil and saved.anchor == nil, label .. ": the swing timer must not be saved as sized or placed by hand")
end

local function Switch(env, K, style)
	K.Options.Write("HudStyle", "style", style)
	env.RunTimers()
	assert(K.HudStyle.Current() == style, "the HUD style must be " .. style .. ", got " .. tostring(K.HudStyle.Current()))
end

local function Clean(label, env, K)
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error, got " .. tostring(env._errors[1]))
end

-- The Frames swing timer is 260 units wide (the Meters README's element table); pixel snapping moves it under half a unit.
local FRAMES_WIDTH = 260

local medallionsEnv, M = Boot("medallions")
local framesEnv, F = Boot("frames")
local fresh = { medallions = Rect(M), frames = Rect(F) }
assert(math.abs(fresh.frames[3] - FRAMES_WIDTH) < 0.5, "a first-run Frames setup draws the swing timer " .. FRAMES_WIDTH .. " units wide, got " .. fresh.frames[3])
assert(fresh.medallions[3] < fresh.frames[3] - 1, "a first-run Medallions setup draws the swing timer narrower than Frames, so a switch has a width to change")

Switch(medallionsEnv, M, "frames")
Same("Medallions switched to Frames in the HUD options", M, fresh.frames)
Switch(medallionsEnv, M, "medallions")
Same("then back to Medallions", M, fresh.medallions)
Switch(medallionsEnv, M, "frames")
Same("then to Frames again", M, fresh.frames)
Clean("the HUD options switch", medallionsEnv, M)

Switch(framesEnv, F, "medallions")
Same("a first-run Frames setup switched to Medallions", F, fresh.medallions)
Switch(framesEnv, F, "frames")
Same("then back to Frames", F, fresh.frames)
Clean("the round trip from Frames", framesEnv, F)

local env, K = Boot("medallions")
K.Setup.Open()
env.RunTimers()
K.Setup.Go(2)
Click(K.Setup.window.styleCards.frames)
K.Setup.Go(5)
Click(K.Setup.window.apply)
env.RunTimers()
assert(K.HudStyle.Current() == "frames", "setup run again choosing Frames must apply Frames, got " .. tostring(K.HudStyle.Current()))
Same("setup run again from Medallions, choosing Frames", K, fresh.frames)
Clean("the setup re-run", env, K)

print("swing restyle ok")
