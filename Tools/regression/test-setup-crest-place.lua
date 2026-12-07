-- test-setup-crest-place.lua: picking a layout in the setup puts the Medallions crest back on that layout's place, as it does every other element (DC-20261207-1: a warrior's Birg orb, with the rage readout, sat above the line between the player and the target). A crest moved in Layout Mode under DPS, or under Birg, and then Birg picked (out of combat, or in combat and settled when it ends) stands centred on Birg's axis with no saved place; DPS picked again puts a moved free crest back at DPS's place; and the Light setup without Action Bars leaves the crest where the player put it.
local AB = dofile("Tools/regression/actionbars_env.lua")
local W = AB.W

local CREST_KEY = "actionbars.crest"
local MOVED = { anchor = "BOTTOM", x = 140, y = 500 }

local function New()
	collectgarbage("collect")
	local env, K, ns = AB.New({ class = "WARRIOR", setup = function(e)
		e.UnitPowerType = function() return 1, "RAGE" end
		e.UnitPower = function() return 28 end
		e.UnitPowerMax = function() return 100 end
		e.UnitPowerPercent = function() return 0.28 end
		e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
		e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
	end })
	AB.Enable(env, K)
	env.RunTimers()
	return env, K, ns
end

local function Settle(env)
	env.RunTimers()
	W.Settle(env)
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
	assert(#env._blocked == 0, what .. ": blocked " .. table.concat(env._blocked, ", "))
end

local function Pick(env, K, layout, modules)
	assert(K.Setup.Apply({ layout = layout, hudStyle = "medallions", modules = modules or { ActionBars = true } }), "Setup.Apply refused " .. layout)
	Settle(env)
end

local function Move(env, K)
	assert(K.Layout.Update(CREST_KEY, MOVED), "Layout Mode moves the crest")
	Settle(env)
end

-- The crest's centre against the root's middle and the given height.
local function Off(K, height)
	local l, b, w, h = K.Layout.Rect(CREST_KEY)
	return l + w / 2 - K.Scale.Root():GetWidth() / 2, b + h / 2 - height
end

local function Near(a, b)
	return math.abs(a - b) < 1
end

local function Saved(K)
	local entry = K.Layout.Saved(CREST_KEY)
	return entry and entry.anchor ~= nil
end

local function OnAxis(env, K, ns, what)
	local dx, dy = Off(K, K.Setup.Layouts.Metric("Birg", "axis"))
	assert(ns.Slab.hub:GetParent() == ns.Slab.crest and ns.Slab.hub:IsVisible(), what .. ": the crest stands on the Crest element")
	assert(Near(dx, 0) and Near(dy, 0), string.format("%s: the crest is centred on Birg's axis, off by %.2f, %.2f", what, dx, dy))
	assert(not Saved(K), what .. ": no crest place is saved")
	Clean(env, K, what)
end

local function Moved(env, K, what)
	local dx, dy = Off(K, K.Setup.Layouts.Metric("Birg", "axis"))
	assert(not (Near(dx, 0) and Near(dy, 0)), what .. ": the moved crest stands off the axis")
	assert(Saved(K), what .. ": Layout Mode saved the crest's place")
	Clean(env, K, what)
end

-- 1. Moved under DPS while Free to move, then Birg picked.
do
	local env, K, ns = New()
	Pick(env, K, "DPS")
	K.Options.Write("Crest", "placement", "free")
	Settle(env)
	Move(env, K)
	Moved(env, K, "DPS, crest moved")
	Pick(env, K, "Birg")
	OnAxis(env, K, ns, "Birg picked after DPS")
	print("a crest moved under DPS stands on Birg's axis once Birg is picked")
end

-- 2. Moved under Birg, then Birg picked again, out of combat and in combat.
for _, combat in ipairs({ false, true }) do
	local env, K, ns = New()
	local what = combat and "Birg picked again in combat" or "Birg picked again"
	Pick(env, K, "DPS")
	Pick(env, K, "Birg")
	OnAxis(env, K, ns, "Birg")
	Move(env, K)
	Moved(env, K, "Birg, crest moved")
	if combat then
		env.SetCombat(true)
		Pick(env, K, "Birg")
		env.SetCombat(false)
		Settle(env)
	else
		Pick(env, K, "Birg")
	end
	OnAxis(env, K, ns, what)
	print("a crest moved under Birg stands on the axis again: " .. what)
end

-- 3. DPS picked again puts a moved free crest back at DPS's own place.
do
	local env, K, ns = New()
	Pick(env, K, "DPS")
	K.Options.Write("Crest", "placement", "free")
	Settle(env)
	local _, home = K.Layout.Rect(CREST_KEY)
	Move(env, K)
	Moved(env, K, "DPS, crest moved")
	Pick(env, K, "DPS")
	local _, back = K.Layout.Rect(CREST_KEY)
	assert(Near(back, home) and not Saved(K), string.format("DPS picked again: the crest is back at DPS's place, %.2f against %.2f", back, home))
	assert(math.abs(select(1, Off(K, 0))) < 1, "DPS picked again: the crest is centred")
	Clean(env, K, "DPS picked again")
	print("DPS picked again puts a moved free crest back at its place")
end

-- 4. The Light setup without Action Bars leaves the player's crest place alone.
do
	local env, K = New()
	Pick(env, K, "Birg")
	Move(env, K)
	local entry = K.Layout.Saved(CREST_KEY)
	K.Setup.PickLight(true)
	assert(K.Setup.Apply({ layout = "DPS", light = true, hudStyle = "medallions", modules = { ActionBars = false } }), "the Light setup applies")
	Settle(env)
	local after = K.Layout.Saved(CREST_KEY)
	assert(after and after.anchor == entry.anchor and after.x == entry.x and after.y == entry.y, "the Light setup without Action Bars keeps the crest's saved place")
	Clean(env, K, "the Light setup without Action Bars")
	print("the Light setup without Action Bars leaves the crest's place alone")
end

print("PASS test-setup-crest-place")
