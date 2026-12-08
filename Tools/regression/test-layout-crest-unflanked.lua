-- test-layout-crest-unflanked.lua: with bars 1 and 2 both off the slab builds no crest (Layouts.CrestBuilt, the rule Slab.Builds reads), so the layout reserves no crest gap and lifts no column for one: Show the crest on the Action Bars page, and Show the crest and Where the crest sits on the Crest page, all hidden or greyed there, change neither the XP strip's width, nor the column above the slab, nor the HUD size the setup allows. With bar 1 alone the crest is built apart, and the same choices move them again (round 5 review: the hidden rows still resized the XP strip and lifted the column).
local Suite = dofile("Tools/regression/suite_env.lua")
local env, K = Suite.New(nil, 1920, 1080, function(e)
	e.SetCallLog(false)
	e.UnitXP = function() return 30 end
	e.UnitXPMax = function() return 100 end
	e.UnitLevel = function() return 11 end
end, function(_, kit)
	local choice = kit.Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", "DPS"
	assert(kit.Setup.Apply(choice))
end)
local L = K.Setup.Layouts

local function Write(module, key, value)
	assert(K.Options.Write(module, key, value) ~= false)
	env.RunTimers()
end

-- Read() -> what the player sees the crest gap move: the XP strip's width, the bottoms of the player cast bar and the
-- swing timer above the slab, and the largest HUD size the setup allows on this screen.
local function Read()
	local xp = env._addons.KstyleUI_DataBars.Bars.views.xp
	assert(xp.track:IsVisible() and xp.track:GetEffectiveAlpha() > 0, "the XP strip draws")
	local _, cast = K.Layout.Rect("unitframes.castbar.player")
	local _, swing = K.Layout.Rect("meters.swing")
	local cap = L.ScaleLimit(1920, 1080, "DPS", L.Enabled("DPS"), "medallions")
	return string.format("xp %.2f, cast bar %.2f, swing %.2f, size cap %.4f", xp.track:GetWidth(), cast, swing, cap)
end

local CHOICES = {
	{ "ActionBars", "crest", false }, { "ActionBars", "crest", true },
	{ "Crest", "placement", "free" }, { "Crest", "placement", "slab" },
	{ "Crest", "look", "minimal" }, { "Crest", "look", "light" }, { "Crest", "look", "full" },
}

local problems = {}
Write("ActionBars", "bar1.enabled", false)
Write("ActionBars", "bar2.enabled", false)
local bars = env._addons.KstyleUI_ActionBars
assert(not bars.Slab.hub or not bars.Slab.hub:IsVisible(), "bars 1 and 2 off: no crest draws")
local none = Read()
for _, choice in ipairs(CHOICES) do
	Write(choice[1], choice[2], choice[3])
	local now = Read()
	if now ~= none then problems[#problems + 1] = string.format("bars 1 and 2 off, %s %s = %s: %s, not %s", choice[1], choice[2], tostring(choice[3]), now, none) end
end
Write("ActionBars", "crest", false)
local off = Read()
Write("ActionBars", "crest", true)
if off ~= none then problems[#problems + 1] = "bars 1 and 2 off keep a crest gap the crest switched off does not: " .. none .. ", not " .. off end

-- Positive control: bar 1 alone builds the crest, and its look and placement move what Read reads.
Write("ActionBars", "bar1.enabled", true)
local full = Read()
Write("Crest", "look", "minimal")
local minimal = Read()
Write("Crest", "look", "full")
Write("Crest", "placement", "free")
local free = Read()
Write("Crest", "placement", "slab")
assert(minimal ~= full and free ~= full, "positive control: with bar 1 alone the crest's look and placement move the layout (" .. full .. " | " .. minimal .. " | " .. free .. ")")

assert(K.ErrorCount() == 0 and #env._errors == 0, tostring(env._errors[1]))
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("test-layout-crest-unflanked: ok")
