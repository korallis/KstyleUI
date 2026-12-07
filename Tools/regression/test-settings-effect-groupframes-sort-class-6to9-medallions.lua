-- test-settings-effect-groupframes-sort-class-6to9-medallions.lua: the class order's places 6 to 9 reorder raid frames sorted by class as picked, live and written in combat, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.Keys("sort.class", 6, 9)
E.Check({ E.RaidSort("medallions", "CLASS", keys) }, keys, "group frames class sort 6 to 9 settings effect ok (medallions)")
