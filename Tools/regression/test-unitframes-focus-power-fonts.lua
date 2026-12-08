-- test-unitframes-focus-power-fonts.lua: the focus's mana number is drawn whole in every font and number format: on the ten focus forms the power and level font sizes, each number format and each face, set on both the power and the level text, go through the real layout, and from each the geometry is called over a grid of sizes. Every call must show the bar and give the number a box at least as wide as its widest value measures in the font it is drawn in and as tall as that font, and the layout must hand the geometry the size the client draws the number in. A slab draws the number in the level font, which the geometry did not read before Codex's review r2 of PR #1163, so a level font of 28 clipped 100% on the Medallions focus slab at its default size; and the geometry sized the number from an estimate of each format's width, which rejected places that fit and clipped Current and max. test-unitframes-focus-power-scale.lua walks the interface and text sizes; test-unitframes-focus-power-axes.lua walks the other keys.
local L = dofile("Tools/regression/focus_power_lib.lua")

local SIZES = { 6, 11, 20, 28, 32 }

local failures, tally, off = {}, L.Tally(), {}

do
	local b = L.Build(L.FORMS[1])
	local cap = L.Capture(b, 261, 76, function() b.K.Options.Write("UnitFrames", "focus.fonts.level.size", 28) end)
	local fault = L.Fault(b.view.geometry, cap.s, cap)
	if fault then failures[#failures + 1] = "Medallions fitted slab 261x76, level font 28: " .. fault end
end

for _, f in ipairs(L.FORMS) do
	local b = L.Build(f)
	local K = b.K
	local function Setting(label, key, value)
		local before = K.Options.Read("UnitFrames", key)
		L.Through(b, tally, off, label, function() K.Options.Write("UnitFrames", key, value) end,
			function() K.Options.Write("UnitFrames", key, before) end)
	end
	for _, element in ipairs({ "power", "level" }) do
		for _, size in ipairs(SIZES) do Setting(element .. " font " .. size, "focus.fonts." .. element .. ".size", size) end
	end
	for _, option in ipairs(L.SchemaValues(b.ns, "powerText")) do Setting("number format " .. option, "focus.powerText", option) end
	local power, level = K.Options.Read("UnitFrames", "focus.fonts.power.font"), K.Options.Read("UnitFrames", "focus.fonts.level.font")
	for _, option in ipairs(b.ns.Settings.FontOptions()) do
		L.Through(b, tally, off, "face " .. tostring(option.value), function()
			K.Options.Write("UnitFrames", "focus.fonts.power.font", option.value)
			K.Options.Write("UnitFrames", "focus.fonts.level.font", option.value)
		end, function()
			K.Options.Write("UnitFrames", "focus.fonts.power.font", power)
			K.Options.Write("UnitFrames", "focus.fonts.level.font", level)
		end)
	end
	assert(#b.env._errors == 0 and K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(b.env._errors[1]))
end

if #off > 0 then failures[#failures + 1] = "the geometry is not handed the size GetFont reports on: " .. table.concat(off, "; ") end
if tally.count > 0 then failures[#failures + 1] = tally.Report() end
assert(#failures == 0, #failures .. " checks fail:\n" .. table.concat(failures, "\n"))
print("ok unitframes focus power fonts: " .. tally.checked .. " sizes over every power and level font size, number format and face on " .. #L.FORMS .. " focus forms draw the number whole")
