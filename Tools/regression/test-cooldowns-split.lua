-- test-cooldowns-split.lua: the Cooldowns grid's centre gap: a gap splits the essential row into two halves that each grow outward from the middle (odd columns leave the extra on the left, a spell's place never depends on the count, rows wrap as before), a vertical row or a gap of 0 places exactly as today for every growth, and Settings.Read copies the gap, the tray frame and Only while cooling as Layouts.CooldownGrid resolves them (no gap under Frames, for a vertical row or for the utility row).
local Load = dofile("Tools/regression/load_files.lua")
local Stubs = dofile("Tools/regression/stubs/wow.lua")

local env = Load({ "KstyleUI_Cooldowns/Init.lua", "KstyleUI_Cooldowns/Grid.lua" }, Stubs.NewEnv())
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
assert(Settings.defaults.essential.centreGap == nil and Settings.defaults.utility.frame == nil and Settings.defaults.utility.onlyCooling == nil,
	"the three keys get their defaults with their settings rows")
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
print("cooldowns split: grid and settings cases pass")
