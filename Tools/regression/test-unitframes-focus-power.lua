-- test-unitframes-focus-power.lua: a druid who Innervates her focus reads the focus unit's mana on every focus form (the Medallions slab fitted and unfitted, Birg's strip, the Medallions and Frames plates, the compact plate, the Frames card and the card's power bar detached below and above). Turning on only Power bar shows the bar and the mana percent (A1), in a text box at least as tall as its font, on the bar's centre line or inside the frame's glass where the glass is as tall as the font, also on a compact plate at every height and text size (A2), with neither the number nor a health detail beside it cut off at 66%, at full mana or beside 9.9K / 9.9K health (A4); bar and number follow the mage's mana, a new maximum, a focus swap to a warrior, a druid's bear form and a cleared focus, in and out of combat with no blocked call (A6); secret mana in a boss pull draws through SetValue and UnitPowerPercent with no error and plain values come back after (A7); with the bar off, power events make no power query and no bar or text write (A8); and the settings window shows Focus: power bar > Power bar, then Text once it is on (A9).
local U = dofile("Tools/regression/unitframes_env.lua")
local D = dofile("Tools/regression/databars_env.lua")
local W = U.W

local MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 2900, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }
local WARRIOR = { name = "Baine", class = "WARRIOR", isPlayer = true, level = 54, health = 5200, healthMax = 5200,
	power = 0, powerMax = 100, powerType = 1, powerToken = "RAGE", reaction = 5 }
-- The longest four-digit pool's current and max, 9.9K / 9.9K.
local STOUT = { name = "Din", class = "MAGE", isPlayer = true, level = 60, health = 9900, healthMax = 9900,
	power = 4400, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }
local DRUID = { name = "Fennick", class = "DRUID", isPlayer = true, level = 54, health = 4100, healthMax = 4100,
	power = 3300, powerMax = 4000, powerType = 0, powerToken = "MANA", reaction = 5 }

-- Each focus form a player can pick: its HUD style, the settings that select it and, where needed, the focus place's height.
local FORMS = {
	{ name = "Medallions fitted slab", form = "slab" },
	{ name = "Medallions unfitted slab", form = "slab", writes = { fittedSlabs = false } },
	{ name = "Birg's strip", form = "slab", birg = true },
	{ name = "Medallions plate", form = "plate", writes = { ["focus.style"] = "plate" } },
	{ name = "Birg's plate", form = "plate", birg = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames card", form = "card", frames = true },
	{ name = "Frames plate", form = "plate", frames = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames compact plate", form = "plate", frames = true, height = 30, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames card, power bar below", form = "card", frames = true, detached = true, writes = { ["focus.powerDetach"] = "BELOW" } },
	{ name = "Frames card, power bar above", form = "card", frames = true, detached = true, writes = { ["focus.powerDetach"] = "ABOVE" } },
}

local function Copy(fields)
	local out = {}
	for key, value in pairs(fields) do out[key] = value end
	return out
end

local function NoErrors(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Focus(env, fields)
	U.SetUnit(env, "focus", fields and Copy(fields))
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
end

local function Power(env, power, powerMax)
	local unit = env._units.focus
	unit.power, unit.powerMax = power, powerMax or unit.powerMax
	env.FireEvent(powerMax and "UNIT_MAXPOWER" or "UNIT_POWER_UPDATE", "focus", unit.powerToken)
	env.RunTimers()
end

-- A form's frame with the focus Power bar turned on, and nothing else changed.
local function Build(f)
	local env, K, ns = U.New({ frames = f.frames })
	U.Lockdown(env, ns)
	for key, value in pairs(f.writes or {}) do K.Options.Write("UnitFrames", key, value) end
	if f.birg then
		-- Birg's strip: its focus place grows 5 units and its bundle sets the focus cast bar to 21 units.
		K.Layout.Set("unitframes.focus", "height", select(2, ns.Frames.Get("focus").holder:GetSize()) + 5)
		K.Options.Write("UnitFrames", "focus.castbarHeight", 21)
	end
	if f.height then K.Layout.Set("unitframes.focus", "height", f.height) end
	K.Options.Write("UnitFrames", "focus.power", true)
	env.RunTimers()
	return env, K, ns, ns.Frames.Get("focus").views[1]
end

local function Reads(env, view, what, value, max, text)
	local shown, _, high = U.Bar(env, view.power)
	assert(view.power:IsVisible(), what .. ": the power bar shows")
	assert(shown == value and high == max, what .. ": the bar reads " .. value .. " of " .. max .. ", got " .. tostring(shown) .. " of " .. tostring(high))
	assert(view.powerText:IsVisible() and U.Shown(env, view.powerText) == text, what .. ": the power text reads " .. text .. ", got " .. U.Shown(env, view.powerText))
end

-- A4: the mana number and the health detail that may share its row are not cut off, each measured with the kit
-- font's glyph advances against the width its placement gave it.
local function Uncut(env, view, what)
	for _, key in ipairs({ "powerText", "healthSub" }) do
		local text = view[key]
		if text:IsVisible() then
			local shown, path, size = U.Shown(env, text), text:GetFont()
			local need, room = D.TextWidth(shown, path, size), W.LastCall(text, "SetSize")[1]
			assert(need <= room, what .. ": the " .. key .. " \"" .. shown .. "\" needs " .. need .. " units and has " .. room)
		end
	end
end

-- A4 on a compact plate: its body is too short for the health row's text and the number to stack, so the number
-- takes its own column at the bar's end and the name and health text end before it (their glyphs once touched).
-- The column comes out of the name's share: the health text keeps the width it has with the number off until the
-- number, without its percent sign, has no room left beside it. Taken from the health text first, the column cut
-- "3.9K / 3.9K  100%" from 82 units to 59 at the focus's default size.
local function BesideNumber(g, what)
	for _, key in ipairs({ "name", "healthText" }) do
		local r = g[key]
		if r then
			assert(r.x + r.w <= g.powerText.x + 1e-6, what .. ": the " .. key .. " ends at " .. r.x + r.w .. ", past the number's column at " .. g.powerText.x)
		end
	end
end

-- A2: on a frame that draws its glass (a plate), the number's box stays inside it. The Lumen forms draw none, and
-- their number stays centred on its bar.
local function HealthKeepsWidth(env, K, view, what)
	local on = view.geometry
	local onW, nameW = on.healthText and on.healthText.w or 0, on.name and on.name.w or 0
	K.Options.Write("UnitFrames", "focus.powerText", "none")
	env.RunTimers()
	local offW = view.geometry.healthText and view.geometry.healthText.w or 0
	K.Options.Write("UnitFrames", "focus.powerText", "auto")
	env.RunTimers()
	local shown = U.Shown(env, view.powerText)
	assert(onW + 1e-6 >= offW or shown == "66", what .. ": the health text is " .. onW .. " units wide with the number on and "
		.. offW .. " with it off, while the number reads " .. shown .. " and the name has " .. nameW)
end

-- Where the glass is shorter than the font draws, the box keeps the font's height, centred on its bar, and crosses
-- the glass edge (Codex r2 of PR #1163: a box cut to the glass was shorter than its text).
local function InsideGlass(g, what, font)
	local box, glass, bar = g.powerText, g.glass, g.power
	if glass.h + 1e-6 < font then
		assert(box.h + 1e-6 >= font and math.abs(box.y + box.h / 2 - (bar.y + bar.h / 2)) < 1e-6, what .. ": the number's box "
			.. box.y .. " to " .. box.y + box.h .. " keeps the " .. font .. "-unit font's height on the bar's centre line, past the "
			.. glass.h .. "-unit glass")
		return
	end
	assert(box.y >= glass.y - 1e-6 and box.y + box.h <= glass.y + glass.h + 1e-6, what .. ": the number's box "
		.. box.y .. " to " .. box.y + box.h .. " stays inside the glass " .. glass.y .. " to " .. glass.y + glass.h)
end

-- A1, A2 and A4 on every form.
for _, f in ipairs(FORMS) do
	local env, K, _, view = Build(f)
	Focus(env, MAGE)
	local what = f.name
	assert(view.geometry.form == f.form, what .. ": the focus frame is a " .. f.form .. ", got " .. tostring(view.geometry.form))
	Reads(env, view, what, 2900, 4400, "66%")
	local box, bar = view.geometry.powerText, view.geometry.power
	local _, size = view.powerText:GetFont()
	assert(box.h + 1e-6 >= size, what .. ": the power text box is " .. box.h .. " units tall for a " .. size .. "-unit font")
	local width = view.parent:GetSize()
	assert(box.x >= 0 and box.x + box.w <= width + 1e-6, what .. ": the power text stays inside the frame's width")
	if f.detached then
		assert(math.abs((box.y + box.h / 2) - (bar.y + bar.h / 2)) < 1e-6, what .. ": the number sits on the detached bar's centre line")
	elseif view.geometry.chrome then
		InsideGlass(view.geometry, what, size)
	end
	Uncut(env, view, what)
	if view.geometry.compact then BesideNumber(view.geometry, what) end
	Power(env, 4400)
	Reads(env, view, what .. " at full mana", 4400, 4400, "100%")
	Uncut(env, view, what .. " at full mana")
	Focus(env, STOUT)
	Uncut(env, view, what .. " with 9.9K health")
	NoErrors(env, K, what)
end

-- A4 at a size the focus takes: the bar shows, and on or beside it the number reads 66% or, where only that fits,
-- 66, in a box at least as wide as its widest value (100% or 100) measures in its font and as tall as that font
-- draws; on a plate the box stays inside the glass. Returns the first fault, or nil.
local function WholeFault(env, view, what)
	local g = view.geometry
	if not (g.power and g.power.w > 0 and view.power:IsVisible()) then return what .. ": the power bar does not show" end
	local shown = view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
	if shown ~= "66%" and shown ~= "66" then return what .. ": the number reads " .. shown .. ", not 66% or 66" end
	local path, size = view.powerText:GetFont()
	local widest, box = shown == "66%" and "100%" or "100", W.LastCall(view.powerText, "SetSize")
	local need = D.TextWidth(widest, path, size)
	if box[1] + 1e-6 < need then return what .. ": the number's box is " .. box[1] .. " units wide where " .. widest .. " needs " .. need end
	if box[2] + 1e-6 < size then return what .. ": the number's box is " .. box[2] .. " units tall for its " .. size .. "-unit font" end
	local glass, rect = g.glass, g.powerText
	if g.chrome and (rect.y < glass.y - 1e-6 or rect.y + rect.h > glass.y + glass.h + 1e-6) then
		return what .. ": the number's box " .. rect.y .. " to " .. rect.y + rect.h .. " leaves the glass " .. glass.y .. " to " .. glass.y + glass.h
	end
end

-- The sizes Codex's review r1 of PR #1163 found, all on staging too: a 120-unit slab gave 66% 11 units at 76 tall and
-- hid it in a box with no width at 104; a full plate 200 by 64 units, between the 56 and 74 its full layout once
-- left out, and Birg's plate 120 by 76 dropped the bar and the number; a 120-unit Frames plate gave 66% 8 units on its
-- bar; a compact focus with its power font set to 6 drew the 11-unit text floor in a 9-unit box. The text floor is
-- 11 pixels, not 11 units: at a UI scale under 1 it spans more units, and a box sized to a constant 11 units was a
-- pixel shorter than the text (the 1080 render drew an 11-pixel 66 in a 10-pixel box).
do
	local cases = {
		{ f = FORMS[1], sizes = { { 120, 76 }, { 120, 104 } } },
		{ f = FORMS[2], sizes = { { 120, 76 }, { 120, 104 } } },
		{ f = FORMS[3], sizes = { { 120, 76 }, { 120, 104 } } },
		{ f = FORMS[4], sizes = { { 200, 64 } } },
		{ f = FORMS[5], sizes = { { 200, 64 }, { 120, 76 } } },
		{ f = FORMS[7], sizes = { { 200, 64 }, { 120, 90 } } },
		{ f = FORMS[8], sizes = { { 120, 30 } }, writes = { ["focus.fonts.power.size"] = 6 }, label = ", power font 6" },
		{ f = FORMS[8], sizes = { { 120, 30 } }, writes = { ["focus.fonts.power.size"] = 6 }, userScale = 0.9, label = ", power font 6, UI scale 0.9" },
	}
	local faults = {}
	for _, case in ipairs(cases) do
		local env, K, _, view = Build(case.f)
		for key, value in pairs(case.writes or {}) do K.Options.Write("UnitFrames", key, value) end
		if case.userScale then K.Scale.SetUserScale(case.userScale) end
		Focus(env, MAGE)
		for _, size in ipairs(case.sizes) do
			K.Layout.Set("unitframes.focus", "width", size[1])
			K.Layout.Set("unitframes.focus", "height", size[2])
			env.RunTimers()
			faults[#faults + 1] = WholeFault(env, view, case.f.name .. " " .. size[1] .. " by " .. size[2] .. " units" .. (case.label or ""))
		end
		NoErrors(env, K, case.f.name .. " at the review's sizes")
	end
	assert(#faults == 0, #faults .. " of the review's sizes fail:\n" .. table.concat(faults, "\n"))
	local env, K, _, view = Build(FORMS[8])
	K.Scale.SetUserScale(0.9)
	env.RunTimers()
	assert(K.Scale.TextFloor() * K.Scale.Pixel(1) / K.Widgets.ScaleFactor(view.powerText) > K.Scale.TEXT_FLOOR + 0.5,
		"positive control: at UI scale 0.9 the text floor spans more than 11 units")
end

-- The order the number takes its room in, step by step, as the crew set it (2026-12-08 02:23): on a 120-unit slab the
-- name gives way to its 2 ems before the number drops its sign, so "66%" stays in the name row from 24 to 64 units
-- tall; with the power font at 20, where even "100" outgrows the name row, the number moves onto the power bar,
-- whole, never squeezed into the row or hidden; a plate shrinks its name before it gives up its full layout of
-- name row, track and mana row for the compact plate, at the Medallions focus plate's default size and at 76 tall;
-- and on a 120-unit plate 80 tall, whose bar is too short for "100", the number sits beside the bar on its own, clear
-- of its fill, before it would run across the bar.
do
	local function OnBar(g)
		local centre = g.powerText.y + g.powerText.h / 2
		return centre >= g.power.y - 1e-6 and centre <= g.power.y + g.power.h + 1e-6
	end
	local steps = {
		{ forms = { FORMS[1], FORMS[2], FORMS[3] }, sizes = { { 120, 24 }, { 120, 48 }, { 120, 64 } }, reads = "66%", bar = false,
			label = "the name gives way before the sign" },
		{ forms = { FORMS[1], FORMS[2], FORMS[3] }, sizes = { { 120, 80 }, { 120, 104 }, { 120, 160 } }, reads = "66", bar = true,
			writes = { ["focus.fonts.power.size"] = 20 }, label = "power font 20: onto the bar" },
		{ forms = { FORMS[4] }, sizes = { false, { 200, 76 } }, full = true, label = "the name shrinks before the plate goes compact" },
		{ forms = { FORMS[7] }, sizes = { { 120, 76 } }, full = true, label = "the name shrinks before the plate goes compact" },
		{ forms = { FORMS[4], FORMS[7] }, sizes = { { 120, 80 } }, full = true, beside = true, label = "beside the bar on its own" },
	}
	local faults = {}
	for _, step in ipairs(steps) do
		for _, f in ipairs(step.forms) do
			local env, K, _, view = Build(f)
			for key, value in pairs(step.writes or {}) do K.Options.Write("UnitFrames", key, value) end
			Focus(env, MAGE)
			for _, size in ipairs(step.sizes) do
				if size then
					K.Layout.Set("unitframes.focus", "width", size[1])
					K.Layout.Set("unitframes.focus", "height", size[2])
					env.RunTimers()
				end
				local g, what = view.geometry, f.name .. " " .. (size and size[1] .. " by " .. size[2] .. " units" or "at its default size") .. ", " .. step.label
				local fault = WholeFault(env, view, what)
				local shown = view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
				if not fault and step.reads and shown ~= step.reads then fault = what .. ": the number reads " .. shown .. ", not " .. step.reads end
				if not fault and step.bar ~= nil and OnBar(g) ~= step.bar then fault = what .. ": the number is " .. (step.bar and "in the name row, not on the bar" or "on the bar, not in the name row") end
				if not fault and step.full and g.compact then fault = what .. ": the plate went compact" end
				if not fault and step.beside and g.powerText.x + 1e-6 < g.power.x + g.power.w then
					fault = what .. ": the number's box starts at " .. g.powerText.x .. ", on the bar ending at " .. g.power.x + g.power.w
				end
				faults[#faults + 1] = fault
			end
			NoErrors(env, K, f.name .. ", " .. step.label)
		end
	end
	assert(#faults == 0, #faults .. " steps of the number's order fail:\n" .. table.concat(faults, "\n"))
end

-- A2 and A4 on a compact plate: the number's box stays inside the plate's glass whenever the glass is as tall as the
-- font draws (the strict render's guard failed a 15-unit box 2.2 units past an 18-unit glass), is as tall as the font
-- draws, and sits beside
-- the name and health text. Below the kit's text floor the font draws at the floor, and a box sized from the setting
-- once gave a 6-unit power font's 11-unit text a 9-unit box. Records the plate body heights it reached in bodies.
local function SweepCompact(style, room, bodies)
	local writes = { ["focus.style"] = "plate" }
	for key, value in pairs(room.writes) do writes[key] = value end
	local env, K, _, view = Build({ frames = style == "frames", writes = writes })
	Focus(env, MAGE)
	for _, size in ipairs({ 6, 12, 20, 32 }) do
		K.Options.Write("UnitFrames", "focus.fonts.power.size", size)
		for height = 24, 35 do
			K.Layout.Set("unitframes.focus", "height", height)
			env.RunTimers()
			local g = view.geometry
			local box, font = g.powerText, select(2, view.powerText:GetFont())
			local what = style .. " compact plate " .. height .. " units tall, " .. room.name .. ", text size " .. size
			bodies[g.panel.h] = true
			assert(g.compact, what .. ": the plate is compact")
			local shown = box and view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
			assert(shown == "66%" or shown == "66", what .. ": the number reads 66% or 66, got " .. shown)
			InsideGlass(g, what, font)
			assert(box.h + 1e-6 >= font, what .. ": the box is " .. box.h .. " units tall for a " .. font .. "-unit font")
			BesideNumber(g, what)
			HealthKeepsWidth(env, K, view, what)
		end
	end
	NoErrors(env, K, style .. " compact plate sweep, " .. room.name)
end

-- Every frame height from the focus's 24-unit minimum up to the full plate's 36, at the text size slider's ends and
-- between. The cast bar under a plate and the text bar take the room above a 20-unit body, so three room settings
-- reach every compact body from 20 to 35 units.
local ROOMS = {
	{ name = "default cast bar and text bar", writes = {} },
	{ name = "6-unit cast bar, no text bar", writes = { ["focus.castbarHeight"] = 6, ["focus.textBar"] = false } },
	{ name = "no cast bar or text bar", writes = { ["focus.castbar"] = false, ["focus.textBar"] = false } },
}
local bodies = {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, room in ipairs(ROOMS) do SweepCompact(style, room, bodies) end
end
for body = 20, 35 do
	assert(bodies[body], "the compact plate sweep reached a " .. body .. "-unit body")
end

-- A4 at a compact focus's narrowest, 120 to 200 units wide and 24 to 35 tall: the number is always drawn whole and
-- the name is never hidden. The number drops its percent sign first; only then does the health text give up the width
-- it has with the number off; the name keeps room for its first letter and an ellipsis throughout, also when it is
-- set under the text floor and draws at the floor. Narrowed by resizing alone. Taking its full column, the number once
-- left a 120- to 140-unit compact focus no name; leaving the number out instead cost a 120- to 155-unit focus its mana.
local function NameStays(f)
	local env, K, _, view = Build(f)
	Focus(env, MAGE)
	local healthOff, checked, bare, yielded = {}, 0, 0, 0
	local function Each(widths, visit)
		for _, width in ipairs(widths) do
			K.Layout.Set("unitframes.focus", "width", width)
			for height = 24, 35 do
				K.Layout.Set("unitframes.focus", "height", height)
				env.RunTimers()
				visit(f.name .. ", compact, " .. width .. " by " .. height .. " units", width .. " by " .. height)
			end
		end
	end
	local widths, narrowing = {}, {}
	for width = 120, 200, 5 do widths[#widths + 1] = width; table.insert(narrowing, 1, width) end
	K.Options.Write("UnitFrames", "focus.powerText", "none")
	Each(widths, function(what, key)
		assert(view.geometry.compact and view.name:IsVisible(), what .. ": the name shows with the number off")
		healthOff[key] = view.geometry.healthText and view.geometry.healthText.w or 0
	end)
	K.Options.Write("UnitFrames", "focus.powerText", "auto")
	Each(narrowing, function(what, key)
		checked = checked + 1
		local path, size = view.name:GetFont()
		local need = D.TextWidth(MAGE.name:sub(1, 1) .. "...", path, size)
		local room = view.name:IsVisible() and W.LastCall(view.name, "SetSize")[1] or 0
		assert(room + 1e-6 >= need, what .. ": with the number on the name has " .. room .. " units; its first letter and an ellipsis need " .. need)
		local shown = view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
		assert(shown == "66%" or shown == "66", what .. ": the number reads 66% or 66, got " .. shown)
		Uncut(env, view, what)
		if shown == "66" then bare = bare + 1 end
		local healthOn = view.geometry.healthText and view.geometry.healthText.w or 0
		if healthOn + 1e-6 < healthOff[key] then
			assert(shown == "66", what .. ": the health text gives up width (" .. healthOff[key] .. " to " .. healthOn .. ") only after the number drops its percent sign")
			yielded = yielded + 1
		end
	end)
	NoErrors(env, K, f.name .. " compact plate, number on at its narrowest")
	return checked, bare, yielded
end
for _, f in ipairs({ { name = "Medallions plate", writes = { ["focus.style"] = "plate" } }, { name = "Frames plate", frames = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames plate with a 6-unit name", frames = true, writes = { ["focus.style"] = "plate", ["focus.fonts.name.size"] = 6 } } }) do
	local checked, bare, yielded = NameStays(f)
	assert(checked == 17 * 12 and bare > 0 and yielded > 0, f.name .. ": the narrow sweep met " .. checked .. " compact plates, " .. bare
		.. " with the number without its sign and " .. yielded .. " where the health text gave up width")
end

-- With the percent sign turned off, the compact number needs only the room "100" takes, and the name keeps the rest.
do
	local env, K, _, view = Build({ frames = true, height = 30, writes = { ["focus.style"] = "plate" } })
	Focus(env, MAGE)
	local signed = W.LastCall(view.name, "SetSize")[1]
	assert(view.geometry.compact and U.Shown(env, view.powerText) == "66%", "the compact focus reads 66% at its default width")
	K.Options.Write("UnitFrames", "focus.powerPercentSign", false)
	env.RunTimers()
	local bare = W.LastCall(view.name, "SetSize")[1]
	assert(U.Shown(env, view.powerText) == "66" and bare > signed, "with the sign off the number reads 66 and the name grows from "
		.. signed .. " units, got " .. bare .. " reading " .. U.Shown(env, view.powerText))
	NoErrors(env, K, "compact focus, percent sign off")
end

-- A4 at the focus's narrowest: a text the frame sizes to its box is hidden when its box has no width, because the
-- client draws a text with no width whole. When the number took its full column, a 120- to 140-unit compact plate
-- gave the name no width, and shown at that width it drew the whole name over the health text; a 120-unit slab gave
-- its health text and number none until its medal stopped taking more than half its width. The texts' own widths can
-- be secret, so the check reads the box, snapped to the pixel grid as the frame sizes it. The sweep now meets no box
-- with no width, so a positive control gives the number one and sees it hidden.
local SIZED = { plate = { "name", "healthText", "healthSub", "powerText", "levelText" }, slab = { "healthText", "powerText" } }
local function NoUnboundedText(f, heights)
	local env, K, _, view = Build(f)
	Focus(env, MAGE)
	local met = 0
	for _, text in ipairs({ "auto", "none" }) do
		K.Options.Write("UnitFrames", "focus.powerText", text)
		for _, width in ipairs({ 120, 130, 140, 160, 200 }) do
			K.Layout.Set("unitframes.focus", "width", width)
			for _, height in ipairs(heights) do
				K.Layout.Set("unitframes.focus", "height", height)
				env.RunTimers()
				local g = view.geometry
				for _, key in ipairs(SIZED[g.form]) do
					local box = g[key]
					if box and K.Widgets.Snap(view.parent, box.w) <= 0 then
						met = met + 1
						assert(not view[key]:IsShown(), f.name .. " " .. width .. " by " .. height .. " units, Text " .. text .. ": the "
							.. key .. " is shown in a box with no width, so the client draws it whole")
					end
				end
			end
		end
	end
	NoErrors(env, K, f.name .. " at its narrowest")
	return met
end
local compactThenFull, every = {}, {}
for height = 24, 35 do compactThenFull[#compactThenFull + 1] = height end
for height = 36, 160, 4 do compactThenFull[#compactThenFull + 1] = height end
for height = 24, 160, 2 do every[#every + 1] = height end
local metPlate = NoUnboundedText({ name = "Medallions plate", writes = { ["focus.style"] = "plate" } }, compactThenFull)
	+ NoUnboundedText({ name = "Frames plate", frames = true, writes = { ["focus.style"] = "plate" } }, compactThenFull)
local metSlab = NoUnboundedText({ name = "Medallions fitted slab" }, every)
do
	local env, K, ns, view = Build(FORMS[1])
	Focus(env, MAGE)
	local frame = ns.Geometry.Frame
	ns.Geometry.Frame = function(...)
		local g = frame(...)
		if g.powerText then g.powerText.w = 0 end
		return g
	end
	K.Layout.Set("unitframes.focus", "width", 150)
	env.RunTimers()
	ns.Geometry.Frame = frame
	local box = view.geometry.powerText
	assert(box and box.w == 0 and not view.powerText:IsShown(), "positive control: the number given a box with no width is hidden ("
		.. metSlab .. " such boxes on the slab and " .. metPlate .. " on plates in the sweep)")
	NoErrors(env, K, "a number box with no width")
end

-- A2 with the power bar above the health bar: on a plate the number's box stays inside the glass, and on a compact
-- plate or a card, where the number always rides its bar, its centre lies on the bar. Built before the bars swapped, a compact
-- plate's box ran 2 units above the glass and a 35-unit card's stayed behind with the health bar.
local function NumberOverHealth(env, view, g, what)
	local box, bar = g.powerText, g.power
	local shown = view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
	assert(bar.y < g.health.y and (shown == "66%" or shown == "66"), what .. ": the bar sits above the health bar and the number shows, reading " .. shown)
	if g.chrome then InsideGlass(g, what, select(2, view.powerText:GetFont())) end
	if g.compact or g.form == "card" then
		local mid = box.y + box.h / 2
		assert(mid >= bar.y - 1e-6 and mid <= bar.y + bar.h + 1e-6, what .. ": the number's centre " .. mid .. " lies on the bar, " .. bar.y .. " to " .. bar.y + bar.h)
	end
end

-- Every height from 24 to 100 units shows the bar. A full plate 56 to 74 units tall once had no room for the mana row
-- under its name and track and dropped the bar and the number.
for _, f in ipairs({ { style = "medallions", form = "plate" }, { style = "frames", form = "plate" }, { style = "frames", form = "column" } }) do
	local env, K, _, view = Build({ frames = f.style == "frames", writes = { ["focus.style"] = f.form, ["focus.powerAbove"] = true } })
	Focus(env, MAGE)
	for height = 24, 100 do
		K.Layout.Set("unitframes.focus", "height", height)
		env.RunTimers()
		local g = view.geometry
		local what = f.style .. " " .. g.form .. " " .. height .. " units tall, power above health"
		assert(g.power, what .. ": the power bar shows")
		NumberOverHealth(env, view, g, what)
	end
	NoErrors(env, K, f.style .. " " .. f.form .. " power above health")
end

-- A6: live updates, out of combat and in combat, on the slab and on the card.
for _, f in ipairs({ FORMS[1], FORMS[6] }) do
	for _, combat in ipairs({ false, true }) do
		local env, K, _, view = Build(f)
		local what = f.name .. (combat and ", in combat" or "")
		if combat then env.SetCombat(true) end
		local full = Copy(MAGE)
		full.power = full.powerMax
		Focus(env, full)
		Reads(env, view, what .. ", a mage at full mana", 4400, 4400, "100%")
		Power(env, 2900)
		Reads(env, view, what .. ", after the mage spends mana", 2900, 4400, "66%")
		Power(env, 2900, 5800)
		Reads(env, view, what .. ", after the mage's maximum grows", 2900, 5800, "50%")
		Focus(env, WARRIOR)
		Reads(env, view, what .. ", a warrior focus", 0, 100, "0")
		local mana = { view.power:GetStatusBarColor() }
		Focus(env, DRUID)
		Reads(env, view, what .. ", a druid focus in caster form", 3300, 4000, "83%")
		local caster = { view.power:GetStatusBarColor() }
		local druid = env._units.focus
		druid.powerType, druid.powerToken, druid.power, druid.powerMax = 1, "RAGE", 20, 100
		env.FireEvent("UNIT_DISPLAYPOWER", "focus")
		env.RunTimers()
		Reads(env, view, what .. ", the druid in bear form", 20, 100, "20")
		local bear = { view.power:GetStatusBarColor() }
		assert(bear[1] ~= caster[1] or bear[2] ~= caster[2] or bear[3] ~= caster[3], what .. ": bear form recolours the bar from mana to rage")
		assert(bear[1] == mana[1] and bear[2] == mana[2] and bear[3] == mana[3], what .. ": in the warrior's rage colour")
		Focus(env, nil)
		assert(not view.button:IsVisible(), what .. ": clearing the focus hides the frame")
		assert(#env._blockedAnchors == 0, what .. ": no anchoring call the game blocks in combat, the first " .. tostring(env._blockedAnchors[1]))
		NoErrors(env, K, what)
		if combat then env.SetCombat(false) end
	end
end

-- A7: in a boss pull the mana is secret; the bar takes it through SetValue and the number comes from UnitPowerPercent.
for _, f in ipairs({ FORMS[1], FORMS[6] }) do
	local env, K, _, view = Build(f)
	Focus(env, MAGE)
	env._restricted = true
	Power(env, 1100)
	Power(env, 1100, 4400)
	Focus(env, MAGE)
	env._units.focus.power = 1100
	env.FireEvent("UNIT_POWER_UPDATE", "focus", "MANA")
	env.RunTimers()
	local what = f.name .. ", secret mana"
	local value = W.LastCall(view.power, "SetValue")
	assert(value and env.issecretvalue(value[1]), what .. ": the bar is set with the secret value")
	Reads(env, view, what, 1100, 4400, "25%")
	NoErrors(env, K, what)
	env._restricted = false
	Power(env, 4400)
	value = W.LastCall(view.power, "SetValue")
	assert(not env.issecretvalue(value[1]), what .. ": plain values come back after the restriction")
	Reads(env, view, f.name .. ", after the pull", 4400, 4400, "100%")
	NoErrors(env, K, f.name .. ", after the pull")
end

-- A8: with the bar off, power events cost no power query and no bar or text write.
do
	local env, K, ns = U.New({})
	local view = ns.Frames.Get("focus").views[1]
	Focus(env, MAGE)
	assert(view.button:IsVisible() and not view.power:IsVisible(), "the focus frame shows, its power bar off")
	local queries = 0
	for _, name in ipairs({ "UnitPower", "UnitPowerMax", "UnitPowerPercent" }) do
		local real = env[name]
		env[name] = function(token, ...)
			if token == "focus" then queries = queries + 1 end
			return real(token, ...)
		end
	end
	local function Writes()
		local n = 0
		for _, method in ipairs({ "SetValue", "SetMinMaxValues", "Show" }) do n = n + #W.Calls(view.power, method) end
		for _, method in ipairs({ "SetText", "SetFormattedText", "Show" }) do n = n + #W.Calls(view.powerText, method) end
		return n
	end
	local before = Writes()
	for i = 1, 100 do
		env._units.focus.power = 2900 - i
		env.FireEvent(i % 10 == 0 and "UNIT_MAXPOWER" or "UNIT_POWER_UPDATE", "focus", "MANA")
	end
	env.FireEvent("UNIT_DISPLAYPOWER", "focus")
	env.RunTimers()
	assert(queries == 0, "with the bar off, 101 power events made " .. queries .. " power queries")
	assert(Writes() == before, "with the bar off, power events wrote to the power bar or its text " .. Writes() - before .. " times")
	-- A resize lays the frame out again; with the bar off it reads nothing of the number's font, asks for no text floor
	-- and measures nothing.
	local fontReads = 0
	for _, text in ipairs({ view.powerText, view.numberRuler }) do
		local read = text.GetFont
		text.GetFont = function(self, ...)
			fontReads = fontReads + 1
			return read(self, ...)
		end
	end
	local fontSize = K.Widgets.FontSize
	K.Widgets.FontSize = function(text, ...)
		if text == view.powerText or text == view.numberRuler then fontReads = fontReads + 1 end
		return fontSize(text, ...)
	end
	K.Layout.Set("unitframes.focus", "width", 250)
	env.RunTimers()
	assert(fontReads == 0, "with the bar off, a resize read the number's font or text floor " .. fontReads .. " times")
	-- Positive control: the counters see the bar's work once it is on.
	K.Options.Write("UnitFrames", "focus.power", true)
	env.RunTimers()
	env.FireEvent("UNIT_POWER_UPDATE", "focus", "MANA")
	env.RunTimers()
	assert(queries > 0 and Writes() > before and fontReads > 0, "with the bar on, the counters record its queries, writes and font reads")
	NoErrors(env, K, "bar off")
end

-- A9: the settings window, as a player reads it.
do
	local O = dofile("Tools/regression/options_env.lua")
	local Load = dofile("Tools/regression/load_files.lua")
	local env, K, ns = O.New({
		setup = U.Install,
		saved = { version = U.DbVersion(), profiles = { Default = { UnitFrames = { enabled = true, edit = "focus" } } }, characters = {} },
		before = function(e) Load(U.Files(), e) end,
	})
	local function Labels()
		env.RunTimers()
		W.Settle(env)
		env.RunTimers()
		return O.Labels(ns.Window.State().items)
	end
	local function After(labels, label)
		for i, each in ipairs(labels) do
			if each == label then return labels[i + 1], i end
		end
	end
	-- PowerRows(labels) -> the rows of the Focus: power bar section, up to the next header.
	local function PowerRows(labels)
		local _, at = After(labels, "Focus: power bar")
		local rows = {}
		for i = at + 1, #labels do
			if labels[i]:find(": ", 1, true) then break end
			rows[labels[i]] = true
		end
		return rows
	end
	K.Options.Open("UnitFrames")
	local labels = Labels()
	assert(After(labels, "Frame to customise"), "the Unit Frames page offers Frame to customise")
	local next = After(labels, "Focus: power bar")
	assert(next == "Power bar", "under Focus: power bar the first row is Power bar, got " .. tostring(next))
	assert(not PowerRows(labels).Text, "with the bar off, its section hides Text")
	K.Options.Write("UnitFrames", "focus.power", true)
	assert(PowerRows(Labels()).Text, "with the bar on, its section shows Text")
	NoErrors(env, K, "settings window")
end

print("ok unitframes focus power: every focus form shows the mana bar and percent, fitted in its box, live in and out of combat, secret in a pull, free while off, and the settings path reads Focus: power bar > Power bar > Text")
