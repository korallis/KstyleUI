-- test-perf-popoff-draw.lua: the priest's signature pop-offs, all lit at once, keep the suite under its draw limit from rise to fold (Tools/regression/popoff_draw.lua; the warlock and druid are -rest, the shaman, warrior and rogue -last, where the rogue and druid also count their combo crown and jewels, readable and secret).
dofile("Tools/regression/popoff_draw.lua").Check({ "PRIEST" })
