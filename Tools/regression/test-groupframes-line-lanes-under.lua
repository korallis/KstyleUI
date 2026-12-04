-- test-groupframes-line-lanes-under.lua: Thin-line party rows keep every part apart with the names under the line, across
-- party power, name sizes, heal icons, debuffs and shield and heal absorb lines, and timed debuffs and heal icons
-- keep their timers clear of the lines (the names above the line: test-groupframes-line-lanes).
local L = dofile("Tools/regression/line_lanes_lib.lua")
local env, ns, Settings, Check, Write, Heals, tally = L.env, L.ns, L.Settings, L.Check, L.Write, L.Heals, L.tally
local Overlap, Span = L.Overlap, L.Span

local count = L.Sweep(true)
assert(count == 72, "every combination ran")
assert(tally.lines >= 36 * 3, "every name size 13 combination keeps the line: " .. tally.lines .. " line rows, " .. tally.slabs .. " slab rows")
assert(tally.ends > 0, "some large names leave the indicators on the line's end")

-- The timers run at the default name size and shield line, as Birg's rows have them.
Write("party.nameSize", 13)
Write("prediction.shieldPlace", "BOTTOM")
Write("prediction.shieldLines", 1)
Write("prediction.healAbsorbLine", false)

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

assert(#env._errors == 0, tostring(env._errors[1]))
print("ok groupframes line lanes under: " .. count .. " combinations, " .. tally.lines .. " line rows, " .. tally.slabs .. " slab rows, " .. tally.ends .. " lanes on the line's end, timers")
