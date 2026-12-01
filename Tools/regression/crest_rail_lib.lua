-- crest_rail_lib.lua: the kit the crest rail tests share (test-actionbars-crest-rail.lua for the hunter's rail and what every class's rail shares, test-actionbars-crest-rail-casters.lua, -melee and -healers for the other classes), on ranged_env.lua's stub game: New builds a class with its crest centrepiece switched off, Rail finds the rail, Keys and Spares list the seats on its main and second rail, Motion sets the motion level, Awake gives the player a target, Cooling and Cooled start and end a spell's cooldown, Cast presses a spell, Burning and Still say whether a seat's aura loops or holds still, Auras sets the player's buffs, Sockets lists the crest's own trinket sockets that show by slot, Ending plays an aura's last seconds and counts the seat's flickers, and Placed lists the sigils the cooldown rim still draws.
local R = dofile("Tools/regression/ranged_env.lua")
local Slots, Seated = R.Slots, R.Seated

-- A mage's power orb, a hunter's bow, a rogue's vial, a warrior's shield, a paladin's hammer, a warlock's soul shard, a
-- shaman's totem, a druid's antlers and a priest's halo hold the tree's great cooldown and the rail leaves it out
-- (test-actionbars-crest-orb.lua, test-actionbars-crest-shard.lua, test-actionbars-crest-totem.lua,
-- test-actionbars-crest-antler.lua and test-actionbars-crest-halo.lua own that), so the crest rail tests' rails for those
-- classes run with the orb switched off and keep every cooldown on the rail. opts.sigils switches Spell icons on the rail
-- off, for the tests that own the sigils and sheets the rail draws while it is off.
local function New(class, opts)
	if opts and opts.sigils then
		local before = opts.before
		opts.before = function(env, K, ns)
			K.Options.Write("ActionBars", "crestRailIcons", false)
			if before then before(env, K, ns) end
		end
	end
	if class == "MAGE" or class == "HUNTER" or class == "ROGUE" or class == "WARRIOR" or class == "PALADIN" or class == "WARLOCK"
		or class == "SHAMAN" or class == "DRUID" or class == "PRIEST" then
		opts = opts or {}
		local before = opts.before
		opts.before = function(env, K, ns)
			K.Options.Write("ActionBars", "crestOrb", false)
			if before then before(env, K, ns) end
		end
	end
	return R.New(class, opts)
end

local function Rail(ns)
	return Seated(ns, "crestRail")
end

local function Keys(rail)
	local keys = {}
	for i, seat in ipairs(rail.order) do keys[i] = seat.key end
	return table.concat(keys, ",")
end

local function Spares(rail)
	local keys = {}
	for i, seat in ipairs(rail.spare) do keys[i] = seat.key end
	return table.concat(keys, ",")
end

local function Motion(env, K, level)
	K.Options.Write("Medallions", "motion", level)
	env.RunTimers()
end

local function Awake(env)
	env.SetTarget(true)
	env.RunTimers()
end

local function Cooling(env, id, on)
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = on and spell == id, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end

-- The engine ends the sweep's own timer, then the cooldown event arrives with the spell no longer cooling.
local function Cooled(env, seat)
	env.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
	seat.sweep:GetScript("OnCooldownDone")(seat.sweep)
	local cue = seat.relight:IsPlaying()
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	return cue
end

local function Cast(env, id)
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-" .. id, id)
end

local function Burning(seat)
	return seat.aura.moving:GetAlpha() == 1 and seat.aura.still:GetAlpha() == 0 and seat.aura.loop:IsPlaying()
end

local function Still(seat)
	return seat.aura.still:GetAlpha() == 1 and seat.aura.moving:GetAlpha() == 0 and not seat.aura.loop:IsPlaying()
end

local function Auras(env, list)
	local auras = {}
	for i, each in ipairs(list) do auras[i] = { id = each[1], auraInstanceID = i, start = env._now, duration = each[2] } end
	Slots.Set(env, "player", #auras > 0 and auras or nil)
end

local function Sockets(ns)
	local form, shown = ns.SlabTrackers.state.form, {}
	for i, row in ipairs(ns.SlabTrackers.CLASSES[ns.class]) do
		local p = row.key == "crestTrinkets" and form and form.pieces[i .. ":1"]
		if p and p:IsShown() then shown[#shown + 1] = row.slot end
	end
	return table.concat(shown, ",")
end

local function Ending(env, ns, seat, unit, id)
	env.C_UnitAuras = env.C_UnitAuras or {}
	env.C_UnitAuras.GetUnitAuraBySpellID = function(u, spell) return u == unit and spell == id and env._ending or nil end
	env._ending = { auraInstanceID = 1, expirationTime = env._now + 3, duration = 15, sourceUnit = "player" }
	env.FireEvent("UNIT_AURA", unit)
	local flickers = 0
	for _, e in ipairs(ns.SlabRings.state.watched) do
		flickers = flickers + ((e.piece == seat.lift or e.piece == seat) and e.flicker and e.flicker:IsPlaying() and 1 or 0)
	end
	env._ending = nil
	return flickers
end

local function Placed(ns)
	local row, placed = Seated(ns, "crestCooldowns"), {}
	for _, b in ipairs(row and row.sigils or {}) do
		if b.at then placed[#placed + 1] = b.family.sigil end
	end
	return table.concat(placed, ",")
end

return {
	R = R, New = New, Rail = Rail, Keys = Keys, Spares = Spares, Motion = Motion, Awake = Awake, Cooling = Cooling, Cooled = Cooled,
	Cast = Cast, Burning = Burning, Still = Still, Auras = Auras, Sockets = Sockets, Ending = Ending, Placed = Placed,
}
