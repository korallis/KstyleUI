-- test-render-scenes-reference-birg-hang.lua: the Birg reference at Auto on 1280x1080, where the bare dock's clock outgrows the room under the experience line, is one HUD: the data bars' environment publishes the clock's hang (Setup.Layouts.DockHang), every module's environment that places the line, the tray or the bars stands on the same hang (the cooldowns built before the data bars are drawn again, the action bars after them take it), and the line, the tray and bars 1 and 2 each stand where Birg's layout puts them with that hang (render_birg_lib.lua, Expect), the tray clear of the line, with the strict guard empty.
rawset(_G, "RENDER_SCENE_LIB", true)
local Birg = dofile("Tools/regression/render_birg_lib.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Guard = dofile("Tools/render/guard.lua")

local WIDTH, HEIGHT = 1280, 1080
local KEYS = { "databars.xp", "cooldowns.utility", "actionbars.bar1", "actionbars.bar2" }
-- The cooldowns come before the data bars, so the scene has to draw them again once the hang is known.
local MODULES = { "cooldowns", "databars", "actionbars" }

local screen = Reference.SCREEN
Reference.SCREEN = { width = WIDTH, height = HEIGHT, uiScale = 768 / 1080, size = "auto" }
local envs = {}
local built = Reference.Build({ layout = "Birg", modules = MODULES, inspect = function(_, envOf)
	for _, name in ipairs(MODULES) do envs[name] = envOf(name) end
end })
Reference.SCREEN = screen
local label = WIDTH .. "x" .. HEIGHT .. " at Auto"
for _, line in ipairs(built.log) do
	assert(not tostring(line):find("error:", 1, true), label .. ": the Birg scene logs no error: " .. tostring(line))
end
local findings = Guard.Check(built)
assert(#findings == 0, label .. ": the Birg scene has a strict finding: " .. table.concat(Guard.Lines(findings, {}, {}, "strict"), "\n"))

-- The clock hangs here: the scene hands the hang over, and each environment that places the line, tray or bars has it.
local hang = built.dockHang
assert(type(hang) == "number" and hang > 0, label .. ": the bare dock's clock hangs past the dock, got " .. tostring(hang))
for _, name in ipairs({ "databars", "cooldowns", "actionbars" }) do
	local K = assert(envs[name], "the scene hands over the " .. name .. " environment").KstyleUI
	local own = K.Setup.Layouts.DockHang()
	assert(math.abs(own - hang) < 1e-9, string.format("%s: the %s environment stands on the clock's hang %.4f, got %.4f", label, name, hang, own))
end

-- Every element stands where Birg's layout puts it with that hang: the line and the tray lifted together, the bars on them.
-- Expect boots a bare core, which has no Auto fit of its own: it takes the size Auto gave the scene.
local K = Birg.Expect(built, WIDTH, HEIGHT, envs.cooldowns.KstyleUI.Scale.AppliedUserScale(), KEYS)
local _, rh = K.Layout.RootSize()
local line, tray = built.elements["databars.xp"], built.elements["cooldowns.utility"]
local Layouts = K.Setup.Layouts
local _, _, _, offsetY = Layouts.Footprint("Birg", "cooldowns.utility", K.Scale.Aspect(), "medallions")
local body = tray.bottom + (offsetY or 0)
assert(body >= line.bottom + line.height - 1e-6, string.format("%s: the tray's body (foot %.2f) stands clear of the line's top %.2f", label, body, line.bottom + line.height))
assert(Layouts.Style("Birg", "cooldowns.utility", "medallions").y > 42 + rh / HEIGHT, label .. ": the hang lifts the tray by more than a pixel here")
assert(rawget(_G, "RENDER_SCREEN") == nil, "the build gives the global screen back")
print(string.format("ok test-render-scenes-reference-birg-hang: hang %.2f", hang))
