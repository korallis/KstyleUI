-- test-auras-model.lua: KstyleUI_Auras's model: settings resolved and clamped, growth and sort mapped to the engine's names, element sizes, footprints, capacity and the preview's timer text.
local A = dofile("Tools/regression/auras_env.lua")

local _, K, ns = A.New({ layout = true })
local Model = assert(ns.Model, "KstyleUI_Auras has no Model")

local function check(cond, message)
	if not cond then
		error(message, 2)
	end
end

local function near(a, b)
	return type(a) == "number" and math.abs(a - b) < 1e-9
end

-- Defaults: the module is off, and the defaults fit the element-keys footprints at 1080.
check(Model.defaults.enabled == false, "the module is off by default")
check(K.Features.modules.Auras == false, "the switch in Features is off")
local d = Model.defaults
local buffs = Model.Group(d, "buffs")
local debuffs = Model.Group(d, "debuffs")
local timer = Model.Timer(d)
local bw, bh = Model.Footprint(buffs, timer)
local dw, dh = Model.Footprint(debuffs, timer)
-- The picture's tiles (the owner's ruling of 2026-11-09 over #209): 27.6-unit icons (48 px) at a 31 pitch (54 px), ten in one row, so a
-- row is 307.5 wide; the 11-unit timer under each, 3 units down, takes 14 units of room, so a row is 41.6 tall (LEE-69, LEE-70).
check(buffs.iconSize == 27.6 and buffs.spacing == 3.5 and buffs.columns == 10 and timer.size == 11, "27.6-unit icons, 3.5-unit gaps, ten per row, 11-unit timers")
check(near(buffs.iconSize / Model.LIMITS.iconSize.step, math.floor(buffs.iconSize / Model.LIMITS.iconSize.step + 0.5)) and buffs.spacing % Model.LIMITS.spacing.step == 0, "the slider steps can select the default icon size and gap again")
check(Model.TIMER_GAP + timer.size == 14, "the timer's room under the icon is 14 units")
check(near(bw, 307.5) and near(bh, 41.6), "the buff footprint at defaults is 307.5 x 41.6, got " .. bw .. " x " .. bh)
check(near(dw, 307.5) and near(dh, 41.6), "the debuff footprint at defaults is 307.5 x 41.6, got " .. dw .. " x " .. dh)
check(buffs.rows == 1 and debuffs.rows == 1, "one row of buffs and one of debuffs by default")
check(buffs.growth == "RIGHT_DOWN" and debuffs.growth == "RIGHT_DOWN", "both groups list their first aura at the left")
check(Model.Capacity(buffs, 0) == 10 and Model.Capacity(debuffs, 0) == 10, "ten icons show before the +N cell")

-- The container hangs from the element's right edge whatever the growth, so a short row ends where a full one does.
for growth, hang in pairs({ LEFT_DOWN = "TOPRIGHT", RIGHT_DOWN = "TOPRIGHT", LEFT_UP = "BOTTOMRIGHT", RIGHT_UP = "BOTTOMRIGHT" }) do
	check(Model.Hang(growth) == hang, "growth " .. growth .. " hangs from " .. hang .. ", got " .. tostring(Model.Hang(growth)))
end
check(Model.Hang("SIDEWAYS") == "TOPRIGHT", "an unknown growth hangs from the top right")

-- Growth: the corner the panel grows from and the engine's direction names.
local cases = {
	{ "LEFT_DOWN", "TOPRIGHT", "Left", "Down" },
	{ "LEFT_UP", "BOTTOMRIGHT", "Left", "Up" },
	{ "RIGHT_DOWN", "TOPLEFT", "Right", "Down" },
	{ "RIGHT_UP", "BOTTOMLEFT", "Right", "Up" },
}
for _, case in ipairs(cases) do
	local anchor, h, v = Model.Growth(case[1])
	check(anchor == case[2] and h == case[3] and v == case[4], "growth " .. case[1] .. " maps to " .. case[2] .. ", got " .. tostring(anchor))
end
local anchor = Model.Growth("SIDEWAYS")
check(anchor == "TOPLEFT", "an unknown growth falls back to the default, right then down")

-- Sort: setting value to the engine's AuraContainerSortMethod and direction names.
local sorts = {
	{ "use", false, "Expiration", "Normal" },
	{ "time", false, "ExpirationOnly", "Normal" },
	{ "time", true, "ExpirationOnly", "Reverse" },
	{ "name", false, "NameOnly", "Normal" },
	{ "applied", false, "AuraInstanceIDOnly", "Normal" },
	{ "blizzard", true, "Default", "Reverse" },
	{ "nonsense", false, "Expiration", "Normal" },
}
for _, case in ipairs(sorts) do
	local method, direction = Model.Sort(case[1], case[2])
	check(method == case[3] and direction == case[4], "sort " .. case[1] .. " maps to " .. case[3] .. " " .. case[4] .. ", got " .. tostring(method) .. " " .. tostring(direction))
end

-- Element size: the icon plus the timer under it, or the icon alone.
local g = Model.Group({ buffs = { iconSize = 30, spacing = 4, rowSpacing = 2, rows = 3, columns = 5 } }, "buffs")
local below = Model.Timer({ timer = { format = "short", position = "below", size = 10 } })
local inside = Model.Timer({ timer = { format = "short", position = "inside", size = 10 } })
local none = Model.Timer({ timer = { format = "none", position = "below", size = 10 } })
local w, h = Model.ElementSize(g, below)
local least = K.Scale.TextFloor() * K.Scale.Pixel(1)
check(w == 30 and math.abs(h - (30 + math.max(10, least) + 3)) < 1e-6, "a timer under a 30-unit icon adds its size, raised to the 11 px text floor, plus the 3-unit gap, got " .. w .. " x " .. h)
w, h = Model.ElementSize(g, inside)
check(w == 30 and h == 30, "a timer inside the icon adds nothing")
w, h = Model.ElementSize(g, none)
check(w == 30 and h == 30, "no timer adds nothing")

-- Timer reach: at 60% on a 1080-line screen the text floor draws the 11-unit timer at 11 px, 18.33 units, and the
-- widest label, 59m, is 35.37 units there; under the reference row's 27.6-unit icons it outgrew its pitch (the strict
-- render's 14m, 28m, 58m, 10m and 23m overlaps). The column widens to the label, and never by more than the floor added.
local reference = { iconSize = 27.6 }
check(near(Model.TimerReach(reference, 35.37, 11, 55 / 3), 35.37 - 27.6), "under a 27.6-unit icon the widest floored label widens the column to its own width, 7.77 units")
check(near(Model.TimerReach({ iconSize = 16 }, 35.37, 11, 55 / 3), 35.37 * 0.4), "under a 16-unit icon the column widens by what the floor added to the label, 14.148 units")
check(Model.TimerReach(reference, 35.37, 11, 11) == 0, "a timer the floor leaves at its asked size widens nothing")
check(Model.TimerReach(reference, 20, 11, 55 / 3) == 0, "a label narrower than its icon widens nothing")
local reaching = Model.Timer({ timer = { format = "short", position = "below", size = 10 } })
reaching.reach = 5
check(Model.Gaps(g, reaching) == 4 + 5, "the gap between 30-unit icons grows from 4 by a 5-unit reach")

-- Footprint: columns and rows of elements with their gaps; no gap after the last one.
w, h = Model.Footprint(g, below)
check(w == 5 * 30 + 4 * 4 and math.abs(h - (3 * (30 + math.max(10, least) + 3) + 2 * 2)) < 1e-6, "5 columns by 3 rows, got " .. w .. " x " .. h)

-- Line size: exactly the columns fit on a line, and one more does not.
local line = Model.LineSize(g, below)
check(line >= 5 * 30 + 4 * 4, "five 30-unit icons with 4-unit gaps fit on a line of " .. line)
check(line < 6 * 30 + 5 * 4, "a sixth icon does not fit on a line of " .. line)

-- Capacity: the frames one group may show, less the weapon enchantments that share its rows.
check(Model.Capacity(g, 0) == 15, "3 rows of 5 hold 15 auras")
check(Model.Capacity(g, 2) == 13, "two weapon enchantments take two of the 15 places")
check(Model.Capacity(g, 40) == 0, "capacity never goes below 0")

-- Clamping: values a damaged profile could hold.
local bad = Model.Group({ buffs = { iconSize = 900, spacing = -5, rowSpacing = "x", rows = 2.7, columns = 0 / 0, growth = 4, sort = {}, reverse = "yes" } }, "buffs")
check(bad.iconSize == Model.LIMITS.iconSize.max, "an icon size above the maximum clamps")
check(bad.spacing == 0, "a negative spacing clamps to 0")
check(bad.rowSpacing == d.buffs.rowSpacing, "a spacing that is not a number takes the default")
check(bad.rows == 2, "rows round down to a whole number")
check(bad.columns == d.buffs.columns, "NaN columns take the default")
check(bad.growth == d.buffs.growth and bad.sort == d.buffs.sort, "unknown choices take the defaults")
check(bad.reverse == false, "a reverse switch that is not a boolean is off")
local missing = Model.Group({}, "debuffs")
check(missing.iconSize == d.debuffs.iconSize and missing.dispel == true, "a missing group takes every default")
local t = Model.Timer({ timer = { format = "fancy", position = "left", size = 2, outline = "HUGE", expiring = 99, font = 5 } })
check(t.format == d.timer.format and t.position == d.timer.position, "unknown timer choices take the defaults")
check(t.size == Model.LIMITS.timerSize.min and t.expiring == Model.LIMITS.expiring.max, "timer size and warning clamp")
check(t.outline == "OUTLINE" and t.font == (K.Tokens.Font("timer")), "a bad outline or font takes the inherited readability outline and current timer role")
K.Options.Write("Appearance", "worldText", false)
check(Model.Timer({}).outline == "NONE", "inherited timer outlines restore the original look when readability is off")
check(Model.Timer({ timer = { outline = "OUTLINE" } }).outline == "OUTLINE", "an explicit timer outline overrides readability")
K.Options.Write("Appearance", "worldText", true)
check(d.timer.font == "" and d.count.font == "", "the default timer and count fonts inherit the current kit")

-- Outline: the setting to SetFont flags.
check(Model.Flags("NONE") == "" and Model.Flags("OUTLINE") == "OUTLINE" and Model.Flags("THICKOUTLINE") == "THICKOUTLINE", "outline flags")

-- The preview's timer text, which follows the engine's default formatter: seconds up to 90, then
-- minutes, hours and days rounded up, and tenths of a second under 3 seconds in the decimal format.
local times = {
	{ 24, "short", "24s" },
	{ 90, "short", "90s" },
	{ 91, "short", "2m" },
	{ 480, "short", "8m" },
	{ 179, "short", "3m" },
	{ 5400, "short", "90m" },
	{ 5401, "short", "2h" },
	{ 200000, "short", "3d" },
	{ 125, "long", "2m 5s" },
	{ 3700, "long", "1h 1m" },
	{ 45, "long", "45s" },
	{ 2.46, "decimal", "2.4" },
	{ 24, "decimal", "24s" },
	{ 24, "none", "" },
}
for _, case in ipairs(times) do
	local text = K.Widgets.Duration.Format(case[1], case[2])
	check(text == case[3], case[2] .. " " .. case[1] .. " s reads " .. case[3] .. ", got " .. tostring(text))
end

-- The accent: the class colour, or the custom colour when the player picks one.
check(near(select(1, Model.AccentColor({ accent = { source = "custom", color = { r = 0.25, g = 0.5, b = 0.75 } } })), 0.25), "a custom accent uses its colour")
local cr, cg, cb = Model.AccentColor({ accent = { source = "class" } })
local ar, ag, ab = K.Theme.Accent()
check(near(cr, ar) and near(cg, ag) and near(cb, ab), "the class accent follows Theme.Accent")
local fr = Model.AccentColor({ accent = { source = "custom", color = { r = "red" } } })
check(near(fr, ar), "a broken custom colour falls back to the class accent")

print("auras model ok")
