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

local fresh = {}
for _, style in ipairs({ "frames", "medallions" }) do
	local env, K = Boot(style)
	fresh[style] = Rect(K)
	if style == "frames" then
		local width = K.Setup.Layouts.Element("meters.swing").width
		assert(math.abs(fresh.frames[3] - width) < 0.5, "a first-run Frames setup draws the swing timer at its " .. width .. "-unit default width, got " .. fresh.frames[3])
	end
	Clean("first-run " .. style, env, K)
end
assert(fresh.medallions[3] < fresh.frames[3] - 1, "a first-run Medallions setup draws the swing timer narrower than Frames, so a switch has a width to change")

local env, K = Boot("medallions")
Switch(env, K, "frames")
Same("Medallions switched to Frames in the HUD options", K, fresh.frames)
Switch(env, K, "medallions")
Same("then back to Medallions", K, fresh.medallions)
Switch(env, K, "frames")
Same("then to Frames again", K, fresh.frames)
Clean("the HUD options switch", env, K)

env, K = Boot("frames")
Switch(env, K, "medallions")
Same("a first-run Frames setup switched to Medallions", K, fresh.medallions)
Switch(env, K, "frames")
Same("then back to Frames", K, fresh.frames)
Clean("the round trip from Frames", env, K)

env, K = Boot("medallions")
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
