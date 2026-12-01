-- popoff_draw.lua: Check(classes) boots the saved suite once per class, lights every one of the class's signature pop-offs at once
-- (KstyleUI_ActionBars/SlabPopoffs.lua; the priest's on the priest, target, focus and a group member, once in a party and once in a raid)
-- and counts every shown region at each sampled frame, a 60th of a second apart: 40 frames of the rise, 2 with the auras running, 4 in
-- each of the ring's amber and red warnings and 40 of the fold, against the crest plan's 1,732 ceiling. The druid's limit is its
-- measured peak, 1,780, with five readable combo points gained as its pop-offs rise, because before any pop-off lights a cat's crest,
-- its crest rail included, draws 65 to 97 more regions than the priest's, shaman's or warlock's, and 4 more since Innervate's and
-- Nature's Swiftness's own crest sigils burn as auras: each lit sigil shows a moving and a still copy over its black figure in place
-- of one flat drawing (test-actionbars-crest-healers). The crest is kept awake, as it is in combat or with a target, so the auras' ends
-- fold at Full; the count is the literal one, the awake crest's own art included. The auras reach the late warnings the way the client delivers them, a
-- UNIT_AURA per unit read back through C_UnitAuras, and each warning's amber and red swipes are checked drawing at their samples. Once
-- the auras and folds are gone the count is back where it was before they lit, so nothing a pop-off showed stays drawn.
-- A rogue and a cat also gain, hold and spend their combo points through those phases, one point and all five, readable and secret,
-- and turn them from one to the other; a second run gains five secret points as the pop-offs rise, holds them through both warnings
-- and spends them, still secret, as the pop-offs fold. Each change is sampled for at least 20 frames, a third of a second, longer than
-- every fade it starts but the maximum's glint, and the crown and jewels are checked drawing five at the readable and the secret
-- maximum. Every class reads 0 combo points from login out of a most of 5, as the game gives a rogue or a cat.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")
local Late = dofile("Tools/regression/popoff_warnings.lua")
local Pose = dofile("Tools/regression/anim_pose.lua")

-- SECRET is the measured peak of a change from or to a secret count and of its fades. Lua cannot tell which crown pieces and jewels
-- such a change moved, so each one shows every moving layer not known to be empty and the engine's fills decide what draws; each lit
-- piece's aura also shows its bar and first frame in place of one texture. That is 31 regions past the readable peak of 1,727 for
-- the rogue (one of them the crest's combat-entry wave, drawn at no alpha while it rests) and 1,780 for the cat, with the auras
-- running; the second run's secret gain as the pop-offs rise, whose spent side Lua reads as 0, and its secret spend as they fold
-- peak under it. A change Lua reads both sides of shows the moving layers only of the pieces and jewels it lit or spent, and hides
-- any moving layer whose own value it leaves empty, so readable gains, holds and spends stay under LIMIT or CEILING.
local Draw = { CEILING = 1732, LIMIT = { DRUID = 1780 }, SECRET = { ROGUE = 1758, DRUID = 1811 } }
local LENGTH = 30
-- Enum.PowerType.ComboPoints; the stubs carry no Enum, so the addon falls back to the same number.
local COMBO_POWER = 4
local GROUP = { party = "party2", raid = "raid23" }

-- The stubs never end an animation group by themselves; Frame ends each one once its pass (anim_pose.lua's length, read when it
-- starts) has run, and runs its OnFinished, as the client does, so a layer that hides when its fade ends stops counting then.
local started, ends, clock = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }), 0
local function Ended(group)
	if started[group] ~= group._playedAt then
		local _, _, length = Pose.Passes(group)
		started[group], ends[group] = group._playedAt, group._playedAt + length
	end
	return clock >= ends[group]
end

local function Frame(env)
	env._now = env._now + 1 / 60
	local busy = false
	for _, f in ipairs(env._frames) do
		local update = f._scripts.OnUpdate
		if update and f:IsVisible() then
			busy = true
			update(f, 1 / 60)
		end
	end
	env.RunTimers()
	clock = env._now
	W.FinishGroups(env, Ended)
	return busy
end

local function Settle(env)
	for _ = 1, 600 do
		if not (Frame(env) or W.FinishGroups(env)) then return end
	end
end

local function Count(env)
	local n = 0
	for _, f in ipairs(env._frames) do
		for _, r in ipairs(f:IsVisible() and f._regions or {}) do
			if r._shown ~= false and r._type ~= "MaskTexture" then n = n + 1 end
		end
	end
	return n
end

local function Run(class, group, veil)
	local label = class .. (group and " in a " .. group or "") .. (veil and " with secret combo points from rise to fold" or "")
	local points = 0
	local function Class(e)
		e.UnitClass = function(unit) if unit == "player" then return class, class, 1 end end
		e.GetComboPoints = function() return points end
		local most = e.UnitPowerMax
		e.UnitPowerMax = function(unit, power)
			if power == COMBO_POWER then return 5 end
			return most(unit, power)
		end
	end
	local first, K0 = Suite.New(nil, 1920, 1080, Class)
	assert(K0.Setup.Apply(K0.Setup.NewChoice()), label .. ": Setup.Apply refused the choice")
	first.RunTimers()
	first.FireEvent("PLAYER_LOGOUT")
	local env, K = Suite.New(first.KstyleUIDB, 1920, 1080, Class)
	env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	env.RunTimers()
	Settle(env)
	Slots.Install(env)
	local ns = env._addons.KstyleUI_ActionBars
	local rows
	for _, entry in ipairs(ns.SlabPopoffs.CLASSES) do
		if entry[1] == class then rows = entry[2] end
	end
	local known, auras, timed = {}, {}, 0
	local function Give(unit, aura)
		auras[unit] = auras[unit] or {}
		aura.start, aura.duration = env._now, aura.duration or LENGTH
		table.insert(auras[unit], aura)
	end
	local member = group and GROUP[group]
	for _, row in ipairs(rows) do
		for _, id in ipairs(row.known or row.spells) do known[id] = true end
		Give(row.unit or "player", { id = row.spells[1], duration = row.art == "Veil" and 0 or nil })
		for _, unit in ipairs(row.allies and { "target", "focus", member } or {}) do
			Give(unit, { id = row.spells[1], mine = true })
		end
	end
	local exists, here = env.UnitExists, { focus = true }
	if member then
		here[member] = true
		env.IsInGroup = function() return true end
		env.IsInRaid = function() return group == "raid" end
		env.UnitIsUnit = function(a, b) return a == b end
	end
	env.UnitExists = function(unit) return here[unit] or exists(unit) end
	env.GetTime = env.GetTime or function() return env._now end
	Slots.Readings(env)
	env.C_SpellBook = env.C_SpellBook or {}
	local before = env.C_SpellBook.IsSpellKnown or function() return false end
	env.C_SpellBook.IsSpellKnown = function(id, bank) return known[id] == true or before(id, bank) end
	env.FireEvent("SPELLS_CHANGED")
	env.FireEvent("GROUP_ROSTER_UPDATE")
	-- A resting crest does not fold; turning Calm crest at rest off keeps it awake, as combat or a target would, so the auras' ends fold at Full.
	K.Store.Module("Medallions").restingCrest = false
	env.FireEvent("PLAYER_TARGET_CHANGED")
	Settle(env)
	local held = Draw.LIMIT[class] or Draw.CEILING
	local limit, veiled = held, false
	local base, start = Count(env), env._now
	local peak, secret, moments = base, 0, {}
	local function Check(what)
		local n = Count(env)
		assert(n <= limit, string.format("%s: %d shown regions %s, limit %d; a pop-off draws its art only while its aura or its fold shows", label, n, what, limit))
		if veiled then
			secret = math.max(secret, n)
		else
			peak = math.max(peak, n)
		end
	end
	-- The state as it stands is counted before the first frame, so the frame an aura arrives or ends on is counted too.
	local function Sample(what, frames)
		Check(what)
		for _ = 1, frames do
			Frame(env)
			Check(what)
		end
		moments[#moments + 1] = what
	end
	for unit, list in pairs(auras) do
		Slots.Deliver(env, unit, list)
		Check("as the auras arrive")
		for _, a in ipairs(list) do
			timed = timed + (not a.harmful and a.duration > 0 and 1 or 0)
		end
	end
	-- A rogue's or cat's crown (Core/Widgets/ClassPip.lua) and jewels (KstyleUI_ActionBars/SlabJewels.lua) change through the
	-- pop-offs' phases. Each change is held to the limit for what Lua can read of it: one from or to a secret count replays every
	-- piece, so it and its fades are held to SECRET; a change both sides of which Lua reads, to the crest's LIMIT or CEILING.
	local combo = Draw.SECRET[class] ~= nil
	local function Points(value, hidden)
		points = value
		limit, veiled = hidden and Draw.SECRET[class] or held, hidden
		env.FireEvent("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
	end
	-- Five(readable): the crown's five pieces, the five jewels and the full ring draw the count five, each piece burning its aura, so
	-- a crown or jewel row that drew nothing could not pass the limit.
	local function Five(readable)
		local crown, jewels = ns.SlabCrown.state.pips, ns.SlabJewels.state
		local what = readable and "readable" or "secret"
		assert(#crown == 5 and jewels.count == 5, label .. ": the crest shows a crown and jewels for five combo points")
		for i = 1, 5 do
			for _, bar in ipairs({ crown[i].blade, jewels.jewels[i].gem, jewels.ring.now.glyphs }) do
				local value = bar:GetValue()
				local five = readable and value == 5 or not readable and env.issecretvalue(value) and env.Reveal(value) == 5
				assert(bar:IsVisible() and five, string.format("%s: crown piece, jewel and ring %d draw five %s combo points", label, i, what))
			end
			local aura = crown[i].aura
			assert((readable and aura.lit or aura.bars[1]):IsVisible(), string.format("%s: crown piece %d burns its aura at five %s combo points", label, i, what))
		end
	end
	local word = veil and "secret" or "readable"
	if combo then
		Points(veil and env.Secret(5) or 5, veil)
	end
	Sample(combo and "as the pop-offs rise and five " .. word .. " combo points are gained" or "as the pop-offs rise", 40)
	local lit = 0
	for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
		if p.spec.key == "crestPopoffs" and p:IsShown() and p.lits[1]:IsShown() then
			lit = lit + 1
			for _, l in ipairs(member and p.spec.allies and p.lits or {}) do
				if l.container._unit == member then
					assert(l:IsVisible(), label .. ": Power Infusion on " .. member .. ", not selected, lights")
					member = nil
				end
			end
		end
	end
	assert(lit == #rows, string.format("%s: every pop-off lights at once (%d of %d)", label, lit, #rows))
	assert(member == nil, label .. ": the pop-off shown watches " .. tostring(member))
	if combo then
		Five(not veil)
	end
	Sample("with the auras running", 2)
	if combo and not veil then
		Points(4, false)
		Sample("as one readable combo point is spent", 20)
		Points(5, false)
		Sample("as the fifth is gained back", 20)
		Points(0, false)
		Sample("as five readable combo points are spent", 20)
		Points(5, false)
		Sample("as five readable combo points are gained again", 20)
		Points(env.Secret(5), true)
		Sample("as the five turn secret", 20)
		Five(false)
		Points(env.Secret(0), true)
		Sample("as five secret combo points are spent", 20)
		Points(env.Secret(5), true)
		Sample("as five secret combo points are gained", 20)
	end
	local function Phase(what, amber, red)
		local n = 0
		for key, w in pairs(Late.Read(env, ns)) do
			assert((w[1] > 0) == amber and (w[2] > 0) == red, string.format("%s: %s's ring is %s amber and %s red %s", label, key, w[1] > 0 and "" or "not", w[2] > 0 and "" or "not", what))
			n = n + 1
		end
		assert(n == timed, string.format("%s: %d of %d timed auras arm a late warning %s", label, n, timed, what))
	end
	Phase("while the aura is young", false, false)
	env._now = start + LENGTH * 0.8 + 0.5
	Sample(combo and "in the ring's amber warning with five secret combo points held" or "in the ring's amber warning", 4)
	Phase("in its last fifth", true, false)
	if combo and not veil then
		Points(5, true)
		Sample("as the five turn readable", 20)
		limit, veiled = held, false
	end
	env._now = start + LENGTH * 11 / 12 + 0.5
	Sample(combo and "in the ring's red warning with five " .. word .. " combo points held" or "in the ring's red warning", 4)
	Phase("in its last twelfth", false, true)
	if combo then
		Points(veil and env.Secret(0) or 0, veil)
	end
	for unit in pairs(auras) do
		Slots.Deliver(env, unit, nil)
		Check("as the auras end")
	end
	Frame(env)
	local folding = 0
	for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
		if p.spec.key == "crestPopoffs" and p.fold and p.fold.play:IsPlaying() then folding = folding + 1 end
	end
	assert(folding == #rows, string.format("%s: every pop-off folds as its aura ends (%d of %d)", label, folding, #rows))
	Sample(combo and "as the pop-offs fold and five " .. word .. " combo points are spent" or "as the pop-offs fold", 40)
	-- A secret 0 keeps each crown piece's aura bar and the rising heat's steps (SlabHeat.lua) shown for the engine to empty; the count
	-- before the pop-offs lit read a readable 0, so the run ends on one.
	if combo and veil then
		Points(0, true)
	end
	Settle(env)
	local after = Count(env)
	assert(after == base, string.format("%s: %d shown regions once the auras and folds are gone, %d before they lit; what a pop-off showed stays drawn", label, after, base))
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	local hidden = Draw.SECRET[class] and string.format(" while Lua reads its combo points, %d while they are secret (limit %d)", secret, Draw.SECRET[class]) or ""
	print(string.format("pop-off draw ok: %s peaks at %d shown regions (limit %d)%s, %d before the pop-offs lit and after they folded, %d late warnings through amber and red, sampled %s", label, peak, held, hidden, base, timed, table.concat(moments, ", ")))
end

function Draw.Check(classes)
	for _, class in ipairs(classes) do
		if class == "PRIEST" then
			Run(class, "party")
			Run(class, "raid")
		else
			Run(class)
			if Draw.SECRET[class] then
				Run(class, nil, true)
			end
		end
	end
end

return Draw
