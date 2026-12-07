-- test-settings-effect-groupframes-blizzard.lua: Keep raid tools available hides and gives back the game's raid manager, live, in a raid of ten under both HUD styles; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local results = {}
for _, style in ipairs(E.STYLES) do results[#results + 1] = E.Manager(style) end
E.Check(results, { "blizzard.keepManager" }, "group frames Blizzard frames settings effect ok")
