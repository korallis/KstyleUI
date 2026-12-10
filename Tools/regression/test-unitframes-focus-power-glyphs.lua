-- test-unitframes-focus-power-glyphs.lua: the focus's power text keeps its glyphs clear of every other text in every number format and at large fonts. On the ten focus forms, through the real layout, in each format wider than a percentage (Current; Current and max; Current, max and percentage) and with the power or the level font at 28 or 32 (a slab draws the number in its level font), from 120 to 200 units wide and 24 to 160 tall, the power text's glyph run must not meet the name's, the health texts', the level's or the caption's. A glyph run is the shown text's measured width placed in its box by its justification, and its band the box's centre plus and minus 0.35 of the size it draws, as test-unitframes-focus-power-sizes.lua measures it. The number's box crosses its row where its font is taller than the row, and a wide format on the bar reaches the health text (Codex's review r2 of PR #1163): on a compact plate the last place spanned the bar's row while the name and health text kept their room, and on a slab the number on the power bar met the health text above it.
local L = dofile("Tools/regression/focus_power_lib.lua")
local U, D = L.U, L.D

local FONTS = { 28, 32 }
local FORMATS = { "current", "currentMax", "both" }
local WIDTHS = { 120, 140, 200 }
local HEIGHTS = { 24, 30, 40, 52, 72, 90, 160 }
local OTHERS = { "name", "healthText", "healthSub", "levelText", "caption" }

-- A shown text's glyph run, or nil when it shows nothing.
local function Run(env, view, key)
	local box, text = view.geometry[key], view[key]
	if not (box and text and box.w > 0 and text:IsVisible()) then return nil end
	local shown = (U.Shown(env, text) or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	if shown == "" then return nil end
	local path, size = text:GetFont()
	local w = math.min(D.TextWidth(shown, path, size), box.w)
	local justify = text:GetJustifyH()
	local x = justify == "RIGHT" and box.x + box.w - w or justify == "CENTER" and box.x + (box.w - w) / 2 or box.x
	local centre = box.y + box.h / 2
	return { x0 = x, x1 = x + w, y0 = centre - 0.35 * size, y1 = centre + 0.35 * size, text = shown }
end

local function Meet(a, b)
	return math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > 1e-6 and math.min(a.y1, b.y1) - math.max(a.y0, b.y0) > 1e-6
end

-- Each setting the walk applies, as a label and the settings key and value it writes.
local SETTINGS = {}
for _, format in ipairs(FORMATS) do SETTINGS[#SETTINGS + 1] = { "format " .. format, "focus.powerText", format } end
for _, element in ipairs({ "power", "level" }) do
	for _, font in ipairs(FONTS) do
		SETTINGS[#SETTINGS + 1] = { element .. " font " .. font, "focus.fonts." .. element .. ".size", font }
	end
end

local checked, read, faults, first = 0, 0, 0, {}
for _, f in ipairs(L.FORMS) do
	local b = L.Build(f)
	local K, env, view = b.K, b.env, b.view
	env.SetCallLog(true)
	for _, setting in ipairs(SETTINGS) do
		local label, key, value = setting[1], setting[2], setting[3]
		local before = K.Options.Read("UnitFrames", key)
		K.Options.Write("UnitFrames", key, value)
		for _, w in ipairs(WIDTHS) do
			for _, h in ipairs(HEIGHTS) do
				K.Layout.Set("unitframes.focus", "width", w)
				K.Layout.Set("unitframes.focus", "height", h)
				env.RunTimers()
				checked = checked + 1
				local number = Run(env, view, "powerText")
				if number then read = read + 1 end
				for _, other in ipairs(OTHERS) do
					local run = number and Run(env, view, other)
					if run and Meet(number, run) then
						faults = faults + 1
						if #first < 12 then
							first[#first + 1] = string.format("%s%s %dx%d, %s: %q meets the %s's %q", f.name,
								view.geometry.compact and " (compact)" or "", w, h, label, number.text, other, run.text)
						end
					end
				end
			end
		end
		K.Options.Write("UnitFrames", key, before)
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(env._errors[1]))
end

-- Positive controls: the judge read the number at every size, and it sees two runs that meet.
assert(read == checked, string.format("positive control: the number is read at every size, %d of %d", read, checked))
assert(Meet({ x0 = 0, x1 = 30, y0 = 0, y1 = 10 }, { x0 = 20, x1 = 60, y0 = 8, y1 = 14 }), "positive control: two runs that meet are caught")
assert(faults == 0, faults .. " of " .. checked .. " sizes draw the number's glyphs over another text's, first:\n  " .. table.concat(first, "\n  "))
print("ok unitframes focus power glyphs: " .. checked .. " sizes in every wide number format and at power and level fonts 28 and 32 on " .. #L.FORMS .. " focus forms keep the power text's glyphs clear of every other text")
