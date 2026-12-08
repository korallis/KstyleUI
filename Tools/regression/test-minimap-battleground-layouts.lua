-- test-minimap-battleground-layouts.lua: in the DPS, Tank and Healer layouts Blizzard's battleground column keeps Blizzard's place and look, with both flags taken and through Blizzard's re-anchor, and KstyleUI sets no script and writes no field on its frames.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local function Session(layout)
	local env, K = Checks.Boot(layout)
	local blizzard, Untouched = Checks.Guard(env)
	Battleground.Enter(env)
	Checks.Prime(env, K)
	Checks.AtBlizzard(env, layout)
	Checks.Plain(env, K, blizzard, layout)
	env.ManageFramePositions()
	Checks.AtBlizzard(env, layout .. " after Blizzard's re-anchor")
	Untouched(layout)
	Checks.NoErrors(env, K, layout)
end

for _, layout in ipairs({ "DPS", "Tank", "Healer" }) do
	Session(layout)
	collectgarbage("collect")
end
print("minimap battleground layouts ok: DPS, Tank and Healer keep Blizzard's place and look")
