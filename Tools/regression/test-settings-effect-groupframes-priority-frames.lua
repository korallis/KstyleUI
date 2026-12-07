-- test-settings-effect-groupframes-priority-frames.lua: each Debuff priority place reorders the debuff row as picked, live, on party and raid frames with a debuff of every kind up, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.Priority("frames", "party"), E.Priority("frames", "raid") }, E.Keys("auras.priority", 1, 4), "group frames Debuff priority settings effect ok (frames)")
