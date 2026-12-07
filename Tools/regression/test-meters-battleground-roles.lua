-- test-meters-battleground-roles.lua: the role layouts (DPS, Tank, Healer) and the Light card keep every meter card
-- clear of Blizzard's battleground column (battleground_env.lua) in both HUD styles, at 1920x1080 and 5120x1440 and the
-- pixel-perfect and 1.0 game UI scales, so the battleground step (test-meters-battleground.lua) never fires for them:
-- each card stands at the same place in and out of a battleground. Light picks no places of its own, so it runs over
-- the role layout the profile already holds, with only the Meters module kept as Light's card lets a player keep it.
local Battleground = dofile("Tools/regression/battleground_env.lua")

-- A twin file (test-meters-battleground-roles-frames.lua) runs the Frames HUD style, so neither file passes its CPU
-- budget.
local SCREENS = { { 1920, 1080 }, { 5120, 1440 } }
local STYLE = rawget(_G, "BATTLEGROUND_STYLE") or "medallions"
local CASES = { { "DPS", STYLE }, { "Tank", STYLE }, { "Healer", STYLE }, { "Light", STYLE } }

local function Show(r) return ("%.1f,%.1f,%.1f,%.1f"):format(r[1], r[2], r[3], r[4]) end
local function Same(a, b)
	for i = 1, 4 do
		if math.abs(a[i] - b[i]) >= 0.01 then return false end
	end
	return true
end

local env, K = Battleground.Boot(nil, nil, 1920, 1080, 768 / 1080)
local cards, trips = 0, 0
for _, case in ipairs(CASES) do
	local layout, style = case[1], case[2]
	Battleground.Screen(env, K, 1920, 1080, 768 / 1080, "auto")
	Battleground.Apply(env, K, layout, style)
	for _, screen in ipairs(SCREENS) do
		local width, height = screen[1], screen[2]
		for _, scale in ipairs({ 768 / height, 1 }) do
			Battleground.Screen(env, K, width, height, scale, "auto")
			local label = ("%s under %s at %dx%d, game UI scale %.4f"):format(layout, style, width, height, scale)
			local column, home = { Battleground.Column(env, K) }, {}
			for _, key in ipairs(Battleground.METERS) do
				if K.Layout.Live(key) then home[key] = { Battleground.Rect(K, key) } end
			end
			assert(home["meters.damage"], label .. ": the damage card is live")
			Battleground.Enter(env)
			for key, rect in pairs(home) do
				cards = cards + 1
				local away = { Battleground.Rect(K, key) }
				assert(not Battleground.Meets(away, column), label .. ": " .. key .. " meets the battleground column at " .. Show(away) .. " (column " .. Show(column) .. ")")
				assert(Same(away, rect), label .. ": " .. key .. " moved in a battleground, from " .. Show(rect) .. " to " .. Show(away))
			end
			Battleground.Leave(env)
			trips = trips + 1
		end
	end
end

assert(#env._errors == 0 and K.ErrorCount() == 0, "the battleground trips raised: " .. tostring(env._errors[1]))
print(("ok: %d meter cards across %d battleground trips under the role layouts and Light stay clear of the column, unmoved"):format(cards, trips))
