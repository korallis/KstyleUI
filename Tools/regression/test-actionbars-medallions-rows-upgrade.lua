-- test-actionbars-medallions-rows-upgrade.lua: for a profile that applied the Medallions Extra bars layout Two rows on the slab while it still saved fixed places for bars 4 and 5, picking Off and then Two rows on the slab replaces those places so that bars 1 and 2 at Button size 64 no longer reach into bars 4 and 5 and bars 4 and 5 follow later size changes, and Off still brings back the places bars 4 and 5 had before the first pick, a player's own place included.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

-- 1920x1080 and 3440x1440 are the screens of the report that found bars 4 and 5 held still.
local SCREENS = { { 1920, 1080 }, { 3440, 1440 } }
local UPPER = { bar4 = "bar1", bar5 = "bar2" }

local function Drawn(bar)
	local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local s = button:GetEffectiveScale()
			l, b = math.min(l, button:GetLeft() * s), math.min(b, button:GetBottom() * s)
			r, t = math.max(r, button:GetRight() * s), math.max(t, button:GetTop() * s)
		end
	end
	assert(l < r, bar.def.key .. " shows buttons")
	return { l, b, r, t }
end

-- Rise(env, K, upper) -> how far, in root units, the upper bar's shown buttons stand above its lower bar's; at or below 0 they overlap.
local function Rise(env, K, upper)
	local bars = env._addons.KstyleUI_ActionBars.bars
	return (Drawn(bars[upper])[2] - Drawn(bars[UPPER[upper]])[4]) / K.Scale.Root():GetEffectiveScale()
end

local function Places(K)
	local positions, out = K.Store.Layout(), {}
	for upper in pairs(UPPER) do
		local key = "actionbars." .. upper
		out[upper] = { own = CoreEnv.DeepCopy(positions[key]), styled = CoreEnv.DeepCopy(positions["medallions:" .. key]) }
	end
	return out
end

local function Pick(env, K, value)
	K.Options.Write("ActionBars", "extraBarsLayout", value)
	env.RunTimers()
	assert(K.Store.Module("ActionBars").extraBarsApplied == value, value .. " applies")
end

for _, screen in ipairs(SCREENS) do
	local label = screen[1] .. "x" .. screen[2]
	local env, K = Suite.New(nil, screen[1], screen[2], nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	-- The player moved bar 5 to a place of their own before picking Two rows on the slab.
	assert(K.Layout.Update("actionbars.bar5", { anchor = "BOTTOM", x = 400, y = 300 }))
	env.RunTimers()
	local before = Places(K)
	assert(before.bar5.own and before.bar5.own.x == 400, label .. ": bar 5 keeps the player's place")
	Pick(env, K, "rows")
	-- What the earlier version saved when it applied Two rows on the slab: bars 4 and 5 fixed one socket gap above bars 1 and 2 as they stood then.
	local positions, rootWidth = K.Store.Layout(), K.Layout.RootSize()
	local _, _, _, gap = K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), "actionbars.bar1", nil, "medallions")
	for upper, lower in pairs(UPPER) do
		local x, y, w, h = K.Layout.Rect("actionbars." .. lower)
		positions["medallions:actionbars." .. upper] = { anchor = "BOTTOM", x = x + w / 2 - rootWidth / 2, y = y + h + gap, scale = K.Layout.Get("actionbars." .. lower).scale }
	end
	env.FireEvent("PLAYER_LOGOUT")
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))

	local up, UK = Suite.New(CoreEnv.DeepCopy(env.KstyleUIDB), screen[1], screen[2])
	up.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	up.RunTimers()
	local saved = Places(UK)
	UK.Options.Write("ActionBars", "bar1.size", 64)
	UK.Options.Write("ActionBars", "bar2.size", 64)
	up.RunTimers()
	for upper in pairs(UPPER) do
		assert(Rise(up, UK, upper) <= 0, string.format("%s: the saved place holds %s still while %s grows into it (%.1f units)", label, upper, UPPER[upper], Rise(up, UK, upper)))
	end
	-- Picking the preset that is already applied changes nothing, so it cannot replace those places.
	Pick(up, UK, "rows")
	local same, where = CoreEnv.DeepEqual(Places(UK), saved)
	assert(same, label .. ": picking Two rows on the slab again keeps the saved places, " .. tostring(where))
	Pick(up, UK, "off")
	same, where = CoreEnv.DeepEqual(Places(UK), before)
	assert(same, label .. ": Off brings back the places from before the first pick, " .. tostring(where))
	Pick(up, UK, "rows")
	-- From here bars 4 and 5 follow bars 1 and 2 like a profile that never saved those places, also when the size changes again.
	local pad = UK.Setup.Layouts.MEDALLIONS_SLAB.pad
	for _, size in ipairs({ 64, 49, 64 }) do
		UK.Options.Write("ActionBars", "bar1.size", size)
		UK.Options.Write("ActionBars", "bar2.size", size)
		up.RunTimers()
		for upper in pairs(UPPER) do
			local rise = Rise(up, UK, upper)
			assert(rise > 0 and rise < pad, string.format("%s: after Off and Two rows on the slab, at Button size %d %s stands %.1f units above %s, inside the plate's %d-unit pad", label, size, upper, rise, UPPER[upper], pad))
		end
	end
	Pick(up, UK, "off")
	same, where = CoreEnv.DeepEqual(Places(UK), before)
	assert(same, label .. ": Off again brings back the same places, " .. tostring(where))
	assert(#up._errors == 0 and UK.ErrorCount() == 0, label .. ": " .. tostring(up._errors[1]))
end
print("ok - test-actionbars-medallions-rows-upgrade")
