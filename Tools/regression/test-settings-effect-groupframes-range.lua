-- test-settings-effect-groupframes-range.lua: Out of range opacity fades a party member out of range to the opacity picked, both ends of the slider, live, under both HUD styles with Readable names and numbers on; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local results = {}
for _, style in ipairs(E.STYLES) do results[#results + 1] = E.Range(style) end
E.Check(results, { "range.alpha" }, "group frames Out of range opacity settings effect ok")
