-- test-layout-birg.lua: the Birg layout's own places (the Birg build specification, section 6). With Birg's looks
-- seeded as raw profile values, every element resolves to the spec's place, size and 16:9 rectangle; the same table
-- holds at 21:9 and 32:9 with the wider bars; every place is on screen on the ten test screens, Centred and Spread;
-- no two rectangles meet at the three layout classes, and none stands on the tray caps' feet; rules 1 to 8 hold (a
-- place and no size for what a setting sizes, line frames off, an unsplit row, the tray lift, the bar stack, the map
-- frame, no bar lift, the Frames fallback to DPS); and Setup.Apply takes Birg under
-- Medallions. Birg is the fourth setup card: Layouts.Names() lists it after the three roles. The fit (part 9): Auto aims for
-- 15/16 under Birg, the fit counts Birg's own discs, its own meters and no power reserve under a line, every variant of
-- the design fits strictly at Auto on the ten screens, Centred and Spread, with no kept pair, Birg's Auto is never
-- below DPS's, and a look switched on or off, or any setting that sizes or places a fitted element, refits (the
-- ScaleLimit signature and the saved scale-cache key).
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local EPS = 0.06
local EDGE = 17
local SCREENS = {
	{ 1280, 720 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 1080 }, { 5120, 1440 },
	{ 3840, 2160 }, { 2383, 1540 }, { 3456, 2234 },
}

-- Every module's defaults, read once from a boot of every addon, so the bare Core boots below read real settings.
local DEFAULTS = {}
do
	local senv, SK = Suite.New(nil, 1920, 1080)
	assert(#senv._errors == 0, "the suite boot raised: " .. tostring(senv._errors[1]))
	for _, name in ipairs({ "UnitFrames", "ActionBars", "Crest", "Cooldowns", "Minimap", "DataBars", "Meters", "GroupFrames", "Auras", "Chat", "QoL", "CombatText", "Tooltips" }) do
		local defaults = SK.Store.Defaults(name)
		if defaults then DEFAULTS[name] = CoreEnv.DeepCopy(defaults) end
	end
	assert(DEFAULTS.UnitFrames and DEFAULTS.Cooldowns and DEFAULTS.Crest and DEFAULTS.Minimap, "the suite boot registers the modules' defaults")
end

local function Boot(width, height, arrangement)
	local env, K = CoreEnv.New({ width = width, height = height, uiScale = 768 / 1080, size = "auto", fit = true })
	for name, defaults in pairs(DEFAULTS) do
		if not K.Store.Defaults(name) then K.Store.RegisterDefaults(name, CoreEnv.DeepCopy(defaults)) end
	end
	CoreEnv.Boot(env)
	if arrangement then K.Options.Write("Layout", "arrangement", arrangement) end
	return env, K
end

-- Birg's looks as the bundle (section 5) writes them, seeded as raw profile values: the settings of later steps that
-- have no default yet (centreGap, frame, lineFrames) are read by the resolver all the same.
local function Seed(K)
	K.Store.Module("Layout").preset = "Birg"
	K.Store.Module("HudStyle").style = "medallions"
	K.Store.Module("UnitFrames").lineFrames = true
	local cooldowns = K.Store.Module("Cooldowns")
	cooldowns.essential = { size = 32, spacing = 0, columns = 4, rows = 1, centreGap = 200 }
	cooldowns.utility = { columns = 8, rows = 1, frame = true }
	K.Store.Module("ActionBars").slab = false
	local crest = K.Store.Module("Crest")
	crest.placement, crest.look = "free", "minimal"
	local map = K.Store.Module("Minimap")
	map.enabled, map.frame = true, "square"
	for _, part in ipairs({ "zone", "clock", "coords" }) do map[part] = { shown = false } end
	K.Store.Module("DataBars").strip = { enabled = true, placement = "dock" }
end

local function Near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= EPS
end

local function Rect(L, key, place, class, rw, rh)
	local w, h, ox, oy = L.Footprint("Birg", key, class, "medallions")
	assert(w and h, key .. ": Birg has a footprint")
	local l, b, r, t = L.Rect({ key = key, width = w, height = h, offsetX = ox, offsetY = oy }, place, rw, rh, "medallions")
	return { l = l, b = b, r = r, t = t, key = key }
end

-- Section 6 at 16:9: anchor, x, y, width, height (nil where a setting sizes the element) and the rectangle on the
-- 2048 x 1152 canvas (left, bottom, right, top).
local TABLE = {
	["cooldowns.essential"] = { "BOTTOM", 0, 394, 328, 32, { 860, 394, 1188, 426 } },
	["unitframes.player"] = { "BOTTOM", -278, 392, 224, 36, { 634, 392, 858, 428 } },
	["unitframes.target"] = { "BOTTOM", 278, 392, 224, 36, { 1190, 392, 1414, 428 } },
	["unitframes.pet"] = { "BOTTOM", -302, 329.5, 102, 12, { 671, 329.5, 773, 341.5 } },
	["unitframes.targettarget"] = { "BOTTOM", 302, 329.5, 102, 12, { 1275, 329.5, 1377, 341.5 } },
	["unitframes.castbar.player"] = { "BOTTOM", 0, 240, 376, 42, { 836, 240, 1212, 282 } },
	["unitframes.castbar.target"] = { "BOTTOM", 256, 367, 176, 21, { 1192, 367, 1368, 388 } },
	["unitframes.resource"] = { "BOTTOM", 0, 318, 120, 14, { 964, 318, 1084, 332 } },
	["meters.swing"] = { "BOTTOM", 0, 296, 220, 14, { 914, 296, 1134, 310 } },
	["cooldowns.buffs"] = { "BOTTOM", -200.3, 439, 182.6, 41.6, { 732.4, 439, 915, 480.6 } },
	["cooldowns.bars"] = { "BOTTOM", 218.5, 443, 243, 39, { 1121, 443, 1364, 482 } },
	["auras.debuffs"] = { "BOTTOM", -180.6, 320, 134, 62, { 776.4, 320, 910.4, 382 } },
	["cooldowns.utility"] = { "BOTTOM", 0, 42, 477, 62, { 785.5, 40, 1262.5, 102 } },
	["databars.xp"] = { "BOTTOM", 0, 34, 317, 4, { 865.5, 34, 1182.5, 38 } },
	["databars.strip"] = { "BOTTOM", 0, 19, nil, nil, { 865.5, 19, 1182.5, 31 } },
	["databars.strip2"] = { "BOTTOMRIGHT", -351, 107, 278, 12, { 1419, 107, 1697, 119 } },
	["databars.rep"] = { "BOTTOM", -327.5, 42, 162, 5, { 615.5, 42, 777.5, 47 } },
	["databars.honor"] = { "BOTTOM", 327.5, 42, 162, 5, { 1270.5, 42, 1432.5, 47 } },
	["actionbars.bar3"] = { "BOTTOM", 0, 110, 489, 38, { 779.5, 110, 1268.5, 148 } },
	["actionbars.bar1"] = { "BOTTOM", -295.35, 150, 432.7, 33.5, { 512.3, 150, 945, 183.5 } },
	["actionbars.bar2"] = { "BOTTOM", 295.35, 150, 432.7, 33.5, { 1103, 150, 1535.7, 183.5 } },
	["actionbars.pet"] = { "BOTTOM", -422.71, 200.5, 166, 64, { 518.3, 200.5, 684.3, 264.5 } },
	["actionbars.stance"] = { "BOTTOM", 422.71, 200.5, 166, 64, { 1363.7, 200.5, 1529.7, 264.5 } },
	["actionbars.bar4"] = { "BOTTOMRIGHT", -18.4, 203, 36.7, 491, { 1992.9, 203, 2029.6, 694 } },
	["actionbars.bar5"] = { "BOTTOMRIGHT", -59.7, 203, 36.7, 491, { 1951.6, 203, 1988.3, 694 } },
	["actionbars.bar6"] = { "BOTTOMRIGHT", -101, 203, 36.7, 491, { 1910.3, 203, 1947, 694 } },
	["consumables.bar"] = { "BOTTOM", -318.76, 55, 137.5, 45.8, { 636.5, 55, 774, 100.8 } },
	["auras.buffs"] = { "BOTTOMRIGHT", -17, 17, 526, 66, { 1505, 17, 2031, 83 } },
	["databars.micro"] = { "BOTTOMRIGHT", -17, 91, 318, 44, { 1713, 91, 2031, 135 } },
	["databars.bags"] = { "BOTTOMRIGHT", -17, 139, 212, 32, { 1819, 139, 2031, 171 } },
	["tooltips.anchor"] = { "BOTTOMRIGHT", -17, 175, 180, 24, { 1851, 175, 2031, 199 } },
	["auras.extraBuffs"] = { "BOTTOMRIGHT", -153.7, 203, 233.5, 50, { 1660.8, 203, 1894.3, 253 } },
	["auras.extraDebuffs"] = { "BOTTOMRIGHT", -153.7, 265, 233.5, 50, { 1660.8, 265, 1894.3, 315 } },
	["groupframes.party"] = { "BOTTOM", -402.8, 491 },
	["groupframes.raid"] = { "TOPLEFT", 311, -17 },
	["unitframes.focus"] = { "BOTTOM", 435, 529, 261.25, 81, { 1328.4, 529, 1589.6, 610 } },
	["unitframes.focustarget"] = { "BOTTOM", 389.38, 488, 170, 34, { 1328.4, 488, 1498.4, 522 } },
	["combattext.player"] = { "BOTTOM", -190, 523, 160, 80, { 754, 523, 914, 603 } },
	["unitframes.boss"] = { "TOPRIGHT", -487, -29, 332.5, 384.75, { 1228.5, 738.25, 1561, 1123 } },
	["actionbars.possess"] = { "TOPLEFT", 950, -17, 64, 30, { 950, 1105, 1014, 1135 } },
	["chat.main"] = { "BOTTOMLEFT", 17, 17, 370, 130, { 17, 17, 387, 147 } },
	["qol.lootfeed"] = { "BOTTOMLEFT", 17, 163, 318, 144, { 17, 163, 335, 307 } },
	["minimap.main"] = { "TOPRIGHT", -17, -17, 218, 218, { 1813, 917, 2031, 1135 } },
	["meters.damage"] = { "TOPRIGHT", -17, -237, 218, 128, { 1813, 787, 2031, 915 } },
	["meters.threat"] = { "TOPRIGHT", -251, -237, 180, 128, { 1617, 787, 1797, 915 } },
}
-- Only the action bars and the consumables bar differ by class: at 21:9 and 32:9 bars 1 and 2 are 559 x 42 and stand
-- 79 from the centre, pet and stance sit at 549, 209, and the consumables bar is 172.4 x 57.5, 250 from the centre.
local WIDE = {
	["actionbars.bar1"] = { "BOTTOM", -358.5, 150, 559, 42 },
	["actionbars.bar2"] = { "BOTTOM", 358.5, 150, 559, 42 },
	["actionbars.pet"] = { "BOTTOM", -549, 209, 166, 64 },
	["actionbars.stance"] = { "BOTTOM", 549, 209, 166, 64 },
	["consumables.bar"] = { "BOTTOM", -336.21, 55, 172.42, 57.47 },
}

local function Expected(class, key)
	return class ~= "16:9" and WIDE[key] or TABLE[key]
end

local function CheckPlaces(L, class, label)
	local positions = L.Positions("Birg", "medallions", class)
	local count = 0
	for key in pairs(TABLE) do
		local want = Expected(class, key)
		local got = positions[key]
		assert(got, label .. " " .. key .. ": Birg places it")
		assert(got.anchor == want[1] and Near(got.x, want[2]) and Near(got.y, want[3]),
			string.format("%s %s: Birg places it at %s %s, %s; got %s %s, %s", label, key, want[1], want[2], want[3], tostring(got.anchor), tostring(got.x), tostring(got.y)))
		local place = L.Place("Birg", "medallions", class, key)
		assert(place.anchor == got.anchor and place.x == got.x and place.y == got.y, label .. " " .. key .. ": Place and Positions agree")
		if want[4] then
			local w, h = L.Footprint("Birg", key, class, "medallions")
			assert(Near(w, want[4]) and Near(h, want[5]), string.format("%s %s: %s x %s, got %s x %s", label, key, want[4], want[5], tostring(w), tostring(h)))
		end
		count = count + 1
	end
	return positions, count
end

-- 1. The interface: Birg is built, resolved and the fourth card, and its numbers are read-only. -------------------
local env, K = Boot(1920, 1080)
local L = K.Setup.Layouts
do
	local names, roles = L.Names(), L.Roles()
	assert(#names == 4 and names[1] == "DPS" and names[2] == "Tank" and names[3] == "Healer" and names[4] == "Birg", "Birg is the fourth setup card, after the three roles")
	assert(#roles == 3 and roles[1] == "DPS" and roles[2] == "Tank" and roles[3] == "Healer", "Roles() lists DPS, Tank and Healer")
	roles[1] = "changed"
	assert(L.Roles()[1] == "DPS", "Roles() returns a copy")
	assert(L.IsOwn("Birg") and not L.IsOwn("DPS") and not L.IsOwn("Tank") and not L.IsOwn(nil) and not L.IsOwn(7), "only Birg is an own layout")
	assert(L.StyleFor("Birg") == "medallions" and L.StyleFor("DPS") == nil and L.StyleFor(nil) == nil, "Birg belongs to Medallions; roles have no style of their own")
	local metrics = { axis = 410, edge = 17, flank = 164, disc = 70, mini = 45, medal = 32 }
	for id, value in pairs(metrics) do
		assert(L.Metric("Birg", id) == value, "Metric " .. id .. " is " .. value .. ", got " .. tostring(L.Metric("Birg", id)))
		assert(L.Metric("DPS", id) == nil, "a role has no Birg metric " .. id)
	end
	assert(L.Metric("Birg", "nothing") == nil, "an unknown metric is nil")
	local accent = L.Accent("Birg")
	assert(#accent == 5 and accent[1] == "unitframes.player" and accent[3] == "actionbars.crest" and accent[5] == "auras.buffs", "Birg's accent names its five pieces")
	accent[1] = "changed"
	assert(L.Accent("Birg")[1] == "unitframes.player" and L.Accent("DPS") == nil, "Accent returns a copy, and nothing for a role")
	assert(L.Get("Birg") and L.Settings("Birg") and L.Slot("Birg", 1152) and L.Sizes("Birg"), "Birg's base tables are built")
	local diagram, style = L.Diagram("Birg")
	assert(style == "medallions" and diagram["unitframes.player"].x == -278, "Diagram gives Birg's own 16:9 places and its style")
	local dps, none = L.Diagram("DPS")
	assert(none == nil and dps["unitframes.player"].x == L.Get("DPS")["unitframes.player"].x, "Diagram gives a role its base places")
	-- Under Frames Birg differs from DPS only by its two preset switches: threat stays off, bars 4 and 5 go off. The
	-- consumables bar shows (the owner, 2026-12-04).
	local differ = {}
	local birg, base = L.Settings("Birg"), L.Settings("DPS")
	assert(#birg == #base, "Birg writes as many preset settings as DPS")
	for i, entry in ipairs(birg) do
		assert(entry.module == base[i].module and entry.key == base[i].key, "the same settings in the same order")
		if entry.value ~= base[i].value then differ[#differ + 1] = entry.key end
	end
	table.sort(differ)
	assert(table.concat(differ, ",") == "bar4.enabled,bar5.enabled", "Birg's switches differ from DPS's only for bars 4 and 5, got " .. table.concat(differ, ","))
	assert(L.Shown("Birg", "actionbars.bar4") == false and L.Shown("Birg", "meters.threat") == false, "Birg starts with those off")
	assert(L.Shown("Birg", "consumables.bar") ~= false, "Birg shows the consumables bar")
end

-- 2. Section 6 at 16:9 on the 2048 x 1152 canvas: places, sizes, rectangles, crest, cards. --------------------------
Seed(K)
local rw, rh = K.Layout.RootSize()
assert(Near(rw, 2048) and Near(rh, 1152) and K.Scale.Aspect() == "16:9", "1920x1080 at Auto is the 2048 x 1152 canvas")
local positions, placed = CheckPlaces(L, "16:9", "1920x1080")
for key, want in pairs(TABLE) do
	if want[6] then
		local r = Rect(L, key, positions[key], "16:9", rw, rh)
		local e = want[6]
		assert(Near(r.l, e[1]) and Near(r.b, e[2]) and Near(r.r, e[3]) and Near(r.t, e[4]),
			string.format("%s: rectangle %s, %s, %s, %s; got %.2f, %.2f, %.2f, %.2f", key, e[1], e[2], e[3], e[4], r.l, r.b, r.r, r.t))
	end
end
do
	-- The orb stands on the axis: its square's centre is 410 up at the Minimal look (98 across) and the Full one (158).
	local crest = L.CrestPlace("16:9", "Birg")
	assert(crest.anchor == "BOTTOM" and crest.x == 0 and crest.y == 361 and L.CrestSide() == 98, "the Minimal crest at BOTTOM 0, 361, 98 across")
	K.Store.Module("Crest").look = "full"
	assert(L.CrestPlace("16:9", "Birg").y == 331 and L.CrestSide() == 158, "the Full crest at BOTTOM 0, 331, 158 across")
	K.Store.Module("Crest").look = "minimal"
	-- The quest card hangs 34 from the top left, 278 wide, down to 16 above the loot feed; the guide card stands
	-- beside it, 387 tall, where the raid frames go.
	local story = L.Story("Birg", rh, true, rw)
	local q, g = story.quests, story.guide
	assert(q.anchor == "TOPLEFT" and q.x == 17 and q.y == -34 and q.width == 278 and Near(q.height, 795) and Near(story.slot, 795), "the quest card at TOPLEFT 17, -34, 278 x 795, got " .. tostring(q.height))
	assert(g.anchor == "TOPLEFT" and g.x == 311 and g.y == -17 and g.width == 278 and Near(g.height, 387), "the guide card at TOPLEFT 311, -17, 278 x 387, got " .. tostring(g.height))
	local slot = L.Slot("Birg", rh)
	assert(slot.anchor == "TOPLEFT" and slot.x == 17 and slot.y == -34 and slot.width == 278 and Near(slot.height, 795), "the story slot is the quest card's place")
	local insets = { ["unitframes.player"] = { 35, 2, 17, 17 }, ["unitframes.target"] = { 2, 35, 17, 17 }, ["unitframes.pet"] = { 22.5, 2, 16.5, 16.5 },
		["unitframes.targettarget"] = { 2, 22.5, 16.5, 16.5 }, ["unitframes.boss"] = { 2, 40, 12, 12 }, ["databars.xp"] = { 0, 0, 17, 0 } }
	for key, want in pairs(insets) do
		local got = L.Attached("Birg", key, "16:9", "medallions").insets
		assert(got and got[1] == want[1] and got[2] == want[2] and got[3] == want[3] and got[4] == want[4], key .. ": the disc and band insets")
	end
	assert(L.CrestKey() == "square", "the square map frame has its own scale-cache key")
	-- Rule 1: elements a setting sizes get a place and no size; the grid and the bar footprints size them.
	for _, key in ipairs({ "cooldowns.essential", "cooldowns.utility", "groupframes.party", "groupframes.raid", "actionbars.bar1", "actionbars.bar2", "actionbars.bar3",
		"actionbars.pet", "actionbars.stance", "consumables.bar" }) do
		local place = L.Attached("Birg", key, "16:9", "medallions")
		assert(place and place.width == nil and place.height == nil, key .. ": a place and no size")
	end
end

-- 3. The same table on the ten test screens, Centred and Spread: places by class, every rectangle at least 17 from
-- every edge of the canvas. -----------------------------------------------------------------------------------------
local screens = 0
for _, screen in ipairs(SCREENS) do
	for _, arrangement in ipairs({ "centred", "spread" }) do
		local senv, SK = Boot(screen[1], screen[2], arrangement)
		Seed(SK)
		local SL, class = SK.Setup.Layouts, SK.Scale.Aspect()
		local label = string.format("%dx%d %s %s", screen[1], screen[2], arrangement, class)
		local srw, srh = SK.Layout.RootSize()
		local spots = CheckPlaces(SL, class, label)
		for key in pairs(TABLE) do
			local r = Rect(SL, key, spots[key], class, srw, srh)
			assert(r.l >= EDGE - EPS and r.b >= EDGE - EPS and r.r <= srw - EDGE + EPS and r.t <= srh - EDGE + EPS,
				string.format("%s %s: on screen, 17 from each edge; got %.1f, %.1f, %.1f, %.1f on %.1f x %.1f", label, key, r.l, r.b, r.r, r.t, srw, srh))
		end
		local q = SL.Story("Birg", srh, true, srw).quests
		assert(Near(srh - 34 - q.height, 323), label .. ": the quest card ends 16 above the loot feed")
		assert(#senv._errors == 0, label .. ": " .. tostring(senv._errors[1]))
		screens = screens + 1
	end
end

-- 4. No two rectangles meet at 16:9, 21:9 and 32:9: every element at once, the optional ones included, the orb, the
-- split row as two halves, the four discs, the cards and the boss column's auras. The fit already exempts raid
-- against party and the guide card, and a frame against its own disc. -----------------------------------------------
local pairsChecked = 0
local EXEMPT = { ["groupframes.raid|groupframes.party"] = true, ["groupframes.raid|guide"] = true }

-- Every rectangle of Birg at one class: the split row as two halves, the orb, the four discs and the story cards.
local function Rects(CL, class, crw, crh)
	local spots, rects = CL.Positions("Birg", "medallions", class), {}
	for key, place in pairs(spots) do
		local r = Rect(CL, key, place, class, crw, crh)
		if key == "unitframes.boss" then r.l = r.l - CL.BOSS_AURAS end
		if key == "cooldowns.essential" then
			local gap = select(5, CL.CooldownGrid(key, "medallions"))
			for part = 1, 2 do
				local l, rr = CL.SplitSpan(r.l, r.r, gap, part)
				rects[#rects + 1] = { l = l, b = r.b, r = rr, t = r.t, key = key .. part }
			end
		else
			rects[#rects + 1] = r
		end
	end
	local crest = CL.CrestPlace(class, "Birg")
	local side = CL.CrestSide()
	rects[#rects + 1] = { l = crw / 2 - side / 2, b = crest.y, r = crw / 2 + side / 2, t = crest.y + side, key = "actionbars.crest" }
	for _, unit in ipairs({ { "unitframes.player", 70, -1 }, { "unitframes.target", 70, 1 }, { "unitframes.pet", 45, -1 }, { "unitframes.targettarget", 45, 1 } }) do
		local box = Rect(CL, unit[1], spots[unit[1]], class, crw, crh)
		local cx, cy = unit[3] < 0 and box.l + 2 or box.r - 2, (box.b + box.t) / 2
		rects[#rects + 1] = { l = cx - unit[2] / 2, b = cy - unit[2] / 2, r = cx + unit[2] / 2, t = cy + unit[2] / 2, key = unit[1] .. " disc", own = unit[1] }
	end
	local story = CL.Story("Birg", crh, true, crw)
	for _, part in ipairs({ "quests", "guide" }) do
		local card = story[part]
		rects[#rects + 1] = { l = card.x, b = crh + card.y - card.height, r = card.x + card.width, t = crh + card.y, key = part }
	end
	return rects
end

-- No two rectangles meet, none stands on a tray cap's foot and no action bar enters a cap. The tray's end caps
-- (step 16) stand outside its fit box: 76 square, 162.5 to 238.5 either side of the centre, from 30 up; their feet
-- (30 to 40, under the box) take no other rectangle.
local function Apart(rects, crw, label)
	local centre = crw / 2
	for _, sign in ipairs({ -1, 1 }) do
		local l, r = centre + sign * 162.5, centre + sign * 238.5
		if l > r then l, r = r, l end
		for _, box in ipairs(rects) do
			if box.key ~= "cooldowns.utility" then
				local function Meets(top) return box.l < r - 0.01 and l < box.r - 0.01 and box.b < top - 0.01 and 30 < box.t - 0.01 end
				assert(not Meets(40), string.format("%s: %s (%.1f, %.1f, %.1f, %.1f) stands on a cap's foot", label, box.key, box.l, box.b, box.r, box.t))
				assert(not (box.key:match("^actionbars%.") and Meets(106)), label .. ": " .. box.key .. " enters a tray cap")
			end
		end
	end
	for i = 1, #rects do
		local a = rects[i]
		for j = i + 1, #rects do
			local b = rects[j]
			local id, di = a.key .. "|" .. b.key, b.key .. "|" .. a.key
			local skip = EXEMPT[id] or EXEMPT[di] or a.own == b.key or b.own == a.key
				or (a.key == "actionbars.crest" and b.key == "unitframes.resource") or (b.key == "actionbars.crest" and a.key == "unitframes.resource")
			if not skip then
				local meet = a.l < b.r - 0.01 and b.l < a.r - 0.01 and a.b < b.t - 0.01 and b.b < a.t - 0.01
				assert(not meet, string.format("%s: %s (%.1f, %.1f, %.1f, %.1f) meets %s (%.1f, %.1f, %.1f, %.1f)", label, a.key, a.l, a.b, a.r, a.t, b.key, b.l, b.b, b.r, b.t))
				pairsChecked = pairsChecked + 1
			end
		end
	end
end

for _, case in ipairs({ { 1920, 1080, "centred", "16:9" }, { 3840, 1080, "centred", "21:9" }, { 3840, 1080, "spread", "32:9" } }) do
	local cenv, CK = Boot(case[1], case[2], case[3])
	Seed(CK)
	assert(CK.Scale.Aspect() == case[4], "the case is the " .. case[4] .. " class")
	local crw, crh = CK.Layout.RootSize()
	Apart(Rects(CK.Setup.Layouts, case[4], crw, crh), crw, case[4])
	assert(#cenv._errors == 0, case[4] .. ": " .. tostring(cenv._errors[1]))
end

-- 5. Rules 2 to 8 (section 6; rule 1 is in part 2). ----------------------------------------------------------------------------------------
do
	-- Rule 2: lines are a look. With line frames off the four unit places keep their centres and take the Medallions
	-- frame sizes, so the medallion frames stand where the lines would.
	local units = L.MEDALLIONS_UNITS
	local lines = {}
	for _, key in ipairs({ "unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget" }) do
		lines[key] = { L.Place("Birg", "medallions", "16:9", key), L.Footprint("Birg", key, "16:9", "medallions") }
	end
	K.Store.Module("UnitFrames").lineFrames = nil
	for key, line in pairs(lines) do
		local place = L.Place("Birg", "medallions", "16:9", key)
		local w, h = L.Footprint("Birg", key, "16:9", "medallions")
		local frame = (key == "unitframes.pet" or key == "unitframes.targettarget") and units.mini or units.frame
		assert(place.x == line[1].x and w == frame[1] and h == frame[2], key .. ": with line frames off the Medallions frame stands on the line's centre")
		assert(Near(place.y + h / 2, line[1].y + line[3] / 2), key .. ": the same vertical centre, got " .. place.y + h / 2 .. " for " .. line[1].y + line[3] / 2)
	end
	K.Store.Module("UnitFrames").lineFrames = true
	-- A unit set to Plate draws no line even with line frames on, so it takes the Medallions frame size on the same
	-- centre; the other three keep their lines.
	local frames = K.Store.Module("UnitFrames")
	local petSaved = frames.pet
	frames.pet = { style = "plate" }
	for key, line in pairs(lines) do
		local w, h = L.Footprint("Birg", key, "16:9", "medallions")
		if key == "unitframes.pet" then
			assert(w == units.mini[1] and h == units.mini[2], "a Plate pet takes the Medallions mini frame size, got " .. tostring(w) .. " x " .. tostring(h))
		else
			assert(w == line[2] and h == line[3], key .. ": keeps its line beside a Plate pet")
		end
	end
	assert(L.LiftSetting("UnitFrames", "pet.style") and L.LiftSetting("UnitFrames", "player.style"), "a unit's style restyles Birg's places")
	frames.pet = petSaved

	-- Rule 3: with no centre gap the essential row goes back above the orb, and combat text above it.
	K.Store.Module("Cooldowns").essential.centreGap = 0
	assert(L.Place("Birg", "medallions", "16:9", "cooldowns.essential").y == 494 and L.Place("Birg", "medallions", "16:9", "combattext.player").y == 580, "an unsplit row stands at 494, combat text at 580")
	K.Store.Module("Cooldowns").essential.centreGap = 200

	-- Rule 4: a taller tray raises bar 3, bars 1 and 2 and what stands on them by tray top + 4 - 106. Bar 3 also stands 4
	-- over a framed tray's caps, whose tops (42 + 76 - 10 - 2 = 106) rise above a one-row frame.
	local utility = K.Store.Module("Cooldowns").utility
	for _, tray in ipairs({ { rows = 1, frame = true, lift = 0 }, { rows = 2, frame = false, lift = 19 }, { rows = 2, frame = true, lift = 41 } }) do
		utility.rows, utility.frame = tray.rows, tray.frame
		local w, h, _, oy = L.Footprint("Birg", "cooldowns.utility", "16:9", "medallions")
		assert(Near(math.max(0, 42 + (oy or 0) + h + 4 - 106), tray.lift), "the tray's top sets the lift " .. tray.lift)
		assert(Near(L.Place("Birg", "medallions", "16:9", "actionbars.bar3").y, 106 + math.max(tray.lift, tray.frame and 4 or 0)) and Near(L.Place("Birg", "medallions", "16:9", "actionbars.bar1").y, 150 + tray.lift)
			and Near(L.Place("Birg", "medallions", "16:9", "actionbars.pet").y, 200.5 + tray.lift), string.format("rows %d framed %s: bars rise %d", tray.rows, tostring(tray.frame), tray.lift))
		assert(w > 0, "the tray has a footprint")
	end
	utility.rows, utility.frame = 1, true

	-- Rule 4, continued: bars 1 and 2 stand at least 2 over bar 3's real top, at every Button size the setting allows
	-- (16 to 64) and with more rows, so bar 3's lift over the caps never runs it into them. Bar 3 keeps its place.
	local third = K.Store.Module("ActionBars")
	local thirdSaved = third.bar3
	local thirdCases = 0
	for _, tray in ipairs({ { rows = 1, frame = true }, { rows = 2, frame = false }, { rows = 2, frame = true } }) do
		utility.rows, utility.frame = tray.rows, tray.frame
		third.bar3 = nil
		local stand = L.Place("Birg", "medallions", "16:9", "actionbars.bar3").y
		for _, size in ipairs({ 16, 30, 38, 40, 42, 48, 56, 64 }) do
			for rows = 1, 3 do
				third.bar3 = { size = size, rows = rows }
				local label = string.format("bar 3 of %d rows at %d, tray rows %d framed %s", rows, size, tray.rows, tostring(tray.frame))
				local spots = L.Positions("Birg", "medallions", "16:9")
				local r3 = Rect(L, "actionbars.bar3", spots["actionbars.bar3"], "16:9", 2048, 1152)
				assert(Near(spots["actionbars.bar3"].y, stand), label .. ": bar 3 keeps its place " .. stand)
				for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
					local r = Rect(L, key, spots[key], "16:9", 2048, 1152)
					assert(r.b >= r3.t + 2 - EPS, string.format("%s: %s stands 2 over bar 3's top %.1f, got %.1f", label, key, r3.t, r.b))
				end
				thirdCases = thirdCases + 1
			end
		end
	end
	assert(thirdCases == 72, "every bar 3 size case ran, got " .. thirdCases)
	third.bar3 = thirdSaved
	utility.rows, utility.frame = 1, true

	-- Rule 5: an extra-bars kind stacks bars 4 and 5 on bars 1 and 2; a stack that would reach the cast bar (240) moves
	-- bars 1 and 2 out to 192 from the centre and drops pet and stance between them, so nothing meets the cast bar.
	-- The kinds are seeded as the module applies them: bars 4 and 5 take the kind's shape, bars 1 and 2 its main values.
	-- Measured in the design: Beside and Fives take the wide form at 16:9, Rows the narrow one. With the tray lift
	-- (rule 4) the same holds: pet and stance drop between the stacks only where they stay under the cast bar, and
	-- otherwise stand on the stack's outer end as in the narrow form. An upper bar wider than the bar it stands on keeps
	-- its inner end clear too: the stack's inner end, not bar 1's, stands 192 out. At 16:9 every rectangle stays apart
	-- except where section 6 has no room: a 64-unit bar 4 is wider than the side of the screen, and Fives on a framed
	-- tray of two rows or more, or Beside on one of three, lift the stack into the debuffs or the small unit discs (an
	-- open decision for the owner). Those cases check the cast lane only.
	local bars = K.Store.Module("ActionBars")
	local saved = CoreEnv.DeepCopy(bars)
	local WIDE_FORM = { rows = false, beside = true, fives = true }
	local cases = 0
	local CROWDED = { ["fives 2"] = true, ["fives 3"] = true, ["beside 3"] = true }
	for _, kind in ipairs({ "off", "rows", "beside", "fives" }) do
		for _, class in ipairs({ "16:9", "21:9" }) do
			for rows = 1, 3 do
				for _, broad in ipairs({ false, true }) do
					for key in pairs(bars) do bars[key] = nil end
					for key, value in pairs(CoreEnv.DeepCopy(saved)) do bars[key] = value end
					if kind ~= "off" then
						bars.extraBarsApplied = kind
						for _, bar in ipairs({ "bar4", "bar5" }) do bars[bar] = L.ExtraBarsPreset(kind, class) end
						if broad then bars.bar4.size = 64 end
						for _, bar in ipairs({ "bar1", "bar2" }) do
							bars[bar] = bars[bar] or {}
							for k, v in pairs(L.ExtraBarsMain(kind, class) or {}) do bars[bar][k] = v end
						end
					end
					utility.rows, utility.frame = rows, true
					local label = string.format("%s %s, tray rows %d%s", kind, class, rows, broad and ", bar 4 at 64" or "")
					local spots = L.Positions("Birg", "medallions", class)
					local cast = spots["unitframes.castbar.player"]
					local castRect = Rect(L, "unitframes.castbar.player", cast, class, 2048, 1152)
					local left = Rect(L, "actionbars.bar1", spots["actionbars.bar1"], class, 2048, 1152)
					local top, inside = left.t, left.r
					if kind ~= "off" then
						for _, pair in ipairs({ { "actionbars.bar4", "actionbars.bar1" }, { "actionbars.bar5", "actionbars.bar2" } }) do
							local place = L.Aspect(class, "medallions", "Birg", pair[1])
							assert(place and place.attachTo == pair[2] and place.side == "above", label .. ": " .. pair[1] .. " stands on " .. pair[2])
							local upper, lower = Rect(L, pair[1], spots[pair[1]], class, 2048, 1152), Rect(L, pair[2], spots[pair[2]], class, 2048, 1152)
							assert(upper.b >= lower.t - EPS and Near(upper.l + upper.r, lower.l + lower.r), label .. ": " .. pair[1] .. " sits above " .. pair[2] .. ", centred on it")
							top = math.max(top, upper.t)
							if pair[2] == "actionbars.bar1" then inside = math.max(inside, upper.r) end
						end
					end
					local wide = top > 240
					if class == "16:9" and rows == 1 and not broad and kind ~= "off" then
						assert(wide == WIDE_FORM[kind], label .. ": the " .. (WIDE_FORM[kind] and "wide" or "narrow") .. " form, stack top " .. top)
					end
					local inner = wide and 192 or 79
					assert(Near(1024 - inside, inner), string.format("%s: the stack's inner end %s from the centre, got %.2f (stack top %.1f)", label, inner, 1024 - inside, top))
					for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2", "actionbars.bar3", "actionbars.bar4", "actionbars.bar5", "actionbars.pet", "actionbars.stance" }) do
						if spots[key] then
							local r = Rect(L, key, spots[key], class, 2048, 1152)
							local meet = r.l < castRect.r and castRect.l < r.r and r.b < castRect.t and castRect.b < r.t
							assert(not meet, label .. ": " .. key .. " clears the cast bar")
						end
					end
					local pet = Rect(L, "actionbars.pet", spots["actionbars.pet"], class, 2048, 1152)
					if wide and left.b + (pet.t - pet.b) <= 240 then
						assert(Near(pet.l, 1024 - 188) and pet.r <= 1024 and Near(pet.b, left.b), string.format("%s: pet drops between bar 1 and the centre, got %.1f to %.1f", label, pet.l, pet.r))
					else
						assert(pet.b >= top - EPS and pet.r <= 1024 - inner, string.format("%s: pet stands on the stack, got %.1f to %.1f from %.1f", label, pet.l, pet.r, pet.b))
					end
					if class == "16:9" and not broad and not CROWDED[kind .. " " .. rows] then Apart(Rects(L, class, 2048, 1152), 2048, label) end
					cases = cases + 1
					if kind == "off" then break end
				end
			end
		end
	end
	assert(cases == 42, "every stack case ran, got " .. cases)
	for key in pairs(bars) do bars[key] = nil end
	for key, value in pairs(saved) do bars[key] = value end
	utility.rows, utility.frame = 1, true

	-- Rule 6: Birg's square map applies only to the square frame. Classic keeps the role map and lowers the meters to
	-- -271; the medallion and ring frames keep the role crest map and lower them to -323.4; the square's zone caption
	-- lowers map and meters 24, and a clock or coordinates caption lowers the meters 22 more.
	local map = K.Store.Module("Minimap")
	local function Meters() return L.Place("Birg", "medallions", "16:9", "meters.damage").y, L.Place("Birg", "medallions", "16:9", "meters.threat").y end
	for _, frame in ipairs({ { "classic", -271, "false" }, { "medallion", -323.41, "medallion" }, { "ring", -323.41, "ring" } }) do
		map.frame = frame[1]
		local damage, threat = Meters()
		local role = L.Place("DPS", "medallions", "16:9", "minimap.main")
		local own = L.Place("Birg", "medallions", "16:9", "minimap.main")
		assert(own.x == role.x and own.y == role.y, frame[1] .. ": the role's map place")
		assert(Near(damage, frame[2]) and Near(threat, frame[2]), frame[1] .. ": meters at " .. frame[2] .. ", got " .. damage .. " and " .. threat)
		assert(L.CrestKey() == frame[3], frame[1] .. ": the scale-cache key " .. frame[3] .. ", got " .. L.CrestKey())
	end
	map.frame = "square"
	map.zone.shown = true
	assert(L.Place("Birg", "medallions", "16:9", "minimap.main").y == -41 and Meters() == -261, "a zone caption lowers the square map and the meters 24")
	map.clock.shown = true
	assert(L.Place("Birg", "medallions", "16:9", "minimap.main").y == -41 and Meters() == -283, "a clock caption lowers the meters 22 more")
	map.zone.shown, map.clock.shown = false, false
	map.enabled = false
	assert(L.Place("Birg", "medallions", "16:9", "minimap.main").x ~= -17 and L.CrestKey() == "false", "with the minimap off the role place stands")
	map.enabled = true

	-- Rule 7: no slab lift and no party scale for Birg under its style; the roles keep both.
	K.Store.Module("Layout").preset = "Birg"
	for _, element in ipairs(L.ELEMENTS) do
		assert(L.BarLift("21:9", element.key, "medallions", nil, "Birg") == 0, element.key .. ": no bar lift for Birg")
	end
	assert(L.PartyScale(3440, 1440) == 1, "Birg's party keeps its size at 21:9")
	K.Store.Module("Layout").preset = "DPS"
	assert(L.PartyScale(3440, 1440) == 1.25, "the roles' party still grows at 21:9")
	-- A request answers for the layout and style it names, not the saved pair: with Birg saved under Medallions the DPS
	-- Medallions party and Birg's Frames party grow at 21:9 as DPS's do, and so does the guide card's party top.
	assert(K.HudStyle.Current() == "medallions", "part 5 runs under Medallions")
	local function Party(name, style)
		local w, h = L.Footprint(name, "groupframes.party", "21:9", style, 3440, 1440)
		return w .. " x " .. h
	end
	local function Guide(name) return L.Story(name, 1440, true, 3440, nil, nil, nil, nil, "frames").guide.height end
	local grown, guide = Party("DPS", "medallions"), Guide("DPS")
	assert(grown == "323.75 x 308.75", "with DPS saved the DPS party grows to 323.75 x 308.75, got " .. grown)
	K.Store.Module("Layout").preset = "Birg"
	assert(Party("DPS", "medallions") == grown, "with Birg saved the DPS Medallions party is " .. grown .. ", got " .. Party("DPS", "medallions"))
	assert(Party("Birg", "frames") == grown, "with Birg saved Birg's Frames party is " .. grown .. ", got " .. Party("Birg", "frames"))
	assert(Guide("Birg") == guide and Guide("DPS") == guide, "with Birg saved the Frames guide card stops at the grown party, " .. guide .. ", got " .. Guide("Birg"))
end

-- 6. Rule 8: under Frames Birg is DPS in every place, size, slot and story card, at every class. ----------------------
do
	local function Same(a, b)
		if type(a) ~= "table" or type(b) ~= "table" then return a == b end
		for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
		for k in pairs(b) do if a[k] == nil then return false end end
		return true
	end
	local function Both(name)
		K.Store.Module("Layout").preset = name
		local out = {}
		for _, class in ipairs({ "16:9", "21:9", "32:9" }) do
			out[class] = { positions = L.Positions(name, "frames", class), slot = L.Slot(name, 1152, "frames"), story = L.Story(name, 1152, true, 2048, nil, nil, nil, nil, "frames"),
				crest = L.CrestPlace(class, name), party = L.PartyScale(3440, 1440), keys = {} }
			for _, element in ipairs(L.ELEMENTS) do
				local key = element.key
				out[class].keys[key] = { L.Place(name, "frames", class, key), { L.Footprint(name, key, class, "frames") }, L.Attached(name, key, class, "frames"),
					L.Aspect(class, "frames", name, key), L.Style(name, key, "frames"), L.BarLift(class, key, "frames", nil, name), { L.DisplayInsets(key, 100, "BOTTOM") } }
			end
		end
		return out
	end
	K.Options.Write("HudStyle", "style", "frames")
	assert(K.HudStyle.Current() == "frames", "the Frames style")
	local birg, dps = Both("Birg"), Both("DPS")
	for class, got in pairs(birg) do
		for part, value in pairs(got) do
			if part ~= "keys" then assert(Same(value, dps[class][part]), class .. " " .. part .. ": Birg under Frames is DPS") end
		end
		for key, answers in pairs(got.keys) do
			for i, answer in ipairs(answers) do
				assert(Same(answer, dps[class].keys[key][i]), class .. " " .. key .. " answer " .. i .. ": Birg under Frames is DPS")
			end
		end
	end
	assert(L.Diagram("Birg")["unitframes.player"].x == -278, "the setup diagram shows Birg's own places under either style")
	-- Under Frames with a 28-unit top data strip, Birg's Medallions slot takes the Medallions inset its story card takes.
	local bars = K.Store.Module("DataBars")
	local enabled, strip = bars.enabled, bars.strip
	bars.enabled, bars.strip = true, { enabled = true, height = 28 }
	assert(L.TopInset() == 18 and L.TopInset("medallions") == 0, "the Frames strip insets 18 and Medallions none, got " .. L.TopInset())
	local slot, card = L.Slot("Birg", 1152, "medallions").height, L.Story("Birg", 1152, false, 2048, nil, nil, nil, nil, "medallions").slot
	assert(slot == card, "Birg's Medallions slot is its story card's height " .. card .. ", got " .. slot)
	assert(L.Slot("Birg", 1152, "frames").height == L.Slot("DPS", 1152).height, "Birg's Frames slot is DPS's")
	bars.enabled, bars.strip = enabled, strip
	K.Options.Write("HudStyle", "style", "medallions")
	K.Store.Module("Layout").preset = "Birg"
end

-- 7. Edit Mode's warning lane counts Birg only while Birg is the saved layout; the roles' lane is unchanged. --------
do
	K.Store.Module("Layout").preset = "DPS"
	local roles = K.Setup.EditMode.WarningLane()
	K.Store.Module("Layout").preset = "Birg"
	local birg = K.Setup.EditMode.WarningLane()
	assert(type(roles) == "number" and type(birg) == "number" and birg <= roles and birg > 0, "the lane holds with Birg saved: " .. tostring(roles) .. ", " .. tostring(birg))
end
assert(#env._errors == 0, "no recorded error: " .. tostring(env._errors[1]))

-- 8. Setup.Apply takes Birg under Medallions with every module loaded: the preset, the style and the Edit Mode layout
-- named "KstyleUI Birg". ------------------------------------------------------------------------------------------------
do
	local edit = { saved = {}, active = 1 }
	local aenv, AK = Suite.New(nil, 1920, 1080, function(e) EditModeFake.Install(e, edit) end)
	aenv.RunTimers()
	local choice = AK.Setup.NewChoice()
	choice.layout, choice.hudStyle = "Birg", "medallions"
	assert(AK.Setup.Apply(choice), "Setup.Apply takes Birg")
	aenv.RunTimers()
	assert(AK.Store.Module("Layout").preset == "Birg" and AK.HudStyle.Current() == "medallions", "Birg applied under Medallions")
	assert(EditModeFake.Named(edit, "KstyleUI Birg"), "the Edit Mode layout KstyleUI Birg is written")

	-- Live changes keep Birg's places: a side bar's new size re-resolves its place between the stacks, and the map
	-- leaving the square frame goes back to the role map's size rather than keeping Birg's 218.
	local AL, class = AK.Setup.Layouts, AK.Scale.Aspect()
	local function Default(key)
		local el = AK.Layout.Element(key)
		return el and el.default
	end
	for _, key in ipairs({ "pet", "stance" }) do
		local before = Default("actionbars." .. key)
		if before then
			AK.Options.Write("ActionBars", key .. ".size", 40)
			aenv.RunTimers()
			local want, got = AL.Place("Birg", "medallions", class, "actionbars." .. key), Default("actionbars." .. key)
			assert(Near(got.x, want.x) and Near(got.y, want.y), string.format("%s at size 40 stands at its resolved place %.2f, %.2f, got %.2f, %.2f", key, want.x, want.y, got.x, got.y))
		end
	end
	local function MapWidth()
		local _, _, w = AK.Layout.Rect("minimap.main")
		return w
	end
	if AK.Layout.Element("minimap.main") then
		AK.Options.Write("Minimap", "enabled", true)
		AK.Options.Write("Minimap", "frame", "classic")
		aenv.RunTimers()
		local role = MapWidth()
		AK.Options.Write("Minimap", "frame", "square")
		aenv.RunTimers()
		assert(math.abs(MapWidth() - AK.Scale.Snap(218)) <= 1e-6, "the square map takes Birg's 218 on whole pixels, " .. AK.Scale.Snap(218) .. ", got " .. tostring(MapWidth()))
		AK.Options.Write("Minimap", "frame", "classic")
		aenv.RunTimers()
		assert(Near(MapWidth(), role), "the classic map goes back to " .. tostring(role) .. ", got " .. tostring(MapWidth()))
	end
	local count = AK.ErrorCount and AK.ErrorCount() or 0
	assert(#aenv._errors == 0 and count == 0, "Setup.Apply on Birg raised: " .. tostring(aenv._errors[1] or count))
end

-- 9. The fit (section 6, "Fit"; foundation section 4). ---------------------------------------------------------------
-- 9a. The interface: Auto's target, the discs the fit counts and the signature that refits a look.
do
	local _, FK = Boot(1920, 1080)
	Seed(FK)
	local FL = FK.Setup.Layouts
	assert(FL.AutoTarget("Birg", "medallions") == 15 / 16 and FL.AutoTarget("Birg") == 15 / 16, "Auto aims for 15/16 under Birg")
	assert(FL.AutoTarget("Birg", "frames") == nil, "Birg under Frames is DPS: no target of its own")
	for _, role in ipairs(FL.Roles()) do
		assert(FL.AutoTarget(role, "medallions") == nil and FL.AutoTarget(role, "frames") == nil, role .. " keeps the mock-ups' size")
		assert(FL.Medals(role, "medallions") == FL.MEDALLIONS_MEDALS and FL.Medals(role, "frames") == nil, role .. " keeps the Medallions medals")
		assert(FL.OwnSignature(role, "medallions") == "" and FL.OwnSignature(role, "frames") == "", role .. " adds nothing to the signature")
	end
	assert(FL.AutoTarget(nil) == nil and FL.Medals("Birg", "frames") == nil and FL.OwnSignature("Birg", "frames") == "", "nothing of Birg's under Frames")
	local function Discs()
		local out = {}
		for _, key in ipairs({ "unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget" }) do
			local medal = FL.Medals("Birg", "medallions")[key]
			out[#out + 1] = medal and (medal.side .. "/" .. medal.d) or "-"
		end
		return table.concat(out, " ")
	end
	assert(Discs() == "-1/70 1/70 -1/45 1/45", "lines: discs of 70 at the player and target, 45 at the pet and target of target, got " .. Discs())
	assert(FL.Medals("Birg", "medallions") == FL.Medals("Birg"), "the same table while nothing changes")
	local frames = FK.Store.Module("UnitFrames")
	frames.pet = { style = "plate" }
	assert(Discs() == "-1/70 1/70 -1/56 1/45", "a Plate pet keeps the Medallions medal, got " .. Discs())
	frames.pet, frames.lineFrames = nil, nil
	assert(Discs() == "-1/86 1/86 -1/56 -", "line frames off: the Medallions medals, got " .. Discs())
	frames.lineFrames = true
	local sig = FL.OwnSignature()
	assert(sig:match("^:own/Birg/1111/0/477x62/000/#%d+%.%d+$") and FL.OwnSignature("Birg", "medallions") == sig,
		"Birg's signature: the four lines, no tray lift, the framed tray's footprint, no caption and the digest of every fitted footprint and place, got " .. sig)
	local changes = {
		{ function() frames.lineFrames = nil end, function() frames.lineFrames = true end },
		{ function() frames.target = { style = "plate" } end, function() frames.target = nil end },
		{ function() FK.Store.Module("Cooldowns").utility.rows = 2 end, function() FK.Store.Module("Cooldowns").utility.rows = 1 end },
		{ function() FK.Store.Module("Minimap").zone.shown = true end, function() FK.Store.Module("Minimap").zone.shown = false end },
		{ function() FK.Store.Module("Minimap").coords.shown = true end, function() FK.Store.Module("Minimap").coords.shown = false end },
	}
	for i, change in ipairs(changes) do
		change[1]()
		assert(FL.OwnSignature() ~= sig, "look change " .. i .. " changes the signature")
		change[2]()
		assert(FL.OwnSignature() == sig, "look change " .. i .. " undone restores it")
	end
	-- The ScaleLimit cache refits when a look changes: the cap after the change is a fresh boot's for that state.
	local width = FK.Scale.CanvasWidth(1920, 1080)
	local function Cap(CL) return (CL.ScaleLimit(width, 1080, "Birg", CL.Enabled("Birg"), "medallions")) end
	local lined = Cap(FL)
	frames.lineFrames = nil
	local cached = Cap(FL)
	local _, GK = Boot(1920, 1080)
	Seed(GK)
	GK.Store.Module("UnitFrames").lineFrames = nil
	local fresh = Cap(GK.Setup.Layouts)
	assert(cached == fresh and fresh ~= lined, string.format("line frames off refit: %.9f, a fresh boot's %.9f, lined %.9f", cached, fresh, lined))
	frames.lineFrames = true
	assert(Cap(FL) == lined, "line frames back on: the lined cap again")
end

-- 9a, continued. An unframed tray resized (where CooldownSignature does not look) still refits: OwnSignature
-- carries the tray's resolved footprint, so the ScaleLimit cap after the change is a fresh boot's. On 2383x1540 an
-- unframed tray widened from 8 to 12 columns of 60 units with 12 between them takes Auto from 0.8766 down to 0.8328.
do
	local function Tray(VK, wide)
		local utility = VK.Store.Module("Cooldowns").utility
		utility.frame = false
		if wide then utility.columns, utility.size, utility.spacing = 12, 60, 12 end
	end
	local _, FK = Boot(2383, 1540)
	Seed(FK)
	local FL = FK.Setup.Layouts
	local width = FK.Scale.CanvasWidth(2383, 1540)
	local function Auto(CK)
		local CL = CK.Setup.Layouts
		local cap, fits = CL.ScaleLimit(width, 1540, "Birg", CL.Enabled("Birg"), "medallions")
		return CK.Scale.Auto(1540, cap, fits, CL.AutoTarget("Birg", "medallions"))
	end
	Tray(FK)
	local before, sig = Auto(FK), FL.OwnSignature()
	Tray(FK, true)
	local cached = Auto(FK)
	local _, GK = Boot(2383, 1540)
	Seed(GK)
	Tray(GK, true)
	local fresh = Auto(GK)
	assert(cached == fresh, string.format("unframed tray widened: Auto %.4f is a fresh boot's %.4f (before %.4f)", cached, fresh, before))
	assert(before > fresh, string.format("the wider unframed tray steps Auto down from %.4f, got %.4f", before, fresh))
	assert(FL.OwnSignature() ~= sig and FL.OwnSignature():find("/852x60/", 1, true), "the signature carries the tray's footprint, got " .. FL.OwnSignature())
end

-- 9a, continued. Every setting that sizes or places a fitted element refits: OwnSignature carries a digest of every
-- fitted element's resolved footprint and place, so a cached cap is always a fresh fit's. The unsplit essential row
-- is outside CooldownSignature (which lists it only while split): at 1920x1080, resized to 12 columns by 4 rows of
-- 56-unit icons with 12 between, it takes Auto from 0.9375 down to 0.8750. Each case starts from a base state (the
-- row already unsplit, the tray unframed, the extra bars in Rows, the round map), warms the ScaleLimit cache there,
-- makes the change and, where the cache still answers (no search runs), compares the cached cap with a fresh fit's (a
-- second boot, its cache emptied first by a fit with every element off). Every case runs at 1920x1080; the reported row also at 2383x1540.
local refitCases = 0
do
	local function M(VK, name) return VK.Store.Module(name) end
	local function Groups(VK)
		local profile = VK.Store.Profile()
		profile.GroupFrames = profile.GroupFrames or {}
		return profile.GroupFrames
	end
	local function Unsplit(VK) M(VK, "Cooldowns").essential.centreGap = 0 end
	local function Unframed(VK) M(VK, "Cooldowns").utility.frame = false end
	local function Rows(VK) M(VK, "ActionBars").extraBarsApplied = "rows" end
	local function Round(VK) M(VK, "Minimap").frame = "medallion" end
	local CODEX = "unsplit essential row 12 x 4 of 56 with 12 between"
	local CASES = {
		{ CODEX, Unsplit, function(VK) local e = M(VK, "Cooldowns").essential; e.columns, e.rows, e.size, e.spacing = 12, 4, 56, 12 end },
		{ "unsplit essential row 4 rows of 64", Unsplit, function(VK) local e = M(VK, "Cooldowns").essential; e.size, e.rows = 64, 4 end },
		{ "unsplit essential row 12 x 3", Unsplit, function(VK) local e = M(VK, "Cooldowns").essential; e.columns, e.rows = 12, 3 end },
		{ "unsplit essential row 4 rows 12 apart", Unsplit, function(VK) local e = M(VK, "Cooldowns").essential; e.spacing, e.rows = 12, 4 end },
		{ "unsplit essential row vertical", Unsplit, function(VK) local e = M(VK, "Cooldowns").essential; e.vertical, e.columns, e.rows = true, 12, 4 end },
		{ "split essential row 4 rows of 64", nil, function(VK) local e = M(VK, "Cooldowns").essential; e.rows, e.size = 4, 64 end },
		{ "split essential row gap 400", nil, function(VK) M(VK, "Cooldowns").essential.centreGap = 400 end },
		{ "cooldowns detached", Unsplit, function(VK) M(VK, "Cooldowns").attached = false end },
		{ "framed tray 12 x 4 of 60", nil, function(VK) local u = M(VK, "Cooldowns").utility; u.columns, u.rows, u.size = 12, 4, 60 end },
		{ "unframed tray 12 x 3 of 60", Unframed, function(VK) local u = M(VK, "Cooldowns").utility; u.columns, u.rows, u.size, u.spacing = 12, 3, 60, 12 end },
		{ "unframed tray vertical", Unframed, function(VK) local u = M(VK, "Cooldowns").utility; u.vertical, u.columns, u.rows = true, 12, 4 end },
		-- Read by no Birg footprint: the tracked buffs and bars, party and raid, the meters' rows and the consumables
		-- (outside the fit) keep their reserved places. Together, so the cache answers once.
		{ "tracked buffs and bars, party, raid, meter rows, consumables", nil, function(VK)
			local cooldowns, groups = M(VK, "Cooldowns"), Groups(VK)
			cooldowns.buffs.columns, cooldowns.buffs.rows, cooldowns.buffs.size = 12, 3, 64
			cooldowns.bars = { columns = 4, rows = 8, size = 40, width = 600, height = 40 }
			groups.party, groups.readable, groups.presets = { width = 300, height = 120 }, { size = false }, { raid = "Healer" }
			local meters = M(VK, "Meters")
			meters.rows, meters.bars = 12, 12
			M(VK, "ActionBars").consumables = { rows = 4, size = 40 }
		end },
		{ "extra bars in Rows", nil, Rows },
		{ "extra bars Beside", nil, function(VK) M(VK, "ActionBars").extraBarsApplied = "beside" end },
		{ "extra bars Fives", nil, function(VK) M(VK, "ActionBars").extraBarsApplied = "fives" end },
		{ "bar 4 of 60 in Rows", Rows, function(VK) M(VK, "ActionBars").bar4 = { size = 60, buttons = 12 } end },
		{ "bar 5 in 3 rows", Rows, function(VK) M(VK, "ActionBars").bar5 = { rows = 3, buttons = 12 } end },
		{ "bar 1 of 60", nil, function(VK) M(VK, "ActionBars").bar1 = { size = 60 } end },
		{ "pet bar of 50", nil, function(VK) M(VK, "ActionBars").pet = { size = 50 } end },
		{ "round map", nil, Round },
		{ "ring map", nil, function(VK) M(VK, "Minimap").frame = "ring" end },
		{ "map off", nil, function(VK) M(VK, "Minimap").enabled = false end },
		{ "square map zone caption", nil, function(VK) M(VK, "Minimap").zone.shown = true end },
		{ "square map clock caption", nil, function(VK) M(VK, "Minimap").clock.shown = true end },
		{ "round map zone caption", Round, function(VK) M(VK, "Minimap").zone.shown = true end },
		{ "strip on the rail", nil, function(VK) M(VK, "DataBars").strip.placement = "rail" end },
		{ "crest Full", nil, function(VK) M(VK, "Crest").look = "full" end },
		{ "slab joined", nil, function(VK) M(VK, "ActionBars").slab = true end },
		{ "line frames off", nil, function(VK) M(VK, "UnitFrames").lineFrames = nil end },
		{ "Plate pet", nil, function(VK) M(VK, "UnitFrames").pet = { style = "plate" } end },
	}
	for _, screen in ipairs({ { 1920, 1080 }, { 2383, 1540 } }) do
		local w, h = screen[1], screen[2]
		local _, FK = Boot(w, h)
		local _, GK = Boot(w, h)
		Seed(FK)
		Seed(GK)
		local saved = CoreEnv.DeepCopy(FK.Store.Profile())
		local width = FK.Scale.CanvasWidth(w, h)
		local function Reset(VK)
			local profile = VK.Store.Profile()
			for k in pairs(profile) do profile[k] = nil end
			for k, v in pairs(CoreEnv.DeepCopy(saved)) do profile[k] = v end
		end
		local none = {}
		for _, element in ipairs(FK.Setup.Layouts.ELEMENTS) do none[element.key] = false end
		local function Fit(VK, enabled)
			local CL = VK.Setup.Layouts
			local cap, fits = CL.ScaleLimit(width, h, "Birg", enabled or CL.Enabled("Birg"), "medallions")
			return cap, VK.Scale.Auto(h, cap, fits, CL.AutoTarget("Birg", "medallions")), fits
		end
		-- The cap the ScaleLimit cache answers with, or nil where the signature changed and a search would run.
		-- PrepareFits is reached only past the cache, so it stands in for the search and the cache keeps its entry.
		local function Answered(VK)
			local CL = VK.Setup.Layouts
			local prepare = CL.PrepareFits
			CL.PrepareFits = function() error("searched", 0) end
			local ok, cap, fits = pcall(CL.ScaleLimit, width, h, "Birg", CL.Enabled("Birg"), "medallions")
			CL.PrepareFits = prepare
			if ok then return cap, fits end
			assert(cap == "searched", cap)
			return nil
		end
		local function Fresh(case)
			Reset(GK)
			if case[2] then case[2](GK) end
			case[3](GK)
			Fit(GK, none)
			return Fit(GK)
		end
		for _, case in ipairs(h == 1080 and CASES or { CASES[1] }) do
			local label = string.format("%dx%d, %s", w, h, case[1])
			Reset(FK)
			if case[2] then case[2](FK) end
			local beforeCap, before, beforeFits = Fit(FK)
			local sig = FK.Setup.Layouts.OwnSignature()
			case[3](FK)
			local cap, fits = Answered(FK)
			if cap or case[1] == CODEX then
				local freshCap, fresh = Fresh(case)
				assert(cap == nil or cap == freshCap, string.format("%s: the cached cap %.4f is a fresh fit's %.4f (before %.4f, Auto %.4f; fresh Auto %.4f)",
					label, cap or 0, freshCap, beforeCap, before, fresh))
				assert(cap == nil or fits == beforeFits, label .. ": the cache answers with the fit it kept")
				if case[1] == CODEX then
					assert(cap == nil and FK.Setup.Layouts.OwnSignature() ~= sig, label .. ": the signature carries the unsplit row's footprint")
					assert(freshCap < beforeCap, label .. ": the larger row lowers the cap")
					if h == 1080 then
						assert(string.format("%.4f %.4f", before, fresh) == "0.9375 0.8750", string.format("%s: Auto steps from 0.9375 to 0.8750, got %.4f to %.4f", label, before, fresh))
					end
				end
			end
			refitCases = refitCases + 1
		end
	end
	assert(refitCases == #CASES + 1, "every refit case ran, got " .. refitCases)
end

-- 9b. The fit counts Birg's own pieces. The line keeps no power reserve and draws Birg's discs, centred 2 inside the
-- outer end of each line; the docked threat meter stands 16 left of Birg's 218-wide damage meter, 128 tall.
do
	local _, FK = Boot(1920, 1080)
	Seed(FK)
	local FL = FK.Setup.Layouts
	local width = FK.Scale.CanvasWidth(1920, 1080)
	local enabled = FL.Enabled("Birg")
	enabled["meters.threat"] = true
	local state = FL.PrepareFits("Birg", width, 1080, enabled, nil, nil, "medallions")
	local sizes = {}
	for i, element in ipairs(FL.ELEMENTS) do sizes[element.key] = state.sizes[i] end
	local player, threat = sizes["unitframes.player"], sizes["meters.threat"]
	assert(player[1] == 224 and player[2] == 36 and (player[4] or 0) == 0, "the player's line: 224 x 36 and no power reserve, got " .. player[1] .. " x " .. player[2])
	assert(threat[1] == FL.METER_SLOT and threat[2] == 128, "the docked threat meter is 180 x 128, got " .. threat[1] .. " x " .. threat[2])
	local docked = state.layout["meters.threat"]
	assert(docked.anchor == "TOPRIGHT" and docked.x == -251 and docked.y == -237, "the docked threat meter at TOPRIGHT -251, -237, got " .. docked.x .. ", " .. docked.y)
	assert(state.medals == FL.Medals("Birg", "medallions"), "the fit counts Birg's discs")
	assert(FL.Fits("Birg", width, 1080, 15 / 16, enabled, nil, state, "medallions"), "Birg with threat fits strictly at 15/16")
	local discs = 0
	for _, rect in ipairs(state.rects) do
		if rect.medal then
			discs = discs + 1
			local want = rect.medal.d * 1080 / 1152
			assert(math.abs((rect[3] - rect[1]) - want) <= 1 and math.abs((rect[4] - rect[2]) - want) <= 1, rect.key .. ": a disc of " .. rect.medal.d .. " units")
		end
	end
	assert(discs == 4, "four discs counted, got " .. discs)
	-- A role keeps its reserve, its 86-unit medals and the role meters.
	FK.Store.Module("Layout").preset = "DPS"
	local role = FL.PrepareFits("DPS", width, 1080, FL.Enabled("DPS"), nil, nil, "medallions")
	assert(role.medals == FL.MEDALLIONS_MEDALS, "DPS counts the Medallions medals")
	for i, element in ipairs(FL.ELEMENTS) do
		if element.key == "unitframes.player" then
			assert(role.sizes[i][4] == -FL.MEDALLIONS_UNITS.powerReserve, "DPS's player keeps the power reserve")
		end
	end
	FK.Store.Module("Layout").preset = "Birg"
end

-- 9c. Every variant of the design on the ten screens, Centred and Spread: Auto is the 15/16 step (the nearest whole
-- step to it), the layout fits strictly there from a fresh state (no kept pair), and Birg's Auto is at or above DPS's
-- for the same variant from DPS's own defaults. Two exceptions step down: a round map with bars 4 and 5 on the rail
-- (bar 4 meets the lowered damage meter) at 768 lines, the one case below DPS, and the two screens narrower than 16:9,
-- where the honour bar meets the corner buffs (open decision 10: Auto steps down there and stays at or above DPS's).
local fitCases = 0
do
	local function Kind(VK, kind, class)
		local KL, bars = VK.Setup.Layouts, VK.Store.Module("ActionBars")
		bars.extraBarsApplied = kind
		for _, bar in ipairs({ "bar4", "bar5" }) do bars[bar] = KL.ExtraBarsPreset(kind, class) end
		for _, bar in ipairs({ "bar1", "bar2" }) do
			bars[bar] = bars[bar] or {}
			for k, v in pairs(KL.ExtraBarsMain(kind, class) or {}) do bars[bar][k] = v end
		end
	end
	local function Round(VK)
		local map = VK.Store.Module("Minimap")
		map.enabled, map.frame = true, "medallion"
	end
	local function Second(VK) VK.Store.Module("DataBars").strip.second = true end
	local RAIL = { "actionbars.bar4", "actionbars.bar5" }
	local VARIANTS = {
		{ "default" },
		{ "crest Full", function(VK) VK.Store.Module("Crest").look = "full" end },
		{ "threat", nil, { "meters.threat" } },
		{ "bar 3", nil, { "actionbars.bar3" } },
		{ "bar 6", nil, { "actionbars.bar6" } },
		{ "bars 4, 5 and consumables on the rail", nil, { "actionbars.bar4", "actionbars.bar5", "consumables.bar" } },
		{ "round map", Round },
		{ "round map with threat", Round, { "meters.threat" } },
		{ "round map with bars 4 and 5 on the rail", Round, RAIL },
		{ "extra aura rows and second strip", Second, { "auras.extraBuffs", "auras.extraDebuffs", "databars.strip2" } },
		{ "strip on the rail", function(VK) VK.Store.Module("DataBars").strip.placement = "rail" end },
		{ "slab joined", function(VK) VK.Store.Module("ActionBars").slab = true end },
		{ "slab joined with the crest in it", function(VK) VK.Store.Module("ActionBars").slab = true; VK.Store.Module("Crest").placement = "slab" end },
		{ "crest in the slab", function(VK) VK.Store.Module("Crest").placement = "slab" end },
		{ "target cast bar", nil, { "unitframes.castbar.target" } },
		{ "Rows", function(VK, class) Kind(VK, "rows", class) end, RAIL },
		{ "Beside", function(VK, class) Kind(VK, "beside", class) end, RAIL },
		{ "Fives", function(VK, class) Kind(VK, "fives", class) end, RAIL },
		{ "essential unsplit", function(VK) VK.Store.Module("Cooldowns").essential.centreGap = 0 end },
		{ "tray unframed", function(VK) VK.Store.Module("Cooldowns").utility.frame = false end },
		{ "everything on", Second, { "meters.threat", "actionbars.bar3", "actionbars.bar6", "actionbars.bar4", "actionbars.bar5", "auras.extraBuffs", "auras.extraDebuffs",
			"databars.strip2", "unitframes.castbar.target" } },
	}
	for _, screen in ipairs(SCREENS) do
		for _, arrangement in ipairs({ "centred", "spread" }) do
			local senv, SK = Boot(screen[1], screen[2], arrangement)
			local SL = SK.Setup.Layouts
			local width = SK.Scale.CanvasWidth(screen[1], screen[2])
			local class = SK.Scale.AspectClass(width, screen[2])
			local denv, DK = Boot(screen[1], screen[2], arrangement)
			local DL = DK.Setup.Layouts
			local dpsSaved = CoreEnv.DeepCopy(DK.Store.Profile())
			Seed(SK)
			local saved = CoreEnv.DeepCopy(SK.Store.Profile())
			local target = SK.Scale.Nearest(15 / 16, screen[2], SK.Scale.MAX_USER_SCALE)
			local narrow = screen[1] / screen[2] < 16 / 9 - 0.01
			for _, variant in ipairs(VARIANTS) do
				local profile = SK.Store.Profile()
				for k in pairs(profile) do profile[k] = nil end
				for k, v in pairs(CoreEnv.DeepCopy(saved)) do profile[k] = v end
				if variant[2] then variant[2](SK, class) end
				local enabled = SL.Enabled("Birg")
				for _, key in ipairs(variant[3] or {}) do enabled[key] = true end
				local label = string.format("%dx%d %s, %s", screen[1], screen[2], arrangement, variant[1])
				local limit, predicate = SL.ScaleLimit(width, screen[2], "Birg", enabled, "medallions")
				local auto = SK.Scale.Auto(screen[2], limit, predicate, SL.AutoTarget("Birg", "medallions"))
				assert(SL.Fits("Birg", width, screen[2], auto, enabled, nil, nil, "medallions"), label .. ": fits strictly at Auto " .. auto .. " with no kept pair")
				local down = narrow or (screen[2] == 768 and variant[1] == "round map with bars 4 and 5 on the rail")
				if down then
					assert(auto < target and auto >= SK.Scale.Nearest(0.83, screen[2], SK.Scale.MAX_USER_SCALE), string.format("%s: steps down from %.4f, no further than 0.83, got %.4f", label, target, auto))
				else
					assert(auto == target, string.format("%s: Auto is the 15/16 step %.4f, got %.4f (cap %.4f)", label, target, auto, limit))
				end
				local dprofile = DK.Store.Profile()
				for k in pairs(dprofile) do dprofile[k] = nil end
				for k, v in pairs(CoreEnv.DeepCopy(dpsSaved)) do dprofile[k] = v end
				if variant[2] then variant[2](DK, class) end
				if variant[2] == Round then
					assert(SL.MinimapCrest() and DL.MinimapCrest(), label .. ": the round map is on for Birg and for DPS, so both fits count its geometry")
				end
				local denabled = DL.Enabled("DPS")
				for _, key in ipairs(variant[3] or {}) do denabled[key] = true end
				local dcap, dfits = DL.ScaleLimit(width, screen[2], "DPS", denabled, "medallions")
				local dps = DK.Scale.Auto(screen[2], dcap, dfits, DL.AutoTarget("DPS", "medallions"))
				if screen[1] == 1366 and screen[2] == 768 and variant[1] == "round map with bars 4 and 5 on the rail" then
					assert(string.format("%.4f %.4f %.4f", auto, limit, dps) == "0.8789 0.9437 0.9668",
						string.format("%s: the one case below DPS (SPEC section 6, Fit: a round map with rail bars 4 and 5 caps at 0.94) is Auto 0.8789 at cap 0.9437 against DPS's 0.9668, got Auto %.4f, cap %.4f, DPS %.4f", label, auto, limit, dps))
				else
					assert(auto >= dps, string.format("%s: Birg's Auto %.4f is at or above DPS's %.4f for the same variant", label, auto, dps))
				end
				if variant[1] == "default" then
					if narrow then
						enabled["databars.honor"] = false
						assert(SL.Fits("Birg", width, screen[2], target, enabled, nil, nil, "medallions"), label .. ": without the honour bar Birg fits at the 15/16 step")
					end
				end
				fitCases = fitCases + 1
			end
			assert(#senv._errors == 0, screen[1] .. "x" .. screen[2] .. ": " .. tostring(senv._errors[1]))
			assert(#denv._errors == 0, screen[1] .. "x" .. screen[2] .. " DPS: " .. tostring(denv._errors[1]))
		end
	end
	assert(fitCases == #SCREENS * 2 * #VARIANTS, "every fit case ran, got " .. fitCases)
end

-- 9d. The applied size: Scale aims for Birg's target. With every module on, the size Scale applies is the fit search's
-- Auto, 15/16 at 1080 and 1440 lines where a role takes the step nearest 1; the saved scale-cache key carries Birg's
-- signature, so a look switched off finds no stale answer, and a role's key is as before.
do
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 2383, 1540 } }) do
		local _, SK = Boot(screen[1], screen[2])
		Seed(SK)
		for name in pairs(DEFAULTS) do SK.Store.Module(name).enabled = true end
		SK.Store.Module("Layout").preset = "DPS"
		SK.Options.Write("Layout", "preset", "Birg")
		local SL = SK.Setup.Layouts
		local width = SK.Scale.CanvasWidth(screen[1], screen[2])
		local cap, fits = SL.ScaleLimit(width, screen[2], "Birg", SL.Enabled("Birg", SK.Store.Profile()), "medallions")
		local want = SK.Scale.Auto(screen[2], cap, fits, 15 / 16)
		local applied = SK.Scale.AppliedUserScale()
		assert(applied == want, string.format("%dx%d: Scale applies Birg's Auto %.4f, got %.4f", screen[1], screen[2], want, applied))
		if screen[2] ~= 1540 then assert(applied == 15 / 16, screen[1] .. "x" .. screen[2] .. ": 15/16 applied, got " .. applied) end
		if screen[2] == 1440 then
			assert(SK.Scale.Auto(screen[2], cap, fits) > applied, "at 1440 lines a role's target would apply a larger size")
		end
	end
	-- The saved scale cache needs a packaged version; Core/Init.lua and Core/Scale.lua are loaded with one.
	local fs = dofile("Tools/regression/fs.lua")
	local tmp = fs.tmp()
	fs.mkdir(tmp .. "/Core")
	local files, replaced = CoreEnv.Files(), {}
	for i, path in ipairs(files) do
		if path == "Core/Init.lua" or path == "Core/Scale.lua" then
			local input = assert(io.open(path, "rb"))
			local source = input:read("*a")
			input:close()
			local output = assert(io.open(tmp .. "/" .. path, "wb"))
			output:write((source:gsub("@project%-version@", "birg-fit-test")))
			output:close()
			replaced[i], files[i] = path, tmp .. "/" .. path
		end
	end
	local ok, penv, PK = pcall(Boot, 1920, 1080)
	for i, path in pairs(replaced) do files[i] = path end
	assert(ok, penv)
	local entries = penv.KstyleUIDB.scaleCache and penv.KstyleUIDB.scaleCache.entries
	assert(PK.VERSION == "birg-fit-test" and entries and entries[1], "the packaged boot keeps a scale cache")
	local roleKey = entries[1].key
	assert(roleKey:match("^DPS:") and not roleKey:find(":own/", 1, true) and roleKey:sub(-2) == ":1", "a role's key ends with its party scale as before, got " .. roleKey)
	Seed(PK)
	PK.Store.Module("Layout").preset = "DPS"
	PK.Options.Write("Layout", "preset", "Birg")
	local lined = entries[1].key
	assert(lined:match("^Birg:") and lined:match(":own/Birg/1111/0/477x62/000/#%d+%.%d+$"), "Birg's key carries its signature, got " .. lined)
	PK.Store.Module("UnitFrames").lineFrames = nil
	PK.Options.Write("Layout", "arrangement", "spread")
	PK.Options.Write("Layout", "arrangement", "centred")
	assert(entries[1].key ~= lined and entries[1].key:find(":own/Birg/0000/", 1, true), "line frames off saves a new key, got " .. entries[1].key)
	local utility = PK.Store.Module("Cooldowns").utility
	utility.frame, utility.columns, utility.size, utility.spacing = false, 12, 60, 12
	PK.Options.Write("Layout", "arrangement", "spread")
	PK.Options.Write("Layout", "arrangement", "centred")
	assert(entries[1].key:match("/852x60/000/#%d+%.%d+$"), "an unframed tray widened saves a new key, got " .. entries[1].key)
	local widened = entries[1].key
	local essential = PK.Store.Module("Cooldowns").essential
	essential.centreGap = 0
	PK.Options.Write("Layout", "arrangement", "spread")
	PK.Options.Write("Layout", "arrangement", "centred")
	local unsplit = entries[1].key
	essential.columns, essential.rows, essential.size, essential.spacing = 12, 4, 56, 12
	PK.Options.Write("Layout", "arrangement", "spread")
	PK.Options.Write("Layout", "arrangement", "centred")
	assert(unsplit ~= widened and entries[1].key ~= unsplit, "an unsplit essential row resized saves a new key, got " .. entries[1].key)
	assert(#penv._errors == 0, "the packaged boot raised: " .. tostring(penv._errors[1]))
end

print(string.format("layout birg ok: %d places at 16:9 with their rectangles; %d screens on screen; %d rectangle pairs apart at three classes, clear of the cap feet; rules 1 to 8; Setup.Apply; %d fit cases; %d refit cases", placed, screens, pairsChecked, fitCases, refitCases))
