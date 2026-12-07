-- test-settings-effect-groupframes-auto-custom-medallions.lua: the custom raid size's width, height and offsets resize and move the raid frames, live and written in combat, in a raid in that size's bracket, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.Auto("medallions", "custom") }, { "auto.customWidth", "auto.customHeight", "auto.customX", "auto.customY" }, "group frames custom raid size settings effect ok (medallions)")
