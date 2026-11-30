-- test-actionbars-crest-ranged-effects.lua: a hunter's, mage's and warlock's crest pieces break out of the medal into the crest: on the crest and under Frames, at rest and with every piece lit, none is a spell or item icon or sits in a round socket frame (a medal disc, an orb or medal ring, a rune stone, a spire socket), save the hunter's and mage's cooldown rails, whose forged medals the crest plans ask for, and the mage's power orb, whose vessel fills the crest's opening; each piece takes its feed and shows its states: your damage over time a fuse down the right band whose head rides what is left and blinks in the aura's pandemic window, the Mark's reticle closing in on the left band, off the emblem as the crest plan asks, a mage's armor and Arcane Intellect mist clipped to its draining fill, drifting at Full and still at Calm, Off, rest and while auras are secret, Frost Nova's frost over the inner ring, a school's stacks as embers and a cooldown as an arc filling along the left band, a bag gem hanging from the band and charging when used, an interrupt's blade charging on the lower left, the demon's health and sigil on the left band and Demonic Sacrifice's fel flames, the torment spires burning their elements' auras over their steel drawn black, still at Calm, Off, rest and while auras are secret; each sits on its break-out seat; with auras secret in combat no event or ended cooldown touches a region under an engine aura button.
local R = dofile("Tools/regression/ranged_env.lua")
local Budget = dofile("Tools/regression/path_budget.lua")
local Png = dofile("Tools/regression/png.lua")
-- The socketed crest on staging 3e037a6be measured 229,200 addon instructions and 1,700 widget calls for a hundred unchanged
-- mage cooldown updates, and 46,100 and 2,000 for a hundred warlock pet health ticks, with this fixture; the mage's crest rail
-- then added its two seats' cooldown repaint, measured at 269,700 instructions, and the hunter's crest needs
-- (staging b107b6f0) added 2,400 to the mage's path there (226,800 to 229,200), measured on top of the rail at 271,900. The
-- mage's power orb then took the tree's great cooldown from the rail and added its fill, 274,900. The widest mage rail, four
-- seats, the trinket and six round medals on the second rail, measured 336,200 and 3,100. The rail's ready seats burn at Full
-- whether or not the crest rests, and each asks once per cooldown update whether its breath still plays, so with no target
-- these fixtures measure 1,900 calls for two seats and 4,100 for the widest rail's ten.
local BUDGET_COOLDOWN, BUDGET_RAIL, BUDGET_HEALTH = { 274900, 1900 }, { 336200, 4100 }, { 46100, 2000 }
local AB, Slots, New, Piece, Seated, Shown, Clean, Tint, Icons = R.AB, R.Slots, R.New, R.Piece, R.Seated, R.Shown, R.Clean, R.Tint, R.Icons
local Aura = R.Aura

local SHARED = { crestCooldowns = true, crestRail = true, crestOrb = true }
local LIGHT = {
	HUNTER = { player = { 14318 }, target = { 1130, 1978 }, pet = { 136 }, usable = { 2643 } },
	MAGE = { player = { 7302, 11426, 12536 }, target = { 116, 122, 22959 } },
	WARLOCK = { player = { 18789 }, target = { 172, 980, 348, 18265, 702 } },
}

-- Sockets(frame, files, found) -> found, listing every region under frame that draws a round socket frame's art.
local function Sockets(frame, files, found)
	for _, region in ipairs(frame._regions or {}) do
		local texture = region._type ~= "MaskTexture" and region._state and region._state.Texture
		if texture and files[texture[1]] then found[#found + 1] = files[texture[1]] end
	end
	for _, kid in ipairs(frame._kids or {}) do Sockets(kid, files, found) end
	return found
end

for class, light in pairs(LIGHT) do
	for _, frames in ipairs({ false, true }) do
		local env, K, ns = New(class, { frames = frames, trinket = true, bags = { [6265] = 2, [5512] = 1, [5514] = 1 }, pet = { max = 100, missing = 0 } })
		local files = {}
		for _, token in ipairs({ "dot", "medRing", "medEnamel", "medSlotSocket", "medSlotChecked", "orbRing", "trackerStone" }) do files[(K.Tokens.Texture(token))] = token end
		assert(next(ns.SlabTrackers.state.form.failed) == nil, class .. ": every seat builds")
		local rail = Seated(ns, "crestRail")
		if frames then
			assert(not rail and Seated(ns, "crestTrinkets"), class .. " under Frames: an on-use trinket in slot 13 stands in its own socket, with no rail")
		else
			assert(rail and rail.made.trinket and rail.made.trinket:IsShown() and not Seated(ns, "crestTrinkets"), class .. " on the crest: an on-use trinket in slot 13 stands on the class's rail")
		end
		assert(Seated(ns, "crestCooldowns"), class .. ": the update runs to the end and seats the cooldown row, one of its last rows")
		local function Check(state)
			local found, sockets = {}, {}
			for _, p in pairs(ns.SlabTrackers.state.form.pieces) do
				if p.spec.key ~= "crestRail" then Icons(p, found) end
				if not SHARED[p.spec.key] then Sockets(p, files, sockets) end
			end
			local at = class .. (frames and " under Frames" or " on the crest") .. ", " .. state
			assert(#found == 0, at .. ": every piece is an effect, never a spell or item icon (" .. table.concat(found, ", ") .. ")")
			assert(#sockets == 0, at .. ": every piece breaks out of its socket, no round socket frame (" .. table.concat(sockets, ", ") .. ")")
		end
		Check("at rest")
		for unit, ids in pairs(light) do
			local auras = {}
			for _, id in ipairs(unit ~= "usable" and ids or {}) do auras[#auras + 1] = { id = id, icon = 135000 + #auras, harmful = unit == "target", start = 0, duration = 30 } end
			if unit == "usable" then
				for _, id in ipairs(ids) do env._usable[id] = true end
			else
				Slots.Set(env, unit, auras)
			end
		end
		env._petSpells[19244] = true
		env._cooling[5514], env._cooling[5512] = { 0, 120 }, { 0, 120 }
		for _, event in ipairs({ "SPELL_UPDATE_USABLE", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN" }) do env.FireEvent(event) end
		env.FireEvent("UNIT_PET", "player")
		env.FireEvent("PLAYER_SWING", 2.8, 2)
		Check("every piece lit")
		Clean(env, K)
	end
end

-- Art(region) -> the file a lit region draws, a texture's or a status bar's.
local function Art(region)
	return ((region._barTexture or region)._state.Texture or {})[1]
end

-- Drawn(frame, file, add) -> the frame's own region drawing that file, additive or solid.
local function Drawn(frame, file, add)
	for _, region in ipairs(frame._regions) do
		local state = region._state or {}
		if state.Texture and tostring(state.Texture[1]):find(file, 1, true) and ((state.BlendMode or {})[1] == "ADD") == add then return region end
	end
end

-- Host(frame, file) -> the frame under frame whose own regions draw file unblended: a burning mark's socket and halo sit on the
-- mark's layer, while its fire and still burn on the aura slot's two copies.
local function Host(frame, file)
	if Drawn(frame, file, false) then return frame end
	for _, kid in ipairs(frame._kids or {}) do
		local found = Host(kid, file)
		if found then return found end
	end
end

-- Same(what, { r, g, b }, er, eg, eb): the expected colour last.
local function Same(what, rgb, er, eg, eb)
	assert(math.abs(rgb[1] - er) < 1e-4 and math.abs(rgb[2] - eg) < 1e-4 and math.abs(rgb[3] - eb) < 1e-4, what .. ": " .. table.concat(rgb, ", "))
end

-- Kinds(piece, field) -> how many different arts its lights draw in that field.
local function Kinds(p, field)
	local seen, n = {}, 0
	for _, lit in ipairs(p.lits) do
		local art = lit[field or "art"] and Art(lit[field or "art"])
		if art and not seen[art] then seen[art], n = true, n + 1 end
	end
	return n
end

-- Seat(ns, piece) -> the piece's centre from the hub's, in hub units.
local function Seat(ns, p)
	local _, _, _, x, y = p:GetPoint()
	local s = p:GetEffectiveScale() / ns.Slab.hub:GetEffectiveScale()
	return x * s, y * s
end

-- At(ns, piece, x, y) -> whether the piece sits there, in hub units; Near(ns, piece, r, angle) the same in polar terms.
local function At(ns, p, ax, ay)
	local x, y = Seat(ns, p)
	return math.abs(x - ax) < 1.5 and math.abs(y - ay) < 1.5
end

local function Near(ns, p, r, angle)
	return At(ns, p, r * math.cos(math.rad(angle)), r * math.sin(math.rad(angle)))
end

-- Pandemic(env, unit, aura) feeds the aura again inside its pandemic window.
local function Pandemic(env, unit, aura)
	aura.pandemic = true
	Slots.Set(env, unit, { aura })
end

do
	local env, K, ns = New("HUNTER", { known = { 13165, 13163, 5118, 13159, 20043, 13161, 415423, 1978, 3034, 3043, 19386, 24118, 3674, 13795, 1130, 883, 2643 }, pet = { max = 100, missing = 40, mood = 3 } })
	local aspect, sting, mark, pet, shot = Piece(ns, "crestAspect"), Piece(ns, "crestSting"), Piece(ns, "crestMark"), Piece(ns, "crestPet"), Piece(ns, "crestShot")
	assert(#aspect.lits == 7 and Kinds(aspect) == 7, "each Aspect lights its own sigil: hawk, crescents, paw, pack, leaf, claws, coil")
	assert(#sting.lits == 7 and Kinds(sting, "mark") == 7, "each Sting, Lacerate, Black Arrow and Immolation Trap's burn carries its own mark at the fuse's head")
	assert(Near(ns, aspect, 73, 228) and At(ns, mark, -56, 0) and At(ns, shot, 0, 0), "the Aspect perches on the lower left, the Mark on the left band and the shots over the emblem")
	assert(At(ns, sting, 64, 0) and At(ns, pet, 42, -46), "the fuse burns down the right band and the pet's light runs along the lower right band")
	local serpent = { id = 1978, harmful = true, start = 0, duration = 15 }
	Slots.Set(env, "target", { serpent })
	local lit = sting.lits[1]
	assert(lit:IsShown() and not sting.lits[3]:IsShown() and lit._durationBar[1] == lit.art and lit.art:GetOrientation() == "VERTICAL", "Serpent Sting's fuse is a duration bar burning down the band")
	local copy = lit.mark:GetParent():GetParent()
	assert(copy == lit.lights.flame and Shown(copy, copy.flare.play) and Shown(lit, lit.loop), "the fuse's mark ignites on its burning copy and its head flickers as the engine's animations")
	assert(Aura(lit.mark, "Glyphs\\Serpent"), "the serpent burns as its own aura, its colour baked from Serpent Sting's green rather than tinted")
	local burn, seat = lit.head._kids[1], lit.head._kids[2]
	assert(#lit._regions + #lit.head._regions == 0 and #burn._regions == 1 and #burn._kids == 0, "the head's flicker holds the flame alone")
	-- A Sting's mark cannot be read at 16 units over the ring's runes, so it draws at 24 units,
	-- moved 14 units in from the fuse onto a dark shade, steady while the flame flickers; at that size the gold rule applies.
	local whole = Host(lit.head, "Socket.png")
	local body = Drawn(whole, "Socket.png", false)
	assert(body.units == 24 and select(4, seat:GetPoint(1)) == -14 and whole:GetParent() == seat, "Serpent Sting's mark is 24 units, 14 in from the fuse's head")
	Same("its socket is gold, coinGold f0c75e", { body:GetVertexColor() }, 0xf0 / 255, 0xc7 / 255, 0x5e / 255)
	Same("its halo is the Sting's colour, schoolNature 6fdc5a", { Drawn(whole, "Glow.png", true):GetVertexColor() }, 0x6f / 255, 0xdc / 255, 0x5a / 255)
	assert(#seat._regions == 2 and Drawn(seat, "Glow.png", false) and not Drawn(seat, "Glow.png", true), "its socket stands on a soft dark shade, not a lit halo")
	assert(lit.mark.units == 24 and copy.flare.play:GetParent() == lit.mark:GetParent(), "the aura fills the socket and the ignition grows the whole burning mark")
	-- The bloom review (settled): the socket grows with its light, both from the same peak.
	local function Peak(group)
		return group._anims[1]._type == "Scale" and group._anims[1]._state.ScaleFrom[1]
	end
	-- The socket that grows is a copy of the body on the flame copy's own seat, under its fire, so the bloom grows it and its gate hides it with
	-- the light; the shared socket never animates, so a bloom masked under hidden values leaves no socket growing under the still.
	local function Grows(flare, under, peak)
		local socket = flare.socket
		return socket ~= nil and socket:GetParent() == flare.play:GetParent() and socket._state.DrawLayer[1] == "ARTWORK" and socket._state.DrawLayer[2] == -1
			and tostring(socket._state.Texture[1]):find("Socket.png", 1, true) and socket.units == under.units and Peak(flare.play) == peak
			and select(1, socket:GetVertexColor()) == select(1, under:GetVertexColor()) and select(3, socket:GetVertexColor()) == select(3, under:GetVertexColor())
			and #(under:GetParent()._groups or {}) == 0
	end
	assert(Grows(copy.flare, body, 1.5), "the ignition grows a copy of the Sting's gold socket with its light from the same 1.5 peak, and the shared socket holds still")
	Same("Wyvern Sting's halo is schoolFire ff8a3d, apart from Black Arrow's violet", { Drawn(Host(sting.lits[4].head, "Socket.png"), "Glow.png", true):GetVertexColor() }, 0xff / 255, 0x8a / 255, 0x3d / 255)
	Same("Black Arrow's halo is schoolShadow 9d7bff", { Drawn(Host(sting.lits[6].head, "Socket.png"), "Glow.png", true):GetVertexColor() }, 0x9d / 255, 0x7b / 255, 0xff / 255)
	assert(aspect.rest:GetAlpha() == 0.85, "an unlit forged Aspect rests at 0.85 so its outline shows on the ring")
	-- The unlit mark never hides, so a lit Aspect other than the Hawk blacks it out; the backing must hold still while the figure breathes and blooms.
	local function Backing(slot)
		for _, kid in ipairs(slot._kids) do
			local t = Drawn(kid, "Hawk.png", false)
			if t and t:GetVertexColor() == 0 then return t, kid end
		end
	end
	local monkey = aspect.lits[2]
	local cover, steady = Backing(monkey)
	local figure = monkey.art:GetParent()
	assert(cover and cover.units == 35, "a lit Monkey blacks out the unlit hawk behind it at its 35 units (the 28-unit perch at the look's 1.25)")
	Same("the backing is black", { cover:GetVertexColor() }, 0, 0, 0)
	assert(select(4, cover:GetVertexColor()) == 1 and cover:GetAlpha() == 1 and steady:GetAlpha() == 1, "and opaque")
	assert(steady:GetParent() == monkey and steady ~= figure and steady ~= figure:GetParent(), "it sits on the aura slot itself, outside the breathing light and the blooming figure")
	assert(not Backing(aspect.lits[1]) and not Drawn(aspect.lits[1].art:GetParent(), "Monkey.png", false), "the lit Hawk covers the unlit hawk itself and draws no backing")
	-- The captain's answer on the plan: a lit mark is a gold body with the spell's colour as a halo behind it (24 units and above).
	Slots.Set(env, "player", { { id = 415423, start = 0 } })
	local viper = aspect.lits[7]
	local cast, burning = Host(viper, "Socket.png"), viper.art:GetParent():GetParent()
	Same("Aspect of the Viper's socket is gold, coinGold f0c75e", { Drawn(cast, "Socket.png", false):GetVertexColor() }, 0xf0 / 255, 0xc7 / 255, 0x5e / 255)
	Same("its halo is the spell's colour, magic 5aa9ff", { Drawn(cast, "Glow.png", true):GetVertexColor() }, 0x5a / 255, 0xa9 / 255, 0xff / 255)
	assert(viper:IsShown() and Aura(viper.art, "Glyphs\\Viper") and burning.flare.play:GetParent() == viper.art:GetParent(), "the lit pass is the coil's aura in its socket and the landing grows the whole burning mark")
	assert(Grows(burning.flare, Drawn(cast, "Socket.png", false), 1.2), "the landing grows a copy of the Aspect's gold socket with its light from the same 1.2 peak, and the shared socket holds still")
	Slots.Set(env, "player", nil)
	assert(lit._pandemicAnimations[1] == lit.flicker and not lit.flicker:IsPlaying(), "the ending blink waits for the pandemic window")
	Pandemic(env, "target", serpent)
	assert(lit.flicker:IsPlaying(), "inside the pandemic window the fuse blinks")
	local hunters = { id = 1130, harmful = true, start = 0, duration = 120 }
	Slots.Set(env, "target", { hunters })
	assert(mark.lit:IsShown() and not lit:IsShown() and mark.lit._pandemicAnimations[1] == mark.lit.flicker, "Hunter's Mark lights the reticle on the left band")
	Pandemic(env, "target", hunters)
	assert(mark.lit.flicker:IsPlaying(), "the Mark blinks at its end")
	local alpha, w = Png.Alpha(Art(mark.lit.art):gsub("\\", "/"):match("Media/.+$"))
	assert(alpha(w / 2, w / 2) > 128, "the reticle has an eye at its centre")
	env.FireEvent("UNIT_PET", "player")
	assert(pet.pet:IsShown() and not pet.feed, "a happy pet's light shows no mark at its end")
	local mend = pet.lits[#pet.lits]
	assert(mend.loops[1]:GetParent():GetAlpha() > 0, "Mend Pet's motes show with no animation running")
	for _, each in ipairs(aspect.lits) do
		local held = each.art:GetParent():GetParent()
		assert(#each._regions == 0 and not each.awake and Shown(held, held.flare.play), "each Aspect's sigil blooms itself on its burning copy as it lands, with no extra glow or flare")
	end
	K.Options.Write("ActionBars", "crestSting", false)
	assert(not sting:IsShown() and mark.lit:IsShown(), "Your Sting off puts the fuse out alone")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = { 13163, 19306, 1495, 2643, 20900 } })
	env.SetTarget(true)
	local shot = Piece(ns, "crestShot")
	env._usable[2643] = true
	env.FireEvent("SPELL_UPDATE_USABLE")
	local multi = shot.shots[shot.spec.shots[2643]]
	assert(multi:IsShown() and #multi._regions == 10 and shot.flare == multi and multi.play:IsPlaying(), "Multi-Shot ready rises three arrows up the emblem")
	for _, angle in ipairs({ 105, 90, 75 }) do
		local fire, body = Drawn(multi, "Figures\\Arrow" .. angle .. ".png", true), Drawn(multi, "PipArrow" .. angle .. ".png", false)
		local r, g, b = body:GetVertexColor()
		-- The first shot is drawn after the piece was sized, so its layer sizes itself: one stub pixel is one unit,
		-- so the 80-unit emblem's arrows snap to 80 by 80.
		assert(body:GetWidth() == 80 and body:GetHeight() == 80, "the arrow at " .. angle .. " degrees is drawn at the emblem's size, not left unsized")
		assert(fire and fire.loop._anims[1]._type == "FlipBook" and r + g + b == 0, "each arrow at " .. angle .. " degrees burns its aura over its own figure drawn black")
	end
	-- Multi-Shot must read as three arrows, as the flat figures did: three additive glows over one another
	-- merge into one bright column, so each black figure covers the glows drawn before it, the centre arrow last.
	local under
	for _, angle in ipairs({ 105, 75, 90 }) do
		local fire = Drawn(multi, "Figures\\Arrow" .. angle .. ".png", true)
		local _, body = Drawn(multi, "PipArrow" .. angle .. ".png", false):GetDrawLayer()
		local _, glow = fire:GetDrawLayer()
		local _, still = fire.still:GetDrawLayer()
		assert(body < glow and glow == still and (under == nil or under < body), "the arrow at " .. angle .. " degrees covers the glows under it and burns over its own figure")
		under = glow
	end
	env._usable[19306] = true
	env.FireEvent("SPELL_UPDATE_USABLE")
	local counter = shot.shots[shot.spec.shots[19306]]
	assert(counter:IsShown() and not multi:IsShown() and Art(counter._regions[2]):find("Counter"), "Counterattack after a parry crosses two crimson blades over the emblem")
	assert(shot.flare == counter and counter.play:IsPlaying() and #AB.W.Calls(counter.play, "Play") == 1, "the parry's opening double-flashes even with Multi-Shot already up")
	-- The aura plan loads a picture only when it is needed: a shot draws its layer the first time it comes up.
	assert(shot.shots[shot.spec.shots[1495]] == nil and shot.shots[shot.spec.shots[19434]] == nil, "Mongoose Bite and Aimed Shot, not yet ready, have no layer and no sheet")
	assert(Drawn(counter, "Counter.png", false).units == 36, "the forged shots' solid bodies are 36 units, 0.45 of the 80-unit emblem, so its painting shows round them")
	local writes = #AB.W.Calls(counter, "Show") + #AB.W.Calls(counter, "Hide") + #AB.W.Calls(multi, "Show") + #AB.W.Calls(multi, "Hide")
	for _ = 1, 50 do
		env.FireEvent("SPELL_UPDATE_USABLE")
		env.FireEvent("SPELL_UPDATE_COOLDOWN")
	end
	local after = #AB.W.Calls(counter, "Show") + #AB.W.Calls(counter, "Hide") + #AB.W.Calls(multi, "Show") + #AB.W.Calls(multi, "Hide")
	assert(after == writes, "unchanged shots repaint nothing (" .. after - writes .. " writes)")
	env._usable[19306], env._usable[2643], env._usable[1495] = false, false, true
	env.FireEvent("SPELL_UPDATE_USABLE")
	local bite = shot.shots[shot.spec.shots[1495]]
	assert(bite and bite:IsShown() and shot.flare == bite and Drawn(bite, "Mongoose.png", false).units == 36, "Mongoose Bite draws its layer when it first comes up, sized like the other forged shots")
	local body = Drawn(bite, "Mongoose.png", false)
	assert(body:GetWidth() == 36 and body:GetHeight() == 36, "Mongoose Bite's body snaps to 36 by 36 when it is first drawn")
	Clean(env, K)
end

do
	local env, K, ns = New("HUNTER", { known = { 2973, 3044 } })
	env.SetTarget(true)
	local raptor, arcane = Piece(ns, "crestAspect", 2), Piece(ns, "crestPet", 2)
	assert(At(ns, raptor, 0, 0) and At(ns, arcane, 0, 0) and raptor.ready:GetAlpha() == 0 and not raptor.rest:IsShown(),
		"before the Aspect and the pet, Raptor Strike and Arcane Shot flash over the emblem and hold nothing there")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not raptor.ready:IsShown() and AB.W.LastCall(raptor.timer, "SetCooldownFromDurationObject") and raptor.timer._state.DrawSwipe[1] == false,
		"a strike on cooldown runs an unseen timer, no ring round the emblem")
	raptor.timer:GetScript("OnCooldownDone")(raptor.timer)
	assert(raptor.ready:IsShown() and raptor.flare.play:IsPlaying(), "and flashes the moment it is ready")
	-- The approved plan for the crest marks puts the flash under the forged rule: the flash is all a strike shows on the crest.
	-- The KSTY-51 plan makes it the talon's aura: a bare figure burns over its own dark silhouette, its cell wider than the figure so its flames have room.
	local talon = Drawn(raptor.flare, "Auras\\Glyphs\\Raptor.png", true)
	assert(talon and Aura(talon, "Glyphs\\Raptor") and math.abs(talon.units - 41.4 * 1.25) < 1e-6, "Raptor Strike's flash is the talon's aura")
	Same("over the talon's own figure in black", { Drawn(raptor.flare, "Glyphs\\Raptor.png", false):GetVertexColor() }, 0, 0, 0)
	Same("haloed in its colour, gilt d3b574", { Drawn(raptor.flare, "Glow.png", true):GetVertexColor() }, 0xd3 / 255, 0xb5 / 255, 0x74 / 255)
	assert(math.abs(Drawn(raptor.flare, "Glyphs\\Raptor.png", false).units - 41.4) < 1e-6, "at 41.4 units (the 36-unit flash at the orb look's 1.15), so the painted emblem shows round it")
	assert(#arcane.flare._regions == 1 and arcane.flare._regions[1]._state.BlendMode[1] == "ADD", "Arcane Shot's flat orb still flashes as one additive texture")
	Same("in white, not its spell's colour", { arcane.flare._regions[1]:GetVertexColor() }, 1, 1, 1)
	Clean(env, K)
end

do
	local env, K, ns = New("MAGE", { known = { 168, 6117, 759, 2139, 122, 11958, 11095 } })
	local armor, counter, frozen, fire, gem = Piece(ns, "crestArmor"), Piece(ns, "crestCounterspell"), Piece(ns, "crestFrozen"), Piece(ns, "crestSchool"), Piece(ns, "crestManaGem")
	assert(Near(ns, counter, 73, 228) and Near(ns, gem, 80, 312), "Counterspell's blade thrusts through the lower left; the mana gem hangs from the lower right")
	assert(At(ns, armor, -37, 51) and At(ns, frozen, 0, -39), "the armor grows along the upper left band; the frost lies over the inner ring")
	local ice = { id = 7302, start = 0, duration = 1800 }
	Slots.Set(env, "player", { ice })
	local frost = armor.lits[1]
	assert(frost:IsShown() and not armor.lits[2]:IsShown() and frost._durationBar[1] == frost.art and frost.art:GetReverseFill() and frost.art:GetOrientation() == "HORIZONTAL",
		"Ice Armor's frost mist is a duration bar that shortens from the far end")
	assert(Shown(frost, frost.loops[1]) and Art(frost.art):find("ArmorFrost"), "the frost mist grows in on apply")
	Pandemic(env, "player", ice)
	assert(frost.flicker:IsPlaying(), "the armor blinks as it runs out")
	Slots.Set(env, "player", { { id = 22782, start = 0, duration = 1800 } })
	assert(armor.lits[2]:IsShown() and not frost:IsShown() and Art(armor.lits[2].art):find("ArmorArcane"), "Mage Armor grows its own arcane mist")
	assert(counter.spec.look == "shard" and counter.bar and counter.bar:GetStatusBarTexture()._state.Desaturated ~= true, "Counterspell is a crystal blade in its own colours")
	Slots.Set(env, "target", { { id = 122, harmful = true, start = 0, duration = 8 } })
	assert(frozen.lit:IsShown() and frozen.lit._durationBar[1] == frozen.lit.art and Art(frozen.lit.art):find("Frost") and frozen.lit.art._state.FillStyle[1] == "CENTER",
		"your Frost Nova frosts the inner ring and recedes to its lowest point with its time, no hard cut along the rim")
	for _, count in ipairs({ 1, 3, 5 }) do
		Slots.Set(env, "target", { { id = 22959, harmful = true, start = 0, duration = 30, count = count } })
		local lit = 0
		for _, part in ipairs(fire.parts) do
			if part._count then
				local _, high = part:GetMinMaxValues()
				lit = lit + (env.Reveal(part:GetValue()) >= high and 1 or 0)
			end
		end
		assert(lit == count, count .. " stacks of Fire Vulnerability light " .. count .. " embers along the left band (" .. lit .. ")")
	end
	local vulnerable = { id = 22959, harmful = true, start = 0, duration = 30, count = 5 }
	Slots.Set(env, "target", { vulnerable })
	Pandemic(env, "target", vulnerable)
	local blinking = 0
	for _, each in ipairs(fire.lits) do blinking = blinking + (each.flicker and each.flicker:IsPlaying() and 1 or 0) end
	assert(blinking == 5, "the five embers blink as Fire Vulnerability runs out (" .. blinking .. ")")
	Clean(env, K)
end

-- A cooldown sigil must read on its medal's face. The KSTY-51 plan makes it the sigil's own aura, burning over its figure in black.
do
	local env, K, ns = New("HUNTER", { known = { 3045 } })
	K.Options.Write("ActionBars", "crestRail", false)
	K.Options.Write("ActionBars", "crestOrb", false)
	local volley = Piece(ns, "crestCooldowns").sigils[1]
	Same("Rapid Fire's sigil stands in black under its light", { Drawn(volley, "Sigils\\Volley.png", false):GetVertexColor() }, 0, 0, 0)
	local fire
	for _, region in ipairs(volley.flame._regions or {}) do
		fire = fire or region.loop and region
	end
	assert(fire and Aura(fire, "Sigils\\Volley") and Aura(fire.still, "Sigils\\Volley"), "and burns as its aura on the sigil's burning copy")
	Clean(env, K)
end

-- The approved plan burns the mage's and warlock's marks as looping auras: Polymorph's fuse head seats its sheep on the empty
-- socket as the hunter's sting does, and Arcane Power's cooldown sigil burns its own sheet.
do
	local env, K, ns = New("MAGE", { known = { 118, 12042 } })
	Slots.Set(env, "target", { { id = 118, harmful = true, start = 0, duration = 50 } })
	local lit = Piece(ns, "crestYourSpell", 3).lit
	local socket = #Sockets(lit.head, { [(K.Tokens.Texture("auraSocket"))] = "auraSocket" }, {}) == 1
	assert(lit:IsShown() and lit.mark.loop and Art(lit.mark) == (K.Tokens.Texture("auraGlyphPolyCurl")) and socket, "Polymorph's head burns the sheep's aura over the empty socket")
	assert(lit.mark:GetParent():GetParent() == lit.lights.flame and lit.mark.still:GetParent():GetParent() == lit.lights.calm,
		"the head's fire and still burn on the fuse slot's two gated copies, so a motion level chosen under hidden values swaps them at once")
	-- A fresh Polymorph replacing the last one while the fuse stays lit blooms the head again, as the assigned flare always did.
	local copy = lit.mark:GetParent():GetParent()
	local cue = copy.flare and copy.flare.play or {}
	if copy.flare then cue:Stop() end
	Slots.Set(env, "target", { { id = 12826, harmful = true, start = 0, duration = 50 } })
	assert(copy:IsShown() and copy.flare and cue:IsPlaying(), "a Polymorph replaced without the fuse hiding blooms the head's burning sheep again")
	local arcane = Piece(ns, "crestCooldowns").sigils[1]
	local function Fire()
		for _, region in ipairs(arcane.flame._regions) do
			if region.loop then return region end
		end
	end
	assert(not Fire(), "while the mage's power orb holds Arcane Power, the rim's copy of its sigil loads no sheet")
	K.Options.Write("ActionBars", "crestOrb", false)
	assert(not Fire(), "while the mage's rail seats Arcane Power, the rim's copy of its sigil loads no sheet")
	K.Options.Write("ActionBars", "crestRail", false)
	local fire = Fire()
	assert(fire and Art(fire) == (K.Tokens.Texture("auraSigilArcane")), "with the rail off, Arcane Power's sigil burns its own aura")
	Clean(env, K)
end

-- The approved plan loads each sheet only once its spell is known, and learning another spell later loads that one too:
-- one summon, curse, Torment and cooldown known at first, then a second of each learned.
do
	local env, K, ns = New("WARLOCK", { known = { 688, 702, 172, 6229 }, pet = { max = 100, missing = 0 } })
	env.SetTarget(true)
	env.RunTimers()
	local demon, curse, spires, rim = Piece(ns, "crestDemon"), Piece(ns, "crestCurse"), Piece(ns, "crestTorments"), Piece(ns, "crestCooldowns")
	local function Sigil(name)
		for _, button in ipairs(rim.sigils) do
			if button.family.sigil == name then
				for _, region in ipairs(button.flame._regions) do
					if region.loop then return Art(region) end
				end
				return false
			end
		end
	end
	local function Loaded()
		return demon.marks.glyphVoidwalker ~= nil, curse.lits[2].mark ~= nil, spires.spires[3].rune ~= nil, Sigil("Void")
	end
	assert(demon.marks.glyphImp and curse.lits[1].mark and spires.spires[1].rune and Sigil("Shade") == (K.Tokens.Texture("auraSigilShade")),
		"the known summon, curse, Torment and cooldown load their sheets")
	local voidwalker, recklessness, immolate, void = Loaded()
	assert(not voidwalker and not recklessness and not immolate and not void, "an unknown summon, curse, Torment or pet cooldown loads no sheet")
	-- Recklessness is already on the target when it is learned, so its slot has no new show edge: its prepared sheet must
	-- start without another cast.
	Slots.Set(env, "target", { { id = 704, harmful = true, start = 0, duration = 120 } })
	R.Learn(env, 697, 704, 348)
	voidwalker, recklessness, immolate, void = Loaded()
	assert(voidwalker and recklessness and immolate and void == (K.Tokens.Texture("auraSigilVoid")),
		"learning a summon, a curse and a Torment loads their sheets, and the Voidwalker's Sacrifice sigil with its summon")
	local reckless = curse.lits[2]
	assert(reckless:IsShown() and reckless.mark:IsVisible() and reckless.mark.loop:IsPlaying(), "the learned curse already on the target burns its sheet at once")
	Slots.Set(env, "target", { { id = 348, harmful = true, start = 0, duration = 15 } })
	local rune = spires.spires[3].rune
	assert(rune:IsVisible() and rune.loop:IsPlaying(), "the learned Immolate lights its spire and burns its foot's sheet")
	-- The Torments have twin faces for instant motion; a foot learned after they were built still burns once, on the face that shows.
	local burning = 0
	local function Count(frame)
		for _, region in ipairs(frame._regions or {}) do
			if region.loop and Art(region) == Art(rune) and region:IsVisible() then burning = burning + 1 end
		end
		for _, kid in ipairs(frame._kids or {}) do Count(kid) end
	end
	for _, face in ipairs({ spires, unpack(spires.twins or {}) }) do Count(face) end
	assert(spires.twins and burning == 1, "the learned Immolate's foot burns once across the Torments and their twins (" .. burning .. ")")
	env._petSpells[3716] = true
	env.FireEvent("UNIT_PET", "player")
	assert(demon.marks.glyphVoidwalker:IsVisible() and demon.marks.glyphVoidwalker.fire.loop:IsPlaying(), "the learned Voidwalker, summoned, burns its own green sheet on the pet's sigil")
	-- The approved crest plan's Blender pieces live on the ring, never in a coin: no warlock mark burns over the aura kit's socket.
	-- Immolate's foot (the third spire, its lit and its burning FireTongue) is a mark the ranged crests share, so it is left to that piece.
	local coins = 0
	local function Coins(frame)
		local socket, shared = false, false
		for _, region in ipairs(frame._regions or {}) do
			local art = tostring(Art(region))
			socket = socket or art:find("Auras\\Socket.png", 1, true) ~= nil
			shared = shared or art:find("FireTongue.png", 1, true) ~= nil
		end
		if socket and not shared then coins = coins + 1 end
		for _, kid in ipairs(frame._kids or {}) do
			if kid ~= spires.lits[3] then Coins(kid) end
		end
	end
	for _, piece in ipairs({ demon, curse, spires }) do Coins(piece) end
	assert(coins == 0, "the demon, curse and torment marks burn bare on the ring, over no socket (" .. coins .. ")")
	Slots.Set(env, "player", { { id = 7812, start = 0, duration = 30 } })
	local fire
	for _, button in ipairs(rim.sigils) do
		for _, region in ipairs(button.family.sigil == "Void" and button.flame._regions or {}) do
			fire = fire or region.loop and region
		end
	end
	assert(fire:IsVisible() and fire.loop:IsPlaying(), "the Voidwalker's Sacrifice burns its learned sigil")
	assert(not demon.fel[2].seat, "without Demonic Sacrifice no sacrificed demon's sheet loads")
	R.Learn(env, 18788)
	assert(demon.fel[1].seat and demon.fel[2].seat and not demon.fel[3].seat, "learning Demonic Sacrifice loads the known demons' violet sheets only")
	env._pet = nil
	env.FireEvent("UNIT_PET", "player")
	Slots.Set(env, "player", { { id = 18790, start = 0, duration = 1800 } })
	local violet = demon.fel[2].seat
	assert(demon.fel[2]:IsShown() and violet.fire:IsVisible() and violet.fire.loop:IsPlaying() and Art(violet.fire) == (K.Tokens.Texture("auraGlyphVoidwalkerFel")),
		"the Voidwalker sacrificed after Demonic Sacrifice is learned burns its violet sheet on the band")
	Clean(env, K)
end

-- The approved plan burns the mage's ChillShard as an aura wherever it is drawn: each Winter's Chill ember is the sheet,
-- clipped to the engine-fed stack bar so the count still lights one ember per stack.
do
	local env, K, ns = New("MAGE", { known = { 11180 } })
	local chill = Piece(ns, "crestSchool", 2)
	local embers = {}
	for _, part in ipairs(chill.parts) do
		if part._count then embers[#embers + 1] = part end
	end
	local ember = embers[1]
	local clip = ember and ember.aura and ember.aura:GetParent():GetParent()
	assert(#embers == 5 and ember.aura and ember.aura.loop and Art(ember.aura) == (K.Tokens.Texture("auraGlyphChillShard")) and ember:GetStatusBarTexture():GetAlpha() == 0
		and clip:DoesClipChildren() and select(2, clip:GetPoint(1)) == ember:GetStatusBarTexture(), "each Winter's Chill ember burns the ChillShard aura clipped to its stack bar")
	for _, count in ipairs({ 2, 5 }) do
		Slots.Set(env, "target", { { id = 12579, harmful = true, start = 0, duration = 15, count = count } })
		local lit = 0
		for _, part in ipairs(embers) do
			local _, high = part:GetMinMaxValues()
			lit = lit + (env.Reveal(part:GetValue()) >= high and 1 or 0)
		end
		assert(lit == count, count .. " stacks of Winter's Chill fill " .. count .. " embers (" .. lit .. ")")
	end
	Clean(env, K)
end

do
	local env, K, ns = New("MAGE", { known = { 1326079 } })
	local arc = Piece(ns, "crestSchool", 3)
	env.SetTarget(true)
	assert(At(ns, arc, -64, 0) and arc.ready:IsShown() and arc.bar:GetOrientation() == "VERTICAL", "Arcane Wrath ready: a full arc on the left band with its orb at the tip")
	env.C_Spell.GetSpellCooldown = function() return { isActive = true, isOnGCD = false } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not arc.ready:IsShown() and AB.W.LastCall(arc.bar, "SetTimerDuration"), "cast, the arc empties and fills again over its cooldown")
	arc.timer:GetScript("OnCooldownDone")(arc.timer)
	assert(arc.ready:IsShown() and arc.flare.play:IsPlaying(), "ready, the orb flares at the tip")
	Clean(env, K)
end

do
	local env, K, ns = New("WARLOCK", { known = { 688, 691, 6201, 18788, 702, 17962, 2362 }, pet = { max = 100, missing = 25 } })
	local demon, stone, curse = Piece(ns, "crestDemon"), Piece(ns, "crestHealthstone"), Piece(ns, "crestCurse")
	assert(At(ns, demon, -64, 0) and demon.pet:IsShown() and demon.health:GetOrientation() == "VERTICAL" and demon.health:GetReverseFill(), "the demon's health lights the left band from the top")
	assert(env.Reveal(demon.health:GetValue()) == 75 and demon.sigil:IsShown(), "its health is the engine's value, under the demon's sigil")
	-- The approved plan loads a mark's sheet only for a spell the character knows: no Voidwalker summon known, no Voidwalker sheet.
	assert(demon.marks.glyphImp and not demon.marks.glyphImp:IsShown() and demon.marks.glyphFangs and not demon.marks.glyphVoidwalker
		and demon.fel[1].seat and demon.fel[4].seat and not demon.fel[2].seat and not demon.fel[3].seat,
		"only the known demons' sigils and sacrifice sigils load, waiting hidden until their demon is out")
	local horns = demon.marks.glyphHornsPet
	assert(horns:IsVisible() and horns.fire and Art(horns.fire) == (K.Tokens.Texture("auraGlyphHornsPet")), "no demon out: the horns burn in the pet's green light")
	env._petSpells[3110] = true
	env.FireEvent("UNIT_PET", "player")
	local imp = demon.marks.glyphImp
	assert(imp:IsVisible() and not horns:IsShown() and Art(imp.fire) == (K.Tokens.Texture("auraGlyphImp")), "an Imp out burns the Imp's green sigil in place of the horns")
	assert(Near(ns, stone, 80, 312), "the Healthstone hangs from the lower right")
	assert(not stone.lit:IsShown() and not stone.rest:IsVisible() and stone.bail:IsVisible() and Art(stone.bail):find("Bail"), "no Healthstone: the empty bail hangs there")
	env._bags[5512] = 1
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(stone.lit:IsShown() and stone.ready:IsShown() and Tint(stone.lit.glow, K, "friendly"), "a Healthstone in the bags hangs a green gem")
	local count, cooldown = env.C_Item.GetItemCount, env.C_Item.GetItemCooldown
	local reads = 0
	env.C_Item.GetItemCount = function(...) reads = reads + 1 return count(...) end
	env.C_Item.GetItemCooldown = function(...) reads = reads + 1 return cooldown(...) end
	env._cooling[5512] = { 100, 120 }
	env.FireEvent("BAG_UPDATE_COOLDOWN")
	assert(not stone.ready:IsShown() and AB.W.LastCall(stone.timer, "SetCooldown"), "a used Healthstone goes dark and its ring charges")
	assert(reads <= 14, "one bag scan per bag cooldown (" .. reads .. " reads)")
	env.C_Item.GetItemCount, env.C_Item.GetItemCooldown = count, cooldown
	K.Options.Write("Medallions", "motion", "full")
	env.SetTarget(true)
	assert(demon.bob:IsPlaying(), "awake, the demon's sigil bobs")
	K.Options.Write("Medallions", "motion", "calm")
	assert(not demon.bob:IsPlaying(), "Calm holds the sigil still")
	env._pet = nil
	env.FireEvent("UNIT_PET", "player")
	Slots.Set(env, "player", { { id = 18792, start = 0, duration = 1800 } })
	local sacrifice = demon.lit
	assert(sacrifice:IsShown() and sacrifice._durationBar[1] == sacrifice.art and Art(sacrifice.art):find("RimLeft"), "Demonic Sacrifice burns fel flames along the left band, its rim line draining")
	local fel = {}
	for _, slot in pairs(sacrifice.lights.flame.container._slots) do
		for _, kid in ipairs(slot.frame:IsShown() and slot.frame._kids or {}) do
			for _, region in ipairs(kid._regions or {}) do
				if region.loop then fel[#fel + 1] = Art(region) end
			end
		end
	end
	assert(#fel == 1 and fel[1] == (K.Tokens.Texture("auraGlyphFangsFel")) and not demon.pet:IsShown(), "the sacrificed Felhunter's sigil burns its fel violet aura on the band")
	env._pet = { max = 100, missing = 25 }
	Slots.Set(env, "target", { { id = 702, harmful = true, start = 0, duration = 120 } })
	assert(curse.lits[1]:IsShown() and curse.lits[1]._durationBar[1] == curse.lits[1].art and At(ns, curse, 64, 0), "your Curse of Weakness burns its fuse down the right band")
	env._petSpells[19244] = true
	env.FireEvent("UNIT_PET", "player")
	local lock = Seated(ns, "crestSpellLock")
	assert(lock.spec.look == "blade" and lock.bar and Near(ns, lock, 73, 228), "a Felhunter's Spell Lock is a blade through the lower left that charges over its cooldown")
	Clean(env, K)
	local fenv, FK, fns = New("WARLOCK", { frames = true, trinket = true, known = { 688, 6201, 17962, 2362 }, pet = { max = 100, missing = 0 } })
	local jewel, well, trinket, fdemon = Piece(fns, "crestConflagrate"), Piece(fns, "crestFiveSecond"), Seated(fns, "crestTrinkets"), Piece(fns, "crestDemon")
	assert(jewel.bar and well.timer and trinket.bar, "under Frames Conflagrate and the trinket are jewels and the five-second rule a ring, as every class's")
	assert(fdemon.units == 26 and fdemon.health and fdemon.sigil, "under Frames the demon's light and sigil stand free in the row")
	Clean(fenv, FK)
	local tenv, TK, tns = New("WARLOCK", { known = { 172, 980, 348, 18265 } })
	local spires = Piece(tns, "crestTorments")
	local immolate = { id = 348, harmful = true, start = 0, duration = 15 }
	Slots.Set(tenv, "target", { immolate })
	Pandemic(tenv, "target", immolate)
	assert(spires.lits[3].flicker and spires.lits[3].flicker:IsPlaying() and not spires.lits[1].flicker:IsPlaying(), "Immolate's spire blinks as it runs out")
	Clean(tenv, TK)
end

-- Frames stands the crest's own objects in the row, sized to it: the same fuse with its head, reticle closing in, armor mist, frost and arc.
for class, keys in pairs({ HUNTER = { crestSting = "ArcRight", crestMark = "MarkReticle" }, MAGE = { crestArmor = "ArmorFrost", crestFrozen = "Frost", crestYourSpell = "ArcRight" },
	WARLOCK = { crestCurse = "ArcRight" } }) do
	local env, K, ns = New(class, { frames = true, known = class == "MAGE" and { 168, 759, 2139, 122, 116, 118, 1326079 } or nil })
	for key, art in pairs(keys) do
		local p = Seated(ns, key)
		assert(p and p.units == 26 and Art(p.lit.art):find(art), class .. " " .. key .. " under Frames is the crest's own " .. art .. ", sized to the row")
		assert(not p.lit.mark or p.lit.head and select(2, p.lit.head:GetPoint()) == p.lit.art:GetStatusBarTexture(), class .. " " .. key .. " keeps its moving head under Frames")
	end
	if class == "HUNTER" then
		local mark = Seated(ns, "crestMark").lit
		assert(Shown(mark, mark.loops[2]), "the Frames reticle closes in")
	elseif class == "MAGE" then
		local arc = Seated(ns, "crestSchool")
		assert(arc.bar and Art(arc.bar):find("ArcLeft"), "the Frames Arcane Wrath is the charging arc, not an orb")
	end
	Clean(env, K)
end

do
	local env, K, ns = New("MAGE", { known = { 759 }, bags = { [5514] = 1 } })
	local gem = Piece(ns, "crestManaGem")
	K.Options.Write("Medallions", "motion", "full")
	env.SetTarget(true)
	env.FireEvent("UNIT_POWER_UPDATE", "player", "MANA")
	assert(gem.lowMana:IsShown() and gem.pulse:IsPlaying(), "below 30% mana the ready gem pulses")
	Clean(env, K)
end

-- The hot tracker events stay within their measured cost: an unchanged cooldown update for a mage, with this fixture's rail and
-- with the widest mage rail (four seats, the trinket and a full second rail), and a pet health tick for a warlock.
local WIDEST = { 12042, 12043, 12051, 1953, 10230, 10199, 11958, 12472, 13033, 11129, 13021, 1240047, 20589, 1259817 }
for _, case in ipairs({ { "MAGE", "SPELL_UPDATE_COOLDOWN", nil, BUDGET_COOLDOWN }, { "MAGE", "SPELL_UPDATE_COOLDOWN", nil, BUDGET_RAIL, WIDEST },
	{ "WARLOCK", "UNIT_HEALTH", "pet", BUDGET_HEALTH } }) do
	local class = case[1]
	local env, K, ns = New(class, { pet = { max = 100, missing = 10 }, bags = { [5512] = 1, [5514] = 1 }, known = case[5], trinket = case[5] ~= nil })
	if case[5] then
		local rail = ns.SlabRail.piece
		assert(#rail.order == 5 and #rail.spare == 6, "the widest mage rail seats four cooldowns and the trinket, and six on the second rail")
	end
	env.FireEvent(case[2], case[3])
	local used = Budget.Count(env, function() for _ = 1, 100 do env.FireEvent(case[2], case[3]) end end, 1)
	local what = class .. " " .. case[2] .. (case[5] and " on the widest rail" or "")
	Budget.Check(used, case[4][1], case[4][2], what .. " repaints only what changed")
	print(string.format("%s x100: %d addon instructions, %d widget calls", what, used.instructions, used.calls))
	Clean(env, K)
end

for class in pairs(LIGHT) do
	local env, K, ns = New(class, { bags = { [6265] = 2, [5512] = 1, [5514] = 1 }, pet = { max = 100, missing = 0 }, known = class == "HUNTER" and { 2973, 3044, 1130, 1978, 75, 2643 } or nil })
	env._petSpells[19244] = true
	env.FireEvent("UNIT_PET", "player")
	env.SetTarget(true)
	env._aurasSecret = true
	env.SetCombat(true)
	for _, event in ipairs({ "SPELL_UPDATE_USABLE", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "PLAYER_TARGET_CHANGED", "SPELLS_CHANGED" }) do env.FireEvent(event) end
	env.FireEvent("UNIT_POWER_UPDATE", "player", "MANA")
	env.FireEvent("UNIT_HEALTH", "pet")
	env.FireEvent("PLAYER_SWING", 2.8, 2)
	env.FireEvent("UNIT_PET", "player")
	local ended = 0
	for _, p in pairs(ns.SlabTrackers.state.form.pieces) do
		local done = p.timer and p.lit and not p.lit.container and p.timer:GetScript("OnCooldownDone")
		if done then done(p.timer) ended = ended + 1 end
	end
	assert(ended > 0, class .. ": a cooldown ends in combat")
	K.Options.Write("Medallions", "motion", "calm")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	Clean(env, K)
end

-- The warlock's torment spires burn as the crown pips do (Core/Widgets/ClassPip.lua; docs/medallions-effects.md, Class crown): each
-- spire's steel is drawn black under its element's Blender aura, clipped to the fill so it drains with the curse or DoT. The aura
-- loops at Full with the crest awake and holds its first frame at Calm, at Off, on the resting crest and while auras are secret,
-- even when the spell first lands during the pull, and a spire's sheet loads only once its spell is known. The aura's own motion
-- leaves the spire's end warning as it was: at Full under secret values the warning still blinks. Under Frames the spires stand
-- upright and draw the upright sheets.
do
	-- The engine's aura buttons refuse addon code while auras are secret, so the test reads them as the engine.
	local function Engine(e, fn)
		local was = e._engine
		e._engine = true
		local a, b = fn()
		e._engine = was
		return a, b
	end
	-- Showing(side, i) -> which of spire i's two aura copies reaches the screen, drawn: "moving" while its loop plays, "frozen"
	-- when the moving copy shows without it, "still", "both" or "none".
	local function Showing(side, i)
		return Engine(side.env, function()
			local t = side.piece.spires[i]
			local function On(region) return region:IsVisible() and region:GetEffectiveAlpha() > 0 and region:IsRectValid() end
			local moving, still = On(t.aura), On(t.still)
			if moving and still then return "both" end
			if moving then
				for _, group in ipairs(t.aura:GetParent():GetParent().auraLoops) do
					if group:GetParent() == t.aura and group:IsPlaying() then return "moving" end
				end
				return "frozen"
			end
			return still and "still" or "none"
		end)
	end
	local function Expect(side, i, want, what)
		local seen = Showing(side, i)
		assert(seen == want, what .. " (" .. seen .. ")")
	end
	local function Motion(side, level)
		side.K.Options.Write("Medallions", "motion", level)
		side.env.RunTimers()
	end
	local function Secret(side, on)
		side.env.SetCombat(on)
		side.env._aurasSecret = on
		side.env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		side.env.RunTimers()
	end
	local CORRUPTION, IMMOLATE = { id = 172, harmful = true, start = 0, duration = 18 }, { id = 348, harmful = true, start = 0, duration = 15 }
	local TORMENTS = { CORRUPTION, { id = 980, harmful = true, start = 0, duration = 24 }, IMMOLATE, { id = 18265, harmful = true, start = 0, duration = 30 } }
	local NAMES = { "Corruption", "Agony", "Immolate", "Siphon Life" }
	local function All(side, want, what)
		for i, name in ipairs(NAMES) do Expect(side, i, want, name .. ": " .. what) end
	end

	local env, K, ns = New("WARLOCK", { known = { 172, 980, 348 } })
	env.SetTarget(true)
	env.RunTimers()
	local spires = Piece(ns, "crestTorments")
	local crest = { env = env, K = K, piece = spires }
	assert(spires.spires[4].aura == nil, "Siphon Life, not known, loads no aura sheet")
	R.Learn(env, 18265)
	env.RunTimers()
	for i, sheet in ipairs({ "SpireEarth126", "SpireShard102", "SpireFire78", "SpireBlood54" }) do
		local t = spires.spires[i]
		local red, green, blue = t.lit:GetStatusBarColor()
		assert(red + green + blue == 0 and Aura(t.aura, "Pips\\" .. sheet) and Aura(t.still, "Pips\\" .. sheet),
			NAMES[i] .. "'s spire draws its steel black under its own aura sheet, " .. sheet .. ", in its moving and its still copy")
		local fill = t.lit:GetStatusBarTexture()
		for _, copy in ipairs({ t.aura, t.still }) do
			local clip = copy:GetParent()
			-- SPIRE is 24 and the spire sheets span 1.25 spires (Core/Tokens.lua), so the clip reaches 3 past each side and the foot of the fill.
			local a = { clip:GetPoint(1) }
			local z = { clip:GetPoint(2) }
			assert(clip:DoesClipChildren() and a[1] == "TOPLEFT" and a[2] == fill and a[3] == "TOPLEFT" and a[4] == -3 and a[5] == 0
				and z[1] == "BOTTOMRIGHT" and z[2] == fill and z[3] == "BOTTOMRIGHT" and z[4] == 3 and z[5] == -3,
				"each copy of " .. NAMES[i] .. "'s aura burns inside a clip that follows its own draining fill")
			local p, to = copy:GetPoint(1)
			local left, right, top, bottom = copy:GetTexCoord()
			assert(p == "CENTER" and to == t.spire and left == 0 and right == 0.25 and top == 0 and bottom == 0.25,
				"each copy of " .. NAMES[i] .. "'s aura is centred on its own spire and rests on the sheet's first frame")
		end
	end

	-- The four spells first landing during the pull: the copies were built while their slots had never shown, and nothing may
	-- anchor them while auras are secret, yet each still copy is drawn at once.
	Secret(crest, true)
	Slots.Set(env, "target", TORMENTS)
	All(crest, "still", "first landing while auras are secret, its spire shows its aura's first frame, drawn")
	Secret(crest, false)
	All(crest, "moving", "once the restriction ends the aura loops")
	Motion(crest, "calm")
	All(crest, "still", "at Calm the spire shows its aura's first frame")
	Motion(crest, "off")
	All(crest, "still", "at Off the spire shows its aura's first frame")
	Motion(crest, "full")
	All(crest, "moving", "at Full again the aura loops")
	env.SetTarget(false)
	env.RunTimers()
	assert(ns.Slab.Resting(), "with no target out of combat the crest rests")
	All(crest, "still", "on the resting crest the spire shows its aura's first frame")
	env.SetTarget(true)
	env.RunTimers()
	All(crest, "moving", "woken, the aura loops again")
	Slots.Set(env, "target", { TORMENTS[1], TORMENTS[3], TORMENTS[4] })
	env.RunTimers()
	Expect(crest, 2, "none", "with Agony gone from the target its spire shows no aura")
	for _, i in ipairs({ 1, 3, 4 }) do
		Expect(crest, i, "moving", "while " .. NAMES[i] .. "'s aura loops on")
	end
	Slots.Set(env, "target", {})
	env.RunTimers()
	All(crest, "none", "with its DoT gone from the target its spire shows no aura")

	-- At Full under secret values the aura holds still on its own gate while the spire's end warning blinks on the Full face.
	Slots.Set(env, "target", { CORRUPTION })
	env.RunTimers()
	Secret(crest, true)
	Slots.Set(env, "target", { { id = 172, harmful = true, start = 0, duration = 18, pandemic = true }, IMMOLATE })
	local corruption, lit = spires.spires[1], spires.lits[1]
	assert(Engine(env, function() return lit.flicker:IsPlaying() and corruption.lit:IsVisible() and corruption.lit:GetEffectiveAlpha() > 0 end),
		"Corruption refreshed into its last stretch while auras are secret: the Full face shows and its end warning blinks")
	Expect(crest, 1, "still", "while its aura holds its first frame")
	Expect(crest, 3, "still", "and Immolate, applied now, shows its first frame too")
	Motion(crest, "calm")
	Expect(crest, 1, "still", "Calm chosen while auras are secret keeps the first frame")
	Motion(crest, "full")
	Expect(crest, 1, "still", "and Full chosen while auras are secret keeps it too")
	assert(Engine(env, function() return lit.flicker:IsPlaying() and corruption.lit:GetEffectiveAlpha() > 0 end), "with the end warning blinking on the Full face again")
	Secret(crest, false)
	Expect(crest, 1, "moving", "once the restriction ends Corruption's aura loops again")
	Expect(crest, 3, "moving", "and Immolate's, applied while auras were secret, loops too")

	-- Each spire slot shares its aura container with its siblings and twins. A motion change re-arms each container once, after every
	-- slot in it is bound, and a re-arm restarts the cues of the auras it assigns again, so Corruption's end warning and its aura loop
	-- each start once.
	local loop
	for _, group in ipairs(corruption.aura:GetParent():GetParent().auraLoops) do
		if group:GetParent() == corruption.aura then loop = group end
	end
	Motion(crest, "calm")
	local starts = {}
	for _, group in ipairs({ lit.flicker, loop }) do
		starts[group] = 0
		local play = group.Play
		group.Play = function(self)
			starts[self] = starts[self] + 1
			return play(self)
		end
	end
	Motion(crest, "full")
	lit.flicker.Play, loop.Play = nil, nil
	assert(starts[lit.flicker] == 1 and starts[loop] == 1, "Full chosen again starts Corruption's end warning and its aura loop once each ("
		.. starts[lit.flicker] .. ", " .. starts[loop] .. ")")
	Expect(crest, 1, "moving", "and its aura loops")
	Clean(env, K)

	local fenv, FK, fns = New("WARLOCK", { frames = true, known = { 172, 980, 348, 18265 } })
	fenv.SetTarget(true)
	fenv.RunTimers()
	local row = Piece(fns, "crestTorments")
	local frames = { env = fenv, K = FK, piece = row }
	for i, sheet in ipairs({ "SpireEarth90", "SpireShard90", "SpireFire90", "SpireBlood90" }) do
		assert(Aura(row.spires[i].aura, "Pips\\" .. sheet) and Aura(row.spires[i].still, "Pips\\" .. sheet),
			"under Frames " .. NAMES[i] .. "'s upright spire draws the upright sheet, " .. sheet)
	end
	Secret(frames, true)
	Slots.Set(fenv, "target", TORMENTS)
	All(frames, "still", "under Frames, first landing while auras are secret, its spire shows its aura's first frame, drawn")
	Secret(frames, false)
	All(frames, "moving", "under Frames at Full its upright aura loops")
	Slots.Set(fenv, "target", { TORMENTS[1], TORMENTS[3], TORMENTS[4] })
	fenv.RunTimers()
	Expect(frames, 2, "none", "under Frames with Agony gone from the target its spire shows no aura")
	Motion(frames, "calm")
	for _, i in ipairs({ 1, 3, 4 }) do
		Expect(frames, i, "still", "under Frames at Calm " .. NAMES[i] .. " shows its aura's first frame")
	end
	Clean(fenv, FK)
end

-- The mage's buff bands (the approved crest plan: "Frost Armor is up: Frost mist rests on its part of the ring, while it lasts",
-- and the other buffs as steady bands): each band draws its Blender mist sheet in a moving and a still copy, both clipped to the
-- band's fill so the mist shortens as the engine drains the buff. The moving copy loops over 2.88 seconds, twice the flame
-- sheets' 1.44, so the mist drifts rather than burns; it shows at Full with the crest awake, and the still copy's first frame
-- shows at Calm, at Off, on the resting crest and while auras are secret, so the buff still reads with nothing moving.
do
	local function Engine(e, fn)
		local was = e._engine
		e._engine = true
		local a = fn()
		e._engine = was
		return a
	end
	-- Copies(lit, sheet) -> the moving and the still copy of the band's mist and the moving copy's loop.
	local function Copies(lit, sheet)
		local function Find(frame)
			for _, region in ipairs(frame._regions or {}) do
				if Aura(region, "Bands\\" .. sheet) then return region end
			end
			for _, kid in ipairs(frame._kids or {}) do
				local found = Find(kid)
				if found then return found end
			end
		end
		local moving, still = Find(lit.movingSeal), Find(lit.stillSeal)
		local loop
		for _, group in ipairs(lit.movingSeal.lit.auraLoops or {}) do
			if group:GetParent() == moving then loop = group end
		end
		return moving, still, loop
	end
	-- Showing(env, band) -> which copy reaches the screen, drawn: "moving" while its loop plays, "frozen" when the moving copy
	-- shows without it, "still", "both" or "none".
	local function Showing(env, band)
		return Engine(env, function()
			local function On(region) return region:IsVisible() and region:GetEffectiveAlpha() > 0 and region:IsRectValid() end
			local moving, still = On(band.moving), On(band.still)
			if moving and still then return "both" end
			if moving then return band.loop:IsPlaying() and "moving" or "frozen" end
			return still and "still" or "none"
		end)
	end
	local function Motion(env, K, level)
		K.Options.Write("Medallions", "motion", level)
		env.RunTimers()
	end
	local function Secret(env, on)
		env.SetCombat(on)
		env._aurasSecret = on
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		env.RunTimers()
	end
	for _, case in ipairs({
		{ "Ice Armor", { 168, 6117, 7302 }, "crestArmor", 1, 1, "ArmorFrost", { id = 7302, start = 0, duration = 1800 } },
		{ "Mage Armor", { 168, 6117, 7302 }, "crestArmor", 1, 2, "ArmorArcane", { id = 22782, start = 0, duration = 1800 } },
		{ "Arcane Intellect", { 168, 1459, 116, 118, 2136 }, "crestManaGem", 2, 1, "Runes", { id = 1459, start = 0, duration = 1800 } },
	}) do
		local name, known, key, choice, index, sheet, buff = case[1], case[2], case[3], case[4], case[5], case[6], case[7]
		local env, K, ns = New("MAGE", { known = known })
		env.SetTarget(true)
		env.RunTimers()
		local lit = Piece(ns, key, choice).lits[index]
		local moving, still, loop = Copies(lit, sheet)
		assert(moving and still and loop, name .. ": its band draws the " .. sheet .. " mist sheet in a moving and a still copy")
		local flip = loop._anims[1]
		assert(flip._type == "FlipBook" and flip:GetFlipBookFrames() == 16 and math.abs(flip:GetDuration() - 2.88) < 1e-6,
			name .. ": the moving copy loops the sheet's 16 frames over 2.88 seconds (" .. flip:GetDuration() .. ")")
		local left, right, top, bottom = still:GetTexCoord()
		assert(left == 0 and right == 0.25 and top == 0 and bottom == 0.25, name .. ": the still copy rests on the sheet's first frame")
		local fill = lit.art:GetStatusBarTexture()
		for _, copy in ipairs({ moving, still }) do
			local clip = copy:GetParent()
			assert(clip:DoesClipChildren() and select(2, clip:GetPoint(1)) == fill and select(2, clip:GetPoint(2)) == fill,
				name .. ": each copy is clipped to the band's fill, so the mist shortens as the buff drains")
		end
		local band = { moving = moving, still = still, loop = loop }
		assert(Showing(env, band) == "none", name .. ": with the buff down no mist shows (" .. Showing(env, band) .. ")")
		Slots.Set(env, "player", { buff })
		env.RunTimers()
		local timer = AB.W.LastCall(lit.art, "SetTimerDuration")
		assert(timer and timer[1].start == buff.start and timer[1].finish == buff.start + buff.duration,
			name .. ": the band takes the buff's own 1800 seconds, which the engine drains along its fill")
		assert(Showing(env, band) == "moving", name .. ": at Full with the crest awake the mist drifts (" .. Showing(env, band) .. ")")
		Motion(env, K, "calm")
		assert(Showing(env, band) == "still", name .. ": at Calm the mist holds its first frame (" .. Showing(env, band) .. ")")
		Motion(env, K, "off")
		assert(Showing(env, band) == "still", name .. ": at Off nothing moves and the mist still shows (" .. Showing(env, band) .. ")")
		Motion(env, K, "full")
		env.SetTarget(false)
		env.RunTimers()
		assert(ns.Slab.Resting() and Showing(env, band) == "still", name .. ": on the resting crest the mist holds still (" .. Showing(env, band) .. ")")
		env.SetTarget(true)
		env.RunTimers()
		assert(Showing(env, band) == "moving", name .. ": woken, the mist drifts again")
		Secret(env, true)
		assert(Showing(env, band) == "still", name .. ": while auras are secret the lit band holds its first frame (" .. Showing(env, band) .. ")")
		Slots.Set(env, "player", {})
		assert(Showing(env, band) == "none", name .. ": the buff dropping while auras are secret clears the mist")
		Slots.Set(env, "player", { buff })
		assert(Showing(env, band) == "still", name .. ": the buff landing while auras are secret shows its first frame, drawn")
		Secret(env, false)
		assert(Showing(env, band) == "moving", name .. ": once the restriction ends the mist drifts again (" .. Showing(env, band) .. ")")
		Slots.Set(env, "player", {})
		env.RunTimers()
		assert(Showing(env, band) == "none", name .. ": with the buff gone the mist goes")
		Clean(env, K)
	end
end

print("actionbars crest ranged effects ok")
