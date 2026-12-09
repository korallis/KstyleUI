-- test-settings-effect-groupframes-sort-raid-5to9-medallions.lua: the class order's places 5 to 9 reorder each raid group as picked, live and written in combat, with groups side by side and class first on, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.Keys("sort.class", 5, 9)
E.Check({ E.RaidSort("medallions", "GROUP", keys) }, keys, "group frames raid class order 5 to 9 settings effect ok (medallions)")
