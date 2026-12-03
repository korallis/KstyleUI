-- render_birg_lib.lua: the Birg reference scene's acceptance: Reference.Build's own Birg fixture (a level 36 hunter
-- fighting the Bloodtalon Matriarch) drawn under Medallions with Birg's settings bundle, strict and in place.
--
--   local Birg = dofile("Tools/regression/render_birg_lib.lua")
--
-- Birg.Load(layout) -> built
--   The scene hud_reference.lua builds with RENDER_LAYOUT set to layout, as Tools/render/shoot.sh runs it.
--
-- Birg.Expect(built, width, height, size, keys, skip) -> K, rootHeight
--   Boots a core environment on a width by height screen at that UI size, wears Birg's bundle rows into its profile
--   as the scene does (hud.lua, Hud.Bundle), and asserts every built element Layouts.PrepareFits("Birg", ...) places
--   is within a physical pixel of its declared spot. keys must all be compared; skip names keys left out, each with
--   its reason.
--
-- Birg.Check(built)
--   The whole acceptance: unknown layouts refused, the scene named Birg, no error line, no strict finding without an
--   allowlist, the elements in place, the fixture's content drawn after Apply, the crest's radial power gauge, and
--   the scene's screen given back.
local L = dofile("Tools/regression/render_scenes_lib.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Hud = dofile("Tools/render/scenes/hud.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Guard = dofile("Tools/render/guard.lua")

local Birg = {}

function Birg.Load(layout)
	local loader = assert(loadfile("Tools/render/scenes/hud_reference.lua"))
	local picked = setmetatable({ getenv = function(key)
		if key == "RENDER_LAYOUT" then
			return layout
		end
		return os.getenv(key)
	end }, { __index = os })
	setfenv(loader, setmetatable({ os = picked }, { __index = _G }))
	return loader()()
end

function Birg.Expect(built, width, height, size, keys, skip)
	local env, K = CoreEnv.New({ width = width, height = height, size = size })
	CoreEnv.Boot(env)
	K.Store.Module("DataBars").strip = { placement = "dock" }
	K.Store.Module("Minimap").enabled = true
	Hud.Bundle(K, "Birg")
	local Layouts = K.Setup.Layouts
	Layouts.SetDockReach(built.dockReach or 0)
	local rw, rh = K.Layout.RootSize()
	local positions = Layouts.PrepareFits("Birg", width, height, Layouts.Enabled("Birg")).layout
	for _, key in ipairs(keys) do
		assert(positions[key] and built.elements[key], "Birg compares the declared and applied position of " .. key)
	end
	local compared = 0
	for key, element in pairs(built.elements) do
		local position = positions[key]
		if position and not (skip and skip[key]) then
			element.key = key
			local left, bottom = Layouts.Rect(element, position, rw, rh)
			assert(math.abs(left - element.left) * height / rh <= 1, "Birg at " .. width .. "x" .. height .. " did not Apply " .. key .. " horizontally")
			assert(math.abs(bottom - element.bottom) * height / rh <= 1, "Birg at " .. width .. "x" .. height .. " did not Apply " .. key .. " vertically")
			compared = compared + 1
		end
	end
	assert(compared >= #keys, "Birg compares at least its named elements, got " .. compared)
	return K, rh
end

local function Has(seen, text)
	for drawn in pairs(seen) do
		if drawn:lower():find(text:lower(), 1, true) then
			return true
		end
	end
	return false
end

function Birg.Check(built)
	for _, layout in ipairs({ "unknown", "Light" }) do
		local ok, why = pcall(Reference.Build, { layout = layout })
		assert(not ok and tostring(why):find("reference layout must be", 1, true), layout .. " is not a reference layout and fails before building")
	end
	built = built or Birg.Load("Birg")
	assert(built.layout == "Birg", "the scene names its preset")
	for _, line in ipairs(built.log) do
		assert(not tostring(line):find("error:", 1, true), "the Birg scene logs no error: " .. tostring(line))
	end
	local findings = Guard.Check(built)
	assert(#findings == 0, "Birg has a strict finding without any allowlist: " .. table.concat(Guard.Lines(findings, {}, {}, "strict"), "\n"))
	-- The unit frames clamp a column card (Frames.lua, ClampColumn) a screen margin and a tiny gap under the top edge,
	-- so Birg's boss column, declared 17 under it, is drawn that much lower; no boss shows in the fixture.
	Birg.Expect(built, Reference.SCREEN.width, Reference.SCREEN.height, 16 / 19, { "unitframes.player", "unitframes.target",
		"unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player", "unitframes.castbar.target", "actionbars.bar1",
		"actionbars.bar2", "cooldowns.essential", "cooldowns.utility", "minimap.main", "meters.damage",
		"groupframes.party", "chat.main", "databars.xp" }, { ["unitframes.boss"] = "ClampColumn" })
	local seen = L.collect(built)
	-- The fixture after Apply: names, the target's own debuffs as Birg's bundle times them (12s and 1m), the cooling
	-- spells of the tray (Birg shows only those), the pet, the party, the loot line and the quests.
	for _, text in ipairs({ "Thessaly", "Bloodtalon Matriarch", "Bristleback", "Screech", "Aimed Shot", "Leduc", "Trolly",
		"Your pet Bristleback is now level 37", "[9] Encroachment" }) do
		assert(Has(seen, text), "Birg retains fixture content after Apply: " .. text)
	end
	for _, text in ipairs({ "12s", "1m", "2m", "9", "19" }) do
		assert(seen[text], "Birg draws the timer " .. text)
	end
	assert(built.elements["groupframes.party"], "Birg renders party frames")
	local gauge
	for _, item in ipairs(built.items) do
		if item.radial and tostring(item.path):find("Power\\Gauge", 1, true) then
			gauge = item
		end
	end
	assert(gauge, "the crest draws its power gauge in the Radial render mode")
	assert(math.abs(gauge.radial.start - 40 / 360) < 1e-3 and math.abs(gauge.radial.finish - 40 / 360) < 1e-3, "the gauge leaves its 80 degree gap at the foot")
	assert(math.abs(gauge.radial.fraction - 1480 / 2210) < 1e-3, "the gauge fills by the hunter's mana, got " .. gauge.radial.fraction)
	local square, cooled = false, false
	for _, line in ipairs(built.log) do
		square = square or tostring(line):find("Apply then set the module's mask to Interface\\AddOns\\KstyleUI\\Media\\Textures\\MinimapMask", 1, true) ~= nil
		cooled = cooled or tostring(line):find("one SPELL_UPDATE_COOLDOWN after Apply wore the Birg bundle", 1, true) ~= nil
	end
	assert(square, "the terrain follows the square mask Birg's map wears")
	assert(cooled, "the tray takes its cooling spells after Apply wore the bundle")
	L.guard("hud_reference", built)
	L.globs()
	assert(rawget(_G, "RENDER_SCREEN") == nil, "the Birg build gives the global screen back")
end

return Birg
