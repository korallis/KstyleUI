-- test-settings-effect-groupframes-auto-small.lua: the larger raid size's width, height and offsets resize and move the raid frames, live and written in combat, in a raid of ten, under both HUD styles; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local results = {}
for _, style in ipairs(E.STYLES) do results[#results + 1] = E.Auto(style, "small") end
E.Check(results, { "auto.smallWidth", "auto.smallHeight", "auto.smallX", "auto.smallY" }, "group frames larger raid size settings effect ok")
