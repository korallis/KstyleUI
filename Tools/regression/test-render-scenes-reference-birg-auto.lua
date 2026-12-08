-- test-render-scenes-reference-birg-auto.lua: the Birg reference at Auto on 1920x1080 is one HUD: every module's environment has the same root, effective scale and places for the crest, the essential row, the player frame and the map; the crest's centre stands on Birg's axis (410 units up, 64.4% down the root); the player and target line frames mirror within a pixel; each frame's text draws inside its planned footprint and reach (Thessaly and 78 on the player, Bloodtalon Matriarch and 62 on the target, Bristleback and 69 on the pet, the four party names, the cast's name); the tray holds only the cooling spells, between both its caps, and draws its body (two finished ends and the middle between them) and its centre inlay across the row; the dock's clock sits on the tray's plate; the crest draws its socket, class crest, bezel and glass; every action bar's header is at effective alpha 0 with nothing drawn in its rect; and the tracked-buff viewer clears the party stack and the crest's ring. The -rest twin (BIRG_REST) draws the fight's end through this file: no target text, no tray icon, the tray's body, inlay, caps and plate and the crest's art still drawn; both run with the strict guard empty.
rawset(_G, "RENDER_SCENE_LIB", true)
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Guard = dofile("Tools/render/guard.lua")

local REST = rawget(_G, "BIRG_REST") == true
-- Layouts.lua's own metrics for Birg (BIRG.axis, local to the file): the crest, the line frames and the essential row
-- centre on this height, in root units from the bottom.
local AXIS = 410
local MODULES = { "nameplates", "chat", "minimap", "auras", "databars", "tracker", "meters", "unitframes", "actionbars", "cooldowns", "lootfeed", "groupframes" }

local screen = Reference.SCREEN
Reference.SCREEN = { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" }
local envs = {}
local scene = Reference.Build({ layout = "Birg", rest = REST, inspect = function(_, envOf)
	for _, name in ipairs(MODULES) do envs[name] = envOf(name) end
end })
Reference.SCREEN = screen
for _, line in ipairs(scene.log) do
	assert(not tostring(line):find("error:", 1, true), "the Birg scene logs no error: " .. tostring(line))
end
local findings = Guard.Check(scene)
assert(#findings == 0, "the Birg scene has a strict finding: " .. table.concat(Guard.Lines(findings, {}, {}, "strict"), "\n"))

-- One root, one scale, one set of places in every module's environment.
local UK = assert(envs.unitframes, "the scene hands over the unit frames' environment")._addons.KstyleUI
local rw, rh = UK.Layout.RootSize()
local scale = UK.Scale.Root():GetEffectiveScale()
local function Places(K)
	local Layouts = K.Setup.Layouts
	local positions = Layouts.Positions("Birg", "medallions", "HUNTER")
	local crest = Layouts.CrestPlace("HUNTER", "Birg", K.Store.Module("ActionBars"))
	local out = { "crest " .. crest.anchor .. " " .. crest.x .. " " .. crest.y }
	for _, key in ipairs({ "cooldowns.essential", "unitframes.player", "minimap.main" }) do
		local p = positions[key]
		out[#out + 1] = key .. " " .. p.anchor .. " " .. p.x .. " " .. p.y
	end
	return table.concat(out, ", ")
end

-- Screen units per root unit, and an element's or a footprint's rect on the screen, top down: left, top, right, bottom.
local f = scene.screen.height / rh
local function Screen(l, b, r, t)
	return { l * f, scene.screen.height - t * f, r * f, scene.screen.height - b * f }
end
local function Element(key)
	local e = assert(scene.elements[key], "the scene measures " .. key)
	return Screen(e.left, e.bottom, e.left + e.width, e.bottom + e.height), e
end
local Layouts = UK.Setup.Layouts
local PLACES = Layouts.Positions("Birg", "medallions", "HUNTER")
local function Footprint(key, parts)
	local w, h, ox, oy = Layouts.Footprint("Birg", key, "HUNTER", "medallions")
	local l, b, r, t = Layouts.Rect({ key = key, width = w, height = h, offsetX = ox, offsetY = oy }, assert(PLACES[key], key .. " has a place"), rw, rh, "medallions")
	-- A line frame reaches past its line: its disc beside it and its name and number bands above and below (left,
	-- right, top, bottom).
	local attached = Layouts.Attached("Birg", key, "16:9", "medallions")
	local inset = attached and attached.insets or { 0, 0, 0, 0 }
	if not parts then return Screen(l - inset[1], b - inset[4], r + inset[2], t + inset[3]) end
	-- The line and its disc as two rectangles: the insets above and below are the disc's reach (Layouts.lua's BIRG
	-- places: rise = (disc - line height) / 2), standing only at the line's outer end, where the wider side inset is.
	local line = Screen(l, b - 1, r, t + 1)
	if inset[1] > inset[2] then return line, Screen(l - inset[1], b - inset[4], l + inset[1], t + inset[3]) end
	return line, Screen(r - inset[2], b - inset[4], r + inset[2], t + inset[3])
end
local function Inside(item, r)
	local x, y = item.rect[1] + item.rect[3] / 2, item.rect[2] + item.rect[4] / 2
	return x >= r[1] - 0.5 and x <= r[3] + 0.5 and y >= r[2] - 0.5 and y <= r[4] + 0.5
end
local function Texts(r)
	local out = {}
	for _, item in ipairs(scene.items) do
		if item.kind == "text" and item.text and (item.alpha or 1) > 0 and Inside(item, r) then out[#out + 1] = item.text:upper() end
	end
	return out
end
local function Holds(texts, wanted)
	for _, text in ipairs(texts) do
		if text:find(wanted:upper(), 1, true) then return true end
	end
	return false
end

-- The crest on the axis.
local crest = select(2, Element("actionbars.crest"))
local centre = crest.bottom + crest.height / 2
assert(math.abs(centre - AXIS) <= 2, "the crest's centre stands on Birg's axis " .. AXIS .. ", got " .. centre)
assert(math.abs((rh - centre) / rh - 0.644) * rh <= 2, "the crest's centre is 64.4% down the root, got " .. (rh - centre) / rh)

-- The line frames mirror about the screen's centre.
local player, target = select(2, Element("unitframes.player")), select(2, Element("unitframes.target"))
local px = scene.screen.height / 1080 * f
assert(math.abs(player.left + player.width / 2 + target.left + target.width / 2 - rw) * px <= 1, "the player and target frames mirror about the centre")
assert(math.abs(player.bottom - target.bottom) * px <= 1 and math.abs(player.width - target.width) * px <= 1, "the player and target frames match in height and width")

-- Each frame's text inside its footprint.
local wanted = REST and {
	["unitframes.player"] = { "Thessaly" },
	["unitframes.pet"] = { "Bristleback" },
} or {
	["unitframes.player"] = { "Thessaly", "78" },
	["unitframes.target"] = { "Bloodtalon Matriarch", "62" },
	["unitframes.pet"] = { "Bristleback", "69" },
	["groupframes.party"] = { "Leduc", "Trolly", "Khont", "Mira" },
	["unitframes.castbar.player"] = { "Aimed Shot" },
}
for key, list in pairs(wanted) do
	local texts = Texts(Footprint(key))
	for _, text in ipairs(list) do
		assert(Holds(texts, text), key .. " draws " .. text .. " inside its footprint; it draws " .. table.concat(texts, ", "))
	end
end
if REST then
	-- The target's place is its line and its disc. The bounding box of the two also holds the corner above the line's
	-- inner end, where the tracked bars stand clear of both (SPEC 6: cooldowns.bars from y 443, the disc from x 1377).
	local line, disc = Footprint("unitframes.target", true)
	local left = Texts(line)
	for _, text in ipairs(Texts(disc)) do left[#left + 1] = text end
	assert(#left == 0, "at rest nothing reads in the target's place, got " .. table.concat(left, ", "))
end

-- The tray: its two caps and, inside the utility row, only the spells cooling.
local tray = Element("cooldowns.utility")
local caps, icons = 0, {}
for _, item in ipairs(scene.items) do
	if item.kind == "texture" and (item.alpha or 1) > 0 then
		if tostring(item.file):find("Medallions/Tray/Cap.png", 1, true) then
			caps = caps + 1
		elseif item.fileID and Inside(item, tray) then
			icons[#icons + 1] = item.fileID
		end
	end
end
table.sort(icons)
assert(caps == 2, "the tray draws both its end caps, got " .. caps)
-- The fixture cools Feign Death (132293) and Freezing Trap (135834) in the utility row; Birg's essential row keeps four
-- columns and overflows the rest into the tray (bundle rows essential.columns and essential.overflow), where Rapid Fire
-- (132208), cooling its two minutes, shows as the tray shows only what cools (utility.onlyCooling).
local cooling = REST and "" or "132208 132293 135834"
assert(table.concat(icons, " ") == cooling, "the tray holds only the cooling spells " .. (cooling == "" and "(none at rest)" or cooling) .. ", got " .. table.concat(icons, " "))

-- The tray's body (Tray.lua: its two finished ends and the stretched middle between them, and the inlay at its centre)
-- is drawn across the row, between the caps.
local framed = assert(envs.cooldowns._addons.KstyleUI_Cooldowns.Mirror.Row("utility").tray, "the utility row has its tray frame")
local parts = { [framed.body[1]] = "left end", [framed.body[2]] = "middle", [framed.body[3]] = "right end", [framed.inlay] = "inlay" }
local drawn = {}
for _, item in ipairs(scene.items) do
	local part = parts[item.object]
	if part and (item.alpha or 1) > 0 and item.rect[3] > 0 and item.rect[4] > 0 then drawn[part] = item.rect end
end
for _, part in ipairs({ "left end", "middle", "right end", "inlay" }) do
	assert(drawn[part], "the tray draws its " .. part)
end
local left, middle, right, inlay = drawn["left end"], drawn.middle, drawn["right end"], drawn.inlay
local body = { left[1], left[2], right[1] + right[3] - left[1], left[4] }
assert(Inside({ rect = body }, tray) and body[3] >= (tray[3] - tray[1]) * 0.8, string.format("the tray's body spans the utility row (%s), got %s", table.concat(tray, ","), table.concat(body, ",")))
assert(math.abs(middle[1] - left[1] - left[3]) <= 1 and math.abs(middle[1] + middle[3] - right[1]) <= 1, "the tray's middle runs from its left end to its right end")
assert(math.abs(middle[2] - left[2]) <= 1 and math.abs(right[2] - left[2]) <= 1 and math.abs(middle[4] - left[4]) <= 1, "the tray's three pieces share its top and height")
assert(math.abs(inlay[1] + inlay[3] / 2 - body[1] - body[3] / 2) <= 1 and Inside({ rect = inlay }, tray), "the tray's inlay is centred on its body")

-- The bare dock's clock sits on the tray's plate (KstyleUI_DataBars/Plate.lua): the scene carries the standing tray into
-- the Data Bars environment (_lumen.lua), so the plate's three pieces draw and run past both ends of the clock.
local clockText = envs.databars._addons.KstyleUI_DataBars.Strip.view.items.time.value
local plate, clock = {}, nil
for _, item in ipairs(scene.items) do
	if item.kind == "texture" and (item.alpha or 1) > 0 and tostring(item.file):find("Medallions/Tray/Plate.png", 1, true) then plate[#plate + 1] = item.rect end
	if item.object == clockText then clock = item.rect end
end
assert(#plate == 3, "the dock's clock sits on the tray plate's three pieces, got " .. #plate)
assert(clock, "the dock's clock draws")
local plateLeft, plateRight = math.huge, -math.huge
for _, rect in ipairs(plate) do plateLeft, plateRight = math.min(plateLeft, rect[1]), math.max(plateRight, rect[1] + rect[3]) end
assert(plateLeft < clock[1] and plateRight > clock[1] + clock[3], string.format("the plate (%.1f to %.1f) runs past both ends of the clock (%.1f to %.1f)", plateLeft, plateRight, clock[1], clock[1] + clock[3]))

-- The crest's own art is drawn on the crest: its socket, the class crest, the bezel and the glass.
local ring = Element("actionbars.crest")
for _, art in ipairs({ "Medallions/HubSocket.png", "Medallions/Crests/", "Medallions/Bezel/Bezel.png", "Medallions/Glass/Orb.png" }) do
	local found = false
	for _, item in ipairs(scene.items) do
		if item.kind == "texture" and (item.alpha or 1) > 0 and tostring(item.file):find(art, 1, true) and Inside(item, ring) then found = true; break end
	end
	assert(found, "the crest draws " .. art .. " on the crest")
end

-- Bars hidden until pointed at: each bar's header at effective alpha 0, nothing drawn inside its rect.
local bars = 0
for _, frame in ipairs(envs.actionbars._frames) do
	if frame._name and frame._name:find("^KstyleUI_ActionBar%d+$") and frame:IsShown() then
		assert(frame:GetEffectiveAlpha() == 0, frame._name .. " is at effective alpha 0 until pointed at, got " .. frame:GetEffectiveAlpha())
		bars = bars + 1
	end
end
assert(bars >= 2, "bars 1 and 2 show, faded, got " .. bars)
for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
	local r = Element(key)
	for _, item in ipairs(scene.items) do
		assert(not ((item.alpha or 1) > 0 and Inside(item, r)), key .. ": nothing draws inside the faded bar, got " .. tostring(item.text or item.file or item.fileID))
	end
end

-- The tracked-buff viewer clears the party stack and the crest's ring. Blizzard's viewer draws it, so it is found as
-- drawn: the row holding all five of the hunter's tracked buffs that is not the corner's aura row, nor the tracked bars,
-- whose icons (22 units under Birg's thin-line bars) can share the viewer's top row; their own icons clear the ring too.
if not REST then
	local Classes = dofile("Tools/render/scenes/_classes.lua")
	local tracked = {}
	for _, entry in ipairs(select(2, Classes.Get("HUNTER")).buffs) do tracked[entry[2]] = true end
	local corner = Element("auras.buffs")
	local barPlace = Footprint("cooldowns.bars")
	local rows, barIcons = {}, {}
	for _, item in ipairs(scene.items) do
		if item.kind == "texture" and tracked[item.fileID] and (item.alpha or 1) > 0 and Inside(item, barPlace) then
			barIcons[#barIcons + 1] = item
		elseif item.kind == "texture" and tracked[item.fileID] and (item.alpha or 1) > 0 and not Inside(item, corner) then
			local y = math.floor(item.rect[2] + 0.5)
			rows[y] = rows[y] or { ids = {}, box = { math.huge, math.huge, -math.huge, -math.huge } }
			local row = rows[y]
			row.ids[item.fileID] = true
			row.box = { math.min(row.box[1], item.rect[1]), math.min(row.box[2], item.rect[2]), math.max(row.box[3], item.rect[1] + item.rect[3]), math.max(row.box[4], item.rect[2] + item.rect[4]) }
		end
	end
	local viewer
	for _, row in pairs(rows) do
		local count = 0
		for _ in pairs(row.ids) do count = count + 1 end
		if count == 5 then
			assert(not viewer, "one row draws the five tracked buffs")
			viewer = row.box
		end
	end
	assert(viewer, "the tracked-buff viewer draws the hunter's five tracked buffs")
	local party = Element("groupframes.party")
	local apart = viewer[1] >= party[3] or viewer[3] <= party[1] or viewer[2] >= party[4] or viewer[4] <= party[2]
	assert(apart, string.format("the tracked-buff viewer (%.1f,%.1f to %.1f,%.1f) clears the party stack (%.1f,%.1f to %.1f,%.1f)", viewer[1], viewer[2], viewer[3], viewer[4], party[1], party[2], party[3], party[4]))
	local cx, cy, radius = (crest.left + crest.width / 2) * f, scene.screen.height - centre * f, crest.width / 2 * f
	local nx, ny = math.max(viewer[1], math.min(cx, viewer[3])), math.max(viewer[2], math.min(cy, viewer[4]))
	assert((nx - cx) ^ 2 + (ny - cy) ^ 2 >= radius ^ 2, "the tracked-buff viewer clears the crest's ring")
	assert(#barIcons > 0, "the tracked bars draw their icons")
	for _, item in ipairs(barIcons) do
		local r = item.rect
		local bx, by = math.max(r[1], math.min(cx, r[1] + r[3])), math.max(r[2], math.min(cy, r[2] + r[4]))
		assert((bx - cx) ^ 2 + (by - cy) ^ 2 >= radius ^ 2, "a tracked bar's icon clears the crest's ring")
	end
end

-- Last, so every check above has run: the same places in every module's environment.
local places, modules, differ = Places(UK), 0, {}
for _, name in ipairs(MODULES) do
	local env = envs[name]
	if env then
		local K = env._addons.KstyleUI
		local w, h = K.Layout.RootSize()
		assert(w == rw and h == rh, name .. ": the root is " .. w .. " by " .. h .. ", the unit frames' " .. rw .. " by " .. rh)
		assert(math.abs(K.Scale.Root():GetEffectiveScale() - scale) < 1e-9, name .. ": one effective scale")
		if Places(K) ~= places then differ[#differ + 1] = name .. ": " .. Places(K) end
		modules = modules + 1
	end
end
assert(#differ == 0, "every module's environment places the crest, the essential row, the player frame and the map as the unit frames' does (" .. places .. "):\n" .. table.concat(differ, "\n"))
assert(modules >= 10, "every module's environment is compared, got " .. modules)

print("ok " .. (REST and "test-render-scenes-reference-birg-rest" or "test-render-scenes-reference-birg-auto"))
