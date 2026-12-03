-- test-actionbars-crest-crisp.lua: an own layout's crest (Birg's orb, Free to move and Minimal on the Crest element, KstyleUI_ActionBars/Slab.lua Crisp) draws on whole physical pixels: picked after DPS, at 1280x720, 1920x1080, 2560x1440 and 3840x2160, the hub's corners, its socket, seat and seat ring, and the class energy's quad all sit on whole pixels, where the hub had kept the size it was snapped to at scale 1 and stood 0.6 px off at 1920x1080 under the 0.6 scale; leaving Birg for DPS gives the joined crest back its first size, and on each screen where DPS draws it at scale 1, the scale its art was built at (1280x720, 1920x1080 and 3840x2160 here), every piece of it exactly as it was.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local W = AB.W

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3840, 2160 } }
local exact = 0

-- The power readout Birg wears reads these: rage as a plain value, as test-actionbars-birg-orb.lua gives it.
local function Power(e)
	e.UnitPowerType = function() return 1, "RAGE" end
	e.UnitPower = function() return 40 end
	e.UnitPowerMax = function() return 100 end
	e.UnitPowerPercent = function() return 0.4 end
	e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
	e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
end

local function Whole(v)
	return math.abs(v - math.floor(v + 0.5)) <= 0.01
end

local function Apply(env, K, name)
	assert(K.Setup.Apply({ layout = name, hudStyle = "medallions", modules = { ActionBars = true } }), "Setup.Apply refused " .. name)
	env.RunTimers()
	W.Settle(env)
end

-- Pixels(env, region, height) -> left, top, right, bottom of the region in physical pixels.
local function Pixels(env, region, height)
	local r = assert(Scene.RectSolver(env):rect(region), "the region is placed")
	local k = height / 768
	return r[1] * k, (768 - r[4]) * k, r[3] * k, (768 - r[2]) * k
end

local function OnGrid(env, region, height, what)
	local l, t, r, b = Pixels(env, region, height)
	assert(Whole(l) and Whole(t) and Whole(r) and Whole(b), string.format("%s is on whole pixels, got %.3f %.3f %.3f %.3f", what, l, t, r, b))
end

-- Pieces(ns) -> the crest's pieces this file follows, by name.
local function Pieces(ns)
	local hub = ns.Slab.hub
	local out = { hub = hub, socket = hub.socket, seat = hub.seat, crest = hub.crest, bloom = hub.bloom, plaque = hub.plaque }
	for i = 1, #hub.seatRing do out["ring" .. i] = hub.seatRing[i] end
	return out
end

-- Shape(env, ns, height) -> each piece's edges in pixels from the hub's top left corner, and the hub's own size.
local function Shape(env, ns, height)
	local out, pieces = {}, Pieces(ns)
	local hl, ht = Pixels(env, pieces.hub, height)
	for name, region in pairs(pieces) do
		local l, t, r, b = Pixels(env, region, height)
		out[name] = { l - hl, t - ht, r - hl, b - ht }
	end
	return out
end

for _, size in ipairs(SCREENS) do
	local at = size[1] .. "x" .. size[2]
	collectgarbage("collect")
	local env, K, ns = AB.New({ class = "WARRIOR", width = size[1], height = size[2], setup = Power })
	AB.Enable(env, K)
	env.RunTimers()
	Apply(env, K, "DPS")
	local Slab = ns.Slab
	assert(not Slab.Crisp(), at .. ": DPS's joined crest keeps the art it was built with")
	local first, width = Shape(env, ns, size[2]), Slab.hub:GetWidth()

	Apply(env, K, "Birg")
	assert(Slab.hub:GetParent() == Slab.crest and Slab.Crisp(), at .. ": Birg's orb stands on the Crest element, snapped at its own scale")
	for name, region in pairs(Pieces(ns)) do
		if name ~= "crest" and name ~= "bloom" and name ~= "plaque" and region:IsShown() then OnGrid(env, region, size[2], at .. " Birg's " .. name) end
	end
	local energy = ns.SlabEnergy.state
	assert(energy.shown and energy.arcs:IsShown(), at .. ": the class energy shows under Birg")
	OnGrid(env, energy.arcs, size[2], at .. " Birg's class energy")

	Apply(env, K, "DPS")
	assert(Slab.hub:GetParent() ~= Slab.crest and not Slab.Crisp(), at .. ": DPS joins the crest again")
	assert(Slab.hub:GetWidth() == width, string.format("%s: DPS's crest has its first size again, %.4f against %.4f", at, Slab.hub:GetWidth(), width))
	if Slab.hub:GetScale() == 1 then
		exact = exact + 1
		local now = Shape(env, ns, size[2])
		for name, was in pairs(first) do
			for i = 1, 4 do
				assert(math.abs(now[name][i] - was[i]) < 1e-6, string.format("%s: DPS's crest %s is as it was, edge %d at %.4f against %.4f px", at, name, i, now[name][i], was[i]))
			end
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, at .. ": " .. AB.Errors(env))
end

assert(exact >= 2, "DPS draws its joined crest at scale 1 on at least two screens, got " .. exact)
print("actionbars crest crisp ok: " .. exact .. " screens give DPS's crest back exactly")
