-- test-settings-effect-groupframes-priority-raid-medallions.lua: each Debuff priority place reorders the debuff row as picked, live, on raid frames (a raid of 10) with a debuff of every kind up, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.Priority("medallions", "raid") }, E.Keys("auras.priority", 1, 4), "group frames Debuff priority settings effect ok (raid, medallions)")
