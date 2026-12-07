-- test-groupframes-line-fit.lua: Thin-line party rows fit what is drawn: a small scale's text floor, a line of whole pixels with its hairlines and half a pixel for a row off the pixel grid, and inside debuffs at a saved offset. These sweeps restyle the rows hundreds of times, so they run in their own file, apart from test-groupframes-line, to keep each file inside CI's time budget.
local G = dofile("Tools/regression/group_env.lua")

local EPS = 1e-6
local function Overlap(a, b)
	return a.left < b.left + b.width - EPS and b.left < a.left + a.width - EPS and a.top < b.top + b.height - EPS and b.top < a.top + a.height - EPS
end

local function ByUnit(ns, unit)
	local found
	ns.Unit.ForEach(function(f) if f.unit == unit and f.kind == "party" then found = f end end)
	return assert(found, unit .. " has a row")
end

local MEMBERS = {
	{ name = "Thessaly", class = "PALADIN", role = "TANK", health = 92, maxHealth = 100, incoming = 6, absorb = 9, healAbsorb = 4 },
	{ name = "Brannoc", class = "HUNTER", role = "DAMAGER", health = 64, maxHealth = 100 },
	{ name = "Ilyra", class = "PRIEST", role = "HEALER", health = 100, maxHealth = 100 },
	{ name = "Dunmar", class = "WARRIOR", role = "DAMAGER", health = 38, maxHealth = 100 },
}

local env, K, ns = G.New()
-- The stubs' call record of hundreds of restyles would run to gigabytes, and nothing here reads it.
env.SetCallLog(false)
G.SetRoster(env, "party", MEMBERS)
assert(K.Modules.Enable("GroupFrames"))
K.Options.Write("GroupFrames", "party.line", true)
env.RunTimers()

-- A small scale's text floor draws fonts larger than they are set; the line budgets the size drawn.
do
	local fontSize, FLOOR = K.Widgets.FontSize, 20
	for _, floored in ipairs({ "name", "healthText" }) do
		K.Widgets.FontSize = function(text, size)
			return text == ByUnit(ns, "party1")[floored] and math.max(fontSize(text, size), FLOOR) or fontSize(text, size)
		end
		for _, below in ipairs({ false, true }) do
			K.Options.Write("GroupFrames", "names.bottom", below)
			for height = 36, 48 do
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

-- Inside debuffs drawn at a saved offset: the lines and your heal icons keep clear of the block where it is drawn.
do
	local f = ByUnit(ns, "party1")
	local k = ns.Settings.current.party
	local was = { k.auraPosition, k.auraSize, k.auraX, k.auraY, k.buffCount }
	K.Options.Write("GroupFrames", "party.auraSize", 10)
	K.Options.Write("GroupFrames", "party.buffCount", 3)
	local checked, healed = 0, 0
	-- Each position is written and restyles every row once; each offset is set on the live settings and restyles only
	-- the row it checks, since a written offset restyles every row and the sweep runs 190 of them.
	local function Sweep(row, positions, xs, ys)
		for _, position in ipairs(positions) do
			K.Options.Write("GroupFrames", "party.auraPosition", position)
			env.RunTimers()
			for _, x in ipairs(xs) do
				for _, y in ipairs(ys) do
					k.auraX, k.auraY = x, y
					ns.Style.Apply(f, ns.Style.Size(f))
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
	assert(k.auraX == was[3] and k.auraY == was[4], "the sweep leaves the debuff offsets as it found them")
end

assert(#env._errors == 0, tostring(env._errors[1]))
print("ok groupframes line fit: text floors, whole pixels, debuff offsets")
