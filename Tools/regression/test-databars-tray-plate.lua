-- test-databars-tray-plate.lua: the bare dock's centre readouts under the Medallions cooldown tray (DC-20261207-9). Before the tray stands the clock wears the black scrim and no plate is built. While Setup.Layouts says the tray stands (TrayChanged), one forged plate (Plate.lua: trayPlate in three BACKGROUND pieces on the strip's frame, the right end mirrored) runs from the first centre readout to the last, 3 units out, with pointed ends half its height wide. It fills the band the dock gives its readouts: its top on the experience line's foot and its foot on the clock's, rounded up to a whole pixel so it draws on the pixel grid. The centre readouts drop their scrims, every side readout keeps its own, the plate clears the side readouts and the caption, also with near-equal sides on lines just wide enough for the clock (review finding 2), and every piece draws on first show. A second centre readout shares the one plate, and a Spacer alone in the centre stands on none. A clock that the widened caption pushed out comes back wearing the plate when the caption hides, with no full repaint (review finding 3). With the tray gone the plate hides and the scrims come back, the caption's relayout writes neither, and a full repaint leaves the hidden plate alone, neither marking the centre run nor asking for the plate. A run that changed while the tray was gone draws when it stands again, and in combat the plate comes and goes with the tray at once. The plated dock and Frames draw no tray plate, the plated dock, a Data bar switched off and a stopped strip do no work on TrayChanged, and outside combat neither does the second strip.
local D = dofile("Tools/regression/databars_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local W = D.W

local env, K, ns, game = D.New({ width = 1920, height = 1080, size = "auto", setup = D.Menus })
local Layouts, Widgets = K.Setup.Layouts, K.Widgets
local EPS = 0.05
local function settle() env.RunTimers() W.Settle(env) end
local function near(a, b, what)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6, what .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end

-- The plate's pieces on the strip's frame, how many show, and whether a text's scrim shows (a slice still pending says so itself).
local function Plates(owner)
	local found = {}
	for _, region in ipairs({ owner:GetRegions() }) do
		local texture = region.GetTexture and region:GetTexture()
		if type(texture) == "string" and texture:find("Tray\\Plate", 1, true) then found[#found + 1] = region end
	end
	return found
end
local function Worn(owner)
	local shown = 0
	for _, piece in ipairs(Plates(owner)) do if piece:IsShown() then shown = shown + 1 end end
	return shown
end
local function Scrim(text)
	local slice = text.inkScrim
	if not slice then return false end
	if slice.pending then return slice.shown == true end
	return slice[1] ~= nil and slice[1]:IsShown()
end
-- A region's left, top, right and bottom in screen pixels, y down, so regions on different frames compare.
local function Px(region)
	local x, y, w, h = Scene.Rect(env, region)
	return x, y, x + w, y + h
end

settle()
K.Options.Write("HudStyle", "style", "medallions")
K.Options.Write("DataBars", "strip.plates", false)
settle()
local view, xp = ns.Strip.view, ns.Bars.views.xp
local frame, items = view.frame, view.items
local time = items.time
assert(view.bareDock and time.button:IsShown(), "the bare dock shows its clock")
local sides = {}
for id, item in pairs(items) do
	if id ~= "time" and item.button:IsShown() then sides[#sides + 1] = id end
end
table.sort(sides)
assert(#sides >= 2, "the default dock shows side readouts too, got " .. #sides)

-- Before the tray: the scrim, and no plate built.
assert(Layouts.TrayFramed() == false, "no tray stands yet")
assert(Scrim(time.value), "without the tray the bare clock wears its scrim")
assert(#Plates(frame) == 0, "without the tray no plate is built")

-- The plate's top on the experience line's foot; every readout off the run keeps its scrim and clears the plate, as
-- does the caption; the run's own scrims are off.
local function Clears(where, run)
	local pieces = Plates(frame)
	assert(Worn(frame) == 3, where .. ": the plate shows")
	local pl, pt = Px(pieces[1])
	local _, _, rr = Px(pieces[3])
	local _, _, _, line = Px(view.slab.holder)
	assert(math.abs(pt - line) < EPS, where .. ": the plate's top is the experience line's foot " .. line .. ", got " .. pt)
	for _, item in pairs(items) do
		if item.button:IsShown() then
			local onRun = run[item.id] == true
			assert(Scrim(item.value) == (not onRun and not item.bare), where .. ": " .. item.id .. (onRun and " on the plate drops its scrim" or " keeps its scrim"))
			if not onRun then
				local l, _, r = Px(item.button)
				assert(r <= pl + EPS or l >= rr - EPS, where .. ": " .. item.id .. " (" .. l .. ", " .. r .. ") clears the plate (" .. pl .. ", " .. rr .. ")")
			end
		end
	end
	if xp.text:IsVisible() then
		local cl, _, cr = Px(xp.text)
		assert(cr <= pl + EPS or cl >= rr - EPS, where .. ": the caption clears the plate")
	end
end

-- The plate under the centre run from first to last: its pieces, its ends and its foot, then Clears.
local function Check(where, first, last, run)
	local pieces = Plates(frame)
	assert(#pieces == 3 and Worn(frame) == 3, where .. ": one plate of three pieces shows, got " .. #pieces .. " built and " .. Worn(frame) .. " shown")
	for i, piece in ipairs(pieces) do
		assert(piece:GetDrawLayer() == "BACKGROUND", where .. ": plate piece " .. i .. " draws behind the readouts")
		assert(piece:GetTexture() == (K.Tokens.Texture("trayPlate")), where .. ": plate piece " .. i .. " is the trayPlate art")
		assert(piece:IsRectValid(), where .. ": plate piece " .. i .. " draws on first show")
	end
	local left, middle, right = pieces[1], pieces[2], pieces[3]
	local a1, a2 = left:GetTexCoord()
	local m1, m2 = middle:GetTexCoord()
	local r1, r2 = right:GetTexCoord()
	assert(a1 == 0 and a2 == 0.5 and m1 == 0.75 and m2 == 1 and r1 == 0.5 and r2 == 0, where .. ": the left end draws the art's point, the middle its stretch and the right end the point mirrored")
	local pad = Widgets.Snap(frame, 3)
	near(left:GetRight(), first.button:GetLeft() - pad, where .. ": the plate starts 3 left of the first centre readout")
	near(right:GetLeft(), last.button:GetRight() + pad, where .. ": the plate ends 3 right of the last centre readout")
	near(middle:GetLeft(), left:GetRight(), where .. ": the middle starts where the left end stops")
	near(middle:GetRight(), right:GetLeft(), where .. ": the middle stops where the right end starts")
	local step, foot, clock = K.Scale.Pixel(1) / Widgets.ScaleFactor(frame), middle:GetBottom(), time.value:GetBottom()
	assert(foot >= clock - 1e-6 and foot < clock + step, where .. ": the plate's foot is the clock's, rounded up to a whole pixel, got " .. foot .. " for " .. clock)
	local rise = (foot - first.button:GetTop()) / step
	assert(math.abs(rise - math.floor(rise + 0.5)) < 1e-3, where .. ": the plate's foot is on a whole pixel, " .. rise .. " pixels from the readout's top")
	near(left:GetWidth(), Widgets.Snap(frame, (middle:GetTop() - middle:GetBottom()) / 2), where .. ": each pointed end is half the plate's height")
	Clears(where, run)
end

-- The tray stands: one plate under the clock, the side readouts keep their scrims.
Layouts.SetTrayFramed(true)
settle()
Check("under the tray", time, time, { time = true })

-- A second centre readout shares the one plate.
local function Zone(id, zone)
	local list, was = {}, nil
	for _, entry in ipairs(ns.Settings().strip.dockModules) do
		if entry.id == id then was = entry.zone end
		list[#list + 1] = { id = entry.id, shown = entry.shown, zone = entry.id == id and zone or entry.zone }
	end
	K.Options.Write("DataBars", "strip.dockModules", list)
	settle()
	return was
end
local gold = items.gold
local goldZone = Zone("gold", "centre")
assert(goldZone == "right", "gold starts on the right, got " .. tostring(goldZone))
assert(time.button:IsShown() and gold.button:IsShown(), "the clock and gold both fit the centre")
local first, last = time, gold
if gold.button:GetLeft() < time.button:GetLeft() then first, last = gold, time end
Check("two centre readouts", first, last, { time = true, gold = true })
Zone("gold", goldZone)
assert(Scrim(gold.value), "gold back on its side keeps its scrim")

-- Round 2: a Spacer alone in the centre adds room and nothing else, so no plate stands behind it.
local function Shown(map)
	local list = {}
	for _, entry in ipairs(ns.Settings().strip.dockModules) do
		local zone = map[entry.id]
		list[#list + 1] = { id = entry.id, shown = zone ~= nil, zone = zone or entry.zone }
	end
	K.Options.Write("DataBars", "strip.dockModules", list)
	settle()
end
local defaults = {}
for _, entry in ipairs(ns.Settings().strip.dockModules) do
	if entry.shown then defaults[entry.id] = entry.zone end
end
Shown({ fps = "left", spacer = "centre", gold = "right" })
assert(items.spacer and items.spacer.button:IsShown() and not time.button:IsShown(), "the Spacer alone holds the centre")
assert(Worn(frame) == 0, "a Spacer alone in the centre stands on no plate")
Shown(defaults)
Check("the default readouts again", time, time, { time = true })

-- Review round 9: a run that changed while the tray was gone (gold into the centre) is laid while the plate shows
-- again, so every piece draws (Draw on first show).
Layouts.SetTrayFramed(false)
settle()
Zone("gold", "centre")
Layouts.SetTrayFramed(true)
settle()
Check("standing again over a run that changed while the tray was gone", first, last, { time = true, gold = true })
Zone("gold", goldZone)
Check("gold back on its side", time, time, { time = true })

-- The tray gone: the plate hides and the scrims are back; standing again, the same pieces show.
Layouts.SetTrayFramed(false)
settle()
assert(Worn(frame) == 0 and Scrim(time.value), "the tray gone, the plate hides and the clock's scrim comes back")

-- Review round 8: with the tray gone, the caption's own relayout (CaptionMoved) does no backing work, no plate write
-- and no scrim call, as before this change; the strip paints the scrims. With the tray standing the same relayout lays
-- the backing, which proves the counters record, and leaves the plate's anchors alone while its run is unchanged.
local function Count(run)
	local counts, saved = { plate = 0, scrims = 0, painted = 0, wears = 0 }, {}
	for _, piece in ipairs(Plates(frame)) do
		for _, method in ipairs({ "SetShown", "Show", "Hide", "SetPoint", "ClearAllPoints", "SetWidth" }) do
			local original = piece[method]
			saved[#saved + 1] = { piece, method, rawget(piece, method) }
			piece[method] = function(...)
				counts.plate = counts.plate + 1
				return original(...)
			end
		end
	end
	-- Only the readouts' scrims count: the experience bar scrims its own caption as its text changes.
	local readouts = {}
	for _, item in pairs(items) do readouts[item.label], readouts[item.value] = true, true end
	local TextScrim, Paint = Widgets.TextScrim, ns.Strip.Paint
	Widgets.TextScrim = function(text, ...)
		if readouts[text] then counts.scrims = counts.scrims + 1 end
		return TextScrim(text, ...)
	end
	ns.Strip.Paint = function(...)
		counts.painted = counts.painted + 1
		return Paint(...)
	end
	-- Whether the centre run was marked (MarkCentre), told by a marker it would replace.
	local Wear, marker, centre = ns.Plate.Wear, {}, view.centreFirst
	ns.Plate.Wear = function(...)
		counts.wears = counts.wears + 1
		return Wear(...)
	end
	view.centreFirst = marker
	run()
	counts.marked = view.centreFirst ~= marker
	if not counts.marked then view.centreFirst = centre end
	Widgets.TextScrim, ns.Strip.Paint, ns.Plate.Wear = TextScrim, Paint, Wear
	for _, entry in ipairs(saved) do entry[1][entry[2]] = entry[3] end
	return counts
end
local function Relayout()
	return Count(function()
		game.rested = 45000
		env.FireEvent("UPDATE_EXHAUSTION")
		settle()
		game.rested = 0
		env.FireEvent("UPDATE_EXHAUSTION")
		settle()
	end)
end
local off = Relayout()
assert(off.painted == 0 and off.plate == 0 and off.scrims == 0, string.format("the tray gone, a caption relayout writes no plate and no scrim, got %d plate writes and %d scrim calls (%d paints)", off.plate, off.scrims, off.painted))
assert(off.wears == 0 and not off.marked, "the tray gone, a caption relayout neither marks the centre run nor asks for the plate, got " .. off.wears .. " plate calls")
local repaint = Count(function()
	ns.Strip.Refresh()
	settle()
end)
assert(repaint.painted > 0 and repaint.plate == 0, "the tray gone, a full repaint leaves the hidden plate alone, got " .. repaint.plate .. " plate writes (" .. repaint.painted .. " paints)")
assert(repaint.wears == 0 and not repaint.marked, "the tray gone, a full repaint neither marks the centre run nor asks for the plate, got " .. repaint.wears .. " plate calls")
Layouts.SetTrayFramed(true)
settle()
assert(Worn(frame) == 3 and #Plates(frame) == 3, "standing again, the same three pieces show")
local on = Relayout()
assert(on.painted == 0 and on.scrims > 0, "standing, the caption relayout lays the backing, got " .. on.scrims .. " scrim calls (" .. on.painted .. " paints)")
assert(on.plate == 0, "standing, a caption relayout that leaves the clock in place writes no plate anchor, got " .. on.plate)
assert(on.wears > 0 and on.marked, "standing, the caption relayout marks the centre run and asks for the plate (the positive control)")
Check("after the caption relayouts", time, time, { time = true })

-- Review round 9: switched off in combat, the plate goes at once and the clock's scrim is back, as the tray itself
-- goes; switched on in combat, the plate shows at once. After combat it still draws in place.
env.SetCombat(true)
Layouts.SetTrayFramed(false)
settle()
assert(Worn(frame) == 0 and Scrim(time.value), "the tray gone in combat, the plate hides and the clock's scrim is back at once")
Layouts.SetTrayFramed(true)
settle()
assert(Worn(frame) == 3 and not Scrim(time.value), "standing again in combat, the clock is on its plate at once")
env.SetCombat(false)
settle()
Check("after combat", time, time, { time = true })

-- Review finding 3: a clock pushed out by the widened caption comes back wearing the plate when the caption hides,
-- through the caption's own relayout (CaptionMoved), with no full repaint.
local width = K.Layout.Get("databars.xp").width
assert(K.Layout.Update("databars.xp", { width = 180 }))
settle()
game.rested = 45000
env.FireEvent("UPDATE_EXHAUSTION")
settle()
assert(not time.button:IsShown() and Worn(frame) == 0, "the widened caption pushes the clock out, and the plate with it")
local Paint, painted = ns.Strip.Paint, 0
ns.Strip.Paint = function(...)
	painted = painted + 1
	return Paint(...)
end
game.xpDisabled = true
env.FireEvent("DISABLE_XP_GAIN")
settle()
ns.Strip.Paint = Paint
assert(not xp.text:IsVisible() and time.button:IsShown(), "experience gain off: the caption hides and the clock comes back")
assert(painted == 0, "the clock came back through the caption's relayout alone, painted " .. painted .. " times")
Check("back from the caption", time, time, { time = true })

-- Review finding 2: the centre zone keeps room for the plate's ends, so the plate never meets a side readout. With the
-- caption hidden and one readout on each side the sides are near equal, and the sweep crosses the widths where the
-- clock just fits; without that room the plate overlapped a side readout at some of them.
local modules, fontSize = {}, ns.Settings().xp.fontSize
for _, entry in ipairs(ns.Settings().strip.dockModules) do modules[#modules + 1] = { id = entry.id, shown = entry.shown, zone = entry.zone } end
local single = {}
for _, entry in ipairs(modules) do
	local zone = ({ fps = "left", time = "centre", latency = "right" })[entry.id]
	single[#single + 1] = { id = entry.id, shown = zone ~= nil, zone = zone or entry.zone }
end
K.Options.Write("DataBars", "strip.dockModules", single)
K.Options.Write("DataBars", "xp.fontSize", 14)
local fits = 0
for span = 240, 100, -1 do
	assert(K.Layout.Update("databars.xp", { width = span }))
	settle()
	if time.button:IsShown() then
		fits = fits + 1
		Clears(span .. " units, one readout each side", { time = true })
	end
end
assert(fits > 0 and fits < 141, "the sweep crosses the clock's fit, fitting at " .. fits .. " of 141 widths")
K.Options.Write("DataBars", "xp.fontSize", fontSize)
K.Options.Write("DataBars", "strip.dockModules", modules)
game.xpDisabled = false
env.FireEvent("ENABLE_XP_GAIN")
game.rested = 0
env.FireEvent("UPDATE_EXHAUSTION")
assert(K.Layout.Update("databars.xp", { width = width }))
settle()
Check("full width again", time, time, { time = true })

-- The plated dock and Frames have no bare dock, so no tray plate.
K.Options.Write("DataBars", "strip.plates", true)
settle()
assert(not view.bareDock and Worn(frame) == 0, "the plated dock draws no tray plate")
painted = 0
ns.Strip.Paint = function(...)
	painted = painted + 1
	return Paint(...)
end
Layouts.SetTrayFramed(false)
settle()
Layouts.SetTrayFramed(true)
settle()
ns.Strip.Paint = Paint
assert(painted == 0, "the plated dock, which cannot wear the plate, paints nothing on TrayChanged, painted " .. painted .. " times")
-- Round 3: a bare dock switched off (Data bar off) with the second strip on paints nothing on TrayChanged either.
K.Options.Write("DataBars", "strip.plates", false)
K.Options.Write("DataBars", "strip.second", true)
settle()
assert(view.bareDock and Worn(frame) == 3, "bare again with the second strip, the plate is back")
-- Round 4: with the second strip on, a TrayChanged repaints only the bare dock, which wears the plate.
local main, second = 0, 0
ns.Strip.Paint = function(painting, ...)
	if painting == view then main = main + 1 else second = second + 1 end
	return Paint(painting, ...)
end
Layouts.SetTrayFramed(false)
settle()
assert(Worn(frame) == 0, "the tray gone, the dock's plate hides")
Layouts.SetTrayFramed(true)
settle()
ns.Strip.Paint = Paint
assert(Worn(frame) == 3 and main > 0 and second == 0, "a TrayChanged repaints the bare dock and not the second strip, got " .. main .. " and " .. second)
K.Options.Write("DataBars", "strip.enabled", false)
settle()
painted = 0
ns.Strip.Paint = function(...)
	painted = painted + 1
	return Paint(...)
end
Layouts.SetTrayFramed(false)
settle()
Layouts.SetTrayFramed(true)
settle()
ns.Strip.Paint = Paint
assert(painted == 0, "with the Data bar off, a TrayChanged paints neither strip, painted " .. painted .. " times")
K.Options.Write("DataBars", "strip.enabled", true)
K.Options.Write("DataBars", "strip.second", false)
K.Options.Write("DataBars", "strip.plates", true)
settle()
K.Options.Write("DataBars", "strip.plates", false)
settle()
assert(Worn(frame) == 3, "bare again, the plate is back")
K.Options.Write("HudStyle", "style", "frames")
settle()
assert(Worn(frame) == 0, "under Frames no tray plate draws")
K.Options.Write("HudStyle", "style", "medallions")
settle()
assert(Worn(frame) == 3, "back under Medallions the plate is back")

-- Stopped, the strip does no work on TrayChanged.
K.Modules.Disable("DataBars")
settle()
painted = 0
ns.Strip.Paint = function(...)
	painted = painted + 1
	return Paint(...)
end
Layouts.SetTrayFramed(false)
settle()
Layouts.SetTrayFramed(true)
settle()
ns.Strip.Paint = Paint
assert(painted == 0, "a stopped strip paints nothing on TrayChanged, painted " .. painted .. " times")

assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("databars tray plate: one forged plate under the bare dock's centre readouts while the tray stands, in the band under the line, and scrims otherwise")
