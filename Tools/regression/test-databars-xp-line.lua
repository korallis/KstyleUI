-- test-databars-xp-line.lua: DataBars > Experience bar > Thin line (xp.line, off by default, shown under Medallions; Birg's bundle turns it on). On, the Medallions experience bar drops its black frame and draws its fill and rested track as the thin-line frames' 2-unit line, with no edge, lit line or shade, through the middle of its place, which keeps its size, so the dock hung from it does not move; the segments, the fill's value and the caption stay. Off, the black frame and the inset bars come back as they were. An upright bar is never a line: it fills its whole place and the switch is greyed, keeping its choice for when the bar turns sideways again.
local D = dofile("Tools/regression/databars_env.lua")
local env, K, ns = D.New({ game = { level = 11, xp = 4000, xpMax = 10000, rested = 500 } })
local xp = ns.Bars.views.xp
local W = K.Widgets

local function Points(bar)
	local out = {}
	for i = 1, bar:GetNumPoints() do
		local point, relative, relativePoint, x, y = bar:GetPoint(i)
		out[#out + 1] = table.concat({ point, tostring(relative == xp.content), relativePoint, string.format("%.3f", x), string.format("%.3f", y) }, " ")
	end
	return table.concat(out, "|")
end

assert(K.Options.Default("DataBars", "xp.line") == false, "Thin line is off by default")
local before = { fill = Points(xp.fill), track = Points(xp.track), holder = { xp.holder:GetSize() }, value = xp.fill:GetValue() }
assert(xp.edge:IsShown() and not xp.fill.lineOn, "off, the Medallions strip keeps its black frame")

K.Options.Write("DataBars", "xp.line", true)
env.RunTimers()
assert(#env._errors == 0 and K.ErrorCount() == 0, "the switch raised no error: " .. tostring(env._errors[1]))
local px = W.Border(xp.holder)
for name, bar in pairs({ fill = xp.fill, track = xp.track }) do
	local h = bar:GetHeight()
	assert(h >= px - 1e-6 and h <= W.LINE_BAR + px + 1e-6, name .. ": a 2-unit line, got " .. tostring(h))
	assert(bar.lineOn and not (bar.lit and bar.lit:IsShown()) and not (bar.shade and bar.shade:IsShown()), name .. ": no lit line or shade")
	local point, relative = bar:GetPoint(1)
	assert(point == "LEFT" and relative == xp.content, name .. ": the line runs through the middle of the place")
end
assert(not xp.edge:IsShown() and not xp.track.barEdge.hard:IsShown(), "no black frame round the line")
assert(xp.fill:GetValue() == before.value, "the line shows the same experience")
local w, h = xp.holder:GetSize()
assert(w == before.holder[1] and h == before.holder[2], "the place keeps its size, so the dock hung from it stays")

K.Options.Write("DataBars", "xp.line", false)
env.RunTimers()
assert(Points(xp.fill) == before.fill and Points(xp.track) == before.track, "off, the inset bars are back: " .. Points(xp.fill))
assert(xp.edge:IsShown() and not xp.fill.lineOn and not xp.track.lineOn, "and the black frame")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))

local function lineDisabled()
	local row = K.Options.Row("DataBars", "xp.line")
	return row.disableWhen ~= nil and row.disableWhen(ns.Settings()) == true
end
K.Options.Write("DataBars", "xp.line", true)
K.Options.Write("DataBars", "xp.orientation", "VERTICAL")
env.RunTimers()
for name, bar in pairs({ fill = xp.fill, track = xp.track }) do
	local point, relative = bar:GetPoint(1)
	assert(point == "TOPLEFT" and relative == xp.content, name .. ": an upright bar fills its whole place, got " .. tostring(point))
	assert(not bar.lineOn, name .. ": an upright bar is no line")
end
assert(xp.edge:IsShown(), "an upright bar keeps its black frame")
assert(lineDisabled(), "Thin line is greyed while the bar stands upright")
assert(K.Options.Read("DataBars", "xp.line") == true, "the saved choice stays for the way back")
K.Options.Write("DataBars", "xp.orientation", "HORIZONTAL")
env.RunTimers()
local point = xp.fill:GetPoint(1)
assert(point == "LEFT" and xp.fill.lineOn and not xp.edge:IsShown(), "sideways again, the line comes back")
assert(not lineDisabled(), "and Thin line works again")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("ok databars xp line: a 2-unit experience line in its place, and back")
