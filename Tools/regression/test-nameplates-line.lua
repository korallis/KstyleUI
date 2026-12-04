-- test-nameplates-line.lua: Nameplates > Thin-line bars (lineBars, off by default; Birg's bundle turns it on). On, an enemy and a friendly plate under Medallions draw their health as the thin-line unit frames' 2-unit line (Widgets.UnitBar's "line" finish: no keyline, sheen, shade, top line or glass, the dark track under the fill), centred where the 9-unit bar's middle was, and their cast bar as a 2-unit line with no edge or glass and the spell under it; the name keeps the label face in capitals at 11 units, the level its Barlow; the target's ticks keep their 13-unit height; the plate's size, its stacking footprint and so its click area keep the full bar height; the preset stays Minimal, not Custom; and off again, every bar, edge and size comes back as it was.
local N = dofile("Tools/regression/nameplates_env.lua")

local function near(a, b, tolerance)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < (tolerance or 1e-6)
end

local function shown(region)
	return region ~= nil and region:IsShown()
end

local env, K, ns = N.New()
assert(K.HudStyle.Current() == "medallions", "the plates start under Medallions")
N.Add(env, "nameplate1", { name = "Bloodtalon Matriarch", level = 38, reaction = 2, canAttack = true })
N.Add(env, "nameplate2", { name = "Leduc", level = 60, reaction = 5, canAttack = false, isPlayer = true, class = "PALADIN" })
N.Target(env, "nameplate1")
env.RunTimers()
local enemy, friend = ns.Plates.Get("nameplate1"), ns.Plates.Get("nameplate2")
local Settings, Stacking = ns.Settings, ns.Stacking
assert(Settings.Get("lineBars") == false, "Thin-line bars is off by default")

local function Footprint(plate)
	local width, above, height, below = Stacking.Extent(plate)
	return width, above + height + below
end

-- A plate's regions hang from the game's base, so the harness keeps their measures secret, as the game does: read the
-- sizes the code set and the anchors it chose.
local function SetHeight(region)
	local last = N.Last(region, "SetSize")
	return last and last[2]
end

local function Snapshot(plate)
	local health, bar = plate.health, plate.castBar
	local w, h = plate:GetSize()
	local fw, fh = Footprint(plate)
	return {
		w = w, h = h, barW = plate.barW, barH = plate.barH, healthH = SetHeight(health), finish = health.finish,
		hard = health.under.edgeHard:IsShown(), cast = plate.castBarOpts.height, castEdge = bar.barEdge and bar.barEdge.hard:IsShown(),
		fw = fw, fh = fh, name = { plate.name:GetFont() }, level = { plate.levelText:GetFont() },
	}
end

local before = { enemy = Snapshot(enemy), friend = Snapshot(friend) }
for which, s in pairs(before) do
	assert(near(s.w, 120, 1) and near(s.h, 9, 1) and near(s.barH, 9, 1), which .. ": the default Medallions bar is 120 by 9, got " .. s.barW .. " by " .. s.barH)
	assert(s.finish == nil and s.hard, which .. ": the default bar keeps its finish and its edge")
	assert(near(s.cast, 6), which .. ": the default cast bar is 6 units, got " .. tostring(s.cast))
end
local tickH = SetHeight(enemy.brackets.sides[1])
assert(near(tickH, 13, 0.6), "the ticks start 13 units tall, got " .. tostring(tickH))

K.Options.Write("Nameplates", "lineBars", true)
env.RunTimers()
assert(#env._errors == 0, "the switch raised no error: " .. tostring(env._errors[1]))
assert(Settings.Get("preset") == "lumen", "Thin-line bars is not a preset value: the preset stays Minimal, got " .. tostring(Settings.Get("preset")))

local px = ns.Plate.Pixel(enemy)
for which, plate in pairs({ enemy = enemy, friend = friend }) do
	local was, health = before[which], plate.health
	assert(health.finish == "line", which .. ": the health bar wears the line finish")
	local h = SetHeight(health)
	assert(h >= px - 1e-6 and h <= K.Widgets.LINE_BAR + px + 1e-6, which .. ": the health line is 2 units on whole pixels, got " .. h)
	assert(near(plate.barH, h, 1e-6), which .. ": the plate lays out round the line")
	local under = health.under
	assert(not under.edgeSoft:IsShown() and not under.edgeHard:IsShown() and under.track:IsShown(), which .. ": no keyline, the dark track kept")
	assert(not health.cleanSheen:IsShown() and not health.cleanShade:IsShown() and not health.cleanLit:IsShown() and not health.glassOn, which .. ": no sheen, shade, top line or glass")
	local w, ph = plate:GetSize()
	assert(near(w, was.w) and near(ph, was.h), which .. ": the plate keeps its 120 by 9 band")
	local point, relative, relativePoint, x, y = health:GetPoint(1)
	assert(point == "LEFT" and relative == plate and relativePoint == "LEFT" and x == 0 and math.abs(y) <= px / 2 + 1e-6,
		which .. ": the line runs through the band's middle, on whole pixels: " .. tostring(point) .. " " .. tostring(y))
	local fw, fh = Footprint(plate)
	assert(near(fw, was.fw) and near(fh, was.fh), which .. ": the stacking footprint, and so the click area, keeps its size: " .. fh .. " for " .. was.fh)
	local bar = plate.castBar
	assert(near(plate.castBarOpts.height, K.Widgets.LINE_BAR), which .. ": the cast bar is a 2-unit line, got " .. tostring(plate.castBarOpts.height))
	assert(bar.lineOn and not (bar.barEdge and bar.barEdge.hard:IsShown()) and not shown(bar.keyline), which .. ": the cast line has no edge")
	assert(not shown(bar.lit) and not shown(bar.shade) and not bar.glassOn, which .. ": and no lit line, shade or glass")
	assert(shown(bar.background), which .. ": the cast line keeps its dark track")
	local name, level = { plate.name:GetFont() }, { plate.levelText:GetFont() }
	assert(name[1] == was.name[1] and near(name[2], was.name[2]) and name[3] == was.name[3], which .. ": the name keeps the label face, size and outline")
	assert(level[1] == was.level[1] and near(level[2], was.level[2]), which .. ": the level keeps its Barlow")
end
assert(near(enemy.name:GetFont() and select(2, enemy.name:GetFont()), 11, 0.6), "the name stays at 11 units, the line frames' small-name size")
assert(enemy.name:GetText() == "BLOODTALON MATRIARCH" or enemy.name:GetText():upper() == enemy.name:GetText(), "the name stays in capitals, got " .. tostring(enemy.name:GetText()))
assert(near(SetHeight(enemy.brackets.sides[1]), tickH, 1e-6), "the target's ticks keep their 13-unit height round the line")

-- A cast draws as the line, the spell under it.
N.Cast(env, "nameplate1", { name = "Terrifying Screech", text = "Terrifying Screech", texture = 135808, notInterruptible = false })
env.RunTimers()
assert(enemy.cast:IsShown(), "the cast shows")
local point, relative, relativePoint, _, y = enemy.castName:GetPoint(1)
assert(point == "TOPLEFT" and relative == enemy.castBar and relativePoint == "BOTTOMLEFT" and y < 0, "the spell's name stands under the cast line")
point, relative, relativePoint, _, y = enemy.cast:GetPoint(1)
assert(point == "TOPLEFT" and relative == enemy and relativePoint == "BOTTOMLEFT" and y < 0, "the cast hangs under the 9-unit band, where it stood under the bar")
assert(near(SetHeight(enemy.castBar), K.Widgets.LINE_BAR, 1), "the cast line is 2 units, got " .. tostring(SetHeight(enemy.castBar)))
assert(#env._errors == 0, "the cast raised no error: " .. tostring(env._errors[1]))

-- The timer goes under the line's right end, and the name stops short of it.
K.Options.Write("Nameplates", "cast.showTime", true)
env.RunTimers()
point, relative, relativePoint = enemy.castTime:GetPoint(1)
assert(point == "TOPRIGHT" and relative == enemy.castBar and relativePoint == "BOTTOMRIGHT", "the timer stands under the line's right end")
local right = { enemy.castName:GetPoint(2) }
assert(right[1] == "RIGHT" and right[2] == enemy.castTime and right[3] == "LEFT", "the name stops short of the timer")
-- Centred or right-aligned, the name keeps out of the timer's lane too: it spans the line's foot up to the timer, not the
-- whole bar, and keeps its alignment there.
for _, align in ipairs({ "RIGHT", "CENTER" }) do
	K.Options.Write("Nameplates", "cast.nameAlign", align)
	env.RunTimers()
	right = { enemy.castName:GetPoint(2) }
	assert(right[1] == "RIGHT" and right[2] == enemy.castTime and right[3] == "LEFT", align .. ": the name stops short of the timer, got " .. tostring(right[1]))
	local width = N.Last(enemy.castName, "SetWidth")
	assert(not (width and width[1] > 0), align .. ": the name takes no bar-wide width over the timer, got " .. tostring(width and width[1]))
	assert(enemy.castName:GetJustifyH() == align, align .. ": the name keeps its alignment")
end
K.Options.Write("Nameplates", "cast.nameAlign", "LEFT")
env.RunTimers()
assert(enemy.castName:GetNumPoints() == 2, "Left again: the name's two anchors")
-- No timer: a right-aligned name spans the whole line's foot again.
K.Options.Write("Nameplates", "cast.showTime", false)
K.Options.Write("Nameplates", "cast.nameAlign", "RIGHT")
env.RunTimers()
local wide = N.Last(enemy.castName, "SetWidth")
assert(enemy.castName:GetNumPoints() == 1 and wide and wide[1] > 0, "with no timer a right-aligned name spans the line")
K.Options.Write("Nameplates", "cast.nameAlign", "LEFT")
-- The spell's icon keeps the 6-unit bar's size, centred on the line.
K.Options.Write("Nameplates", "cast.showIcon", true)
env.RunTimers()
local side = N.Last(enemy.castIcon, "SetSize")
assert(side and near(side[1], ns.Settings.Get("cast.height") * ns.Settings.Get("cast.iconScale"), 0.6), "the icon keeps its size on a line, got " .. tostring(side and side[1]))
K.Options.Write("Nameplates", "cast.showIcon", false)
-- Spell names below the cast bar off: on a line the name still goes under it.
K.Options.Write("Nameplates", "cast.nameBelow", false)
env.RunTimers()
point, relative, relativePoint = enemy.castName:GetPoint(1)
assert(point == "TOPLEFT" and relative == enemy.castBar and relativePoint == "BOTTOMLEFT", "a line never holds the name inside it")
K.Options.Write("Nameplates", "cast.nameBelow", true)
K.Options.Write("Nameplates", "preset", "lumen")
env.RunTimers()

-- Off again: every bar, edge and size comes back.
K.Options.Write("Nameplates", "lineBars", false)
env.RunTimers()
for which, plate in pairs({ enemy = enemy, friend = friend }) do
	local now, was = Snapshot(plate), before[which]
	for _, field in ipairs({ "w", "h", "barW", "barH", "healthH", "cast", "fw", "fh" }) do
		assert(near(now[field], was[field]), which .. ": " .. field .. " is " .. tostring(was[field]) .. " again, got " .. tostring(now[field]))
	end
	assert(now.finish == nil and now.hard and now.castEdge == was.castEdge, which .. ": the bar's finish and the edges come back")
	assert(not plate.castBar.lineOn and shown(plate.castBar.lit) == shown(plate.castBar.shade), which .. ": the cast bar leaves the line")
end
assert(Settings.Get("preset") == "lumen", "the preset is still Minimal")
assert(#env._errors == 0, "switching back raised no error: " .. tostring(env._errors[1]))

print("ok nameplates line: 2-unit health and cast lines, full click footprint, fonts kept, and back")
