-- test-meters-battleground-wide.lua: test-meters-battleground.lua's Birg sweep on the 32:9 screen, Centred and Spread, in its own file so neither stays over its CPU budget.
rawset(_G, "BATTLEGROUND_SCREENS", { { 5120, 1440 }, { 5120, 1440, true } })
dofile("Tools/regression/test-meters-battleground.lua")
