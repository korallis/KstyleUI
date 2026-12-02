-- test-databars-xp-caption.lua: Caption under the line (DataBars xp.caption) hides the Medallions experience caption, keeps it hidden through hover, level-up and a style round trip, frees the docked strip's right wing at once even in combat, waits with the caption while a data bar change is still pending, keeps font changes for after combat, leaves the saved text choice alone, never touches the Frames caption, greys the rows it makes inert and shows in the settings preview.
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

-- In combat the docked strip repaints with the caption at once: no stale rule, no wing over the caption.
env.SetCombat(true)
K.Options.Write("DataBars", "xp.caption", false)
settle()
eq(xp.text:IsShown(), false, "switched off in combat, the caption hides")
eq(strip.xpRule:IsShown(), false, "and its rule goes with it")
eq(rightWing(), strip.frame, "and the right wing runs to the plate's end")
K.Options.Write("DataBars", "xp.caption", true)
settle()
eq(xp.text:IsShown(), true, "switched on in combat, the caption returns")
eq(strip.xpRule:IsShown(), true, "with its rule")
eq(rightWing(), xp.text, "and the right wing ends before it")
env.SetCombat(false)
settle()
eq(xp.text:IsShown(), true, "after combat the caption stays")
eq(strip.xpRule:IsShown(), true, "and so does its rule")
eq(rightWing(), xp.text, "and the wing still ends before it")
noErrors("combat")

-- A data bar change still waiting for combat to end is not applied early by a caption change; the caption waits with it.
local order = table.concat(strip.order, ",")
env.SetCombat(true)
K.Options.Write("DataBars", "strip.placement", "rail")
settle()
K.Options.Write("DataBars", "xp.caption", false)
settle()
eq(xp.text:IsShown(), true, "with a Right rail change pending, the caption waits for combat to end")
eq(table.concat(strip.order, ","), order, "and the docked strip keeps its readouts until then")
eq(rightWing(), xp.text, "with its right wing still ending before the caption")
eq(strip.rail, false, "and stays docked")
eq(strip.slab, xp, "under the experience line")
env.SetCombat(false)
settle()
eq(strip.slab, nil, "after combat the Right rail change applies")
eq(xp.text:IsShown(), false, "and so does the caption switch")
K.Options.Write("DataBars", "strip.placement", "dock")
K.Options.Write("DataBars", "xp.caption", true)
settle()
eq(strip.slab, xp, "back on the dock the strip sits under the line")
eq(table.concat(strip.order, ","), order, "with its readouts")
eq(rightWing(), xp.text, "and the right wing ends before the caption")
noErrors("pending change in combat")

-- Turning the caption on in combat behind a pending Background change keeps the caption and the wing together.
K.Options.Write("DataBars", "xp.caption", false)
settle()
local background = K.Options.Read("DataBars", "strip.background")
env.SetCombat(true)
K.Options.Write("DataBars", "strip.background", 50)
settle()
K.Options.Write("DataBars", "xp.caption", true)
settle()
eq(xp.text:IsShown(), false, "behind a pending change the caption stays off in combat")
eq(rightWing(), strip.frame, "so it never lands on the right wing's readouts")
env.SetCombat(false)
settle()
eq(xp.text:IsShown(), true, "after combat the caption returns")
eq(rightWing(), xp.text, "and the right wing ends before it")
eq(strip.xpRule:IsShown(), true, "with its rule")
K.Options.Write("DataBars", "strip.background", background)
settle()

-- An experience font change in combat waits for combat to end, so the docked readouts never outgrow the room reserved below them.
local fontSize, itemSize = K.Options.Read("DataBars", "xp.fontSize"), strip.items.time.fontSize
env.SetCombat(true)
K.Options.Write("DataBars", "xp.fontSize", 24)
settle()
eq(strip.items.time.fontSize, itemSize, "in combat the docked readouts keep their size")
env.SetCombat(false)
settle()
assert(strip.items.time.fontSize > itemSize, "after combat they take the new size")
K.Options.Write("DataBars", "xp.fontSize", fontSize)
settle()
eq(strip.items.time.fontSize, itemSize, "and the old size comes back with the old setting")
noErrors("held caption and font")

-- The rows the switch makes inert are greyed, and neither row can lock the other.
local function disabled(key)
	local r = K.Options.Row("DataBars", key)
	return r.disableWhen ~= nil and r.disableWhen(ns.Settings()) == true
end
eq(disabled("xp.text"), false, "with the caption on, the Text row works")
eq(disabled("xp.caption"), false, "and so does the switch")
K.Options.Write("DataBars", "xp.caption", false)
eq(disabled("xp.text"), true, "with the caption off, the Text row is greyed under Medallions")
eq(disabled("xp.fontSize"), false, "but the font rows still size the docked strip")
K.Options.Write("DataBars", "xp.text", "none")
eq(disabled("xp.caption"), false, "with no text and the caption off, the switch stays reachable")
K.Options.Write("DataBars", "xp.caption", true)
eq(disabled("xp.caption"), true, "with no text and the caption on, the switch is greyed like the other caption rows")
eq(disabled("xp.text"), false, "and the Text row is free to bring the text back")
K.Options.Write("DataBars", "xp.text", text)
settle()

-- The settings preview follows the switch under Medallions.
local build = assert(K.Options.Preview("DataBars"), "DataBars gives the settings window a preview")
local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
parent:SetSize(248, 400)
local preview = build(parent)
preview:Refresh()
eq(preview.bars.xp.text:IsShown(), true, "the preview shows the caption while it is on")
K.Options.Write("DataBars", "xp.caption", false)
preview:Refresh()
eq(preview.bars.xp.text:IsShown(), false, "and drops it when the switch is off")
eq(preview.bars.rep.text:IsShown(), true, "leaving the other bars' text alone")
K.Options.Write("DataBars", "xp.caption", true)
settle()
noErrors("rows and preview")

-- Frames: the switch is a Medallions look; the Frames caption keeps the player's text setting.
K.Options.Write("DataBars", "xp.caption", false)
K.Options.Write("HudStyle", "style", "frames")
settle()
eq(row.showWhen(ns.Settings()), false, "the row hides under Frames")
eq(xp.text:IsShown(), true, "the Frames caption ignores the Medallions switch")
eq(xp.text:GetText(), "Level 12" .. DOT .. "25%", "and reads the Frames text")
eq(disabled("xp.text"), false, "under Frames the Text row is never greyed by the switch")
preview:Refresh()
eq(preview.bars.xp.text:IsShown(), true, "and the preview shows the Frames caption")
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
