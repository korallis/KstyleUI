-- test-render-scenes-reference-birg.lua: the Birg reference draws its own hunter fixture under Medallions with Birg's bundle, strict and in place (the boss column's top 29 under the root's, whether its clamp moves it or not), the hunter's two debuffs with their timers in the target row, and the crest's power gauge as a radial item, without Chrome (Tools/tests/test_render_radial.py draws its sector).
dofile("Tools/regression/render_birg_lib.lua").Check()
print("ok test-render-scenes-reference-birg")
