-- test-unitframes-focus-power-axes.lua: the focus's mana number is drawn whole at every setting the geometry reads. A proxy records each settings key Geometry.Frame reads; every one must be in the axis registry below, with its legal values taken from the focus's settings schema (ranges and choices) or listed where Settings.Snapshot derives it, and the registry must list no key the geometry no longer reads, so a new key fails here until it is walked. Each key is walked from the defaults on the ten focus forms as direct geometry calls over a grid of sizes; the keys that change the text or font the number is measured in are walked through the real layout by test-unitframes-focus-power-scale.lua and test-unitframes-focus-power-fonts.lua. A seeded random product of the walked keys at random sizes follows. Every call must show the bar and give the number a box at least as wide as its widest value measures in the font it is drawn in and as tall as that font. Codex's review r2 of PR #1163 found four supported settings that hid or clipped it: a Frames plate 120 by 71 and 120 by 160 at interface size 0.6, and a Frames card 200 by 90 with its power bar apart above at 28 and 8 units wide.
local L = dofile("Tools/regression/focus_power_lib.lua")
local FORMS = L.FORMS

-- Every settings key Geometry.Frame reads. "schema": a focus setting; its values come from its settings schema row.
-- "measured": a schema setting that changes the text or font the layout measures the number in, walked through the
-- layout by the fonts test. "layout": set by the layout from other settings and walked through them. A table:
-- derived by Settings.Snapshot; its values.
local REGISTRY = {
	healthText = "schema", healthHeight = "schema", healthDecimal = { false, true, 2 }, healthValues = { false, true },
	power = "layout", powerText = "measured", powerPercentSign = "schema", powerHeight = "schema", powerAbove = "schema",
	powerDetach = "schema", powerDetachWidth = "schema", powerDetachX = "schema", powerDetachY = "schema",
	name = "schema", level = "schema", portrait = "schema", portraitShape = "schema", portraitSide = "schema",
	raidMarker = { true, false }, markerSize = { 0, 24, 48 }, iconSize = { 8, 16, 32 },
	auraPosition = { "CENTER", "BELOW", "ABOVE", "RIGHT", "LEFT", "SIDE" }, auras = { true, false }, rowsAbove = { true, false },
	auraSize = { 12, 28, 48 }, auraColumns = { 1, 6, 12 }, auraSpacing = { 0, 4, 12 },
	castbar = { true, false }, cardCast = { 8, 16, 32 }, castbarWidth = { 0, 40, 400 }, singleSlabLevel = { true, false },
	["fonts.power.size"] = "measured", ["fonts.level.size"] = "measured", ["fonts.name.size"] = "schema", ["fonts.health.size"] = "schema", ["fonts.cast.size"] = { 8, 12, 20, 32 },
	fonts = "layout", ["fonts.power"] = "layout", ["fonts.level"] = "layout", ["fonts.name"] = "layout", ["fonts.health"] = "layout", ["fonts.cast"] = "layout",
	form = "layout", kind = "layout", fittedSlabs = "layout", powerChosen = "layout", textFloor = "layout", number = "layout", levelWidth = "layout", drawn = "layout", pixel = "layout", castLane = "layout",
}
local PRODUCT = 2000

-- The same seeded sequence on every platform: Park and Miller's generator stays exact in a double.
local seed = 20261208
local function Pick(n)
	seed = seed * 16807 % 2147483647
	return seed % n + 1
end

-- Reads through a proxy, recording every key as "<key>" or "fonts.<text>.<key>".
local read = {}
local function Logged(t, prefix)
	return setmetatable({}, {
		__index = function(_, k)
			local path = prefix .. tostring(k)
			read[path] = true
			local v = t[k]
			if type(v) == "table" and (path == "fonts" or prefix == "fonts.") then return Logged(v, path .. ".") end
			return v
		end,
		__newindex = function(_, k, v) t[k] = v end,
	})
end
local function Read(s) return Logged(s, "") end

local failures = {}

-- Codex r2's four cases, in the real layout.
local function Live(f, u, w, h, writes)
	local b = L.Build(f)
	local cap = L.Capture(b, w, h, function()
		b.K.Scale.SetUserScale(u)
		for key, value in pairs(writes or {}) do b.K.Options.Write("UnitFrames", key, value) end
	end)
	local fault = L.Fault(b.view.geometry, cap.s, cap) or (not b.view.powerText:IsShown() and "the number is hidden") or nil
	return fault and string.format("%s %dx%d at interface size %.1f%s: %s", f.name, w, h, u,
		writes and ", power bar above " .. writes["focus.powerDetachWidth"] .. " wide" or "", fault)
end
local review = {}
for _, case in ipairs({ { FORMS[7], 0.6, 120, 71 }, { FORMS[7], 0.6, 120, 160 },
	{ FORMS[9], 1.0, 200, 90, { ["focus.powerDetachWidth"] = 28 } }, { FORMS[9], 1.0, 200, 90, { ["focus.powerDetachWidth"] = 8 } } }) do
	review[#review + 1] = Live(case[1], case[2], case[3], case[4], case[5])
end
if #review > 0 then failures[#failures + 1] = #review .. " of Codex r2's four cases hide or clip the number:\n  " .. table.concat(review, "\n  ") end

local tally, measuredOff = L.Tally(), {}
for _, f in ipairs(FORMS) do
	local b = L.Build(f)
	local base = L.Capture(b, 200, 90)
	-- The layout measures every text the number's format can write, in the font it draws it in, and hands the widest,
	-- rounded up to the frame's pixel grid, to the geometry.
	local n = base.s.number
	local digit, lead, digitW, leadW = "0", "1", -1, -1
	for d = 0, 9 do
		local w = L.Need(tostring(d), base.path, base.size)
		if w > digitW then digit, digitW = tostring(d), w end
		if d > 0 and w > leadW then lead, leadW = tostring(d), w end
	end
	local _, bareTexts = b.ns.Format.Widest(base.s.powerText, digit, lead)
	local widest = 0
	for _, text in ipairs(bareTexts) do widest = math.max(widest, L.Need(text, base.path, base.size)) end
	local px = b.K.Widgets.Border(b.view.parent)
	if not (n and n.size == base.size and math.abs(n.bare - math.ceil(widest / px - 1e-6) * px) < 1e-6) then
		measuredOff[#measuredOff + 1] = f.name
	end
	local walked = {}
	for key, kind in pairs(REGISTRY) do
		local values = kind == "schema" and L.SchemaValues(b.ns, key) or type(kind) == "table" and kind or nil
		if values then walked[#walked + 1] = { key = key, values = values } end
	end
	table.sort(walked, function(a, c) return a.key < c.key end)
	for _, axis in ipairs(walked) do
		for _, value in ipairs(axis.values) do
			L.Walk(b, base, axis.key .. " " .. tostring(value), { [axis.key] = value }, L.GRID_W, L.GRID_H, tally, Read)
		end
	end
	-- A seeded random product of every walked key at a random size inside the focus's limits, where two settings
	-- that each leave room meet.
	for _ = 1, PRODUCT do
		local set, parts = {}, {}
		for _, axis in ipairs(walked) do
			set[axis.key] = axis.values[Pick(#axis.values)]
			parts[#parts + 1] = axis.key .. "=" .. tostring(set[axis.key])
		end
		L.Walk(b, base, "random " .. table.concat(parts, " "), set, { 119 + Pick(522) }, { 19 + Pick(142) }, tally, Read)
	end
	assert(#b.env._errors == 0 and b.K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(b.env._errors[1]))
end

-- The registry is exact: the geometry reads no key it does not list, and reads every key it lists.
local unknown, unread = {}, {}
for key in pairs(read) do if REGISTRY[key] == nil then unknown[#unknown + 1] = key end end
for key in pairs(REGISTRY) do if not read[key] then unread[#unread + 1] = key end end
table.sort(unknown)
table.sort(unread)
if #unknown > 0 then failures[#failures + 1] = "Geometry.Frame reads settings keys the axis registry does not list, so no test walks them: " .. table.concat(unknown, ", ") end
if #unread > 0 then failures[#failures + 1] = "the axis registry lists keys Geometry.Frame no longer reads: " .. table.concat(unread, ", ") end
if #measuredOff > 0 then failures[#failures + 1] = "the layout does not hand the geometry the number's measured widths in its drawn font on: " .. table.concat(measuredOff, ", ") end
if tally.count > 0 then failures[#failures + 1] = tally.Report() end
assert(#failures == 0, #failures .. " checks fail:\n" .. table.concat(failures, "\n"))

-- Positive controls: a key the registry does not list is reported, and the judge sees a clipped box.
read.notASetting = true
local caught = false
for key in pairs(read) do if REGISTRY[key] == nil then caught = true end end
assert(caught, "positive control: an unlisted key is reported")
assert(L.Fault({ form = "plate", power = { w = 10, h = 4 }, powerText = { w = 5, h = 20 } }, { power = true, powerText = "percent", powerPercentSign = true },
	{ path = "SourceSans3Semibold", size = 12 }), "positive control: a 5-unit box for 100% is a fault")
print("ok unitframes focus power axes: " .. tally.checked .. " settings on " .. #FORMS .. " focus forms draw the number whole; every key Geometry.Frame reads is in the registry and walked")
