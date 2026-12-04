-- test-options-profile-text.lua: a profile switch at the same window scale applies the new profile's readable-text choice, both ways, open or closed.
local O = dofile("Tools/regression/options_env.lua")
local env, K, ns = O.New()
local function settle()
	env.RunTimers()
	O.W.Settle(env)
	env.RunTimers()
end

assert(K.Store.CreateProfile("Compact"))
assert(K.Store.SetProfile("Compact"))
K.Options.Write("OptionsPresentation", "readableText", false)
K.Store.Layout()["Options.Window"] = { scale = 0.65 }
assert(K.Store.SetProfile("Default"))
K.Store.Layout()["Options.Window"] = { scale = 0.65 }

K.Options.Open("General")
settle()
local search = ns.Window.Parts().search
local function pixels()
	local _, size = search:GetFont()
	return size * K.Widgets.ScaleFactor(search) / K.Scale.Pixel(1)
end
local floor = K.Scale.TextFloor() - 0.01
assert(pixels() >= floor, ("Default keeps the font floor, drew %.1f px"):format(pixels()))

assert(K.Store.SetProfile("Compact"))
settle()
assert(not K.Options.Read("OptionsPresentation", "readableText"))
assert(pixels() < floor, ("Compact kept the font floor at %.1f px"):format(pixels()))

assert(K.Store.SetProfile("Default"))
settle()
assert(pixels() >= floor, ("switching back to Default restores the font floor, drew %.1f px"):format(pixels()))

K.Options.Open(false)
settle()
assert(not search:IsVisible(), "the settings window closes")
assert(K.Store.SetProfile("Compact"))
settle()
K.Options.Open("General")
settle()
assert(pixels() < floor, ("Compact chosen while closed keeps the font floor on open at %.1f px"):format(pixels()))
assert(K.Store.SetProfile("Default"))
K.Options.Open(false)
settle()
K.Options.Open("General")
settle()
assert(pixels() >= floor, ("Default chosen while open and reopened keeps the font floor, drew %.1f px"):format(pixels()))
assert(#env._errors == 0, table.concat(env._errors, "\n"))
print("ok options profile text")
