-- test-actionbars-crest-crisp.lua: an own layout's crest (Birg's orb, Free to move and Minimal on the Crest element, KstyleUI_ActionBars/Slab.lua Crisp) draws on whole physical pixels: picked after DPS, at 1280x720, 1920x1080, 2560x1440 and 3840x2160, and at 1920x1080 with the Crest element at scale 1.5, the hub's corners, its socket, seat and seat ring, the crest image and its bloom (centred from the snapped hub), and the class energy's quad all sit on whole pixels; leaving Birg for DPS gives every region under the crest back exactly the place it had before, at 2560x1440 too, where DPS draws its joined crest at scale 0.996667 and its art keeps the snaps it was built with (Core/Widgets/Base.lua Keep and Return).
local AB = dofile("Tools/regression/actionbars_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local W = AB.W

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3840, 2160 } }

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

-- Pieces(ns) -> the crest's pieces Birg puts on whole pixels, by name. The level plaque hangs from the hub's bottom edge on
-- its own badge frame, and is not part of the orb.
local function Pieces(ns)
	local hub = ns.Slab.hub
	local out = { hub = hub, socket = hub.socket, seat = hub.seat, crest = hub.crest, bloom = hub.bloom }
	for i = 1, #hub.seatRing do out["ring" .. i] = hub.seatRing[i] end
	return out
end

-- Walk(frame) -> every region and frame under the frame, by its path of region and child indices.
local function Walk(frame, out, path)
	out = out or {}
	path = path or "hub"
	out[path] = frame
	for i, region in ipairs({ frame:GetRegions() }) do out[path .. ".r" .. i] = region end
	for i, child in ipairs({ frame:GetChildren() }) do Walk(child, out, path .. ".c" .. i) end
	return out
end

-- Places(env, hub) -> each region under the hub: its rect, its size and its anchors, as numbers.
local function Places(env, hub)
	local solver, out = Scene.RectSolver(env), {}
	for path, region in pairs(Walk(hub)) do
		local place = { region:GetWidth() or 0, region:GetHeight() or 0 }
		local r = solver:rect(region)
		for i = 1, 4 do place[#place + 1] = r and r[i] or 0 end
		for i = 1, region:GetNumPoints() do
			local point, relative, relativePoint, x, y = region:GetPoint(i)
			place[#place + 1] = tostring(point) .. tostring(relative) .. tostring(relativePoint)
			place[#place + 1], place[#place + 1] = x or 0, y or 0
		end
		out[path] = place
	end
	return out
end

local function Same(at, was, now)
	local n = 0
	for path, place in pairs(was) do
		local got = now[path]
		assert(got and #got == #place, string.format("%s: DPS's crest %s keeps its anchors", at, path))
		for i = 1, #place do
			local a, b = place[i], got[i]
			assert(a == b or type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-9, string.format("%s: DPS's crest %s is as it was, field %d at %s against %s", at, path, i, tostring(b), tostring(a)))
		end
		n = n + 1
	end
	return n
end

local function Crisp(env, K, ns, at, height)
	local Slab = ns.Slab
	assert(Slab.hub:GetParent() == Slab.crest and Slab.Crisp(), at .. ": Birg's orb stands on the Crest element, snapped at its own scale")
	for name, region in pairs(Pieces(ns)) do
		if region:IsShown() then OnGrid(env, region, height, at .. " Birg's " .. name) end
	end
	assert(Slab.hub.crest:IsShown(), at .. ": Birg shows the crest image")
	local energy = ns.SlabEnergy.state
	assert(energy.shown and energy.arcs:IsShown(), at .. ": the class energy shows under Birg")
	OnGrid(env, energy.arcs, height, at .. " Birg's class energy")
end

local odd = 0
for _, size in ipairs(SCREENS) do
	local at = size[1] .. "x" .. size[2]
	collectgarbage("collect")
	local env, K, ns = AB.New({ class = "WARRIOR", width = size[1], height = size[2], setup = Power })
	AB.Enable(env, K)
	env.RunTimers()
	Apply(env, K, "DPS")
	local Slab = ns.Slab
	assert(not Slab.Crisp(), at .. ": DPS's joined crest keeps the art it was built with")
	local first, width = Places(env, Slab.hub), Slab.hub:GetWidth()
	if Slab.hub:GetScale() ~= 1 then odd = odd + 1 end

	Apply(env, K, "Birg")
	Crisp(env, K, ns, at, size[2])
	if size[2] == 1080 then
		local plain = Slab.hub:GetEffectiveScale()
		assert(K.Layout.Set("actionbars.crest", "scale", 1.5))
		env.RunTimers()
		W.Settle(env)
		assert(math.abs(Slab.hub:GetEffectiveScale() / plain - 1.5) < 1e-6, at .. ": the Crest element at scale 1.5 scales the orb, got " .. Slab.hub:GetEffectiveScale() / plain)
		Crisp(env, K, ns, at .. " at Crest scale 1.5", size[2])
		assert(K.Layout.Set("actionbars.crest", "scale", 1))
		env.RunTimers()
		W.Settle(env)
	end

	Apply(env, K, "DPS")
	assert(Slab.hub:GetParent() ~= Slab.crest and not Slab.Crisp(), at .. ": DPS joins the crest again")
	assert(Slab.hub:GetWidth() == width, string.format("%s: DPS's crest has its first size again, %.4f against %.4f", at, Slab.hub:GetWidth(), width))
	local regions = Same(at, first, Places(env, Slab.hub))
	assert(regions >= 40, at .. ": the walk reaches the crest's art, got " .. regions .. " regions")
	assert(#env._errors == 0 and K.ErrorCount() == 0, at .. ": " .. AB.Errors(env))
end

assert(odd >= 1, "DPS draws its joined crest at a scale other than 1 on at least one screen, got " .. odd)
print("actionbars crest crisp ok: DPS's crest comes back exactly on " .. #SCREENS .. " screens, " .. odd .. " of them at a joined scale other than 1")
