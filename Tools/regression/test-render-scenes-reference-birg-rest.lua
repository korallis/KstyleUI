-- test-render-scenes-reference-birg-rest.lua: the Birg reference at rest (RENDER_REST=rest), run through test-render-scenes-reference-birg-auto.lua: no target text, no tray icon, the tray frame, its caps and the crest drawn, the guard empty.
rawset(_G, "BIRG_REST", true)
dofile("Tools/regression/test-render-scenes-reference-birg-auto.lua")
