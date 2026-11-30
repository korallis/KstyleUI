-- test-setup-rerun-xp.lua: after setup runs again or the HUD style switches from Medallions to Frames, the experience bar takes the width and height a first-run Frames setup gives it, not the Medallions slab strip's, while Medallions keeps its strip and a size set by hand survives a round trip.
local Suite = dofile("Tools/regression/suite_env.lua")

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

local function Rect(K)
	return { K.Layout.Rect("databars.xp") }
end

local function Same(label, got, want)
	for i, side in ipairs({ "left", "bottom", "width", "height" }) do
		assert(math.abs(got[i] - want[i]) < 0.01, label .. ": the experience bar's " .. side .. " must be " .. want[i] .. " as a first-run setup draws it, got " .. got[i])
	end
end

local function Clean(label, env, K)
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error, got " .. tostring(env._errors[1]))
end

local _, frames = Boot("frames")
local _, medallions = Boot("medallions")
local FRAMES, MEDALLIONS = Rect(frames), Rect(medallions)
-- The slab strip is twice a bar's width plus the hub, so a Frames bar that kept it would fail every check below.
assert(MEDALLIONS[3] > FRAMES[3] * 1.5, "the Medallions strip must be wider than the Frames bar for this test to see the fault")

for _, rows in ipairs({ 1, 2 }) do
	local label = "setup run again from Medallions to Frames with bar 1 in " .. rows .. " row(s)"
	local env, K = Boot("medallions")
	K.Options.Write("ActionBars", "bar1.rows", rows)
	env.RunTimers()
	K.Setup.Open()
	env.RunTimers()
	K.Setup.Go(2)
	Click(K.Setup.window.styleCards.frames)
	K.Setup.Go(5)
	Click(K.Setup.window.apply)
	env.RunTimers()
	assert(K.HudStyle.Current() == "frames", label .. ": the HUD style must be frames")
	Same(label, Rect(K), FRAMES)
	Clean(label, env, K)
end

do
	local label = "HUD style switched from Medallions to Frames"
	local env, K = Boot("medallions")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	Same(label, Rect(K), FRAMES)
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	Same(label .. ", then back to Medallions", Rect(K), MEDALLIONS)
	Clean(label, env, K)
end

do
	local label = "a Frames size set by hand, then a round trip through Medallions"
	local env, K = Boot("frames")
	K.Layout.Update("databars.xp", { width = 612, height = 12 })
	env.RunTimers()
	local hand = Rect(K)
	assert(math.abs(hand[3] - 612) < 1 and math.abs(hand[4] - 12) < 1, label .. ": the hand-set size must apply, got " .. hand[3] .. " x " .. hand[4])
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	Same(label .. ", under Medallions", Rect(K), MEDALLIONS)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	Same(label .. ", back under Frames", Rect(K), hand)
	Clean(label, env, K)
end

print("setup rerun xp ok")
