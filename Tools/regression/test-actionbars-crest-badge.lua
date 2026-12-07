-- test-actionbars-crest-badge.lua: the crest's Level badge switch (ActionBars.hubBadge, KstyleUI_ActionBars/Slab.lua BadgeAlpha) and the crest exports the Birg power readout and class energy read (SlabGlyphs.PowerRGB, SlabOrb.Tree, SlabOrb.Showing).
-- The Birg layout's design (crest plan, section 9) asks for a switch that hides the level badge under the crest, so a gauge
-- can run through the gap where the badge sits. It defaults on, so every existing layout keeps its badge. Off, the plaque
-- and the level number are held at alpha 0, never hidden, because the five-second ring is anchored on the plaque. On
-- Forever a texture's alpha is one value shared by SetAlpha and the colour's alpha, last write wins (stubs/wow.lua), so the
-- alpha is written after every tint: after PaintPlaque's white or gold, after a level-up's gold and its settle, and before
-- SizeBadge's early return while the totems pin the crest in combat.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, New, Seated, Clean = R.AB, R.New, R.Seated, R.Clean

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }

local function Alphas(hub)
	return hub.plaque:GetAlpha(), hub.level:GetAlpha(), select(4, hub.plaque:GetVertexColor())
end

local function Hidden(hub, what)
	local plaque, level, colour = Alphas(hub)
	assert(plaque == 0 and level == 0 and colour == 0, string.format("%s: the badge is hidden, got plaque %s, level %s, colour alpha %s", what, tostring(plaque), tostring(level), tostring(colour)))
end

local function Drawn(hub, what)
	local plaque, level, colour = Alphas(hub)
	assert(plaque == 1 and level == 1 and colour == 1, string.format("%s: the badge is drawn, got plaque %s, level %s, colour alpha %s", what, tostring(plaque), tostring(level), tostring(colour)))
end

local function Rows(K)
	local rows = {}
	for _, row in ipairs(K.Options.Get("Crest")) do
		if row.key then rows[row.key] = row end
	end
	return rows
end

local function Shows(row)
	return row ~= nil and (row.showWhen == nil or row.showWhen() == true)
end

-- Defaults: the switch is on, its rule is Always, the badge is drawn and its row sits on the Crest page beside Clear hub level.
local env, K, ns = New("MAGE", { known = ARCANE })
env.RunTimers()
local Slab = ns.Slab
local hub = Slab.hub
assert(hub and hub:IsShown(), "the crest hub is shown under Medallions")
assert(ns.defaults.hubBadge == true and K.Store.Module("ActionBars").hubBadge == true, "the level badge defaults on")
assert(K.Store.Module("Crest").show.hubBadge == "always", "its show rule defaults to Always")
Drawn(hub, "by default")
local rows = Rows(K)
local row = rows["show.hubBadge"]
assert(row and row.label == K.L["Level badge"] and row.type == "dropdown", "the Crest page carries a Level badge rule")
assert(Shows(row) and Shows(rows["show.hubNumber"]), "under Medallions both the Level badge and Clear hub level rows show")

-- Off: the plaque and number go to alpha 0 at once and stay there through every tint, level-up and face change.
K.Options.Write("ActionBars", "hubBadge", false)
env.RunTimers()
Hidden(hub, "switched off")
assert(K.Store.Module("Crest").show.hubBadge == "never", "the switch off reads as the Never rule")
rows = Rows(K)
assert(Shows(rows["show.hubBadge"]) and not Shows(rows["show.hubNumber"]), "with the badge off, Clear hub level hides: it has no badge to change")
assert(hub.plaque:IsShown() and hub.level:IsShown(), "the plaque stays shown at alpha 0, so the five-second ring keeps its anchor")
Slab.PaintPlaque(false)
Hidden(hub, "after a white paint")
Slab.PaintPlaque(true)
Hidden(hub, "after a gold paint")
env.FireEvent("PLAYER_LEVEL_UP", 12)
assert(hub.level:GetText() == "12", "the hidden number still follows the level")
assert(hub.burst.anim:IsPlaying() and hub.caption.anim:IsPlaying(), "the level-up burst and its caption still play")
assert(hub.plaque:GetVertexColor() < 1, "the level-up paints the hidden plaque gold")
Hidden(hub, "during a level-up")
hub.burst.anim:GetScript("OnFinished")(hub.burst.anim)
Hidden(hub, "after the level-up settles")
hub.burst.stop()
Hidden(hub, "after a stopped burst")
K.Options.Write("ActionBars", "hubNumber", false)
env.RunTimers()
Hidden(hub, "on the original badge face")
K.Options.Write("ActionBars", "hubNumber", true)
env.RunTimers()
Hidden(hub, "back on the number face")
hub:Hide()
hub:Show()
env.RunTimers()
Hidden(hub, "shown again")
K.Motion.SetLevel("off")
env.FireEvent("PLAYER_LEVEL_UP", 13)
Hidden(hub, "a level-up with motion off")
K.Motion.SetLevel("full")

-- On again: the badge returns, and a level-up's gold and its settle keep it drawn.
K.Options.Write("ActionBars", "hubBadge", true)
env.RunTimers()
Drawn(hub, "switched on again")
assert(K.Store.Module("Crest").show.hubBadge == "always", "the switch on reads as the Always rule")
env.FireEvent("PLAYER_LEVEL_UP", 14)
Drawn(hub, "during a level-up with the badge on")
hub.burst.anim:GetScript("OnFinished")(hub.burst.anim)
Drawn(hub, "after that level-up settles")

-- The Crest page's rules: In combat shows the badge only in combat, Never is the switch off.
K.Options.Write("Crest", "show.hubBadge", "combat")
env.RunTimers()
Hidden(hub, "In combat, out of combat")
assert(K.Store.Module("ActionBars").hubBadge == true and ns.Config("hubBadge") == false, "a timed rule keeps the switch on and reads it off while hidden")
env.SetCombat(true)
env.RunTimers()
Drawn(hub, "In combat, in combat")
Slab.PaintPlaque(true)
Drawn(hub, "In combat, a gold paint in combat")
env.SetCombat(false)
env.RunTimers()
Hidden(hub, "In combat, after combat")
K.Options.Write("Crest", "show.hubBadge", "never")
env.RunTimers()
assert(K.Store.Module("ActionBars").hubBadge == false, "Never switches the badge off")
Hidden(hub, "Never")
K.Options.Write("Crest", "show.hubBadge", "always")
env.RunTimers()
assert(K.Store.Module("ActionBars").hubBadge == true, "Always switches the badge on")
Drawn(hub, "Always")

-- Exports. PowerRGB is the glyph tide's power colour: the theme's colour for the token, brightened; Tokens' rare without one.
local Glyphs, Orb = ns.SlabGlyphs, ns.SlabOrb
assert(type(Glyphs.PowerRGB) == "function", "SlabGlyphs exports PowerRGB")
-- The stub game has no power colours, so give it the client's dark mana blue: PowerRGB must find it and brighten it.
env.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 } }
assert(K.Theme.Palette("MANA") == nil, "the stub theme has no mana colour of its own, so PowerRGB reads PowerBarColor")
local rr, rg, rb = K.Tokens.Color("rare")
local er, eg, eb = K.Theme.Brighten(0, 0, 1)
assert(er ~= 0 or eg ~= 0 or eb ~= 1, "the fixture's mana blue is dark enough to be brightened")
local r, g, b = Glyphs.PowerRGB("MANA")
assert(r == er and g == eg and b == eb, string.format("PowerRGB brightens the client's mana colour, got %s %s %s", tostring(r), tostring(g), tostring(b)))
assert(r ~= rr or g ~= rg or b ~= rb, "PowerRGB for mana is not Tokens' rare")
local nr, ng, nb = Glyphs.PowerRGB(nil)
assert(nr == rr and ng == rg and nb == rb, "PowerRGB with no token is Tokens' rare")
nr, ng, nb = Glyphs.PowerRGB("NO_SUCH_POWER")
assert(nr == rr and ng == rg and nb == rb, "PowerRGB with an unknown token is Tokens' rare")
-- Tree is the orb's tree table for the player's talents; Showing reads the orb piece and its form frame, not the committed flag.
assert(type(Orb.Tree) == "function", "SlabOrb exports Tree")
local tree = Orb.Tree()
local found = false
for _, each in ipairs(Orb.CLASSES.MAGE.trees) do found = found or each == tree end
assert(found and type(tree.color) == "string" and K.Tokens.Color(tree.color) ~= nil, "Tree returns one of the mage's trees, with a colour token")
assert(tree.school == Orb.School(), "Tree agrees with the orb's school")
local orb = Seated(ns, "crestOrb")
assert(orb and orb:IsShown() and Orb.piece == orb, "Arcane Power known: the orb is seated on the crest")
assert(Orb.Showing() == true, "Showing is true while the orb piece is shown")
K.Options.Write("ActionBars", "crestOrb", false)
env.RunTimers()
assert(Orb.Showing() == false, "Showing is false once the orb is switched off")
K.Options.Write("ActionBars", "crestOrb", true)
env.RunTimers()
assert(Orb.Showing() == true, "Showing is true again with the orb back")
-- The orb as the crest's last tracker: switching it off stops the trackers, which hide the crest's form frame and leave
-- the orb piece's own shown flag set, so Showing must read the form as well as the piece.
for _, key in ipairs(ns.CREST_PIECES) do
	if key ~= "crestOrb" and key:find("^crest") then K.Options.Write("ActionBars", key, false) end
end
env.RunTimers()
assert(Seated(ns, "crestOrb") == orb and Orb.Showing() == true, "the orb alone on the crest: Showing is true")
K.Options.Write("ActionBars", "crestOrb", false)
env.RunTimers()
assert(orb:IsShown() and not orb:IsVisible(), "the fixture: the stopped trackers leave the orb piece's own flag set")
assert(Orb.Showing() == false, "Showing is false once the orb, the last crest tracker, is switched off")
K.Options.Write("ActionBars", "crestOrb", true)
env.RunTimers()
assert(Orb.Showing() == true, "Showing is true with the last tracker back")
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(Orb.Showing() == false, "Showing is false under Frames")
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
assert(Orb.Showing() == true, "Showing is true back under Medallions")
K.Options.Write("ActionBars", "crest", false)
env.RunTimers()
assert(Orb.Showing() == false, "Showing is false with Show the crest off")
K.Options.Write("ActionBars", "crest", true)
env.RunTimers()
assert(Orb.Showing() == true, "Showing is true with Show the crest on again")
Clean(env, K)

-- A character with no great cooldown and no fallback spell (Frost Armor only; Fireball is a mage fallback) has no orb
-- piece: Showing is false and Tree still names a tree.
env, K, ns = New("MAGE", { known = { 168 } })
env.RunTimers()
assert(ns.SlabOrb.Want() == nil, "Frost Armor alone gives the orb no spell to follow")
local none = ns.SlabOrb.piece
assert(none == nil or not none:IsShown(), "with no spell to follow no orb piece is shown")
assert(ns.SlabOrb.Showing() == false, "with no orb piece Showing is false")
assert(type(ns.SlabOrb.Tree()) == "table", "with no great cooldown Tree still names a tree")
Clean(env, K)

-- Under Frames the Level badge row stays hidden, as for every piece only the crest draws, and nothing errors.
env, K = New("MAGE", { known = ARCANE, frames = true })
env.RunTimers()
assert(not Shows(Rows(K)["show.hubBadge"]), "under Frames the Level badge row stays hidden")
Clean(env, K)

-- A badge saved off holds from a fresh load, drawn hidden on the hub's first show.
env, K, ns = New("MAGE", { known = ARCANE, saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { hubBadge = false } } } } })
env.RunTimers()
assert(ns.Slab.hub:IsShown(), "the hub shows from a fresh load")
Hidden(ns.Slab.hub, "saved off, from a fresh load")
Clean(env, K)

-- The secure totems on a shaman's crest pin it in combat, so SizeBadge returns before it resizes the original badge face;
-- the switch still reaches the badge then, because the alpha is written before that return.
local function Shaman(e)
	local spells = { [1] = { 3599, 8190, 8227 }, [2] = { 8075, 8071, 2484 }, [3] = { 5394 }, [4] = { 8512 } }
	e._known = { [66842] = true, [36936] = true }
	e.C_ActionBar.GetMultiCastBarIndex = function() return 12 end
	e.GetMultiCastTotemSpells = function(slot) return unpack(spells[slot] or {}) end
	e.GetTotemInfo = function() return false, "", 0, 0, 0 end
	e.GetTotemDuration = function() return { start = 0, finish = 0 } end
	e.C_SpellBook = e.C_SpellBook or {}
	e.C_SpellBook.IsSpellKnown = function(id) return e._known[id] == true end
	e._game.forms[1] = { texture = 136095, isActive = false, spellID = 2645 }
	e.CreateFrame("Frame", "MultiCastActionBarFrame", e.UIParent)
end
do
	local saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { hubNumber = false } } } }
	local shaman, core, abns = AB.New({ width = 2560, height = 1440, class = "SHAMAN", saved = saved, setup = function(e)
		e.C_Secrets = { ShouldAurasBeSecret = function() return false end }
		Shaman(e)
	end })
	AB.Enable(shaman, core)
	shaman.RunTimers()
	local h = abns.Slab.hub
	assert(h and h:IsShown(), "the shaman's crest shows")
	Drawn(h, "the shaman's original badge face")
	shaman.SetCombat(true)
	assert(abns.Totems.OnCrest(), "the totems stand on the crest in combat")
	core.Options.Write("ActionBars", "hubBadge", false)
	shaman.RunTimers()
	Hidden(h, "switched off in combat with the totems pinning the crest")
	abns.Slab.PaintPlaque(true)
	Hidden(h, "a gold paint in combat with the totems pinning the crest")
	core.Options.Write("ActionBars", "hubBadge", true)
	shaman.RunTimers()
	Drawn(h, "switched on in combat with the totems pinning the crest")
	shaman.SetCombat(false)
	shaman.RunTimers()
	Drawn(h, "after combat")
	Clean(shaman, core)
end

print("test-actionbars-crest-badge: ok")
