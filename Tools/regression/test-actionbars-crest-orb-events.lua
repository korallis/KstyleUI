-- test-actionbars-crest-orb-events.lua: the glass orb's event animations (KstyleUI_ActionBars/SlabOrb.lua), as the KSTY-507 plan's event table and spec of done ask: a burst in each spell's school when it lands, loaded the first time that school lands and the tree's school when the game hides the spell; a sigil while a proc lasts; grey glass and a violet refill arc while the great cooldown is spent and a corona when it returns; a flash as combat starts; smaller and without rays at Calm, nothing moving at Off; and no addon code every frame at rest.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, New, Seated, Updating, Clean = R.AB, R.Slots, R.New, R.Seated, R.Updating, R.Clean

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local FIRE = { 168, 759, 116, 118, 11129, 11113, 12051, 1953, 122, 2136, 2139, 20572 }
-- The share of the tree's colour the ready light burns at, and of orbSpent's grey the spent glass keeps (SlabOrb.lua's LIGHT
-- and ASH, which hold the orb's middle under the plan's 30% at rest).
local LIGHT, ASH = 0.34, 0.3

local function File(region)
	return (tostring(region:GetTexture()):match("([%w]+)%.png$"))
end

local function Shade(region, K, token, share)
	local r, g, b = K.Tokens.Color(token)
	local vr, vg, vb = region:GetVertexColor()
	return math.abs(vr - r * share) + math.abs(vg - g * share) + math.abs(vb - b * share) < 1e-3
end

local function Mage(known)
	local env, K, ns = New("MAGE", { known = known or ARCANE })
	env.SetTarget(true)
	env.RunTimers()
	return env, K, ns, assert(Seated(ns, "crestOrb"), "a mage's crest shows the glass orb")
end

local function Cast(env, id)
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-" .. tostring(id), id)
end

-- Shown(orb) -> the schools whose landing burst shows, comma separated in name order.
local function Shown(orb)
	local list = {}
	for school, t in pairs(orb.landings) do
		if t:IsShown() then list[#list + 1] = school end
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- Bursts(env) -> how many textures anywhere draw a landing burst sheet.
local function Bursts(env)
	local n = 0
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs(frame._regions) do
			local path = region._state and region._state.Texture and tostring(region._state.Texture[1] or "")
			if path and path:find("Glass[\\/]Burst%w+%.png$") then n = n + 1 end
		end
	end
	return n
end

local function Flips(group)
	local n = 0
	for _, anim in ipairs(group._anims) do
		if anim._type == "FlipBook" then n = n + 1 end
	end
	return n
end

local function Finish(group)
	group:Stop()
	group:GetScript("OnFinished")(group)
end

-- The plan's landing: each spell lands in its own school's burst, the burst art loads only when its school first lands, and a
-- spell the orb's table does not name, or one the game hides, takes the tree's own school. Auto Shot, Shoot and Attack land
-- nothing.
do
	local env, K, _, orb = Mage()
	assert(next(orb.landings) == nil and Bursts(env) == 0, "before anything lands no burst sheet is loaded")
	Cast(env, 116)
	assert(Shown(orb) == "Frost" and File(orb.landings.Frost) == "BurstFrost" and Bursts(env) == 1,
		"Frostbolt lands in the frost burst, the only sheet loaded (" .. Shown(orb) .. ")")
	local frost = orb.landings.Frost
	Finish(frost.full)
	assert(not frost:IsShown(), "the burst hides when its animation ends")
	Cast(env, 116)
	assert(orb.landings.Frost == frost and frost:IsShown() and Bursts(env) == 1, "a second Frostbolt plays the same burst again")
	Finish(frost.full)
	Cast(env, 133)
	assert(Shown(orb) == "Fire" and File(orb.landings.Fire) == "BurstFire", "Fireball lands in the fire burst (" .. Shown(orb) .. ")")
	Finish(orb.landings.Fire.full)
	Cast(env, 5143)
	assert(Shown(orb) == "Arcane" and File(orb.landings.Arcane) == "BurstArcane", "Arcane Missiles lands in the arcane burst (" .. Shown(orb) .. ")")
	Finish(orb.landings.Arcane.full)
	for _, id in ipairs({ 75, 5019, 6603 }) do
		Cast(env, id)
		assert(Shown(orb) == "", "spell " .. id .. " lands nothing (" .. Shown(orb) .. ")")
	end
	Cast(env, env.Secret(116))
	assert(Shown(orb) == "Arcane", "a Frostbolt the game hides lands in the Arcane tree's own burst (" .. Shown(orb) .. ")")
	Finish(orb.landings.Arcane.full)
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate after its bursts")
	Clean(env, K)
	env, K, _, orb = Mage(FIRE)
	Cast(env, 1953)
	assert(Shown(orb) == "Fire", "Blink, which the orb's table does not name, lands in the Fire tree's burst (" .. Shown(orb) .. ")")
	Clean(env, K)
end

-- The plan's motion rule: at Full the burst plays its flip-book; at Calm it is smaller and shorter, a still frame past the rays
-- that fades out, with no flip-book; at Off nothing lands.
do
	local env, K, _, orb = Mage()
	Cast(env, 116)
	local t = orb.landings.Frost
	local left, right, top, bottom = t:GetTexCoord()
	assert(t.full:IsPlaying() and not t.calm:IsPlaying() and Flips(t.full) == 1 and left == 0 and right == 0.25 and top == 0 and bottom == 0.25,
		"at Full the burst plays its flip-book from the first cell")
	Finish(t.full)
	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	Cast(env, 116)
	left, right, top, bottom = t:GetTexCoord()
	assert(t:IsShown() and t.calm:IsPlaying() and not t.full:IsPlaying() and Flips(t.calm) == 0,
		"at Calm the burst plays its own short fade, with no flip-book")
	assert(left == 0.5 and right == 0.75 and top == 0.25 and bottom == 0.5, "at Calm it holds the seventh cell, after the rays (" .. left .. ", " .. top .. ")")
	local dur = 0
	for _, anim in ipairs(t.calm._anims) do dur = math.max(dur, anim._state.Duration[1]) end
	local _, _, _, seconds = K.Tokens.Flipbook("glassBurstFrost")
	assert(dur < seconds, "the Calm burst is shorter than the full one (" .. dur .. " under " .. seconds .. ")")
	Finish(t.calm)
	assert(not t:IsShown(), "the Calm burst hides when its fade ends")
	K.Options.Write("Medallions", "motion", "off")
	env.RunTimers()
	Cast(env, 133)
	assert(Shown(orb) == "" and orb.landings.Fire == nil, "at Off nothing lands and no burst is loaded")
	Clean(env, K)
end

-- With the crest switched off the orb hides and gives its events back, so a cast lands nothing; switched on again it lands.
do
	local env, K, ns, orb = Mage()
	assert(env._owned["ActionBars.SlabOrb"] and env._owned["ActionBars.SlabOrb"].UNIT_SPELLCAST_SUCCEEDED, "with the crest on the orb listens for casts")
	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	assert(env._owned["ActionBars.SlabOrb"] == nil, "with the crest off the orb holds no event")
	Cast(env, 116)
	assert(Shown(orb) == "", "and a cast lands nothing")
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	Cast(env, 116)
	assert(Shown(orb) == "Frost", "switched back on, a cast lands again (" .. Shown(orb) .. ")")
	Clean(env, K)
end

-- The plan's proc: a sigil in the tree's colour turns inside the orb while the proc lasts and goes when it leaves.
do
	local env, K, _, orb = Mage()
	local sigil = orb.procs[1].fires[1]
	assert(File(sigil) == "Sigil" and R.Tint(sigil, K, "schoolArcane"), "Clearcasting's light is the glass sigil in the Arcane tree's colour")
	assert(not sigil:IsVisible(), "Clearcasting down: no sigil")
	Slots.Set(env, "player", { { id = 12536, auraInstanceID = 1, start = env._now, duration = 15 } })
	assert(sigil:IsVisible() and sigil.loop:IsPlaying(), "Clearcasting up: the sigil shows and turns")
	Slots.Set(env, "player", nil)
	assert(not sigil:IsVisible(), "Clearcasting gone: the sigil goes")
	Clean(env, K)
end

-- The plan's great cooldown: spent turns the light grey and starts a violet arc refilling round the rim on the cooldown's own
-- duration; ready brings the tree's colour back and flares a corona.
do
	local env, K, _, orb = Mage()
	assert(Shade(orb.fill, K, "schoolArcane", LIGHT) and Shade(orb.fill.still, K, "schoolArcane", LIGHT), "ready: the light is the Arcane tree's colour")
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == 12042, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function(spell) return spell == 12042 and { start = env._now, finish = env._now + 180 } or { start = 0, finish = 0 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(Shade(orb.fill, K, "orbSpent", ASH) and Shade(orb.fill.still, K, "orbSpent", ASH), "spent: the light turns grey")
	local texture = AB.W.LastCall(orb.timer, "SetSwipeTexture")
	local r, g, b = K.Tokens.Color("orbArc")
	local color = AB.W.LastCall(orb.timer, "SetSwipeColor")
	local reverse = AB.W.LastCall(orb.timer, "SetReverse")
	assert(texture and tostring(texture[1]):find("Glass[\\/]Arc%.png$") and color and color[1] == r and color[2] == g and color[3] == b
		and reverse and reverse[1] == true, "the refill arc is the glass arc in orbArc's violet, drawn as it refills")
	local fed = orb.timer._state.CooldownFromDurationObject
	assert(fed and fed[1].finish == env._now + 180, "the arc counts the cooldown's own duration")
	orb.flare.play:Stop()
	env._now = env._now + 181
	orb.timer:GetScript("OnCooldownDone")(orb.timer)
	assert(Shade(orb.fill, K, "schoolArcane", LIGHT), "ready again: the light is the tree's colour")
	local corona = orb.bursts[1]
	assert(orb.flare.play:IsPlaying() and File(corona) == "Corona" and R.Tint(corona, K, "schoolArcane"), "and a corona in the tree's colour flares")
	Clean(env, K)
end

-- The plan's combat start: a corona in the tree's colour flashes as combat starts, smaller and shorter at Calm, none at Off.
do
	local env, K, _, orb = Mage()
	assert(orb.start == nil, "before combat no combat-start corona is loaded")
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	local t = assert(orb.start, "combat starting draws the corona")
	assert(t:IsShown() and File(t) == "Corona" and R.Tint(t, K, "schoolArcane") and t.full:IsPlaying() and not t.calm:IsPlaying(),
		"at Full the corona in the tree's colour grows and fades")
	Finish(t.full)
	assert(not t:IsShown(), "and hides when it ends")
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	assert(t:IsShown() and t.calm:IsPlaying() and not t.full:IsPlaying(), "at Calm it plays its short fade")
	Finish(t.calm)
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	K.Options.Write("Medallions", "motion", "off")
	env.RunTimers()
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	assert(not t:IsShown(), "at Off nothing flashes")
	env.SetCombat(false)
	Clean(env, K)
end

-- The plan's rest rule: at rest the crest runs no addon code every frame, with the orb's bursts and corona built.
do
	local env, K, ns, orb = Mage()
	Cast(env, 116)
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	env.SetTarget(false)
	env.RunTimers()
	assert(ns.Slab.Resting(), "no target out of combat: the crest is at rest")
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate at rest")
	Clean(env, K)
end

print("actionbars crest orb events ok")
