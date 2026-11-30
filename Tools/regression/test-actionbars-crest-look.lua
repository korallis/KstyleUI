-- test-actionbars-crest-look.lua: the Crest page's Show the crest choice (KstyleUI_ActionBars/Crest.lua), from a player's ask to turn the Medallions crest off entirely or shrink it to a minimal version, the default unchanged, the choice kept across a reload, nothing erroring while it is off and the layout reflowing cleanly: Full is the default and keeps today's gap; Minimal draws the crest at 0.6 in a gap 60 units narrower, centred, with its travel button over it, also Free to move and on a split slab; Off builds no crest and closes the joined gap to the bars' own spacing; the choice and the Action Bars page's Show the crest switch keep each other in step; a look picked in combat waits for combat to end with no protected call; and Minimal and Off come back from a fresh load.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R

local MINIMAL, NARROWER = 0.6, 60

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Centre(region)
	local r = Rect(region)
	return (r[1] + r[3]) / 2, (r[2] + r[4]) / 2, r[3] - r[1]
end

local px = 768 / 1080 * 1.01

local function Kit(env, K, ns)
	env._resolveRects = true
	-- The stub game has no C_Timer.NewTicker, so the travel button follows the crest only when the slab refreshes; one
	-- refresh once rects resolve places it where the client's follow ticker would.
	if ns.Slab.hub then ns.bars.bar1:RefreshSlab(true) end
	env.RunTimers()
	local kit = { unit = K.Scale.Root():GetEffectiveScale() }
	local bar1, bar2 = ns.bars.bar1, ns.bars.bar2
	function kit.Gap()
		return Rect(bar2.buttons[1])[1] - Rect(bar1.buttons[12])[3]
	end
	function kit.Middle()
		return (Rect(bar2.buttons[1])[1] + Rect(bar1.buttons[12])[3]) / 2
	end
	function kit.Travels(what)
		local hub, travel = ns.Slab.hub, ns.Travel.crest
		local tl, tb, tw, th = travel:GetRect()
		local vl, vb, vw, vh = hub.crest:GetRect()
		local ts, vs = travel:GetEffectiveScale(), hub.crest:GetEffectiveScale()
		assert(travel:IsShown() and math.abs(tl * ts - vl * vs) < 0.5 and math.abs(tb * ts - vb * vs) < 0.5 and math.abs(tw * ts - vw * vs) < 0.5 and math.abs(th * ts - vh * vs) < 0.5, what .. ": the travel button covers the crest")
	end
	function kit.Look(look)
		K.Options.Write("Crest", "look", look)
		env.RunTimers()
	end
	return kit
end

local env, K, ns = R.New("MAGE", { trinket = true })
local kit = Kit(env, K, ns)
local Slab = ns.Slab
local hub = Slab.hub
local unit = kit.unit

-- Full is the default and keeps the crest and its gap as they were.
assert(K.Store.Module("Crest").look == "full" and K.Store.Module("ActionBars").crest ~= false, "the crest starts Full with the Action Bars switch on")
local gap0 = kit.Gap()
local x0, y0, w0 = Centre(hub)
assert(gap0 > 100, "Full leaves the crest's gap between bars 1 and 2, got " .. gap0)
assert(math.abs(x0 - kit.Middle()) < px, "Full centres the crest in the gap")
kit.Travels("Full")

-- Minimal: the crest draws at 0.6 about the same centre and the gap narrows by the 60 units the smaller ring frees.
kit.Look("minimal")
assert(K.Store.Module("ActionBars").crest ~= false, "Minimal keeps the Action Bars switch on")
assert(hub:IsVisible(), "Minimal still shows the crest")
local x1, y1, w1 = Centre(hub)
assert(math.abs(w1 - w0 * MINIMAL) < px, string.format("Minimal draws the crest at 0.6, %.2f wide against %.2f", w1, w0))
assert(math.abs((gap0 - kit.Gap()) / unit - NARROWER) < 2 * px / unit, string.format("Minimal narrows the gap by 60 units, got %.2f", (gap0 - kit.Gap()) / unit))
assert(math.abs(x1 - kit.Middle()) < px and math.abs(y1 - y0) < px, "Minimal keeps the crest centred in the gap at the slab's top")
local r = Rect(hub)
assert(r[1] >= Rect(ns.bars.bar1.buttons[12])[3] - px and r[3] <= Rect(ns.bars.bar2.buttons[1])[1] + px, "the Minimal crest fits between the bars")
kit.Travels("Minimal")

-- Off: no crest shows, its travel button goes and the joined gap closes to the bars' own spacing on one slab.
kit.Look("off")
assert(K.Store.Module("ActionBars").crest == false, "Off switches the Action Bars page's Show the crest off")
assert(not hub:IsVisible() and not ns.Travel.crest:IsShown(), "Off shows no crest and no travel button")
assert(Slab.frame:IsShown() and kit.Gap() < 4 * px, string.format("Off closes the gap on the joined slab, got %.2f", kit.Gap()))

-- The Action Bars page's switch and the choice follow each other.
K.Options.Write("ActionBars", "crest", true)
env.RunTimers()
assert(K.Store.Module("Crest").look == "full", "the Action Bars switch turned on reads Full")
assert(hub:IsVisible() and math.abs(kit.Gap() - gap0) < px, "and the crest and its gap come back")
kit.Travels("on again")
K.Options.Write("ActionBars", "crest", false)
env.RunTimers()
assert(K.Store.Module("Crest").look == "off" and kit.Gap() < 4 * px, "the Action Bars switch turned off reads Off and closes the gap")
kit.Look("full")
assert(K.Store.Module("ActionBars").crest == true and math.abs(kit.Gap() - gap0) < px, "Full from Off switches the crest back on")

-- The page: the choice shows under Medallions, and the crest's own rows go while it is Off.
local function Rows()
	local rows = {}
	for _, row in ipairs(K.Options.Get("Crest")) do
		if row.key and (row.showWhen == nil or row.showWhen()) then rows[row.key] = true end
	end
	return rows
end
local rows = Rows()
assert(rows.look and rows.placement and rows.rail and rows["show.crestRail"], "with the crest on the page shows the choice, its placement, rail and rules")
kit.Look("off")
rows = Rows()
assert(rows.look and not rows.placement and not rows.rail and not rows["show.crestRail"], "with the crest Off the page keeps only the choice")
kit.Look("full")

-- Minimal and Free to move: the crest stands on its element at 0.6 above the closed gap, its travel button with it.
kit.Look("minimal")
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
assert(hub:GetParent() == Slab.crest, "Free stands the Minimal crest on its element")
local _, _, wf = Centre(hub)
assert(math.abs(wf - w0 * MINIMAL) < px, string.format("the Free crest keeps the Minimal size, %.2f wide", wf))
assert(math.abs(Slab.crest:GetWidth() - (150 * MINIMAL + 8)) < 1e-6, "the Crest element fits the Minimal ring and its margin")
assert(kit.Gap() < 4 * px, "Free closes the gap under the Minimal crest")
local top = math.max(Rect(ns.bars.bar1.buttons[12])[4], Rect(ns.bars.bar2.buttons[1])[4])
assert(Rect(hub)[2] >= top, "the Minimal Free crest stands clear above the bars")
kit.Travels("Minimal and Free")
kit.Look("full")
local _, _, wff = Centre(hub)
assert(math.abs(wff - w0) < px and math.abs(Slab.crest:GetWidth() - 158) < 1e-6, "Full on the Free element draws the crest at full size again")
kit.Travels("Full and Free")
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()

-- Minimal on a split slab: the crest keeps its own element at 0.6.
kit.Look("minimal")
K.Options.Write("ActionBars", "slab", false)
env.RunTimers()
assert(hub:GetParent() == Slab.crest, "a split slab stands the crest on its element")
local _, _, ws = Centre(hub)
assert(math.abs(ws - w0 * MINIMAL) < px, string.format("the split crest keeps the Minimal size, %.2f wide", ws))
kit.Travels("Minimal and split")
K.Options.Write("ActionBars", "slab", true)
env.RunTimers()
kit.Look("full")
assert(math.abs(kit.Gap() - gap0) < px and math.abs(select(3, Centre(hub)) - w0) < px, "joined again at Full the crest and gap are as they started")

-- In combat nothing moves and no protected call runs; the look takes effect once combat ends.
env.SetCombat(true)
env._blocked = {}
kit.Look("minimal")
assert(#env._blocked == 0, "no protected call picking Minimal in combat: " .. table.concat(env._blocked, ", "))
assert(math.abs(select(3, Centre(hub)) - w0) < px and math.abs(kit.Gap() - gap0) < px, "in combat the crest and its gap keep their size")
kit.Travels("Minimal picked in combat")
env.SetCombat(false)
env.RunTimers()
assert(math.abs(select(3, Centre(hub)) - w0 * MINIMAL) < px and math.abs((gap0 - kit.Gap()) / unit - NARROWER) < 2 * px / unit, "after combat the crest and gap take the Minimal size")
kit.Travels("Minimal after combat")
env.SetCombat(true)
env._blocked = {}
kit.Look("off")
assert(#env._blocked == 0, "no protected call picking Off in combat: " .. table.concat(env._blocked, ", "))
env.SetCombat(false)
env.RunTimers()
assert(not hub:IsVisible() and kit.Gap() < 4 * px, "Off picked in combat closes the gap once combat ends")

-- A reload keeps the choice: Off comes back with no crest built, then Minimal at its size.
R.Clean(env, K)
R.AB.CoreEnv.Logout(env)
local again, K2, ns2 = R.New("MAGE", { trinket = true, saved = env.KstyleUIDB })
local kit2 = Kit(again, K2, ns2)
assert(K2.Store.Module("Crest").look == "off" and K2.Store.Module("ActionBars").crest == false, "Off comes back from a reload")
assert(not (ns2.Slab.hub and ns2.Slab.hub:IsVisible()) and kit2.Gap() < 4 * px, "a reload with the crest Off shows none and keeps the gap closed")
kit2.Look("minimal")
R.Clean(again, K2)
R.AB.CoreEnv.Logout(again)
local third, K3, ns3 = R.New("MAGE", { trinket = true, saved = again.KstyleUIDB })
local kit3 = Kit(third, K3, ns3)
assert(K3.Store.Module("Crest").look == "minimal" and K3.Store.Module("ActionBars").crest ~= false, "Minimal comes back from a reload")
assert(math.abs(select(3, Centre(ns3.Slab.hub)) - w0 * MINIMAL) < px and math.abs((gap0 - kit3.Gap()) / unit - NARROWER) < 2 * px / unit, "a reload at Minimal draws the smaller crest in the narrower gap")
kit3.Travels("Minimal after a reload")
R.Clean(third, K3)
print("ok")
