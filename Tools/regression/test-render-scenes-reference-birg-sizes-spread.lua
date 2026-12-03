-- test-render-scenes-reference-birg-sizes-spread.lua: test-render-scenes-reference-birg-sizes.lua's five screens with the Spread arrangement.
rawset(_G, "BIRG_SIZES_SPREAD", true)
dofile("Tools/regression/test-render-scenes-reference-birg-sizes.lua")
