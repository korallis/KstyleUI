-- test-actionbars-crest-halo.lua: the priest's glass orb (KstyleUI_ActionBars/SlabOrb.lua's PRIEST row). The priest's centrepiece is the dark glass orb in the crest's opening, with no race vessel, its light tinted in each tree's colour and lit by the tree's own stacks, charges or window: Discipline's holy light fills as Power Infusion returns; Holy's as Inner Focus returns, and Inner Focus waiting and Holy Purpose turn sigils inside it; Shadow's violet light fills with your own Shadow Weaving's five stacks on the target, never another priest's. Before a tree's spell is learned the orb rests full on Smite for every race. A return flares once. The rail and the cooldown row leave the orb's spell out, even once it is pressed, Inner Fire's flames, the shield dome and Shadowform's glow and bezel ticks stay drawn over it (the form's tint of the crest art under it) and, with the orb switched off either way, keep the levels they had before it, the orb steps aside when switched off or under Frames and, switched while restricted, hands over in one step once the restriction lifts; only the glass sheets load, secret auras raise no error, and nothing runs OnUpdate.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots, New, Seated, Updating, Clean = R.AB, R.Slots, R.New, R.Seated, R.Updating, R.Clean

-- A priest's kit (Smite, Inner Fire, Power Word: Shield, Shadow Word: Pain), with each tree's own spell: Power Infusion,
-- Inner Focus, or Shadow Weaving's talent with Shadowform.
local KIT = { 585, 10952, 10901, 10894 }
local DISC, HOLY, SHADOW = { 10060 }, { 14751 }, { 15334, 15473 }
local INFUSION, FOCUS, PURPOSE, WEAVING, PRAYER, FIEND = 10060, 14751, 1284536, 15258, 13908, 401977

local function Known(...)
	local known = {}
	for _, list in ipairs({ KIT, ... }) do
		for _, id in ipairs(list) do known[#known + 1] = id end
	end
	return known
end

local function Priest(known, tree, race, opts)
	opts = opts or {}
	opts.known, opts.tree = known, tree
	local before = opts.before
	opts.before = function(e, K, ns)
		e.UnitRace = function() return race or "Human", race or "Human", 1 end
		e.UnitSex = function() return 2 end
		if before then before(e, K, ns) end
	end
	return New("PRIEST", opts)
end

local function File(region)
	return (tostring(region:GetTexture()):match("([%w]+)%.png$"))
end

-- Folder(region) -> the Medallions folder a region's sheet lives in.
local function Folder(region)
	return (tostring(region:GetTexture()):match("Medallions[\\/](%w+)[\\/]"))
end

-- Tinted(K, region, token) -> whether the region's vertex colour is the colour token at some brightness.
local function Tinted(K, region, token)
	local r, g, b = region:GetVertexColor()
	local tr, tg, tb = K.Tokens.Color(token)
	local k = (r + g + b) / (tr + tg + tb)
	return k > 0 and math.abs(r - k * tr) < 1e-4 and math.abs(g - k * tg) < 1e-4 and math.abs(b - k * tb) < 1e-4
end

local function Vessel(orb)
	for _, region in ipairs(orb._regions or {}) do
		local file = region.GetTexture and File(region)
		if file and file:find("^Vessel") then return file end
	end
end

local function Seats(ns)
	local keys = {}
	local rail = Seated(ns, "crestRail")
	for _, list in ipairs({ rail and rail.order or {}, rail and rail.spare or {} }) do
		for _, seat in ipairs(list) do
			if seat:IsShown() then keys[#keys + 1] = seat.key end
		end
	end
	return "," .. table.concat(keys, ",") .. ","
end

local function Cooling(env, id, left)
	env._spellCd[id] = { env._now, left }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end

-- Timed(bar) -> the finish and direction of the last duration the engine bound to a status bar.
local function Timed(bar)
	local timed = AB.W.LastCall(bar, "SetTimerDuration")
	return timed and timed[1].finish, timed and timed[3]
end

-- Lit(orb) -> one digit per proc, 1 where its first effect shows.
local function Lit(orb)
	local on = {}
	for i, lit in ipairs(orb.procs) do on[i] = lit.fires[1]:IsVisible() and "1" or "0" end
	return table.concat(on)
end

-- Rim(ns) -> the cooldown row's arranged families by their first spell, in whichever form shows.
local function Rim(ns)
	local on = {}
	for _, p in pairs(ns.SlabTrackers.state.form.pieces) do
		for _, b in ipairs(p.spec and p.spec.key == "crestCooldowns" and p.sigils or {}) do
			if b.at then on[b.family.spells[1]] = true end
		end
	end
	return on
end

-- Sheets(env) -> "," joined, sorted names of every glass orb sheet a region of the build was given, so a test sees which
-- art a build loads.
local function Sheets(env)
	local seen, list = {}, {}
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs(frame._regions) do
			local path = region.GetTexture and tostring(region:GetTexture())
			local name = path and path:match("Medallions[\\/]Glass[\\/](%w+)%.png$")
			if name and not seen[name] then seen[name], list[#list + 1] = true, name end
		end
	end
	table.sort(list)
	return "," .. table.concat(list, ",") .. ","
end

local function Buffs(env, list)
	local auras = {}
	for _, each in ipairs(list) do
		auras[#auras + 1] = { id = each[1], auraInstanceID = each[1], start = env._now, duration = each[2] }
	end
	Slots.Set(env, "player", #auras > 0 and auras or nil)
end

local function Weaving(env, count)
	Slots.Set(env, "target", count and { { id = WEAVING, auraInstanceID = WEAVING, harmful = true, start = env._now, duration = 15, count = count } } or nil)
end

-- Each tree's orb holds its own spell in its own colour, with no race vessel (the approved crest plan); before the tree's spell is
-- learned it rests full on Smite for every race, Desperate Prayer keeps its rail seat and Shadowfiend its figure on the right
-- shoulder; the rail stands the rest.
for _, case in ipairs({
	{ known = Known(DISC, HOLY), tree = 1, race = "Human", spell = INFUSION, school = "Disc", gone = "infusion", seats = { "focus" } },
	{ known = Known(HOLY), tree = 2, race = "Dwarf", spell = FOCUS, school = "Holy", gone = "focus", seats = {} },
	{ known = Known(SHADOW), tree = 3, race = "NightElf", spell = 15334, school = "Shadow", window = true, seats = {} },
	{ known = Known({ PRAYER, FIEND }), tree = 2, race = "Human", spell = 585, school = "Holy", seats = { "prayer" }, rest = true, fiend = true },
	{ known = Known(), tree = 3, race = "Scourge", spell = 585, school = "Shadow", seats = {}, rest = true },
}) do
	local env, K, ns = Priest(case.known, case.tree, case.race)
	local what = case.school .. " with " .. case.spell
	local orb = assert(Seated(ns, "crestOrb"), what .. ": a priest's crest shows the glass orb")
	local color = ns.SlabOrb.CLASSES.PRIEST.trees[case.tree].color
	assert(orb.spec.spell == case.spell and orb.school == case.school, what .. ": the orb holds " .. case.spell .. ", not " .. tostring(orb.spec.spell))
	assert(not Vessel(orb), what .. ": no race vessel")
	assert(File(orb.over) == "Sheen" and Folder(orb.over) == "Glass", what .. ": the glass's sheen is drawn over the light")
	assert(File(orb.core) == "Core" and Folder(orb.core) == "Glass" and Tinted(K, orb.core, color), what .. ": the core lights in the tree's own colour (" .. tostring(File(orb.core)) .. ")")
	assert(File(orb.fill) == "Light" and File(orb.meniscus) == "Meniscus" and Folder(orb.fill) == "Glass", what .. ": the light and its fill line are the glass orb's sheets")
	assert(Tinted(K, orb.fill, color) and (not case.window or Tinted(K, orb.meniscus, color)), what .. ": the light is the tree's own colour")
	assert((orb.window == true) == (case.window == true), what .. ": the orb follows stacks only on Shadow with Shadow Weaving")
	assert(ns.SlabOrb.Held() == (not case.window and case.spell or nil), what .. ": the orb holds its spell from the rail (" .. tostring(ns.SlabOrb.Held()) .. ")")
	local seats = Seats(ns)
	assert(not case.gone or not seats:find("," .. case.gone .. ",", 1, true), what .. ": the rail leaves the orb's spell to the orb (" .. seats .. ")")
	for _, key in ipairs(case.seats) do
		assert(seats:find("," .. key .. ",", 1, true), what .. ": the rail stands " .. key .. " (" .. seats .. ")")
	end
	assert(not case.rest or (R.Showing(orb.ready) and not R.Showing(orb.spent)), what .. ": Smite, with no cooldown of its own, holds the light full at rest")
	local fiend = case.fiend and Seated(ns, "crestShadowfiend")
	assert(not case.fiend or (fiend and fiend.spec.spell == FIEND and fiend.spec.figure == "figureFiend"), what .. ": Shadowfiend keeps its figure on the right shoulder beside the orb")
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Power Infusion spent empties the light, which refills over its own three minutes; the global cooldown alone leaves it full,
-- and its return flares the orb once.
do
	local env, K, ns = Priest(Known(DISC), 1)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 0, "Discipline: no proc art is built")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "Power Infusion ready: the light is full and the core lit")
	Cooling(env, INFUSION, 180)
	assert(not R.Showing(orb.ready) and R.Showing(orb.spent), "spent: the core goes dark and the fill line rides the light")
	assert(Timed(orb.bar) == env._now + 180, "the light refills over Power Infusion's own three minutes")
	orb.flare.play:Stop()
	env._now = env._now + 181
	env._spellCd[INFUSION] = nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and orb.flare.play:IsPlaying(), "back: the light is full again and the orb flares")
	orb.flare.play:Stop()
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	orb.timer:GetScript("OnCooldownDone")(orb.timer)
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "a second ready event and the completion timer after the return flare nothing more")
	env._gcd[INFUSION], env._spellCd[INFUSION] = true, { env._now, 1.5 }
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not R.Showing(orb.spent), "the global cooldown alone leaves the light full")
	env._now = env._now + 2
	env._gcd[INFUSION], env._spellCd[INFUSION] = nil, nil
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(R.Showing(orb.ready) and not orb.flare.play:IsPlaying(), "and its end flares nothing")
	Clean(env, K)
end

-- Inner Focus starts its cooldown only once its buff is used: while the buff waits the light stays full and its sigil turns
-- inside the orb; used, the light empties over three minutes. Holy Purpose turns its sigil while it lasts.
do
	local env, K, ns = Priest(Known(HOLY), 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(#orb.procs == 2 and File(orb.procs[1].fires[1]) == "Sigil" and File(orb.procs[2].fires[1]) == "Sigil", "Holy: the orb holds Inner Focus's and Holy Purpose's sigils")
	assert(Lit(orb) == "00", "neither buff: nothing lights inside")
	Buffs(env, { { FOCUS, 0 } })
	assert(Lit(orb) == "10" and R.Showing(orb.ready) and not R.Showing(orb.spent), "Inner Focus waiting: its sigil turns and the light stays full")
	assert(not orb.flare.play:IsPlaying(), "Inner Focus waiting: the orb flares only when the cooldown returns")
	Buffs(env, { { PURPOSE, 10 } })
	assert(Lit(orb) == "01", "Inner Focus spent, Holy Purpose up: Inner Focus's sigil goes and Holy Purpose's turns")
	Cooling(env, FOCUS, 180)
	assert(R.Showing(orb.spent) and Timed(orb.bar) == env._now + 180, "Inner Focus used: the light refills over three minutes")
	Buffs(env, {})
	assert(Lit(orb) == "00", "both gone: nothing lights inside")
	Clean(env, K)
	env, K, ns = Priest(Known(SHADOW), 3)
	assert(#Seated(ns, "crestOrb").procs == 0, "Shadow: no proc art is built")
	Clean(env, K)
end

-- Shadow's light is Shadow Weaving on your target: it fills a fifth per stack from an aura slot that reads only your own
-- debuff on the target, keeps the core lit while any stack is up, and builds no cooldown timer.
do
	local env, K, ns = Priest(Known(SHADOW), 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	assert(not orb.timer, "Shadow: no cooldown timer is built")
	assert(orb.lit.container._unit == "target" and orb.lit.container._slots.lit.filter == "HARMFUL|PLAYER", "the orb watches your own Shadow Weaving on the target")
	assert(not orb.fill:IsVisible() and orb.over:IsVisible(), "no Shadow Weaving: the glass stands empty")
	for _, count in ipairs({ 1, 3, 5, 2 }) do
		Weaving(env, count)
		local low, high = orb.bar:GetMinMaxValues()
		assert(low == 0 and high == 5 and orb.bar._count == count, count .. " Shadow Weaving stacks fill " .. count .. " fifths of the light (" .. tostring(orb.bar._count) .. " of " .. high .. ")")
		assert(orb.fill:IsVisible() and orb.core:IsVisible(), count .. " Shadow Weaving stacks light the orb and its core")
	end
	Buffs(env, { { WEAVING, 15 } })
	assert(orb.bar._count == 2, "a Shadow Weaving on yourself is not the target's and changes nothing")
	Weaving(env, nil)
	assert(not orb.fill:IsVisible(), "Shadow Weaving gone: the light is empty")
	local foreign = { id = WEAVING, auraInstanceID = WEAVING + 1, harmful = true, mine = false, start = env._now, duration = 15, count = 4 }
	Slots.Set(env, "target", { foreign })
	assert(not orb.fill:IsVisible() and not orb.core:IsVisible(), "another priest's four Shadow Weaving stacks on the target leave the light empty")
	Slots.Set(env, "target", { foreign, { id = WEAVING, auraInstanceID = WEAVING, harmful = true, start = env._now, duration = 15, count = 2 } })
	assert(orb.fill:IsVisible() and orb.bar._count == 2, "beside another priest's four stacks, your own two fill two fifths (" .. tostring(orb.bar._count) .. ")")
	Weaving(env, nil)
	assert(Updating(orb) == 0, "nothing in the orb runs OnUpdate")
	Clean(env, K)
end

-- Inner Fire's flames and the shield dome stay drawn over every orb layer, its procs and flares included.
do
	local function Drawn(frame, pick, best)
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.GetTexture and region:GetTexture() then
				best = best and pick(best, frame:GetFrameLevel()) or frame:GetFrameLevel()
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			best = Drawn(child, pick, best)
		end
		return best
	end
	local env, K, ns = Priest(Known(HOLY), 2)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	local over = Drawn(orb, math.max)
	for _, case in ipairs({ { "crestInnerFire", "Inner Fire's flames" }, { "crestMend", "the shield dome" } }) do
		local piece = Drawn(assert(Seated(ns, case[1]), case[2] .. " shows beside the orb"), math.min)
		assert(piece > over, case[2] .. " is drawn over every orb layer (" .. piece .. " over " .. over .. ")")
	end
	Clean(env, K)
	Clean(env, K)
end

-- Shadowform's flood repaints the crest's own art in violet; while the orb shows, that tint stays beneath it so the old
-- emblem never covers the orb, and the form's glow and the bezel ticks, the effect a player reads, draw over it as the plan
-- keeps them, with Inner Fire's flames over it too. With the orb switched off the healer auras keep the layering they had
-- before the orb: tint, glow and bezel ticks drawn by one frame, Inner Fire at its seat. Switching either way changes only that.
do
	local function Drawn(frame, pick, best)
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.GetTexture and region:GetTexture() then
				best = best and pick(best, frame:GetFrameLevel()) or frame:GetFrameLevel()
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			best = Drawn(child, pick, best)
		end
		return best
	end
	local function Shadow(off)
		local env, K, ns = Priest(Known(SHADOW), 3, nil, { before = function(e, kit)
			e.GetShapeshiftFormID = function() return e._form end
			if off then kit.Options.Write("ActionBars", "crestOrb", false) end
		end })
		env._form = 28
		env.FireEvent("UPDATE_SHAPESHIFT_FORM")
		env.SetTarget(true)
		env.RunTimers()
		return env, K, ns
	end
	-- Levels(ns) -> the flood's tint, glow and glyph levels and Inner Fire's lowest drawn level.
	local function Levels(ns)
		local flood
		for _, piece in pairs(ns.SlabTrackers.state.form.pieces) do
			for _, region in ipairs(piece._regions or {}) do
				flood = flood or region._state.Texture and region._state.Texture[1] == ns.Slab.hub.crestPath and piece
			end
		end
		assert(flood and flood:IsShown(), "in Shadowform the crest floods violet")
		local found = {}
		local function Find(frame)
			for _, region in ipairs(frame._regions or {}) do
				local file = region._state.Texture and tostring(region._state.Texture[1]) or ""
				if file == ns.Slab.hub.crestPath then found.tint = region
				elseif file:find("BezelGlyphs", 1, true) then found.glyphs = region
				elseif file ~= "" then found.glow = region end
			end
			for _, kid in ipairs(frame._kids or {}) do Find(kid) end
		end
		Find(flood)
		assert(found.tint and found.glow and found.glyphs and found.glyphs:IsVisible(), "the flood has its tint, glow and the bezel's glyphs, shown")
		local fire = assert(Seated(ns, "crestInnerFire"), "Inner Fire's flames show in Shadowform")
		local shared = found.glow:GetParent() == found.tint:GetParent() and found.glyphs:GetParent() == found.tint:GetParent()
		return { tint = found.tint:GetParent():GetFrameLevel(), glow = found.glow:GetParent():GetFrameLevel(),
			glyphs = found.glyphs:GetParent():GetFrameLevel(), fire = Drawn(fire, math.min), shared = shared }
	end
	local function Same(got, want, what)
		for _, key in ipairs({ "tint", "glow", "glyphs", "fire", "shared" }) do
			assert(got[key] == want[key], what .. ": " .. key .. " at " .. tostring(got[key]) .. ", not " .. tostring(want[key]))
		end
	end
	local env, K, ns = Shadow(false)
	local orb = Seated(ns, "crestOrb")
	local low, high = Drawn(orb, math.min), Drawn(orb, math.max)
	local on = Levels(ns)
	assert(on.tint < low, "the flood's crest tint is drawn beneath every orb layer (" .. on.tint .. " under " .. low .. ")")
	for _, key in ipairs({ "glow", "glyphs", "fire" }) do
		assert(on[key] > high, "the orb shows: " .. key .. " is drawn over every orb layer (" .. on[key] .. " over " .. high .. ")")
	end
	assert(not on.shared, "the orb shows: the glow and glyphs leave the tint's frame to draw over the orb")
	local env2, K2, ns2 = Shadow(true)
	assert(not Seated(ns2, "crestOrb"), "switched off before the crest builds, no orb shows")
	local never = Levels(ns2)
	-- One frame keeps the flood's own order, the glow under the tint and the glyphs over it, by draw layer.
	assert(never.shared, "without the orb the tint, glow and glyphs are drawn by one frame")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb"), "switched off, the orb leaves")
	Same(Levels(ns), never, "switched off after the orb showed, the healer auras are as if it never had")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	Same(Levels(ns), on, "switched on again, the orb's layering returns")
	K2.Options.Write("ActionBars", "crestOrb", true)
	env2.RunTimers()
	assert(Seated(ns2, "crestOrb"), "switched on after building without it, the orb shows")
	Same(Levels(ns2), on, "switched on after building without the orb, its layering is the same as built with it")
	-- Crest shows Your target: the flood keeps the shape of the crest drawn, a player target's and then the priest's own.
	AB.Units(env, { player = { race = "Human", class = "PRIEST", sex = 2 }, target = { race = "Orc", class = "WARRIOR", sex = 2, level = 60 } })
	K.Options.Write("Crest", "face", "target")
	assert(ns.Slab.hub.crestPath == K.MedallionAssets.crests.Orc.WARRIOR.crest, "Crest shows Your target wears the orc warrior's crest")
	Same(Levels(ns), on, "following a player target the flood takes their crest's shape")
	K.Options.Write("Crest", "face", "you")
	assert(ns.Slab.hub.crestPath == K.MedallionAssets.crests.Human.PRIEST.crest, "back to You the priest's own crest returns")
	Same(Levels(ns), on, "back to You the flood takes the priest's crest's shape again")
	-- Out of Shadowform the flood is hidden and takes no new shape; back in Shadowform it wears the crest drawn now, once.
	local priest, orc = ns.Slab.hub.crestPath, K.MedallionAssets.crests.Orc.WARRIOR.crest
	local tint
	for _, piece in pairs(ns.SlabTrackers.state.form.pieces) do
		for _, region in ipairs(piece._regions or {}) do
			if region._state.Texture and region._state.Texture[1] == priest then tint = region end
		end
	end
	assert(tint, "the flood's tint wears the priest's crest")
	local writes, set = 0, tint.SetTexture
	tint.SetTexture = function(self, ...)
		writes = writes + 1
		return set(self, ...)
	end
	env._form = 0
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
	assert(not tint:IsVisible(), "out of Shadowform the flood hides")
	K.Options.Write("Crest", "face", "target")
	assert(ns.Slab.hub.crestPath == orc and writes == 0 and tint._state.Texture[1] == priest, "the hidden flood takes no new shape (" .. writes .. " writes)")
	env._form = 28
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.RunTimers()
	assert(tint:IsVisible() and tint._state.Texture[1] == orc and writes == 1, "back in Shadowform the flood wears the orc warrior's crest, once (" .. writes .. " writes)")
	K.Options.Write("Crest", "face", "you")
	Clean(env, K)
	Clean(env2, K2)
end

-- Aura data going secret with Shadow Weaving up raises no error and keeps the orb; the engine keeps drawing the stacks.
do
	local env, K, ns = Priest(Known(SHADOW), 3)
	env.SetTarget(true)
	env.RunTimers()
	local orb = Seated(ns, "crestOrb")
	Weaving(env, 3)
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	assert(Slots.Engine(env, function(o) return o.fill:IsVisible() end, orb) == true, "as auras go secret the stacks stay drawn")
	Weaving(env, nil)
	assert(Seated(ns, "crestOrb") == orb, "while auras are secret the orb stays")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	orb = Seated(ns, "crestOrb")
	assert(orb and not orb.fill:IsVisible(), "after the restriction the faded Shadow Weaving shows empty")
	Clean(env, K)
end

-- Press(env) casts Power Infusion on yourself: its buff, its cooldown and the cast, as the game sends them.
local function Press(env)
	Buffs(env, { { INFUSION, 15 } })
	env._spellCd[INFUSION] = { env._now, 180 }
	env.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-halo", INFUSION)
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	env.RunTimers()
end

-- Switched off, or under Frames, the orb steps aside and Power Infusion goes back to the rail. With the orb on, pressing Power
-- Infusion empties the orb and puts nothing on the rail: no seat for it appears and nothing takes the rail's crown.
do
	local env, K, ns = Priest(Known(DISC), 1, nil, { before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end })
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",infusion,", 1, true), "switched off, no orb shows and Power Infusion stands on the rail (" .. Seats(ns) .. ")")
	Clean(env, K)
	env, K, ns = Priest(Known(DISC, HOLY), 1)
	assert(Seated(ns, "crestOrb") and Seats(ns) == ",focus,", "with the orb on, the orb takes Power Infusion and the rail stands Inner Focus (" .. Seats(ns) .. ")")
	Press(env)
	assert(Seated(ns, "crestOrb").spent:IsShown() and Seats(ns) == ",focus," and Seated(ns, "crestRail").owner == nil,
		"with the orb on, Power Infusion pressed empties the orb and the rail neither seats nor crowns it (" .. Seats(ns) .. ")")
	Clean(env, K)
	env, K, ns = Priest(Known(DISC), 1, nil, { before = function(_, kit) kit.Options.Write("ActionBars", "crestOrb", false) end })
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",infusion,", 1, true), "switched back on, the orb takes Power Infusion")
	Clean(env, K)
	env, K, ns = Priest(Known(DISC), 1, nil, { frames = true })
	assert(not Seated(ns, "crestOrb") and not ns.SlabOrb.Held(), "the Frames form has no crest, so no orb")
	Clean(env, K)
end

-- With the rail off the cooldown row stands what the orb does not hold; Power Infusion goes back to the row when the orb is
-- switched off or the style changes to Frames with the orb still switched on.
do
	local rail = function(_, K) K.Options.Write("ActionBars", "crestRail", false) end
	local env, K, ns = Priest(Known(DISC, HOLY), 1, nil, { before = rail })
	local rim = Rim(ns)
	assert(Seated(ns, "crestOrb") and rim[FOCUS] and not rim[INFUSION], "rail off: Inner Focus stands on the cooldown row and the orb keeps Power Infusion")
	Press(env)
	rim = Rim(ns)
	assert(Seated(ns, "crestOrb").spent:IsShown() and not rim[INFUSION], "rail off: Power Infusion pressed empties the orb and the cooldown row still leaves it out")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	rim = Rim(ns)
	assert(not Seated(ns, "crestOrb") and rim[INFUSION], "orb off too: Power Infusion goes back to the cooldown row")
	Clean(env, K)
	env, K, ns = Priest(Known(DISC, HOLY), 1, nil, { before = rail })
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	rim = Rim(ns)
	assert(K.Options.Read("ActionBars", "crestOrb") ~= false and not Seated(ns, "crestOrb") and rim[INFUSION], "changed to Frames: the orb leaves and the row takes Power Infusion")
	Clean(env, K)
end

-- Switching the orb off or on while the game holds the crest keeps one owner: the orb stays as it was until the restriction
-- lifts, then hands Power Infusion to the rail, or takes it back, in one step.
do
	local env, K, ns = Priest(Known(DISC), 1)
	local orb = Seated(ns, "crestOrb")
	local fire = Seated(ns, "crestInnerFire")
	local raised = fire:GetFrameLevel()
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(Seated(ns, "crestOrb") == orb and not Seats(ns):find(",infusion,", 1, true), "switched off while restricted, the orb keeps Power Infusion")
	assert(fire:GetFrameLevel() == raised, "while restricted Inner Fire keeps its level over the orb")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",infusion,", 1, true), "the restriction lifted, Power Infusion stands on the rail (" .. Seats(ns) .. ")")
	local seat = fire:GetFrameLevel()
	assert(seat < raised, "the restriction lifted with the orb gone, Inner Fire settles back to its seat (" .. seat .. " under " .. raised .. ")")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	assert(not Seated(ns, "crestOrb") and Seats(ns):find(",infusion,", 1, true), "switched on while restricted, the rail keeps Power Infusion and no orb shows beside it")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(Seated(ns, "crestOrb") and not Seats(ns):find(",infusion,", 1, true), "the restriction lifted, the orb takes Power Infusion back")
	assert(fire:GetFrameLevel() == raised, "the orb back, Inner Fire rises over it again")
	Clean(env, K)
end

-- Only the glass sheets the tree draws load, the proc sigil only for a tree with procs, the ray-free corona only where a flare sits in an aura slot (a proc's, or a great cooldown read from an aura) and keeps it for Calm, and only while the orb shows: a fresh
-- build switched off or under Frames loads none.
for _, case in ipairs({
	{ known = Known(DISC), tree = 1, sheets = ",Core,Corona,Light,Meniscus,Orb,Sheen," },
	{ known = Known(HOLY), tree = 2, sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen,Sigil," },
	{ known = Known(SHADOW), tree = 3, sheets = ",Core,Corona,CoronaCalm,Light,Meniscus,Orb,Sheen," },
	{ known = Known(DISC), tree = 1, off = true, sheets = ",," },
	{ known = Known(DISC), tree = 1, frames = true, sheets = ",," },
}) do
	local opts = { frames = case.frames }
	if case.off then opts.before = function(_, K) K.Options.Write("ActionBars", "crestOrb", false) end end
	local env, K = Priest(case.known, case.tree, nil, opts)
	local sheets = Sheets(env)
	assert(sheets == case.sheets, "tree " .. case.tree .. (case.off and " switched off" or case.frames and " under Frames" or "") .. " loads " .. sheets .. ", not " .. case.sheets)
	Clean(env, K)
end

print("actionbars crest halo ok")
