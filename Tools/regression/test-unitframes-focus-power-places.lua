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

-- Where the number's own places cannot keep it clear, it still takes the place its form offers next, not a place the
-- clearance step would have to push it out of (review r3 of #1163 and the interrogate run): a compact plate at power
-- font 28 gives it the column after the name; a 120-unit slab at interface size 0.6 keeps it on the name row after the
-- name; a slab whose level shares the name row moves it onto the bar rather than squeeze the name and its level; and a
-- right-aligned Current and max beside the bar ends before the current/max, on its row.
local function Mid(r) return r.y + r.h / 2 end
do
	local f = FORMS[4]
	local g = Place(f, 120, 72, { ["focus.fonts.power.size"] = 28 })
	Check(g.compact and g.powerText.x >= g.name.x + g.name.w - EPS, f.name .. " 120 by 72, power font 28: the number's box starts at "
		.. g.powerText.x .. ", not in its column after the name ending at " .. g.name.x + g.name.w)
end
for _, f in ipairs({ FORMS[1], FORMS[2] }) do
	local b = L.Build(f)
	b.K.Scale.SetAuto(false)
	b.K.Scale.SetUserScale(0.6)
	local g = L.Capture(b, 120, 71).g
	Check(g.powerText.x >= g.name.x + g.name.w - EPS and math.abs(Mid(g.powerText) - Mid(g.name)) < g.name.h / 2,
		f.name .. " 120 by 71 at interface size 0.6: the number (" .. g.powerText.x .. ", " .. Mid(g.powerText)
		.. ") is not on the name row after the name (ending at " .. g.name.x + g.name.w .. ", centred at " .. Mid(g.name) .. ")")
end
do
	local f = FORMS[1]
	local g = Place(f, 140, 76, { ["focus.fonts.name.size"] = 20, ["focus.fonts.level.size"] = 12, singleSlabLevel = false })
	Check(Mid(g.powerText) >= g.power.y - EPS and Mid(g.powerText) <= g.power.y + g.power.h + EPS, f.name
		.. " 140 by 76, name font 20, level on the name row: the number's centre " .. Mid(g.powerText) .. " is not on the bar, "
		.. g.power.y .. " to " .. g.power.y + g.power.h)
end
do
	local f = FORMS[7]
	local g = Place(f, 242, 80, { ["focus.powerText"] = "currentMax", ["focus.fonts.health.size"] = 6, ["focus.fonts.power.size"] = 11,
		["focus.powerTextAlign"] = "RIGHT" })
	Check(g.healthSub and g.powerText.x + g.powerText.w <= g.healthSub.x + EPS and math.abs(Mid(g.powerText) - Mid(g.power)) <= g.power.h / 2 + EPS,
		f.name .. " 242 by 80, Current and max aligned right: the number's box (" .. g.powerText.x .. " to " .. g.powerText.x + g.powerText.w
		.. ", centred at " .. Mid(g.powerText) .. ") does not end before the current/max on the bar's row")
end

-- Two places the sweeps reach through the geometry with the settings the layout hands it at 200 by 90: a fitted slab
-- 120 by 52 whose level shares the name row puts the number on the bar from where the lane starts, without its sign,
-- not across the whole bar under the medallion's edge; and an unfitted slab 120 by 71 at interface size 0.6 keeps it
-- on the name row after the name, not below the name where the bar sits too close to it.
local function Direct(f, apply, width, height)
	local b = L.Build(f)
	local cap = L.Capture(b, 200, 90, function() apply(b) end)
	return b.raw(L.Copy(cap.s), width, height, cap.fs)
end
do
	local g = Direct(FORMS[1], function(b) b.K.Options.Write("UnitFrames", "singleSlabLevel", false) end, 120, 52)
	Check(g.powerBare and g.powerText.x >= g.lane.x - EPS and Mid(g.powerText) >= g.power.y - EPS and Mid(g.powerText) <= g.power.y + g.power.h + EPS,
		FORMS[1].name .. " 120 by 52, level on the name row: the number (" .. g.powerText.x .. ", centred at " .. Mid(g.powerText)
		.. ", bare " .. tostring(g.powerBare) .. ") is not on the bar from the lane's start at " .. g.lane.x .. ", without its sign")
end
do
	local g = Direct(FORMS[2], function(b) b.K.Scale.SetAuto(false); b.K.Scale.SetUserScale(0.6) end, 120, 71)
	Check(g.powerText.x >= g.name.x + g.name.w - EPS and math.abs(Mid(g.powerText) - Mid(g.name)) < g.name.h / 2,
		FORMS[2].name .. " 120 by 71 at interface size 0.6, laid out from 200 by 90: the number (" .. g.powerText.x .. ", " .. Mid(g.powerText)
		.. ") is not on the name row after the name (ending at " .. g.name.x + g.name.w .. ", centred at " .. Mid(g.name) .. ")")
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
local carried = Place(card, 200, 90, { ["focus.powerDetachWidth"] = 600, ["focus.powerText"] = "both" })
Check(carried.powerText.x + carried.powerText.w > 200 + EPS and carried.powerText.x + carried.powerText.w <= carried.power.x + carried.power.w + EPS,
	card.name .. ", bar 600 wide, format both: the number's box ends at " .. carried.powerText.x + carried.powerText.w
	.. ", not on the bar past the 200-unit frame (the bar ends at " .. carried.power.x + carried.power.w .. ")")
do
	local g = Place(FORMS[1], 120, 30, { ["focus.fonts.name.size"] = 32, ["focus.name"] = false, ["focus.level"] = false, ["focus.healthText"] = "none", ["focus.castbar"] = false })
	Check(g.health.y >= -EPS and g.power.y >= -EPS, FORMS[1].name .. " 120 by 30, name off at font 32: the bars start at " .. g.health.y .. " and " .. g.power.y .. ", above the frame, for a name row nothing draws")
end
do
	local f = FORMS[7]
	local b = L.Build(f)
	for key, value in pairs({ ["focus.castbar"] = false, ["focus.portrait"] = false, ["focus.healthText"] = "none", ["focus.fonts.name.size"] = 24, ["focus.fonts.power.size"] = 20 }) do
		b.K.Options.Write("UnitFrames", key, value)
	end
	b.env._units.focus.marker = 5
	b.K.Layout.Set("unitframes.focus", "width", 161)
	b.K.Layout.Set("unitframes.focus", "width", 160)
	b.K.Layout.Set("unitframes.focus", "height", 30)
	b.env.RunTimers()
	b.env.SetCallLog(true)
	b.env.FireEvent("RAID_TARGET_UPDATE")
	b.env.FireEvent("UNIT_POWER_UPDATE", "focus", "MANA")
	b.env.RunTimers()
	local before = U.Shown(b.env, b.view.powerText)
	b.K.Layout.Set("unitframes.focus", "width", 120)
	b.env.RunTimers()
	local narrow, g = U.Shown(b.env, b.view.powerText), b.view.geometry
	Check(g.markedLanes and g.markedBare and not g.powerBare, f.name .. " 120 by 30 with a raid marker: the marked row drops the sign and the unmarked keeps it")
	Check(before == "66%" and narrow == "66", f.name .. " with a raid marker, narrowed from 160 to 120 with no power event: the number reads " .. tostring(before)
		.. " then " .. tostring(narrow) .. ", not 66% then 66 as the marked row drops its sign")
	b.env._units.focus.marker = nil
	b.env.FireEvent("RAID_TARGET_UPDATE")
	b.env.RunTimers()
	local cleared = U.Shown(b.env, b.view.powerText)
	b.env._units.focus.marker = 5
	b.env.FireEvent("RAID_TARGET_UPDATE")
	b.env.RunTimers()
	local marked = U.Shown(b.env, b.view.powerText)
	Check(cleared == "66%" and marked == "66", f.name .. " 120 by 30, the raid marker cleared then set with no power event: the number reads " .. tostring(cleared)
		.. " then " .. tostring(marked) .. ", not 66% in the unmarked row then 66 in the marked one")
	b.K.Layout.Set("unitframes.focus", "width", 160)
	b.env.RunTimers()
	local widened = U.Shown(b.env, b.view.powerText)
	Check(widened == "66%", f.name .. " with a raid marker, widened back to 160 with no power event: the number reads " .. tostring(widened)
		.. ", not 66% as the marked row keeps its sign again")
end

do
	local f = FORMS[3]
	local b = L.Build(f)
	local K, env, view = b.K, b.env, b.view
	K.Scale.SetAuto(false)
	K.Scale.SetUserScale(1)
	K.Theme.SetFontScale(1.15)
	for key, value in pairs({ ["focus.powerText"] = "auto", ["focus.fonts.name.size"] = 32, ["focus.fonts.health.size"] = 9, ["focus.fonts.power.size"] = 20,
		["focus.fonts.level.size"] = 28, ["focus.level"] = false, ["focus.healthText"] = "current", ["focus.castbar"] = true, ["focus.powerTextAlign"] = "LEFT",
		["singleSlabLevel"] = false }) do
		K.Options.Write("UnitFrames", key, value)
	end
	K.Options.Write("UnitFrames", "focus.fonts.power.font", K.Tokens.FontPath("CinzelSemiBold"))
	env._units.focus.name, env._units.focus.power, env._units.focus.powerMax = "Morwenna", 4400, 4400
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	K.Layout.Set("unitframes.focus", "width", 300)
	K.Layout.Set("unitframes.focus", "height", 28)
	env.RunTimers()
	view.uf.holder:SetSize(160, view.uf.holder:GetHeight())
	local room, bound, text = view.geometry.nameRoom, view.name:GetWidth(), view.name:GetUnboundedStringWidth()
	local drawn = bound > 0 and math.min(bound, text) or text
	Check(drawn <= room + EPS, f.name .. " resized from 300 to 160 by one relayout as its name refits: the name draws " .. drawn .. " wide in its " .. room .. "-unit room")
	local once = view.geometry.powerText
	b.ns.Frames.Relayout(view.uf)
	local twice = view.geometry.powerText
	Check(math.abs(once.x - twice.x) < EPS and math.abs(once.w - twice.w) < EPS, f.name .. " resized from 300 to 160 by one relayout as its name refits: the number's box at "
		.. once.x .. ", " .. once.w .. " wide, moves to " .. twice.x .. " on the next relayout, not settled by the first")
end

assert(#faults == 0, #faults .. " places fail:\n  " .. table.concat(faults, "\n  "))
print("ok unitframes focus power places: the compact column, the full plate's row, the slab's own slot and the detached bar's lane, right and left places")
