-- test-actionbars-crest-rail-casters.lua: the mage's and warlock's crest rails (KstyleUI_ActionBars/SlabRail.lua), per tree from the Forever guides read for the crest plan (KSTY-97): each tree's long cooldowns, its rotation cooldowns in any free seat and then the class's other long cooldowns, those beyond the seats as round medals on the second rail; seven states on a main seat at Full, Calm and Off; a racial's published aura on the second rail, burning white; Soulstone's and Ritual of Doom's medals; a cooldown the game hides mid-fight; a second-rail medal rising to the crown along its lane on the arc and the low row; every mage and warlock medal burning its own sigil's sheet, Death Coil's states at Full, Calm and Off, an unlearned medal's sheet never loaded and the round-icon stand-in; the seats a player picks in the settings list; and the second rail standing clear of the main rail and the crown. test-actionbars-crest-rail.lua holds the hunter's rail and what every class's rail shares.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R
local Seated, Updating, Clean = R.Seated, R.Updating, R.Clean
local New, Rail, Keys, Spares, Motion, Awake, Cooling, Cooled, Cast = L.New, L.Rail, L.Keys, L.Spares, L.Motion, L.Awake, L.Cooling, L.Cooled, L.Cast
local Burning, Still, Auras, Ending = L.Burning, L.Still, L.Auras, L.Ending
local Pose = dofile("Tools/regression/anim_pose.lua")

-- The mage's and warlock's rails, per tree from the Forever guides read for the crest plan (KSTY-97): the tree's long cooldowns,
-- its rotation cooldowns in any free seat, then the class's other long cooldowns; a long cooldown beyond the four seats stands as a
-- round medal on the second rail.
local MAGE = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }
local WARLOCK = { 603, 18288, 6789, 18708, 6353, 1122, 17877 }
for _, case in ipairs({
	{ "MAGE", MAGE, 1, "power,presence,evocation,blast", "combustion,block,snap,blastWave" },
	{ "MAGE", MAGE, 2, "combustion,block,evocation,cone", "power,presence,snap,blastWave,blast" },
	{ "MAGE", MAGE, 3, "block,evocation,snap,barrier", "power,presence,combustion,blastWave,blast" },
	{ "WARLOCK", WARLOCK, 1, "coil,inferno,amplify,domination", "soulfire" },
	{ "WARLOCK", WARLOCK, 2, "coil,inferno,domination,soulfire", "amplify" },
	{ "WARLOCK", WARLOCK, 3, "coil,inferno,amplify,domination", "soulfire" },
	{ "WARLOCK", { 603, 18288, 6789, 6353, 1122, 17877 }, 1, "coil,inferno,amplify,soulfire", "" },
	{ "WARLOCK", { 603, 18288, 6789, 18708, 6353, 1122, 17877, 20757, 18540 }, 2, "coil,inferno,domination,soulfire", "amplify,soulstone,ritual" },
	{ "WARLOCK", { 603, 18288, 6789, 1122, 17877, 20757, 18540 }, 1, "coil,inferno,amplify", "soulstone,ritual" },
	{ "WARLOCK", { 603, 18288, 6789, 18708, 6353, 1122, 17877, 20757, 18540 }, 3, "coil,inferno,amplify,domination", "soulfire,soulstone,ritual" },
}) do
	local env, K, ns = New(case[1], { known = case[2], tree = case[3], trinket = true })
	local rail = assert(Rail(ns), case[1] .. ": a caster who knows a rail ability sees the rail")
	local at = case[1] .. " tree " .. case[3]
	assert(Keys(rail) == case[4] .. ",trinket", at .. ": the tree's seats, then the trinket: " .. Keys(rail))
	assert(Spares(rail) == case[5], at .. ": the other long cooldowns stand on the second rail: " .. Spares(rail))
	for _, seat in ipairs(rail.spare) do
		assert(seat.small and seat.size < rail.order[1].size, at .. ": a second-rail medal is smaller than a seat")
	end
	Clean(env, K)
end

do
	local env, K, ns = New("MAGE", { known = { 12042, 11958, 116 }, tree = 1, trinket = true })
	local rail = Rail(ns)
	assert(Keys(rail) == "power,block,trinket" and Spares(rail) == "", "a mage with only Arcane Power and Ice Block seats both, Ice Block in the free seat")
	local _, _, _, first = rail.order[1]:GetPoint(1)
	local _, _, _, trinket = rail.order[3]:GetPoint(1)
	assert(trinket - first == 124, "the trinket keeps the fifth place, four seats (31 units each) right of the first: " .. (trinket - first))
	local row = Seated(ns, "crestCooldowns")
	for _, b in ipairs(row and row.sigils or {}) do
		assert(not (b.at and (b.family.sigil == "Arcane" or b.family.sigil == "Crystal")), "the railed cooldowns leave the cooldown row")
	end
	Clean(env, K)
end

-- Seven states on a main seat of the mage's and the warlock's rails, at Full, Calm and Off, on seats that burn the aura their
-- sigil publishes: ready, pressed, active, about to end, ended, cooling and ready again.
for _, case in ipairs({ { "MAGE", { 12042, 12043, 11958 }, 1, "power", 12042 }, { "WARLOCK", { 603, 18288, 6789, 1122 }, 1, "amplify", 18288 } }) do
	for _, level in ipairs({ "full", "calm", "off" }) do
		local env, K, ns = New(case[1], { known = case[2], tree = case[3] })
		Awake(env)
		if level ~= "full" then Motion(env, K, level) end
		local seat, id, full, off = Rail(ns).made[case[4]], case[5], level == "full", level == "off"
		local at = case[1] .. " " .. case[4] .. " at " .. level
		assert(seat.aura.loop and seat.lit:GetAlpha() == 1 and seat.aura.loop:IsPlaying() == full and seat.aura.still:GetAlpha() == (full and 0 or 1)
			and seat.breath:IsPlaying() == full, at .. ": ready, lit, burning its sigil's aura and breathing only at Full, its still frame at Calm and Off")
		Cast(env, id)
		assert(seat.dip:IsPlaying() == full and seat.rise:IsPlaying() == full and (not full or seat.bursting:IsPlaying() and seat.gate:GetAlpha() == 1),
			at .. ": pressed, a dip, burst and rise to the crown only at Full")
		Auras(env, { { id, 15 } })
		assert(seat.crowned:IsShown() and seat.gate:GetAlpha() == (off and 0 or 1), at .. ": active, the crown shows the buff's own slot, hidden at Off")
		Cooling(env, id, true)
		assert(seat.lit:GetAlpha() == 0 and seat.cold:GetAlpha() == 1 and not seat.breath:IsPlaying(), at .. ": cooling, the seat goes steel under its steel mark")
		env._now = env._now + 12
		local flickers = Ending(env, ns, seat, "player", id)
		assert((flickers > 0) == full, at .. ": about to end, the last fifth flickers only at Full, where flares are allowed (" .. flickers .. ")")
		Auras(env, {})
		assert(seat.home:IsPlaying() == full, at .. ": ended, the crowned medal folds home only at Full")
		env._now = env._now + 180
		Cooled(env, seat)
		assert(seat.lit:GetAlpha() == 1 and seat.cold:GetAlpha() == 0 and seat.relight:IsPlaying() == not off and seat.flare[1]:IsPlaying() == full,
			at .. ": ready again, relit, with a flare at Full and a relight in place at Calm")
		Clean(env, K)
	end
end

-- A racial whose sigil already has a published aura (Blood Fury's axe) burns that sheet on the second rail when the rail has
-- no aura of its own for it: the sheet spans 1.25 times its sigil and loops at its own 1.44 s. The ranged rails keep their shared
-- sheets white (the light they were baked in): only the armory crest's rails ask for the tint.
do
	local env, K, ns = New("MAGE", { sigils = true, known = { 12042, 20572 }, tree = 1 })
	Awake(env)
	local fury = Rail(ns).spare[1]
	assert(fury and fury.key == "bloodFury", "Blood Fury stands on the second rail")
	assert(R.Tint(fury.aura.moving, K, "white"), "a mage's Blood Fury burns its axe in white")
	assert(fury.aura.loop, "Blood Fury's medal has an aura to burn")
	local file = fury.aura.moving._state.Texture[1]
	assert(file:find("Auras\\Sigils\\Axe.png", 1, true) and fury.aura.loop:IsPlaying(), "ready at Full: Blood Fury burns its axe aura")
	assert(fury.aura.loop._anims[1]:GetDuration() == 1.44, "the axe sheet loops at its own 1.44 s")
	local still
	for _, region in ipairs(fury._regions) do
		local texture = region._state and region._state.Texture
		if texture and texture[1]:find("Textures\\Sigils\\Axe.png", 1, true) then still = region end
	end
	local w, mark = fury.aura.moving:GetWidth(), still:GetWidth()
	assert(math.abs(w - mark * 1.25) <= 2, "the sheet spans 1.25 times the sigil (" .. w .. " against " .. mark .. ")")
	Clean(env, K)
end

-- Soulstone's 30-minute cooldown belongs to the stone, not to Create Soulstone: its medal on the second rail counts the cooldown
-- every soulstone shares (Minor to Major), a use of the stone (20765) presses it and conjuring one (20757) does not, the global
-- cooldown alone does not turn it steel, and a cooldown the game hides keeps the medal as it stood. Ritual of Doom beside it
-- counts its own one-hour spell cooldown.
do
	local env, K, ns = New("WARLOCK", { known = { 603, 6789, 1122, 20757, 18540 }, tree = 1 })
	Awake(env)
	local rail = Rail(ns)
	local stone, ritual = rail.spare[1], rail.spare[2]
	assert(stone and stone.key == "soulstone" and stone.small and stone.lit:GetAlpha() == 1, "Soulstone stands ready on the second rail")
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-20757", 20757)
	assert(not stone.dip:IsPlaying(), "conjuring a Major Soulstone does not press its medal")
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-20765", 20765)
	assert(stone.dip:IsPlaying(), "using a Major Soulstone presses its medal")
	local function Stones(length)
		for _, item in ipairs({ 16896, 16895, 16893, 16892, 5232 }) do env._cooling[item] = length and { env._now, length } or nil end
		env.FireEvent("BAG_UPDATE_COOLDOWN")
	end
	Stones(1.5)
	assert(stone.lit:GetAlpha() == 1, "the global cooldown alone leaves it lit")
	Stones(1800)
	assert(stone.lit:GetAlpha() == 0 and stone.cold:GetAlpha() == 1, "the stone's 30-minute cooldown turns the medal steel")
	local get = env.C_Item.GetItemCooldown
	env.C_Item.GetItemCooldown = function(id) local start, length, enable = get(id) return env.Secret(start), env.Secret(length), enable end
	env.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(stone.lit:GetAlpha() == 0 and stone.cold:GetAlpha() == 1 and not stone.relight:IsPlaying(), "a hidden cooldown keeps the cooling stone steel")
	env.C_Item.GetItemCooldown = get
	Stones(nil)
	assert(stone.lit:GetAlpha() == 1, "the stone ready again, readable once more, relights it")
	env.C_Item.GetItemCooldown = function(id) local start, length, enable = get(id) return env.Secret(start), env.Secret(length), enable end
	env.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(stone.lit:GetAlpha() == 1, "and a hidden cooldown keeps the ready stone lit")
	env.C_Item.GetItemCooldown = get
	assert(ritual and ritual.key == "ritual" and ritual.lit:GetAlpha() == 1, "Ritual of Doom stands ready beside it")
	local ready, hour = env.C_Spell.GetSpellCooldownDuration, { start = env._now, finish = env._now + 3600 }
	env.C_Spell.GetSpellCooldownDuration = function(spell, ...) if spell == 18540 then return hour end return ready(spell, ...) end
	Cooling(env, 18540, true)
	assert(ritual.lit:GetAlpha() == 0 and ritual.cold:GetAlpha() == 1, "the ritual's one-hour cooldown turns its medal steel")
	for _, timer in ipairs({ ritual.sweep, ritual.refill }) do
		local fed = R.AB.W.LastCall(timer, "SetCooldownFromDurationObject")
		assert(fed and fed[1] == hour, "the ritual's dark sweep and steel ring count the one-hour duration the client reports for Ritual of Doom")
	end
	env.C_Spell.GetSpellCooldownDuration = ready
	Cooled(env, ritual)
	assert(ritual.lit:GetAlpha() == 1, "and it relights when the ritual is ready again")
	Clean(env, K)
end

-- Soulstone and Ritual of Doom keep to the second rail: the settings list does not offer them, a stale pick of one falls back,
-- and a regular pick on a sparse rail leaves them where they stood rather than pulling them into an empty seat.
do
	local env, K, ns = New("WARLOCK", { known = { 603, 6789, 1122, 20757, 18540 }, tree = 1 })
	env.C_Spell.GetSpellName = function(id) return "spell " .. id end
	local values = {}
	for _, option in ipairs(ns.SlabRail.Choices()) do values[#values + 1] = option.value end
	assert(table.concat(values, ","):find("soulstone") == nil and table.concat(values, ","):find("ritual") == nil,
		"the list offers neither: " .. table.concat(values, ","))
	K.Options.Write("ActionBars", "crestRailSeat1", "inferno")
	env.RunTimers()
	local rail = Rail(ns)
	assert(Keys(rail) == "inferno,coil" and Spares(rail) == "soulstone,ritual", "a regular pick moves only the main seats: " .. Keys(rail) .. " | " .. Spares(rail))
	K.Options.Write("ActionBars", "crestRailSeat2", "soulstone")
	env.RunTimers()
	assert(Keys(rail) == "inferno,coil" and Spares(rail) == "soulstone,ritual", "a pick of the stone falls back: " .. Keys(rail) .. " | " .. Spares(rail))
	Clean(env, K)
end

-- A cooldown the game hides mid-fight keeps the seat as it stood, with no error.
do
	local env, K, ns = New("MAGE", { known = { 12042, 11958 }, tree = 1 })
	Awake(env)
	local power = Rail(ns).made.power
	Cooling(env, 12042, true)
	env.C_Spell.GetSpellCooldown = function() return { isActive = env.Secret(true), isOnGCD = env.Secret(false) } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(power.lit:GetAlpha() == 0 and power.cold:GetAlpha() == 1, "a hidden cooldown leaves a cooling seat steel")
	Cooled(env, power)
	assert(power.lit:GetAlpha() == 1, "and the engine's own sweep end still relights it")
	Clean(env, K)
end

-- A second-rail medal whose cooldown buffs lifts to the crown when pressed, like a seat. Any straight or cornered line from it
-- crosses the main seats, the other small medals or the unit frame beside it, so it shrinks to a 4-unit spark where it stands, drops to the lane
-- 8 units above the crown (between the unit frame's top and the end seat's foot), runs along it and drops into the crown, where it
-- pops to full size once landed; the fold home runs the same three legs backwards. On the flat row the lane is 22 units under
-- the row, between the seats and the rows below them.
do
	local env, K, ns = New("MAGE", { known = { 12042, 12043, 2136, 11129, 11958 }, tree = 1 })
	Awake(env)
	local rail = Rail(ns)
	assert(Keys(rail) == "power,presence,blast,combustion" and Spares(rail) == "block", "Ice Block stands on the second rail")
	local block = rail.spare[1]
	Cast(env, 11958)
	assert(block.struck and block.dip:IsPlaying() and block.rise:IsPlaying() and block.gate:GetAlpha() == 1, "pressed: the small medal dips and its crown rises")
	local _, _, _, sx, sy = block:GetPoint(1)
	local _, _, _, cx, cy = rail.crown:GetPoint(1)
	local dx, dy = sx - cx, sy - cy
	assert(dx < -60 and dy > 20, "the medal stands left of and above the crown (" .. dx .. ", " .. dy .. ")")
	local function at(anim) local x, y = anim:GetOffset() return x .. "," .. y end
	-- Scales(group) -> each size step's order and the size the group's steps together give when it ends.
	local function Scales(group)
		local timed, out = Pose.Passes(group), {}
		for _, each in ipairs(timed) do
			if each.anim._type == "Scale" then
				local _, _, _, scale = Pose.At(timed, each.from + each.run)
				out[#out + 1] = each.anim:GetOrder() .. ":" .. string.format("%.3f", scale)
			end
		end
		return table.concat(out, " ")
	end
	assert(at(block.out) == dx .. "," .. dy, "the lift starts at the small medal")
	assert(#block.legs == 3 and at(block.legs[1]) == "0," .. (8 - dy) and at(block.legs[2]) == -dx .. ",0" and at(block.legs[3]) == "0,-8",
		"it drops to the lane under the end seat, runs along it and drops into the crown")
	assert(block.legs[1]:GetOrder() == 3 and block.legs[2]:GetOrder() == 4 and block.legs[3]:GetOrder() == 5, "one leg after another, after the shrink")
	assert(Scales(block.rise) == "1:" .. string.format("%.3f", 22 * 0.86 / 34) .. " 2:" .. string.format("%.3f", 4 / 34) .. " 6:"
		.. string.format("%.3f", 1.29 / 1.21) .. " 7:1.000", "it shrinks to a 4-unit spark where it stands and pops only once it has landed (" .. Scales(block.rise) .. ")")
	assert(at(block.trail[1]) == "0,8" and at(block.trail[2]) == dx .. ",0" and at(block.trail[3]) == "0," .. (dy - 8),
		"the fold home runs the same lane backwards")
	assert(Scales(block.home) == "2:" .. string.format("%.3f", 4 / 34) .. " 6:" .. string.format("%.3f", 22 / 34),
		"and shrinks back to the spark for the lane, landing at the small medal's own size (" .. Scales(block.home) .. ")")
	local seat = rail.order[1]
	local _, _, _, ax, ay = seat:GetPoint(1)
	assert(#seat.legs == 1 and at(seat.legs[1]) == (cx - ax) .. "," .. (cy - ay) and at(seat.trail[1]) == (ax - cx) .. "," .. (ay - cy),
		"a seat on the main rail still flies straight to the crown and back")
	assert(Scales(seat.rise) == "1:" .. string.format("%.3f", 28 * 0.86 / 34) .. " 2:" .. string.format("%.3f", 1.29 / 1.21) .. " 3:1.000",
		"it leaves at its dipped size, pops at the crown and settles to the crown's size (" .. Scales(seat.rise) .. ")")
	assert(Scales(seat.home) == "2:" .. string.format("%.3f", 28 / 34), "and folds home to the seat's own size (" .. Scales(seat.home) .. ")")
	K.Layout.Register(env.CreateFrame("Frame"), "unitframes.castbar.player", { anchor = "CENTER", x = 0, y = 0 })
	K.Layout.SetLive("unitframes.castbar.player", false)
	K.Layout.SetLive("unitframes.castbar.player", true)
	assert(rail.low, "the centred cast bar moves the rail to its flat row")
	_, _, _, sx, sy = block:GetPoint(1)
	_, _, _, cx, cy = rail.crown:GetPoint(1)
	dx, dy = sx - cx, sy - cy
	assert(dx < -20, "on the flat row the first small medal stands left of the crown (" .. dx .. ")")
	assert(at(block.legs[1]) == "0," .. (-22 - dy) and at(block.legs[2]) == -dx .. ",0" and at(block.legs[3]) == "0,22"
		and at(block.trail[1]) == "0,-22" and at(block.trail[3]) == "0," .. (dy + 22), "and runs the lane 22 units under the row both ways")
	assert(Scales(block.rise) == "1:" .. string.format("%.3f", 22 * 0.86 / 34) .. " 2:" .. string.format("%.3f", 4 / 34) .. " 6:1.000 7:1.000",
		"and lands at the crown's size with no pop (" .. Scales(block.rise) .. ")")
	Auras(env, { { 27619, 10 } })
	assert(block.crowned:IsShown() and rail.owner == block, "active: its buff, by the aura's own id, owns the crown")
	Clean(env, K)
end

-- Every mage and warlock rail medal draws a sigil and burns an aura sheet, never a spell's icon, as the crest's artwork direction
-- asks (animated spell-effect auras made in Blender). Each named one burns its own sigil's sheet and keeps that sigil as the steel
-- mark over the cooldown: the mage's Cold Snap, Fire Blast, Blast Wave and Ice Barrier, and Cone of Cold, Death Coil, Inferno,
-- Soul Fire, Soulstone and Ritual of Doom, which showed their game icons until they had sigils. The warlock also knows Curse of
-- Doom, which the torment spire draws, and Shadowburn, which only names the tree; neither takes a seat or shows an icon.
do
	local OWN = { snap = "ColdSnap", blast = "FireBlast", blastWave = "BlastWave", barrier = "IceBarrier",
		cone = "Cone", coil = "Coil", inferno = "Inferno", soulfire = "SoulFire", soulstone = "Soulstone", ritual = "Ritual" }
	local function Draws(frame, file)
		for _, region in ipairs(frame._regions) do
			local texture = region._state and region._state.Texture
			if texture and type(texture[1]) == "string" and texture[1]:find(file, 1, true) then return true end
		end
	end
	local seen = {}
	for _, case in ipairs({ { "MAGE", MAGE, 2 }, { "MAGE", MAGE, 3 }, { "WARLOCK", { 603, 18288, 6789, 18708, 6353, 1122, 17877, 20757, 18540 }, 2 } }) do
		local env, K, ns = New(case[1], { sigils = true, known = case[2], tree = case[3], trinket = true })
		Awake(env)
		local rail = Rail(ns)
		local at = case[1] .. " tree " .. case[3]
		for _, list in ipairs({ rail.order, rail.spare }) do
			for _, seat in ipairs(list) do
				assert(seat.ability.sigil and seat.aura.loop, at .. ": " .. seat.key .. " burns an aura sheet over a sigil")
				local own = OWN[seat.key]
				if own then
					local sheet = seat.aura.moving._state.Texture[1]
					assert(sheet:find("Auras\\Sigils\\" .. own .. ".png", 1, true) and Burning(seat), at .. ": " .. seat.key .. " burns its own sigil's sheet: " .. sheet)
					assert(Draws(seat.cold, "Textures\\Sigils\\" .. own .. ".png"), at .. ": " .. seat.key .. " keeps its sigil as the steel mark over the cooldown")
					seen[seat.key] = true
				end
			end
		end
		assert(#R.Icons(rail, {}) == 0, at .. ": the rail shows no spell or item icon")
		Clean(env, K)
	end
	for key in pairs(OWN) do
		assert(seen[key], key .. " stands on a mage's or warlock's rail")
	end
end

-- The rail keeps a round-icon stand-in for an ability registered without a sigil, though no shipped seat lacks one: a test-only
-- Cone of Cold with its sigil taken away draws the spell's own icon in colour and greys it for the steel mark over the cooldown.
do
	local env, K, ns = New("MAGE", { known = { 120, 11958, 12051 }, tree = 2, before = function(_, _, addon) addon.SlabRail.data.abilities.cone.sigil = nil end })
	local cone = Rail(ns).made.cone
	local function Icon(frame)
		for _, region in ipairs(frame._regions) do
			local texture = region._state and region._state.Texture
			if texture and texture[1] == 1000000 + 120 then return region end
		end
	end
	local face, mark = Icon(cone), Icon(cone.cold)
	local function Grey(region) return (region._state.Desaturated or {})[1] == true end
	assert(not cone.ability.sigil and face and not Grey(face), "a seat with no sigil draws the spell's own icon in colour")
	assert(mark and Grey(mark), "and greys it for the steel mark over the cooldown")
	Clean(env, K)
end

-- Death Coil, a new sigil with no buff to crown, at Full, Calm and Off: ready, it burns its own sheet, looping only at Full and
-- its still first frame at Calm and Off; pressed, it dips only at Full; cooling, it goes steel; ready again, it relights.
for _, level in ipairs({ "full", "calm", "off" }) do
	local env, K, ns = New("WARLOCK", { known = { 603, 6789, 1122 }, tree = 1 })
	Awake(env)
	if level ~= "full" then Motion(env, K, level) end
	local seat, full, off = Rail(ns).made.coil, level == "full", level == "off"
	local at = "WARLOCK coil at " .. level
	assert(seat.lit:GetAlpha() == 1 and (full and Burning(seat) or not full and Still(seat)), at .. ": ready, it burns its sheet, looping only at Full")
	Cast(env, 6789)
	assert(seat.dip:IsPlaying() == full, at .. ": pressed, a dip only at Full")
	Cooling(env, 6789, true)
	assert(seat.lit:GetAlpha() == 0 and seat.cold:GetAlpha() == 1 and Still(seat), at .. ": cooling, the seat goes steel and its aura stops")
	env._now = env._now + 180
	Cooled(env, seat)
	assert(seat.lit:GetAlpha() == 1 and seat.cold:GetAlpha() == 0 and seat.relight:IsPlaying() == not off and (full and Burning(seat) or not full and Still(seat)),
		at .. ": ready again, relit in place except at Off, burning again at Full")
	Clean(env, K)
end

-- The new sheets load only for a medal that is built (the artwork direction: loaded only when needed): a warlock who knows Death
-- Coil but not Soul Fire, Create Soulstone or Ritual of Doom, and a mage without Cone of Cold, set none of those textures anywhere.
for _, case in ipairs({
	{ "WARLOCK", { 603, 6789, 1122 }, "Coil", { "SoulFire", "Soulstone", "Ritual" } },
	{ "MAGE", { 12042, 12043, 11958, 12472 }, "ColdSnap", { "Cone" } },
}) do
	local env, K = New(case[1], { known = case[2], tree = 1 })
	Awake(env)
	local files = {}
	local function Walk(frame)
		for _, region in ipairs(frame._regions or {}) do
			local file = region._state and region._state.Texture and region._state.Texture[1]
			if type(file) == "string" then files[#files + 1] = file end
		end
		for _, kid in ipairs(frame._kids or {}) do Walk(kid) end
	end
	Walk(env.UIParent)
	local function Set(name)
		for _, file in ipairs(files) do
			if file:find("Sigils\\" .. name .. ".png", 1, true) then return true end
		end
	end
	assert(Set(case[3]), case[1] .. ": the known medal's sigil " .. case[3] .. " is set")
	for _, name in ipairs(case[4]) do
		assert(not Set(name), case[1] .. ": no texture names the unlearned " .. name .. " sigil or sheet")
	end
	Clean(env, K)
end

-- The settings list: a known ability the player picks takes its seat, a displaced long cooldown moves to the second rail, and an
-- unknown or unlearned pick falls back to the tree's choice.
do
	local env, K, ns = New("MAGE", { known = MAGE, tree = 1, trinket = true })
	env.C_Spell.GetSpellName = function(id) return "spell " .. id end
	local values = {}
	for _, option in ipairs(ns.SlabRail.Choices()) do values[#values + 1] = option.value end
	assert(table.concat(values, ",") == ",power,presence,evocation,combustion,block,snap,blastWave,blast,cone,barrier",
		"the list offers the tree's choice, then every known ability of the class's lists: " .. table.concat(values, ","))
	K.Options.Write("ActionBars", "crestRailSeat1", "evocation")
	env.RunTimers()
	local rail = Rail(ns)
	assert(Keys(rail) == "evocation,power,presence,blast,trinket" and Spares(rail) == "combustion,block,snap,blastWave",
		"a picked seat takes its place and the rest move along: " .. Keys(rail) .. " | " .. Spares(rail))
	K.Options.Write("ActionBars", "crestRailSeat3", "cone")
	env.RunTimers()
	assert(Keys(rail) == "evocation,power,cone,presence,trinket" and Spares(rail) == "combustion,block,snap,blastWave",
		"a picked rotation cooldown takes its seat and the seat it displaced moves along: " .. Keys(rail) .. " | " .. Spares(rail))
	K.Options.Write("ActionBars", "crestRailSeat1", "nothing")
	K.Options.Write("ActionBars", "crestRailSeat3", "")
	env.RunTimers()
	assert(Keys(rail) == "power,presence,evocation,blast,trinket", "an unknown pick falls back to the tree's choice: " .. Keys(rail))
	Clean(env, K)
end

do
	local env, K, ns = New("MAGE", { known = { 12042, 11958 }, tree = 1 })
	K.Options.Write("ActionBars", "crestRailSeat2", "evocation")
	env.RunTimers()
	assert(Keys(Rail(ns)) == "power,block", "an unlearned pick falls back to the tree's choice")
	Clean(env, K)
end

-- A pick for a late seat keeps its number when the seats before it have nothing to hold: Rail seat 4 stands fourth, not second.
do
	local env, K, ns = New("MAGE", { known = { 12042, 12051 }, tree = 1 })
	K.Options.Write("ActionBars", "crestRailSeat4", "evocation")
	env.RunTimers()
	local rail = Rail(ns)
	assert(Keys(rail) == "power,evocation", "the two known abilities stand: " .. Keys(rail))
	local _, _, _, first = rail.order[1]:GetPoint(1)
	local _, _, _, fourth = rail.order[2]:GetPoint(1)
	assert(fourth - first == 93, "Evocation stands three seats (31 units each) right of the first seat, in seat 4: " .. (fourth - first))
	Clean(env, K)
end

-- The second rail stands clear of the main rail and the crown on the arc and on the low row.
do
	local env, K, ns = New("MAGE", { known = MAGE, tree = 3, trinket = true })
	local holder = env.CreateFrame("Frame")
	K.Layout.Register(holder, "unitframes.castbar.player", { anchor = "CENTER", x = 0, y = 0 })
	local rail = Rail(ns)
	for _, low in ipairs({ false, true }) do
		K.Layout.SetLive("unitframes.castbar.player", low)
		local placed = {}
		for _, list in ipairs({ rail.order, rail.spare, { rail.crown } }) do
			for _, f in ipairs(list) do
				local _, _, _, x, y = f:GetPoint(1)
				placed[#placed + 1] = { x, y, (f.size or f.units) / 2 }
			end
		end
		for i = 1, #placed do
			for j = i + 1, #placed do
				local a, b = placed[i], placed[j]
				local gap = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) - a[3] - b[3]
				assert(gap >= 0, (low and "low row" or "arc") .. ": no two medals overlap (" .. i .. ", " .. j .. ")")
			end
		end
	end
	assert(Updating(rail) == 0, "nothing on either rail runs OnUpdate")
	Clean(env, K)
end

print("actionbars crest rail casters ok")
