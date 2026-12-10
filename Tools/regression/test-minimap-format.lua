-- test-minimap-format.lua: the minimap's pure helpers: coordinates, clock text, zone colours, wheel zoom steps, the picture's measures for the north plate, the caption and the buttons, and the drawer's grid.
local Stubs = dofile("Tools/regression/stubs/wow.lua")
local Load = dofile("Tools/regression/load_files.lua")

local env = Stubs.NewEnv()
env.KstyleUI = { L = setmetatable({}, { __index = function(_, key) return key end }) }
Load({ "KstyleUI_Minimap/Init.lua", "KstyleUI_Minimap/Format.lua" }, env)
local Format = env._addons.KstyleUI_Minimap.Format
assert(type(Format) == "table", "Format.lua must set ns.Format")

local function check(got, want, what)
	assert(got == want, what .. ": want " .. tostring(want) .. ", got " .. tostring(got))
end

-- Coordinates are map fractions shown as percentages, with 0, 1 or 2 decimals.
check(Format.Coords(0.4532, 0.6218, 0), "45, 62", "whole numbers")
check(Format.Coords(0.4532, 0.6218, 1), "45.3, 62.2", "tenths")
check(Format.Coords(0.4532, 0.6218, 2), "45.32, 62.18", "hundredths")
check(Format.Coords(0.455, 0.0049, 0), "46, 0", "whole numbers round half up")
check(Format.Coords(0.4532, 0.6218, 7), "45.3, 62.2", "an unknown precision falls back to tenths")
check(Format.Coords(nil, 0.5, 1), nil, "a missing x gives no text")
check(Format.Coords(0.5, "0.5", 1), nil, "a string y gives no text")
check(Format.Coords(0 / 0, 0.5, 1), nil, "NaN gives no text")
check(Format.Coords(env.Secret(0.5), 0.5, 1), nil, "a secret x gives no text")

-- The clock: 24-hour with leading zeros, or 12-hour with AM and PM.
check(Format.Time(14, 32, true), "14:32", "24-hour afternoon")
check(Format.Time(9, 5, true), "09:05", "24-hour morning keeps the leading zeros")
check(Format.Time(14, 32, false), "2:32 PM", "12-hour afternoon")
check(Format.Time(0, 7, false), "12:07 AM", "midnight is 12 AM")
check(Format.Time(12, 0, false), "12:00 PM", "noon is 12 PM")
check(Format.Time(env.Secret(3), 0, true), nil, "a secret hour gives no text")
check(Format.Time(25, 0, true), nil, "an hour out of range gives no text")

-- Zone text colours: plain, the accent, or Blizzard's PvP meaning mapped onto KstyleUI's tokens.
check(Format.ZoneToken("hostile", "plain"), "giltLit", "plain ignores the zone type")
check(Format.ZoneToken("hostile", "accent"), "accent", "accent follows the accent")
check(Format.ZoneToken("hostile", "pvp"), "hostile", "hostile zones")
check(Format.ZoneToken("arena", "pvp"), "hostile", "free-for-all zones read as hostile")
check(Format.ZoneToken("combat", "pvp"), "hostile", "combat zones read as hostile")
check(Format.ZoneToken("friendly", "pvp"), "friendly", "friendly zones")
check(Format.ZoneToken("contested", "pvp"), "neutral", "contested zones")
check(Format.ZoneToken("sanctuary", "pvp"), "rare", "sanctuaries use the cool blue")
check(Format.ZoneToken(nil, "pvp"), "giltLit", "a zone with no PvP type")
check(Format.ZoneToken(env.Secret("hostile"), "pvp"), "giltLit", "a secret zone type is never compared")

-- Wheel zoom moves one level and stops at either end.
check(Format.NextZoom(2, 6, 1), 3, "wheel up zooms in")
check(Format.NextZoom(3, 6, -1), 2, "wheel down zooms out")
check(Format.NextZoom(5, 6, 1), nil, "no zoom past the last level")
check(Format.NextZoom(0, 6, -1), nil, "no zoom below 0")
check(Format.NextZoom(9, 6, -1), 4, "a zoom past the end steps down from the last level")
check(Format.NextZoom(9, 6, 1), 5, "a zoom past the end comes back to the last level")
check(Format.NextZoom(2, 6, 0), nil, "no wheel movement, no zoom")
check(Format.NextZoom(env.Secret(2), 6, 1), nil, "a secret zoom is never compared")
check(Format.NextZoom(2, nil, 1), nil, "no zoom levels, no zoom")

-- The zoom slider: the filled share of the track for a zoom level, and the level a share of the track means.
check(Format.ZoomShare(0, 6), 0, "zoom 0 is an empty track")
check(Format.ZoomShare(5, 6), 1, "the last level fills the track")
check(Format.ZoomShare(2, 6), 0.4, "a middle level fills its share")
check(Format.ZoomShare(9, 6), 1, "a zoom past the end reads as full")
check(Format.ZoomShare(2, 1), 0, "one level is no zoom at all")
check(Format.ZoomShare(env.Secret(2), 6), nil, "a secret zoom gives no share")
check(Format.ZoomShare(2, nil), nil, "no zoom levels, no share")
check(Format.ZoomAt(0.62, 6), 3, "a share of the track rounds to the nearest level")
check(Format.ZoomAt(0, 6), 0, "the bottom is zoom 0")
check(Format.ZoomAt(1.5, 6), 5, "past the top clamps to the last level")
check(Format.ZoomAt(-0.2, 6), 0, "below the bottom clamps to 0")
check(Format.ZoomAt(0.5, 1), 0, "one level is always 0")
check(Format.ZoomAt(env.Secret(0.5), 6), nil, "a secret share gives no level")
check(Format.ZoomAt(0.5, nil), nil, "no zoom levels, no level")

-- The picture's measures (DIFF.md section 1, in root units): the map is the element, with no inset and no chamfer;
-- The overhaul's mock-up (KSTY-44): the north diamond is 12 across; the map sits in a forged card 3 units wider on
-- every side; the zone's caps stand 12 above the card's top edge, from its left edge, in a 22-unit heading the
-- layout leaves above the map; the coordinates and the clock sit 9 under the card in a 14-unit row.
local function near(a, b, what)
	assert(math.abs(a - b) < 1e-6, what .. ": want " .. tostring(b) .. ", got " .. tostring(a))
end
check(Format.NORTH, 12, "the north diamond is 12 units across")
check(Format.FRAME, 3, "the card is 3 units wider than the map on every side")
check(Format.HEADING, 22, "the layout leaves 22 units above the map for the zone")
check(Format.CAPTION, 14, "and a 14-unit row under it")
check(Format.CAPTION_X, 0, "the texts start on the card's edges")
near(Format.ZONE_CENTER, 12, "the zone's caps are centred 12 above the card")
near(Format.ROW_CENTER, 9, "the coordinates and the clock are centred 9 under the card")
assert(Format.ZONE_CENTER + Format.FRAME <= Format.HEADING and Format.ZONE_CENTER - Format.FRAME > Format.NORTH / 2, "the zone stays inside its heading and clear of the diamond")
check(Format.MERIDIEM, 0.8, "the AM or PM reads at 0.8 of the clock's size")
check(Format.TOP, 7, "the first button's top is 7 units under the map's top edge")
check(Format.EDGE, 7.75, "a 19.5 button's centre is 17.5 in from the map's right edge")
assert(Format.INSET == nil and Format.BAND == nil and Format.MASK_SHARE == nil and Format.Chamfer == nil, "the inset, the bands and the chamfer are gone")
assert(Format.Lens == nil and Format.Arc == nil and Format.ArcStep == nil, "the round lens and its arc are gone")
assert(Format.RIM == nil and Format.FOOT == nil and Format.COMPASS_PLATE == nil, "and so are the card's bands and the old north mark's plate")

-- The button column: each button's corner sits inside the map's edge, under the top band, one button and one
-- gap further down for each slot; growing up starts over the bottom band and climbs.
local cpoint, cx, cy = Format.Column(1, 18, 4, "right", false, 6, 26)
assert(cpoint == "TOPRIGHT", "the first button hangs from the map's top right corner: " .. tostring(cpoint))
near(cx, -6, "6 units inside the right edge")
near(cy, -26, "under the top band")
cpoint, cx, cy = Format.Column(3, 18, 4, "right", false, 6, 26)
assert(cpoint == "TOPRIGHT", "every slot hangs from the same corner")
near(cx, -6, "at the same inset")
near(cy, -(26 + 2 * (18 + 4)), "the third slot is two buttons and two gaps further down")
cpoint, cx, cy = Format.Column(1, 18, 4, "left", false, 6, 26)
assert(cpoint == "TOPLEFT" and cx == 6 and cy == -26, "the left side mirrors the right")
cpoint, cx, cy = Format.Column(2, 18, 4, "right", true, 6, 26)
assert(cpoint == "BOTTOMRIGHT", "growing up hangs from the bottom corner")
near(cx, -6, "inside the right edge")
near(cy, 26 + (18 + 4), "the second slot climbs one button and one gap over the bottom band")
-- A small map holds fewer buttons between its bands: the slots past the room wrap into the next column inward,
-- so no button reaches the clock band or leaves the map.
check(Format.PerColumn(96, 18, 4, 26), 2, "a 96 map holds two 18 buttons between its 26 bands")
check(Format.PerColumn(156, 18, 4, 26), 4, "the default map holds four in the 104 units between its bands; a fifth wraps")
check(Format.PerColumn(40, 18, 4, 26), 1, "a map too small for one still places one per column")
cpoint, cx, cy = Format.Column(3, 18, 4, "right", false, 6, 26, 2)
assert(cpoint == "TOPRIGHT", "the third of two per column hangs from the same corner")
near(cx, -(6 + 18 + 4), "one button and one gap further in")
near(cy, -26, "at the top of its column")
cpoint, cx, cy = Format.Column(4, 18, 4, "left", true, 6, 26, 2)
assert(cpoint == "BOTTOMLEFT", "growing up on the left")
near(cx, 6 + 18 + 4, "the fourth is the second slot of the second column")
near(cy, 26 + 18 + 4, "one up from the band")

-- The drawer: which way it opens, where each icon sits, and how big the drawer is.
check(Format.Direction("auto", "right"), "left", "with the buttons inside the map's right edge, where the map meets the screen's edge, the drawer opens inward, over the map")
check(Format.Direction("auto", "left"), "right", "and on the left, to the right")
check(Format.Direction("up", "left"), "up", "a chosen direction wins")
check(Format.Direction("sideways", "right"), "left", "an unknown direction opens inward")

local point, x, y = Format.Grid(1, 6, 24, 4, "left", 4)
check(point, "TOPRIGHT", "a drawer opening left fills from its top right")
check(x, -4, "the first icon sits one padding in")
check(y, -4, "and one padding down")
point, x, y = Format.Grid(8, 6, 24, 4, "left", 4)
check(point, "TOPRIGHT", "every icon of a left drawer counts from the top right")
check(x, -(4 + 28), "the eighth of six per row is the second in its row")
check(y, -(4 + 28), "on the second row")
point, x, y = Format.Grid(2, 6, 24, 4, "right", 4)
check(point, "TOPLEFT", "a drawer opening right fills from its top left")
check(x, 4 + 28, "rightward")
check(y, -4, "first row")
point, x, y = Format.Grid(7, 3, 20, 2, "up", 3)
check(point, "BOTTOMLEFT", "a drawer opening up fills from its bottom left")
check(x, 3, "first column")
check(y, 3 + 2 * 22, "third row, upward")
point = Format.Grid(1, 0, 20, 2, "down", 3)
check(point, "TOPLEFT", "a drawer opening down fills from its top left")

local w, h = Format.GridSize(8, 6, 24, 4, 4)
check(w, 4 + 6 * 24 + 5 * 4 + 4, "a full row sets the width")
check(h, 4 + 2 * 24 + 4 + 4, "two rows set the height")
w, h = Format.GridSize(2, 6, 24, 4, 4)
check(w, 4 + 2 * 24 + 4 + 4, "a short row is only as wide as its icons")
check(h, 4 + 24 + 4, "one row")
w, h = Format.GridSize(0, 6, 24, 4, 4)
check(w, 0, "an empty drawer has no width")
check(h, 0, "and no height")

local anchor, relative, xs, ys = Format.DrawerAnchor("left")
check(anchor .. relative .. xs .. ys, "TOPRIGHTTOPLEFT-10", "opening left hangs the drawer's top right on the button's top left")
anchor, relative, xs, ys = Format.DrawerAnchor("down")
check(anchor .. relative .. xs .. ys, "TOPLEFTBOTTOMLEFT0-1", "opening down hangs it under the button")
anchor, relative, xs, ys = Format.DrawerAnchor("up")
check(anchor .. relative .. xs .. ys, "BOTTOMLEFTTOPLEFT01", "opening up stands it on the button")

print("minimap format ok")
