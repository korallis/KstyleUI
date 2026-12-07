-- test-settings-effect-groupframes-range.lua: Out of range opacity fades a party member out of range to the opacity picked, both ends of the slider, live, under both HUD styles with Readable names and numbers on (its own opacity) and off; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local results = {}
for _, style in ipairs(E.STYLES) do
	for _, readable in ipairs({ true, false }) do results[#results + 1] = E.Range(style, readable) end
end
E.Check(results, { "range.alpha", "range.alphaReadable" }, "group frames Out of range opacity settings effect ok")
