-- test-text-floor-birg-spread.lua: test-text-floor-birg.lua's 11-unit text floor on the Birg reference at 5120x1440 Spread. In its own file so each stays inside its CPU budget.
rawset(_G, "BIRG_TEXT_FLOOR_SPREAD", true)
dofile("Tools/regression/test-text-floor-birg.lua")
