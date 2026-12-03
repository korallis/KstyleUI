-- test-actionbars-crest-crisp.lua: an own layout's crest (Birg's orb, Free to move and Minimal on the Crest element, KstyleUI_ActionBars/Slab.lua Crisp) draws on whole physical pixels: picked after DPS, at 1280x720, 1920x1080, 2560x1440 and 3840x2160, the hub's corners, its socket, seat and seat ring, the crest image and its bloom (centred from the snapped hub), and the class energy's quad all sit on whole pixels; leaving Birg for DPS gives every region DPS had exactly the place it had before (Core/Widgets/Base.lua Keep and Return), at 2560x1440 too, where DPS draws its joined crest at scale 0.996667 and its art keeps the snaps it was built with; and at 1920x1080, Interface Size 75% on DPS leaves the seat ring's corner piece the 44.25 px it was built to (59 px at scale 1, never laid out again). test-actionbars-crest-crisp-size.lua and -leave.lua compare the paths through Birg with a reference that has no whole-pixel pass.
local L = dofile("Tools/regression/crest_crisp_lib.lua")
local AB, Apply, Crisp, Places, Same, Power = L.AB, L.Apply, L.Crisp, L.Places, L.Same, L.Power

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3840, 2160 } }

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
	local first, width = Places(env, K, ns), Slab.hub:GetWidth()
	if Slab.hub:GetScale() ~= 1 then odd = odd + 1 end

	Apply(env, K, "Birg")
	Crisp(env, K, ns, at, size[2])
	Apply(env, K, "DPS")
	assert(Slab.hub:GetParent() ~= Slab.crest and not Slab.Crisp(), at .. ": DPS joins the crest again")
	assert(Slab.hub:GetWidth() == width, string.format("%s: DPS's crest has its first size again, %.4f against %.4f", at, Slab.hub:GetWidth(), width))
	local regions = Same(at, first, Places(env, K, ns))
	assert(regions >= 40, at .. ": the walk reaches the crest's art, got " .. regions .. " regions")
	assert(#env._errors == 0 and K.ErrorCount() == 0, at .. ": " .. AB.Errors(env))
end

-- A size change on DPS alone keeps the corner it was built with too.
local _, corner, at = L.Walked({ 1920, 1080 }, { "size" }, false)
assert(math.abs(corner - 44.25) < 1e-6, string.format("%s: the seat ring's corner keeps its built 44.25 px, got %.4f", at, corner))

assert(odd >= 1, "DPS draws its joined crest at a scale other than 1 on at least one screen, got " .. odd)
print("actionbars crest crisp ok: DPS's crest comes back exactly on " .. #SCREENS .. " screens, " .. odd .. " of them at a joined scale other than 1; at Interface Size 75% DPS's seat ring corner keeps 44.25 px")
