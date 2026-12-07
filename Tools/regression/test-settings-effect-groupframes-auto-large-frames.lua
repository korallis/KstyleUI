-- test-settings-effect-groupframes-auto-large-frames.lua: the large raid size's width, height and offsets resize and move the raid frames, live and written in combat, in a raid in that size's bracket, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.Auto("frames", "large") }, { "auto.largeWidth", "auto.largeHeight", "auto.largeX", "auto.largeY" }, "group frames large raid size settings effect ok (frames)")
