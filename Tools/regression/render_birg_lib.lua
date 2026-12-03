-- render_birg_lib.lua: the Birg reference scene's acceptance: Reference.Build's own Birg fixture (a level 36 hunter
-- fighting the Bloodtalon Matriarch) drawn under Medallions with Birg's settings bundle, strict and in place.
--
--   local Birg = dofile("Tools/regression/render_birg_lib.lua")
--
-- Birg.Load(layout) -> built, envs
--   The scene hud_reference.lua builds with RENDER_LAYOUT set to layout, as Tools/render/shoot.sh runs it. envs.unitframes
--   is the unit frames module's environment, which Reference.Build's opts.inspect hands over before the merge.
--
-- Birg.Expect(built, width, height, size, keys, clamped) -> K, rootHeight
--   Boots a core environment on a width by height screen at that UI size, wears Birg's bundle rows into its profile
--   as the scene does (hud.lua, Hud.Bundle), and asserts every built element Layouts.PrepareFits("Birg", ...) places
--   is within a physical pixel of its declared spot. keys must all be compared. clamped[key] is clamp(left, bottom,
--   width, height) -> left, bottom, the scene's own Layout.Clamp for an element its owner's clamp moves off the declared
--   spot: that element must sit within a physical pixel of where the clamp puts the declared rect, and the clamp must
--   move it by more than a pixel, so the entry fails once the declared place and the clamp agree.
--
-- Birg.Page(radial, out) -> lit, dark
--   Draws two white squares with radial's sector, clockwise and reversed, through Tools/render/render.js in headless
--   Chrome (CHROME, else the Mac app, google-chrome or chromium), reads the PNG at out and asserts every sample on a
--   circle inside the sector Blizzard's Radial render mode fills is lit and every sample outside it is dark. Returns
--   the counts, or nothing on Windows, whose Lua shell cannot start Chrome by path; the page is the same there.
--
-- Birg.Check()
--   The whole acceptance: unknown layouts refused, the scene named Birg, no error line, no strict finding without an
--   allowlist, the elements in place, the fixture's content drawn after Apply, the target's own debuffs in the target
--   row with their timers, the crest's radial power gauge and the page's sector for it, and the scene's screen given
--   back.
local L = dofile("Tools/regression/render_scenes_lib.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Hud = dofile("Tools/render/scenes/hud.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Guard = dofile("Tools/render/guard.lua")
local Png = dofile("Tools/regression/png.lua")
local fs = dofile("Tools/regression/fs.lua")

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

function Birg.Expect(built, width, height, size, keys, clamped)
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
	local seen = {}
	for key, element in pairs(built.elements) do
		local position = positions[key]
		if position then
			element.key = key
			local left, bottom = Layouts.Rect(element, position, rw, rh)
			if clamped and clamped[key] then
				local cl, cb = clamped[key](left, bottom, element.width, element.height)
				assert(math.max(math.abs(cl - left), math.abs(cb - bottom)) * height / rh > 1, "Birg's " .. key .. " declared place and its clamp agree now: drop its clamped entry")
				left, bottom, seen[key] = cl, cb, true
			end
			assert(math.abs(left - element.left) * height / rh <= 1, "Birg at " .. width .. "x" .. height .. " did not Apply " .. key .. " horizontally")
			assert(math.abs(bottom - element.bottom) * height / rh <= 1, "Birg at " .. width .. "x" .. height .. " did not Apply " .. key .. " vertically")
			compared = compared + 1
		end
	end
	assert(compared >= #keys, "Birg compares at least its named elements, got " .. compared)
	for key in pairs(clamped or {}) do
		assert(seen[key], "Birg compares its clamped column " .. key)
	end
	return K, rh
end

local function Chrome()
	local named = os.getenv("CHROME")
	if named and named ~= "" then
		return named
	end
	local mac = io.open("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "rb")
	if mac then
		mac:close()
		return "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
	end
	for _, name in ipairs({ "google-chrome", "chromium", "chromium-browser" }) do
		local pipe = assert(fs.popen("command -v " .. name .. " 2>/dev/null"))
		local found = pipe:read("*l")
		pipe:close()
		if found and found ~= "" then
			return found
		end
	end
end

local function Absolute(path)
	if path:sub(1, 1) == "/" then
		return path
	end
	local pipe = assert(fs.popen("pwd"))
	local here = pipe:read("*l")
	pipe:close()
	return here .. "/" .. path
end

-- Sector(radial, reverse, cx, cy, radius, step) -> samples { x, y, lit } on a circle, every step degrees from the foot,
-- leaving out those within 4 degrees of the sector's edges. Blizzard's Radial render mode starts at the bottom (a start
-- offset of 0), runs clockwise unless reversed, and fills the share of the turn the two offsets leave times the fill
-- (Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua at 9dc84f0). The screen's
-- y grows downward, so clockwise from the foot passes the left side first.
local function Sector(radial, reverse, cx, cy, radius, step)
	local from = 360 * radial.start
	local to = from + 360 * (1 - radial.start - radial.finish) * radial.fraction
	local samples = {}
	for angle = 0, 359, step do
		local near = math.min(math.abs(angle - from), math.abs(angle - to), 360 - math.abs(angle - from), 360 - math.abs(angle - to))
		if near > 4 then
			local a = math.rad(angle)
			local x = cx + (reverse and 1 or -1) * radius * math.sin(a)
			samples[#samples + 1] = { x = math.floor(x + 0.5), y = math.floor(cy + radius * math.cos(a) + 0.5), lit = angle > from and angle < to }
		end
	end
	return samples
end

function Birg.Page(radial, out)
	if package.config:sub(1, 1) == "\\" then
		return
	end
	local chrome = assert(Chrome(), "Birg's page check needs Chrome: set CHROME to its binary")
	local tmp = Absolute(fs.tmp())
	local function square(x, reverse)
		return string.format('{"kind":"texture","rect":[%d,10,80,80],"alpha":1,"color":[1,1,1,1],"radial":{"fraction":%.6f,"start":%.6f,"finish":%.6f,"reverse":%s}}',
			x, radial.fraction, radial.start, radial.finish, tostring(reverse))
	end
	local root = Absolute(".")
	local page = tmp .. "/radial.html"
	out = out or tmp .. "/radial.png"
	local handle = assert(io.open(page, "wb"))
	handle:write('<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;background:#000;overflow:hidden}canvas{display:block}</style></head><body>\n',
		'<script>window.SCENE={"screen":{"width":200,"height":100},"items":[', square(10, false), ",", square(110, true), ']};',
		'window.RENDER_OPTIONS={ppu:1,base:"file://', root, '/",background:"#000"};</script>\n',
		'<script src="file://', root, '/Tools/render/render.js"></script>\n<script src="file://', root, '/Tools/render/page.js"></script>\n</body></html>\n')
	handle:close()
	for _, path in ipairs({ chrome, page, out }) do
		assert(not path:find("'", 1, true), "Birg's page check cannot quote " .. path)
	end
	-- Headless Chrome can die on teardown after it wrote the PNG (Tools/render/shoot.sh), so only the PNG counts.
	local pipe = assert(fs.popen(string.format("rm -f '%s'; '%s' --headless=new --disable-gpu --no-sandbox --hide-scrollbars --allow-file-access-from-files " ..
		"--force-device-scale-factor=1 --window-size=200,100 --virtual-time-budget=10000 --screenshot='%s' 'file://%s' >/dev/null 2>&1; test -s '%s' && echo drawn",
		out, chrome, out, page, out)))
	local drawn = pipe:read("*l")
	pipe:close()
	assert(drawn == "drawn", "Chrome drew no screenshot of Birg's radial page at " .. page)
	local coverage, w, h = Png.Alpha(out)
	assert(w == 200 and h == 100, "Birg's radial page is 200 by 100, got " .. w .. "x" .. h)
	local lit, dark = 0, 0
	for i, reverse in ipairs({ false, true }) do
		for _, sample in ipairs(Sector(radial, reverse, 50 + (i - 1) * 100, 50, 28, 5)) do
			local value = coverage(sample.x, sample.y)
			local where = (reverse and "reversed" or "clockwise") .. " sector at " .. sample.x .. "," .. sample.y
			if sample.lit then
				assert(value > 200, "the page draws the " .. where .. ", got " .. value)
				lit = lit + 1
			else
				assert(value < 40, "the page leaves the " .. where .. " empty, got " .. value)
				dark = dark + 1
			end
		end
	end
	assert(lit > 0 and dark > 0, "Birg's radial page samples inside and outside the sector")
	return lit, dark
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
	-- Birg's boss column is declared 17 under the top edge, and the unit frames' column clamp (Frames.lua, ClampColumn)
	-- keeps its card about 12 units lower; no boss shows in the fixture. The foundation's place (L.lua) or that clamp has
	-- to give way, neither of them this step's files, so the column is held to exactly where the scene's own clamp puts it.
	local UK = assert(envs.unitframes, "the scene hands over the unit frames' environment")._addons.KstyleUI
	local function bossClamp(left, bottom, w, h)
		return UK.Layout.Clamp("unitframes.boss", left, bottom, w, h)
	end
	local _, rootHeight = Birg.Expect(built, Reference.SCREEN.width, Reference.SCREEN.height, 16 / 19, { "unitframes.player", "unitframes.target",
		"unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player", "unitframes.castbar.target", "actionbars.bar1",
		"actionbars.bar2", "cooldowns.essential", "cooldowns.utility", "minimap.main", "meters.damage",
		"groupframes.party", "chat.main", "databars.xp" }, { ["unitframes.boss"] = bossClamp })
	assert(math.abs(select(2, UK.Layout.RootSize()) - rootHeight) < 1e-6, "the scene's clamp works on the root Birg.Expect measures")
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
	Birg.Page(gauge.radial)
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
