-- test-layout-crest-unflanked.lua: with bars 1 and 2 both off the slab builds no crest (Layouts.CrestBuilt, the rule Slab.Builds reads), so the layout reserves no crest gap and lifts no column for one: Show the crest on the Action Bars page, and Show the crest and Where the crest sits on the Crest page, all hidden or greyed there, change neither the XP strip's width, nor the column above the slab, nor the HUD size the setup allows. Join bars 1 and 2 in the slab still places the XP strip there, so it stays listed and acts. With bar 1 alone the crest is built apart, and the same choices move them again. Under a gamepad the crest hides but the layout still reads those choices, so their rows stay listed and enabled and move the XP strip there (round 5 review: the hidden rows still resized the XP strip and lifted the column).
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

-- Row(module, key) -> "listed", "greyed" or "hidden", as the settings window draws the row now.
local function Row(module, key)
	local row = assert(K.Options.Row(module, key), module .. " " .. key .. " has a row")
	local settings = K.Store.Module(module)
	if row.showWhen and not row.showWhen(settings) then return "hidden" end
	if row.disableWhen and row.disableWhen(settings) then return "greyed" end
	return "listed"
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
-- The join still places the XP strip with both bars off (in the slab's place, or in its own), and it is the applied
-- join ns.ApplyJoin swaps bars 1 and 2's saved geometry by, so Join bars 1 and 2 in the slab stays listed and acts
-- there (round 6 review: it hid while it still moved the XP strip).
local join = Row("ActionBars", "slab")
Write("ActionBars", "slab", false)
local apart = Read()
Write("ActionBars", "slab", true)
if apart == none then problems[#problems + 1] = "bars 1 and 2 off: Join bars 1 and 2 in the slab no longer moves the XP strip (" .. none .. ")" end
if join ~= "listed" then problems[#problems + 1] = "bars 1 and 2 off: Join bars 1 and 2 in the slab is " .. join .. ", though it moves the XP strip (" .. apart .. ", not " .. none .. ")" end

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

-- Under a gamepad KstyleUI's bars and crest hide, but the layout reads only the saved choices (it sees no input style),
-- so the rows it reads still move the XP strip there: each stays listed and enabled (round 5 follow-up: a gamepad hid
-- them while they acted). Bar 1 at Button size 49, where joining the slab moves the layout too; at the DPS preset's own
-- size the joined and split strips happen to match.
local function Input(gamepad)
	local styles = env.Enum.InputDeviceInterfaceType
	env._interfaceStyle = gamepad and styles.Gamepad or styles.Mkb
	env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION")
	env.RunTimers()
end

local LAID = { { "ActionBars", "crest", false }, { "ActionBars", "slab", false }, { "Crest", "placement", "free" }, { "Crest", "look", "minimal" } }
Write("ActionBars", "bar2.enabled", true)
local size = K.Options.Read("ActionBars", "bar1.size")
Write("ActionBars", "bar1.size", 49)
Input(true)
assert(env._addons.KstyleUI_ActionBars.gamepad == true and not bars.Slab.hub:IsVisible(), "positive control: the gamepad hides the crest")
local gamepad = Read()
for _, choice in ipairs(LAID) do
	local module, key, value = choice[1], choice[2], choice[3]
	local before = K.Options.Copy(K.Options.Read(module, key))
	local state = Row(module, key)
	Write(module, key, value)
	local now = Read()
	Write(module, key, before)
	if now == gamepad then problems[#problems + 1] = string.format("under a gamepad %s %s = %s no longer moves the layout: %s", module, key, tostring(value), now) end
	if state ~= "listed" then problems[#problems + 1] = string.format("under a gamepad %s %s is %s, though writing it moves the layout (%s, not %s)", module, key, state, now, gamepad) end
end
Input(false)
Write("ActionBars", "bar1.size", size)

assert(K.ErrorCount() == 0 and #env._errors == 0, tostring(env._errors[1]))
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("test-layout-crest-unflanked: ok")
