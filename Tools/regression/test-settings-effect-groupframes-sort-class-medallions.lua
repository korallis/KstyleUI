-- test-settings-effect-groupframes-sort-class-medallions.lua: the class order's places 1 to 5 reorder raid frames sorted by class as picked, live and written in combat, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.Keys("sort.class", 1, 5)
E.Check({ E.RaidSort("medallions", "CLASS", keys) }, keys, "group frames class sort 1 to 5 settings effect ok (medallions)")
