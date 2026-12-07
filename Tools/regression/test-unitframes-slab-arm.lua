-- test-unitframes-slab-arm.lua: the fitted player and target slabs dock their arms to the Medallions action slab only while Action Bars runs with the crest, bars 1 and 2 are joined in one row (the applied join wins over the saved one until combat ends) and stand less than half a unit from their default places, shown (a bar Layout does not know counts as home), and the unit frame stands at its own (a frame Layout does not know does not); Action Bars off, split, rows or fives, a bar or the frame moved, Fitted slabs off or the Frames style take the arms away, and each way back docks them again.
local Suite = dofile("Tools/regression/suite_env.lua")
local env, K = Suite.New(nil, 1920, 1080)
local choice = K.Setup.NewChoice()
choice.hudStyle, choice.layout = "medallions", "DPS"
assert(K.Setup.Apply(choice))
env.RunTimers()
local frames = env._addons.KstyleUI_UnitFrames.Frames

local function arms(label, player, target)
	env.RunTimers()
	for kind, docked in pairs({ player = player, target = target == nil and player or target }) do
		local arm = frames.Get(kind).views[1].dock
		assert((arm ~= nil and arm:IsShown()) == docked, label .. ": the " .. kind .. " arm docks " .. tostring(docked))
	end
end

arms("default", true)
local y = K.Layout.Get("actionbars.bar1").y
assert(K.Layout.Set("actionbars.bar1", "y", y + 0.4))
arms("bar 1 0.4 units off its default", true)
assert(K.Layout.Set("actionbars.bar1", "y", y + 0.6))
arms("bar 1 0.6 units off its default", false)
assert(K.Layout.Set("actionbars.bar1", "y", y + 0.5))
arms("bar 1 exactly half a unit off its default", false)
K.Layout.Reset("actionbars.bar1")
arms("bar 1 reset", true)
local x = K.Layout.Get("unitframes.player").x
assert(K.Layout.Set("unitframes.player", "x", x - 10))
arms("the player frame moved", false, true)
K.Layout.Reset("unitframes.player")
arms("the player frame reset", true)
local element = K.Layout.Element
local function Unknown(missing, label, player, target)
	K.Layout.Element = function(key)
		if key == missing then return nil end
		return element(key)
	end
	frames.Relayout(frames.Get("player"))
	frames.Relayout(frames.Get("target"))
	arms(label, player, target)
	K.Layout.Element = element
end
Unknown("actionbars.bar2", "bar 2 unknown to Layout counts as home", true)
Unknown("unitframes.player", "the player frame unknown to Layout", false, true)
frames.Relayout(frames.Get("player"))
arms("the player frame known again", true)

K.Options.Write("ActionBars", "slab", false)
arms("bars 1 and 2 split", false)
K.Options.Write("ActionBars", "slab", true)
arms("bars 1 and 2 joined", true)
env.SetCombat(true)
K.Options.Write("ActionBars", "slab", false)
assert(K.Store.Module("ActionBars").slabApplied == "joined", "the split waits for combat to end")
assert(K.Layout.Dock.SlabOpen() == true, "the applied join, not the saved split, decides until combat ends")
arms("split saved in combat, still joined", true)
env.SetCombat(false)
arms("the split applied after combat", false)
assert(K.Layout.Dock.SlabOpen() == false, "the slab closes its dock once the split applies")
K.Options.Write("ActionBars", "slab", true)
arms("joined again", true)

K.Options.Write("ActionBars", "extraBarsLayout", "rows")
arms("bars 4 and 5 in rows", false)
K.Options.Write("ActionBars", "extraBarsLayout", "fives")
arms("bars 4 and 5 in fives", false)
K.Options.Write("ActionBars", "extraBarsLayout", "beside")
arms("bars 4 and 5 beside", true)
K.Options.Write("ActionBars", "extraBarsLayout", "off")
arms("bars 4 and 5 off", true)

assert(K.Layout.Set("actionbars.bar2", "shown", "never"))
arms("bar 2 hidden by its Shown rule", false)
assert(K.Layout.Set("actionbars.bar2", "shown", "always"))
arms("bar 2 shown again", true)
K.Modules.Disable("ActionBars")
arms("Action Bars off", false)
K.Modules.Enable("ActionBars")
arms("Action Bars on", true)
K.Options.Write("UnitFrames", "fittedSlabs", false)
arms("Fitted slabs off", false)
K.Options.Write("UnitFrames", "fittedSlabs", true)
arms("Fitted slabs on", true)
K.Options.Write("HudStyle", "style", "frames")
arms("the Frames style", false)
K.Options.Write("HudStyle", "style", "medallions")
arms("Medallions again", true)
assert(#env._errors == 0 and K.ErrorCount() == 0, "no errors: " .. tostring(env._errors[1]))
assert(K.Layout.Dock.AtHome("no.such.element") == nil, "an unknown element has no home")
print("unitframes slab arm ok")
