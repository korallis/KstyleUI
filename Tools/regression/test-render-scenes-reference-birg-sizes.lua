-- test-render-scenes-reference-birg-sizes.lua: the Birg reference's unit frames, action bars and cooldowns at Auto on 1280x720, 1920x1080, 2560x1440, 3440x1440 and 5120x1440, Centred (BIRG_SIZES_SPREAD, set by the -spread twin, runs them Spread): the scene draws at the size Birg's own Auto works out for the arranged canvas (Centred's 21:9 band on a wider screen, Spread's whole width), every element they place stands where Birg's layout puts it (render_birg_lib.lua, Expect), the crest's centre on Birg's axis, and the strict guard finds nothing.
rawset(_G, "RENDER_SCENE_LIB", true)
local Birg = dofile("Tools/regression/render_birg_lib.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Layouts.lua's own metrics for Birg (BIRG.axis, local to the file), in root units from the bottom.
local AXIS = 410
local KEYS = { "unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player", "actionbars.bar1",
	"actionbars.bar2", "cooldowns.essential", "cooldowns.utility" }

-- The Centred canvas where it is narrower than the screen: the default 21:9 (Scale.lua, CANVAS["21:9"] = 12/5) at 1440 lines.
local CENTRED_CANVAS = { ["5120x1440"] = 3456 }

local screen, cases = Reference.SCREEN, 0
for _, size in ipairs({ { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 } }) do
	for _, arrangement in ipairs({ rawget(_G, "BIRG_SIZES_SPREAD") and "spread" or "centred" }) do
		local width, height = size[1], size[2]
		local label = width .. "x" .. height .. " " .. arrangement
		Reference.SCREEN = { width = width, height = height, uiScale = 768 / 1080, size = "auto" }
		rawset(_G, "RENDER_ARRANGEMENT", arrangement == "spread" and "spread" or nil)
		local UK
		local built = Reference.Build({ layout = "Birg", modules = { "unitframes", "actionbars", "cooldowns" }, inspect = function(_, envOf)
			UK = envOf("unitframes")._addons.KstyleUI
		end })
		rawset(_G, "RENDER_ARRANGEMENT", nil)
		for _, line in ipairs(built.log) do
			assert(not tostring(line):find("error:", 1, true), label .. ": the Birg scene logs no error: " .. tostring(line))
		end
		local findings = Guard.Check(built)
		assert(#findings == 0, label .. ": the Birg scene has a strict finding: " .. table.concat(Guard.Lines(findings, {}, {}, "strict"), "\n"))
		local function clamp(left, bottom, w, h)
			return UK.Layout.Clamp("unitframes.boss", left, bottom, w, h)
		end
		-- Auto's size, worked out apart from the one the scene applied: Birg's cap and fit on the canvas the arrangement
		-- gives this screen (Scale.CanvasWidth: Centred keeps a 21:9 canvas on a wider screen, so 3456 of 5120 at 1440
		-- lines; Spread the whole width), as Scale.lua's Apply measures it, and its own target (Layouts.AutoTarget),
		-- rounded to the screen's steps (Scale.Auto).
		local Layouts = UK.Setup.Layouts
		local canvas = UK.Scale.CanvasWidth(width, height)
		local want = arrangement == "centred" and CENTRED_CANVAS[width .. "x" .. height] or width
		assert(canvas == want, label .. ": the arrangement's canvas is " .. want .. " wide, got " .. canvas)
		local maximum, fits = Layouts.ScaleLimit(canvas, height, "Birg", Layouts.Enabled("Birg"), "medallions")
		local auto = UK.Scale.Auto(height, maximum, fits, Layouts.AutoTarget("Birg", "medallions"))
		assert(UK.Scale.IsAuto(), label .. ": the scene draws at Auto")
		assert(math.abs(UK.Scale.AppliedUserScale() - auto) < 1e-9, string.format("%s: the scene draws at Auto's %.4f on its %d-wide canvas, got %.4f", label, auto, canvas, UK.Scale.AppliedUserScale()))
		-- Expect boots a bare core, which has no Auto fit of its own: it takes that size.
		local K = Birg.Expect(built, width, height, auto, KEYS, built.elements["unitframes.boss"] and { ["unitframes.boss"] = clamp } or nil, arrangement)
		local crest = assert(built.elements["actionbars.crest"], label .. ": the crest is drawn")
		local _, rh = K.Layout.RootSize()
		local centre = crest.bottom + crest.height / 2
		assert(math.abs(centre - AXIS) * height / rh <= 1, string.format("%s: the crest's centre stands on Birg's axis %d, got %.2f", label, AXIS, centre))
		cases = cases + 1
		collectgarbage("collect")
	end
end
Reference.SCREEN = screen
assert(rawget(_G, "RENDER_SCREEN") == nil, "the builds give the global screen back")
print("ok test-render-scenes-reference-birg-sizes" .. (rawget(_G, "BIRG_SIZES_SPREAD") and "-spread" or "") .. ": " .. cases .. " screens")
