-- test-groupframes-line-lanes.lua: Thin-line party rows keep every part apart across the settings that move them: names above or under the line, party power on or off, name sizes up to 24, heal icons on or off, debuffs beside or inside the row and thick shield and heal absorb lines on either side, on narrow rows and on tall rows with Tidy lanes off; the row stays inside its button, and a row too short for the line keeps the slab look whole, bars and pins included.
local G = dofile("Tools/regression/group_env.lua")

local EPS = 1e-6
local function Overlap(a, b)
	return a.left < b.left + b.width - EPS and b.left < a.left + a.width - EPS and a.top < b.top + b.height - EPS and b.top < a.top + a.height - EPS
end
local function Span(rect)
	return string.format("(%.2f, %.2f, %.2f x %.2f)", rect.left, rect.top, rect.width, rect.height)
end

local env, K, ns = G.New()
G.SetRoster(env, "party", {
	{ name = "Thaldrenwick", class = "PALADIN", role = "TANK", health = 92, maxHealth = 100 },
	{ name = "Brannoc", class = "HUNTER", role = "DAMAGER", health = 64, maxHealth = 100, marker = 2 },
})
assert(K.Modules.Enable("GroupFrames"))
env.RunTimers()
local Settings, Line = ns.Settings, ns.Line
K.Options.Write("GroupFrames", "party.line", true)
env.RunTimers()

local function Hairlines(f, line)
	local p, px = Settings.current.prediction, K.Widgets.Border(f)
	local shield, eaten = Line.Sides()
	local out = {}
	local function Add(on, side, lines)
		if not on then return end
		local height = math.min(lines * px, K.Widgets.Snap(f, Line.LINE))
		out[#out + 1] = { left = line.left, width = line.width, height = height, top = side == "TOP" and line.top - px - height or line.top + line.height + px }
	end
	Add(p.shield, shield, p.shieldLines)
	Add(p.healAbsorbLine, eaten, p.healAbsorbLines > 0 and p.healAbsorbLines or p.shieldLines)
	return out
end

local lines, slabs, ends = 0, 0, 0
local function Check(f, what, size)
	local parts = f.parts
	local _, h = f.owner:GetSize()
	assert(parts.line or size ~= 13, what .. ": at the default name size the row keeps the line")
	if not parts.line then
		slabs = slabs + 1
		assert(f.health.finish == nil and f.power.finish == nil, what .. ": a row too short for the line keeps its bars' glass")
		assert(f.pinBox == nil, what .. ": a slab row pins to its bar")
		return
	end
	lines = lines + 1
	assert(f.health.finish == "line" and f.pinBox == f.linePin, what .. ": a line row has the line finish and the lane box")
	local disc, line, name, power = parts.portrait, parts.health, parts.name, parts.power
	local icons = parts.icons or {}
	-- Under Tidy lanes the marker is drawn in the portrait's lane (Indicators), not at its slab place.
	local marker = not parts.tidyLanes and icons.marker or nil
	assert(line.top >= -EPS and line.top + line.height <= h + EPS, what .. ": the line stays in the row " .. Span(line))
	assert(name.top >= -Line.NAME_SLACK - EPS and name.top + name.height <= h + Line.NAME_SLACK + EPS, what .. ": the name stays in the row " .. Span(name))
	assert(not Overlap(name, line), what .. ": the name clears the line")
	local zones = Hairlines(f, line)
	for _, zone in ipairs(zones) do
		assert(zone.top >= -EPS and zone.top + zone.height <= h + EPS, what .. ": the shield and heal absorb lines stay in the row " .. Span(zone))
	end
	local w = f.owner:GetSize()
	local run = w - ns.Geometry.PAD - (disc.left + disc.width)
	assert(line.width >= run * Line.RUN_KEEP - EPS, what .. ": a debuff block leaves the line at least half its run " .. Span(line))
	local named = { name = name, power = power, block = parts.block, lane = parts.indicatorLane, heals = parts.healRow, role = icons.role, marker = marker }
	for key, rect in pairs(named) do
		-- With no room for it under the line, an indicator lane or marker sits on the line's end, as on the slab bar's.
		local onEnd = (key == "lane" or key == "marker") and Overlap(rect, line)
		if onEnd then
			local far = 0
			for _, zone in ipairs(zones) do
				if (zone.top > line.top) ~= (name.top < line.top) then far = math.max(far, zone.height + K.Widgets.Border(f)) end
			end
			local room = name.top < line.top and h - (line.top + line.height + far + 1) or line.top - far - 1
			assert(room < rect.height - EPS, what .. ": the " .. key .. " sits on the line only when it cannot fit beside it (" .. room .. " units for " .. rect.height .. ")")
		end
		if onEnd then ends = ends + 1 end
		if rect.left + rect.width > disc.left + disc.width + EPS and not onEnd then
			assert(not Overlap(rect, line), what .. ": the " .. key .. " " .. Span(rect) .. " clears the line " .. Span(line))
			for _, zone in ipairs(zones) do
				assert(not Overlap(rect, zone), what .. ": the " .. key .. " " .. Span(rect) .. " clears the shield or heal absorb line " .. Span(zone))
			end
			-- An in-row marker shortens the name to markedRight when it shows (Geometry), so it may share the name's box.
			if key ~= "name" and key ~= "power" and not (key == "marker" and parts.markerInRow) then
				assert(not Overlap(rect, name), what .. ": the " .. key .. " " .. Span(rect) .. " clears the name " .. Span(name))
			end
			if power and key ~= "power" then
				assert(not Overlap(rect, power), what .. ": the " .. key .. " " .. Span(rect) .. " clears the power line " .. Span(power))
			end
		end
	end
	local inside = { lane = parts.indicatorLane, role = icons.role, marker = marker }
	inside.heals = parts.healRow and not parts.healRow.outside and parts.healRow or nil
	inside.block = not Settings.current.party.auraPosition:find("^OUTSIDE") and parts.block or nil
	for key, rect in pairs(inside) do
		assert(rect.top >= -EPS and rect.top + rect.height <= h + EPS, what .. ": the " .. key .. " stays in the row " .. Span(rect))
	end
	local apart = { block = parts.block, lane = parts.indicatorLane, heals = parts.healRow, role = icons.role, marker = not parts.markerInRow and marker or nil }
	-- Parts that both ride on the name line keep the slab's own spacing, so only a part the line moves is checked.
	local function OnName(rect)
		return rect.top + 2 >= name.top and rect.top + rect.height <= name.top + name.height + 2
	end
	local function Apart(rect)
		return rect.left + rect.width > disc.left + disc.width + EPS
	end
	for a, ra in pairs(apart) do
		for b, rb in pairs(apart) do
			if a < b and Apart(ra) and Apart(rb) and not (OnName(ra) and OnName(rb)) then
				assert(not Overlap(ra, rb), what .. ": the " .. a .. " " .. Span(ra) .. " clears the " .. b .. " " .. Span(rb))
			end
		end
	end
	local textLeft, k, status = name.left + name.width, Settings.current.party, Settings.current.status
	local textSize = math.max(k.healthText ~= "NONE" and k.healthTextSize or 0, status.place == "AUTO" and (status.size > 0 and status.size or k.healthTextSize) or 0)
	if textSize > 0 and parts.healthText.right > textLeft then
		local text = { left = textLeft, top = name.top, width = parts.healthText.right - textLeft, height = textSize }
		for key, rect in pairs(apart) do
			if Apart(rect) and not OnName(rect) then
				assert(not Overlap(rect, text), what .. ": the " .. key .. " " .. Span(rect) .. " clears the name line's text " .. Span(text))
			end
		end
	end
	if power then
		assert(power.top >= -EPS and power.top + power.height <= h + EPS, what .. ": the power line stays in the row")
		assert((power.top > line.top) ~= (name.top > line.top), what .. ": the power line sits on the line's other side from the name")
	end
	for key, rect in pairs({ role = icons.role, heals = parts.healRow }) do
		if rect.left > disc.left + disc.width - EPS and rect.top + rect.height <= name.top + name.height + 2 and rect.top + 2 >= name.top then
			assert(rect.top >= name.top - EPS and rect.top + rect.height <= name.top + name.height + EPS, what .. ": the " .. key .. " stays on the name line")
		end
	end
	if icons.role and icons.pip then
		assert(icons.role.top >= name.top - EPS and icons.role.top + icons.role.height <= name.top + name.height + EPS, what .. ": the role pip moves with the name " .. Span(icons.role) .. " " .. Span(name))
	end
end

local function Write(key, value)
	K.Options.Write("GroupFrames", key, value)
end

-- Heal icons: a count, or 0 for none (the count itself cannot go under 1).
local function Heals(count)
	Write("buffs.enabled", count > 0)
	if count > 0 then
		Write("party.buffCount", count)
	end
end

local count = 0
for _, below in ipairs({ false, true }) do
	Write("names.bottom", below)
	for _, power in ipairs({ false, true }) do
		Write("party.power", power)
		for _, size in ipairs({ 13, 24 }) do
			Write("party.nameSize", size)
			for _, heals in ipairs({ 3, 0 }) do
				Heals(heals)
				for _, auras in ipairs({ "OUTSIDE_RIGHT", "TOPLEFT", "BOTTOMRIGHT" }) do
					Write("party.auraPosition", auras)
					for _, shield in ipairs({ { "BOTTOM", 1, false }, { "TOP", 10, true }, { "BOTTOM", 10, true } }) do
						Write("prediction.shieldPlace", shield[1])
						Write("prediction.shieldLines", shield[2])
						Write("prediction.healAbsorbLine", shield[3])
						env.RunTimers()
						count = count + 1
						local what = string.format("names %s, power %s, name size %d, heals %d, debuffs %s, shield %s %d", below and "under" or "above", tostring(power), size, heals, auras, shield[1], shield[2])
						ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" then Check(f, what .. " " .. f.unit, size) end end)
					end
				end
			end
		end
	end
end
assert(count == 144, "every combination ran")
assert(lines >= 72 * 3, "every name size 13 combination keeps the line: " .. lines .. " line rows, " .. slabs .. " slab rows")
assert(ends > 0, "some large names leave the indicators on the line's end")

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
assert(count == 176, "the narrow rows ran")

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
assert(count == 196 and tall > 0, "the tall rows ran and some keep the line")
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

-- Debuff timers: a line row places the debuffs with room for their timers, so the timer fit leaves them where the
-- line put them, clear of both lines, and keeps their timers.
local auraSize = Settings.current.party.auraSize
Write("auras.timers", true)
Write("party.auraSize", 10)
local timed, healTimers = 0, 0
for _, below in ipairs({ false, true }) do
	Write("names.bottom", below)
	for _, power in ipairs({ false, true }) do
		Write("party.power", power)
		for _, heals in ipairs({ 0, 3 }) do
			Heals(heals)
			for _, auras in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
				Write("party.auraPosition", auras)
				env.RunTimers()
				local what = string.format("timers, names %s, power %s, heals %d, debuffs %s", below and "under" or "above", tostring(power), heals, auras)
				ns.Unit.ForEach(function(f)
					if f.unit and f.kind == "party" then
						Check(f, what .. " " .. f.unit)
						local parts, drawn = f.parts, ns.Auras.Block(f, Settings.current.party)
						local row = parts.line and parts.healRow
						if row and not row.outside then
							healTimers = healTimers + 1
							local timers = { left = row.left, top = row.top + row.height, width = row.width, height = ns.Auras.TimerRoom(f, row.height) }
							assert(not Overlap(timers, parts.health) and not (parts.power and Overlap(timers, parts.power)), what .. " " .. f.unit .. ": your heal icons' timers " .. Span(timers) .. " clear the lines")
						end
						if parts.line and drawn.cells > 0 then
							timed = timed + 1
							assert(not drawn.noTimer and not drawn.timerSize, what .. " " .. f.unit .. ": the debuffs keep their timers where the line put them")
							assert(not Overlap(drawn, parts.health) and not (parts.power and Overlap(drawn, parts.power)), what .. " " .. f.unit .. ": the debuffs clear the lines")
						end
					end
				end)
			end
		end
	end
end
-- Top debuffs moved far down by their offset: a line row only places them where their timers still fit in the row.
Write("names.bottom", false)
Heals(0)
Write("party.auraY", -25)
for _, power in ipairs({ false, true }) do
	Write("party.power", power)
	for _, auras in ipairs({ "TOPLEFT", "TOPRIGHT" }) do
		Write("party.auraPosition", auras)
		env.RunTimers()
		ns.Unit.ForEach(function(f)
			if f.unit and f.kind == "party" and f.parts.line then
				local drawn = ns.Auras.Block(f, Settings.current.party)
				assert(drawn.cells == 0 or not (drawn.noTimer or drawn.timerSize), "timers, debuffs " .. auras .. " offset down 25, power " .. tostring(power) .. " " .. f.unit .. ": the debuffs keep their timers where the line put them")
			end
		end)
	end
end
Write("party.auraY", 0)
assert(timed > 0 and healTimers > 0, "line rows with timed debuffs and timed heal icons")
Write("auras.timers", false)
Write("party.auraSize", auraSize)
Write("names.bottom", false)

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
print("ok groupframes line lanes: " .. count .. " combinations, " .. lines .. " line rows, " .. slabs .. " slab rows, " .. ends .. " lanes on the line's end, short row")
