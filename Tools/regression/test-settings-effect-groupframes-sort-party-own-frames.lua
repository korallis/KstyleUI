-- test-settings-effect-groupframes-sort-party-own-frames.lua: a party class order of its own and each of its places reorder party frames as picked, live and written in combat, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = { "sort.partyOwn" }
for _, key in ipairs(E.PARTY_CLASS_ROWS) do keys[#keys + 1] = key end
E.Check({ E.PartyOwn("frames") }, keys, "group frames party class order settings effect ok (frames)")
