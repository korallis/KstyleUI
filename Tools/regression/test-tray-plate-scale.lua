-- test-tray-plate-scale.lua: a change of the interface scale lays the plate under the bare dock's clock again at the new scale, drawn and where a reload at that scale puts it (DC-20261207-9), in combat and out of it.
local Lib = dofile("Tools/regression/tray_plate_lib.lua")

local view = Lib.New()
Lib.Right(view, "at the starting scale", true)
local before = Lib.Plate(view)
for _, step in ipairs({ { 1.25, false }, { 0.85, true }, { 1, false } }) do
	local scale, combat = step[1], step[2]
	view.env.SetCombat(combat)
	view.K.Options.Write("Appearance", "uiScale", scale)
	view.Settle()
	local shown, drawn = Lib.Count(Lib.PlatePieces(view))
	assert(shown == 3 and drawn == 3, "interface scale " .. scale .. (combat and " in combat" or "") .. ": the plate stands drawn, " .. shown .. " shown, " .. drawn .. " drawn")
	view.env.SetCombat(false)
	view.Settle()
	Lib.Right(view, "interface scale " .. scale, true)
end
assert(Lib.Plate(view) == before, "back at the starting scale the plate draws as it began")
print("ok - the plate follows the interface scale")
