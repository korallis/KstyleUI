-- focus_power_lib.lua: the focus forms, layout capture and judge of the focus mana number; test-unitframes-focus-power-axes.lua, test-unitframes-focus-power-scale.lua and test-unitframes-focus-power-fonts.lua call it so they run in parallel.
local U = dofile("Tools/regression/unitframes_env.lua")
local D = dofile("Tools/regression/databars_env.lua")

local L = { U = U, D = D }

L.MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 2900, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }

-- Each focus form a player can pick, with the settings that select it. Birg's bundle sets the focus cast bar to 21
-- units. The Frames "Vitals line" style draws the card form.
L.FORMS = {
	{ name = "Medallions fitted slab" },
	{ name = "Medallions unfitted slab", writes = { fittedSlabs = false } },
	{ name = "Birg's strip", birg = true },
	{ name = "Medallions plate", writes = { ["focus.style"] = "plate" } },
	{ name = "Birg's plate", birg = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames card", frames = true },
	{ name = "Frames plate", frames = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames card, power bar below", frames = true, writes = { ["focus.powerDetach"] = "BELOW" } },
	{ name = "Frames card, power bar above", frames = true, writes = { ["focus.powerDetach"] = "ABOVE" } },
	{ name = "Frames vitals line", frames = true, writes = { ["focus.style"] = "lumen" } },
}

-- The widest text each number format can show, signed and bare: a mana percentage of 100, and current and max
-- values as wide as the column the health text reserves for them (Format.ColumnWidth covers 10.2K / 10.2K).
L.WIDEST = {
	auto = { "100%", "100" }, percent = { "100%", "100" }, current = { "10.2K", "10.2K" },
	currentMax = { "10.2K / 10.2K", "10.2K / 10.2K" }, both = { "10.2K / 10.2K  100%", "10.2K / 10.2K  100" },
}

-- A focus form with a mage focus and the focus Power bar on, in an environment that measures text from the kit
-- fonts' real advances. raw is Geometry.Frame before any test wraps it. saved: the saved variables to load with, so
-- the first layout is already the form's.
function L.Build(f, saved)
	local env, K, ns = U.New({ frames = f.frames, saved = saved })
	env._textWidth = D.TextWidth
	env.SetCallLog(false)
	U.Lockdown(env, ns)
	for key, value in pairs(f.writes or {}) do K.Options.Write("UnitFrames", key, value) end
	if f.birg then K.Options.Write("UnitFrames", "focus.castbarHeight", 21) end
	K.Options.Write("UnitFrames", "focus.power", true)
	U.SetUnit(env, "focus", L.MAGE)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
	return { env = env, K = K, ns = ns, view = ns.Frames.Get("focus").views[1], raw = ns.Geometry.Frame, form = f }
end

function L.Copy(s)
	local c = {}
	for k, v in pairs(s) do c[k] = v end
	c.fonts = {}
	for element, t in pairs(s.fonts) do
		local e = {}
		for k, v in pairs(t) do e[k] = v end
		c.fonts[element] = e
	end
	return c
end

-- The focus's settings and text size as the layout last hands them to Geometry.Frame, and the number's drawn font,
-- after apply() changes something and the frame lays out at width by height. The call is recorded as it returns, so
-- a detached bar's inner call for the frame's body does not stand in for it.
function L.Capture(b, width, height, apply)
	local ns, K, got = b.ns, b.K, nil
	ns.Geometry.Frame = function(s, w, h, fs)
		local g = b.raw(s, w, h, fs)
		if s.kind == "focus" then got = { s = L.Copy(s), fs = fs, g = g } end
		return g
	end
	if apply then apply() end
	K.Layout.Set("unitframes.focus", "width", width + 1)
	K.Layout.Set("unitframes.focus", "width", width)
	K.Layout.Set("unitframes.focus", "height", height)
	b.env.RunTimers()
	ns.Geometry.Frame = b.raw
	assert(got, b.form.name .. ": no focus layout captured")
	got.path, got.size = b.view.powerText:GetFont()
	return got
end

local function Shows(s)
	return s.power and (s.powerText or "none") ~= "none" and s.powerText ~= "legacy"
end

local widths = {}
function L.Need(text, path, size)
	local key = text .. "|" .. tostring(path) .. "|" .. size
	widths[key] = widths[key] or D.TextWidth(text, path, size)
	return widths[key]
end

-- The wide formats a player opts into may be shortened by the client where no place beside a readable name holds them,
-- but their box still holds the first value.
local SHORTENS = { currentMax = true, both = true }

-- The first fault of one geometry, or nil: the bar must show, and the number's box hold its widest value at the size
-- it is drawn in (for a wide format, at least its first value) and be as tall as that size.
function L.Fault(g, s, cap)
	if not Shows(s) or g.form == "line" then return nil end
	if not (g.power and g.power.w > 0 and g.power.h > 0) then return "the power bar does not show" end
	local box = g.powerText
	if not (box and box.w > 0) then return "the number has no box" end
	local texts = L.WIDEST[s.powerText]
	local widest = (s.powerPercentSign and not g.powerBare) and texts[1] or texts[2]
	local need = L.Need(widest, cap.path, cap.size)
	local least = SHORTENS[s.powerText] and L.Need(L.WIDEST.current[1], cap.path, cap.size) or need
	if box.w + 1e-6 < least then return string.format("%s needs %.2f units, its box is %.2f", widest, least, box.w) end
	if box.h + 1e-6 < cap.size then return string.format("the box is %.2f units tall for a %.2f-unit font", box.h, cap.size) end
	return nil
end

-- Faults counted over many calls, keeping the first few.
function L.Tally()
	local t = { checked = 0, count = 0, first = {} }
	function t.Check(label, g, s, cap)
		t.checked = t.checked + 1
		local fault = L.Fault(g, s, cap)
		if fault then
			t.count = t.count + 1
			if #t.first < 12 then t.first[#t.first + 1] = label() .. ": " .. fault end
		end
	end
	function t.Report()
		return t.count .. " of " .. t.checked .. " settings hide or clip the focus number, first:\n  " .. table.concat(t.first, "\n  ")
	end
	return t
end

-- The values a schema setting can take: both states of a toggle, every choice, and a slider's ends, middle and the
-- small steps up from its low end, where a narrow detached bar or a thin bar first runs out of room.
function L.SchemaValues(ns, key)
	for _, row in ipairs(ns.Settings.Schema()) do
		if row.key == "focus." .. key then
			if row.type == "toggle" then return { true, false } end
			if row.type == "slider" then
				local values, seen = {}, {}
				for _, v in ipairs({ row.min, row.min + 1, row.min + 4, row.min + 8, row.min + 16, row.min + 28,
					math.floor((row.min + row.max) / 2 + 0.5), row.max }) do
					if v <= row.max and not seen[v] then seen[v], values[#values + 1] = true, v end
				end
				return values
			end
			local options = type(row.options) == "function" and row.options() or row.options
			local values = {}
			for _, option in ipairs(options or {}) do values[#values + 1] = option.value end
			return values
		end
	end
	error("the focus settings schema has no row for " .. key)
end

-- Direct geometry calls from a capture over a grid of geometry sizes, with set applied to the settings. read, when
-- given, wraps the settings so every key the geometry reads is recorded.
function L.Walk(b, cap, label, set, gridW, gridH, tally, read)
	for _, w in ipairs(gridW) do
		for _, h in ipairs(gridH) do
			local s = L.Copy(cap.s)
			for k, v in pairs(set) do
				if k:sub(1, 6) == "fonts." then s.fonts[k:match("^fonts%.(%a+)")].size = v else s[k] = v end
			end
			local g = b.raw(read and read(s) or s, w, h, cap.fs)
			tally.Check(function() return string.format("%s %dx%d, %s", b.form.name, w, h, label) end, g, s, cap)
		end
	end
end

L.GRID_W = { 120, 140, 200, 640 }
L.GRID_H = { 20, 24, 30, 40, 52, 71, 90, 160 }

-- One setting through the real layout at 200 by 90, then the geometry over the size grid from what the layout handed
-- it; undo, when given, puts the setting back. off collects each setting where the geometry is not handed the size
-- the client draws the number in: what GetFont reports after the layout.
function L.Through(b, tally, off, label, apply, undo)
	local cap = L.Capture(b, 200, 90, apply)
	if Shows(cap.s) and not (cap.s.number and cap.s.number.size == cap.size) then off[#off + 1] = b.form.name .. ", " .. label end
	L.Walk(b, cap, label, {}, L.GRID_W, L.GRID_H, tally)
	if undo then undo() end
end

return L
