-- test-settings-effect-groupframes-auto-large-size-medallions.lua: Compact frames' width and height resize the raid frames, live and written in combat, in a raid of thirty, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.AutoKeys("large", { "Width", "Height" })
E.Check({ E.Auto("medallions", "large", keys) }, keys, "group frames Compact frames size settings effect ok (medallions)")
