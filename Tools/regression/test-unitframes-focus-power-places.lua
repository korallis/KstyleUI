-- test-unitframes-focus-power-places.lua: where the focus's mana number sits, place by place, through the real layout. The sweeps (test-unitframes-focus-power-axes, -scale and -fonts) judge that the number is whole wherever it goes; these pin which place it takes. A compact focus 120 units wide gives "66" its column at the bar's right end, also 50 tall where a number across the bar would clear the texts above, and at power font 28 the number drops its sign and the health text gives way while the name keeps most of its room. A full plate 120 by 160 runs "66" from where the bar's lane starts across the row. A slab's number keeps its own slot at the end of the name row, so the name keeps its room whichever number the player picks. A detached bar holds its number on the bar when the bar is wide enough, beside it on the right when it is not, and on the left when the bar sits too near the panel's right edge.
local L = dofile("Tools/regression/focus_power_lib.lua")
local U, FORMS = L.U, L.FORMS

local EPS = 1e-6

-- The focus on form f at width by height after writes, with its number rewritten by a power event so the drawn text
-- is recorded: the geometry and the text it shows.
local function Place(f, width, height, writes)
	local b = L.Build(f)
	for key, value in pairs(writes or {}) do b.K.Options.Write("UnitFrames", key, value) end
	b.K.Layout.Set("unitframes.focus", "width", width + 1)
	b.K.Layout.Set("unitframes.focus", "width", width)
	b.K.Layout.Set("unitframes.focus", "height", height)
	b.env.RunTimers()
	b.env.SetCallLog(true)
	b.env.FireEvent("UNIT_POWER_UPDATE", "focus", "MANA")
	b.env.RunTimers()
	assert(#b.env._errors == 0 and b.K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(b.env._errors[1]))
	local text = b.view.powerText
	return b.view.geometry, text:IsVisible() and U.Shown(b.env, text) or "nothing"
end

local faults = {}
local function Check(ok, what) if not ok then faults[#faults + 1] = what end end

-- 30 units tall the plate's body is 20 under its cast bar; 50 tall it is 30, where the bar's row is far enough below
-- the name and health text for a number across it to clear them, yet the number keeps its column.
for _, f in ipairs({ FORMS[4], FORMS[7] }) do
	for _, height in ipairs({ 30, 50 }) do
		local g, reads = Place(f, 120, height)
		local at = f.name .. " 120 by " .. height .. " (compact)"
		Check(g.compact, at .. ": the plate is compact")
		Check(reads == "66", at .. ": the number reads " .. reads .. ", not 66 without its sign")
		Check(g.powerText.x > g.power.x + g.power.w / 2, at .. ": the number's box starts at " .. g.powerText.x
			.. ", not in its column at the bar's right end (the bar runs " .. g.power.x .. " to " .. g.power.x + g.power.w .. ")")
		local big, bigReads = Place(f, 120, height, { ["focus.fonts.power.size"] = 28 })
		at = f.name .. " 120 by " .. height .. ", power font 28"
		Check(bigReads == "66", at .. ": the number reads " .. bigReads .. "; it drops its sign before the name gives up room")
		Check(big.name and big.name.w >= 0.75 * g.name.w, at .. ": the name has " .. (big.name and big.name.w or 0)
			.. " units, under three quarters of the " .. g.name.w .. " it has at the default power font")
	end
end

for _, f in ipairs({ FORMS[4], FORMS[7] }) do
	local g, reads = Place(f, 120, 160)
	local at = f.name .. " 120 by 160"
	Check(not g.compact, at .. ": the plate is full")
	Check(reads == "66", at .. ": the number reads " .. reads .. ", not 66 across the row without its sign")
	Check(g.powerText.x > g.power.x + EPS and g.powerText.x + g.powerText.w > g.power.x + g.power.w,
		at .. ": the number's box (" .. g.powerText.x .. ", " .. g.powerText.w .. " wide) does not run from the bar's lane across the row")
end

for _, f in ipairs({ FORMS[1], FORMS[2] }) do
	local base, reads = Place(f, 261, 76)
	local at = f.name .. " at its default size"
	Check(reads == "66%", at .. ": the number reads " .. reads .. ", not 66%")
	Check(base.powerText.x >= base.name.x + base.name.w - EPS, at .. ": the number sits after the name in the name row")
	for _, writes in ipairs({ { ["focus.powerPercentSign"] = false }, { ["focus.powerText"] = "percent" }, { ["focus.powerText"] = "current" } }) do
		local key, value = next(writes)
		local g = Place(f, 261, 76, writes)
		Check(math.abs(g.name.w - base.name.w) < EPS and math.abs(g.powerText.x - base.powerText.x) < EPS,
			at .. ", " .. key .. " " .. tostring(value) .. ": the name has " .. g.name.w .. " units and the number starts at "
			.. g.powerText.x .. ", where they have " .. base.name.w .. " and " .. base.powerText.x .. " by default")
	end
end

local card = FORMS[9]
local wide = Place(card, 200, 90, { ["focus.powerDetachWidth"] = 100 })
Check(wide.powerText.x >= wide.power.x - EPS and wide.powerText.x + wide.powerText.w <= wide.power.x + wide.power.w + EPS,
	card.name .. ", bar 100 wide: the number's box (" .. wide.powerText.x .. ", " .. wide.powerText.w .. " wide) is not on the bar")
local thin = Place(card, 200, 90, { ["focus.powerDetachWidth"] = 8 })
Check(thin.powerText.x >= thin.power.x + thin.power.w - EPS,
	card.name .. ", bar 8 wide: the number's box starts at " .. thin.powerText.x .. ", not right of the bar ending at " .. thin.power.x + thin.power.w)
local edge = Place(card, 200, 90, { ["focus.powerDetachWidth"] = 8, ["focus.powerDetachX"] = 50 })
Check(edge.powerText.x + edge.powerText.w <= edge.power.x + EPS,
	card.name .. ", bar 8 wide moved 50 right: the number's box ends at " .. edge.powerText.x + edge.powerText.w .. ", not left of the bar at " .. edge.power.x)

assert(#faults == 0, #faults .. " places fail:\n  " .. table.concat(faults, "\n  "))
print("ok unitframes focus power places: the compact column, the full plate's row, the slab's own slot and the detached bar's lane, right and left places")
