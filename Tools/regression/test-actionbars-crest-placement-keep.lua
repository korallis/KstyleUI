-- test-actionbars-crest-placement-keep.lua: the crest page's placement and show rules past one session (KstyleUI_ActionBars/Crest.lua), from the owner's ask to "move the orb, detatch it from actionbars" and "control whats shown": a place the player gives the Free crest survives going back into the slab and out again; a place the split slab only kept for the crest is dropped when Free is chosen, while one the player then moved is kept; Layout Mode never opens in combat and combat undoes an unsaved drag; a rule saved as Never holds from a fresh load; a rule's piece entering combat under the boss restriction shows its laid seats or tide; and under Frames the rules hide nothing and the page says so. test-actionbars-crest-placement.lua owns the first move and each rule's own timing.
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
	assert(math.abs((x - fx) / unit - units) < 2 * px / unit and math.abs(y - fy) < px, string.format("%s: the crest stands %d units right of its Free default, got %.2f across and %.2f up", what, units, (x - fx) / unit, (y - fy) / unit))
end

-- A place the player gives the Free crest survives going back into the slab and out again.
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
local fx, fy = Centre(hub)
local c = Layout.Get(CREST)
assert(Layout.Set(CREST, "x", c.x + 100))
env.RunTimers()
Moved(fx, fy, 100, "moved")
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()
assert(not Layout.Live(CREST), "back in the slab the crest element goes")
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
Moved(fx, fy, 100, "Free again")

-- Layout Mode never opens in combat, and combat closes it: an unsaved drag is undone and the crest goes back to its saved
-- place with no protected call, the secure travel button covering it again once combat ends.
env.SetCombat(true)
assert(not Layout.Enter(), "Layout Mode does not open in combat")
env.SetCombat(false)
env.RunTimers()
assert(Layout.Enter(), "Layout Mode opens out of combat")
assert(Layout.Set(CREST, "x", c.x + 160))
env.RunTimers()
Moved(fx, fy, 160, "dragged in Layout Mode")
env._blocked = {}
env.SetCombat(true)
env.RunTimers()
assert(#env._blocked == 0, "no protected call when combat closes Layout Mode: " .. table.concat(env._blocked, ", "))
Moved(fx, fy, 100, "combat undid the unsaved drag")
env.SetCombat(false)
env.RunTimers()
Moved(fx, fy, 100, "after combat")
Travels("after combat")

-- The split slab keeps the crest where it stood; that kept place is not the player's, so Free drops it.
K.Options.Write("Crest", "placement", "slab")
Layout.Reset(CREST)
env.RunTimers()
K.Options.Write("ActionBars", "slab", false)
env.RunTimers()
assert(K.Store.Module("Crest").kept, "splitting the slab keeps the crest's place")
K.Options.Write("ActionBars", "slab", true)
env.RunTimers()
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
Moved(fx, fy, 0, "Free after the split slab kept a place")
-- Moved by the player after the split, the place is theirs and Free keeps it.
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()
K.Options.Write("ActionBars", "slab", false)
env.RunTimers()
c = Layout.Get(CREST)
assert(Layout.Set(CREST, "x", c.x + 50))
env.RunTimers()
local kx = Centre(hub)
K.Options.Write("ActionBars", "slab", true)
env.RunTimers()
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
local x = Centre(hub)
assert(math.abs(x - kx) < px, string.format("Free keeps the place the player gave the split crest, %.2f units off", (x - kx) / unit))
K.Options.Write("Crest", "placement", "slab")
Layout.Reset(CREST)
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
R.Clean(env, K)
print("ok")
