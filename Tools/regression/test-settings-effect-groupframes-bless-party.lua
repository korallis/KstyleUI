-- test-settings-effect-groupframes-bless-party.lua: each class's Blessing row changes the missing blessing a paladin sees on that class, live, on party frames with you and four other classes, under both HUD styles; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local results = {}
for _, style in ipairs(E.STYLES) do results[#results + 1] = E.Bless(style, "party") end
local keys = {}
for i, class in ipairs({ "PALADIN", "PRIEST", "WARRIOR", "SHAMAN", "DRUID" }) do keys[i] = "reminders.bless" .. class end
E.Check(results, keys, "group frames class blessing settings effect ok (party)")
