-- test-unitframes-focus-power-scale.lua: the focus's mana number is drawn whole at every interface size and text size: on the ten focus forms each goes through the real layout, and from each the geometry is called over a grid of sizes. Every call must show the bar and give the number a box at least as wide as its widest value measures in the font it is drawn in and as tall as that font, and the layout must hand the geometry the size the client draws the number in, snapped to the pixel grid as the kit snaps it. Codex's review r2 of PR #1163 found a Frames plate at interface size 0.6 that hid the number at 120 by 71 and clipped it at 120 by 160. test-unitframes-focus-power-fonts.lua walks the fonts and formats; test-unitframes-focus-power-axes.lua walks the other keys.
local L = dofile("Tools/regression/focus_power_lib.lua")

local USER = { 0.6, 0.7, 0.8, 1.2, 1.5 }
local TEXT = { 0.8, 1.3 }

local failures, tally, off = {}, L.Tally(), {}

for _, f in ipairs(L.FORMS) do
	local b = L.Build(f)
	local K = b.K
	for _, u in ipairs(USER) do
		L.Through(b, tally, off, "interface size " .. u, function() K.Scale.SetUserScale(u) end)
	end
	K.Scale.SetUserScale(1)
	for _, fs in ipairs(TEXT) do
		L.Through(b, tally, off, "text size " .. fs, function() K.Options.Write("Appearance", "fontScale", fs) end)
	end
	assert(#b.env._errors == 0 and K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(b.env._errors[1]))
end

if #off > 0 then failures[#failures + 1] = "the geometry is not handed the size GetFont reports on: " .. table.concat(off, "; ") end
if tally.count > 0 then failures[#failures + 1] = tally.Report() end
assert(#failures == 0, #failures .. " checks fail:\n" .. table.concat(failures, "\n"))
print("ok unitframes focus power scale: " .. tally.checked .. " sizes over every interface size and text size on " .. #L.FORMS .. " focus forms draw the number whole")
