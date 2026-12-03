-- test-render-scenes-reference-birg.lua: the Birg reference draws its own hunter fixture under Medallions with Birg's bundle, strict and in place (the boss column where its clamp puts it), the hunter's two debuffs with their timers in the target row, and the crest's power gauge as the swept sector headless Chrome draws from Tools/render/render.js.
dofile("Tools/regression/render_birg_lib.lua").Check()
print("ok test-render-scenes-reference-birg")
