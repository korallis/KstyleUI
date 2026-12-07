-- test-settings-effect-groupframes-sort-raid-frames.lua: class first, where it applies and the class order reorder each raid group as picked, live and written in combat, with groups side by side, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = { "sort.classFirst", "sort.classFirstIn" }
for _, key in ipairs(E.CLASS_ROWS) do keys[#keys + 1] = key end
E.Check({ E.RaidSort("frames", "GROUP") }, keys, "group frames raid class order settings effect ok (frames)")
