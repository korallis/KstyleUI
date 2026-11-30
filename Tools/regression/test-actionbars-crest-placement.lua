-- test-actionbars-crest-placement.lua: the crest page (KstyleUI_ActionBars/Crest.lua), from the owner's ask to "move the orb, detatch it from actionbars" and "control whats shown": Free placement closes the slab's gap and stands the crest on its own live Layout element above the joined bars; it moves there with its secure travel button and never moves in combat; the centrepiece size grows and shrinks the orb about the crest's centre; the rail follows the crest until Free gives it its own element; each piece's Always, In combat, When it needs you or Never decides when it shows; and a crest or rail shown again draws every texture.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R

local CREST, RAIL = "actionbars.crest", "actionbars.rail"

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Centre(region)
	local r = Rect(region)
	return (r[1] + r[3]) / 2, (r[2] + r[4]) / 2, r[3] - r[1]
end

-- AGENTS.md, Draw on first show: every shown texture under a crest or rail shown again has a valid rect. The slab's own
-- crest already leaves some hub textures invalid on staging (a separate fix), so this counts only the ones a move or
-- a show adds.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local env, K, ns = R.New("MAGE", { trinket = true })
env._resolveRects = true
env.RunTimers()
local Slab, Layout = ns.Slab, K.Layout
local hub, travel = Slab.hub, ns.Travel.crest
local bar1, bar2 = ns.bars.bar1, ns.bars.bar2
local unit = K.Scale.Root():GetEffectiveScale()
local px = 768 / 1080 * 1.01

local function Gap()
	return Rect(bar2.buttons[1])[1] - Rect(bar1.buttons[12])[3]
end

local function Travels(what)
	local tl, tb, tw, th = travel:GetRect()
	local vl, vb, vw, vh = hub.crest:GetRect()
	local ts, vs = travel:GetEffectiveScale(), hub.crest:GetEffectiveScale()
	assert(travel:IsShown(), what .. ": the travel button is on the crest")
	assert(math.abs(tl * ts - vl * vs) < 0.5 and math.abs(tb * ts - vb * vs) < 0.5 and math.abs(tw * ts - vw * vs) < 0.5 and math.abs(th * ts - vh * vs) < 0.5, what .. ": the travel button covers the crest")
end

-- In the slab, as today: the crest sits in the joined gap and neither element is live.
assert(K.Store.Module("Crest").placement == "slab" and K.Store.Module("Crest").rail == "crest", "the crest and its rail start where they always were")
assert(not Layout.Live(CREST) and not Layout.Live(RAIL), "in the slab neither the crest nor the rail element is live")
assert(hub:GetParent() ~= Slab.crest, "in the slab the crest is not on its element")
local gap0 = Gap()
local before = {}
for _, t in ipairs(Undrawn(hub, {})) do before[t] = true end
local x0 = Centre(hub)
assert(gap0 > 100, "in the slab bars 1 and 2 leave the crest's gap, got " .. gap0)

-- Free: the gap closes to the bars' own spacing, the slab stays one plate and the crest stands clear above it.
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
assert(Slab.frame:IsShown(), "Free keeps bars 1 and 2 on one joined slab")
assert(not (Slab.sides.bar1 and Slab.sides.bar1:IsShown()) and not (Slab.sides.bar2 and Slab.sides.bar2:IsShown()), "Free gives neither bar a plate of its own")
assert(Gap() < 4 * px, string.format("Free closes the crest's gap to the bars' spacing, got %.2f", Gap()))
assert(Layout.Live(CREST) and hub:GetParent() == Slab.crest, "Free stands the crest on the live Crest element")
local top = math.max(Rect(bar1.buttons[12])[4], Rect(bar2.buttons[1])[4])
assert(Rect(hub)[2] >= top, string.format("the Free crest sits clear above the bars, bottom %.1f against %.1f", Rect(hub)[2], top))
local fx, fy = Centre(hub)
assert(math.abs(fx - x0) < px, "the Free crest starts centred over the slab")
Travels("Free")

-- Moving the element moves the crest and its secure travel button.
local c = Layout.Get(CREST)
assert(Layout.Set(CREST, "x", c.x + 100))
env.RunTimers()
local mx, my = Centre(hub)
assert(math.abs((mx - fx) / unit - 100) < 2 * px / unit and math.abs(my - fy) < px, string.format("moving the element 100 units moves the crest, got %.2f", (mx - fx) / unit))
Travels("Free and moved")

-- The rail follows the crest while it sits on it.
local rail = assert(L.Rail(ns), "the mage sees the cooldown rail")
local rx, ry = Centre(rail)
assert(Layout.Set(CREST, "x", c.x + 140))
env.RunTimers()
local rx2, ry2 = Centre(rail)
assert(math.abs((rx2 - rx) / unit - 40) < 2 * px / unit and math.abs(ry2 - ry) < px, string.format("the rail on the crest follows it 40 units, got %.2f", (rx2 - rx) / unit))
assert(Layout.Set(CREST, "x", c.x + 100))
env.RunTimers()

-- Rail Free: its own live element, which moves without the crest; the crest moves without it.
K.Options.Write("Crest", "rail", "free")
env.RunTimers()
rail = assert(L.Rail(ns), "the rail stays seated when Free")
assert(Layout.Live(RAIL) and rail:GetParent() == Slab.rail, "Free gives the rail its own live element")
local hx, hy = Centre(hub)
rx, ry = Centre(rail)
local r = Layout.Get(RAIL)
assert(Layout.Set(RAIL, "x", r.x - 200))
env.RunTimers()
rx2, ry2 = Centre(rail)
local hx2, hy2 = Centre(hub)
assert(math.abs((rx - rx2) / unit - 200) < 2 * px / unit and math.abs(ry2 - ry) < px, string.format("moving the rail element 200 units moves the rail, got %.2f", (rx - rx2) / unit))
assert(math.abs(hx2 - hx) < 1e-6 and math.abs(hy2 - hy) < 1e-6, "and leaves the crest where it was")
assert(Layout.Set(CREST, "x", c.x + 60))
env.RunTimers()
local rx3, ry3 = Centre(rail)
assert(math.abs(rx3 - rx2) < 1e-6 and math.abs(ry3 - ry2) < 1e-6, "moving the crest leaves a Free rail where it was")
K.Options.Write("Crest", "rail", "crest")
env.RunTimers()
rail = assert(L.Rail(ns))
assert(not Layout.Live(RAIL) and rail:GetParent() ~= Slab.rail, "On the crest puts the rail back over the crest and its element goes")

-- Shown again, the crest and the Free rail lay themselves out and draw every texture.
K.Options.Write("Crest", "rail", "free")
env.RunTimers()
for _, key in ipairs({ CREST, RAIL }) do
	assert(Layout.Set(key, "shown", "never"))
	env.RunTimers()
	assert(Layout.Set(key, "shown", "always"))
	env.RunTimers()
end
local added = 0
for _, t in ipairs(Undrawn(Slab.rail, Undrawn(hub, {}))) do
	if not before[t] then added = added + 1 end
end
assert(added == 0, added .. " more shown textures under the crest and rail have no valid rect after moving and showing again")
K.Options.Write("Crest", "rail", "crest")
env.RunTimers()

-- Centrepiece size: the orb grows and shrinks about the crest's centre; the ring keeps its size.
assert(ns.SlabOrb.piece, "the mage's power orb is built")
local _, _, ring = Centre(hub)
for _, size in ipairs({ 0.7, 1.25, 1 }) do
	K.Options.Write("Crest", "centrepiece", size)
	env.RunTimers()
	local orb = ns.SlabOrb.piece
	assert(math.abs(orb:GetScale() - size) < 1e-6, "the centrepiece size " .. size .. " scales the orb, got " .. orb:GetScale())
	local ox, oy = Centre(orb)
	local cx, cy, w = Centre(hub)
	assert(math.abs(ox - cx) < px and math.abs(oy - cy) < px, "the orb stays on the crest's centre at size " .. size)
	assert(math.abs(w - ring) < 1e-6, "the ring keeps its size at centrepiece size " .. size)
end

-- In combat the crest never moves: no protected call, the placement waits for combat to end.
local hx4, hy4 = Centre(hub)
env.SetCombat(true)
env._blocked = {}
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()
assert(#env._blocked == 0, "no protected call in combat: " .. table.concat(env._blocked, ", "))
assert(Layout.Live(CREST) and hub:GetParent() == Slab.crest, "in combat the crest stays on its element")
local hx3, hy3 = Centre(hub)
assert(math.abs(hx3 - hx4) < 1e-6 and math.abs(hy3 - hy4) < 1e-6, "in combat the crest does not move")
Travels("held in combat")
env.SetCombat(false)
env.RunTimers()
assert(not Layout.Live(CREST) and hub:GetParent() ~= Slab.crest, "after combat the crest goes back into the slab")
assert(math.abs(Gap() - gap0) < px, "and the gap opens again")
env.SetCombat(true)
env._blocked = {}
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
assert(#env._blocked == 0, "no protected call switching to Free in combat: " .. table.concat(env._blocked, ", "))
assert(not Layout.Live(CREST) and math.abs(Gap() - gap0) < px, "in combat the crest keeps the gap")
env.SetCombat(false)
env.RunTimers()
assert(Layout.Live(CREST) and Gap() < 4 * px, "after combat Free takes effect")
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()

-- What the crest shows: each rule on the rail, through combat and a target.
local function Shows() return L.Rail(ns) ~= nil end
K.Options.Write("Crest", "show.crestRail", "combat")
env.RunTimers()
assert(not Shows(), "In combat hides the rail out of combat")
env.SetCombat(true)
env.RunTimers()
assert(Shows(), "In combat shows the rail in combat")
env.SetCombat(false)
env.RunTimers()
assert(not Shows(), "and hides it again after")
K.Options.Write("Crest", "show.crestRail", "need")
env.RunTimers()
assert(not Shows(), "When it needs you hides the rail with no target out of combat")
env.SetTarget(true)
env.RunTimers()
assert(Shows(), "When it needs you shows the rail with a target")
env.SetTarget(false)
env.RunTimers()
assert(not Shows(), "and hides it when the target goes")
env.SetCombat(true)
env.RunTimers()
assert(Shows(), "When it needs you shows the rail in combat")
env.SetCombat(false)
env.RunTimers()
K.Options.Write("Crest", "show.crestRail", "never")
env.RunTimers()
assert(K.Store.Module("ActionBars").crestRail == false and not Shows(), "Never switches the rail off")
env.SetCombat(true)
env.RunTimers()
assert(not Shows(), "Never keeps the rail off in combat")
env.SetCombat(false)
env.RunTimers()
K.Options.Write("ActionBars", "crestRail", true)
env.RunTimers()
assert(K.Store.Module("Crest").show.crestRail == "always" and Shows(), "the old switch turned on sets Always")
K.Options.Write("Crest", "show.crestRail", "always")
env.RunTimers()
assert(Shows(), "Always shows the rail as before")

R.Clean(env, K)
print("ok")
