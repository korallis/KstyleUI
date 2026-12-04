-- test-groupframes-line-lanes.lua: Thin-line party rows keep every part apart with the names above the line, across party power, name sizes up to 24, heal icons on or off, debuffs beside or inside the row and thick shield and heal absorb lines on either side, and on narrow rows and on tall rows with Tidy lanes off (names on either side there); the row stays inside its button, and a row too short for the line keeps the slab look whole, bars and pins included. The names under the line: test-groupframes-line-lanes-under.
local L = dofile("Tools/regression/line_lanes_lib.lua")
local env, ns, Check, Write, Heals, tally = L.env, L.ns, L.Check, L.Write, L.Heals, L.tally

local count = L.Sweep(false)
assert(count == 72, "every combination ran")
assert(tally.lines >= 36 * 3, "every name size 13 combination keeps the line: " .. tally.lines .. " line rows, " .. tally.slabs .. " slab rows")
assert(tally.ends > 0, "some large names leave the indicators on the line's end")

-- Narrow rows (90 and 110 units, debuffs inside or beside them) keep every part apart too: a debuff block the line
-- moves must also clear the indicator lane it moves. Large names, no heal icons and thick shield lines.
Write("party.nameSize", 24)
Heals(0)
Write("prediction.shieldPlace", "BOTTOM")
Write("prediction.shieldLines", 10)
Write("prediction.healAbsorbLine", true)
for _, width in ipairs({ 90, 110 }) do
	Write("party.width", width)
	for _, below in ipairs({ false, true }) do
		Write("names.bottom", below)
		for _, power in ipairs({ false, true }) do
			Write("party.power", power)
			for _, auras in ipairs({ "OUTSIDE_RIGHT", "TOPLEFT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
				Write("party.auraPosition", auras)
				env.RunTimers()
				count = count + 1
				local what = string.format("%d units, names %s, power %s, debuffs %s", width, below and "under" or "above", tostring(power), auras)
				ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" then Check(f, what .. " " .. f.unit) end end)
			end
		end
	end
end
Write("party.width", 259)
assert(count == 104, "the narrow rows ran")

-- A 50-unit row with Tidy lanes off: the slab sets your heals under the bar, where the power line goes; the line
-- moves them to its other side or past the power line.
Write("party.height", 50)
Write("layout.tidyLanes", false)
Heals(3)
Write("party.nameSize", 13)
Write("prediction.shieldLines", 1)
Write("prediction.healAbsorbLine", false)
local tall = 0
for _, below in ipairs({ false, true }) do
	Write("names.bottom", below)
	for _, power in ipairs({ false, true }) do
		Write("party.power", power)
		for _, auras in ipairs({ "OUTSIDE_RIGHT", "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
			Write("party.auraPosition", auras)
			env.RunTimers()
			count = count + 1
			local what = string.format("50 units, Tidy lanes off, names %s, power %s, debuffs %s", below and "under" or "above", tostring(power), auras)
			ns.Unit.ForEach(function(f)
				if f.unit and f.kind == "party" then
					Check(f, what .. " " .. f.unit)
					if f.parts.line then tall = tall + 1 end
					if power and not below and auras == "TOPRIGHT" then
						local parts = f.parts
						assert(parts.line and parts.healRow.top >= parts.power.top + parts.power.height, what .. " " .. f.unit .. ": the heals move past the power line and the row keeps the line")
					end
				end
			end)
		end
	end
end
assert(count == 124 and tall > 0, "the tall rows ran and some keep the line")
Write("party.height", 39)
Write("layout.tidyLanes", true)

-- A short row with a tall status word on the name line and a thick shield under the line: the line and its hairline
-- fit in the row, or the row keeps the slab.
Write("party.height", 38)
Write("status.size", 30)
Write("names.bottom", false)
Write("party.power", false)
Write("prediction.shieldLines", 10)
env.RunTimers()
ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" then Check(f, "38 units, status 30, thick shield " .. f.unit) end end)
Write("party.height", 39)
Write("status.size", 0)
Write("prediction.shieldLines", 1)

-- Birg's row: names above, no power, size 13, heal icons, debuffs outside, the default shield: a line.
Heals(3)
for key, value in pairs({ ["names.bottom"] = false, ["party.power"] = false, ["party.nameSize"] = 13, ["party.auraPosition"] = "OUTSIDE_RIGHT",
	["prediction.shieldPlace"] = "BOTTOM", ["prediction.shieldLines"] = 1, ["prediction.healAbsorbLine"] = false }) do
	Write(key, value)
end
env.RunTimers()
ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" then assert(f.parts.line, "Birg's row is a line") Check(f, "Birg " .. f.unit) end end)

-- A row too short for the line under a large name keeps the slab look, then takes the line again.
Write("party.nameSize", 24)
Write("party.height", 24)
env.RunTimers()
ns.Unit.ForEach(function(f)
	if f.unit and f.kind == "party" then
		assert(not f.parts.line, "a 24-unit row cannot hold a 24-unit name over the line")
		Check(f, "short row " .. f.unit)
	end
end)
Write("party.height", 39)
Write("party.nameSize", 13)
env.RunTimers()
ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" then assert(f.parts.line, "back to the line") Check(f, "back " .. f.unit) end end)

assert(#env._errors == 0, tostring(env._errors[1]))
print("ok groupframes line lanes: " .. count .. " combinations, " .. tally.lines .. " line rows, " .. tally.slabs .. " slab rows, " .. tally.ends .. " lanes on the line's end, short row")
