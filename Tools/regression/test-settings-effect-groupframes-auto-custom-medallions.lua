-- test-settings-effect-groupframes-auto-custom-medallions.lua: Own size's width, height and offsets resize and move the raid frames, live and written in combat, in a raid of twenty with the own size from fifteen, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = E.AutoKeys("custom")
E.Check({ E.Auto("medallions", "custom", keys) }, keys, "group frames Own size settings effect ok (medallions)")
