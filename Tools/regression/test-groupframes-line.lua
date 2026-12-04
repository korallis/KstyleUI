-- test-groupframes-line.lua: Thin-line party frames (Birg's party rows): the medallion disc and the name in capitals in the label face over a 2-unit health line, a thin power line, prediction on and beside the line with secrets passed through, a round threat halo, dead and offline rows, a switch that waits for combat to end and never resizes the secure buttons, raid and Frames rows untouched, and switching off giving the slab row back exactly.
local G = dofile("Tools/regression/group_env.lua")
local W = dofile("Tools/regression/widget_env.lua")

local EPS = 1e-6
local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end
local function near(got, want, what)
	assert(type(got) == "number" and math.abs(got - want) < 1e-3, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local function Copy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = Copy(v) end
	return out
end

local function Same(a, b, path)
	if type(a) ~= "table" or type(b) ~= "table" or a.GetObjectType then
		if type(a) == "number" and type(b) == "number" then
			assert(math.abs(a - b) < EPS, path .. ": " .. a .. " became " .. b)
		else
			assert(a == b, path .. ": " .. tostring(a) .. " became " .. tostring(b))
		end
		return
	end
	for k, v in pairs(a) do Same(v, b[k], path .. "." .. tostring(k)) end
	for k in pairs(b) do assert(a[k] ~= nil, path .. "." .. tostring(k) .. " is new") end
end

local function Points(region)
	local out = {}
	for i = 1, region:GetNumPoints() do out[i] = { region:GetPoint(i) } end
	return out
end

local MEMBERS = {
	{ name = "Thessaly", class = "PALADIN", role = "TANK", health = 92, maxHealth = 100, incoming = 6, absorb = 9, healAbsorb = 4 },
	{ name = "Brannoc", class = "HUNTER", role = "DAMAGER", health = 64, maxHealth = 100 },
	{ name = "Ilyra", class = "PRIEST", role = "HEALER", health = 100, maxHealth = 100 },
	{ name = "Dunmar", class = "WARRIOR", role = "DAMAGER", health = 38, maxHealth = 100 },
}

local function Party(ns)
	local out = {}
	ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" then out[#out + 1] = f end end)
	table.sort(out, function(a, b) return a.unit < b.unit end)
	assert(#out >= 4, "the party shows its members")
	return out
end

local function ByUnit(ns, unit)
	local found
	ns.Unit.ForEach(function(f) if f.unit == unit and f.kind == "party" then found = f end end)
	return assert(found, unit .. " has a row")
end

local env, K, ns = G.New()
G.SetRoster(env, "party", Copy(MEMBERS))
assert(K.Modules.Enable("GroupFrames"))
env.RunTimers()
local Settings, Line = ns.Settings, ns.Line
assert(Line, "Line.lua loads")
eq(Settings.current.party.line, false, "Thin-line party frames start off")

-- The slab row, to compare against after leaving the line form.
local slab, sizes = {}, {}
for _, f in ipairs(Party(ns)) do
	assert(ns.Medallions.Active() and f.parts.portrait, "Medallions draws a disc on the party row")
	assert(not f.parts.line, "the slab row is not a line")
	eq(f.health.finish, nil, "the slab row's bar has its glass")
	slab[f.unit] = {
		parts = Copy(f.parts), predict = Points(f.predict), shield = Points(f.shield), threat = Points(f.threat),
		font = { f.name:GetFont() }, name = f.name:GetText(), scrim = f.medPartyScrim and f.medPartyScrim[1]:IsShown(),
		halo = f.name.halo and f.name.halo:IsShown(),
	}
	sizes[f.unit] = { f.owner:GetSize() }
end

-- The switch waits for combat to end and makes no protected call.
env.SetCombat(true)
env.RunTimers()
K.Options.Write("GroupFrames", "party.line", true)
env.RunTimers()
for _, f in ipairs(Party(ns)) do
	assert(not f.parts.line, "in combat the row keeps its look until combat ends")
end
eq(#env._blocked, 0, "turning the line on in combat makes no protected call")
env.SetCombat(false)
env.RunTimers()

local function Check(f, what)
	local parts, k = f.parts, Settings.current.party
	assert(parts.line, what .. ": the party row takes the line form")
	local disc, line, name = parts.portrait, parts.health, parts.name
	local w, h = f.owner:GetSize()
	eq(f.health.finish, "line", what .. ": the health bar takes the line finish")
	eq(line.height, K.Widgets.LINE_BAR, what .. ": the health line is 2 units")
	near(line.left, disc.left + disc.width, what .. ": the line starts at the disc's edge")
	near(line.left + line.width, w - ns.Geometry.PAD, what .. ": the line runs to the row's end")
	near(line.top + line.height / 2, disc.top + disc.height / 2, what .. ": the line is centred on the disc")
	near(name.top + name.height, line.top - Line.NAME_GAP, what .. ": the name sits 4 units over the line")
	near(parts.healthText.top, name.top, what .. ": the percent shares the name line")
	assert(name.top + (name.height - k.nameSize) / 2 >= -EPS, what .. ": the name's glyphs sit inside the button")
	for key, rect in pairs({ disc = disc, line = line, name = name, lane = parts.indicatorLane }) do
		assert(rect.left >= -EPS and rect.left + rect.width <= w + EPS, what .. ": the " .. key .. " stays inside the button's width")
		if key ~= "name" then assert(rect.top >= -EPS and rect.top + rect.height <= h + EPS, what .. ": the " .. key .. " stays inside the button's height") end
	end
	local lane = parts.indicatorLane
	if lane.top > name.top + name.height then
		local p = Settings.current.prediction
		local room = p.shield and p.shieldPlace ~= "TOP" and K.Widgets.Border(f) * (1 + p.shieldLines) or 0
		near(lane.top, math.min(line.top + line.height + Line.LANE_GAP + room, h - lane.height), what .. ": the indicators sit under the line and its shield hairline, not on them")
	end
	assert(f.medPartyScrim == nil or not f.medPartyScrim[1]:IsShown(), what .. ": the line row has no dark backing")
	assert(not (f.name.halo and f.name.halo:IsShown()), what .. ": the name is outlined, with no halo box")
	local path, _, flags = f.name:GetFont()
	eq(path, K.Widgets.LabelFace(), what .. ": the name is in the label face")
	eq(flags, "OUTLINE", what .. ": the name is outlined as the unit frames' line names are")
	local text = f.name:GetText()
	eq(text, text:upper(), what .. ": the name is in capitals")
	eq(f.pinBox, f.linePin, what .. ": pins anchor to the lane box, not the 2-unit line")
	local ow, oh = f.owner:GetSize()
	eq(ow, sizes[f.unit][1], what .. ": the secure button keeps its width")
	eq(oh, sizes[f.unit][2], what .. ": the secure button keeps its height")
	assert(not f:IsMouseEnabled(), what .. ": the look takes no clicks; the secure button under it does")
end

for _, f in ipairs(Party(ns)) do Check(f, "after combat " .. f.unit) end
eq(ByUnit(ns, "party1").name:GetText(), "THESSALY", "the first member's name in capitals")

-- Power (on by default): a 2-unit line under the health line, 41% of it, clear of the shield hairline.
do
	local f = ByUnit(ns, "party1")
	local parts, px = f.parts, K.Widgets.Border(f)
	local line, power = parts.health, parts.power
	eq(f.power.finish, "line", "the power bar takes the line finish")
	eq(power.height, K.Widgets.LINE_BAR, "the power line is 2 units")
	near(power.left, line.left, "the power line starts at the disc's edge")
	near(power.width, line.width * Line.POWER_SHARE, "the power line is 41% of the health line")
	local shieldBottom = line.top + line.height + px + px * Settings.current.prediction.shieldLines
	near(power.top, shieldBottom + Line.POWER_GAP, "the power line keeps its 3-unit gap under the shield hairline")
	assert(not f.behind, "power never sits behind a line")
	Check(f, "with power")
end

-- Prediction: heals, absorbs and heal absorbs are 2-unit segments at the fill's end; the shield is a hairline under the
-- line; every amount still goes straight to the bar, secret.
do
	local f = ByUnit(ns, "party1")
	env.FireEvent("UNIT_HEAL_PREDICTION", "party1")
	env.FireEvent("UNIT_ABSORB_AMOUNT_CHANGED", "party1")
	env.FireEvent("UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "party1")
	for key, want in pairs({ heals = 6, absorbs = 9, shield = 9, healAbsorbs = 4 }) do
		local value = W.LastCall(f[key], "SetValue")[1]
		assert(env.issecretvalue(value), key .. " passes the secret amount through")
		eq(env.Look(value), want, key .. " amount")
	end
	for _, key in ipairs({ "heals", "absorbs", "healAbsorbs" }) do
		eq(f[key].opts.height, K.Widgets.LINE_BAR, key .. " is a 2-unit segment of the line")
	end
	local point, to, relative, _, y = f.shield:GetPoint(1)
	eq(point, "TOPLEFT", "the shield hangs from its top left")
	eq(to, f.health, "the shield hangs from the line")
	eq(relative, "BOTTOMLEFT", "the shield sits under the line")
	near(y, -K.Widgets.Border(f), "one pixel apart")
	eq(f.shield.opts.height, K.Widgets.Border(f) * Settings.current.prediction.shieldLines, "the shield keeps its own thickness")
	eq(f.shield:GetOrientation(), "HORIZONTAL", "the shield runs along the line")
	local room = K.Widgets.Border(f) * (1 + Settings.current.prediction.shieldLines)
	local _, _, _, _, top = f.predict:GetPoint(1)
	near(top, room, "the prediction clip reaches above the line for a top hairline")
	local _, _, _, _, bottom = f.predict:GetPoint(2)
	near(bottom, -room, "and below it for the shield")
	for _, place in ipairs({ "TOP", "LEFT", "RIGHT" }) do
		K.Options.Write("GroupFrames", "prediction.shieldPlace", place)
		env.RunTimers()
		local _, _, rel = f.shield:GetPoint(1)
		eq(rel, place == "TOP" and "TOPLEFT" or "BOTTOMLEFT", place .. ": the shield sits " .. (place == "TOP" and "over" or "under") .. " the line")
		eq(f.shield:GetOrientation(), "HORIZONTAL", place .. ": never upright on a 2-unit line")
	end
	K.Options.Write("GroupFrames", "prediction.shieldPlace", "BOTTOM")
	K.Options.Write("GroupFrames", "prediction.healAbsorbLine", true)
	env.RunTimers()
	local _, _, rel = f.healAbsorbLine:GetPoint(1)
	eq(rel, "TOPLEFT", "the heal absorb line takes the other side, over the line")
	K.Options.Write("GroupFrames", "prediction.healAbsorbLine", false)
	env.RunTimers()
end

-- Threat: a round halo centred on the disc, in the threat colour; the row's nine-slice glow stays hidden.
do
	local m = Copy(MEMBERS)
	m[2].threat = 3
	G.SetRoster(env, "party", m)
	env.RunTimers()
	env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "party2")
	local f = ByUnit(ns, "party2")
	assert(f.threat:IsShown(), "aggro shows the threat frame")
	assert(f.lineHalo and f.lineHalo:IsVisible(), "aggro shows the round halo")
	for i = 1, 9 do
		local piece = rawget(f.threatGlow.slice, i)
		assert(not piece or not piece:IsShown(), "the row's nine-slice glow stays hidden on a line row")
	end
	local disc = f.parts.portrait
	local tw, th = f.threat:GetSize()
	near(tw, K.Widgets.Snap(f, disc.width * Line.HALO_SHARE), "the halo is 1.7 times the disc")
	eq(tw, th, "the halo is round")
	local point, to, relative = f.threat:GetPoint(1)
	eq(point .. relative, "CENTERTOPLEFT", "the halo is centred on the disc")
	eq(to, f, "within the row")
	local r, g, b, a = f.lineHalo:GetVertexColor()
	local wr, wg, wb = K.Theme.ThreatColor(3)
	near(r, wr, "halo red") near(g, wg, "halo green") near(b, wb, "halo blue") near(a, 0.9, "halo strength")
	eq(f.lineHalo:GetBlendMode(), "ADD", "the halo adds light")
	m[2].threat = 0
	env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "party2")
	assert(not f.threat:IsShown(), "no aggro hides the halo")
end

-- Dead and offline rows keep the line, the status word at the row's end and the name in capitals.
do
	local m = Copy(MEMBERS)
	m[3].dead, m[3].health = true, 0
	m[4].online = false
	G.SetRoster(env, "party", m)
	env.RunTimers()
	local dead, gone = ByUnit(ns, "party3"), ByUnit(ns, "party4")
	eq(dead.status, "dead", "a dead member reads dead")
	eq(gone.status, "offline", "an offline member reads offline")
	for _, f in ipairs({ dead, gone }) do
		Check(f, f.status)
		assert(f.healthText:IsShown() and f.healthText:GetText() ~= "", f.status .. ": the status word shows at the row's end")
	end
	G.SetRoster(env, "party", Copy(MEMBERS))
	env.RunTimers()
end

-- The options preview's party rows take the line too.
do
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(300, 500)
	local preview = K.Options.Preview("GroupFrames")(parent)
	assert(preview.partyFrames[1].parts.line, "the preview's party rows are lines")
	assert(not preview.raidFrames[1].parts.line, "the preview's raid tiles stay tiles")
	eq(preview.partyFrames[1].name:GetText(), preview.partyFrames[1].name:GetText():upper(), "the preview names are in capitals")
end

-- Raid frames keep their tiles.
G.SetRoster(env, "raid", G.Members(10))
env.RunTimers()
ns.Unit.ForEach(function(f)
	if f.unit and f.kind == "raid" then assert(not f.parts.line and f.health.finish == nil, "raid tiles never take the line") end
end)
G.SetRoster(env, "party", Copy(MEMBERS))
env.RunTimers()

-- Birg turns party power off: the row is the disc, the name and the health line alone.
K.Options.Write("GroupFrames", "party.power", false)
env.RunTimers()
do
	local f = ByUnit(ns, "party1")
	assert(not f.parts.power and not f.power:IsShown(), "no power line without party power")
	Check(f, "without power")
end
K.Options.Write("GroupFrames", "party.power", true)
env.RunTimers()

-- The line needs a portrait and the name above the bar.
K.Options.Write("GroupFrames", "party.portrait", false)
env.RunTimers()
assert(not ByUnit(ns, "party1").parts.line, "no portrait, no line")
K.Options.Write("GroupFrames", "party.portrait", true)
K.Options.Write("GroupFrames", "party.textLayout", "INSIDE")
env.RunTimers()
assert(not ByUnit(ns, "party1").parts.line, "a name on the bar is not a line row")
K.Options.Write("GroupFrames", "party.textLayout", "ABOVE")
env.RunTimers()
assert(ByUnit(ns, "party1").parts.line, "back above the bar, back to the line")

-- Names under the bar mirror the row about the line.
K.Options.Write("GroupFrames", "names.bottom", true)
env.RunTimers()
do
	local f = ByUnit(ns, "party1")
	local line, name = f.parts.health, f.parts.name
	local room = K.Widgets.Border(f) * (1 + Settings.current.prediction.shieldLines)
	near(name.top, line.top + line.height + Line.NAME_GAP + room, "names under the bar sit 4 units under the line's shield hairline")
	assert(name.top + name.height <= f.parts.portrait.height + Line.NAME_SLACK + 1e-6, "and stay in the row")
	near(f.parts.healthText.top, name.top, "the percent follows the name under the line")
end
K.Options.Write("GroupFrames", "names.bottom", false)
env.RunTimers()

-- With no shield line under it, the power line sits 3 units under the health line, as the unit frames' does.
K.Options.Write("GroupFrames", "prediction.shield", false)
env.RunTimers()
do
	local parts = ByUnit(ns, "party1").parts
	near(parts.power.top, parts.health.top + parts.health.height + Line.POWER_GAP, "no shield line, the power line 3 units under the health line")
end
K.Options.Write("GroupFrames", "prediction.shield", true)
env.RunTimers()

-- A bottom-edge bar indicator still draws on the line: the shield hairline sits outside it, so it takes none of the line.
local STYLE, PLACE = ns.Settings.current.indicator1.style, ns.Settings.current.indicator1.position
K.Options.Write("GroupFrames", "indicator1.style", "BAR")
K.Options.Write("GroupFrames", "indicator1.position", "BOTTOM")
env.RunTimers()
do
	local f = ByUnit(ns, "party1")
	local place = ns.Slots.Placements(f)[1]
	assert(place.fits and place.bar and place.bar.h > 0, "a bottom bar indicator keeps its height on the line")
	near(place.bar.top + place.bar.h, f.parts.health.top + f.parts.health.height, "and sits on the line's bottom edge")
end
K.Options.Write("GroupFrames", "indicator1.style", STYLE)
K.Options.Write("GroupFrames", "indicator1.position", PLACE)
env.RunTimers()

-- Health text set on the bar stays at the row's end on the name line: nothing covers the 2-unit line.
K.Options.Write("GroupFrames", "party.healthTextPlace", "BAR")
env.RunTimers()
do
	local f = ByUnit(ns, "party1")
	local point, to, relative, _, y = f.healthText:GetPoint(1)
	eq(point .. relative, "TOPRIGHTTOPLEFT", "the percent is right-aligned at the row's end, not centred on the line")
	eq(to, f, "within the row")
	near(y, -K.Widgets.Snap(f, f.parts.name.top), "on the name line")
	near(f.parts.healthText.top, f.parts.name.top, "it stays on the name line")
end
K.Options.Write("GroupFrames", "party.healthTextPlace", "ROW")
env.RunTimers()

-- The name line is as tall as its tallest text: a large percent or status word stays in the row and off the line.
local function Overlap(a, b)
	return a.left < b.left + b.width - EPS and b.left < a.left + a.width - EPS and a.top < b.top + b.height - EPS and b.top < a.top + a.height - EPS
end
K.Options.Write("GroupFrames", "party.height", 40)
for _, case in ipairs({ { false, 6, 24, 0 }, { true, 6, 24, 0 }, { false, 13, 11, 22 }, { true, 13, 11, 22 } }) do
	K.Options.Write("GroupFrames", "names.bottom", case[1])
	K.Options.Write("GroupFrames", "party.nameSize", case[2])
	K.Options.Write("GroupFrames", "party.healthTextSize", case[3])
	K.Options.Write("GroupFrames", "status.size", case[4])
	env.RunTimers()
	local what = string.format("names %s, name size %d, percent %d, status %d", case[1] and "under" or "above", case[2], case[3], case[4])
	local f = ByUnit(ns, "party1")
	local parts = f.parts
	local _, h = f.owner:GetSize()
	assert(parts.line, what .. ": the row keeps the line")
	local text = { left = parts.name.left, top = parts.name.top, width = parts.name.width, height = math.max(case[3], case[4]) + 2 }
	assert(text.top >= -ns.Line.NAME_SLACK - EPS and text.top + text.height <= h + ns.Line.NAME_SLACK + EPS, what .. ": the text stays in the row")
	assert(not Overlap(text, parts.health), what .. ": the text clears the line")
end
K.Options.Write("GroupFrames", "names.bottom", false)
K.Options.Write("GroupFrames", "party.nameSize", 13)
K.Options.Write("GroupFrames", "party.healthTextSize", 11)
K.Options.Write("GroupFrames", "status.size", 0)
K.Options.Write("GroupFrames", "party.height", 39)
env.RunTimers()
-- A status word pinned to a place on the bar does not sit on the name line, so its size takes no room there.
K.Options.Write("GroupFrames", "status.place", "CENTER")
K.Options.Write("GroupFrames", "status.size", 30)
env.RunTimers()
assert(ByUnit(ns, "party1").parts.line, "a pinned 30-unit status size leaves healthy rows on the line")
-- With no health text either, a large health text size takes no room on the name line.
K.Options.Write("GroupFrames", "party.healthText", "NONE")
K.Options.Write("GroupFrames", "party.healthTextSize", 24)
K.Options.Write("GroupFrames", "party.height", 38)
env.RunTimers()
assert(ByUnit(ns, "party1").parts.line, "an unshown 24-unit health text size leaves a 38-unit row on the line")
K.Options.Write("GroupFrames", "party.healthText", "PERCENT")
K.Options.Write("GroupFrames", "party.healthTextSize", 11)
K.Options.Write("GroupFrames", "party.height", 39)
K.Options.Write("GroupFrames", "status.place", "AUTO")
K.Options.Write("GroupFrames", "status.size", 0)
env.RunTimers()

-- A small scale's text floor draws fonts larger than they are set; the line budgets the size drawn.
do
	local fontSize, FLOOR = K.Widgets.FontSize, 20
	for _, floored in ipairs({ "name", "healthText" }) do
		K.Widgets.FontSize = function(text, size)
			return text == ByUnit(ns, "party1")[floored] and math.max(fontSize(text, size), FLOOR) or fontSize(text, size)
		end
		for _, below in ipairs({ false, true }) do
			for height = 36, 48 do
				K.Options.Write("GroupFrames", "names.bottom", below)
				K.Options.Write("GroupFrames", "party.height", height)
				env.RunTimers()
				local f = ByUnit(ns, "party1")
				local parts = f.parts
				local _, h = f.owner:GetSize()
				local what = string.format("%s floored, names %s, height %d", floored, below and "under" or "above", height)
				assert(parts.line, what .. ": the row keeps the line")
				local text = { left = parts.name.left, top = parts.name.top, width = parts.name.width, height = FLOOR + 2 }
				assert(text.top >= -ns.Line.NAME_SLACK - EPS and text.top + text.height <= h + ns.Line.NAME_SLACK + EPS, what .. ": the floored text stays in the row")
				assert(not Overlap(text, parts.health), what .. ": the floored text clears the line")
			end
		end
	end
	K.Widgets.FontSize = fontSize
	K.Options.Write("GroupFrames", "names.bottom", false)
	K.Options.Write("GroupFrames", "party.height", 39)
	env.RunTimers()
end

-- The fit check measures what is drawn: a line of whole pixels, hairlines capped by that line, and half a pixel for a
-- row off the pixel grid. At any pixel size nothing a line row draws leaves the row, with or without power.
do
	local border, snap = K.Widgets.Border, K.Widgets.Snap
	K.Options.Write("GroupFrames", "prediction.shieldLines", 20)
	K.Options.Write("GroupFrames", "prediction.healAbsorbLine", true)
	K.Options.Write("GroupFrames", "status.size", 24)
	K.Options.Write("GroupFrames", "power.damagers", false)
	local rows, powered = 0, 0
	for _, below in ipairs({ false, true }) do
		K.Options.Write("GroupFrames", "names.bottom", below)
		env.RunTimers()
		for _, unit in ipairs({ "party1", "party2" }) do
			local f = ByUnit(ns, unit)
			local width, was = f.width, f.height
			for step = 0, 22 do
				local px = 0.52 + step * 0.02
				K.Widgets.Border = function() return px end
				K.Widgets.Snap = function(_, units) return math.floor(units / px + 0.5) * px end
				for height = 30, 46 do
					ns.Style.Apply(f, width, height)
					local parts = f.parts
					if parts.line then
						rows = rows + 1
						local drawn, nudge = K.Widgets.Snap(f, ns.Line.LINE), px / 2
						local hairline = px + math.min(20 * px, drawn)
						local what = string.format("pixel %.2f, names %s, height %d, %s", px, below and "under" or "above", height, unit)
						local top = parts.health.top
						assert(top - nudge - hairline >= -EPS, what .. ": the top hairline stays in the row")
						assert(top + nudge + drawn + hairline <= height + EPS, what .. ": the bottom hairline stays in the row")
						if parts.power then
							powered = powered + 1
							assert(parts.power.top - nudge >= -EPS and parts.power.top + nudge + drawn <= height + EPS, what .. ": the power line stays in the row")
						end
					end
				end
			end
			K.Widgets.Border, K.Widgets.Snap = border, snap
			ns.Style.Apply(f, width, was)
		end
	end
	assert(rows > powered and powered > 0, "line rows with and without power: " .. rows .. " rows, " .. powered .. " with power")
	K.Options.Write("GroupFrames", "power.damagers", true)
	K.Options.Write("GroupFrames", "prediction.shieldLines", 2)
	K.Options.Write("GroupFrames", "prediction.healAbsorbLine", false)
	K.Options.Write("GroupFrames", "status.size", 0)
	K.Options.Write("GroupFrames", "names.bottom", false)
	env.RunTimers()
end

-- The line lays its row out with its own 2-unit power line, whatever the slab's power bar height: a slab power bar too
-- tall for a name above it leaves the line as it was.
do
	local f = ByUnit(ns, "party1")
	assert(f.parts.line and f.parts.power, "a line row with power")
	local was, before = ns.Settings.current.party.powerHeight, Copy(f.parts)
	for _, height in ipairs({ 6, 12, 16 }) do
		K.Options.Write("GroupFrames", "party.powerHeight", height)
		env.RunTimers()
		assert(f.parts.line, "a " .. height .. "-unit slab power bar leaves the row on the line")
		Same(f.parts, before, "power height " .. height)
	end
	K.Options.Write("GroupFrames", "party.powerHeight", was)
	env.RunTimers()
end

-- Inside debuffs drawn at a saved offset: the lines and your heal icons keep clear of the block where it is drawn.
do
	local f = ByUnit(ns, "party1")
	local k = ns.Settings.current.party
	local was = { k.auraPosition, k.auraSize, k.auraX, k.auraY, k.buffCount }
	K.Options.Write("GroupFrames", "party.auraSize", 10)
	K.Options.Write("GroupFrames", "party.buffCount", 3)
	local checked, healed = 0, 0
	local function Sweep(row, positions, xs, ys)
		for _, position in ipairs(positions) do
			K.Options.Write("GroupFrames", "party.auraPosition", position)
			for _, x in ipairs(xs) do
				for _, y in ipairs(ys) do
					K.Options.Write("GroupFrames", "party.auraX", x)
					K.Options.Write("GroupFrames", "party.auraY", y)
					env.RunTimers()
					local parts = f.parts
					local drawn = ns.Auras.Block(f, k)
					if parts.line and drawn.cells > 0 then
						checked = checked + 1
						local what = string.format("%s row, debuffs %s offset %d, %d", row, position, x, y)
						local textLeft = parts.name.left + parts.name.width
						local text = { left = textLeft, top = parts.healthText.top, width = parts.healthText.right - textLeft, height = k.healthTextSize }
						assert(not Overlap(drawn, parts.health), what .. ": the health line clears the drawn debuffs")
						assert(not (parts.power and Overlap(drawn, parts.power)), what .. ": the power line clears the drawn debuffs")
						assert(not Overlap(drawn, text), what .. ": the name line's text clears the drawn debuffs")
						if parts.healRow then
							healed = healed + 1
							assert(not Overlap(drawn, parts.healRow), what .. ": your heal icons clear the drawn debuffs")
						end
					end
				end
			end
		end
	end
	for _, below in ipairs({ false, true }) do
		K.Options.Write("GroupFrames", "names.bottom", below)
		Sweep(below and "39-unit, names under" or "39-unit", { "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT" }, { -10, -8, 0, 8 }, { -8, -4, 0, 4, 8 })
	end
	K.Options.Write("GroupFrames", "names.bottom", false)
	local width = k.width
	K.Options.Write("GroupFrames", "party.width", 110)
	K.Options.Write("GroupFrames", "party.height", 50)
	K.Options.Write("GroupFrames", "auras.timers", true)
	Sweep("110 by 50 with timers", { "TOPRIGHT", "TOPLEFT" }, { -14, -12, -10, -8, -6 }, { -4, 0, 4 })
	K.Options.Write("GroupFrames", "auras.timers", false)
	K.Options.Write("GroupFrames", "party.width", width)
	K.Options.Write("GroupFrames", "party.height", 39)
	assert(checked > 0 and healed > 0, "line rows with inside debuffs and heal icons")
	K.Options.Write("GroupFrames", "party.auraPosition", was[1])
	K.Options.Write("GroupFrames", "party.auraSize", was[2])
	K.Options.Write("GroupFrames", "party.auraX", was[3])
	K.Options.Write("GroupFrames", "party.auraY", was[4])
	K.Options.Write("GroupFrames", "party.buffCount", was[5])
	env.RunTimers()
end

-- Under Tidy lanes the raid marker is drawn on the portrait, so its slab place takes no room: a 190 by 31 row with
-- bottom-right debuffs takes the line with markers on as with them off.
do
	local k = ns.Settings.current.party
	local was = { k.width, k.auraPosition, ns.Settings.current.layout.tidyLanes }
	K.Options.Write("GroupFrames", "layout.tidyLanes", true)
	K.Options.Write("GroupFrames", "party.width", 190)
	K.Options.Write("GroupFrames", "party.height", 31)
	K.Options.Write("GroupFrames", "party.auraPosition", "BOTTOMRIGHT")
	local lined = {}
	for _, shown in ipairs({ false, true }) do
		K.Options.Write("GroupFrames", "icons.marker", shown)
		env.RunTimers()
		lined[shown] = ByUnit(ns, "party1").parts.line == true
	end
	assert(lined[false], "a 190 by 31 row with bottom-right debuffs and markers off takes the line")
	assert(lined[true], "turning markers on leaves it on the line")
	K.Options.Write("GroupFrames", "party.width", was[1])
	K.Options.Write("GroupFrames", "party.auraPosition", was[2])
	K.Options.Write("GroupFrames", "layout.tidyLanes", was[3])
	K.Options.Write("GroupFrames", "party.height", 39)
	env.RunTimers()
end

-- An icon riding on the name stays inside the row and on the name: with Tidy lanes and power off, 8-unit names and
-- 18-unit icons on a 39-unit row, the raid marker in the name's row rises above the name, and the line makes room.
do
	local cfg = ns.Settings.current
	local was = { cfg.party.iconSize, cfg.party.nameSize, cfg.party.power, cfg.layout.tidyLanes }
	K.Options.Write("GroupFrames", "layout.tidyLanes", false)
	K.Options.Write("GroupFrames", "party.power", false)
	K.Options.Write("GroupFrames", "party.nameSize", 8)
	K.Options.Write("GroupFrames", "party.iconSize", 18)
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	local parts = f.parts
	local marker, name, h = parts.icons.marker, parts.name, select(2, f.owner:GetSize())
	assert(parts.line and parts.markerInRow, "the row keeps the line, with the marker in the name's row")
	assert(marker.top >= 0 and marker.top + marker.height <= h, "the marker " .. marker.top .. " stays in the row")
	local off = (marker.top + marker.height / 2) - (name.top + name.height / 2)
	assert(math.abs(off) <= ns.Line.NAME_SLACK, "the marker stays on the name (" .. off .. " off its middle)")
	K.Options.Write("GroupFrames", "party.iconSize", was[1])
	K.Options.Write("GroupFrames", "party.nameSize", was[2])
	K.Options.Write("GroupFrames", "party.power", was[3])
	K.Options.Write("GroupFrames", "layout.tidyLanes", was[4])
	env.RunTimers()
end

-- Icons pinned to a corner keep off the name line's text, as on the slab bar under its text: the lane box covers the
-- line's side of the row, so a top-right dispel type icon sits under the percent, not over it.
do
	local was = ns.Settings.current.dispel.icon
	K.Options.Write("GroupFrames", "dispel.icon", "TOPRIGHT")
	for _, below in ipairs({ false, true }) do
		K.Options.Write("GroupFrames", "names.bottom", below)
		env.RunTimers()
		local f = ByUnit(ns, "party1")
		local parts, at = f.parts, {}
		assert(parts.line and f.pinBox == f.linePin, "the row keeps the line and pins to its lane box")
		for i = 1, f.linePin:GetNumPoints() do
			local point, _, _, x, y = f.linePin:GetPoint(i)
			at[point] = { x, -y }
		end
		local box = { left = at.TOPLEFT[1], top = at.TOPLEFT[2], width = at.BOTTOMRIGHT[1] - at.TOPLEFT[1], height = at.BOTTOMRIGHT[2] - at.TOPLEFT[2] }
		local name = parts.name
		local text = { left = name.left, top = name.top, width = parts.healthText.right - name.left, height = parts.rowText }
		local what = below and "names under" or "names above"
		assert(not Overlap(box, text), what .. ": the lane box keeps off the name line's text")
		assert(ns.Style.PinRoom(f) >= ns.Settings.current.dispel.iconSize, what .. ": the dispel type icon keeps its size")
	end
	K.Options.Write("GroupFrames", "names.bottom", false)
	K.Options.Write("GroupFrames", "dispel.icon", was)
	env.RunTimers()
end

-- Heal icon offsets move the drawn heal icons, so the line fits them where they are drawn: shifted 10 units down onto
-- the line, they keep the slab, and the line never runs under them.
do
	local k = ns.Settings.current.party
	local was = { k.buffY, k.auraPosition }
	K.Options.Write("GroupFrames", "party.auraPosition", "OUTSIDE_RIGHT")
	for _, below in ipairs({ false, true }) do
		K.Options.Write("GroupFrames", "names.bottom", below)
		for _, offset in ipairs({ 0, -10 }) do
			K.Options.Write("GroupFrames", "party.buffY", offset)
			env.RunTimers()
			local f = ByUnit(ns, "party1")
			local parts = f.parts
			local what = (below and "names under" or "names above") .. ", heal offset " .. offset
			if offset == 0 then
				assert(parts.line, what .. ": the row keeps the line")
			end
			local row = select(7, ns.Auras.HealIcons(f, ns.Settings.current.party))
			if parts.line and row then
				assert(not Overlap(row, parts.health) and not (parts.power and Overlap(row, parts.power)), what .. ": the drawn heal icons clear the lines")
			end
		end
	end
	K.Options.Write("GroupFrames", "names.bottom", false)
	K.Options.Write("GroupFrames", "party.buffY", was[1])
	K.Options.Write("GroupFrames", "party.auraPosition", was[2])
	env.RunTimers()
end

-- Role and marker icons switched off take no room: a 190 by 31 row with names under the line and power fits the line.
do
	local width = ns.Settings.current.party.width
	K.Options.Write("GroupFrames", "names.bottom", true)
	K.Options.Write("GroupFrames", "party.width", 190)
	K.Options.Write("GroupFrames", "party.height", 31)
	K.Options.Write("GroupFrames", "party.nameSize", 13)
	K.Options.Write("GroupFrames", "icons.role", false)
	K.Options.Write("GroupFrames", "icons.marker", false)
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	assert(f.powerShown, "the tank's row shows power")
	assert(f.parts.line, "a row with its icons off keeps the line")
	K.Options.Write("GroupFrames", "names.bottom", false)
	K.Options.Write("GroupFrames", "icons.role", true)
	K.Options.Write("GroupFrames", "icons.marker", true)
	K.Options.Write("GroupFrames", "party.width", width)
	K.Options.Write("GroupFrames", "party.height", 39)
	K.Options.Write("GroupFrames", "party.nameSize", 13)
	env.RunTimers()
end

-- With Tidy lanes off, the free indicator search keeps off the power line and the line's hairlines.
local function SlotBox(place, w, h)
	local hs = place.point:find("LEFT$") and 0 or (place.point:find("RIGHT$") and 1 or 0.5)
	local vs = place.point:find("^TOP") and 0 or (place.point:find("^BOTTOM") and 1 or 0.5)
	return { left = place.x - hs * place.size + hs * w, top = -place.y - vs * place.size + vs * h, width = place.size, height = place.size }
end
K.Options.Write("GroupFrames", "layout.tidyLanes", false)
K.Options.Write("GroupFrames", "prediction.healAbsorbLine", true)
-- A full 39-unit row places none of them, as the slab row places none; a taller row has room under the line.
for _, height in ipairs({ 39, 56 }) do
	K.Options.Write("GroupFrames", "party.height", height)
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	local parts = f.parts
	assert(parts.line and parts.power, "a line row with power")
	local w, h = ns.Style.Size(f)
	local line = parts.health
	local above, under = ns.Line.Room(f, "TOP"), ns.Line.Room(f, "BOTTOM")
	local hull = { left = line.left, top = line.top - above, width = line.width, height = line.height + above + under }
	local placed = 0
	for i, place in pairs(ns.Slots.Placements(f)) do
		if place.fits and not place.bar then
			placed = placed + 1
			local box = SlotBox(place, w, h)
			local what = "height " .. height .. ", indicator " .. i .. " at " .. place.point
			assert(not Overlap(box, parts.power), what .. " clears the power line")
			assert(not Overlap(box, hull), what .. " clears the line and its hairlines")
		end
	end
	assert(height == 39 or placed > 0, "a " .. height .. "-unit row has room for the indicators")
end
K.Options.Write("GroupFrames", "party.height", 39)
K.Options.Write("GroupFrames", "layout.tidyLanes", true)
K.Options.Write("GroupFrames", "prediction.healAbsorbLine", false)
env.RunTimers()

-- With Tidy lanes off, the free search also keeps off the name line's text at its full height, the percent moved
-- off the bar included.
do
	local was = { ns.Settings.current.indicator1.position, ns.Settings.current.indicator1.size }
	K.Options.Write("GroupFrames", "layout.tidyLanes", false)
	K.Options.Write("GroupFrames", "party.nameSize", 8)
	K.Options.Write("GroupFrames", "party.healthTextSize", 24)
	K.Options.Write("GroupFrames", "party.healthTextPlace", "BAR")
	K.Options.Write("GroupFrames", "party.height", 42)
	K.Options.Write("GroupFrames", "indicator1.position", "TOPRIGHT")
	K.Options.Write("GroupFrames", "indicator1.size", 18)
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	local parts = f.parts
	assert(parts.line, "a line row with a large percent")
	local w, h = ns.Style.Size(f)
	local text = { left = parts.name.left, top = parts.name.top, width = parts.healthText.right - parts.name.left, height = 24 + 2 }
	for i, place in pairs(ns.Slots.Placements(f)) do
		if place.fits and not place.bar then
			assert(not Overlap(SlotBox(place, w, h), text), "indicator " .. i .. " at " .. place.point .. " clears the name line's text")
		end
	end
	K.Options.Write("GroupFrames", "layout.tidyLanes", true)
	K.Options.Write("GroupFrames", "party.nameSize", 13)
	K.Options.Write("GroupFrames", "party.healthTextSize", 11)
	K.Options.Write("GroupFrames", "party.healthTextPlace", "ROW")
	K.Options.Write("GroupFrames", "party.height", 39)
	K.Options.Write("GroupFrames", "indicator1.position", was[1])
	K.Options.Write("GroupFrames", "indicator1.size", was[2])
	env.RunTimers()
end

-- Bar indicators at Top, Bottom and Center all map to the 2-unit line, so one takes it and the others find no room.
do
	local saved = {}
	for i, position in ipairs({ "TOP", "BOTTOM", "CENTER" }) do
		local key = "indicator" .. i
		saved[i] = { ns.Settings.current[key].style, ns.Settings.current[key].position }
		K.Options.Write("GroupFrames", key .. ".style", "BAR")
		K.Options.Write("GroupFrames", key .. ".position", position)
	end
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	assert(f.parts.line, "a line row")
	local bars = {}
	for _, place in pairs(ns.Slots.Placements(f)) do
		if place.bar then bars[#bars + 1] = { left = place.bar.left, top = place.bar.top, width = place.bar.w, height = place.bar.h } end
	end
	eq(#bars, 1, "one indicator bar takes the line")
	for i, was in ipairs(saved) do
		K.Options.Write("GroupFrames", "indicator" .. i .. ".style", was[1])
		K.Options.Write("GroupFrames", "indicator" .. i .. ".position", was[2])
	end
	env.RunTimers()
end

-- Line and slab rows in one party share one name size, but each row keeps its own font, whichever row the party's
-- name fitting reads first: here only the tank (and you, with no role) has power, and a 28-unit row cannot hold the
-- name, the line and a power line, so those rows keep the slab.
K.Options.Write("GroupFrames", "party.height", 28)
K.Options.Write("GroupFrames", "power.damagers", false)
K.Options.Write("GroupFrames", "power.healers", false)
for _, you in ipairs({ { role = nil, first = "slab" }, { role = "DAMAGER", first = "line" } }) do
	G.SetRoster(env, "party", Copy(MEMBERS), { name = "Tester", class = "HUNTER", role = you.role })
	env.RunTimers()
	local lines, slabs = 0, 0
	for _, f in ipairs(Party(ns)) do
		local path = f.name:GetFont()
		local what = f.unit .. " (your row a " .. you.first .. " row)"
		if f.parts.line then
			lines = lines + 1
			eq(path, K.Widgets.LabelFace(), what .. ", a line row beside a slab row: the name is in the label face")
		else
			slabs = slabs + 1
			assert(path == f.nameFit.path or path == ns.Settings.COMPACT_NAME_FONT, what .. ", a slab row beside line rows: the name keeps the slab's font, not " .. tostring(path))
		end
	end
	assert(lines > 0 and slabs > 0, "the party mixes line and slab rows: " .. lines .. " and " .. slabs)
end
G.SetRoster(env, "party", Copy(MEMBERS))
env.RunTimers()

-- A role change moves that row between slab and line in one style pass (no name refresh): the name takes the new
-- form's case, and a status word pinned to the bar pins to the new form's box.
do
	local m = Copy(MEMBERS)
	m[1].dead, m[1].health = true, 0
	G.SetRoster(env, "party", m)
	K.Options.Write("GroupFrames", "status.place", "CENTER")
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	assert(not f.parts.line and f.status == "dead", "the dead tank with power keeps the slab")
	eq(f.name:GetText(), "Thessaly", "the slab name in its own case")
	for _, step in ipairs({ { "DAMAGER", true, "THESSALY", "lane box" }, { "TANK", false, "Thessaly", "bar" } }) do
		m[1].role = step[1]
		env.FireEvent("PLAYER_ROLES_ASSIGNED")
		env.RunTimers()
		local what = "as " .. step[1]
		eq(f.parts.line == true, step[2], what .. ": the row's form follows its power line")
		eq(f.name:GetText(), step[3], what .. ": the name follows the form's case")
		local _, to = f.healthText:GetPoint(1)
		eq(to, step[2] and f.linePin or f.health, what .. ": the status word pins to the " .. step[4])
	end
	K.Options.Write("GroupFrames", "status.place", "AUTO")
	G.SetRoster(env, "party", Copy(MEMBERS))
end

-- The switch written in combat waits for combat to end, even when a role change restyles a row in combat.
K.Options.Write("GroupFrames", "party.line", false)
env.RunTimers()
do
	local m = Copy(MEMBERS)
	G.SetRoster(env, "party", m)
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	env.SetCombat(true)
	K.Options.Write("GroupFrames", "party.line", true)
	env.RunTimers()
	m[1].role = "DAMAGER"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	env.RunTimers()
	assert(f.powerShown == false and not f.parts.line, "a role change in combat restyles the row but keeps the slab until combat ends")
	env.SetCombat(false)
	env.RunTimers()
	assert(f.parts.line, "the line once combat ends")
	assert(#env._blocked == 0, "no protected calls")
	G.SetRoster(env, "party", Copy(MEMBERS))
end

-- A fill switched to Vertical in combat: a role change that restyles a line row in combat gives it the slab, as no
-- fill runs up a 2-unit line.
K.Options.Write("GroupFrames", "party.height", 39)
env.RunTimers()
do
	local m = Copy(MEMBERS)
	G.SetRoster(env, "party", m)
	env.RunTimers()
	local f = ByUnit(ns, "party1")
	assert(f.parts.line and f.powerShown, "the tank's row is a line with power")
	env.SetCombat(true)
	K.Options.Write("GroupFrames", "health.orientation", "VERTICAL")
	env.RunTimers()
	m[1].role = "DAMAGER"
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	env.RunTimers()
	eq(ns.Settings.current.health.orientation, "VERTICAL", "the fill reads Vertical in combat")
	assert(f.powerShown == false and not f.parts.line, "a row restyled in combat with a vertical fill keeps the slab")
	env.SetCombat(false)
	K.Options.Write("GroupFrames", "health.orientation", "HORIZONTAL")
	env.RunTimers()
	G.SetRoster(env, "party", Copy(MEMBERS))
end
K.Options.Write("GroupFrames", "party.height", 39)
K.Options.Write("GroupFrames", "power.damagers", true)
K.Options.Write("GroupFrames", "power.healers", true)
env.RunTimers()

-- With Tidy lanes off, an Auto ready check sits on the disc, as the tidy lanes put it, not over the name.
K.Options.Write("GroupFrames", "layout.tidyLanes", false)
env.RunTimers()
do
	local f = ByUnit(ns, "party1")
	local disc = f.parts.portrait
	local point, to, relative, x, y = f.ready:GetPoint(1)
	eq(point .. relative, "CENTERTOPLEFT", "the ready check is centred")
	eq(to, f, "in the row")
	near(x, K.Widgets.Snap(f, disc.left + disc.width / 2), "on the disc across")
	near(y, -K.Widgets.Snap(f, disc.top + disc.height / 2), "and down")
end
K.Options.Write("GroupFrames", "layout.tidyLanes", true)
env.RunTimers()

-- The switch shows only where it can take effect.
do
	local row = K.Options.Row("GroupFrames", "party.line")
	local saved = K.Store.Module("GroupFrames")
	assert(row.showWhen(saved), "shown under Medallions with portraits and the name above the bar")
	for _, case in ipairs({ { "party.textLayout", "INSIDE", "ABOVE" }, { "health.orientation", "VERTICAL", "HORIZONTAL" }, { "party.portrait", false, true } }) do
		K.Options.Write("GroupFrames", case[1], case[2])
		assert(not row.showWhen(K.Store.Module("GroupFrames")), "hidden with " .. case[1] .. " " .. tostring(case[2]))
		K.Options.Write("GroupFrames", case[1], case[3])
	end
	assert(row.showWhen(K.Store.Module("GroupFrames")), "shown again")
end
env.RunTimers()

-- Leaving: switched off in combat, the row waits; after combat it is the slab row again, exactly.
env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "party1")
env.SetCombat(true)
env.RunTimers()
K.Options.Write("GroupFrames", "party.line", false)
env.RunTimers()
assert(ByUnit(ns, "party1").parts.line, "switching off in combat waits")
eq(#env._blocked, 0, "switching off in combat makes no protected call")
env.SetCombat(false)
env.RunTimers()
for _, f in ipairs(Party(ns)) do
	local was = slab[f.unit]
	Same(was.parts, Copy(f.parts), f.unit .. " parts")
	eq(f.health.finish, nil, f.unit .. ": the bar's glass comes back")
	eq(f.power.finish, nil, f.unit .. ": the power bar's glass comes back")
	Same(was.predict, Points(f.predict), f.unit .. " prediction clip")
	Same(was.shield, Points(f.shield), f.unit .. " shield line")
	Same(was.threat, Points(f.threat), f.unit .. " threat glow")
	Same(was.font, { f.name:GetFont() }, f.unit .. " name font")
	eq(f.name:GetText(), was.name, f.unit .. ": the name's own case comes back")
	eq(f.medPartyScrim and f.medPartyScrim[1]:IsShown(), was.scrim, f.unit .. ": the backing comes back")
	eq(f.name.halo and f.name.halo:IsShown(), was.halo, f.unit .. ": the name halo comes back")
	assert(not (f.lineHalo and f.lineHalo:IsShown()), f.unit .. ": the round halo goes")
	for i = 1, 9 do
		local piece = rawget(f.threatGlow.slice, i)
		if piece then eq(piece:IsShown(), i ~= 5, f.unit .. ": threat slice piece " .. i) end
	end
	eq(f.pinBox, nil, f.unit .. ": pins anchor to the bar again")
	local ow, oh = f.owner:GetSize()
	eq(ow, sizes[f.unit][1], f.unit .. ": the secure button kept its width throughout")
	eq(oh, sizes[f.unit][2], f.unit .. ": the secure button kept its height throughout")
end

-- Frames takes the medallion and so the line away, even with the switch on.
K.Options.Write("GroupFrames", "party.line", true)
env.RunTimers()
assert(ByUnit(ns, "party1").parts.line, "on again")
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
for _, f in ipairs(Party(ns)) do
	assert(not f.parts.line and f.health.finish == nil, "Frames rows are never lines")
	assert(f.name:GetText() ~= f.name:GetText():upper(), "Frames names keep their case")
end
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
assert(ByUnit(ns, "party1").parts.line, "back to Medallions, back to the line")

eq(#env._blocked, 0, "no protected calls")
eq(#env._errors, 0, tostring(env._errors[1]))

-- Birg's bundle turns the line on.
do
	local found
	for _, row in ipairs(K.Setup.Bundle.ROWS.Birg) do
		if row.section == "GroupFrames" and row.key == "party.line" then found = row end
	end
	assert(found and found.value == true, "Birg's bundle switches Thin-line party frames on")
end

print("ok groupframes line: form, geometry, power, prediction, halo, states, preview, raid, gates, combat, leaving")
