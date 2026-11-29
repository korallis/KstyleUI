-- test-perf-popoff-draw-rest.lua: the warlock's and druid's signature pop-offs, all lit at once, keep the suite under its draw limit from rise to fold, and the druid's five readable then five secret combo points with them stay under its combined crown limit (Tools/regression/popoff_draw.lua).
dofile("Tools/regression/popoff_draw.lua").Check({ "WARLOCK", "DRUID" })
