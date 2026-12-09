-- test-settings-effect-groupframes-priority-party-frames.lua: each Debuff priority place reorders the debuff row as picked, live, on party frames with a debuff of every kind up, under frames; a fresh load draws the same as the live write; and with Debuff icons off every place greys and no value written to it changes anything (Codex round 2 #10 to #13).
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local results = { E.Priority("frames", "party") }
local off = E.PriorityIconsOff("frames", "party")
local problems = {}
for _, result in ipairs(off) do
	results[#results + 1] = result
	for _, verdict in ipairs(result.rows) do
		if verdict.shown ~= "disabled" then problems[#problems + 1] = result.label .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not greyed" end
	end
end
E.Check(results, E.Keys("auras.priority", 1, 4), "group frames Debuff priority settings effect ok (party, frames, and with Debuff icons off)", problems)
