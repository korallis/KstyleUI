-- test-settings-effect-groupframes-bless-raid-medallions.lua: each class's Blessing row changes the missing blessing a paladin sees on that class, live, in a raid of ten with all nine classes, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = {}
for i, class in ipairs(E.CLASSES) do keys[i] = "reminders.bless" .. class end
E.Check({ E.Bless("medallions", "raid") }, keys, "group frames class blessing settings effect ok (raid, medallions)")
