-- test-setup-rerun-xp.lua: after setup runs again, or General > HUD style switches, from Medallions to Frames, the experience bar takes the width and height a first-run Frames setup gives it, not the Medallions slab strip's, while Medallions keeps its strip and a size set by hand survives a round trip.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")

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

local function Settle(env)
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

-- Picks a HUD style on its card in General > HUD style, as a player does.
local function Pick(env, K, style)
	assert(K.Options.Open("General") == true, "the General page must open")
	Settle(env)
	local ns = env._addons.KstyleUI_Options
	local index
	for i, item in ipairs(ns.Window.State().items) do
		if item.label == K.L["HUD style"] then index = i end
	end
	assert(index, "General must have a HUD style row")
	local content = ns.Window.Parts().content
	content:ScrollToIndex(index, true)
	local card
	for _, row in ipairs(content.rows) do
		if row.index == index and row:IsShown() then
			for _, each in ipairs(row.controls.pictures.cards) do
				if each.value == style then card = each end
			end
		end
	end
	assert(card, "the HUD style row must show a " .. style .. " card")
	W.Click(card)
	Settle(env)
	assert(K.HudStyle.Current() == style, "a click on the " .. style .. " card must switch to it, got " .. tostring(K.HudStyle.Current()))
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
	local label = "General > HUD style switched from Medallions to Frames"
	local env, K = Boot("medallions")
	Pick(env, K, "frames")
	Same(label, Rect(K), FRAMES)
	Pick(env, K, "medallions")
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
	Pick(env, K, "medallions")
	Same(label .. ", under Medallions", Rect(K), MEDALLIONS)
	Pick(env, K, "frames")
	Same(label .. ", back under Frames", Rect(K), hand)
	Clean(label, env, K)
end

print("setup rerun xp ok")
