-- test-settings-effect-groupframes-sort-raid-5to9-frames.lua: the class order's places 5 to 9 reorder each raid group as picked, live and written in combat, with groups side by side and class first on, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.Keys("sort.class", 5, 9)
E.Check({ E.RaidSort("frames", "GROUP", keys) }, keys, "group frames raid class order 5 to 9 settings effect ok (frames)")
