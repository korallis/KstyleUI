-- test-setup-birg-controls-combat.lua: test-setup-birg-controls.lua's journeys into and out of Birg, picked in combat.
rawset(_G, "BIRG_CONTROLS", { journeys = true, combat = true })
dofile("Tools/regression/test-setup-birg-controls.lua")
