-- test-actionbars-crest-placement-keep.lua: the crest page's placement and show rules past one session (KstyleUI_ActionBars/Crest.lua), from the owner's ask to "move the orb, detatch it from actionbars" and "control whats shown": a place the player drags the Free crest to in Layout Mode, and its opacity, survive going back into the slab and out again, also through a split slab, through two splits over a slab moved between them, and in each of two named layouts with a split in the other, brought back when the layout activates, the player's scale kept also in a layout the split never touched; the last placement chosen in one lockdown wins; a place the split slab only kept for the crest is dropped for the Free default when Free is chosen, its opacity kept, while one the player then moved is kept, and a profile switched to in combat keeps its own; Layout Mode never opens in combat and combat undoes an unsaved drag; a rail set Free to move while the HUD rests rests with the bars at once, and one set Free in combat keeps its place and seats until combat ends, no anchor of the rail written in combat; a rule saved as Never holds from a fresh load; a first timed rule reads the target and combat as they stand; a rule's piece entering combat under the boss restriction shows its laid seats or tide; and under Frames the rules hide nothing and the page says so. test-actionbars-crest-placement.lua owns the first move and each rule's own timing; the mage's orb keeps its return flare and a landing spell's burst at one size in the slab and Free alike, across a live switch.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R

local CREST = "actionbars.crest"

local function Centre(region)
	local s = region:GetEffectiveScale()
	return (region:GetLeft() + region:GetRight()) / 2 * s, (region:GetBottom() + region:GetTop()) / 2 * s
end

-- The stub game has no power bar; a rage bar, unlike mana, keeps the glyph tide lit out of combat.
local function Rage(e)
	e.PowerBarColor = { RAGE = { r = 1, g = 0, b = 0 } }
	e.UnitPowerType = function() return 1, "RAGE" end
	e.UnitPower = function() return 20 end
	e.UnitPowerMax = function() return 100 end
end

local env, K, ns = R.New("MAGE", { trinket = true, before = Rage })
env._resolveRects = true
env.RunTimers()
local Slab, Layout = ns.Slab, K.Layout
local hub = Slab.hub
local unit = K.Scale.Root():GetEffectiveScale()
local px = 768 / 1080 * 1.01

local function Travels(what)
	local travel = ns.Travel.crest
	local tl, tb, tw, th = travel:GetRect()
	local vl, vb, vw, vh = hub.crest:GetRect()
	local ts, vs = travel:GetEffectiveScale(), hub.crest:GetEffectiveScale()
	assert(travel:IsShown() and math.abs(tl * ts - vl * vs) < 0.5 and math.abs(tb * ts - vb * vs) < 0.5 and math.abs(tw * ts - vw * vs) < 0.5 and math.abs(th * ts - vh * vs) < 0.5, what .. ": the travel button covers the crest")
end

local function Moved(fx, fy, units, what)
	local x, y = Centre(hub)
	assert(math.abs((x - fx) / unit - units) < 2 * px / unit and math.abs(y - fy) < px, string.format("%s: the crest stands %.1f units right of its Free default, got %.2f across and %.2f up", what, units, (x - fx) / unit, (y - fy) / unit))
end

-- Drag(dx, keep) drags the Crest element's Layout Mode plate dx units across through its own drag scripts, as a player
-- does, and lets go unless keep is set.
local Mode = Layout.Mode
local function Cursor(x, y)
	local k = K.Scale.Root():GetEffectiveScale()
	env._cursor = { (x + K.Scale.Origin()) * k, y * k }
end
local function Drag(dx, keep)
	local l, b, w, h = Layout.Rect(CREST)
	local plate = assert(Mode.Plate(CREST), "the Crest element has a Layout Mode plate")
	Cursor(l + w / 2, b + h / 2)
	plate:GetScript("OnDragStart")(plate, "LeftButton")
	Cursor(l + w / 2 + dx, b + h / 2)
	Mode.Overlay():GetScript("OnUpdate")(Mode.Overlay(), 0.016)
	if not keep then plate:GetScript("OnDragStop")(plate) end
end

local function Split(on)
	K.Options.Write("ActionBars", "slab", not on)
	env.RunTimers()
end

local function Place(value)
	K.Options.Write("Crest", "placement", value)
	env.RunTimers()
end

-- The mage's orb keeps one size for its return flare and for a Frostbolt's landing burst, 1.04 times the light, in the slab and
-- Free alike: both stay on the glass's rim, which clears the level badge in both places (ranged_reach's free fixtures measure
-- the clearance).
local function Burst(ratio, what)
	local orb = assert(R.Seated(ns, "crestOrb"), what .. ": the mage's crest shows the power orb")
	orb.flare.play:Play()
	local flare = assert(orb.bursts[1], what .. ": the orb keeps its return flare")
	local pixel = 2 / flare:GetEffectiveScale() * K.Scale.Root():GetEffectiveScale()
	assert(orb.flare.play:IsPlaying() and flare:IsVisible(), what .. ": the return flare plays")
	assert(math.abs(flare:GetWidth() - orb.light * ratio) <= pixel, string.format("%s: the return flare is %.2f times the light, drawn %.2f against %.2f", what, ratio, flare:GetWidth(), orb.light * ratio))
	orb.flare.play:Stop()
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-116", 116)
	local burst = assert(orb.landings.Frost, what .. ": a Frostbolt lands in the frost burst")
	assert(burst:IsVisible() and burst.full:IsPlaying(), what .. ": the landing burst plays")
	assert(math.abs(burst:GetWidth() - orb.light * ratio) <= pixel, string.format("%s: the landing burst is %.2f times the light, drawn %.2f against %.2f", what, ratio, burst:GetWidth(), orb.light * ratio))
	burst.full:Stop()
	burst:Hide()
end
Burst(1.04, "in the slab")
Place("free")
Burst(1.04, "Free to move")
Place("slab")
Burst(1.04, "back in the slab")
-- A place the player drags the Free crest to, and the opacity they give it, survive going back into the slab and out.
Place("free")
local fx, fy = Centre(hub)
assert(Layout.Enter(), "Layout Mode opens out of combat")
Drag(100)
Layout.Exit(true)
env.RunTimers()
local dx, dy = Centre(hub)
local dragged = (dx - fx) / unit
assert(dragged > 60, string.format("dragging the plate moves the Free crest, got %.2f units", dragged))
-- At(what) holds the crest at the place the drag gave it; Layout Mode's snapping may nudge it a few units up or down.
local function At(what)
	local x, y = Centre(hub)
	assert(math.abs(x - dx) < px and math.abs(y - dy) < px, string.format("%s: the crest stands where it was dragged, %.2f across and %.2f up from it", what, (x - dx) / unit, (y - dy) / unit))
end
assert(Layout.Set(CREST, "alphaIdle", 0.5))
Place("slab")
assert(not Layout.Live(CREST), "back in the slab the crest element goes")
Place("free")
At("Free again")
assert(Layout.Get(CREST).alphaIdle == 0.5, "Free again keeps the crest's opacity")

-- Layout Mode never opens in combat, and combat closes it: an unsaved drag is undone and the crest goes back to its saved
-- place with no protected call, the secure travel button covering it again once combat ends.
env.SetCombat(true)
assert(not Layout.Enter(), "Layout Mode does not open in combat")
env.SetCombat(false)
env.RunTimers()
assert(Layout.Enter(), "Layout Mode opens again")
Drag(60, true)
env._blocked = {}
env.SetCombat(true)
env.RunTimers()
assert(#env._blocked == 0, "no protected call when combat closes Layout Mode: " .. table.concat(env._blocked, ", "))
At("combat undid the unsaved drag")
env.SetCombat(false)
env.RunTimers()
At("after combat")
Travels("after combat")

-- In the slab and then split, the slab keeps the crest where it stood. That kept place is not the player's: choosing
-- Free again brings back their dragged place and opacity, not the slab's.
Place("slab")
Split(true)
assert(K.Store.Module("Crest").kept.profile, "splitting the slab keeps the crest's place")
Split(false)
Place("free")
At("Free after a split over the player's Free place")
assert(Layout.Get(CREST).alphaIdle == 0.5, "and its opacity")

-- A second split over a slab moved meanwhile keeps the crest at the slab's new place, and Free still brings back the
-- player's dragged place, not the first split's.
Place("slab")
Split(true)
local split1 = Layout.Saved(CREST)
Split(false)
local bar = Layout.Get("actionbars.bar1")
assert(Layout.Set("actionbars.bar1", "x", bar.x + 40))
env.RunTimers()
Split(true)
assert(Layout.Saved(CREST).x ~= split1.x, "the second split keeps the crest where the moved slab put it")
Split(false)
assert(Layout.Set("actionbars.bar1", "x", bar.x))
env.RunTimers()
Place("free")
At("Free after two splits over a moved slab")

-- Each named layout keeps its own: a split in one layout does not lose the Free place the player gave another, and
-- activating a layout, as a specialization change does, brings back its own Free place without touching the placement
-- setting. Named layouts hold only positions, so the scale the player gave the crest is the profile's in every layout,
-- and a split's scale never stands in for it.
local Profiles = ns.Profiles or K.Profiles
assert(Layout.Set(CREST, "scale", 0.9))
env.RunTimers()
local ux, uy = dx, dy
dx, dy = Centre(hub)
assert(Profiles.SaveLayout("Crest A") and Profiles.SaveLayout("Crest B"))
local function Apply(name)
	Layout.ApplyNamed(name and Profiles.Layouts()[name])
	env.RunTimers()
end
local function Scale(what)
	local scale = Layout.Get(CREST).scale
	assert(scale == 0.9, string.format("%s: the crest keeps the scale the player gave it, got %s", what, tostring(scale)))
end
Apply("Crest B")
local c0 = Layout.Get(CREST)
assert(Layout.Set(CREST, "x", c0.x + 50))
env.RunTimers()
local bx, by = Centre(hub)
Place("slab")
Split(true)
Split(false)
Apply("Crest A")
Split(true)
assert(Layout.Get(CREST).scale ~= 0.9, "the split crest takes the slab's scale")
Split(false)
Place("free")
At("Free in layout A after a split in layout B")
Scale("Free in layout A")
Apply("Crest B")
local nx, ny = Centre(hub)
assert(math.abs(nx - bx) < px and math.abs(ny - by) < px, string.format("activating layout B brings back B's own Free place after a split in layout A, %.2f units off", (nx - bx) / unit))
Scale("layout B activated")
Apply(nil)
assert(Profiles.DeleteLayout("Crest A") and Profiles.DeleteLayout("Crest B"))
env.RunTimers()
At("back on the profile's own layout")
Scale("back on the profile's own layout")
local back = Layout.Saved(CREST)
back.scale = nil
Layout.Save(CREST, back)
env.RunTimers()
dx, dy = ux, uy
At("the player's scale cleared again")

-- The split's scale is the profile's, so Free in a layout the split never touched still gives back the player's scale,
-- and the layout that was split gets its own Free place back when it activates.
assert(Layout.Set(CREST, "scale", 0.9))
env.RunTimers()
dx, dy = Centre(hub)
assert(Profiles.SaveLayout("Crest C") and Profiles.SaveLayout("Crest D"))
Apply("Crest C")
Place("slab")
Split(true)
Split(false)
Apply("Crest D")
Place("free")
Scale("Free in a layout the split never touched")
At("Free in a layout the split never touched")
Apply("Crest C")
At("the split layout activated")
Scale("the split layout activated")
Apply(nil)
assert(Profiles.DeleteLayout("Crest C") and Profiles.DeleteLayout("Crest D"))
env.RunTimers()
back = Layout.Saved(CREST)
back.scale = nil
Layout.Save(CREST, back)
env.RunTimers()
dx, dy = ux, uy
At("the player's scale cleared once more")

-- The last choice made in one lockdown wins: Free and then In the slab leaves the split crest where the slab kept it,
-- and Free after combat still brings back the player's place.
Place("slab")
Split(true)
local held = Layout.Saved(CREST)
env.SetCombat(true)
Place("free")
Place("slab")
env.SetCombat(false)
env.RunTimers()
local now = Layout.Saved(CREST)
assert(now.anchor == held.anchor and now.x == held.x and now.y == held.y and now.scale == held.scale, "In the slab chosen last in combat keeps the split crest where the slab kept it")
Split(false)
Place("free")
At("Free after In the slab won in combat")

-- With no Free place of the player's, Free drops the kept place for its default and keeps the opacity.
Place("slab")
assert(Layout.Update(CREST, { anchor = "BOTTOM", x = 0, y = 0 }))
local entry = Layout.Saved(CREST)
entry.anchor, entry.x, entry.y = nil, nil, nil
Layout.Save(CREST, entry)
env.RunTimers()
Split(true)
Split(false)
Place("free")
Moved(fx, fy, 0, "Free after the split slab kept a place")
assert(Layout.Get(CREST).alphaIdle == 0.5, "Free keeps the opacity the player set")

-- Moved by the player after the split, the place is theirs and Free keeps it.
Place("slab")
Split(true)
local c = Layout.Get(CREST)
assert(Layout.Set(CREST, "x", c.x + 50))
env.RunTimers()
local kx = Centre(hub)
Split(false)
Place("free")
local x = Centre(hub)
assert(math.abs(x - kx) < px, string.format("Free keeps the place the player gave the split crest, %.2f units off", (x - kx) / unit))

-- A profile switched to in combat, before the queued drop runs, keeps its own crest place.
Place("slab")
entry = Layout.Saved(CREST)
entry.anchor, entry.x, entry.y = nil, nil, nil
Layout.Save(CREST, entry)
env.RunTimers()
Split(true)
Split(false)
local first = K.Store.ProfileName()
assert(K.Store.CreateProfile("Other"))
assert(K.Store.SetProfile("Other"))
env.RunTimers()
assert(Layout.Update(CREST, { anchor = "BOTTOM", x = 40, y = 300 }))
assert(K.Store.SetProfile(first))
env.RunTimers()
env.SetCombat(true)
Place("free")
assert(K.Store.SetProfile("Other"))
env.SetCombat(false)
env.RunTimers()
local other = Layout.Saved(CREST) or {}
assert(other.anchor == "BOTTOM" and other.x == 40 and other.y == 300, "the other profile's crest place is untouched")
assert(K.Store.SetProfile(first))
env.RunTimers()
Place("slab")
Layout.Reset(CREST)
env.RunTimers()

-- A first timed rule reads the target and combat as they stand, though nothing listened for them before it was chosen.
env.SetTarget(true)
env.RunTimers()
K.Options.Write("Crest", "show.crestRail", "need")
env.RunTimers()
assert(L.Rail(ns), "When it needs you chosen with a target already picked shows the rail")
K.Options.Write("Crest", "show.crestRail", "always")
env.SetTarget(false)
env.SetCombat(true)
env.RunTimers()
K.Options.Write("Crest", "show.crestRail", "combat")
env.RunTimers()
assert(L.Rail(ns), "In combat chosen in combat shows the rail")
env.SetCombat(false)
env.RunTimers()
K.Options.Write("Crest", "show.crestRail", "always")
env.RunTimers()

-- Under the boss restriction an In combat rail and tide stay laid while hidden, and entering combat shows them.
K.Options.Write("Crest", "show.crestRail", "combat")
K.Options.Write("Crest", "show.crestTide", "combat")
env.RunTimers()
local tide = ns.SlabGlyphs.tide
K.Options.Write("Crest", "show.crestTide", "always")
env.RunTimers()
assert(tide.frame and tide.frame:IsShown(), "Always shows the tide out of combat")
K.Options.Write("Crest", "show.crestTide", "combat")
env.RunTimers()
assert(L.Rail(ns) == nil, "In combat hides the rail out of combat")
assert(not (tide.frame and tide.frame:IsShown()), "In combat hides the tide out of combat")
env._aurasSecret = true
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
env.SetCombat(true)
env.RunTimers()
local rail = L.Rail(ns)
assert(rail and #L.Keys(rail) > 0, "entering combat under the restriction shows the rail with its seats laid")
assert(tide.frame and tide.frame:IsShown(), "entering combat under the restriction shows the tide")
env.SetCombat(false)
env._aurasSecret = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
assert(L.Rail(ns) == nil and not tide.frame:IsShown(), "after combat both hide again")

-- The level number, the tide and the class mantle have rules of their own.
for _, key in ipairs({ "hubNumber", "crestTide", "crestMantle" }) do
	K.Options.Write("Crest", "show." .. key, "never")
	env.RunTimers()
	assert(ns.Config(key) == false, key .. " follows its Never rule")
	K.Options.Write("Crest", "show." .. key, "always")
	env.RunTimers()
	assert(ns.Config(key) ~= false, key .. " follows its Always rule")
end

-- Engine aura containers sit under the rail's seats and crown, so in combat nothing sets the rail's anchors, attached or
-- detached, even as the trackers lay it out again; a rail set Free to move in combat keeps its parent and place, its seats
-- still shown, and moves to its own element once combat ends.
K.Options.Write("Crest", "show.crestRail", "always")
env.RunTimers()
rail = assert(L.Rail(ns), "the rail shows before combat")
local home, seats = rail:GetParent(), #L.Keys(rail)
local writes = 0
local clear, point = rail.ClearAllPoints, rail.SetPoint
rail.ClearAllPoints = function(...) writes = writes + 1 return clear(...) end
rail.SetPoint = function(...) writes = writes + 1 return point(...) end
local function Untouched(what)
	writes = 0
	ns.SlabTrackers.Update()
	env.RunTimers()
	assert(writes == 0, what .. ": no anchor of the rail is written in combat (" .. writes .. ")")
end
env.SetCombat(true)
Untouched("attached")
K.Options.Write("Crest", "rail", "free")
env.RunTimers()
assert(rail:GetParent() == home and L.Rail(ns) == rail and #L.Keys(rail) == seats, "a rail set Free in combat stays on the crest with its seats")
Untouched("set Free in combat")
env.SetCombat(false)
env.RunTimers()
assert(rail:GetParent() == ns.Slab.rail, "the rail moves to its own element once combat ends")
env.SetCombat(true)
Untouched("detached")
env.SetCombat(false)
env.RunTimers()
K.Options.Write("Crest", "rail", "crest")
env.RunTimers()
assert(rail:GetParent() == home, "On the crest puts it back")
rail.ClearAllPoints, rail.SetPoint = clear, point
R.Clean(env, K)

-- A rail set Free to move while the HUD already rests joins the resting action bars at once, and leaves them when it goes
-- back on the crest. Full mana lets the clean screen settle.
env, K, ns = R.New("MAGE", { trinket = true, before = function(e)
	e.UnitPower = function() return 100 end
	e.UnitPowerMax = function() return 100 end
end })
local Rest = K.Layout.Rest
env.FireEvent("PLAYER_ENTERING_WORLD")
env.RunTimers()
local rest = Rest.Level("actionbars.bar1")
assert(Rest.Quiet() and rest < 1, "the clean screen rests the action bars")
assert(Rest.Level("actionbars.rail") == 1, "a rail on the crest has no element at rest")
K.Options.Write("Crest", "rail", "free")
env.RunTimers()
assert(Rest.Level("actionbars.rail") == rest and math.abs(ns.Slab.rail:GetAlpha() - rest) < 1e-3, "a rail set Free to move rests with the bars at once")
K.Options.Write("Crest", "rail", "crest")
env.RunTimers()
assert(Rest.Level("actionbars.rail") == 1, "and back on the crest its element leaves the rest")
R.Clean(env, K)

-- A Never rule holds from a fresh load: the rail never shows. Never is saved with the Action Bars page's own switch off,
-- as choosing it writes both.
env, K, ns = R.New("MAGE", { trinket = true, before = function(_, k)
	k.Store.Module("Crest").show = { crestRail = "never" }
	k.Store.Module("ActionBars").crestRail = false
end })
assert(L.Rail(ns) == nil, "a rail saved as Never stays hidden from a fresh load")
env.SetCombat(true)
env.RunTimers()
assert(L.Rail(ns) == nil, "and in combat")
env.SetCombat(false)
env.RunTimers()
R.Clean(env, K)

-- Under Frames the rules hide nothing, the rows of pieces Frames still draws show and the page says why; a piece only the
-- crest draws, such as the level number or the tide, keeps its row hidden as on the Action Bars page.
env, K, ns = R.New("MAGE", { trinket = true, frames = true })
K.Options.Write("Crest", "show.crestRail", "combat")
K.Options.Write("Crest", "show.hubNumber", "need")
env.RunTimers()
assert(next(ns.crestHidden) == nil, "under Frames no rule hides a piece")
local rows, note = {}, false
for _, row in ipairs(K.Options.Get("Crest")) do
	if row.key and row.key:find("^show%.") and (row.showWhen == nil or row.showWhen()) then rows[row.key] = true end
	if row.type == "note" and row.label == K.L["Under Frames, In combat and When it needs you show a piece all the time."] and row.showWhen() then note = true end
end
assert(rows["show.crestRail"] and rows["show.crestCooldowns"], "under Frames the rule rows of pieces Frames draws still show")
assert(not rows["show.hubNumber"] and not rows["show.crestTide"], "under Frames the rows of pieces only the crest draws stay hidden")
assert(note, "under Frames the page says the rules show a piece all the time")
-- Back under Medallions with a target picked meanwhile, When it needs you reads that target and shows the rail.
K.Options.Write("Crest", "show.crestRail", "need")
env.SetTarget(true)
env.RunTimers()
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
assert(L.Rail(ns) and not ns.crestHidden.crestRail, "back under Medallions When it needs you shows the rail for the target picked under Frames")
R.Clean(env, K)
print("ok")
