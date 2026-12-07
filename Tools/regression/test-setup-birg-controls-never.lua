-- test-setup-birg-controls-never.lua: test-setup-birg-controls.lua's check that Light and the roles save the same settings with and without the Controls repair while Birg was never picked.
rawset(_G, "BIRG_CONTROLS", { never = true })
dofile("Tools/regression/test-setup-birg-controls.lua")
