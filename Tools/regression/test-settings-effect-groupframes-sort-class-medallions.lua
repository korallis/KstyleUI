-- test-settings-effect-groupframes-sort-class-medallions.lua: the class order reorders raid frames sorted by class as picked, live and written in combat, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.RaidSort("medallions", "CLASS") }, E.CLASS_ROWS, "group frames class sort settings effect ok (medallions)")
