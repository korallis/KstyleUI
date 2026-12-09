-- test-render-scenes-reference-birg-rest.lua: the Birg reference at rest (RENDER_REST=rest), run through test-render-scenes-reference-birg-auto.lua: no target text, no tray icon, the tray's body, inlay, caps and plate and the crest's socket, class crest, bezel and glass drawn, the guard empty.
rawset(_G, "BIRG_REST", true)
dofile("Tools/regression/test-render-scenes-reference-birg-auto.lua")
