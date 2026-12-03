-- crest_crisp_lib.lua: the helpers test-actionbars-crest-crisp*.lua share: a warrior's actionbars environment with
-- rage, Setup.Apply of a layout, the crest's pieces checked on whole physical pixels under an own layout (Birg), a walk of
-- every region under the hub (its size, rect and anchors, by path), and a reference where Slab sees no own layout, so the
-- crest is placed as without step 27c's whole-pixel pass (KstyleUI_ActionBars/Slab.lua Crisp and Leave).
local AB = dofile("Tools/regression/actionbars_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local W = AB.W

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

local FINDINGS_SIZE = 0.75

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

-- Names(ns, hub) -> a name for each frame an anchor under the hub can name, the same in every environment: its path in
-- the walk, or the crest frame it stands on.
local function Names(K, ns, walked)
	local names = { [ns.Slab.crest] = "crest", [K.Scale.Root()] = "root" }
	for path, region in pairs(walked) do names[region] = path end
	return names
end

-- Places(env, K, ns) -> each region under the hub: its size, its rect (or "unresolved" where the solver cannot place it),
-- and each anchor's points, the frame it names and its x and y, as numbers and names.
local function Places(env, K, ns)
	local walked = Walk(ns.Slab.hub)
	local solver, names, out = Scene.RectSolver(env), Names(K, ns, walked), {}
	for path, region in pairs(walked) do
		local place = { region:GetWidth() or 0, region:GetHeight() or 0 }
		local r = solver:rect(region)
		if r then
			for i = 1, 4 do place[#place + 1] = r[i] end
		else
			place[#place + 1] = "unresolved"
		end
		for i = 1, region:GetNumPoints() do
			local point, relative, relativePoint, x, y = region:GetPoint(i)
			place[#place + 1] = tostring(point) .. " " .. tostring(relative and (names[relative] or relative:GetObjectType())) .. " " .. tostring(relativePoint)
			place[#place + 1] = x or 0
			place[#place + 1] = y or 0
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

-- Reference(K): Slab sees no own layout, so Birg's crest is placed as the role layouts place it, without Crisp: what the
-- crest has without step 27c. Every other reader of Layouts.IsOwn (Layout's bar lift, Edit Mode) still sees Birg as own.
local function Reference(K)
	local layouts = K.Setup.Layouts
	local IsOwn = layouts.IsOwn
	layouts.IsOwn = function(name)
		local source = debug.getinfo(2, "S").source
		if source:sub(-#"KstyleUI_ActionBars/Slab.lua") == "KstyleUI_ActionBars/Slab.lua" then
			return false
		end
		return IsOwn(name)
	end
end

-- Corner(ns, height) -> the seat ring's top-left corner piece's width in physical pixels.
local function Corner(ns, height)
	local corner = ns.Slab.hub.seatRing[1]
	return corner:GetWidth() * corner:GetEffectiveScale() * height / 768
end

-- Walked(size, path, reference) -> the places under the hub and the seat ring's corner after DPS and each step of path:
-- a layout's name, "size" for Interface Size 75%, or "crest" and a scale for the Crest element's scale. Under Birg, the crest is checked on whole pixels at each step.
local function Walked(size, path, reference)
	local at = size[1] .. "x" .. size[2] .. " " .. table.concat(path, ", ") .. (reference and " (reference)" or "")
	collectgarbage("collect")
	local env, K, ns = AB.New({ class = "WARRIOR", width = size[1], height = size[2], setup = Power })
	if reference then Reference(K) end
	AB.Enable(env, K)
	env.RunTimers()
	Apply(env, K, "DPS")
	local preset = "DPS"
	for _, step in ipairs(path) do
		if step == "size" then
			assert(K.Scale.SetUserScale(FINDINGS_SIZE), at .. ": Interface Size takes 75%")
			env.RunTimers()
			W.Settle(env)
		elseif step:match("^crest") then
			local plain, scale = ns.Slab.hub:GetEffectiveScale(), tonumber(step:sub(6))
			assert(K.Layout.Set("actionbars.crest", "scale", scale))
			env.RunTimers()
			W.Settle(env)
			assert(scale == 1 or math.abs(ns.Slab.hub:GetEffectiveScale() / plain - scale) < 1e-6, at .. ": the Crest element at scale " .. scale .. " scales the orb, got " .. ns.Slab.hub:GetEffectiveScale() / plain)
		else
			Apply(env, K, step)
			preset = step
		end
		if preset == "Birg" and not reference then Crisp(env, K, ns, at .. " after " .. step, size[2]) end
	end
	assert(not ns.Slab.Crisp(), at .. ": the role draws its crest without the whole-pixel pass")
	assert(#env._errors == 0 and K.ErrorCount() == 0, at .. ": " .. AB.Errors(env))
	return Places(env, K, ns), Corner(ns, size[2]), at
end

-- Both(at, was, now): every region in either walk is in the other, placed exactly the same.
local function Both(at, was, now)
	for path in pairs(now) do
		assert(was[path], string.format("%s: %s is in the reference too", at, path))
	end
	return Same(at, was, now)
end

local PATHS_LIMIT = 4

-- Compare(cases): each case's path walked with and without Slab's own layout gives every region under the hub the same
-- place; a case with a corner checks the seat ring's corner piece in physical pixels. A file keeps to PATHS_LIMIT / 2
-- cases, two environments each, to stay inside run_all.py's time budget. -> the number of cases.
local function Compare(cases)
	assert(#cases * 2 <= PATHS_LIMIT, "a file walks at most " .. PATHS_LIMIT / 2 .. " paths, got " .. #cases)
	for _, case in ipairs(cases) do
		local was = Walked(case.size, case.path, true)
		local now, corner, at = Walked(case.size, case.path, false)
		if case.corner then
			assert(math.abs(corner - case.corner) < 1e-6, string.format("%s: the seat ring's corner keeps its built %.2f px, got %.4f", at, case.corner, corner))
		end
		local regions = Both(at, was, now)
		assert(regions >= 40, at .. ": the walk reaches the crest's art, got " .. regions .. " regions")
	end
	return #cases
end

return {
	AB = AB, W = W, Apply = Apply, Crisp = Crisp, Places = Places, Same = Same, Walked = Walked, Compare = Compare,
	Power = Power,
}
