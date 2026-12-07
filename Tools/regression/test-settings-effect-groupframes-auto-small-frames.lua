-- test-settings-effect-groupframes-auto-small-frames.lua: Larger frames' width, height and offsets resize and move the raid frames, live and written in combat, in a raid of ten, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.AutoKeys("small")
E.Check({ E.Auto("frames", "small", keys) }, keys, "group frames Larger frames settings effect ok (frames)")
