-- test-meters-battleground.lua: Emma's Warsong Gulch report (DC-20261207-17). Under Birg the damage card sits under the
-- minimap, where Blizzard's battleground column (the capture bar and the flag carriers, battleground_env.lua) lands on
-- it at common game UI scales. In a battleground the card steps straight down below the column and comes back on the
-- way out. Across Birg's screens, game UI scales and Interface sizes: the card outside a battleground stands at Birg's
-- written place; in a battleground it never meets the column, keeps its column and size, stays on screen, and where
-- Birg fits (Layouts.Fits) it meets no card the collision test keeps apart from it, nor the durability doll Edit Mode
-- sets left of the map; a place the player saved never moves; no Edit Mode layout is written; Meters switched off does
-- no battleground work at all.
local Battleground = dofile("Tools/regression/battleground_env.lua")

local DAMAGE = "meters.damage"
local MOVERS = { ["meters.damage"] = true, ["meters.threat"] = true, ["meters.damage2"] = true }
local DOLL_WIDTH, DOLL_HEIGHT, DOLL_TOP = 60, 75, 80

local env, K, edit = Battleground.Boot("Birg", "medallions", 1920, 1080, 768 / 1080)
local Layouts = K.Setup.Layouts
assert(K.Layout.Live(DAMAGE), "Birg shows KstyleUI's damage window, so its card is live")

local function Near(a, b) return math.abs(a - b) < 0.01 end
local function Same(a, b)
	return Near(a[1], b[1]) and Near(a[2], b[2]) and Near(a[3], b[3]) and Near(a[4], b[4])
end
local function Show(r) return ("%.1f,%.1f,%.1f,%.1f"):format(r[1], r[2], r[3], r[4]) end
local function Rect(key) return { Battleground.Rect(K, key) } end
local function Column() return { Battleground.Column(env, K) } end

-- Birg's written place for the card: the anchor and offsets Setup's own layout gives it.
local written = Layouts.Style("Birg", DAMAGE, "medallions")
local placed = K.Layout.Get(DAMAGE)
assert(placed.anchor == written.anchor and Near(placed.x, written.x) and Near(placed.y, written.y),
	"outside a battleground the damage card stands at Birg's written place")

-- Obstacles: every live card the collision test keeps apart from the damage card (test-setup-collisions.lua apart:
-- not itself, not its dock), and Blizzard's durability doll, which KstyleUI's Edit Mode layout sets left of the map.
local function Obstacles(column)
	local out = { { key = "the battleground column", rect = column } }
	for _, element in ipairs(Layouts.ELEMENTS) do
		local key = element.key
		if not MOVERS[key] and K.Layout.Live(key) and Layouts.Shown("Birg", key) ~= false
			and Layouts.Dock(key) ~= DAMAGE and Layouts.Dock(DAMAGE) ~= key then
			local rect = Rect(key)
			if rect[1] then out[#out + 1] = { key = key, rect = rect } end
		end
	end
	local map = Rect("minimap.main")
	local k = K.Scale.Root():GetEffectiveScale() / env.UIParent:GetEffectiveScale()
	local right, top = map[1] - Layouts.GAP, map[4] - DOLL_TOP / k
	out[#out + 1] = { key = "the durability doll", rect = { right - DOLL_WIDTH / k, top - DOLL_HEIGHT / k, right, top } }
	return out
end

-- A twin file (test-meters-battleground-wide.lua) runs the ultrawide screens through the same sweep, so neither file
-- passes its CPU budget, and skips the single-screen checks after it.
local SCREENS = rawget(_G, "BATTLEGROUND_SCREENS") or { { 1920, 1080 }, { 2560, 1440 }, { 3456, 2234 } }
local TWIN = rawget(_G, "BATTLEGROUND_SCREENS") ~= nil
local SIZES = { "auto", 0.6, 1.5 }
local moved, stayed, checkedClear = 0, 0, 0
for _, size in ipairs(SIZES) do
	for _, screen in ipairs(SCREENS) do
		local width, height, spread = screen[1], screen[2], screen[3]
		for _, scale in ipairs({ 0.64, 768 / height, 1 }) do
			Battleground.Screen(env, K, width, height, scale, size, spread)
			local label = ("Birg %dx%d%s, game UI scale %.4f, Interface size %s"):format(width, height, spread and " Spread" or "", scale, tostring(size))
			local home, column, attempts = Rect(DAMAGE), Column(), edit.attempts or 0
			Battleground.Enter(env)
			local away = Rect(DAMAGE)
			if Battleground.Meets(home, column) then
				moved = moved + 1
				assert(not Battleground.Meets(away, column), label .. ": in a battleground the damage card meets the flag-carrier column at " .. Show(away) .. " (column " .. Show(column) .. ")")
				assert(Near(away[1], home[1]) and Near(away[3] - away[1], home[3] - home[1]) and Near(away[4] - away[2], home[4] - home[2]) and away[4] < home[4],
					label .. ": the card steps straight down at its own size, from " .. Show(home) .. " to " .. Show(away))
				local rw, rh = K.Layout.RootSize()
				assert(away[1] >= 0 and away[2] >= 0 and away[3] <= rw + 0.01 and away[4] <= rh + 0.01, label .. ": the battleground place leaves the screen at " .. Show(away))
				if Layouts.Fits("Birg", width, height, 1080 / rh, nil, nil, nil, "medallions") then
					checkedClear = checkedClear + 1
					for _, obstacle in ipairs(Obstacles(column)) do
						assert(not Battleground.Meets(away, obstacle.rect), label .. ": the battleground place " .. Show(away) .. " meets " .. obstacle.key .. " at " .. Show(obstacle.rect))
					end
				end
			else
				stayed = stayed + 1
				assert(Same(away, home), label .. ": the card clear of the column moved in a battleground, from " .. Show(home) .. " to " .. Show(away))
			end
			Battleground.Leave(env)
			assert(Same(Rect(DAMAGE), home), label .. ": leaving the battleground puts the card back at " .. Show(home) .. ", not " .. Show(Rect(DAMAGE)))
			assert((edit.attempts or 0) == attempts, label .. ": the battleground trip wrote an Edit Mode layout")
		end
	end
end
assert(moved > 0 and stayed > 0 and checkedClear > 0,
	("the sweep reaches both cases: %d configurations met the column, %d did not, %d were checked against every card"):format(moved, stayed, checkedClear))
local summary = ("ok: Birg's damage card steps below the battleground column in %d configurations, stays put in %d, and is clear of every card in %d"):format(moved, stayed, checkedClear)
if TWIN then
	assert(#env._errors == 0 and K.ErrorCount() == 0, "the battleground trips raised: " .. tostring(env._errors[1]))
	print(summary)
	return
end

-- A place the player saved stands, even where it meets the column; the positive control first shows the default
-- place moves at this screen.
Battleground.Screen(env, K, 1920, 1080, 768 / 1080, "auto")
local home, column = Rect(DAMAGE), Column()
assert(Battleground.Meets(home, column), "at 1920x1080 and the pixel-perfect game scale Birg's card meets the column")
Battleground.Enter(env)
assert(not Battleground.Meets(Rect(DAMAGE), column), "the default place steps below the column")
Battleground.Leave(env)
local custom = K.Layout.Get(DAMAGE)
assert(K.Layout.Update(DAMAGE, { anchor = custom.anchor, x = custom.x - 30, y = custom.y - 20 }))
env.RunTimers()
-- Birg keeps the player's place under its HUD style, as Layout stores a styled element's place.
local STORE = "medallions:" .. DAMAGE
local saved, mine = K.Layout.Saved(STORE), Rect(DAMAGE)
assert(saved and saved.anchor and saved.y, "moving the card saved a place of the player's own")
assert(Battleground.Meets(mine, column), "the saved place still meets the column, so only the rule keeps it put")
Battleground.Enter(env)
assert(Same(Rect(DAMAGE), mine), "a saved place stands in a battleground: " .. Show(mine) .. " became " .. Show(Rect(DAMAGE)))
Battleground.Leave(env)
assert(Same(Rect(DAMAGE), mine), "a saved place stands after the battleground")
local after = K.Layout.Saved(STORE)
for field, value in pairs(saved) do
	assert(after[field] == value, "the saved " .. field .. " was rewritten")
end
assert(K.Layout.Update(DAMAGE, { anchor = written.anchor, x = written.x, y = written.y }))
env.RunTimers()

-- The threat card, when the player stops following the role and shows it beside the damage card, never meets the
-- column either.
local followRole = K.Options.Read("Meters", "followRole")
K.Options.Write("Meters", "followRole", false)
K.Options.Write("Meters", "threat.shown", true)
env.RunTimers()
assert(K.Layout.Live("meters.threat"), "the threat card shows once switched on")
Battleground.Enter(env)
assert(not Battleground.Meets(Rect("meters.threat"), column), "the threat card meets the column at " .. Show(Rect("meters.threat")))
assert(not Battleground.Meets(Rect(DAMAGE), column), "the damage card beside the threat card meets the column")
Battleground.Leave(env)
K.Options.Write("Meters", "threat.shown", false)
K.Options.Write("Meters", "followRole", followRole)
env.RunTimers()

-- A client with no IsInInstance, or a secret instance type, reads as outside a battleground: a loading screen and a
-- refresh of the card move nothing and raise nothing.
local isInInstance = env.IsInInstance
for _, case in ipairs({ { "no IsInInstance", nil }, { "a secret instance type", function() return true, env.Secret("pvp") end } }) do
	env.IsInInstance = case[2]
	Battleground.Enter(env)
	K.Layout.Refresh(DAMAGE)
	env.RunTimers()
	assert(#env._errors == 0 and K.ErrorCount() == 0, "with " .. case[1] .. " the card's placement raised: " .. tostring(env._errors[1]))
	assert(Same(Rect(DAMAGE), home), "with " .. case[1] .. " the card moved from " .. Show(home) .. " to " .. Show(Rect(DAMAGE)))
	Battleground.Leave(env)
end
env.IsInInstance = isInInstance

-- With Meters off a loading screen re-places no meter card; with it on, the same trip moves the card.
K.Modules.Disable("Meters")
env.RunTimers()
local refreshed = {}
local refresh = K.Layout.Refresh
K.Layout.Refresh = function(key, ...)
	refreshed[#refreshed + 1] = key
	return refresh(key, ...)
end
Battleground.Enter(env)
Battleground.Leave(env)
for _, key in ipairs(refreshed) do
	assert(not MOVERS[key], "Meters is off, yet a loading screen refreshed " .. key)
end
K.Modules.Enable("Meters")
env.RunTimers()
refreshed = {}
Battleground.Enter(env)
local seen = false
for _, key in ipairs(refreshed) do seen = seen or key == DAMAGE end
assert(seen, "with Meters on, entering a battleground re-places the damage card")
assert(not Battleground.Meets(Rect(DAMAGE), column), "with Meters back on, the card steps below the column")
Battleground.Leave(env)
K.Layout.Refresh = refresh

assert(#env._errors == 0 and K.ErrorCount() == 0, "the battleground trips raised: " .. tostring(env._errors[1]))
print(summary)
