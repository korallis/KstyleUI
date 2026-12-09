-- test-settings-effect-groupframes-reminder-who.lua: each class buff's Who needs it row moves its missing buff to the members it names, live, on party frames with a tank, a healer, a rogue, a mage with no role and you, under both HUD styles; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local BUFFS = { "fortitude", "wild", "intellect", "spirit", "thorns", "salvation" }
local results, keys = {}, {}
for i, buff in ipairs(BUFFS) do
	keys[i] = "reminders." .. buff .. "Who"
	for _, style in ipairs(E.STYLES) do results[#results + 1] = E.Who(style, buff) end
end
E.Check(results, keys, "group frames Who needs it settings effect ok (party)")
