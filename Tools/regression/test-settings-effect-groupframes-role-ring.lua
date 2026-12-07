-- test-settings-effect-groupframes-role-ring.lua: Role rings draw in the portrait's place, live, on party frames with portraits on under both HUD styles, and the row is hidden where no ring can stand: party frames with portraits off and raid frames.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local results, problems = {}, {}
local function Hidden(result, key)
	local verdict = result.keys[key]
	local shown = verdict and verdict.shown or "not judged"
	if shown ~= "hidden" then problems[#problems + 1] = result.label .. ": " .. key .. " is " .. shown .. ", but no ring can stand there" end
end

for _, style in ipairs(E.STYLES) do
	results[#results + 1] = E.RoleRing(style, "party", true)
	local off, raid = E.RoleRing(style, "party", false), E.RoleRing(style, "raid")
	results[#results + 1], results[#results + 2] = off, raid
	Hidden(off, "party.roleRing")
	Hidden(raid, "raid.roleRing")
end
Effect.Print(results)
for _, text in ipairs(Effect.Covered(results, { "party.roleRing" })) do problems[#problems + 1] = text end
Effect.Assert(results, problems)
print("group frames Role rings settings effect ok")
