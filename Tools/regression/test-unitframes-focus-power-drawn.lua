-- test-unitframes-focus-power-drawn.lua: what the focus frame draws once its Power bar is on, judged from the FontStrings' own anchors after the real layout rather than from the geometry's rectangles. Emma, a druid, keeps a mage at full mana (4400 of 4400) as her focus. Each case is a finding from Codex's reviews r3 and r4 of PR #1163, the interrogate run after r3 or a drawn grid over sizes, fonts, interface and text sizes and casts, and each judges the whole contract: the bar and the number show; the name shows wherever it shows with the Power bar off at the same size and settings (it may shorten to a letter and an ellipsis); the number's glyph run meets no other shown text's (name, health text, health detail, level, caption, the medallion's level plaque, the slab's inline level, a casting focus's spell name; only the spell name may meet it, and only where no height inside the frame clears it and the frame's own texts); its centre line lies inside the frame, top to bottom, wherever a height inside clears the frame's own texts; a mana percentage is drawn whole (its box holds the shown text's measured width and the client does not truncate it); a wider format holds at least its first value's widest text where that fits inside the frame, otherwise runs to the frame's edge for the client to shorten, and is whole where the case asks it to be; and the number's glyphs stay inside the frame, unless a name, power or level font of 28 or more leaves no room beside the name, where they cross its edge away from the name, or the number rides a detached bar the player made wider than the frame. A glyph run is the shown text's measured width placed in the FontString's box by its justification, and its band the box's centre plus and minus 0.35 of the size it draws, as test-unitframes-focus-power-glyphs.lua measures from the geometry.
local L = dofile("Tools/regression/focus_power_lib.lua")
local U, D, FORMS = L.U, L.D, L.FORMS

local EPS = 0.01
local PERCENT = { auto = true, percent = true }

local MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 4400, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }

local function Plain(env, value)
	if env.issecretvalue(value) then return env.Reveal(value) end
	return value
end

local function Strip(text)
	return ((text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- A region's drawn rect in the frame's units, x measured from the frame's left edge, and the ratio of its scale
-- to the frame's.
local function Rect(env, region, frame)
	local own, base = Plain(env, region:GetEffectiveScale()), Plain(env, frame:GetEffectiveScale())
	local left, right = Plain(env, region:GetLeft()), Plain(env, region:GetRight())
	local top, bottom = Plain(env, region:GetTop()), Plain(env, region:GetBottom())
	local origin = Plain(env, frame:GetLeft())
	if not (left and right and top and bottom and origin) then return nil end
	local k = own / base
	return { left = left * k - origin, right = right * k - origin, top = top * k, bottom = bottom * k, k = k }
end

-- The stub keeps the last text SetText wrote and measures it for IsTruncated; SetFormattedText, which writes a
-- percentage, leaves that text behind, so IsTruncated is read only when SetText wrote the shown text.
local function SetTextWrote(text)
	for i = #text._calls, 1, -1 do
		local method = text._calls[i].method
		if method == "SetText" then return true end
		if method == "SetFormattedText" then return false end
	end
	return false
end

-- What a shown FontString draws: its text, its box and the glyph run inside it, or nil when it draws nothing.
local function Run(env, text, frame)
	if not (text and text:IsVisible()) then return nil end
	local shown = Strip(U.Shown(env, text))
	local r = shown ~= "" and Rect(env, text, frame)
	if not (r and r.right - r.left > 0) then return nil end
	local path, size = text:GetFont()
	size = Plain(env, size)
	local box, need = r.right - r.left, D.TextWidth(shown, path, size) * r.k
	local w = math.min(need, box)
	local justify = text:GetJustifyH() or "CENTER"
	local x = justify == "LEFT" and r.left or justify == "RIGHT" and r.right - w or (r.left + r.right - w) / 2
	local centre, band = (r.top + r.bottom) / 2, 0.35 * size * r.k
	return { x0 = x, x1 = x + w, y0 = centre - band, y1 = centre + band, text = shown, box = box, need = need, left = r.left, right = r.right,
		truncated = SetTextWrote(text) and text:IsTruncated(), path = path, size = size, k = r.k }
end

local function Meet(a, b)
	return math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > EPS and math.min(a.y1, b.y1) - math.max(a.y0, b.y0) > EPS
end

-- A text shows when its box holds at least its first letter and an ellipsis, as the client shortens it.
local function Shows(run)
	if not run then return false end
	local least = D.TextWidth(run.text:sub(1, 1) .. "...", run.path, run.size) * run.k
	return run.box + EPS >= math.min(run.need, least)
end

-- The least a wide format must show wherever its value goes: its widest leading digit and an ellipsis, as the layout
-- measures it. A box that holds "1..." but not "4..." shows 4,400 mana as an ellipsis alone.
local function Least(run)
	local most = 0
	for d = 1, 9 do most = math.max(most, D.TextWidth(d .. "...", run.path, run.size)) end
	return most * run.k
end

local function Whole(run)
	return run.box + EPS >= run.need and not run.truncated
end

-- Every other text the frame can draw, by name, for this view.
local function Others(view)
	local m, cb = view.medallion, view.castbar
	return {
		{ "name", view.name }, { "health text", view.healthText }, { "health detail", view.healthSub },
		{ "level", view.levelText }, { "caption", view.caption }, { "level plaque", m and m.levelText },
		{ "inline level", view.slabLevel }, { "spell name", cb and cb.text },
	}
end

local function Lay(b, w, h)
	local K, env = b.K, b.env
	K.Layout.Set("unitframes.focus", "width", w + 1)
	K.Layout.Set("unitframes.focus", "width", w)
	K.Layout.Set("unitframes.focus", "height", h)
	env.RunTimers()
	env.FireEvent("UNIT_POWER_UPDATE", "focus", "MANA")
	env.FireEvent("UNIT_HEALTH", "focus")
	env.FireEvent("RAID_TARGET_UPDATE")
	env.RunTimers()
end

-- Whether a height inside the frame holds the number's glyph band clear of every text in texts whose box shares the
-- number's box columns. Boxes, not glyph runs: a name or a spell name may run the whole width of its box, so the
-- layout keeps clear of the box. Clear means 3 pixels apart: the layout leaves 1.5 pixels for the pixel grid, and
-- snapping moves each of two drawn centres up to 0.75 pixels from where the layout put it, so any height clear by
-- that much here is one the layout sees as clear (Frames card A2-8 has 1.63 pixels drawn, and the layout none).
-- centreOnly: the glyph band may reach past the frame's top or bottom, and only its centre line must lie inside, by
-- the 1.5 pixels the layout keeps from the frame's edges (review r10: a slab shorter than the number's glyphs).
local function RoomInside(b, number, texts, fr, centreOnly)
	local pixel = b.K.Widgets.Border(b.view.parent)
	local slack = 3 * pixel + EPS
	local half = (number.y1 - number.y0) / 2
	local edge = centreOnly and 1.5 * pixel or half
	local near = {}
	for _, run in ipairs(texts) do
		if math.min(number.right, run.right) - math.max(number.left, run.left) > EPS then near[#near + 1] = run end
	end
	local function Clear(centre)
		if centre - edge < fr.bottom - EPS or centre + edge > fr.top + EPS then return false end
		for _, run in ipairs(near) do
			if math.min(centre + half, run.y1) - math.max(centre - half, run.y0) > -slack + 2 * EPS then return false end
		end
		return true
	end
	if Clear(fr.bottom + edge) or Clear(fr.top - edge) then return true end
	for _, run in ipairs(near) do
		if Clear(run.y0 - half - slack) or Clear(run.y1 + half + slack) then return true end
	end
	return false
end

-- A region's drawn rect as Rect gives it, or from its left edge, top and size where it is placed by one point.
local function Box(env, region, frame)
	local r = Rect(env, region, frame)
	if r then return r end
	local left, top = Plain(env, region:GetLeft()), Plain(env, region:GetTop())
	local w, h = Plain(env, region:GetWidth()), Plain(env, region:GetHeight())
	if not (left and top and w and h) then return nil end
	local k = Plain(env, region:GetEffectiveScale()) / Plain(env, frame:GetEffectiveScale())
	local origin = Plain(env, frame:GetLeft())
	return { left = left * k - origin, right = (left + w) * k - origin, top = top * k, bottom = (top - h) * k, k = k }
end

-- Whether a free run of the number's row inside the frame is wider than need by 3 pixels, the snapping allowance, apart from every text box whose glyph
-- band comes within 3 pixels of the number's (the layout's 1.5 for the pixel grid, and 0.75 that snapping moves each
-- of two centres, as RoomInside) and from the portrait, medallion and raid marker beside it. Boxes, not glyph runs: a name may run the
-- whole width of its box. The name keeps the room the contract reserves for it even where its text is shorter: its
-- floor of 2 ems at the size it draws, and on a slab whose level shares its row, the level's column (a 6-unit gap and
-- 1.9 ems of the level's drawn size), then the 4-unit gap before the number.
local function RoomInRow(b, number, width, need)
	local env, view, frame = b.env, b.view, b.view.button
	local taken, slack = {}, 3 * b.K.Widgets.Border(view.parent)
	local function Take(left, right) taken[#taken + 1] = { math.max(0, left), math.min(width, right) } end
	local function Meets(top, bottom) return math.min(number.y1, top) - math.max(number.y0, bottom) > -slack end
	for _, other in ipairs(Others(view)) do
		local run = Run(env, other[2], frame)
		if run and Meets(run.y1, run.y0) then Take(run.left - 2, run.right + 2) end
	end
	local name = Run(env, view.name, frame)
	if name and Meets(name.y1, name.y0) then
		local level = view.slabLevel and Run(env, view.slabLevel, frame)
		local reserved = 2 * name.size * name.k + (level and 6 + 1.9 * level.size * level.k or 0) + 4
		Take(name.left, name.left + reserved)
	end
	for _, key in ipairs({ "portraitFrame", "medallion", "marker" }) do
		local region = view[key]
		local r = region and region:IsVisible() and Box(env, region, frame)
		if r and Meets(r.top, r.bottom) then Take(r.left, r.right) end
	end
	table.sort(taken, function(p, q) return p[1] < q[1] end)
	local free = 0
	for _, span in ipairs(taken) do
		if span[1] - free >= need + slack then return true end
		free = math.max(free, span[2])
	end
	return width - free >= need + slack
end

-- The faults in what the frame draws now. nameOff: the name shows with the Power bar off; whole: a wide format
-- must be whole here too; inside: the frame holds the number inside it on some row, so it must not cross an edge; clear: a casting focus's spell name must not meet the number, as the layout has room for it
-- that the 3-pixel judgement cannot see; marked: the name beside a raid marker keeps clear of the health text, where a
-- compact plate lays its row out again for the marker.
local function Judge(b, nameOff, whole, clear, marked, inside)
	local env, view, faults = b.env, b.view, {}
	local frame = view.button
	local fr = Rect(env, frame, frame)
	local bar = view.power and view.power:IsVisible() and Rect(env, view.power, frame)
	if not (bar and bar.right - bar.left > 0 and bar.top - bar.bottom > 0) then faults[#faults + 1] = "the Power bar does not show" end
	if nameOff and not Shows(Run(env, view.name, frame)) then faults[#faults + 1] = "the name shows with the Power bar off, not on" end
	local nameRun, healthRun = Run(env, view.name, frame), Run(env, view.healthText, frame)
	if marked and view.geometry.markedLanes and nameRun and healthRun and Meet(nameRun, healthRun) then
		faults[#faults + 1] = string.format("the name %q (x %.2f to %.2f) meets the health text %q (x %.2f to %.2f)", nameRun.text,
			nameRun.x0, nameRun.x1, healthRun.text, healthRun.x0, healthRun.x1)
	end
	local number = Run(env, view.powerText, frame)
	if not number then
		faults[#faults + 1] = "the number does not show"
		return faults
	end
	if not Shows(number) then
		faults[#faults + 1] = string.format("%q's box is %.2f, too narrow for its first character and an ellipsis", number.text, number.box)
	end
	-- The number shows the sign the layout picked for the row it draws in, whatever came before it (review r8: a raid
	-- marker set or cleared with no power event), and a percentage keeps its sign only in a box that holds 100%.
	local format, pixel = b.K.Options.Read("UnitFrames", "focus.powerText"), b.K.Widgets.Border(view.parent)
	local widest = L.WIDEST[format]
	if widest and widest[1] ~= widest[2] and b.K.Options.Read("UnitFrames", "focus.powerPercentSign") then
		local g, bare = view.geometry, view.geometry.powerBare == true
		if g.markedLanes and view.markerCut then bare = g.markedBare == true end
		local signed = number.text:find("%", 1, true) ~= nil
		if signed == bare then
			faults[#faults + 1] = string.format("%q shows %s where its row %s", number.text, signed and "a sign" or "no sign", bare and "drops it" or "keeps it")
		end
		local need = D.TextWidth(widest[1], number.path, number.size) * number.k
		if signed and PERCENT[format] and number.box + pixel < need then
			faults[#faults + 1] = string.format("%q keeps its sign in a box of %.2f, under the %.2f %s needs", number.text, number.box, need, widest[1])
		end
	end
	-- A casting focus's spell name may meet the number only where no height inside the frame clears it and the frame's
	-- own texts, and then the number keeps clear of those (review r4: a slab too short for every text at its size).
	local own, all = {}, {}
	for _, other in ipairs(Others(view)) do
		local run = Run(env, other[2], frame)
		if run then
			all[#all + 1] = run
			if other[1] ~= "spell name" then own[#own + 1] = run end
		end
	end
	local roomForAll = RoomInside(b, number, all, fr)
	for _, other in ipairs(Others(view)) do
		local run = Run(env, other[2], frame)
		if run and Meet(number, run) and (other[1] ~= "spell name" or roomForAll or clear) then
			faults[#faults + 1] = string.format("%q (x %.2f to %.2f) meets the %s %q (x %.2f to %.2f)", number.text,
				number.x0, number.x1, other[1], run.text, run.x0, run.x1)
		end
	end
	if PERCENT[format] or whole then
		if not Whole(number) then
			faults[#faults + 1] = string.format("%q needs %.3f, its box is %.3f%s", number.text, number.need, number.box,
				number.truncated and " and the client truncates it" or "")
		end
	else
		local first = L.WIDEST.current[1]
		local least = D.TextWidth(first, number.path, number.size) * number.k
		local left, right = math.min(0, bar and bar.left or 0), math.max(fr.right - fr.left, bar and bar.right or 0)
		local toEdge = number.left <= left + EPS or number.right >= right - EPS
		if number.box + EPS < least and not (toEdge and not RoomInRow(b, number, fr.right - fr.left, least)) then
			faults[#faults + 1] = string.format("%q's box is %.3f, under the %.3f its first value %q needs", number.text, number.box, least, first)
		end
	end
	-- Its centre line lies between the frame's top and bottom, a cast bar attached under it included, wherever a
	-- centre inside clears the frame's own texts, even where its glyphs then reach past the frame (review r10).
	-- Centred on a bar near the frame's edge, a font taller than the bar may still reach past that edge, as the box
	-- keeps its font's height (Codex r2).
	local centre = (number.y0 + number.y1) / 2
	if (centre > fr.top + EPS or centre < fr.bottom - EPS) and RoomInside(b, number, own, fr, true) then
		faults[#faults + 1] = string.format("%q's centre line is at %.2f, outside the frame's %.2f to %.2f", number.text,
			centre - fr.bottom, 0, fr.top - fr.bottom)
	end
	-- The number crosses the frame's left or right edge, by more than the pixel the grid may move an edge, only where no
	-- free run of its row holds what it must show (a percentage whole; a wider format its widest leading digit and an
	-- ellipsis, as it otherwise stops at the edge for the client to shorten), and then only on the side away from the
	-- name and its level; or where it rides a detached bar the player made wider than the frame, inside that bar.
	local width = fr.right - fr.left
	if number.x0 < -pixel - EPS or number.x1 > width + pixel + EPS then
		local name = Run(env, view.name, frame)
		local level = view.slabLevel and Run(env, view.slabLevel, frame)
		local span = name or level
		if name and level then span = { x0 = math.min(name.x0, level.x0), x1 = math.max(name.x1, level.x1) } end
		local away = not span or number.x0 >= span.x1 - EPS or number.x1 <= span.x0 + EPS
		local onWideBar = bar and (bar.left < -EPS or bar.right > width + EPS) and number.x0 >= bar.left - EPS and number.x1 <= bar.right + EPS
		local keepsWhole = PERCENT[format] or whole
		local need = keepsWhole and number.need or Least(number)
		if inside or not ((away and not RoomInRow(b, number, width, need)) or onWideBar) then
			faults[#faults + 1] = string.format("%q runs %.2f to %.2f, outside the frame's 0 to %.2f", number.text, number.x0, number.x1, width)
		end
	end
	return faults
end

local function Write(b, key, value) b.K.Options.Write("UnitFrames", key, value) end

-- Settings written as "focus.<key>" or a module key, put back after the case.
local function Set(b, writes)
	local before = {}
	for i, w in ipairs(writes) do
		before[i] = { w[1], b.K.Options.Read("UnitFrames", w[1]) }
		Write(b, w[1], w[2])
	end
	return function() for i = #before, 1, -1 do Write(b, before[i][1], before[i][2]) end end
end

local function Fixed(b)
	local auto, user = b.K.Scale.IsAuto(), b.K.Scale.UserScale()
	b.K.Scale.SetAuto(false)
	b.K.Scale.SetUserScale(1)
	return function() b.K.Scale.SetAuto(auto); b.K.Scale.SetUserScale(user) end
end

local function Sized(interface, text)
	return function(b)
		local auto, user, fonts = b.K.Scale.IsAuto(), b.K.Scale.UserScale(), b.K.Theme.FontScale()
		b.K.Scale.SetAuto(false)
		b.K.Scale.SetUserScale(interface)
		b.K.Theme.SetFontScale(text)
		return function()
			b.K.Theme.SetFontScale(fonts)
			b.K.Scale.SetAuto(auto)
			b.K.Scale.SetUserScale(user)
		end
	end
end

local function Cast(b)
	b.env._time = 1
	b.env._units.focus.cast = { name = "Frostbolt", texture = 135846, start = 1000, finish = 3500, spellID = 116 }
	b.env.FireEvent("UNIT_SPELLCAST_START", "focus", "Cast-1", 116)
	b.env.RunTimers()
	return function()
		b.env._units.focus.cast = nil
		b.env.FireEvent("UNIT_SPELLCAST_STOP", "focus", "Cast-1", 116)
		b.env.RunTimers()
	end
end

local function Range(from, to, step)
	local t = {}
	for v = from, to, step do t[#t + 1] = v end
	return t
end

-- Each finding as a case: its form, size (h may list heights), settings, power font face, unit values, a setup
-- that returns its undo, the full mana pools it walks and whether a wide format must be whole.
local CASES = {
	{ id = "R1", form = 7, w = 120, h = 30, what = "Auto off, interface size 1, cast bar off, power font PT Serif 14, no percent sign",
		writes = { { "focus.castbar", false }, { "focus.fonts.power.size", 14 }, { "focus.powerPercentSign", false } },
		font = "PTSerifRegular", setup = Fixed },
	{ id = "R2", form = 7, w = 120, h = 30, what = "format both, power font 32",
		writes = { { "focus.powerText", "both" }, { "focus.fonts.power.size", 32 } } },
	{ id = "R3", form = 6, w = 200, h = 36, what = "Above the health bar, power font 32",
		writes = { { "focus.powerAbove", true }, { "focus.fonts.power.size", 32 } } },
	{ id = "A2-1", form = 7, w = 160, h = 30, what = "format current, power font Cinzel SemiBold 20", whole = true,
		writes = { { "focus.powerText", "current" }, { "focus.fonts.power.size", 20 } }, font = "CinzelSemiBold",
		pools = Range(10000, 19900, 100) },
	{ id = "A2-2", form = 7, w = 242, h = 80, what = "current and max, health font 6, power font 11, all values 80, number right",
		writes = { { "focus.powerText", "currentMax" }, { "focus.fonts.health.size", 6 }, { "focus.fonts.power.size", 11 },
			{ "focus.powerTextAlign", "RIGHT" } },
		unit = { health = 80, healthMax = 80, power = 80, powerMax = 80 } },
	{ id = "A2-2", form = 7, w = 242, h = 80, what = "current and max, health font 6, power font 11, all values 80, number left",
		writes = { { "focus.powerText", "currentMax" }, { "focus.fonts.health.size", 6 }, { "focus.fonts.power.size", 11 },
			{ "focus.powerTextAlign", "LEFT" } },
		unit = { health = 80, healthMax = 80, power = 80, powerMax = 80 } },
	{ id = "A2-4", form = 6, w = 200, h = Range(24, 40, 1), what = "defaults" },
	{ id = "A2-5", form = 1, w = 140, h = 64, what = "level on the name row, level font 28",
		writes = { { "singleSlabLevel", false }, { "focus.fonts.level.size", 28 } } },
	{ id = "A2-7", form = 1, w = 120, h = 48, what = "format both, level font 32",
		writes = { { "focus.powerText", "both" }, { "focus.fonts.level.size", 32 } } },
	{ id = "A2-7", form = 1, w = 120, h = 48, what = "format both, level on the name row, level font 9",
		writes = { { "focus.powerText", "both" }, { "singleSlabLevel", false }, { "focus.fonts.level.size", 9 } } },
	{ id = "A1-F1", form = 1, w = 120, h = 52, what = "format both", writes = { { "focus.powerText", "both" } } },
	{ id = "A1-F2", form = 1, w = 163, h = 88, what = "format both, level font 32",
		writes = { { "focus.powerText", "both" }, { "focus.fonts.level.size", 32 } } },
	{ id = "A1-F3", form = 5, w = 196, h = 84, what = "Above the health bar, power font 16",
		writes = { { "focus.powerAbove", true }, { "focus.fonts.power.size", 16 } } },
	{ id = "A1-F4", form = 2, w = 140, h = 46, what = "health font 24, level font 24",
		writes = { { "focus.fonts.health.size", 24 }, { "focus.fonts.level.size", 24 } } },
	{ id = "A1-F5", form = 4, w = 120, h = 104, what = "current and max", writes = { { "focus.powerText", "currentMax" } } },
	{ id = "A1-F6", form = 6, w = 200, h = 32, what = "defaults" },
	{ id = "A1-K2", form = 4, w = 129, h = 28, what = "format both", writes = { { "focus.powerText", "both" } } },
	{ id = "R4-2", form = 7, w = 120, h = 30, setup = Fixed, font = "PTSerifRegular",
		what = "cast bar and health text off, name font 32, power font PT Serif 24: no place inside beside the name's floor",
		writes = { { "focus.castbar", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 32 }, { "focus.fonts.power.size", 24 } } },
	{ id = "R4-2b", form = 9, w = 200, h = 90, setup = Fixed, what = "the bar detached above, 600 units wide",
		writes = { { "focus.powerDetachWidth", 600 } } },
	{ id = "R4-2c", form = 9, w = 200, h = 90, setup = Fixed, what = "the bar detached above, 600 units wide, format both",
		writes = { { "focus.powerDetachWidth", 600 }, { "focus.powerText", "both" } } },
	{ id = "R4-3", form = 1, w = 120, h = 40, font = "PTSerifRegular", what = "health and level fonts 32, the focus casting Frostbolt",
		writes = { { "focus.fonts.health.size", 32 }, { "focus.fonts.level.size", 32 } },
		setup = function(b) local fixed, cast = Fixed(b), Cast(b); return function() cast(); fixed() end end },
	{ id = "G1", form = 1, w = 120, h = 76, setup = Sized(0.6, 1), what = "format both, interface size 0.6: the name row's place past the frame",
		writes = { { "focus.powerText", "both" } } },
	{ id = "G2", form = 4, w = 120, h = 76, setup = Sized(1, 0.8), what = "format both, power font 32, text size 0.8: the first value across the bar",
		writes = { { "focus.powerText", "both" }, { "focus.fonts.power.size", 32 } } },
	{ id = "G3", form = 4, w = 120, h = Range(76, 90, 14), setup = Sized(0.6, 1.3), what = "text size 1.3: compact with the bar on",
		writes = { { "focus.powerText", "auto" } } },
	{ id = "G3", form = 5, w = 120, h = 90, setup = Sized(1, 1.3), what = "text size 1.3: compact with the bar on",
		writes = { { "focus.powerText", "auto" } } },
	{ id = "G3", form = 7, w = 120, h = 76, setup = Sized(1, 1.3), what = "text size 1.3: compact with the bar on",
		writes = { { "focus.powerText", "auto" } } },
	{ id = "R4-3b", form = 4, w = 120, h = 36, clear = true,
		what = "interface size 0.8, health font 20, level and power fonts 32, the focus casting Frostbolt: clear of the cast bar's label",
		writes = { { "focus.fonts.health.size", 20 }, { "focus.fonts.level.size", 32 }, { "focus.fonts.power.size", 32 } },
		setup = function(b) local undo, stop = Sized(0.8, 1)(b), Cast(b); return function() stop(); undo() end end },
	{ id = "R4-3c", form = 7, w = 120, h = 36, clear = true,
		what = "interface size 0.6, health font 20, level and power fonts 28, the focus casting Frostbolt: clear of the cast bar's label",
		writes = { { "focus.fonts.health.size", 20 }, { "focus.fonts.level.size", 28 }, { "focus.fonts.power.size", 28 } },
		setup = function(b) local undo, stop = Sized(0.6, 1)(b), Cast(b); return function() stop(); undo() end end },
	{ id = "R4-3d", form = 1, w = 120, h = 30, what = "interface size 0.6, text size 0.8, the focus casting Frostbolt: a 20-unit frame over its cast lane, texts at the 11-pixel floor",
		setup = function(b) local undo, stop = Sized(0.6, 0.8)(b), Cast(b); return function() stop(); undo() end end },
	{ id = "R5-1", inside = true, form = 2, w = 120, h = 160, setup = Sized(1, 1.3), what = "text size 1.3, level on the name row at 32, Current, max and percentage",
		writes = { { "singleSlabLevel", false }, { "focus.fonts.level.size", 32 }, { "focus.powerText", "both" } } },
	{ id = "R5-2", form = 1, w = 120, h = 40, font = "PTSerifRegular", setup = Sized(1, 1.3),
		what = "text size 1.3, health text off, level on the name row, name font 32, level font 9",
		writes = { { "focus.healthText", "none" }, { "singleSlabLevel", false }, { "focus.fonts.name.size", 32 }, { "focus.fonts.level.size", 9 } } },
	{ id = "R5-3", form = 7, w = 120, h = 30, font = "PTSerifRegular", setup = Fixed,
		what = "cast bar and health text off, name and power font 26: no free run of the row holds the number",
		writes = { { "focus.castbar", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 26 }, { "focus.fonts.power.size", 26 } } },
	{ id = "I5-1", form = 1, w = 120, h = 52, setup = Fixed, what = "level on the name row, level font 22: the name row holds no number beside the name's floor and the level",
		writes = { { "singleSlabLevel", false }, { "focus.fonts.level.size", 22 } } },
	{ id = "I5-1", form = 1, w = 126, h = 70, setup = Sized(0.6, 1), what = "level on the name row, interface size 0.6",
		writes = { { "singleSlabLevel", false } } },
	{ id = "I5-1", form = 3, w = 120, h = 52, setup = Sized(0.8, 1), what = "Percent, level on the name row at 22, health font 20, power bar 24 tall, cast bar off",
		writes = { { "focus.powerText", "percent" }, { "singleSlabLevel", false }, { "focus.fonts.level.size", 22 }, { "focus.fonts.health.size", 20 }, { "focus.powerHeight", 24 }, { "focus.castbar", false } } },
	{ id = "I5-2", form = 7, w = 130, h = 56, setup = Sized(1, 1.3), what = "power font 27, text size 1.3",
		writes = { { "focus.fonts.power.size", 27 } } },
	{ id = "I5-3", form = 7, w = 120, h = 30, setup = Fixed, unit = { name = "Willowbrook", marker = 5 },
		what = "a 36-unit raid marker on the name, cast bar, portrait and health text off, name font 16, power font 20",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 16 }, { "focus.fonts.power.size", 20 }, { "focus.markerSize", 36 } } },
	{ id = "I5-3b", form = 7, w = 200, h = 30, setup = Fixed, unit = { name = "Willowbrook", marker = 5 }, marked = true,
		what = "a 36-unit raid marker on the name, health text on: the marked name takes its floor from the health text",
		writes = { { "focus.markerSize", 36 } } },
	{ id = "I5-4", form = 7, w = 120, h = 160, setup = Sized(1, 1.3), font = "InterSemiBold",
		what = "name off, portrait on the left, power font 32, text size 1.3: room under the portrait",
		writes = { { "focus.name", false }, { "focus.portrait", true }, { "focus.portraitSide", "LEFT" }, { "focus.fonts.power.size", 32 } } },
	{ id = "R6-1", form = 1, w = 120, h = 30, setup = Sized(1, 1.3), what = "name, level, health text and cast bar off, name font 32, level font 24, Current, max and percentage",
		writes = { { "focus.fonts.name.size", 32 }, { "focus.fonts.level.size", 24 }, { "focus.name", false }, { "focus.level", false }, { "focus.healthText", "none" }, { "focus.castbar", false }, { "focus.powerText", "both" } } },
	{ id = "R6-2", form = 7, w = 120, h = 160, setup = Sized(1, 1.3), font = "PTSerifRegular", unit = { power = 10200, powerMax = 10200 },
		what = "name, health text and cast bar off, portrait left, power font 32, Current and max at 10,200: the row below the portrait holds the first value",
		writes = { { "focus.name", false }, { "focus.portrait", true }, { "focus.portraitSide", "LEFT" }, { "focus.healthText", "none" }, { "focus.castbar", false }, { "focus.fonts.power.size", 32 }, { "focus.powerText", "currentMax" } } },
	{ id = "R6-3", form = 7, w = 120, h = 30, setup = Sized(1, 1.3), font = "PTSerifRegular", unit = { name = "Willowbrook", marker = 5 }, marked = true,
		what = "a 36-unit raid marker, cast bar and portrait off, name font 16, health text Percent at 8, power font 32",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.markerSize", 36 }, { "focus.fonts.name.size", 16 }, { "focus.healthText", "percent" }, { "focus.fonts.health.size", 8 }, { "focus.fonts.power.size", 32 } } },
	{ id = "M6-1", form = 7, w = 120, h = 28, setup = Sized(0.7, 1.15), font = "CinzelSemiBold", unit = { name = "Din", marker = 5 }, marked = true,
		what = "a 42-unit raid marker, name font 20, health text Current at 12, power font 32: the marked name clear of the number",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.markerSize", 42 }, { "focus.fonts.name.size", 20 }, { "focus.healthText", "current" }, { "focus.fonts.health.size", 12 }, { "focus.fonts.power.size", 32 } } },
	{ id = "M6-2", form = 7, w = 120, h = 28, setup = Sized(0.7, 1.15), font = "CinzelSemiBold", unit = { name = "Morwenna", marker = 5 }, marked = true,
		what = "a 48-unit raid marker, name font 18, health text Both at 10, power font 20",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.markerSize", 48 }, { "focus.fonts.name.size", 18 }, { "focus.healthText", "both" }, { "focus.fonts.health.size", 10 }, { "focus.fonts.power.size", 20 } } },
	{ id = "M6-3", form = 7, w = 120, h = 34, setup = Sized(1, 1.15), font = "CinzelSemiBold", unit = { name = "Al", marker = 5 }, marked = true,
		what = "a 42-unit raid marker, health text off, name font 16, power font 20",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.markerSize", 42 }, { "focus.fonts.name.size", 16 }, { "focus.healthText", "none" }, { "focus.fonts.power.size", 20 } } },
	{ id = "M6-4", form = 7, w = 120, h = 30, setup = Fixed, unit = { name = "Willowbrook", marker = 5 }, marked = true,
		what = "the default raid marker, health text off, name font 24, power font 20: the marked row drops the sign, the unmarked keeps it",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 24 }, { "focus.fonts.power.size", 20 } } },
	{ id = "M6-4b", form = 7, w = 120, h = 30, setup = Fixed, unit = { name = "Willowbrook" }, marker = 5, marked = true,
		what = "as M6-4, the marker set once the number is drawn: the number drops its sign with it",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 24 }, { "focus.fonts.power.size", 20 } } },
	{ id = "R8-2", form = 7, w = 120, h = 30, unit = { name = "Din", marker = 5 }, unmark = true, marked = true,
		what = "the default raid marker, health text off, name font 24, power font 20, the marker cleared once the number is drawn: the number takes its sign back with the unmarked row",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 24 }, { "focus.fonts.power.size", 20 } } },
	{ id = "R8-2b", form = 7, w = 120, h = 30, unit = { name = "Din" }, marker = 5, marked = true,
		what = "as R8-2, the marker set once the number is drawn: the number drops its sign with the marked row",
		writes = { { "focus.castbar", false }, { "focus.portrait", false }, { "focus.healthText", "none" }, { "focus.fonts.name.size", 24 }, { "focus.fonts.power.size", 20 } } },
	{ id = "R6-1b", form = 1, w = 120, h = 30, setup = Sized(1, 1.3), what = "name, level, health text and cast bar off, name font 32, Automatic: the number's row below the frame",
		writes = { { "focus.fonts.name.size", 32 }, { "focus.name", false }, { "focus.level", false }, { "focus.healthText", "none" }, { "focus.castbar", false } } },
	{ id = "R8-1", form = 1, w = 120, h = 46, font = "PTSerifRegular", setup = function(b) local undo = Sized(0.6, 1.30)(b); return undo end, unit = { name = "Morwenna", power = 4400, powerMax = 4400 }, what = "a fitted slab 120 by 46 at interface size 0.6 and text size 1.3, level font 6 drawn at the text floor: the inline level keeps the column it draws in", writes = { { "focus.powerText", "currentMax" }, { "focus.fonts.name.size", 20 }, { "focus.fonts.health.size", 32 }, { "focus.fonts.power.size", 20 }, { "focus.fonts.level.size", 6 }, { "focus.name", true }, { "focus.level", true }, { "focus.healthText", "both" }, { "focus.castbar", false }, { "focus.powerAbove", false }, { "singleSlabLevel", false }, { "focus.powerTextAlign", "CENTER" } } },
	{ id = "R9-1", form = 1, cold = 4, into = { { "focus.style", "lumen" } }, intoForm = "slab", w = 120, h = 46, font = "PTSerifRegular", setup = function(b) local undo = Sized(0.6, 1.30)(b); return undo end, unit = { name = "Morwenna", power = 4400, powerMax = 4400 }, what = "as R8-1, its first layout as a slab, switched from a Medallions plate with no resize: a fitted slab 120 by 46 at interface size 0.6 and text size 1.3, level font 6 drawn at the text floor: the inline level keeps the column it draws in", writes = { { "focus.powerText", "currentMax" }, { "focus.fonts.name.size", 20 }, { "focus.fonts.health.size", 32 }, { "focus.fonts.power.size", 20 }, { "focus.fonts.level.size", 6 }, { "focus.name", true }, { "focus.level", true }, { "focus.healthText", "both" }, { "focus.castbar", false }, { "focus.powerAbove", false }, { "singleSlabLevel", false }, { "focus.powerTextAlign", "CENTER" } } },
	{ id = "R9-1b", form = 1, cold = 4, into = { { "focus.style", "lumen" } }, intoForm = "slab", w = 120, h = 46, font = "PTSerifRegular", setup = function(b) local undo = Sized(0.6, 1.30)(b); return undo end, unit = { name = "Mira", power = 4400, powerMax = 4400 }, what = "as R9-1 with a name that fits at its full size, so no refit lays the slab out again: its first layout as a slab, switched from a Medallions plate with no resize: a fitted slab 120 by 46 at interface size 0.6 and text size 1.3, level font 6 drawn at the text floor: the inline level keeps the column it draws in", writes = { { "focus.powerText", "currentMax" }, { "focus.fonts.name.size", 20 }, { "focus.fonts.health.size", 32 }, { "focus.fonts.power.size", 20 }, { "focus.fonts.level.size", 6 }, { "focus.name", true }, { "focus.level", true }, { "focus.healthText", "both" }, { "focus.castbar", false }, { "focus.powerAbove", false }, { "singleSlabLevel", false }, { "focus.powerTextAlign", "CENTER" } } },
	{ id = "R9-2", form = 1, w = 160, h = 24, font = "PTSerifRegular", setup = function(b) local undo = Sized(0.8, 1.30)(b); local stop = Cast(b); return function() stop(); undo() end end, unit = { name = "Willowbrook", power = 80, powerMax = 80 }, what = "a fitted slab 160 by 24, name off, Above on, power font 20 at interface size 0.8 and text size 1.3: the number's centre kept a pixel grid inside the frame", writes = { { "focus.powerText", "auto" }, { "focus.fonts.name.size", 16 }, { "focus.fonts.health.size", 16 }, { "focus.fonts.power.size", 20 }, { "focus.fonts.level.size", 12 }, { "focus.name", false }, { "focus.level", true }, { "focus.healthText", "none" }, { "focus.castbar", false }, { "focus.powerAbove", true }, { "singleSlabLevel", true }, { "focus.powerTextAlign", "RIGHT" } } },
	{ id = "R10-1", form = 3, w = 160, h = 28, from = 240, cold = 5, into = { { "focus.style", "lumen" } }, intoForm = "slab", font = "CinzelSemiBold", setup = function(b) local undo = Sized(1.0, 1.15)(b); return undo end, unit = { name = "Morwenna", power = 4400, powerMax = 4400 }, what = "Birg's strip 160 by 28, switched from Birg's plate with no resize, name font 32 fitted down to its room: the number placed for the name as it draws", writes = { { "focus.powerText", "auto" }, { "focus.fonts.name.size", 32 }, { "focus.fonts.health.size", 9 }, { "focus.fonts.power.size", 20 }, { "focus.fonts.level.size", 28 }, { "focus.name", true }, { "focus.level", false }, { "focus.healthText", "current" }, { "focus.castbar", true }, { "focus.powerAbove", false }, { "singleSlabLevel", false }, { "focus.powerTextAlign", "LEFT" } } },
	{ id = "R10-2", form = 4, w = 130, h = 110, from = 120, font = "CinzelSemiBold", setup = function(b) local undo = Sized(0.8, 1.30)(b); return undo end, unit = { name = "Morwenna", power = 80, powerMax = 80 }, what = "a compact plate 130 by 110 with its portrait on the right above the bar's row, Both in Cinzel 24 at text size 1.3: the room below the portrait holds the number's first value", writes = { { "focus.powerText", "both" }, { "focus.fonts.name.size", 16 }, { "focus.fonts.health.size", 32 }, { "focus.fonts.power.size", 24 }, { "focus.fonts.level.size", 12 }, { "focus.name", true }, { "focus.level", false }, { "focus.healthText", "percent" }, { "focus.castbar", false }, { "focus.powerAbove", false }, { "singleSlabLevel", true }, { "focus.powerTextAlign", "LEFT" }, { "focus.portrait", true }, { "focus.portraitSide", "RIGHT" } } },
	{ id = "R10-3", form = 3, w = 160, h = 28, font = "CinzelSemiBold", setup = function(b) local undo = Sized(1.0, 1.15)(b); return undo end, unit = { name = "Din", power = 4400, powerMax = 4400 }, names = { "Morwenna", "Din" }, what = "Birg's strip 160 by 28, name font 32, the focus swapped from Din to Morwenna and back with no resize: the number placed for the name as each draws", writes = { { "focus.powerText", "auto" }, { "focus.fonts.name.size", 32 }, { "focus.fonts.health.size", 9 }, { "focus.fonts.power.size", 20 }, { "focus.fonts.level.size", 28 }, { "focus.name", true }, { "focus.level", false }, { "focus.healthText", "current" }, { "focus.castbar", true }, { "focus.powerAbove", false }, { "singleSlabLevel", false }, { "focus.powerTextAlign", "LEFT" } } },
	{ id = "R10-4", form = 1, w = 200, h = 24, font = "PTSerifRegular", setup = Sized(1, 1.3), what = "a fitted slab 200 by 24 with name, level, health text and cast bar off, name and level fonts 32, Percent: the number's centre inside the frame though its glyphs are taller", writes = { { "focus.fonts.name.size", 32 }, { "focus.fonts.level.size", 32 }, { "focus.name", false }, { "focus.level", false }, { "focus.healthText", "none" }, { "focus.castbar", false }, { "focus.powerText", "percent" } } },
	{ id = "R11-1", form = 1, w = 160, h = 44, from = 240, unit = { power = 1, powerMax = 4400 }, pools = { 4400 }, what = "a fitted slab resized from 240 to 160 with its name a custom tag of five power percentages and Percent on: the tag stays bound to its lane as the mana fills with no relayout", writes = { { "focus.powerText", "percent" }, { "focus.castbar", false }, { "focus.fonts.name.textFormat", "[pp][pp][pp][pp][pp]" } } },
	{ id = "S7-1", form = 2, w = 100, h = 60, font = "PTSerifRegular", setup = function(b) local undo = Sized(1.0, 1.15)(b); return undo end, unit = { name = "Morwenna", power = 10200, powerMax = 10200 }, what = "an unfitted slab 100 by 60 at text size 1.15, name font 32: the name re-bound to the room the number leaves", writes = { { "focus.powerText", "auto" }, { "focus.fonts.name.size", 32 }, { "focus.fonts.health.size", 6 }, { "focus.fonts.power.size", 12 }, { "focus.fonts.level.size", 12 }, { "focus.name", true }, { "focus.level", false }, { "focus.healthText", "currentMax" }, { "focus.castbar", true }, { "focus.powerAbove", false }, { "singleSlabLevel", true }, { "focus.powerTextAlign", "LEFT" } } },
	{ id = "S8-1", form = 4, w = 120, h = 70, font = "PTSerifRegular", setup = function(b) local undo = Sized(0.8, 1.30)(b); return undo end, unit = { name = "Willowbrook", power = 10200, powerMax = 10200 }, what = "a compact plate 120 by 70 with its portrait, Both at PT Serif 16 and text size 1.3: across the bar where the health text gives way", writes = { { "focus.powerText", "both" }, { "focus.fonts.name.size", 28 }, { "focus.fonts.health.size", 28 }, { "focus.fonts.power.size", 16 }, { "focus.fonts.level.size", 9 }, { "focus.name", true }, { "focus.level", false }, { "focus.healthText", "both" }, { "focus.castbar", true }, { "focus.powerAbove", false }, { "singleSlabLevel", true }, { "focus.powerTextAlign", "LEFT" }, { "focus.portrait", true }, { "focus.portraitSide", "LEFT" } } },
	{ id = "R7-1", form = 7, w = 120, h = 30, setup = Fixed, font = "PTSerifRegular", unit = { name = "Willowbrook", marker = 5 }, marked = true,
		what = "portrait on the left, cast bar and health text off, a 48-unit raid marker, name font 20, Current and max at 24: a digit and an ellipsis at least",
		writes = { { "focus.portrait", true }, { "focus.portraitSide", "LEFT" }, { "focus.castbar", false }, { "focus.healthText", "none" }, { "focus.markerSize", 48 },
			{ "focus.fonts.name.size", 20 }, { "focus.powerText", "currentMax" }, { "focus.fonts.power.size", 24 } } },
	{ id = "S10-1", form = 4, w = 160, h = 70, font = "PTSerifRegular", setup = function(b) local undo = Sized(0.7, 1.15)(b); return undo end, unit = { name = "Din", power = 4400, powerMax = 4400, marker = 5 }, marked = true, what = "a full plate with Above on, level font 32 at text size 1.15 and interface size 0.7: clear of the plate's level text", writes = { { "focus.powerText", "current" }, { "focus.fonts.name.size", 28 }, { "focus.fonts.health.size", 32 }, { "focus.fonts.power.size", 12 }, { "focus.fonts.level.size", 32 }, { "focus.name", true }, { "focus.level", true }, { "focus.healthText", "none" }, { "focus.castbar", true }, { "focus.powerAbove", true }, { "singleSlabLevel", false }, { "focus.powerTextAlign", "RIGHT" }, { "focus.portrait", false }, { "focus.portraitSide", "RIGHT" }, { "focus.markerSize", 36 } } },
	{ id = "A2-8b", form = 6, w = 120, h = 55, clear = true, what = "interface size 0.6, the focus casting Frostbolt: clear of the card's cast line",
		setup = function(b) local undo, stop = Sized(0.6, 1)(b), Cast(b); return function() stop(); undo() end end },
	{ id = "A2-8", form = 6, w = 180, h = 55, what = "power font 32, the focus casting Frostbolt",
		writes = { { "focus.fonts.power.size", 32 } }, setup = Cast },
}

-- A drawn sweep of 480 slab layouts (three slab forms, interface sizes 0.6 to 1, health fonts 20 to 32, level fonts 12
-- to 32) found these: the geometry left the number clear of the health text by less than the two texts' centres move
-- when each is snapped to the pixel grid, up to three quarters of a pixel apiece, so the drawn glyphs met. Each runs
-- with the cast bar on and off: an attached cast bar's lane moves where the number clears, and so which slack decides.
local function Scaled(u)
	return function(b)
		local auto, user = b.K.Scale.IsAuto(), b.K.Scale.UserScale()
		b.K.Scale.SetAuto(false)
		b.K.Scale.SetUserScale(u)
		return function() b.K.Scale.SetAuto(auto); b.K.Scale.SetUserScale(user) end
	end
end
for i, k in ipairs({ { 1, 0.6, 20, 24 }, { 1, 0.6, 24, 12 }, { 1, 0.6, 28, 20 }, { 1, 0.6, 32, 24 }, { 1, 0.7, 28, 12 }, { 1, 0.7, 32, 32 },
	{ 1, 0.8, 24, 20 }, { 2, 0.7, 20, 24 }, { 2, 1.0, 24, 20 }, { 3, 0.7, 20, 12 }, { 3, 0.8, 20, 24 }, { 3, 0.8, 28, 28 } }) do
	for _, cast in ipairs({ true, false }) do
		CASES[#CASES + 1] = { id = "S" .. i .. (cast and "" or "c"), form = k[1], w = 140, h = 46, setup = Scaled(k[2]),
			what = string.format("interface size %.1f, health font %d, level font %d%s", k[2], k[3], k[4], cast and "" or ", cast bar off"),
			writes = { { "focus.fonts.health.size", k[3] }, { "focus.fonts.level.size", k[4] }, { "focus.castbar", cast } } }
	end
end

local function Mage(over)
	local unit = {}
	for k, v in pairs(MAGE) do unit[k] = v end
	for k, v in pairs(over or {}) do unit[k] = v end
	return unit
end

local function Refill(b, pool)
	local unit = b.env._units.focus
	unit.power, unit.powerMax = pool, pool
	b.env.FireEvent("UNIT_MAXPOWER", "focus", "MANA")
	b.env.FireEvent("UNIT_POWER_UPDATE", "focus", "MANA")
	b.env.RunTimers()
end

-- The case's history at one height: its unit's raid marker settled, then laid out at its width, or at the width it
-- names and resized with no power event; then its raid marker set, or cleared, with no power event.
local function Arrive(b, c, h)
	local env = b.env
	env._units.focus.marker = c.unit and c.unit.marker
	env.FireEvent("RAID_TARGET_UPDATE")
	env.RunTimers()
	if c.from then
		Lay(b, c.from, h)
		b.K.Layout.Set("unitframes.focus", "width", c.w)
		env.RunTimers()
	else
		Lay(b, c.w, h)
	end
	if c.marker or c.unmark then
		env._units.focus.marker = c.marker
		env.FireEvent("RAID_TARGET_UPDATE")
		env.RunTimers()
	end
end

-- The focus renamed, as a focus swap does, with no resize and no power event.
local function Rename(b, name)
	b.env._units.focus.name = name
	b.env.FireEvent("PLAYER_FOCUS_CHANGED")
	b.env.RunTimers()
end

-- Whether the name shows, after the case's history and then after each rename it lists.
local function NameShows(b, c)
	local shows = { Shows(Run(b.env, b.view.name, b.view.button)) }
	for i, name in ipairs(c.names or {}) do
		Rename(b, name)
		shows[i + 1] = Shows(Run(b.env, b.view.name, b.view.button))
	end
	return shows
end

-- The faults now and after each rename the case lists, against whether the name showed with the bar off.
local function Renamed(b, c, nameOff, faults)
	local steps = { false }
	for i, name in ipairs(c.names or {}) do steps[i + 1] = name end
	for i, name in ipairs(steps) do
		if name then Rename(b, name) end
		local label = name and ("renamed " .. name .. ": ") or ""
		for _, pool in ipairs(c.pools or { false }) do
			if pool then Refill(b, pool) end
			for _, fault in ipairs(Judge(b, nameOff[i], c.whole, c.clear, c.marked, c.inside)) do
				faults[#faults + 1] = label .. (pool and ("pool " .. pool .. ": ") or "") .. fault
			end
		end
	end
	return faults
end

-- The case's unit and settings on a build.
local function Prepare(b, c)
	local env = b.env
	U.SetUnit(env, "focus", Mage(c.unit))
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
	local writes = {}
	for i, w in ipairs(c.writes or {}) do writes[i] = w end
	if c.font then writes[#writes + 1] = { "focus.fonts.power.font", b.K.Tokens.FontPath(c.font) } end
	local undo = Set(b, writes)
	return undo, c.setup and c.setup(b)
end

-- One case at one height: the name's showing with the Power bar off, then the contract with it on, over the same
-- history, at each pool and after each rename.
local function Check(b, c, h)
	local env = b.env
	local undo, teardown = Prepare(b, c)
	Write(b, "focus.power", false)
	Arrive(b, c, h)
	local nameOff = NameShows(b, c)
	if c.names then Rename(b, Mage(c.unit).name) end
	Write(b, "focus.power", true)
	Arrive(b, c, h)
	local faults = Renamed(b, c, nameOff, {})
	if teardown then teardown() end
	undo()
	assert(#env._errors == 0 and b.K.ErrorCount() == 0, c.id .. ": no error: " .. tostring(env._errors[1]))
	return faults
end

-- A fresh build that starts in the form the case names as cold, from its saved settings, with the case's history and
-- the Power bar as given, then switched to the case's own form with no resize.
local function ColdBuild(c, power)
	local focus = {}
	for key, value in pairs(FORMS[c.cold].writes or {}) do focus[key:match("^focus%.(.+)") or key] = value end
	local b = L.Build(FORMS[c.cold], { version = 2, profiles = { Default = { UnitFrames = { enabled = true, focus = focus } } }, characters = {} })
	assert(not b.view.slabLevel, c.id .. ": the slab is not built before the switch")
	b.env.SetCallLog(true)
	Prepare(b, c)
	Write(b, "focus.power", power)
	Arrive(b, c, c.h)
	for _, w in ipairs(c.into) do Write(b, w[1], w[2]) end
	b.env.RunTimers()
	assert(b.view.geometry.form == c.intoForm, c.id .. ": the switch draws a " .. tostring(b.view.geometry.form) .. ", not a " .. c.intoForm)
	return b
end

-- A case laid out first in the form it names as cold, then switched to its own form with no resize, and judged on
-- that first layout (review r9: a slab built by the switch measured its inline level only on the next), with the
-- name's showing taken from the same history with the bar off.
local function Cold(c)
	local nameOff = NameShows(ColdBuild(c, false), c)
	local b = ColdBuild(c, true)
	local faults = Renamed(b, c, nameOff, {})
	assert(#b.env._errors == 0 and b.K.ErrorCount() == 0, c.id .. ": no error: " .. tostring(b.env._errors[1]))
	return faults, { c.h }
end

-- The faults of one case over its heights.
local function Faults(b, c)
	local heights = type(c.h) == "table" and c.h or { c.h }
	local lines = {}
	for _, h in ipairs(heights) do
		for _, fault in ipairs(Check(b, c, h)) do
			lines[#lines + 1] = (#heights > 1 and (c.w .. "x" .. h .. ": ") or "") .. fault
		end
	end
	return lines, heights
end

-- Positive controls on real FontStrings: the judge sees two texts on top of each other meet, and texts apart not;
-- a hidden text does not show; a box narrower than its text is not whole.
local function Controls(b)
	local frame = b.view.button
	local path = b.K.Tokens.FontPath("PTSerifRegular")
	local function Text(text, x, w)
		local t = frame:CreateFontString(nil, "OVERLAY")
		t:SetFont(path, 12)
		t:SetJustifyH("LEFT")
		t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -4)
		t:SetSize(w, 14)
		t:SetText(text)
		return t
	end
	local over, under, apart = Text("100%", 10, 40), Text("Din", 12, 40), Text("Din", 80, 30)
	local a, c, far = Run(b.env, over, frame), Run(b.env, under, frame), Run(b.env, apart, frame)
	assert(a and c and Meet(a, c), "positive control: two texts on top of each other meet")
	assert(far and not Meet(a, far), "control: two texts apart do not meet")
	assert(Shows(c), "control: a shown text shows")
	under:Hide()
	assert(not Shows(Run(b.env, under, frame)), "positive control: a hidden text does not show")
	assert(Whole(a), "control: a box as wide as its text is whole")
	assert(not Whole(Run(b.env, Text("100%", 10, 10), frame)), "positive control: a box narrower than its text is not whole")
end

-- One build per form, let go once its cases are judged so the call logs do not pile up.
local found = {}
local function JudgeForm(i)
	local b
	for _, c in ipairs(CASES) do
		if c.form == i then
			if not b then
				b = L.Build(FORMS[i])
				b.env.SetCallLog(true)
			end
			if c.cold then found[c] = { Cold(c) } else found[c] = { Faults(b, c) } end
		end
	end
	if i == 7 then Controls(b) end
end
for i = 1, #FORMS do
	JudgeForm(i)
	collectgarbage()
end

local failed, report = {}, {}
for _, c in ipairs(CASES) do
	local lines, heights = found[c][1], found[c][2]
	if #lines > 0 then
		failed[#failed + 1] = c.id
		local label = string.format("%s %s %s, %s", c.id, FORMS[c.form].name, #heights > 1
			and string.format("%d wide, %d to %d tall", c.w, heights[1], heights[#heights]) or (c.w .. "x" .. heights[1]), c.what)
		local shown = {}
		for i = 1, math.min(#lines, 6) do shown[i] = lines[i] end
		if #lines > 6 then shown[#shown + 1] = (#lines - 6) .. " more" end
		report[#report + 1] = label .. ":\n    " .. table.concat(shown, "\n    ")
	end
end

assert(#failed == 0, #failed .. " of " .. #CASES .. " cases draw the focus number wrongly (" .. table.concat(failed, ", ") .. "):\n  "
	.. table.concat(report, "\n  "))
print("ok unitframes focus power drawn: " .. #CASES .. " cases from reviews r3 and r4, the interrogate run and the drawn grid draw the bar, the number whole and clear of every other text, and the name wherever it shows with the bar off")
