-- test-actionbars-crest-orb-events.lua: the glass orb's event animations (KstyleUI_ActionBars/SlabOrb.lua), as the KSTY-507 plan's event table and spec of done ask: a burst in each spell's school when it lands, loaded the first time that school lands, physical included, and the tree's school only for a spell the shared table does not list or whose ID the game hides; only the player's own casts; a sigil while a proc lasts, folding inward as it goes while buffs are readable and vanishing while the game hides them or the crest fades or hides, a waiting or playing fold included; grey glass and a violet refill arc while the great cooldown is spent and a corona when it returns, at rest too; a flash as combat starts; smaller and without rays at Calm, nothing moving at Off, even mid-burst; events heard only while the orb shows; and no addon code every frame at rest.
local R = dofile("Tools/regression/ranged_env.lua")
local Png = dofile("Tools/regression/png.lua")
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

local GLASS = "Media/Textures/Medallions/Glass/"

-- Bilinear(alpha, x, y) -> the light at a point between texels of a Png.Alpha reader.
local function Bilinear(alpha, x, y)
	local x0, y0 = math.floor(x), math.floor(y)
	local fx, fy = x - x0, y - y0
	return alpha(x0, y0) * (1 - fx) * (1 - fy) + alpha(x0 + 1, y0) * fx * (1 - fy) + alpha(x0, y0 + 1) * (1 - fx) * fy + alpha(x0 + 1, y0 + 1) * fx * fy
end

-- Rays(file, cx, cy, half, from, to) -> the strongest 16- or 32-fold ripple, in alpha steps, round any circle from from to to
-- of half about (cx, cy): the corona's rays repeat 16 times a turn, so a smooth ring reads near 0 and Corona.png well over 1.
local function Rays(file, cx, cy, half, from, to)
	local alpha, best = Png.Alpha(file), 0
	for f = from, to, 0.01 do
		local sums = { [16] = { 0, 0 }, [32] = { 0, 0 } }
		for i = 0, 719 do
			local a = i * math.pi / 360
			local v = Bilinear(alpha, cx - 0.5 + half * f * math.cos(a), cy - 0.5 + half * f * math.sin(a))
			for k, sum in pairs(sums) do
				sum[1], sum[2] = sum[1] + v * math.cos(k * a), sum[2] + v * math.sin(k * a)
			end
		end
		for _, sum in pairs(sums) do
			best = math.max(best, math.sqrt(sum[1] ^ 2 + sum[2] ^ 2) / 720)
		end
	end
	return best
end

-- Beams(file, cell) -> how many separate beams in a 128 px burst cell reach out from its middle: a beam is a run of neighbouring
-- directions in each of which at least 40 of the 86 circles from 0.1 to 0.95 of the cell's radius, one after another, are 48
-- alpha steps brighter than that circle's median. Every school's starburst reads a dozen; a ring, motes, frost's short shards
-- and nature's leaves read none, and the physical sword slash across the middle reads as its two ends.
local function Beams(file, cell)
	local alpha = Png.Alpha(file)
	local cx, cy = 128 * (cell % 4) + 64, 128 * math.floor(cell / 4) + 64
	local runs, best = {}, {}
	for f = 0.1, 0.95, 0.01 do
		local ring = {}
		for i = 0, 359 do
			local a = i * math.pi / 180
			ring[i + 1] = alpha(math.floor(cx - 0.5 + 64 * f * math.cos(a)), math.floor(cy - 0.5 + 64 * f * math.sin(a)))
		end
		local sorted = { unpack(ring) }
		table.sort(sorted)
		local median = sorted[181]
		for i, v in ipairs(ring) do
			runs[i] = v - median > 48 and (runs[i] or 0) + 1 or 0
			best[i] = math.max(best[i] or 0, runs[i])
		end
	end
	local n = 0
	for i = 1, 360 do
		if best[i] >= 40 and best[i == 1 and 360 or i - 1] < 40 then n = n + 1 end
	end
	return (n == 0 and best[1] >= 40) and 1 or n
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
	local fire = orb.landings.Fire
	Finish(fire.full)
	Cast(env, 2136)
	assert(Shown(orb) == "Fire" and orb.landings.Fire == fire and fire.full:IsPlaying() and Bursts(env) == 2,
		"Fire Blast, an instant fire spell, lands in the same fire burst (" .. Shown(orb) .. ")")
	Finish(fire.full)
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
	assert(Shown(orb) == "Arcane", "on the Fire tree Blink, an arcane spell, still lands in the arcane burst (" .. Shown(orb) .. ")")
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "target", "Cast-133", 133)
	assert(orb.landings.Fire == nil, "an enemy's Fireball lands nothing in the player's orb")
	Clean(env, K)
end

-- Every class lands its own spells in their own schools: a Enhancement shaman's Flame Shock in fire, though the tree's own burst
-- is nature, and a rogue's Sinister Strike, a physical spell, in the physical burst, though the Assassination tree's is nature;
-- the rogue's Hearthstone, which the spell-school table does not list, and a Sinister Strike the game hides take the tree's.
do
	local env, K, ns = New("SHAMAN", { known = { 425336, 8050, 403 }, tree = 2 })
	env.SetTarget(true)
	env.RunTimers()
	local orb = assert(Seated(ns, "crestOrb"), "an Enhancement shaman's crest shows the orb")
	assert(orb.school == "Enhancement", "on the Enhancement tree (" .. tostring(orb.school) .. ")")
	Cast(env, 8050)
	assert(Shown(orb) == "Fire", "Flame Shock lands in the fire burst (" .. Shown(orb) .. ")")
	Finish(orb.landings.Fire.full)
	Cast(env, 403)
	assert(Shown(orb) == "Nature", "Lightning Bolt lands in the nature burst (" .. Shown(orb) .. ")")
	Clean(env, K)
	env, K, ns = New("ROGUE", { known = { 1752, 2098, 14177, 1857, 5277, 2983, 2094, 1329328 }, tree = 1 })
	env.SetTarget(true)
	env.RunTimers()
	orb = assert(Seated(ns, "crestOrb"), "an Assassination rogue's crest shows the orb")
	Cast(env, 1752)
	assert(Shown(orb) == "Physical", "Sinister Strike, a physical spell, lands in the physical burst (" .. Shown(orb) .. ")")
	Finish(orb.landings.Physical.full)
	Cast(env, 8690)
	assert(Shown(orb) == "Nature", "Hearthstone, a spell the table does not list, lands in the Assassination tree's nature burst (" .. Shown(orb) .. ")")
	Finish(orb.landings.Nature.full)
	Cast(env, env.Secret(1752))
	assert(Shown(orb) == "Nature", "a Sinister Strike the game hides lands in the tree's nature burst (" .. Shown(orb) .. ")")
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

-- The plan's Calm has no rays: the cell a Calm burst holds and the corona Calm flares are drawn without them, read from the art.
do
	local corona = Rays(GLASS .. "Corona.png", 128, 128, 128, 0.85, 0.98)
	local calm = Rays(GLASS .. "CoronaCalm.png", 128, 128, 128, 0.85, 0.98)
	assert(corona > 4 and calm < 0.5, "Corona.png has rays round its rim and CoronaCalm.png none (" .. corona .. ", " .. calm .. ")")
	for school, slash in pairs({ Arcane = 0, Fire = 0, Frost = 0, Holy = 0, Nature = 0, Physical = 2, Shadow = 0 }) do
		local early, held = Beams(GLASS .. "Burst" .. school .. ".png", 1), Beams(GLASS .. "Burst" .. school .. ".png", 6)
		assert(early >= 12 and held == slash, school .. "'s burst starts as a starburst and the seventh cell Calm holds has no beams"
			.. (slash > 0 and ", only its slash" or "") .. " (" .. early .. ", " .. held .. ")")
	end
	local env, K, _, orb = Mage()
	assert(File(orb.bursts[1]) == "Corona", "at Full the return flare is the corona with rays")
	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	assert(File(orb.bursts[1]) == "CoronaCalm", "at Calm the return flare is the ray-free corona")
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	assert(File(orb.start) == "CoronaCalm", "and so is the combat-start flash")
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	K.Options.Write("Medallions", "motion", "full")
	env.RunTimers()
	assert(File(orb.bursts[1]) == "Corona" and File(orb.start) == "Corona", "back at Full both have their rays again")
	Clean(env, K)
end

-- A proc's flare shows through whichever of its two mirrors the motion level reveals (the gate's alpha above the flare). The
-- slot refuses addon calls while aura data is restricted, so these read it as the engine does (Slots.Engine).

local function Revealed(flare)
	local alpha, frame = 1, flare:GetParent()
	while frame do
		alpha = alpha * frame:GetAlpha()
		frame = frame:GetParent()
	end
	return alpha > 0
end

-- Clearcasting lands as a fresh aura, and the engine plays the proc's flare in its slot, its steps at Full and its still hold
-- at Calm: the flares it plays where the motion level reveals them, with the art each draws.
local function Proc(env, orb, instance)
	Slots.Engine(env, function()
		for _, t in ipairs(orb.bursts) do
			local flare = t.alt and t:GetParent()
			if flare then
				flare.play:Stop()
				if flare.still then flare.still:Stop() end
			end
		end
	end)
	Slots.Set(env, "player", nil)
	Slots.Set(env, "player", { { id = 12536, auraInstanceID = instance, start = env._now, duration = 15 } })
	return Slots.Engine(env, function()
		local drawn = {}
		for _, t in ipairs(orb.bursts) do
			local flare = t.alt and t:GetParent()
			local playing = flare and (flare.play:IsPlaying() or flare.still and flare.still:IsPlaying())
			if playing and Revealed(flare) then drawn[#drawn + 1] = File(t) end
		end
		return drawn
	end)
end

local function Only(drawn, file)
	for _, each in ipairs(drawn) do
		if each ~= file then return false end
	end
	return #drawn > 0
end

-- Calm stays ray-free through a boss pull's aura restriction: a combat-start flash drawn at Full, then motion set to Calm while
-- aura data is secret, flashes the ray-free corona, and so does the great cooldown's return flare. A proc's flare lives in the
-- engine's aura slot, which refuses addon calls while restricted, so each slot holds two mirrors, one coated for each motion
-- level before the restriction, and Calm reveals the ray-free one without touching the slot: Clearcasting landing during the
-- restriction plays the ray-free corona, and so it does once the restriction lifts.
do
	local env, K, _, orb = Mage()
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	assert(File(orb.start) == "Corona", "at Full combat start flashes the corona with rays")
	local drawn = Proc(env, orb, 1)
	assert(Only(drawn, "Corona"), "at Full Clearcasting's flare plays the corona with rays (" .. table.concat(drawn, ",") .. ")")
	Finish(orb.start.full)
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	assert(orb.start:IsShown() and orb.start.calm:IsPlaying() and File(orb.start) == "CoronaCalm",
		"at Calm under the restriction combat start flashes the ray-free corona (" .. tostring(File(orb.start)) .. ")")
	local own
	for _, t in ipairs(orb.bursts) do
		own = own or not t.alt and t
	end
	assert(own and File(own) == "CoronaCalm", "and the great cooldown's return flare is the ray-free corona")
	drawn = Proc(env, orb, 2)
	assert(Only(drawn, "CoronaCalm"), "at Calm under the restriction Clearcasting's flare plays the ray-free corona (" .. table.concat(drawn, ",") .. ")")
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	drawn = Proc(env, orb, 3)
	assert(Only(drawn, "CoronaCalm"), "with the restriction lifted Clearcasting's flare plays the ray-free corona (" .. table.concat(drawn, ",") .. ")")
	Clean(env, K)
end

-- The plan's Off stops what is moving: a burst or combat-start flash under way stops and hides the moment motion goes Off.
do
	local env, K, _, orb = Mage()
	Cast(env, 116)
	env.SetCombat(true)
	env.FireEvent("PLAYER_REGEN_DISABLED")
	local burst, start = orb.landings.Frost, orb.start
	assert(burst.full:IsPlaying() and start.full:IsPlaying(), "a Frostbolt's burst and the combat-start flash are both playing")
	K.Options.Write("Medallions", "motion", "off")
	env.RunTimers()
	assert(not burst:IsShown() and not burst.full:IsPlaying() and not start:IsShown() and not start.full:IsPlaying(),
		"switched Off mid-flight, both stop and hide")
	env.SetCombat(false)
	Clean(env, K)
end

-- The orb hears casts and combat only while it shows: switched off, with the crest switched off, or with the crest's element
-- hidden by a layout rule it gives its events back, so a cast lands nothing; shown again it listens and lands.
do
	local env, K, ns = Mage()
	local function Listening()
		local owned = env._owned["ActionBars.SlabOrb"]
		return owned ~= nil and owned.UNIT_SPELLCAST_SUCCEEDED == true and owned.PLAYER_REGEN_DISABLED == true
	end
	assert(Listening(), "with the orb shown it listens for casts and combat")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(env._owned["ActionBars.SlabOrb"] == nil, "with the orb switched off it holds no event")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Listening(), "switched back on it listens again")
	K.Options.Write("Crest", "placement", "free")
	K.Layout.Set("actionbars.crest", "shown", "never")
	env.RunTimers()
	assert(env._owned["ActionBars.SlabOrb"] == nil, "with the crest's element hidden by a layout rule it holds no event")
	K.Layout.Set("actionbars.crest", "shown", "always")
	env.RunTimers()
	assert(Listening(), "with the element shown again it listens again")
	K.Options.Write("Crest", "placement", "slab")
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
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

-- The plan's proc: a sigil in the tree's colour turns inside the orb while the proc lasts and goes when it leaves. The engine
-- hides the aura's own sigil the moment the aura goes; the fold that follows is its own addon-owned copy (below).
do
	local env, K, _, orb = Mage()
	local sigil = orb.procs[1].fires[1]
	assert(File(sigil) == "Sigil" and R.Tint(sigil, K, "schoolArcane"), "Clearcasting's light is the glass sigil in the Arcane tree's colour")
	assert(not sigil:IsVisible(), "Clearcasting down: no sigil")
	Slots.Set(env, "player", { { id = 12536, auraInstanceID = 1, start = env._now, duration = 15 } })
	assert(sigil:IsVisible() and sigil.loop:IsPlaying(), "Clearcasting up: the sigil shows and turns")
	Slots.Set(env, "player", nil)
	assert(not sigil:IsVisible(), "Clearcasting gone: the sigil goes at once, with the aura's own slot, with no fade out")
	Clean(env, K)
end

-- The captain's answer on how a proc shows it ended: while the game lets the addon read buffs, the sigil folds inward as the
-- proc goes (at Full it shrinks to 0.3 of its size as it fades over 0.35 s; at Calm it only fades, over 0.2 s); while the game
-- hides buffs it vanishes with its slot. A refreshed proc, Off, a hidden orb and a stacked proc's lost stack fold nothing.
local function Gone(env)
	Slots.Set(env, "player", nil)
	env.RunTimers()
end

local function Clearcasting(env, instance)
	Slots.Set(env, "player", { { id = 12536, auraInstanceID = instance, start = env._now, duration = 15 } })
end

do
	local env, K, _, orb = Mage()
	local proc = orb.procs[1]
	assert(K.Safe.Side(proc).fold == nil, "no fold is built before a proc first leaves")
	Clearcasting(env, 1)
	Gone(env)
	local fold = K.Safe.Side(proc).fold
	assert(fold and fold:IsShown() and fold.full:IsPlaying() and not fold.calm:IsPlaying(), "at Full Clearcasting's leaving plays the fold")
	assert(File(fold) == "Sigil" and R.Tint(fold, K, "schoolArcane"), "the fold is the glass sigil in the Arcane tree's colour")
	local cell = AB.W.LastCall(fold, "SetTexCoord")
	assert(cell[1] == 0 and cell[2] == 0.25 and cell[3] == 0 and cell[4] == 0.25, "drawn from the sigil's first cell, the frame the still sigil shows")
	assert(math.abs(fold:GetWidth() - proc.fires[1]:GetWidth()) < 1e-6, "at the sigil's own size")
	local grow, fade
	for _, anim in ipairs(fold.full._anims) do
		if anim:GetObjectType() == "Scale" then grow = anim else fade = anim end
	end
	local toX, toY = grow:GetScaleTo()
	assert(toX == 0.3 and toY == 0.3 and grow:GetDuration() == 0.35 and fade:GetFromAlpha() == 1 and fade:GetToAlpha() == 0 and fade:GetDuration() == 0.35,
		"it shrinks inward to 0.3 of its size as it fades out over 0.35 s")
	Finish(fold.full)
	assert(not fold:IsShown(), "and hides when it has folded")

	Clearcasting(env, 2)
	Slots.Set(env, "player", nil)
	Clearcasting(env, 3)
	env.RunTimers()
	assert(not fold:IsShown(), "a proc that goes and comes back in the same moment folds nothing")
	Gone(env)
	assert(fold:IsShown() and fold.full:IsPlaying(), "and folds when it really goes")
	K.Options.Write("Medallions", "motion", "off")
	assert(not fold:IsShown() and not fold.full:IsPlaying(), "a fold under way stops and hides when motion goes Off")
	Clearcasting(env, 4)
	Gone(env)
	assert(not fold:IsShown(), "at Off a proc's leaving folds nothing")

	K.Options.Write("Medallions", "motion", "calm")
	env.RunTimers()
	Clearcasting(env, 5)
	Gone(env)
	assert(fold:IsShown() and fold.calm:IsPlaying() and not fold.full:IsPlaying(), "at Calm the leaving plays the short fade")
	local calm = fold.calm._anims[1]
	assert(#fold.calm._anims == 1 and calm:GetFromAlpha() == 0.8 and calm:GetToAlpha() == 0 and calm:GetDuration() == 0.2,
		"which only fades, from 0.8 to nothing over 0.2 s, with no inward motion")
	Finish(fold.calm)

	K.Options.Write("Medallions", "motion", "full")
	env.RunTimers()
	Clearcasting(env, 6)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Gone(env)
	assert(not fold:IsShown(), "while the game hides buffs a proc vanishes with its slot and folds nothing")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not fold:IsShown(), "and the restriction lifting folds nothing late")

	Clearcasting(env, 7)
	Slots.Set(env, "player", nil)
	K.Options.Write("ActionBars", "crest", false)
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(orb:IsVisible() and not fold:IsShown(), "a fold queued as the crest hides and shows again before the next frame folds nothing")

	Clearcasting(env, 8)
	K.Options.Write("Crest", "placement", "free")
	K.Layout.Set("actionbars.crest", "shown", "never")
	env.RunTimers()
	Gone(env)
	assert(not fold:IsShown(), "a hidden crest folds nothing")
	Clean(env, K)
end

-- The fold follows the crest's own visibility gate and the restriction as they change: a fold queued for the next frame is
-- dropped when the crest fades or the game starts hiding buffs before it plays, and one under way stops and hides the moment
-- the restriction begins and stays gone when it lifts. A shaman's crest holds the secure totems, so Show the crest switched off
-- in combat only fades it (alpha 0, still shown) until combat ends.
do
	local env, K, ns = New("SHAMAN", { known = { 425336, 8050, 403, 16164, 66842 }, tree = 1, before = function(e)
		e.C_ActionBar.GetMultiCastBarIndex = function() return 12 end
		e.GetMultiCastTotemSpells = function(slot) return slot == 1 and 3599 or nil end
		e.SetMultiCastSpell = function() end
		e.GetTotemInfo = function() return false, "", 0, 0, 0 end
		e.GetTotemDuration = function() return { start = 0, finish = 0 } end
		e.CreateFrame("Frame", "MultiCastActionBarFrame", e.UIParent)
	end })
	env.SetTarget(true)
	env.RunTimers()
	local orb = assert(Seated(ns, "crestOrb"), "an Elemental shaman's crest shows the glass orb")
	assert(ns.Totems.OnCrest(), "with the totems seated on the crest")
	local proc
	for _, each in ipairs(orb.procs) do
		proc = #each.fires == 1 and each or proc
	end
	local function Focused(instance)
		Slots.Set(env, "player", { { id = 16246, auraInstanceID = instance, start = env._now, duration = 15 } })
	end
	Focused(1)
	Gone(env)
	local fold = assert(K.Safe.Side(proc).fold, "Clearcasting leaving a shown crest folds")
	Finish(fold.full)

	env.SetCombat(true)
	Focused(2)
	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	assert(ns.Slab.hub:IsShown() and ns.Slab.hub:GetAlpha() == 0 and not ns.Slab.HubShown(), "in combat Show the crest off only fades the totems' crest")
	Gone(env)
	assert(not fold:IsShown(), "a proc leaving the faded crest folds nothing")
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(not fold:IsShown(), "switched back on in combat, the crest stays faded and plays no fold late")
	env.SetCombat(false)
	env.RunTimers()
	assert(ns.Slab.HubShown() and not fold:IsShown(), "nor when combat ends and the crest shows again")

	env.SetCombat(true)
	Focused(3)
	Slots.Set(env, "player", nil)
	K.Options.Write("ActionBars", "crest", false)
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(not fold:IsShown(), "a fold queued as the crest fades out and back folds nothing")
	env.SetCombat(false)
	env.RunTimers()
	assert(ns.Slab.HubShown() and not fold:IsShown(), "nor once the crest shows again")
	Focused(4)
	Gone(env)
	assert(fold:IsShown() and fold.full:IsPlaying(), "the next readable departure folds again")
	Finish(fold.full)

	Focused(5)
	Slots.Set(env, "player", nil)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not fold:IsShown(), "a fold queued as the game starts hiding buffs folds nothing")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not fold:IsShown(), "and nothing folds when the restriction lifts")

	Focused(6)
	Gone(env)
	assert(fold:IsShown() and fold.full:IsPlaying(), "a readable departure folds")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(not fold:IsShown() and not fold.full:IsPlaying(), "a fold under way stops and hides as the game starts hiding buffs")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not fold:IsShown() and not fold.full:IsPlaying(), "and does not restart when the restriction lifts")
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
	Clean(env, K)
end

-- A stacked proc folds once, when its last stack goes: Heating Up losing a stack folds nothing, losing the buff folds the
-- rim's sigil.
do
	local env, K, _, orb = Mage(FIRE)
	local heat
	for _, proc in ipairs(orb.procs) do
		heat = #proc.fires == 3 and proc or heat
	end
	assert(heat, "the Fire mage's orb holds Heating Up's three stacks")
	local function Heat(count)
		Slots.Set(env, "player", { { id = 400625, auraInstanceID = 9, start = env._now, duration = 15, count = count } })
		env.RunTimers()
	end
	Heat(3)
	Heat(2)
	local side = K.Safe.Side(heat)
	assert(not (side.fold and side.fold:IsShown()), "a stack lost folds nothing")
	Gone(env)
	assert(side.fold and side.fold:IsShown() and side.fold.full:IsPlaying(), "Heating Up's last stack going folds its sigil")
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

-- At rest, out of combat with no target, the crest's shared flares are held still, but the great cooldown coming back is the
-- orb's own event: the orb's corona flashes in the tree's colour, and the shared flare stays still. Ready and spent both rest
-- with nothing running every frame.
do
	local env, K, ns, orb = Mage()
	env.SetTarget(false)
	env.RunTimers()
	assert(ns.Slab.Resting() and orb:IsVisible(), "no target out of combat: the crest rests with the orb shown")
	assert(Updating(orb) == 0, "ready at rest: nothing in the orb runs every frame")
	env.C_Spell.GetSpellCooldown = function(spell) return { isActive = spell == 12042, isOnGCD = false } end
	env.C_Spell.GetSpellCooldownDuration = function(spell) return spell == 12042 and { start = env._now, finish = env._now + 180 } or { start = 0, finish = 0 } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(orb.state == "spent" and Updating(orb) == 0, "spent at rest: nothing in the orb runs every frame")
	assert(orb.start == nil, "spending the cooldown flashes nothing")
	orb.flare.play:Stop()
	env._now = env._now + 181
	orb.timer:GetScript("OnCooldownDone")(orb.timer)
	local t = assert(orb.start, "the cooldown returning at rest draws the orb's corona")
	assert(orb.state == "ready" and t:IsShown() and t.full:IsPlaying() and R.Tint(t, K, "schoolArcane"), "which flashes in the tree's colour")
	assert(not orb.flare.play:IsPlaying(), "while the crest's shared flare stays still at rest")
	Finish(t.full)
	assert(Updating(orb) == 0, "and when it ends nothing runs every frame")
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
