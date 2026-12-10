-- test-cooldowns-split.lua: the Cooldowns grid's centre gap: a gap splits the essential row into two halves that each grow outward from the middle (odd columns leave the extra on the left, a spell's place never depends on the count, rows wrap as before), a vertical row or a gap of 0 places exactly as today for every growth, and Settings.Read copies the gap, the tray frame and Only while cooling as Layouts.CooldownGrid resolves them (no gap under Frames, for a vertical row or for the utility row; no tray frame under Frames or for a vertical row); the mirrored row draws the split (the holder as wide as the grid, a rail per half and none across the gap, Close gaps closing a hidden spell's place toward the middle within its half, the proc aura and the hunter face as before, a 0 gap placing exactly as before), Centre gap is a setting of the essential row only (default 0, 0 to 400, shown under Medallions while the row is not vertical, on either display path), the settings preview narrows the gap until the split row fits its pane, and on Blizzard's restyled row a new gap asks Edit Mode to place the rows again.
local Load = dofile("Tools/regression/load_files.lua")
local Stubs = dofile("Tools/regression/stubs/wow.lua")

local env = Load({ "Core/Init.lua", "KstyleUI_Cooldowns/Init.lua", "KstyleUI_Cooldowns/Grid.lua" }, Stubs.NewEnv())
local Grid = env._addons.KstyleUI_Cooldowns.Grid

local function cfg(fields)
	local out = { cellWidth = 32, cellHeight = 32, spacing = 0, columns = 4, rows = 1, growth = "center", wrap = "down" }
	for k, v in pairs(fields or {}) do
		out[k] = v
	end
	return out
end

local function same(a, b, what)
	assert(type(a) == "number" and math.abs(a - b) < 1e-9, what .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end

local function at(index, count, c, x, y, what)
	local gx, gy = Grid.Offset(index, count, c)
	same(gx, x, what .. " x")
	same(gy, y, what .. " y")
end

-- 1. Birg's flank (SPEC ruling 3): four medals of 32 with no spacing round a 200 gap. The holder is 328 x 32; the
-- first medal sits against the gap on the left, the second against it on the right, the third and fourth outside them.
local birg = cfg({ centreGap = 200 })
local w, h = Grid.Size(birg)
same(w, 328, "split row width")
same(h, 32, "split row height")
same(Grid.Capacity(birg), 4, "a split row of four holds four")
at(1, 4, birg, 32, 0, "first medal, left of the gap")
at(2, 4, birg, 264, 0, "second medal, right of the gap")
at(3, 4, birg, 0, 0, "third medal, outside the first")
at(4, 4, birg, 296, 0, "fourth medal, outside the second")
-- The cooldowns plan's own numbers for a 194 gap.
local plan = cfg({ centreGap = 194 })
same(Grid.Size(plan), 322, "a 194 gap makes a 322 row")
at(1, 4, plan, 32, 0, "194 gap, first")
at(2, 4, plan, 258, 0, "194 gap, second")
at(3, 4, plan, 0, 0, "194 gap, third")
at(4, 4, plan, 290, 0, "194 gap, fourth")

-- 2. Spacing counts inside each half only: four medals of 30 with 4 between, round a 100 gap. Each half is 64 wide.
local spaced = cfg({ cellWidth = 30, cellHeight = 30, spacing = 4, centreGap = 100 })
same(Grid.Size(spaced), 228, "spaced split row width: 2 * (2 * 30 + 4) + 100")
at(1, 4, spaced, 34, 0, "spaced first")
at(2, 4, spaced, 164, 0, "spaced second")
at(3, 4, spaced, 0, 0, "spaced third")
at(4, 4, spaced, 198, 0, "spaced fourth")

-- 3. Odd columns: five columns make halves of three, the extra column on the left; the right half's last slot stays empty.
local odd = cfg({ columns = 5, centreGap = 200 })
same(Grid.Size(odd), 2 * 96 + 200, "five columns: two halves of three")
at(1, 5, odd, 64, 0, "odd first, left")
at(2, 5, odd, 296, 0, "odd second, right")
at(3, 5, odd, 32, 0, "odd third, left")
at(4, 5, odd, 328, 0, "odd fourth, right")
at(5, 5, odd, 0, 0, "odd fifth, the extra on the left")
assert(Grid.Offset(6, 6, odd) == nil, "a five-column row of one line has no sixth place")

-- 4. A spell's place does not depend on how many are shown: adding a spell moves no other.
for index = 1, 4 do
	local x1, y1 = Grid.Offset(index, 1, birg)
	local x4, y4 = Grid.Offset(index, 4, birg)
	local x9, y9 = Grid.Offset(index, 9, birg)
	assert(x1 == x4 and x4 == x9 and y1 == y4 and y4 == y9, "medal " .. index .. " keeps its place whatever the count")
end

-- 5. Rows wrap as today: a second row of four sits 32 + spacing below (wrap down) or the first row moves up (wrap up).
local two = cfg({ rows = 2, spacing = 2, centreGap = 200 })
same(select(2, Grid.Size(two)), 66, "two rows of 32 with 2 between")
same(Grid.Capacity(two), 8, "two rows of four hold eight")
at(5, 8, two, 34, 34, "second row, first medal")
at(8, 8, two, 300, 34, "second row, fourth medal")
local up = cfg({ rows = 2, spacing = 2, centreGap = 200, wrap = "up" })
at(1, 8, up, 34, 34, "wrap up: the first row on top")
at(5, 8, up, 34, 0, "wrap up: the second row below it")
assert(Grid.Offset(9, 9, two) == nil, "past the grid's capacity there is no place")
assert(Grid.Offset(0, 4, birg) == nil, "index 0 has no place")

-- 6. Growth and the two-row sizes do not apply while the gap is on.
for _, growth in ipairs({ "center", "right", "left", "rightAligned" }) do
	at(1, 2, cfg({ centreGap = 200, growth = growth }), 32, 0, growth .. " growth ignored under the gap")
end
local sized = cfg({ rows = 2, centreGap = 200, baseCount = 3, baseSize = 4, secondSize = -4 })
same(Grid.Capacity(sized), 8, "two-row sizes do not change a split row's capacity")
same(Grid.Cell(1, sized), 32, "two-row sizes do not change a split row's cell")
same(Grid.Size(sized), 328, "two-row sizes do not change a split row's width")

-- 7. With no gap, or a vertical row, every growth places exactly as before (pinned numbers, no split code involved).
local PINNED = {
	center = { { 1, 2, 32 }, { 2, 2, 64 }, { 1, 4, 0 }, { 4, 4, 96 } },
	right = { { 1, 2, 0 }, { 2, 2, 32 }, { 4, 4, 96 } },
	left = { { 1, 2, 96 }, { 2, 2, 64 }, { 4, 4, 0 } },
	rightAligned = { { 1, 2, 64 }, { 2, 2, 96 }, { 1, 4, 0 } },
}
for growth, cases in pairs(PINNED) do
	for _, gap in ipairs({ false, 0, -5 }) do
		local c = cfg({ growth = growth, centreGap = gap or nil })
		same(Grid.Size(c), 128, growth .. " row width with gap " .. tostring(gap))
		for _, case in ipairs(cases) do
			at(case[1], case[2], c, case[3], 0, growth .. " index " .. case[1] .. " of " .. case[2] .. " with gap " .. tostring(gap))
		end
	end
end
local vertical = cfg({ vertical = true, columns = 2, rows = 2, centreGap = 200 })
local plainVertical = cfg({ vertical = true, columns = 2, rows = 2 })
same(Grid.Size(vertical), Grid.Size(plainVertical), "a vertical row has no gap")
for index = 1, 4 do
	local x, y = Grid.Offset(index, 4, vertical)
	local px, py = Grid.Offset(index, 4, plainVertical)
	assert(x == px and y == py, "vertical index " .. index .. " places as a vertical row without a gap")
end
local two0 = cfg({ rows = 2, baseCount = 3, baseSize = 4 })
local two0Gap = cfg({ rows = 2, baseCount = 3, baseSize = 4, centreGap = 0 })
assert(Grid.Capacity(two0) == Grid.Capacity(two0Gap) and Grid.Cell(1, two0) == Grid.Cell(1, two0Gap), "a 0 gap keeps the two-row sizes")

-- 8. Settings.Read copies the gap and the tray frame from Layouts.CooldownGrid and Only while cooling as a boolean.
local C = dofile("Tools/regression/cooldowns_env.lua")
local cenv, K, ns = C.New()
local Settings = ns.Settings
K.Options.Write("HudStyle", "style", "medallions")
local read = Settings.Read()
assert(read.essential.centreGap == 0 and read.utility.centreGap == 0, "no gap by default")
assert(read.essential.frame == false and read.utility.frame == false, "no tray frame by default")
assert(read.essential.onlyCooling == false and read.utility.onlyCooling == false, "every spell shows by default")
local saved = K.Store.Module("Cooldowns")
saved.essential = saved.essential or {}
saved.utility = saved.utility or {}
saved.essential.centreGap, saved.utility.frame, saved.utility.onlyCooling = 200, true, true
read = Settings.Read()
assert(read.essential.centreGap == 200, "the essential row reads its gap, got " .. tostring(read.essential.centreGap))
assert(read.utility.frame == true and read.utility.onlyCooling == true, "the utility row reads its tray frame and Only while cooling")
assert(read.essential.frame == false and read.essential.onlyCooling == false, "the essential row has no tray frame and shows every spell")
local w2 = Grid.Size(read.essential)
local columns = read.essential.columns
local half = math.ceil(columns / 2)
same(w2, 2 * (half * read.essential.cellWidth + (half - 1) * read.essential.spacing) + 200, "the read settings drive the split grid")
saved.utility.centreGap, saved.essential.onlyCooling, saved.essential.frame = 120, true, true
read = Settings.Read()
assert(read.utility.centreGap == 0, "the utility row never splits")
assert(read.essential.onlyCooling == false and read.essential.frame == false, "Only while cooling and the tray frame are the utility row's")
saved.utility.onlyCooling = "yes"
assert(Settings.Read().utility.onlyCooling == false, "a non-boolean Only while cooling reads as off")
saved.utility.onlyCooling = true
saved.essential.vertical = true
assert(Settings.Read().essential.centreGap == 0, "a vertical row has no gap")
saved.essential.vertical = false
saved.utility.vertical = true
assert(Settings.Read().utility.frame == false, "a vertical row has no tray frame")
saved.utility.vertical = nil
K.Options.Write("HudStyle", "style", "frames")
read = Settings.Read()
assert(read.essential.centreGap == 0 and read.utility.frame == false, "Frames has no gap and no tray frame")
assert(read.utility.onlyCooling == true, "Only while cooling is style-neutral")
K.Options.Write("HudStyle", "style", "medallions")
for _, case in ipairs({ { -5, 0 }, { 999, 400 }, { 0 / 0, 0 }, { 200.4, 200 }, { "200", 0 } }) do
	saved.essential.centreGap = case[1]
	local got = Settings.Read().essential.centreGap
	assert(got == case[2], "a saved gap of " .. tostring(case[1]) .. " reads as " .. case[2] .. ", got " .. tostring(got))
end
assert(#cenv._errors == 0, tostring(cenv._errors[1]))

-- 9. The mirrored row draws the split: four essential spells (the first a hunter's Deterrence, which wears its aura
-- face) on Birg's flank grid. The holder is the grid's width, each medal stands where Grid puts it, and each half
-- stands on its own rail; no rail crosses the gap.
local function Mirrored()
	local sample = C.Sample()
	sample[101].spellID = 19263
	sample[104].flags = nil
	local profile = { version = 42, profiles = { Default = { Cooldowns = { enabled = true, path = "mirror" } } }, characters = {} }
	local e, k, n = C.New({ saved = profile, setup = C.Game, cooldowns = sample })
	e.RunTimers()
	assert(k.HudStyle.Current() == "medallions", "the mirror test runs under Medallions")
	local function Write(key, value) k.Options.Write("Cooldowns", key, value); e.RunTimers() end
	for key, value in pairs({ ["essential.size"] = 32, ["essential.spacing"] = 0, ["essential.columns"] = 4, ["essential.rows"] = 1 }) do Write(key, value) end
	return e, k, n, Write
end
local menv, MK, mns, Write = Mirrored()
local row = mns.Mirror.Row("essential")
assert(row.count == 4, "four essential spells are mirrored, got " .. tostring(row.count))
local function X(icon) return select(4, icon:GetPoint(1)) end
local function Places()
	local out = {}
	for i = 1, row.count do out[i] = X(row.icons[i]) end
	return out
end
local function Rails()
	local out = {}
	for _, rail in ipairs(row.rails or {}) do
		if rail[1]:IsShown() then
			local left = select(4, rail[1]:GetPoint(1))
			local right = select(4, rail[1]:GetPoint(2))
			out[#out + 1] = { left, right }
		end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end
local before, railsBefore = Places(), Rails()
assert(#railsBefore == 1, "one rail under a row with no gap, got " .. #railsBefore)
Write("essential.centreGap", 200)
assert(row.cfg.centreGap == 200, "the mirrored row reads the gap")
assert(math.abs(row.holder:GetWidth() - 328) < 1 and math.abs(row.holder:GetHeight() - 32) < 1, "the holder is the split grid, 328 x 32, got " .. row.holder:GetWidth() .. " x " .. row.holder:GetHeight())
local split = Places()
for i, x in ipairs({ 32, 264, 0, 296 }) do
	assert(math.abs(split[i] - x) < 1, "medal " .. i .. " stands at " .. x .. ", got " .. tostring(split[i]))
end
local rails = Rails()
assert(#rails == 2, "a rail under each half, got " .. #rails)
assert(rails[1][1] >= 0 and rails[1][2] <= 64, "the left rail stays in the left half: " .. rails[1][1] .. " to " .. rails[1][2])
assert(rails[2][1] >= 264 and rails[2][2] <= 328, "the right rail stays in the right half: " .. rails[2][1] .. " to " .. rails[2][2])
for _, rail in ipairs(rails) do
	assert(not (rail[1] < 264 and rail[2] > 64), "no rail crosses the gap")
end
-- A proc and the hunter's aura face still draw on a split row.
local deter, plain = row.icons[1], row.icons[2]
assert(deter.entry.spellID == 19263 and deter.medFace and deter.medFace.cover:IsShown() and deter.medFace.loop:IsPlaying(), "Deterrence keeps its looping aura face on the split row")
mns.Style.SetProc(plain, true)
assert(plain.medIconProc and plain.medIconProc.moving:IsShown() and plain.medIconProc.loop:IsPlaying(), "a proc loops its gilt aura on the split row")
mns.Style.SetProc(plain, false)
-- Close gaps works within a half: hiding the first spell moves the third inward to its place, and no right-hand
-- spell moves. The left half keeps one medal, so only the right half has a rail.
Write("closeGaps", true)
Write("rules.hide", "19263")
assert(deter.ruleGap and deter:GetAlpha() == 0, "the hidden spell gives up its place")
local closed = Places()
assert(math.abs(closed[3] - 32) < 1, "the third spell moves in against the gap, got " .. tostring(closed[3]))
assert(closed[2] == split[2] and closed[4] == split[4], "no right-hand spell moves")
rails = Rails()
assert(#rails == 1 and rails[1][1] >= 264, "a single medal on the left stands on no rail; the right keeps its own")
Write("rules.hide", "19263, 1002")
closed = Places()
assert(math.abs(closed[4] - 264) < 1 and math.abs(closed[3] - 32) < 1, "a hidden right-hand spell closes toward the middle on its own side")
Write("rules.hide", "")
Write("closeGaps", false)
-- A gap of 0 places and rails exactly as before.
Write("essential.centreGap", 0)
local after = Places()
for i = 1, row.count do
	assert(after[i] == before[i], "with no gap, medal " .. i .. " is back at " .. tostring(before[i]) .. ", got " .. tostring(after[i]))
end
local railsAfter = Rails()
assert(#railsAfter == 1 and railsAfter[1][1] == railsBefore[1][1] and railsAfter[1][2] == railsBefore[1][2], "with no gap, one rail as before")
assert(#menv._errors == 0 and MK.ErrorCount() == 0, tostring(menv._errors[1]))

-- 10. Centre gap is the essential row's setting: default 0, a 0 to 400 slider in whole units, shown under Medallions
-- while the row is not vertical, on the mirror and on Blizzard's restyled row (Edit Mode places that row by the gap).
assert(mns.Settings.defaults.essential.centreGap == 0, "the gap defaults to 0, one row")
assert(mns.Settings.defaults.utility.centreGap == nil, "the utility row has no gap setting")
local gapRow = MK.Options.Row("Cooldowns", "essential.centreGap")
assert(gapRow and gapRow.type == "slider" and gapRow.min == 0 and gapRow.max == 400 and gapRow.step == 1, "Centre gap is a 0 to 400 slider in whole units")
assert(MK.Options.Row("Cooldowns", "utility.centreGap") == nil, "the utility row has no Centre gap row")
local section = MK.Store.Module("Cooldowns")
assert(gapRow.showWhen(section), "shown under Medallions")
section.essential.vertical = true
assert(not gapRow.showWhen(section), "hidden while the row is vertical")
section.essential.vertical = false
section.path = "reskin"
assert(gapRow.showWhen(section), "shown on Blizzard's restyled row, which Edit Mode places by the gap")
section.path = "mirror"
MK.Options.Write("HudStyle", "style", "frames")
assert(not gapRow.showWhen(section), "hidden under Frames, where there is no gap")
MK.Options.Write("HudStyle", "style", "medallions")
menv.RunTimers()

-- 11. The settings preview narrows the gap until the split row fits its 256-unit pane, keeping the split and every
-- column it can; a pane wide enough keeps the gap as set.
local pane = menv.CreateFrame("Frame", nil, menv.UIParent)
pane:SetSize(256, 400)
local preview = mns.Preview.Build(pane)
Write("essential.centreGap", 200)
preview:Refresh()
local pcfg = preview.rows.essential.cfg
assert(mns.Grid.Size(pcfg) <= 256 + 1e-9, "the preview's split row fits the pane, got " .. mns.Grid.Size(pcfg))
assert(pcfg.columns == 4 and pcfg.centreGap == 128, "four medals round a 128 gap fill the pane, got " .. pcfg.columns .. " round " .. tostring(pcfg.centreGap))
assert(mns.Settings.current.essential.centreGap == 200, "narrowing the preview's copy leaves the setting alone")
Write("essential.size", 36.7)
Write("essential.spacing", 4.6)
Write("essential.columns", 6)
preview:Refresh()
pcfg = preview.rows.essential.cfg
assert(mns.Grid.Size(pcfg) <= 256 + 1e-9 and pcfg.centreGap > 0, "six default medals still fit split, got " .. mns.Grid.Size(pcfg) .. " round " .. tostring(pcfg.centreGap))
assert(pcfg.centreGap >= 36.7, "the preview's gap stays at least a medal wide while the row is split, got " .. tostring(pcfg.centreGap))
Write("essential.centreGap", 40)
Write("essential.columns", 4)
preview:Refresh()
assert(preview.rows.essential.cfg.centreGap == 40, "a gap that fits is drawn as set")
assert(#menv._errors == 0 and MK.ErrorCount() == 0, tostring(menv._errors[1]))
-- 12. Edit Mode places Blizzard's restyled essential row by the gap, so on that path a new gap places the rows again
-- (out of combat, through Edit Mode's queue); another setting, or the gap on the mirrored row, places nothing.
local placedMirror = 0
local realMirror = MK.Setup.EditMode.PlaceRows
MK.Setup.EditMode.PlaceRows = function() placedMirror = placedMirror + 1 end
Write("essential.centreGap", 120)
assert(placedMirror == 0, "the mirrored row asks Edit Mode for nothing when the gap changes")
MK.Setup.EditMode.PlaceRows = realMirror
do
	local profile = { version = 42, profiles = { Default = { Cooldowns = { enabled = true, path = "reskin" } } }, characters = {} }
	local renv, RK, rns = C.New({ saved = profile, setup = C.Game, cooldowns = C.Sample() })
	renv.RunTimers()
	assert(RK.HudStyle.Current() == "medallions" and rns.Path.Get("essential") == "reskin", "Blizzard's essential row is restyled under Medallions")
	local placed, real = 0, RK.Setup.EditMode.PlaceRows
	RK.Setup.EditMode.PlaceRows = function() placed = placed + 1 end
	local function Set(key, value) RK.Options.Write("Cooldowns", key, value); renv.RunTimers() end
	Set("essential.timer", false)
	assert(placed == 0, "a setting that moves nothing places nothing, got " .. placed)
	Set("essential.centreGap", 200)
	assert(placed == 1, "a new gap places Blizzard's rows again, got " .. placed)
	Set("essential.centreGap", 0)
	assert(placed == 2, "taking the gap away places them again, got " .. placed)
	RK.Setup.EditMode.PlaceRows = real
	assert(#renv._errors == 0 and RK.ErrorCount() == 0, tostring(renv._errors[1]))
end
print("cooldowns split: grid, settings, mirrored row and preview cases pass")
