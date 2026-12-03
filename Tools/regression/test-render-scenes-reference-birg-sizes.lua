-- test-render-scenes-reference-birg-sizes.lua: the Birg reference's unit frames, action bars and cooldowns at Auto on 1280x720, 1920x1080, 2560x1440, 3440x1440 and 5120x1440, Centred (BIRG_SIZES_SPREAD, set by the -spread twin, runs them Spread): every element they place stands where Birg's layout puts it (render_birg_lib.lua, Expect), the crest's centre on Birg's axis, and the strict guard finds nothing.
rawset(_G, "RENDER_SCENE_LIB", true)
local Birg = dofile("Tools/regression/render_birg_lib.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Layouts.lua's own metrics for Birg (BIRG.axis, local to the file), in root units from the bottom.
local AXIS = 410
local KEYS = { "unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player", "actionbars.bar1",
	"actionbars.bar2", "cooldowns.essential", "cooldowns.utility" }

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
		-- Expect boots a bare core, which has no Auto fit of its own: it takes the size Auto gave the scene.
		local K = Birg.Expect(built, width, height, UK.Scale.AppliedUserScale(), KEYS, built.elements["unitframes.boss"] and { ["unitframes.boss"] = clamp } or nil, arrangement)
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
