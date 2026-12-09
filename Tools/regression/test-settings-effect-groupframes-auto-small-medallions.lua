-- test-settings-effect-groupframes-auto-small-medallions.lua: Larger frames' width, height and offsets resize and move the raid frames, live and written in combat, in a raid of ten, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.AutoKeys("small")
E.Check({ E.Auto("medallions", "small", keys) }, keys, "group frames Larger frames settings effect ok (medallions)")
