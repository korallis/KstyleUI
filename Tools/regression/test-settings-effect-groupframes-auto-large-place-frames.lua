-- test-settings-effect-groupframes-auto-large-place-frames.lua: Compact frames' offsets move the raid frames, live and written in combat, in a raid of thirty, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.AutoKeys("large", { "X", "Y" })
E.Check({ E.Auto("frames", "large", keys) }, keys, "group frames Compact frames offsets settings effect ok (frames)")
