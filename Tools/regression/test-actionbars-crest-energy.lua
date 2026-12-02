-- test-actionbars-crest-energy.lua: the crest's class energy (ActionBars.crestEnergy, KstyleUI_ActionBars/SlabEnergy.lua).
-- The Birg layout's design (crest plan, section 6; art plan, section 4) draws light in the talent tree's colour round the
-- crest from the Blender-baked crestEnergy sheets: a flow flip-book, a still of arcs and a surge that is a second copy of
-- the still, additive on the hub's BACKGROUND under the bezel, on a 335 hub-unit quad that a split cooldown row's centre gap
-- clamps. It defaults off, so every existing layout builds, loads and plays nothing for it. On, the art plan's state table
-- holds at Full, Calm, Off and with Ambient hub effects off: at rest the arcs are still at 0.2; awake they turn once in 48
-- seconds at 0.35 at Full and stand still at Calm and Off; in combat the flow loops with the arcs turning at 0.8 at Full,
-- and Calm and Off hold the flow's first cell and the still arcs at 0.6. A surge (0.7 s at Full; a 0.3 s grow and fade at
-- Calm and with Ambient off; nothing at Off) plays on a proc inside the proc's own claim on the hub, as combat starts at the
-- combat priority and as the tree's great cooldown is spent at the proc priority; a refused claim plays nothing and a
-- stronger claim stops it; motion turned down or the crest hidden during a surge stops it and frees a claim the energy took
-- itself, never the proc's. A landed cast brightens the arcs for a quarter second at Full only. Nothing plays while the crest
-- is hidden (Show the crest Off, Frames, a Free crest's element hidden) and it plays again when shown; its own rule works in
-- and out of combat and with bar 2 off, and under its In combat rule combat starting still surges. The tree picks the character and tint (Sparks for arcane, Embers for fire, Wisps for nature, Rays for
-- holy). No OnUpdate runs for it, its textures draw on first show, and its updates allocate nothing.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, Clean = R.AB, R.Slots, R.Clean

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local SAVED = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { crestEnergy = true } } } }

local function Near(a, b, what, slack)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (slack or 1e-4), what .. ": " .. tostring(a) .. " against " .. tostring(b))
end

local function File(t)
	return tostring((t._state.Texture or {})[1])
end

local function Layer(t)
	local layer = t._state.DrawLayer or {}
	return layer[1], layer[2]
end

local function Alpha(t)
	return select(4, t:GetVertexColor())
end

local function Coords(t)
	return unpack(t._state.TexCoord or { 0, 1, 0, 1 })
end

local function Anim(group, kind)
	for _, a in ipairs(group._anims or {}) do
		if a._type == kind then return a end
	end
end

local function Value(a, field)
	return (a and a._state[field] or {})[1]
end

local function Loaded(K)
	local n = 0
	local paths = {}
	for _, name in ipairs({ "Embers", "Sparks", "Rays", "Wisps" }) do
		paths[tostring((K.Tokens.Texture("crestEnergy" .. name)))] = true
		paths[tostring((K.Tokens.Texture("crestEnergyArcs" .. name)))] = true
	end
	local function Walk(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			if paths[tostring((region._state.Texture or {})[1])] then n = n + 1 end
		end
		for _, child in ipairs({ frame:GetChildren() }) do Walk(child) end
	end
	Walk(K.Scale.Root())
	return n
end

local function Rows(K)
	local rows = {}
	for _, row in ipairs(K.Options.Get("Crest")) do
		if row.key then rows[row.key] = row end
	end
	return rows
end

local function Updating(env)
	local set = {}
	for _, frame in ipairs(env._frames) do
		if frame:GetScript("OnUpdate") then set[frame] = true end
	end
	return set
end

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(env, ns, what)
	local undrawn = Slots.Engine(env, Undrawn, ns.Slab.hub, {})
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown textures under the crest have an invalid rect and are not drawn, the first "
		.. tostring(undrawn[1] and undrawn[1]:GetTexture()) .. "; lay them out again when they show")
end

-- Quiet(st) -> whether every piece of the energy is hidden and nothing of it plays.
local function Quiet(st)
	return not st.flow:IsShown() and not st.arcs:IsShown() and not st.surge:IsShown() and not st.flow.loop:IsPlaying()
		and not st.arcs.turn:IsPlaying() and not st.arcs.kick:IsPlaying() and not st.surge.full:IsPlaying() and not st.surge.calm:IsPlaying()
end

-- Expect(st, what, alpha, flow, loop, turn): the arcs show at the alpha with the flow and arcs as named.
local function Expect(st, what, alpha, flow, loop, turn)
	assert(st.arcs:IsVisible(), what .. ": the arcs show")
	Near(Alpha(st.arcs), alpha, what .. ": the arcs' alpha")
	assert(st.flow:IsShown() == flow, what .. ": the flow is " .. (flow and "shown" or "hidden"))
	if flow then Near(Alpha(st.flow), alpha, what .. ": the flow's alpha") end
	assert(st.flow.loop:IsPlaying() == loop, what .. ": the flow " .. (loop and "loops" or "holds still"))
	local l, r, t, b = Coords(st.flow)
	if loop then
		assert(l == 0 and r == 1 and t == 0 and b == 1, what .. ": a looping flow starts on the whole sheet")
	else
		Near(r, 1 / 8, what .. ": the still flow holds the first cell's width")
		Near(b, 1 / 4, what .. ": the still flow holds the first cell's height")
		assert(l == 0 and t == 0, what .. ": the still flow holds the first cell")
	end
	assert(st.arcs.turn:IsPlaying() == turn, what .. ": the arcs " .. (turn and "turn" or "stand still"))
end

-- Off by default: nothing built, no energy art loaded, its rule Never, its row on the Crest page under Medallions.
local env, K, ns = R.New("MAGE", { known = ARCANE })
local Energy, Slab = ns.SlabEnergy, ns.Slab
local st = Energy.state
assert(Energy and ns.defaults.crestEnergy == false and K.Store.Module("ActionBars").crestEnergy == false, "the crest has class energy, off by default")
assert(K.Store.Module("Crest").show.crestEnergy == "never", "its rule defaults to Never")
assert(Slab.hub and Slab.hub:IsShown(), "the crest shows")
assert(st.hub == nil and st.flow == nil, "off, the energy builds nothing")
assert(Loaded(K) == 0, "off, no energy art is loaded")
local rows = Rows(K)
assert(rows["show.crestEnergy"] and rows["show.crestEnergy"].label == K.L["Class energy round the crest"], "the Crest page carries the energy's rule")
assert(rows["show.crestEnergy"].showWhen() == true, "under Medallions its rule shows")
local before = Updating(env)

-- On: three additive textures under the bezel in the arcane tree's colour, sized 335 hub units, the flow a 32-frame book.
K.Options.Write("ActionBars", "crestEnergy", true)
env.RunTimers()
assert(K.Store.Module("Crest").show.crestEnergy == "always", "the switch on reads as the Always rule")
local hub = Slab.hub
assert(st.hub == hub and st.flow and st.arcs and st.surge, "on, the energy is built on the hub")
for name, t in pairs({ flow = st.flow, arcs = st.arcs, surge = st.surge }) do
	assert(t:GetParent() == hub, name .. " is drawn on the hub itself")
	local layer, sublevel = Layer(t)
	assert(layer == "BACKGROUND" and sublevel < 0, name .. " draws on BACKGROUND under the bezel glow, got " .. tostring(layer) .. " " .. tostring(sublevel))
	assert((t._state.BlendMode or {})[1] == "ADD", name .. " adds its light")
	Near(t:GetWidth() / hub:GetWidth(), 335 / 150, name .. "'s quad is 335 hub units", 0.02)
	local r, g, b = t:GetVertexColor()
	local er, eg, eb = K.Tokens.Color("schoolArcane")
	Near(r, er, name .. " red")
	Near(g, eg, name .. " green")
	Near(b, eb, name .. " blue")
end
assert(select(2, Layer(st.flow)) < select(2, Layer(st.arcs)) and select(2, Layer(st.arcs)) < select(2, Layer(st.surge)), "the flow, arcs and surge stack in that order")
assert(File(st.flow) == tostring((K.Tokens.Texture("crestEnergySparks"))), "an arcane tree's flow is the Sparks sheet")
assert(File(st.arcs) == tostring((K.Tokens.Texture("crestEnergyArcsSparks"))) and File(st.surge) == File(st.arcs), "its arcs and surge are the Sparks still")
local flip = Anim(st.flow.loop, "FlipBook")
assert(flip and Value(flip, "FlipBookRows") == 4 and Value(flip, "FlipBookColumns") == 8 and Value(flip, "FlipBookFrames") == 32 and Value(flip, "Duration") == 2.4,
	"the flow is a 4 by 8 book of 32 frames over 2.4 seconds")
assert(st.flow.loop:GetLooping() == "REPEAT" and st.arcs.turn:GetLooping() == "REPEAT", "the flow and the turn loop in the engine")
local turn = Anim(st.arcs.turn, "Rotation")
assert(Value(turn, "Degrees") == -360 and Value(turn, "Duration") == 48, "the arcs turn clockwise once in 48 seconds")
local full = st.surge.full
Near(Value(Anim(full, "Scale"), "ScaleTo"), 1.55, "the Full surge grows to 1.55")
assert(Value(Anim(full, "Alpha"), "FromAlpha") == 0.9 and Value(Anim(full, "Alpha"), "ToAlpha") == 0, "the Full surge fades from 0.9")
assert(Value(Anim(full, "Rotation"), "Degrees") == -40 and Value(Anim(full, "Alpha"), "Duration") == 0.7, "the Full surge turns 40 degrees clockwise over 0.7 s")
Near(Value(Anim(st.surge.calm, "Scale"), "ScaleTo"), 1.25, "the Calm surge grows less")
assert(Anim(st.surge.calm, "Rotation") == nil and Value(Anim(st.surge.calm, "Alpha"), "Duration") == 0.3, "the Calm surge only grows and fades, in 0.3 s")
assert(Loaded(K) == 3, "on, the three energy textures load, got " .. Loaded(K))

-- Full: at rest, awake, in combat.
assert(Slab.Resting(), "no target out of combat: the crest rests")
Expect(st, "Full at rest", 0.2, false, false, false)
env.SetTarget(true)
env.RunTimers()
Expect(st, "Full awake", 0.35, false, false, true)
env.SetTarget(false)
env.RunTimers()
Expect(st, "Full at rest again", 0.2, false, false, false)
assert(st.arcs.turn:IsPaused(), "resting again pauses the arcs where they stand")
env.SetTarget(true)
env.RunTimers()
Expect(st, "Full awake again from rest", 0.35, false, false, true)
env.SetCombat(true)
assert(st.surge:IsVisible() and full:IsPlaying() and K.Effects.Holder("hub") == K.Effects.PRIORITY.combat, "combat starting surges, holding the hub at the combat priority")
env.RunTimers()
assert(not st.surge:IsShown() and K.Effects.Holder("hub") == nil, "the surge's claim ends and the surge hides")
Expect(st, "Full in combat", 0.8, true, true, true)
Drawn(env, ns, "Full in combat")

-- A landed cast brightens the arcs for a quarter second at Full.
Slab.Pulse()
local kick = st.arcs.kick
assert(kick:IsPlaying(), "a landed cast brightens the arcs")
assert(Value(st.arcs.up, "FromAlpha") == 0.8 and Value(st.arcs.up, "ToAlpha") == 1 and Value(st.arcs.down, "ToAlpha") == 0.8, "from the combat alpha to full and back")
Near(Value(st.arcs.up, "Duration") + Value(st.arcs.down, "Duration"), 0.25, "the brightening lasts a quarter second")

-- A proc surges inside the proc's own claim on the hub.
full:Stop()
AB.Slot(env, 1, { texture = 1, type = "spell", id = 100 })
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 100)
assert(K.Effects.Holder("hub") == K.Effects.PRIORITY.proc and full:IsPlaying() and st.surge:IsVisible(), "a proc surges while it holds the hub")
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 100)
env.RunTimers()

-- The great cooldown spent: a surge at the proc priority.
local orb = ns.SlabOrb.piece
assert(orb and orb.state == "ready", "Arcane Power is ready")
full:Stop()
env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == 12042, isOnGCD = false } end
env.C_Spell.GetSpellCooldownDuration = function(spell) return spell == 12042 and { start = env._now, finish = env._now + 180 } or { start = 0, finish = 0 } end
env.FireEvent("SPELL_UPDATE_COOLDOWN")
assert(orb.state == "spent" and full:IsPlaying() and K.Effects.Holder("hub") == K.Effects.PRIORITY.proc, "spending the great cooldown surges at the proc priority")
-- A stronger claim stops it, and a refused claim plays nothing.
local token = K.Effects.Claim("hub", K.Effects.PRIORITY.lowHealth)
assert(not full:IsPlaying() and not st.surge:IsShown(), "a stronger claim on the hub stops the surge")
assert(Energy.Surge() == false and not st.surge:IsShown(), "while something stronger holds the hub, a surge plays nothing")
K.Effects.Release("hub", token)
env.RunTimers()
env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
env.C_Spell.GetSpellCooldownDuration = function() return { start = 0, finish = 0 } end
env.FireEvent("SPELL_UPDATE_COOLDOWN")
env.RunTimers()
assert(orb.state == "ready" and not st.surge:IsShown(), "the cooldown coming back surges nothing")

-- Motion turned down during a surge stops it at once; a claim the energy took is freed, the proc's own claim is not.
assert(Energy.Surge() == true and full:IsPlaying() and K.Effects.Holder("hub") == K.Effects.PRIORITY.proc, "a Full surge plays on its own claim")
K.Options.Write("Medallions", "motion", "calm")
assert(not full:IsPlaying() and not st.surge:IsShown() and K.Effects.Holder("hub") == nil, "turning motion to Calm stops a Full surge and frees its claim")
K.Options.Write("Medallions", "motion", "full")
env.RunTimers()
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 100)
assert(full:IsPlaying() and K.Effects.Holder("hub") == K.Effects.PRIORITY.proc, "a proc surges again")
K.Options.Write("Medallions", "motion", "calm")
assert(not full:IsPlaying() and K.Effects.Holder("hub") == K.Effects.PRIORITY.proc, "turning motion to Calm stops a proc's surge but leaves the proc its claim")
env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 100)
env.RunTimers()

-- Calm: stills, a smaller surge, no brightening.
K.Options.Write("Medallions", "motion", "calm")
env.RunTimers()
Expect(st, "Calm in combat", 0.6, true, false, false)
assert(Energy.Surge() == true and st.surge.calm:IsPlaying() and not full:IsPlaying(), "at Calm a surge only grows and fades")
st.surge.calm:Stop()
kick:Stop()
Slab.Pulse()
assert(not kick:IsPlaying(), "at Calm a landed cast brightens nothing")
env.SetCombat(false)
env.RunTimers()
Expect(st, "Calm awake", 0.35, false, false, false)
Drawn(env, ns, "Calm awake")

-- Off: the same stills, no surge; turning motion Off stops a Calm surge at once and frees its claim.
assert(Energy.Surge() == true and st.surge.calm:IsPlaying(), "a Calm surge plays")
K.Options.Write("Medallions", "motion", "off")
assert(not st.surge.calm:IsPlaying() and not st.surge:IsShown() and K.Effects.Holder("hub") == nil, "turning motion Off stops a Calm surge and frees its claim")
env.RunTimers()
Expect(st, "Off awake", 0.35, false, false, false)
env.SetCombat(true)
assert(not st.surge:IsShown() and K.Effects.Holder("hub") == nil, "at Off combat starting surges nothing and claims nothing")
Expect(st, "Off in combat", 0.6, true, false, false)
assert(Energy.Surge() == false, "at Off a surge plays nothing")
env.SetCombat(false)
env.RunTimers()

-- Ambient hub effects off at Full: stilled as Calm, the surge the Calm one.
K.Options.Write("Medallions", "motion", "full")
K.Options.Write("Medallions", "ambient", false)
env.RunTimers()
Expect(st, "Full with Ambient off, awake", 0.35, false, false, false)
env.SetCombat(true)
assert(st.surge.calm:IsPlaying() and not full:IsPlaying(), "with Ambient off combat starting plays the Calm surge")
env.RunTimers()
Expect(st, "Full with Ambient off, in combat", 0.6, true, false, false)
env.SetCombat(false)
K.Options.Write("Medallions", "ambient", true)
env.RunTimers()
Expect(st, "Full awake again", 0.35, false, false, true)
Clean(env, K)

-- Its own rule: In combat hides it out of combat and shows it in combat.
K.Options.Write("Crest", "show.crestEnergy", "combat")
env.RunTimers()
assert(not st.shown and Quiet(st), "out of combat its In combat rule hides it")
env.SetCombat(true)
assert(st.surge:IsVisible() and full:IsPlaying() and K.Effects.Holder("hub") == K.Effects.PRIORITY.combat,
	"its In combat rule shows it as combat starts, and that start surges at the combat priority")
env.RunTimers()
Expect(st, "its In combat rule in combat", 0.8, true, true, true)
env.SetCombat(false)
env.RunTimers()
assert(not st.shown and Quiet(st), "leaving combat its In combat rule hides it again")
K.Options.Write("Crest", "show.crestEnergy", "never")
env.RunTimers()
env.SetCombat(true)
assert(not st.shown and Quiet(st) and K.Effects.Holder("hub") == nil, "set to Never, combat starting surges nothing")
env.RunTimers()
env.SetCombat(false)
K.Options.Write("Crest", "show.crestEnergy", "always")
env.RunTimers()

-- Nothing plays while the crest is hidden: Show the crest Off, Frames, a Free crest's element hidden. Hiding it during a
-- surge frees the surge's claim at once.
assert(Energy.Surge() == true and K.Effects.Holder("hub") == K.Effects.PRIORITY.proc, "a surge holds the hub")
K.Options.Write("Crest", "look", "off")
assert(K.Effects.Holder("hub") == nil, "hiding the crest during a surge frees its claim")
env.RunTimers()
assert(not st.shown and Quiet(st), "with the crest off nothing of the energy shows or plays")
assert(Energy.Surge() == false and Energy.Kick() == false and not st.surge:IsShown(), "with the crest off a surge or a cast plays nothing")
K.Options.Write("Crest", "look", "minimal")
env.RunTimers()
Expect(st, "the crest back at Minimal", 0.35, false, false, true)
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(not st.shown and Quiet(st), "under Frames nothing of the energy shows or plays")
assert(not Rows(K)["show.crestEnergy"].showWhen(), "under Frames its rule hides")
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
Expect(st, "back under Medallions", 0.35, false, false, true)
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
Expect(st, "on a Free crest", 0.35, false, false, true)
K.Layout.Set("actionbars.crest", "shown", "never")
env.RunTimers()
assert(st.mode == "hidden" and Quiet(st), "on a hidden Free crest nothing of the energy shows or plays")
assert(Energy.Surge() == false, "on a hidden Free crest a surge plays nothing")
env.SetCombat(true)
env.RunTimers()
assert(Quiet(st), "combat on a hidden Free crest plays nothing")
env.SetCombat(false)
K.Layout.Set("actionbars.crest", "shown", "always")
env.RunTimers()
Expect(st, "the Free crest shown again", 0.35, false, false, true)
Drawn(env, ns, "the Free crest shown again")

-- A split cooldown row clamps the quad inside its centre gap, in root units, whatever the hub's scale.
K.Store.Module("Cooldowns").essential = { centreGap = 200 }
K.Options.Write("ActionBars", "crestEnergy", false)
K.Options.Write("ActionBars", "crestEnergy", true)
env.RunTimers()
local unit = hub:GetEffectiveScale() / K.Scale.Root():GetEffectiveScale()
assert(unit < 1, "the Minimal crest's hub is scaled down, got " .. unit)
Near(st.arcs:GetWidth() * unit, math.min(335 * unit, 200), "a 200 gap at Minimal holds the quad to " .. math.min(335, 200 / unit) .. " hub units", 1)
K.Options.Write("Crest", "look", "full")
env.RunTimers()
unit = hub:GetEffectiveScale() / K.Scale.Root():GetEffectiveScale()
Near(st.arcs:GetWidth() * unit, 200, "at the Full look the quad spans the 200 gap", 1)
for _, t in ipairs({ st.flow, st.surge }) do Near(t:GetWidth(), st.arcs:GetWidth(), "every energy texture takes the clamped quad") end
K.Store.Module("Cooldowns").essential = nil
K.Options.Write("Crest", "look", "minimal")
env.RunTimers()
Near(st.arcs:GetWidth() / hub:GetWidth(), 335 / 150, "with no split row the quad is 335 hub units again", 0.02)

-- No OnUpdate runs for it, and its updates and the trackers' fan-out allocate nothing.
env.SetTarget(true)
env.RunTimers()
for frame in pairs(Updating(env)) do assert(before[frame], "the energy drives nothing from OnUpdate") end
env.SetQuiet(true)
Energy.Update()
Energy.Relisten()
collectgarbage("collect")
collectgarbage("stop")
local was = collectgarbage("count")
for _ = 1, 200 do
	Energy.Update()
	Energy.Relisten()
end
local grown = collectgarbage("count") - was
collectgarbage("restart")
env.SetQuiet(false)
assert(grown == 0, string.format("two hundred updates allocate nothing, grew %.3f KB", grown))
Clean(env, K)

-- Bar 2 off: the crest still shows, but the two-bar slab refresh returns early, so the switch itself must reach the
-- energy, both ways.
do
	local e, k, n = R.New("MAGE", { known = ARCANE, saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { bar2 = { enabled = false } } } } } })
	local s = n.SlabEnergy.state
	assert(n.bars.bar2 == nil and n.Slab.hub and n.Slab.hub:IsVisible(), "with bar 2 off the crest shows")
	k.Options.Write("Crest", "show.crestEnergy", "always")
	e.RunTimers()
	assert(s.shown and s.arcs and s.arcs:IsVisible(), "with bar 2 off, Always builds the energy and shows it")
	k.Options.Write("Crest", "show.crestEnergy", "never")
	e.RunTimers()
	assert(not s.shown and Quiet(s), "with bar 2 off, Never hides the energy and stops it")
	Clean(e, k)
end

-- The tree picks the character and the tint.
for _, case in ipairs({
	{ class = "MAGE", tree = 2, name = "Embers", color = "schoolFire" },
	{ class = "MAGE", tree = 3, name = "Sparks", color = "schoolFrost" },
	{ class = "HUNTER", tree = 1, name = "Wisps", color = "schoolNature" },
	{ class = "PRIEST", tree = 2, name = "Rays", color = "schoolHoly" },
	{ class = "WARLOCK", tree = 1, name = "Wisps", color = "schoolShadow" },
}) do
	local label = case.class .. " tree " .. case.tree
	local e, k, n = R.New(case.class, { tree = case.tree, saved = SAVED })
	local s = n.SlabEnergy.state
	assert(s.shown and s.name == case.name and s.color == case.color, label .. ": " .. case.name .. " in " .. case.color .. ", got " .. tostring(s.name) .. " in " .. tostring(s.color))
	assert(File(s.flow) == tostring((k.Tokens.Texture("crestEnergy" .. case.name))), label .. ": the flow is its sheet")
	local r, g, b = s.arcs:GetVertexColor()
	local er, eg, eb = k.Tokens.Color(case.color)
	Near(r + g + b, er + eg + eb, label .. ": the arcs take the tree's colour")
	Drawn(e, n, label .. " from a saved-on load")
	Clean(e, k)
end

-- First show: built while the crest stands hidden on a Free element, every texture anchored while invisible; combat shows
-- it and the flow first shows then. Combat starting reaches the energy before the element's rule shows the crest, so that
-- start surges nothing; the first surge comes after.
do
	local label = "built on a hidden Free crest"
	local e, k, n = R.New("MAGE", { known = ARCANE })
	k.Options.Write("Crest", "placement", "free")
	k.Layout.Set("actionbars.crest", "shown", "combat")
	e.RunTimers()
	k.Options.Write("ActionBars", "crestEnergy", true)
	e.RunTimers()
	local s = n.SlabEnergy.state
	assert(s.flow and not n.Slab.hub:IsVisible() and Quiet(s), label .. ": built and quiet while the crest is hidden")
	e.SetCombat(true)
	assert(s.flow:IsVisible() and s.arcs:IsVisible(), label .. ": combat shows the flow and the arcs")
	assert(not s.surge:IsShown(), label .. ": combat reached the energy while the crest was still hidden, so it surged nothing")
	Drawn(e, n, label .. ", shown by combat")
	e.RunTimers()
	assert(n.SlabEnergy.Surge() == true, label .. ": a surge plays")
	Drawn(e, n, label .. ", its next surge")
	assert(#e._blocked == 0, label .. ": shown in combat it makes no protected call")
	e.SetCombat(false)
	e.RunTimers()
	Clean(e, k)
end

-- A /reload in combat with the energy saved on: the crest waits for combat to end, then the energy first shows with it.
do
	local label = "WARRIOR after a /reload in combat"
	local e, k, n = AB.New({ class = "WARRIOR", combatAtLogin = true, saved = SAVED, setup = function(x)
		x.C_Secrets = { ShouldAurasBeSecret = function() return false end }
	end })
	AB.Enable(e, k)
	e.RunTimers()
	assert(n.SlabEnergy.state.flow == nil, label .. ": the energy waits with the crest")
	e.SetCombat(false)
	e.RunTimers()
	local s = n.SlabEnergy.state
	assert(s.shown and s.arcs:IsVisible() and s.name == "Embers", label .. ": the energy shows once combat ends, in Embers")
	Drawn(e, n, label .. ", after combat")
	e.SetCombat(true)
	assert(s.flow:IsVisible(), label .. ": the next fight shows the flow")
	Drawn(e, n, label .. ", in the next fight")
	assert(#e._errors == 0 and k.ErrorCount() == 0, AB.Errors(e))
end

print("test-actionbars-crest-energy: ok")
