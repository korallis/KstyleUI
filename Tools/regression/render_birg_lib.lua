-- render_birg_lib.lua: the Birg reference scene's acceptance: Reference.Build's own Birg fixture (a level 36 hunter
-- fighting the Bloodtalon Matriarch) drawn under Medallions with Birg's settings bundle, strict and in place.
--
--   local Birg = dofile("Tools/regression/render_birg_lib.lua")
--
-- Birg.Load(layout) -> built, envs
--   The scene hud_reference.lua builds with RENDER_LAYOUT set to layout, as Tools/render/shoot.sh runs it. envs.unitframes
--   is the unit frames module's environment, which Reference.Build's opts.inspect hands over before the merge.
--
-- Birg.Expect(built, width, height, size, keys, clamped, arrangement) -> K, rootHeight, moved
--   Boots a core environment on a width by height screen at that UI size, wears Birg's bundle rows into its profile
--   as the scene does (hud.lua, Hud.Bundle), and asserts every built element Layouts.PrepareFits("Birg", ...) places
--   is within a physical pixel of its declared spot. keys must all be compared. clamped[key] is clamp(left, bottom,
--   width, height) -> left, bottom, the scene's own Layout.Clamp for an element its owner may clamp: that element must
--   sit within a physical pixel of where the clamp puts the declared rect, and moved[key] = { dx, dy, top } is how far
--   the clamp moved it and the declared rect's gap under the root's top edge, for the caller to hold. arrangement,
--   when given, is the saved ultrawide arrangement the scene drew under (RENDER_ARRANGEMENT, centred or spread).
--
-- Birg.Check()
--   The whole acceptance: unknown layouts refused, the scene named Birg, no error line, no strict finding without an
--   allowlist, the elements in place (the boss column 29 under the top edge), the fixture's content drawn after Apply,
--   the target's own debuffs in the target row with their timers, the crest's radial power gauge, and the scene's
--   screen given back. The page's drawing of the gauge needs Chrome, so the Python suite checks it
--   (Tools/tests/test_render_radial.py), as the other Chrome renders are, and this file runs without a browser.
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
	local envs = {}
	local function load(path)
		local chunk = dofile(path)
		if path == "Tools/render/scenes/_reference.lua" then
			local build = chunk.Build
			chunk.Build = function(opts)
				opts.inspect = function(_, envOf)
					envs.unitframes = envOf("unitframes")
				end
				return build(opts)
			end
		end
		return chunk
	end
	setfenv(loader, setmetatable({ os = picked, dofile = load }, { __index = _G }))
	return loader()(), envs
end

function Birg.Expect(built, width, height, size, keys, clamped, arrangement)
	local env, K = CoreEnv.New({ width = width, height = height, size = size })
	CoreEnv.Boot(env)
	if arrangement then K.Options.Write("Layout", "arrangement", arrangement) end
	K.Store.Module("DataBars").strip = { placement = "dock" }
	K.Store.Module("Minimap").enabled = true
	Hud.Bundle(K, "Birg")
	local Layouts = K.Setup.Layouts
	Layouts.SetDockReach(built.dockReach or 0)
	Layouts.SetDockHang(built.dockHang or 0)
	local rw, rh = K.Layout.RootSize()
	local positions = Layouts.PrepareFits("Birg", width, height, Layouts.Enabled("Birg")).layout
	-- Under Spread the group and boss frames stay in the HUD band (Scale.Band, Layout.lua's defaults), as the live
	-- layout and hud_reach_lib.lua place them; PrepareFits reads the places without the band.
	local band = K.Scale.Band()
	for key, position in pairs(positions) do
		position.x = Layouts.Band(key, position.anchor, position.x, band)
	end
	for _, key in ipairs(keys) do
		assert(positions[key] and built.elements[key], "Birg compares the declared and applied position of " .. key)
	end
	local compared = 0
	local moved = {}
	for key, element in pairs(built.elements) do
		local position = positions[key]
		if position then
			element.key = key
			local left, bottom = Layouts.Rect(element, position, rw, rh)
			if clamped and clamped[key] then
				local cl, cb = clamped[key](left, bottom, element.width, element.height)
				moved[key] = { dx = cl - left, dy = cb - bottom, top = rh - bottom - element.height }
				left, bottom = cl, cb
			end
			assert(math.abs(left - element.left) * height / rh <= 1, "Birg at " .. width .. "x" .. height .. " did not Apply " .. key .. " horizontally")
			assert(math.abs(bottom - element.bottom) * height / rh <= 1, "Birg at " .. width .. "x" .. height .. " did not Apply " .. key .. " vertically")
			compared = compared + 1
		end
	end
	assert(compared >= #keys, "Birg compares at least its named elements, got " .. compared)
	for key in pairs(clamped or {}) do
		assert(moved[key], "Birg compares its clamped column " .. key)
	end
	return K, rh, moved
end

local function Has(seen, text)
	for drawn in pairs(seen) do
		if drawn:lower():find(text:lower(), 1, true) then
			return true
		end
	end
	return false
end

function Birg.Check()
	for _, layout in ipairs({ "unknown", "Light" }) do
		local ok, why = pcall(Reference.Build, { layout = layout })
		assert(not ok and tostring(why):find("reference layout must be", 1, true), layout .. " is not a reference layout and fails before building")
	end
	local built, envs = Birg.Load("Birg")
	assert(built.layout == "Birg", "the scene names its preset")
	for _, line in ipairs(built.log) do
		assert(not tostring(line):find("error:", 1, true), "the Birg scene logs no error: " .. tostring(line))
	end
	local findings = Guard.Check(built)
	assert(#findings == 0, "Birg has a strict finding without any allowlist: " .. table.concat(Guard.Lines(findings, {}, {}, "strict"), "\n"))
	-- Birg's boss column card sits 12 under its frame's top (its insets), and the unit frames' column clamp
	-- (Frames.lua, ClampColumn) keeps that card inside the screen margin, so the column's top is drawn EDGE + 12 = 29
	-- under the root's. Declared 17 under it, the clamp moves the column 12 down; declared at 29 (step 31), it leaves
	-- the column where it is. Either way the drawn top is 29 and the declared place plus the clamp's move add up to it.
	local UK = assert(envs.unitframes, "the scene hands over the unit frames' environment")._addons.KstyleUI
	local function bossClamp(left, bottom, w, h)
		return UK.Layout.Clamp("unitframes.boss", left, bottom, w, h)
	end
	local K, rootHeight, moved = Birg.Expect(built, Reference.SCREEN.width, Reference.SCREEN.height, 16 / 19, { "unitframes.player", "unitframes.target",
		"unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player", "unitframes.castbar.target", "actionbars.bar1",
		"actionbars.bar2", "cooldowns.essential", "cooldowns.utility", "minimap.main", "meters.damage",
		"groupframes.party", "chat.main", "databars.xp" }, { ["unitframes.boss"] = bossClamp })
	assert(math.abs(select(2, UK.Layout.RootSize()) - rootHeight) < 1e-6, "the scene's clamp works on the root Birg.Expect measures")
	local px = Reference.SCREEN.height / rootHeight
	local boss, shift = built.elements["unitframes.boss"], moved["unitframes.boss"]
	local top, bossTop = rootHeight - boss.bottom - boss.height, K.Tokens.Size("screenMargin") + 12
	assert(math.abs(top - bossTop) * px <= 1, "Birg draws the boss column's top " .. bossTop .. " under the root's, got " .. top)
	assert(math.abs(shift.dx) * px <= 1, "the boss column's clamp moves it only vertically, got " .. shift.dx)
	assert(math.abs(shift.dy) * px <= 1 or math.abs(shift.dy + 12) * px <= 1, "the boss column's clamp moves it 0 or 12 down, got " .. -shift.dy)
	assert(math.abs(shift.top - shift.dy - top) * px <= 1, "the boss column's declared gap " .. shift.top .. " and the clamp's " .. -shift.dy .. " add up to the drawn " .. top)
	local seen = L.collect(built)
	-- The fixture after Apply: names, the target's own debuffs as Birg's bundle times them (12s and 1m), the cooling
	-- spells of the tray (Birg shows only those), the pet, the party, the loot line and the quests.
	for _, text in ipairs({ "Thessaly", "Bloodtalon Matriarch", "Bristleback", "Screech", "Aimed Shot", "Leduc", "Trolly",
		"Your pet Bristleback is now level 37", "[9] Encroachment" }) do
		assert(Has(seen, text), "Birg retains fixture content after Apply: " .. text)
	end
	for _, text in ipairs({ "2m", "9", "19" }) do
		assert(seen[text], "Birg draws the timer " .. text)
	end
	-- The target row: each of the hunter's debuffs draws its own icon and timer on its own button. The fixture engine
	-- writes the seconds left when a row has no formatter, so the fixture's "1m" reads 60s.
	local drawn = {}
	for _, item in ipairs(built.items) do
		drawn[item.object] = item
	end
	local row = envs.unitframes._addons.KstyleUI_UnitFrames.Frames.Get("target").views[1].auras
	local found = {}
	for _, button in ipairs(row.container._groups.debuffs.buttons) do
		local bindings = button._aura
		local icon, timer = drawn[bindings.SetIcon[1]], drawn[bindings.SetDurationText[1]]
		if button:IsShown() and icon then
			found[#found + 1] = icon.fileID .. " " .. tostring(timer and timer.text)
		end
	end
	assert(table.concat(found, ", ") == "132204 12s, 132212 60s", "the target row draws the hunter's two debuffs with their timers, got " .. table.concat(found, ", "))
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
	assert(not gauge.radial.reverse, "the gauge fills clockwise")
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
