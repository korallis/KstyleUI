-- test-settings-effect-groupframes-reminder-who-off.lua: with a class buff's switch off, its Who needs it row hides and no choice written to it changes the party frames, under both HUD styles; switching the buff on is the control.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local BUFFS = { "fortitude", "wild", "intellect", "spirit", "thorns", "salvation" }
local results, problems = {}, {}
for _, buff in ipairs(BUFFS) do
	for _, style in ipairs(E.STYLES) do
		local key, result = "reminders." .. buff .. "Who", E.WhoOff(style, buff)
		results[#results + 1] = result
		local verdict = result.keys[key]
		local shown = verdict and verdict.shown or "not judged"
		if shown ~= "hidden" then problems[#problems + 1] = result.label .. ": " .. key .. " is " .. shown .. ", but its buff is off" end
	end
end
E.Effect.Assert(results, problems)
print("group frames Who needs it rows hide with their buff off ok (party)")
