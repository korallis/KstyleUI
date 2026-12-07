-- test-settings-effect-groupframes-sort-party-frames.lua: class first, where it applies, the class order, a party order of its own and each of its places reorder party frames as picked, live and written in combat, under frames; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local keys = { "sort.classFirst", "sort.classFirstIn", "sort.partyOwn" }
for _, list in ipairs({ E.CLASS_ROWS, E.PARTY_CLASS_ROWS }) do
	for _, key in ipairs(list) do keys[#keys + 1] = key end
end
E.Check(E.PartySort("frames"), keys, "group frames party class order settings effect ok (frames)")
