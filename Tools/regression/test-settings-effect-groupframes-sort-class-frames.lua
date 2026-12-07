-- test-settings-effect-groupframes-sort-class-frames.lua: the class order reorders raid frames sorted by class as picked, live and written in combat, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.RaidSort("frames", "CLASS") }, E.CLASS_ROWS, "group frames class sort settings effect ok (frames)")
