-- test-layout-birg.lua: the Birg layout's own places (the Birg build specification, section 6). With Birg's looks
-- seeded as raw profile values, every element resolves to the spec's place, size and 16:9 rectangle; the same table
-- holds at 21:9 and 32:9 with the wider bars; every place is on screen on the ten test screens, Centred and Spread;
-- no two rectangles meet at the three layout classes, and none stands on the tray caps' feet; rules 1 to 8 hold (a
-- place and no size for what a setting sizes, line frames off, an unsplit row, the tray lift, the bar stack, the map
-- frame, no bar lift, the Frames fallback to DPS); and Setup.Apply takes Birg under
-- Medallions. Birg is not yet a card: Layouts.Names() still lists the three roles. The fit (Auto aims for 15/16) is
-- step 4's; this file asserts places.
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
	["unitframes.pet"] = { "BOTTOM", -302, 341.5, 102, 12, { 671, 341.5, 773, 353.5 } },
	["unitframes.targettarget"] = { "BOTTOM", 302, 341.5, 102, 12, { 1275, 341.5, 1377, 353.5 } },
	["unitframes.castbar.player"] = { "BOTTOM", 0, 240, 376, 42, { 836, 240, 1212, 282 } },
	["unitframes.castbar.target"] = { "BOTTOM", 258, 374, 180, 14, { 1192, 374, 1372, 388 } },
	["unitframes.resource"] = { "BOTTOM", 0, 318, 120, 14, { 964, 318, 1084, 332 } },
	["meters.swing"] = { "BOTTOM", 0, 296, 220, 14, { 914, 296, 1134, 310 } },
	["cooldowns.buffs"] = { "BOTTOM", -200.3, 439, 182.6, 41.6, { 732.4, 439, 915, 480.6 } },
	["cooldowns.bars"] = { "BOTTOM", 230.5, 439, 243, 27, { 1133, 439, 1376, 466 } },
	["auras.debuffs"] = { "BOTTOM", -180.6, 320, 134, 62, { 776.4, 320, 910.4, 382 } },
	["cooldowns.utility"] = { "BOTTOM", 0, 42, 477, 62, { 785.5, 40, 1262.5, 102 } },
	["databars.xp"] = { "BOTTOM", 0, 34, 317, 4, { 865.5, 34, 1182.5, 38 } },
	["databars.strip"] = { "BOTTOM", 0, 19, nil, nil, { 865.5, 19, 1182.5, 31 } },
	["databars.strip2"] = { "BOTTOMRIGHT", -351, 107, 278, 12, { 1419, 107, 1697, 119 } },
	["databars.rep"] = { "BOTTOM", -327.5, 42, 162, 5, { 615.5, 42, 777.5, 47 } },
	["databars.honor"] = { "BOTTOM", 327.5, 42, 162, 5, { 1270.5, 42, 1432.5, 47 } },
	["actionbars.bar3"] = { "BOTTOM", 0, 106, 489, 38, { 779.5, 106, 1268.5, 144 } },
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
	["unitframes.focus"] = { "BOTTOM", 435, 529, 261.25, 76, { 1328.4, 529, 1589.6, 605 } },
	["unitframes.focustarget"] = { "BOTTOM", 389.38, 488, 170, 34, { 1328.4, 488, 1498.4, 522 } },
	["combattext.player"] = { "BOTTOM", -190, 523, 160, 80, { 754, 523, 914, 603 } },
	["unitframes.boss"] = { "TOPRIGHT", -447, -17, 332.5, 384.75, { 1268.5, 750.25, 1601, 1135 } },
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

-- 1. The interface: Birg is built and resolved but is not yet a card, and its numbers are read-only. --------------
local env, K = Boot(1920, 1080)
local L = K.Setup.Layouts
do
	local names, roles = L.Names(), L.Roles()
	assert(#names == 3 and names[1] == "DPS" and names[2] == "Tank" and names[3] == "Healer", "Birg joins the setup cards only in the last step: three names")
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
	-- Under Frames Birg differs from DPS only by its three preset switches: threat stays off, bars 4 and 5 and the
	-- consumables bar go off.
	local differ = {}
	local birg, base = L.Settings("Birg"), L.Settings("DPS")
	assert(#birg == #base, "Birg writes as many preset settings as DPS")
	for i, entry in ipairs(birg) do
		assert(entry.module == base[i].module and entry.key == base[i].key, "the same settings in the same order")
		if entry.value ~= base[i].value then differ[#differ + 1] = entry.key end
	end
	table.sort(differ)
	assert(table.concat(differ, ",") == "bar4.enabled,bar5.enabled,consumables.enabled", "Birg's switches differ from DPS's only for bars 4 and 5 and consumables, got " .. table.concat(differ, ","))
	assert(L.Shown("Birg", "actionbars.bar4") == false and L.Shown("Birg", "meters.threat") == false and L.Shown("Birg", "consumables.bar") == false, "Birg starts with those off")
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

	-- Rule 4: a taller tray raises bar 3, bars 1 and 2 and what stands on them by tray top + 4 - 106.
	local utility = K.Store.Module("Cooldowns").utility
	for _, tray in ipairs({ { rows = 1, frame = true, lift = 0 }, { rows = 2, frame = false, lift = 19 }, { rows = 2, frame = true, lift = 41 } }) do
		utility.rows, utility.frame = tray.rows, tray.frame
		local w, h, _, oy = L.Footprint("Birg", "cooldowns.utility", "16:9", "medallions")
		assert(Near(math.max(0, 42 + (oy or 0) + h + 4 - 106), tray.lift), "the tray's top sets the lift " .. tray.lift)
		assert(Near(L.Place("Birg", "medallions", "16:9", "actionbars.bar3").y, 106 + tray.lift) and Near(L.Place("Birg", "medallions", "16:9", "actionbars.bar1").y, 150 + tray.lift)
			and Near(L.Place("Birg", "medallions", "16:9", "actionbars.pet").y, 200.5 + tray.lift), string.format("rows %d framed %s: bars rise %d", tray.rows, tostring(tray.frame), tray.lift))
		assert(w > 0, "the tray has a footprint")
	end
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
		assert(Near(MapWidth(), 218), "the square map takes Birg's 218, got " .. tostring(MapWidth()))
		AK.Options.Write("Minimap", "frame", "classic")
		aenv.RunTimers()
		assert(Near(MapWidth(), role), "the classic map goes back to " .. tostring(role) .. ", got " .. tostring(MapWidth()))
	end
	local count = AK.ErrorCount and AK.ErrorCount() or 0
	assert(#aenv._errors == 0 and count == 0, "Setup.Apply on Birg raised: " .. tostring(aenv._errors[1] or count))
end

print(string.format("layout birg ok: %d places at 16:9 with their rectangles; %d screens on screen; %d rectangle pairs apart at three classes, clear of the cap feet; rules 1 to 8; Setup.Apply", placed, screens, pairsChecked))
