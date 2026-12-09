-- test-minimap-battleground-screens.lua: in the Birg layout Blizzard's battleground column, measured with its carriers' faction and cast bar icons, stands one gap left of the map and one gap under the durability doll, on screen and clear of every live Birg card but the boss frames, the map's buttons and the doll, at 1920x1080, 2560x1440 and 5120x1440 centred and spread, at the game's UI scales 0.64, pixel-perfect and 1, in the damage, tank and healer meter configs.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local env, K = Checks.Boot("Birg")
local role = "DAMAGER"
env.UnitGroupRolesAssigned = function() return role end
for _, r in ipairs(Checks.ROLES) do
	K.Options.Write("Meters", "roles." .. r, "both")
end
Battleground.Enter(env)
local configs, shared = 0, 0
for _, screen in ipairs(Checks.SCREENS) do
	local w, h, spread = screen[1], screen[2], screen[3]
	for _, scale in ipairs({ 0.64, 768 / h, 1 }) do
		for _, r in ipairs(Checks.ROLES) do
			role = r
			Battleground.Screen(env, K, w, h, scale, "auto", spread)
			env.FireEvent("PLAYER_ROLES_ASSIGNED")
			env.RunTimers()
			Checks.Prime(env, K)
			local what = ("Birg %dx%d%s scale %.4f %s"):format(w, h, spread and " Spread" or "", scale, r)
			assert(K.Layout.Live("meters.damage") or K.Layout.Live("meters.threat"), what .. ": no meter card is live")
			shared = shared + Checks.LeftOfMap(env, K, what)
			configs = configs + 1
		end
	end
end
Checks.NoErrors(env, K, "the screens")
print(("minimap battleground screens ok: left of the map in %d configurations (%d share Birg's boss frames' place)"):format(configs, shared))
