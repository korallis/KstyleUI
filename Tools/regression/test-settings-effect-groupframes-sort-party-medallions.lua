-- test-settings-effect-groupframes-sort-party-medallions.lua: class first, where it applies and each place of the class order reorder party frames as picked, live and written in combat, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = { "sort.classFirst", "sort.classFirstIn" }
for _, key in ipairs(E.CLASS_ROWS) do keys[#keys + 1] = key end
E.Check({ E.PartyClassFirst("medallions") }, keys, "group frames party class first settings effect ok (medallions)")
