-- test-tray-plate-layout-mode.lua: Layout Mode leaves the plate under the bare dock's clock standing and drawn, and when the experience bar moves in Layout Mode the dock and its plate follow (DC-20261207-9): after Layout Mode closes the plate draws where a new session given the same move draws it.
local Lib = dofile("Tools/regression/tray_plate_lib.lua")

local MOVE_X, MOVE_Y = 40, 24
local function Move(view)
	local xp = view.K.Layout.Get("databars.xp")
	assert(xp, "the experience bar is a layout element")
	assert(view.K.Layout.Update("databars.xp", { x = xp.x + MOVE_X, y = xp.y + MOVE_Y }), "the experience bar moves")
	view.Settle()
end
local function Drawn(view, label)
	local shown, drawn = Lib.Count(Lib.PlatePieces(view))
	assert(shown == 3 and drawn == 3, label .. ": the plate stands drawn, " .. shown .. " shown, " .. drawn .. " drawn")
end

local view = Lib.New()
local K = view.K
Lib.Right(view, "before Layout Mode", true)
local before = Lib.Plate(view)
assert(K.Layout.Enter() == true and K.Layout.IsActive(), "Layout Mode opens")
view.Settle()
Drawn(view, "in Layout Mode")
assert(Lib.Plate(view) == before, "opening Layout Mode leaves the plate where it was")
Move(view)
Drawn(view, "the experience bar moved in Layout Mode")
assert(Lib.Plate(view) ~= before, "the plate follows the dock when the experience bar moves")
K.Layout.Exit(true)
view.Settle()
Drawn(view, "Layout Mode closed after the move")
local moved = Lib.New()
Move(moved)
Drawn(moved, "a new session with the same move")
assert(Lib.Plate(view) == Lib.Plate(moved), "after Layout Mode the plate draws where a new session given the same move draws it\n  live: " .. Lib.Plate(view) .. "\n  new:  " .. Lib.Plate(moved))
Lib.NoErrors(view, "Layout Mode")
print("ok - Layout Mode keeps the plate with the dock")
