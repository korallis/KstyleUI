-- test-meters-line.lua: Meters > Thin-line bars (lineBars, off by default, greyed while nameplate-style rows are off; Birg's bundle turns it on). On, every nameplate-style meter row (the live damage meter and a threat card, which share the row code with the breakdowns) draws its bar as the thin-line unit frames' 2-unit line: no edge, keyline, lit top line, shade or glass, the dark track under the fill; the name and the amount keep their faces and sizes above the line, the row shrinks to the text and the line with Birg's 22-unit rows, and threat rows still pass clicks to the world; the swing timer, attached (the default and Birg's) or not, draws a 2-unit line at the foot of its place with no inner edge and the time above its right end. Off, or with nameplate-style rows off, every row and the swing bar come back as before, the swing bar with its inner edge and the time inside it. Meters > Bare card (Birg's) drops the damage and threat cards' glass for the bare card's feathered backing, the rows unchanged, and gives the glass back off.
local M = dofile("Tools/regression/meters_env.lua")

local function near(a, b, tolerance)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < (tolerance or 0.01)
end

local function shown(region)
	return region ~= nil and region:IsShown()
end

local function Session(sources, maxAmount, total)
	return { combatSources = sources, maxAmount = maxAmount, totalAmount = total, durationSeconds = 30 }
end

local function Source(name, class, total, perSecond)
	return {
		name = name, classFilename = class, totalAmount = total, amountPerSecond = perSecond,
		sourceDisplayType = 1, isLocalPlayer = false, deathRecapID = 0, deathTimeSeconds = 0,
	}
end

local env, K, ns = M.New()
env._session = Session({ Source("Kragar", "WARRIOR", 2840, 28.4), Source("Tester", "HUNTER", 2160, 21.6) }, 2840, 5000)
M.Enable(env, K)
K.Layout.Update("meters.damage", { height = 208 })
env.RunTimers()
assert(K.Options.Default("Meters", "lineBars") == false and ns.Get("lineBars") == false, "Thin-line bars is off by default")
local schemaRow
for _, each in ipairs(ns.schema) do
	if each.key == "lineBars" then schemaRow = each end
end
assert(schemaRow and schemaRow.type == "toggle" and schemaRow.disableWhen({ nameplateRows = false }) and not schemaRow.disableWhen({ nameplateRows = true }),
	"Thin-line bars has its row, greyed while nameplate-style rows are off")

local damage = ns.Damage.list
assert(damage.panel:IsShown() and damage.rows[1] and damage.rows[1].frame:IsShown(), "the damage meter shows its rows")
local threat = ns.BarList.New(K.Scale.Root(), "threat", { width = 218, height = 128, columns = function() return { value = true, percent = true } end })
threat:SetRow(1, "Kragar", "WARRIOR", "friendly", 80, 100, "80", "80%")
threat:SetRow(2, "Tester", "HUNTER", "friendly", 40, 100, "40", "40%")
local LISTS = { damage = damage, threat = threat }

local function Fonts(row)
	return { { row.name:GetFont() }, { row.value:GetFont() } }
end

local function SameFonts(a, b)
	for i = 1, 2 do
		if a[i][1] ~= b[i][1] or not near(a[i][2], b[i][2]) or a[i][3] ~= b[i][3] then
			return false
		end
	end
	return true
end

local function Restyle()
	threat:Restyle()
	env.RunTimers()
end

local before = {}
for which, list in pairs(LISTS) do
	local row = list.rows[1]
	assert(near(row.bar:GetHeight(), K.Widgets.Snap(row.bar, K.Tokens.Size("barHeight"))), which .. ": the default row bar is the 12-unit barHeight")
	assert(row.bar.barEdge.hard:IsShown() and row.bar.backgroundName == "slotWell" and not row.bar.lineOn, which .. ": the default bar keeps its edge over the well")
	before[which] = { rowHeight = list.rowHeight, fonts = Fonts(row) }
	assert(list.rowHeight >= 27 - 0.01, which .. ": the default row is at least 27 units, got " .. tostring(list.rowHeight))
end

M.Write(env, K, "lineBars", true)
Restyle()
assert(#env._errors == 0, "the switch raised no error: " .. tostring(env._errors[1]))
local px = K.Scale.Pixel(1) / K.Widgets.ScaleFactor(damage.panel)
for which, list in pairs(LISTS) do
	assert(list.line, which .. ": the list draws lines")
	for i = 1, 2 do
		local row = list.rows[i]
		local bar = row.bar
		local h = bar:GetHeight()
		assert(h >= px - 1e-6 and h <= K.Widgets.LINE_BAR + px + 1e-6, which .. " row " .. i .. ": the bar is a 2-unit line, got " .. tostring(h))
		assert(bar.lineOn and not bar.barEdge.hard:IsShown() and not bar.barEdge.soft:IsShown() and not shown(bar.keyline), which .. ": the line has no edge or keyline")
		assert(not shown(bar.lit) and not shown(bar.shade) and not bar.glassOn, which .. ": and no lit line, shade or glass")
		assert(shown(bar.background) and bar.backgroundName == "barTrack", which .. ": the dark track stays under the fill")
		assert(select(1, row.name:GetPoint(1)) == "TOPLEFT" and select(1, bar:GetPoint(1)) == "BOTTOMLEFT", which .. ": the name stands above the line")
		assert(row.name:GetHeight() + h <= list.rowHeight + 1e-6, which .. ": the name's box ends above the line")
	end
	assert(SameFonts(Fonts(list.rows[1]), before[which].fonts), which .. ": the name and amount keep their faces and sizes")
	assert(list.rowHeight < before[which].rowHeight, which .. ": the row shrinks to its text and line, " .. list.rowHeight .. " from " .. before[which].rowHeight)
	local _, nameSize = list.rows[1].name:GetFont()
	assert(list.rowHeight >= nameSize + 4 - 0.01, which .. ": the row still holds the name and the line")
end
assert(not threat.rows[1].frame:IsMouseEnabled(), "threat rows keep passing clicks to the world")

-- Birg's 22-unit rows: the row is 22 units, the name over its line.
M.Write(env, K, "damage.rowHeight", 22)
env.RunTimers()
assert(near(damage.rowHeight, 22, 0.6), "Birg's damage rows are 22 units with the line, got " .. tostring(damage.rowHeight))

-- The swing timer: a 2-unit line at the foot of its place, the time above its right end, attached (the default, and
-- Birg's) or not.
local swing = ns.Swing
local main = swing.bars[M.SWING.MainHand]
M.Write(env, K, "swing.time", true)
env.SetTime(100)
env.FireEvent("PLAYER_SWING", 2.6, M.SWING.MainHand)
M.Tick(env)
for _, attached in ipairs({ true, false }) do
	local how = attached and "attached" or "not attached"
	M.Write(env, K, "swing.attached", attached)
	env.SetTime(attached and 103 or 106)
	env.FireEvent("PLAYER_SWING", 2.6, M.SWING.MainHand)
	M.Tick(env)
	assert(main:IsShown() and main.time:IsShown(), how .. ": the swing bar shows its time")
	local h = main:GetHeight()
	assert(h >= px - 1e-6 and h <= K.Widgets.LINE_BAR + px + 1e-6, how .. ": the swing bar is a 2-unit line, got " .. tostring(h))
	local point, relative, _, _, y = main:GetPoint(1)
	local foot = point == "BOTTOMLEFT" and near(y, 0) or point == "TOPLEFT" and near(-y + h, swing.content:GetHeight(), px + 1e-6)
	assert(relative == swing.content and foot, how .. ": the line runs along the foot of its place, " .. tostring(point) .. " " .. tostring(y))
	local relativePoint
	point, relative, relativePoint = main.time:GetPoint(1)
	assert(point == "BOTTOMRIGHT" and relative == main and relativePoint == "TOPRIGHT", how .. ": the time stands above the line's right end")
	assert(main.lineOn and not main.barEdge.hard:IsShown() and not shown(main.lit), how .. ": the swing line has no edge or lit line")
	assert(swing.content:GetHeight() > h, how .. ": the place keeps its height")
end
M.Write(env, K, "swing.attached", true)

-- Off: every row and the swing bar come back.
local function Back(what)
	for which, list in pairs(LISTS) do
		local row = list.rows[1]
		assert(not list.line and not row.bar.lineOn, what .. ", " .. which .. ": the list leaves the line")
		assert(near(row.bar:GetHeight(), K.Widgets.Snap(row.bar, K.Tokens.Size("barHeight"))), what .. ", " .. which .. ": the 12-unit bar is back")
		assert(row.bar.barEdge.hard:IsShown() and row.bar.backgroundName == "slotWell", what .. ", " .. which .. ": the edge and the well are back")
	end
	assert(not main.lineOn and main.barEdge.hard:IsShown(), what .. ": the swing bar's edge is back")
	local point = main.time:GetPoint(1)
	assert(point == "TOPRIGHT", what .. ": the time is inside the attached swing bar again")
	assert(main.innerEdgeOn, what .. ": the attached bar's inner edge is back")
end
M.Write(env, K, "damage.rowHeight", K.Options.Default("Meters", "damage.rowHeight"))
M.Write(env, K, "lineBars", false)
Restyle()
M.Tick(env)
Back("off")
assert(near(damage.rowHeight, before.damage.rowHeight) and near(threat.rowHeight, before.threat.rowHeight), "the rows are their old height again")

-- Thin-line bars on, nameplate-style rows off: the old rows stand, as the greyed row says.
M.Write(env, K, "lineBars", true)
M.Write(env, K, "nameplateRows", false)
Restyle()
M.Tick(env)
for which, list in pairs(LISTS) do
	assert(not list.line and not list.rows[1].bar.lineOn, which .. ": no line without nameplate-style rows")
end
assert(not main.lineOn and main:GetHeight() > K.Widgets.LINE_BAR + px, "the swing bar leaves the line without nameplate-style rows")
assert(main.innerEdgeOn and main.time:GetPoint(1) == "TOPRIGHT", "its inner edge is back and the time sits inside it again")
M.Write(env, K, "nameplateRows", true)
M.Write(env, K, "lineBars", false)
Restyle()
M.Tick(env)
Back("again")
-- Bare card (Birg's): the damage and threat cards drop their glass for the bare card's feathered backing, rows unchanged.
assert(K.Options.Default("Meters", "bareCard") == false, "Bare card is off by default")
for which, list in pairs(LISTS) do
	assert(list.panel.chrome.visible and not list.panel.bareOn, which .. ": the card starts with its glass")
end
M.Write(env, K, "bareCard", true)
Restyle()
for which, list in pairs(LISTS) do
	assert(not list.panel.chrome.visible and list.panel.bareOn and list.panel.bareScrim[1]:IsShown(), which .. ": Bare card: no glass, the soft backing")
	assert(list.rows[1].frame:IsShown(), which .. ": the rows still show")
end
M.Write(env, K, "bareCard", false)
Restyle()
for which, list in pairs(LISTS) do
	assert(list.panel.chrome.visible and not list.panel.bareScrim[1]:IsShown(), which .. ": off, the glass is back")
end
assert(#env._errors == 0, "no error: " .. tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "no addon error")
print("ok meters line: 2-unit rows and swing line, fonts kept, and back")
