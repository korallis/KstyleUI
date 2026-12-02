-- test-databars-xp-caption.lua: Caption under the line (DataBars xp.caption) hides the Medallions experience caption, keeps it hidden through hover, level-up and a style round trip, frees the docked strip's right wing, leaves the saved text choice alone and never touches the Frames caption.
local D = dofile("Tools/regression/databars_env.lua")
local W = D.W

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local DOT = " \194\183 "
local env, K, ns, game = D.New({ game = { level = 11, xp = 3400, xpMax = 10000, rested = 1400 } })
local function settle() env.RunTimers() W.Settle(env) end
local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end
settle()
local xp, strip = ns.Bars.views.xp, ns.Strip.view
local CAPTION = "34%" .. DOT .. "rested " .. math.ceil(1400 / 10000 * 100) .. "%"

-- The default is today's look: the caption shows under the line's right end.
eq(K.Options.Read("DataBars", "xp.caption"), true, "the caption is on by default")
eq(K.HudStyle.Current(), "medallions", "the test starts under Medallions")
eq(xp.text:IsShown(), true, "the default caption shows")
eq(xp.text:GetText(), CAPTION, "and reads the percent and the rested share")
local row = assert(K.Options.Row("DataBars", "xp.caption"), "the switch has a settings row")
eq(row.type, "toggle", "the row is a toggle")
eq(row.label, K.L["Caption under the line"], "the row's label")
eq(row.help, K.L["Medallions: the level and rested text under the experience line."], "the row's help")
eq(row.showWhen(ns.Settings()), true, "the row shows under Medallions")
eq(strip.slab, xp, "the data bar docks under the experience line")
local function rightWing()
	local _, relative = strip.zones.right:GetPoint(1)
	return relative
end
eq(rightWing(), xp.text, "the docked right wing ends before the caption")

-- Off: no caption, no plate, no scrim, and the player's text choice is untouched.
local text = K.Options.Read("DataBars", "xp.text")
K.Options.Write("DataBars", "xp.caption", false)
settle()
eq(xp.text:IsShown(), false, "switched off, the caption hides")
eq(xp.plate:IsShown(), false, "and draws no plate")
eq(K.Options.Read("DataBars", "xp.text"), text, "the saved text choice stays as it was")
eq(ns.Bars.Settings(xp).text, "none", "the Medallions copy of the settings carries no text")
eq(rightWing(), strip.frame, "the docked right wing runs to the plate's end")
eq(strip.xpRule:IsShown(), false, "with no rule before a missing caption")
eq(xp.fill:GetValue(), 3400, "the line still fills")
eq(xp.track:GetValue(), 4800, "and still shows the rested reach")
W.Enter(xp.holder)
eq(xp.text:IsShown(), false, "pointing at the line does not bring the caption back")
assert(K.Widgets.Tooltip():IsOwned(xp.holder), "the line keeps its tooltip")
W.Leave(xp.holder)
game.level, game.xp, game.rested = 12, 2500, 0
env.FireEvent("PLAYER_LEVEL_UP", 12)
settle()
eq(xp.text:IsShown(), false, "a level-up does not bring it back")
noErrors("caption off")

-- On again: the caption returns with fresh values and the wing ends before it.
K.Options.Write("DataBars", "xp.caption", true)
settle()
eq(xp.text:IsShown(), true, "switched on, the caption returns")
eq(xp.text:GetText(), "25%", "with the current values")
eq(rightWing(), xp.text, "and the right wing ends before it again")

-- Frames: the switch is a Medallions look; the Frames caption keeps the player's text setting.
K.Options.Write("DataBars", "xp.caption", false)
K.Options.Write("HudStyle", "style", "frames")
settle()
eq(row.showWhen(ns.Settings()), false, "the row hides under Frames")
eq(xp.text:IsShown(), true, "the Frames caption ignores the Medallions switch")
eq(xp.text:GetText(), "Level 12" .. DOT .. "25%", "and reads the Frames text")
K.Options.Write("HudStyle", "style", "medallions")
settle()
eq(xp.text:IsShown(), false, "back on Medallions the saved switch holds")
eq(K.Options.Read("DataBars", "xp.caption"), false, "the style round trip leaves the switch alone")
noErrors("style round trip")

-- The module switched on with the caption already off draws none on its first paint.
env, K, ns = D.New({ game = { level = 11, xp = 3400, xpMax = 10000, rested = 1400 }, enable = false })
K.Options.Write("DataBars", "xp.caption", false)
K.Modules.Enable("DataBars")
settle()
xp = ns.Bars.views.xp
eq(xp.text:IsShown(), false, "the first paint draws no caption")
strip = ns.Strip.view
eq(strip.xpRule ~= nil and strip.xpRule:IsShown(), false, "the docked strip draws no rule for it")
eq(rightWing(), strip.frame, "and its right wing runs to the plate's end")
noErrors("first paint")

print("databars XP caption ok")
