-- test-meters-module.lua: KstyleUI_Meters registers off, builds nothing until Enable, places its three elements, declares every setting and cleans up on Disable.
local M = dofile("Tools/regression/meters_env.lua")
local CoreEnv = M.CoreEnv

-- In a group: the damage meter shows only in a group by default (test-meters-drill.lua).
local env, K, ns = M.New({ game = function(e) e._group = { raid = false, size = 2 } end })

-- Off in code, free while off.
local listed = false
for _, name in ipairs(K.Modules.List()) do
	listed = listed or name == "Meters"
end
assert(listed, "the module registers as Meters")
assert(K.Modules.IsEnabled("Meters") == false, "the module is off by default")
assert(#env._frames == env._moduleFrames, "the module made no frames at load")
assert(ns.Swing.holder == nil and ns.Threat.holder == nil and ns.Damage.holder == nil, "no element is built before Enable")

-- Defaults and the settings schema.
local settings = K.Store.Module("Meters")
assert(settings.damage.mode == "auto", "the damage meter's style defaults to auto, KstyleUI's own window (test-meters-damage.lua)")
assert(settings.damage.meter == "DamageDone", "the damage meter shows damage done by default")
assert(settings.threat.warnAt == 80 and settings.threat.dangerAt == 95, "threat warns at 80% and 95%")
assert(settings.swing.mainHand and settings.swing.offHand and settings.swing.ranged, "every swing bar is on")
assert(settings.swing.time == true, "the swing bar shows its seconds left by default: a bare bar mid-screen read as an unlabelled stray")
assert(type(settings.damage.color) == "table" and type(settings.damage.color.r) == "number", "colours are r, g, b tables")

local schema = K.Options.Get("Meters")
assert(type(schema) == "table", "the module declares a settings schema")
assert(type(K.Options.Preview("Meters")) == "function", "the schema carries a live preview builder")
local keys = {}
for _, row in ipairs(schema) do
	if row.key then
		keys[row.key] = row
	end
end
for _, section in ipairs({ "damage" }) do
	for _, field in ipairs({ "shown", "font", "fontSize", "outline", "texture", "colorSource", "color", "fill", "titleSize", "rowHeight", "spacing" }) do
		assert(keys[section .. "." .. field], "the schema has a row for " .. section .. "." .. field)
	end
end
assert(keys["threat.shown"], "threat retains its manual show switch")
assert(keys["threat.font"].showWhen({ nameplateRows = false }) and not keys["threat.font"].showWhen({ nameplateRows = true }), "separate threat controls return with the previous row style")
for _, field in ipairs({ "shown", "mainHand", "offHand", "ranged", "font", "fontSize", "outline", "texture", "colorSource", "color", "orientation", "reverse" }) do
	assert(keys["swing." .. field], "the schema has a row for swing." .. field)
end
for _, key in ipairs({ "accent", "accentColor", "threat.warnings", "threat.warnAt", "threat.dangerAt", "damage.mode" }) do
	assert(keys[key], "the schema has a row for " .. key)
end
local sources = {}
for _, option in ipairs(keys["damage.colorSource"].options) do
	sources[option.value] = true
end
assert(sources.class and sources.reaction and sources.custom, "bars colour by class, reaction or a custom colour")
assert(keys["damage.color"].showWhen({ damage = { colorSource = "custom" } }) == true, "the custom colour shows for a custom source")
assert(keys["damage.color"].showWhen({ damage = { colorSource = "class" } }) == false, "the custom colour hides otherwise")
assert(keys["accentColor"].showWhen({ accent = "custom" }) == true, "the custom accent shows for a custom accent")
local fonts = keys["damage.font"].options()
assert(fonts[1].value == "", "the first font is the interface font")
assert(#fonts >= 2, "the font list holds KstyleUI's fonts")

-- The defaults read in a pull: 18-unit rows that carry their own text (a 14-unit row with a 5-unit gap read as a
-- spreadsheet in ingame-18), the damage card's 3 units apart as the picture draws it (pitch 21) and the threat
-- meter's 2 apart, text at the unit frames' bar size of 12, five rows in the damage card's 158 units under its
-- 35-unit cap and three in the threat footprint under the title inside the content inset.
assert(ns.defaults.damage.rowHeight == 18 and ns.Get("threat.rowHeight") == 18, "both use the saved row height; the shared style adds its readable minimum")
assert(ns.defaults.damage.spacing == 3 and ns.Get("threat.spacing") == 3, "both cards share the same row spacing")
assert(ns.defaults.damage.fontSize == K.Tokens.Size("number") and ns.defaults.threat.fontSize == K.Tokens.Size("number"), "both cards use the nameplate value size")
assert(ns.Logic.FitRows(158 - 35 - 15, 18, 3) == 5, "the damage card fits five rows under its cap")
assert(ns.Logic.FitRows(104 - 12 - 9 - 8 - 12, 18, 2) == 3, "the threat footprint fits three rows under its title inside the content inset")
-- Rows share out the room the last whole row leaves, so no dead band sits under them.
do
	local fillEnv, FK, fns = M.New()
	M.Enable(fillEnv, FK)
	M.Write(fillEnv, FK, "nameplateRows", false)
	local list = fns.Threat.list
	local pixel = FK.Scale.Pixel(1) / FK.Widgets.ScaleFactor(list.panel)
	for _, height in ipairs({ 104, 117, 140 }) do
		list.holder:SetHeight(height)
		list:Restyle()
		local rows = list:Capacity()
		local slack = list.holder:GetHeight() - FK.Widgets.Snap(list.panel, list:Top()) - list.pad - rows * list.rowHeight - (rows - 1) * list.spacing
		assert(rows >= 2 and slack >= 0 and slack < rows * pixel, height .. ": " .. rows .. " rows grow to fill the card, " .. slack .. " units left")
	end
	list.holder:SetHeight(10)
	list:Restyle()
	assert(list:Capacity() == 0 and list.rowHeight == list:MinRow(), "no whole row keeps the set height")
end

-- Enable builds and places the three elements.
M.Enable(env, K)
assert(K.Modules.IsRunning("Meters"), "the module runs")
for _, key in ipairs({ "meters.damage", "meters.threat", "meters.swing" }) do
	local found
	for _, element in ipairs(K.Layout.Elements()) do
		if element.key == key then
			found = element
		end
	end
	assert(found, key .. " registers with Layout")
	assert(found.module == "Meters", key .. " belongs to the module")
	assert(found.label == K.Setup.Layouts.Element(key).label, key .. " uses the setup's label")
	assert(found.opts.resizable == true, key .. " is resizable")
	local placed = K.Layout.Get(key)
	local default = K.Setup.Layouts.Place("DPS", "medallions", K.Scale.Aspect(), key)
	assert(placed.anchor == default.anchor and placed.x == default.x and placed.y == default.y, key .. " starts at the DPS layout's position")
	local width, height = K.Setup.Layouts.Footprint("DPS", key)
	assert(placed.width <= width and placed.height <= height, key .. " fits its footprint")
end
assert(ns.Damage.holder:IsShown(), "the damage meter shows")
assert(ns.Threat.holder:IsShown(), "the threat meter holder shows")

-- A meter switched off hides its element; switching it on shows it again.
M.Write(env, K, "threat.shown", false)
assert(not ns.Threat.holder:IsShown(), "the threat meter hides when switched off")
assert(not K.Layout.Live("meters.threat"), "and has no mover in Layout Mode")
M.Write(env, K, "threat.shown", true)
assert(ns.Threat.holder:IsShown(), "the threat meter shows again")
assert(K.Layout.Live("meters.threat"), "and its mover comes back")
M.Write(env, K, "swing.shown", false)
assert(not K.Layout.Live("meters.swing"), "a swing timer switched off has no mover")
M.Write(env, K, "swing.shown", true)
assert(K.Layout.Live("meters.swing"), "until it is switched on")

-- A meter switched off stays hidden when Layout's shown rule brings its holder back.
K.Layout.Set("meters.threat", "shown", "combat")
K.Layout.Set("meters.damage", "shown", "combat")
env.RunTimers()
M.Write(env, K, "threat.shown", false)
M.Write(env, K, "damage.mode", "skin")
env.SetCombat(true)
env.RunTimers()
assert(not ns.Threat.list.panel:IsShown(), "a switched-off threat meter stays hidden in combat")
assert(not ns.Damage.list.panel:IsShown(), "the damage window stays hidden in combat while Blizzard's is restyled")
env.SetCombat(false)
env.RunTimers()
M.Write(env, K, "threat.shown", true)
M.Write(env, K, "damage.mode", "window")
K.Layout.Set("meters.threat", "shown", nil)
K.Layout.Set("meters.damage", "shown", nil)
env.RunTimers()
assert(ns.Damage.list.panel:IsShown(), "the damage window shows again")

-- Disable hides every element and leaves no OnUpdate running.
M.Disable(env, K)
assert(not K.Modules.IsRunning("Meters"), "the module stopped")
for _, part in ipairs({ ns.Damage, ns.Threat, ns.Swing }) do
	assert(not part.holder:IsShown(), "Disable hides the element")
end
M.W.Settle(env)
for _, frame in ipairs(env._frames) do
	if frame._scripts.OnUpdate then
		error("an OnUpdate still runs after Disable")
	end
end

-- Enable again reuses the frames it built.
local frames = #env._frames
M.Enable(env, K)
assert(#env._frames == frames, "a second Enable builds nothing new")
assert(ns.Damage.holder:IsShown(), "the damage meter shows again")
assert(CoreEnv.Count(env._errors, nil) == 0 and #env._errors == 0, "no Lua error: " .. tostring(env._errors[1]))

print("meters module ok")
