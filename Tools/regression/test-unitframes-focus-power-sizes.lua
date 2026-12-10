-- test-unitframes-focus-power-sizes.lua: a druid who Innervates her focus reads its mana at every size the focus takes. On every focus form (the Medallions slab fitted and unfitted, Birg's strip, the Medallions, Birg and Frames plates, the Frames card and the card's power bar detached below and above), from 120 to 200 units wide and 22 to 160 tall, turning on only Power bar shows the bar and, on or beside it, the number 66% or, where only that fits, 66, in a box at least as wide as its widest value (100% or 100) measures in its font and as tall as that font draws, inside the glass on a plate, its glyphs clear of the name's, the health text's and the current/max's. Codex's review r1 of PR #1163 found a 120-unit slab giving 66% 11 units at 76 tall and none at 104, a full plate 56 to 74 units tall with neither bar nor number, and a 120-unit plate giving 66% 8 units on its bar.
local U = dofile("Tools/regression/unitframes_env.lua")
local D = dofile("Tools/regression/databars_env.lua")
local W = U.W

local MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 2900, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }

-- Each focus form a player can pick, with the settings that select it. A plate under 36 units tall is the compact plate.
local FORMS = {
	{ name = "Medallions fitted slab" },
	{ name = "Medallions unfitted slab", writes = { fittedSlabs = false } },
	{ name = "Birg's strip", birg = true },
	{ name = "Medallions plate", writes = { ["focus.style"] = "plate" } },
	{ name = "Birg's plate", birg = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames card", frames = true },
	{ name = "Frames plate", frames = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames card, power bar below", frames = true, writes = { ["focus.powerDetach"] = "BELOW" } },
	{ name = "Frames card, power bar above", frames = true, writes = { ["focus.powerDetach"] = "ABOVE" } },
}
local WIDTHS = { 120, 130, 140, 150, 160, 180, 200 }

-- A form's frame with a mage focus and the focus Power bar turned on, and nothing else changed. Birg's bundle sets
-- the focus cast bar to 21 units.
local function Build(f)
	local env, K, ns = U.New({ frames = f.frames })
	U.Lockdown(env, ns)
	for key, value in pairs(f.writes or {}) do K.Options.Write("UnitFrames", key, value) end
	if f.birg then K.Options.Write("UnitFrames", "focus.castbarHeight", 21) end
	K.Options.Write("UnitFrames", "focus.power", true)
	U.SetUnit(env, "focus", MAGE)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
	return env, K, ns, ns.Frames.Get("focus").views[1]
end

-- Two texts collide where their boxes overlap across and their glyph boxes overlap down, a glyph box being the
-- text's centre plus and minus 0.35 of the size it draws, as test-unitframes-geometry measures it. The current/max
-- beside the number shares its line, so there any overlap across meets the number's glyphs.
local function Collides(view, a, b)
	local ra, rb = view.geometry[a], view.geometry[b]
	local _, sa = view[a]:GetFont()
	local _, sb = view[b]:GetFont()
	local across = math.min(ra.x + ra.w, rb.x + rb.w) - math.max(ra.x, rb.x)
	local ca, cb = ra.y + ra.h / 2, rb.y + rb.h / 2
	local down = math.min(ca + 0.35 * sa, cb + 0.35 * sb) - math.max(ca - 0.35 * sa, cb - 0.35 * sb)
	return across > 1e-6 and down > 1e-6
end

-- The first fault at this size, or nil, and the number shown.
local function Fault(env, view)
	local g = view.geometry
	if not (g.power and g.power.w > 0 and view.power:IsVisible()) then return "the power bar does not show" end
	local shown = view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
	if shown ~= "66%" and shown ~= "66" then return "the number reads " .. shown .. ", not 66% or 66" end
	local path, size = view.powerText:GetFont()
	local widest, box = shown == "66%" and "100%" or "100", W.LastCall(view.powerText, "SetSize")
	local need = D.TextWidth(widest, path, size)
	if box[1] + 1e-6 < need then return "the number's box is " .. box[1] .. " units wide where " .. widest .. " needs " .. need, shown end
	if box[2] + 1e-6 < size then return "the number's box is " .. box[2] .. " units tall for its " .. size .. "-unit font", shown end
	for _, other in ipairs({ "name", "healthText", "healthSub" }) do
		if g[other] and g[other].w > 0 and view[other]:IsVisible() and Collides(view, "powerText", other) then
			return "the number's glyphs meet the " .. other .. "'s", shown
		end
	end
	local glass, rect = g.glass, g.powerText
	if g.chrome and (rect.y < glass.y - 1e-6 or rect.y + rect.h > glass.y + glass.h + 1e-6) then
		return "the number's box " .. rect.y .. " to " .. rect.y + rect.h .. " leaves the glass " .. glass.y .. " to " .. glass.y + glass.h, shown
	end
	return nil, shown
end

local faults, checked, bare, compact, beside, heights = {}, 0, 0, 0, 0, {}
for _, f in ipairs(FORMS) do
	local env, K, ns, view = Build(f)
	local holder = ns.Frames.Get("focus").holder
	local count, first = 0, nil
	for _, width in ipairs(WIDTHS) do
		K.Layout.Set("unitframes.focus", "width", width)
		for height = 22, 160, 2 do
			K.Layout.Set("unitframes.focus", "height", height)
			env.RunTimers()
			checked = checked + 1
			local w, h = holder:GetSize()
			heights[h] = true
			if view.geometry.compact then compact = compact + 1 end
			local fault, shown = Fault(env, view)
			if shown == "66" then bare = bare + 1 end
			if shown and view.geometry.healthSub and view.healthSub:IsVisible() then beside = beside + 1 end
			if fault then
				count = count + 1
				first = first or (w .. " by " .. h .. " units: " .. fault)
			end
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(env._errors[1]))
	if count > 0 then faults[#faults + 1] = f.name .. ": " .. count .. " sizes fail, first " .. first end
end

assert(#faults == 0, #faults .. " focus forms fail at some size:\n" .. table.concat(faults, "\n"))
-- The sweep reached the focus's shortest and tallest, compact plates, sizes where only 66 fits, and sizes where the
-- current/max shows beside the number, so the glyph check met the text that shares the number's line.
assert(heights[24] and heights[160] and compact > 0 and bare > 0 and beside > 0, "the sweep met " .. checked .. " sizes, "
	.. compact .. " compact plates, " .. bare .. " numbers without their sign and " .. beside .. " with the current/max beside them, from 24 to 160 units tall")
print("ok unitframes focus power sizes: " .. checked .. " sizes on " .. #FORMS .. " focus forms show the bar and the whole number, " .. bare
	.. " of them without its sign, " .. beside .. " with the current/max beside it, glyphs apart")
