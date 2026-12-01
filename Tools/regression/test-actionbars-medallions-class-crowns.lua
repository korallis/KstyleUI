-- test-actionbars-medallions-class-crowns.lua: the Medallions crowns the game feeds: a warrior's 5 banners (Sunder Armor on the target), a priest's 5 candles (Shadow Weaving, with the talent only), a mage's 4 shards (Arcane Blast), a hunter's 3 arrows (Sniper Shot) clear of the hawk perches, and a bear's 5 talons (Lacerate); each piece's glow and lit art are application bars in Blizzard's aura slots that the game feeds (the art sweeping in under ExponentialEaseOut, Immediate at Motion Off), the maximum lights the rune ring in the class colour, a lost aura clears them, nothing shows without the source, the setting off hides it all, and no class listens for another's events.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")

local KNOWN = { WARRIOR = 7386, PRIEST = 15257, MAGE = 400574, HUNTER = 1310687, DRUID = 1328617 }
local AURAS = { WARRIOR = 7386, PRIEST = 15258, MAGE = 400573, HUNTER = 1310687, DRUID = 1328617 }
local SPEC = {
	WARRIOR = { art = "PipBanner", count = 5, unit = "target", angles = { 130, 110, 90, 70, 50 } },
	PRIEST = { art = "PipCandle", count = 5, unit = "target", angles = { 130, 110, 90, 70, 50 } },
	MAGE = { art = "PipShard", count = 4, unit = "player", angles = { 130, 110, 70, 50 } },
	HUNTER = { art = "PipArrow", count = 3, unit = "player", angles = { 105, 90, 75 } },
	DRUID = { art = "PipTalon", count = 5, unit = "target", angles = { 130, 110, 90, 70, 50 } },
}
-- The target debuffs the crowns read by name with their filter (Sunder Armor's ranks share one name; 20243 is Devastate's own).
local NAMES = { [7386] = "Sunder Armor", [7405] = "Sunder Armor", [8380] = "Sunder Armor", [11596] = "Sunder Armor", [11597] = "Sunder Armor",
	[20243] = "Devastate", [15258] = "Shadow Weaving", [1328617] = "Lacerate", [1328616] = "Lacerate", [414644] = "Lacerate",
	[1235826] = "Lacerate", [1235827] = "Lacerate" }
local ORDER = { "WARRIOR", "PRIEST", "MAGE", "HUNTER", "DRUID" }
-- Each crown's aura sheets (Core/Tokens.lua auraPip<Name><angle>; the hunter's are the arrow figures).
local SHEETS = { WARRIOR = "Auras\\Pips\\Banner", PRIEST = "Auras\\Pips\\Candle", MAGE = "Auras\\Pips\\Shard", HUNTER = "Auras\\Figures\\Arrow", DRUID = "Auras\\Pips\\Talon" }
local EXTRA = { "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_ENABLED" }

-- AGENTS.md, Draw on first show: in game a texture anchored while hidden read IsRectValid false and was not drawn when it
-- showed, so every shown texture under the crown is walked: each piece, its aura's copies and the rune ring the maximum
-- lights (KSTY-331: the ring's glyphs and halo kept an invalid rect at the maximum).
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Pieces(crown)
	return Undrawn(crown.holder, {})
end

local function New(class, opts)
	opts = opts or {}
	local env, K, ns = AB.New({
		class = class,
		setup = function(e)
			if opts.engine ~= false then
				Slots.Install(e)
			end
			e._powerType = class == "DRUID" and 1 or 0
			e.UnitPowerType = function() return e._powerType end
			e.UnitPower = function(_, kind) return kind == 0 and 1500 or 0 end
			e.UnitPowerMax = function(_, kind) return kind == 0 and 3000 or 5 end
			e.GetComboPoints = function() return 0 end
			e.GetTotemInfo = function() return false, "", 0, 0, 0, 1, 0 end
			e.GetTotemDuration = function() return { start = 0, finish = 0 } end
			if opts.setup then opts.setup(e) end
		end,
	})
	env.C_SpellBook.IsSpellKnown = function(id)
		return opts.known ~= false and (id == KNOWN[class] or class == "HUNTER" and id == 1293241)
	end
	AB.Enable(env, K)
	-- The crown alone: the glyph tide listens to the main power, and test-actionbars-medallions-glyphs covers it.
	K.Options.Write("ActionBars", "crestTide", false)
	env.RunTimers()
	return env, K, ns
end

local function Last(region, method)
	local calls = region._calls
	for i = #calls, 1, -1 do
		if calls[i].method == method then return calls[i].args end
	end
end

local function Reveal(env, value)
	return env.issecretvalue(value) and env.Reveal(value) or value
end

local function Listening(env, event)
	local n = 0
	for _, f in ipairs(env._frames) do
		if f._events and f._events[event] then n = n + 1 end
	end
	return n
end

local function Clean(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": " .. tostring(env._errors[1]))
end

-- The ring's glyphs and halo are each an application bar from one under the full count to it, so each is full only at
-- the maximum.
local function Full(env, bar)
	local _, high = bar:GetMinMaxValues()
	local value = Last(bar, "SetValue")
	return bar:IsVisible() and value ~= nil and Reveal(env, value[1]) >= high
end

-- Dark draws no fill at all: hidden, or fed no more than its minimum, so a part-filled ring fails it as a full one does.
local function Dark(env, bar)
	local low = bar:GetMinMaxValues()
	local value = Last(bar, "SetValue")
	return not bar:IsVisible() or value == nil or Reveal(env, value[1]) <= low
end

local function Lit(p)
	return Slots.Engine(p.env, function()
		local bar = p.blade
		local low = bar:GetMinMaxValues()
		return bar:IsShown() and bar:GetParent():IsShown() and Reveal(p.env, Last(bar, "SetValue")[1]) > low
	end)
end

for _, class in ipairs(ORDER) do
	local spec = SPEC[class]
	local env, K, ns = New(class)
	local S = ns.SlabCrown.state
	local crown = S.crown
	assert(crown and #crown.pips == spec.count and not S.shown, class .. ": the crest wears a fed crown of " .. spec.count)
	for i, p in ipairs(crown.pips) do
		p.env = env
		local angle = spec.angles[i]
		assert(tostring(Last(p.steel, "SetTexture")[1]):find(spec.art .. "Steel" .. angle .. ".png", 1, true), class .. " piece " .. i .. " is dormant art at " .. angle)
		do
			-- The crown pip auras (KSTY-51's plan): every crown's pieces burn as Blender auras, each its own figure at its angle
			-- over its body drawn black.
			local a = p.aura
			local bar = a.bars[1]
			local fill, low, high = bar:GetStatusBarTexture(), bar:GetMinMaxValues()
			for _, t in ipairs({ a.moving, a.still }) do
				local clip = t:GetParent()
				assert(select(2, clip:GetPoint(1)) == fill and select(2, clip:GetPoint(2)) == fill and Last(clip, "SetClipsChildren")[1] == true and low == i - 1 and high == i,
					class .. " piece " .. i .. " shows only inside its own stack's application bar fill")
				assert(tostring(Last(t, "SetTexture")[1]):find(SHEETS[class] .. angle .. ".png", 1, true) and Last(t, "SetBlendMode")[1] == "ADD", class .. " piece " .. i .. " burns its figure's aura at " .. angle)
			end
			assert(a.still:GetParent():GetParent() == bar and a.moving:GetParent():GetParent() == crown.burn, class .. ": the still copy sits on the piece's aura slot and the burning copy on the crown's own layer")
			assert(tostring(Last(p.blade, "SetStatusBarTexture")[1]):find(spec.art .. angle .. ".png", 1, true) and Last(p.blade, "SetStatusBarColor")[1] + Last(p.blade, "SetStatusBarColor")[2] + Last(p.blade, "SetStatusBarColor")[3] == 0, class .. ": over the piece's body swept up in black")
		end
		local _, _, _, x, y = p.frame:GetPoint(1)
		assert(math.abs(math.deg(math.atan2(y, x)) - angle) < 1, class .. " piece " .. i .. " fans out at " .. angle)
		local low, high = p.blade:GetMinMaxValues()
		assert(low == i - 1 and high == i, class .. " piece " .. i .. " is a one-point application bar")
		assert(Last(p.blade, "SetOrientation")[1] == "VERTICAL", "the art sweeps up from its base")
		assert(not p.blade:GetParent():IsShown(), class .. ": no aura, every piece dormant")
		assert(not p.frame._scripts.OnUpdate, "no piece runs OnUpdate")
	end
	for _, bar in ipairs(crown.ring) do
		assert(not bar:GetParent():IsShown(), class .. ": the ring waits for the maximum")
	end
	assert(K.Widgets.ClassCrown() == S.line, class .. ": the crest tells the unit frames it shows the crown")
	assert(Listening(env, "PLAYER_TOTEM_UPDATE") == (class == "HUNTER" and 1 or 0), class .. " never listens for totems (a hunter's hawks do)")
	assert(Listening(env, "UNIT_POWER_FREQUENT") == 0 or class == "DRUID", class .. " does not count combo points")

	-- A gain is fed by the game: the count reaches the bars as a secret, the lit art eased, the glow at once.
	local aura = { id = AURAS[class], count = 1, harmful = spec.unit == "target", mine = true }
	Slots.Set(env, spec.unit, { aura })
	assert(Lit(crown.pips[1]) and not Lit(crown.pips[2]), class .. ": one stack lights one piece")
	aura.count = spec.count - 1
	Slots.Set(env, spec.unit, { aura })
	for i, p in ipairs(crown.pips) do
		local value, mode = unpack(Last(p.blade, "SetValue"))
		assert(env.issecretvalue(value), class .. " piece " .. i .. " gets the secret count")
		assert(mode == 1 and Last(p.halo, "SetValue")[2] == 0, class .. ": the art eases in over the glow, which lights at once")
		assert(Lit(p) == (i < spec.count), class .. " piece " .. i .. " at " .. aura.count)
	end
	for i, part in ipairs({ "glyphs", "halo" }) do
		assert(Dark(env, crown.ring[i]), class .. ": one stack below the maximum, no fill shows in the ring's " .. part)
	end
	aura.count = spec.count
	Slots.Set(env, spec.unit, { aura })
	-- The engine lights the maximum before the addon hears UNIT_AURA, so the ring draws on that first show without the event.
	for i, part in ipairs({ "glyphs", "halo" }) do
		local art = crown.ring[i]:GetStatusBarTexture()
		assert(Full(env, crown.ring[i]) and art:IsVisible() and art:IsRectValid(), class .. ": the maximum lights the ring's " .. part .. " and they draw on that first show, before UNIT_AURA")
	end
	local undrawn = Pieces(crown)
	assert(#undrawn == 0, class .. ": the crown draws on its first show at the maximum, but " .. tostring(undrawn[1] and undrawn[1]:GetTexture()) .. " does not")
	local r, g, b = K.Theme.ClassColor(class)
	for _, bar in ipairs(crown.ring) do
		local vr, vg, vb = unpack(Last(bar, "SetStatusBarColor"))
		assert(vr == r and vg == g and vb == b, class .. ": in the class colour")
	end
	assert(tostring(Last(crown.ring[1], "SetStatusBarTexture")[1]):find("BezelGlyphs", 1, true), class .. ": the bezel's glyphs")

	-- Motion Off binds Immediate; the aura going clears every piece at once.
	K.Options.Write("Medallions", "motion", "off")
	aura.count = 2
	Slots.Set(env, spec.unit, { aura })
	assert(Last(crown.pips[1].blade, "SetValue")[2] == 0, class .. ": Off shows the end state")
	K.Options.Write("Medallions", "motion", "full")
	Slots.Set(env, spec.unit, nil)
	for _, p in ipairs(crown.pips) do
		assert(not p.blade:GetParent():IsShown() and p.frame:IsShown(), class .. ": a lost aura leaves the dormant crown")
	end

	-- The setting off hides the crown, disables the game's feed and stops listening; on again brings it back.
	local listening, extra = Listening(env, "PLAYER_TARGET_CHANGED"), {}
	for i, event in ipairs(EXTRA) do extra[i] = Listening(env, event) end
	K.Store.Profile().UnitFrames = { resource = { classPips = false } }
	K.Callbacks.Fire("SettingChanged", "UnitFrames", "resource.classPips", false)
	assert(not crown.holder:IsShown() and crown.container._enabled == false and not K.Widgets.ClassCrown(), class .. ": off hides it, stops the feed and gives the row back")
	assert(spec.unit ~= "target" or Listening(env, "PLAYER_TARGET_CHANGED") == listening - 1, class .. ": off stops following the target")
	for i, event in ipairs(EXTRA) do
		local want = class == "DRUID" and event ~= "PLAYER_REGEN_ENABLED" and 1 or 0
		assert(extra[i] - Listening(env, event) == want, class .. "'s crown listens for " .. event .. " only when it needs it")
	end
	K.Store.Profile().UnitFrames.resource.classPips = true
	K.Callbacks.Fire("SettingChanged", "UnitFrames", "resource.classPips", true)
	assert(crown.holder:IsShown() and crown.container._enabled == true, class .. ": on again")
	Clean(env, K, class)

	-- No source, no crown: the spell unknown, or the game's aura slots missing.
	local nenv, NK, nns = New(class, { known = false })
	assert(not nns.SlabCrown.state.crown and #nenv._slotContainers == (class == "DRUID" and 1 + SPEC.DRUID.count or 0), class .. " without the spell has no crown (a druid builds its talons, one container and a gate per talon, for the first shift)")
	if class == "DRUID" then
		-- Review of the crown pip auras: a druid who has not learned Lacerate keeps the talons' shell built for the first shift, but
		-- loads none of their aura pictures until it learns the spell.
		local talons = nns.SlabCrown.state.crowns.BEAR
		for i, p in ipairs(talons.pips) do
			assert(Last(p.aura.still, "SetTexture") == nil and Last(p.aura.moving, "SetTexture") == nil, "an unlearned druid loads no aura picture for talon " .. i)
		end
		nenv.C_SpellBook.IsSpellKnown = function(id) return id == KNOWN.DRUID end
		nenv.FireEvent("SPELLS_CHANGED")
		for i, p in ipairs(talons.pips) do
			local file = "Auras\\Pips\\Talon" .. SPEC.DRUID.angles[i] .. ".png"
			assert(tostring((Last(p.aura.still, "SetTexture") or {})[1]):find(file, 1, true) and tostring((Last(p.aura.moving, "SetTexture") or {})[1]):find(file, 1, true), "learning Lacerate loads talon " .. i .. "'s aura")
		end
	end
	Clean(nenv, NK, class .. " unknown")
	local menv, MK, mns = New(class, { engine = false })
	assert(not mns.SlabCrown.state.crown, class .. " without the aura engine draws nothing")
	Clean(menv, MK, class .. " no engine")
end

-- A druid's talons are its bear form's; cat form keeps the claws and caster form shows nothing.
do
	local env, K, ns = New("DRUID")
	local S = ns.SlabCrown.state
	env._powerType = 3
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(S.shown and not S.crown and not S.crowns.BEAR.holder:IsShown(), "cat form: the claws, not the talons")
	env._powerType = 0
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(not S.shown and not S.crown, "caster form: no crown")
	env._powerType = 1
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(S.crown and S.crown.holder:IsShown(), "bear form: the talons again")
	assert(S.line and K.Widgets.ClassCrown() == S.line, "and seats the druid bar above them")
	Clean(env, K, "druid forms")
end

-- A druid who starts in caster form and first shifts to bear while the game guards its aura buttons finds the talons bound.
do
	local lock = false
	local env, K, ns = New("DRUID", { setup = function(e)
		e._powerType = 0
		e.C_Secrets = e.C_Secrets or {}
		e.C_Secrets.ShouldAurasBeSecret = function() return lock end
	end })
	local bear = ns.SlabCrown.state.crowns.BEAR
	lock = true
	env._powerType = 1
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	Slots.Set(env, "target", { { id = AURAS.DRUID, count = 5, harmful = true, mine = true } })
	for _, f in ipairs(bear.feeds) do
		assert(f.button._applicationBar, "the talons were bound while the game allowed it")
	end
	bear.pips[5].env = env
	assert(bear.holder:IsShown() and Lit(bear.pips[5]) and Slots.Engine(env, Full, env, bear.ring[1]), "so five Lacerate stacks light every talon and the ring")
	local r, g, b = K.Theme.ClassColor("DRUID")
	for _, bar in ipairs(bear.ring) do
		local vr, vg, vb = unpack(Last(bar, "SetStatusBarColor") or {})
		assert(vr == r and vg == g and vb == b, "the ring wears the druid's colour, tinted when the talons were built")
	end
	Clean(env, K, "first bear form")
end

-- A spellbook update or the end of combat leaves a gain playing on the combo crowns.
for _, class in ipairs({ "ROGUE", "DRUID" }) do
	local env, K, ns = New(class)
	env._powerType = 3
	env.FireEvent("UPDATE_SHAPESHIFT_FORM")
	env.GetComboPoints = function() return 1 end
	env.FireEvent("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
	local rise = ns.SlabCrown.state.pips[1].rise
	for _, event in ipairs({ "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		env.FireEvent(event)
		assert(rise:IsShown() and rise.anim:IsPlaying(), class .. ": " .. event .. " leaves the gain playing")
	end
	Clean(env, K, class .. " combo motion")
end

-- A palette edit recolours the full ring as it does the crest's other class colours.
do
	local env, K, ns = New("MAGE")
	K.Theme.SetPalette({ MAGE = { r = 0.77, g = 0.12, b = 0.33 } }, 0)
	env.RunTimers()
	for _, bar in ipairs(ns.SlabCrown.state.crown.ring) do
		local r, g, b = unpack(Last(bar, "SetStatusBarColor"))
		assert(r == 0.77 and g == 0.12 and b == 0.33, "the ring takes the edited class colour")
	end
	Clean(env, K, "palette")
end

-- Aura slots without the application bar cannot be fed: no crown, and the unit frames keep the seat.
do
	local env, K, ns = New("MAGE", { setup = function(e)
		local create = e.CreateFrame
		e.CreateFrame = function(kind, ...)
			local frame = create(kind, ...)
			if kind == "AuraContainer" then
				local add = frame.AddAuraSlot
				frame.AddAuraSlot = function(self, ...)
					local button = add(self, ...)
					button.SetApplicationBar = false
					return button
				end
			end
			return frame
		end
	end })
	assert(not ns.SlabCrown.state.crown and not K.Widgets.ClassCrown(), "no application bar: nothing shows and the seat stays free")
	Clean(env, K, "no application bar")
end

-- A priest without Shadow Weaving gets nothing, and learning it brings the candles.
do
	local learned = false
	local env, K, ns = New("PRIEST", { known = false })
	assert(not ns.SlabCrown.state.crown, "a priest without the talent has no crown")
	env.C_SpellBook.IsSpellKnown = function(id) return learned and id == 15257 end
	learned = true
	env.FireEvent("SPELLS_CHANGED")
	assert(ns.SlabCrown.state.crown, "learning Shadow Weaving lights the candles' crown")
	Clean(env, K, "priest talent")
end

-- While the game keeps auras secret the slots are not built; they are once it stops.
do
	local secret = true
	local env, K, ns = New("WARRIOR", { setup = function(e)
		e.C_Secrets = e.C_Secrets or {}
		e.C_Secrets.ShouldAurasBeSecret = function() return secret end
	end })
	assert(not ns.SlabCrown.state.crown and #env._slotContainers == 0, "secret auras: nothing is built")
	secret = false
	env.FireEvent("PLAYER_REGEN_ENABLED")
	assert(ns.SlabCrown.state.crown, "built once auras are open")
	local blade = ns.SlabCrown.state.crown.pips[1].blade
	local slot = blade:GetParent()
	assert(slot._applicationBar[2].interpolation == 1, "Full eases the art in")
	local bind, tries = slot.SetApplicationBar, 0
	slot.SetApplicationBar = function(...) tries = tries + 1 return bind(...) end
	secret = true
	K.Options.Write("Medallions", "motion", "off")
	assert(tries == 0 and slot._applicationBar[2].interpolation == 1, "while the game guards its aura buttons the binding waits, untried")
	secret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	assert(slot._applicationBar[2].interpolation == 0, "and Off takes once the restriction ends")
	Clean(env, K, "secret auras")
end

-- Every crown's auras loop only for the stacks the player's aura holds (on the player, or on the target for a warrior, a
-- priest and a bear, a bear's only its own Lacerate), only at Full with the crest awake, and never while auras are secret;
-- otherwise each piece holds its first frame (review of the hunter auras: hidden arrows kept looping, and the loops stayed
-- bound while auras were secret; the crown pip auras: one rule for every class).
for _, class in ipairs(ORDER) do
	local spec, reads = SPEC[class], 0
	local env, K, ns = New(class, { setup = function(e)
		e.C_Secrets = { ShouldAurasBeSecret = function() return e._aurasSecret == true end }
		local base = e.C_Spell.GetSpellName
		e.C_Spell.GetSpellName = function(id) return NAMES[id] or base(id) end
		Slots.Readings(e)
		for _, api in ipairs({ "GetUnitAuraBySpellID", "GetAuraDataBySpellName" }) do
			local read = e.C_UnitAuras[api]
			e.C_UnitAuras[api] = function(unit, ...)
				if e._aurasSecret then reads = reads + 1 return nil end
				if unit == "target" and not e._target then return nil end
				return read(unit, ...)
			end
		end
	end })
	local crown = ns.SlabCrown.state.crown
	local function Burning()
		local undrawn = not env._aurasSecret and Pieces(crown) or {}
		assert(#undrawn == 0, class .. ": " .. #undrawn .. " shown crown textures have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
		local lit = {}
		for i, p in ipairs(crown.pips) do
			local a = p.aura
			assert(a.loop:IsPlaying() == a.lit:IsShown(), class .. " piece " .. i .. " loops exactly while it shows")
			assert(a.gate:GetAlpha() == (a.lit:IsShown() and 0 or 1), class .. " piece " .. i .. "'s still copy shows exactly while it does not burn")
			lit[i] = a.loop:IsPlaying() and "1" or "0"
		end
		return table.concat(lit)
	end
	local function Want(n)
		return string.rep("1", n) .. string.rep("0", spec.count - n)
	end
	local stack = { id = AURAS[class], count = 1, harmful = spec.unit == "target", mine = true }
	local function Stack(n)
		stack.count = n
		Slots.Set(env, spec.unit, n > 0 and { stack } or nil)
		env.FireEvent("UNIT_AURA", spec.unit, {})
	end
	env.SetTarget(true)
	env.RunTimers()
	assert(Burning() == Want(0), class .. ": at Full with the crest awake and no stack, nothing loops")
	Stack(1)
	assert(Burning() == Want(1), class .. ": one stack burns the first piece alone")
	Stack(2)
	assert(Burning() == Want(2), class .. ": two stacks burn two pieces")
	Stack(spec.count)
	assert(Burning() == Want(spec.count), class .. ": the maximum burns every piece")
	Stack(1)
	assert(Burning() == Want(1), class .. ": losing stacks stops the later pieces' loops")
	local last = crown.pips[spec.count].aura
	assert(last.still:GetParent():GetParent() == last.bars[1] and last.gate:GetAlpha() == 1, class .. ": and hands each back to its still copy on the stack's fill, which drains")
	if class == "DRUID" then
		local other = { id = AURAS[class], count = 4, harmful = true, mine = false }
		Slots.Set(env, spec.unit, { other })
		env.FireEvent("UNIT_AURA", spec.unit, {})
		assert(Burning() == Want(0), "another druid's Lacerate on the target burns none of the bear's talons")
		stack.count = 3
		Slots.Set(env, spec.unit, { other, stack })
		env.FireEvent("UNIT_AURA", spec.unit, {})
		assert(Burning() == Want(3), "beside another druid's four, the bear's own three stacks burn three")
	end
	Stack(2)
	AB.Hiding(env)
	ns.Slab.hub:Hide()
	assert(Burning() == Want(0), class .. ": the crest hidden by an ancestor: every loop stops")
	Stack(3)
	assert(Burning() == Want(0), class .. ": and a stack gained while hidden starts none")
	Stack(2)
	ns.Slab.hub:Show()
	assert(Burning() == Want(2), class .. ": shown again, the two held stacks burn")
	-- A switch between two targets keeps the crest awake, so only the crown's unit decides what burns.
	if spec.unit == "target" then
		Slots.Set(env, "target", nil)
	end
	env.SetTarget(true)
	env.RunTimers()
	assert(not ns.Slab.Resting() and Burning() == Want(spec.unit == "target" and 0 or 2), class .. ": a new target without the stacks burns " .. (spec.unit == "target" and "none" or "the player's two still"))
	Slots.Set(env, spec.unit, { stack })
	env.SetTarget(true)
	env.RunTimers()
	assert(not ns.Slab.Resting() and Burning() == Want(2), class .. ": back on a target with two stacks, the two burn again")
	env.SetTarget(false)
	env.RunTimers()
	assert(ns.Slab.Resting() and Burning() == Want(0), class .. ": the crest resting: every loop stops and the still copies show")
	env.SetTarget(true)
	env.RunTimers()
	assert(Burning() == Want(2), class .. ": woken with two stacks still up, their two loops play again")
	K.Options.Write("Medallions", "motion", "calm")
	assert(Burning() == Want(0), class .. ": Calm shows the still copies")
	K.Options.Write("Medallions", "motion", "full")
	assert(Burning() == Want(2), class .. ": back to Full the held stacks burn")
	env._aurasSecret = true
	env.FireEvent("UNIT_AURA", spec.unit, {})
	assert(Burning() == Want(0), class .. ": auras going secret stop every loop and the engine-fed still copies show")
	Stack(3)
	assert(Burning() == Want(0), class .. ": a stack gained while auras are secret still burns nothing")
	for _, motion in ipairs({ "calm", "off", "full" }) do
		K.Options.Write("Medallions", "motion", motion)
		assert(Burning() == Want(0), class .. ": while auras are secret, " .. motion .. " plays nothing")
	end
	assert(reads == 0, class .. ": and the crown never reads an aura while auras are secret")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	assert(Burning() == Want(3), class .. ": once the restriction ends the three held stacks burn")
	Stack(0)
	assert(Burning() == Want(0), class .. ": the aura gone, nothing loops")
	Clean(env, K, class .. " crown auras")

	-- A crest whose auras go secret before any stack shows its still copies first while it may not anchor them, so the
	-- restriction's end is what anchors them again.
	local function Secret(count)
		local senv, SK, sns = New(class, { setup = function(e)
			e.C_Secrets = { ShouldAurasBeSecret = function() return e._aurasSecret == true end }
			local base = e.C_Spell.GetSpellName
			e.C_Spell.GetSpellName = function(id) return NAMES[id] or base(id) end
			Slots.Readings(e)
		end })
		senv.SetTarget(true)
		senv.RunTimers()
		senv._aurasSecret = true
		senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
		stack.count = count
		Slots.Set(senv, spec.unit, { stack })
		senv.FireEvent("UNIT_AURA", spec.unit, {})
		return senv, SK, sns.SlabCrown.state.crown
	end
	local function Loops(c)
		local lit = {}
		for i, p in ipairs(c.pips) do lit[i] = p.aura.loop:IsPlaying() and "1" or "0" end
		return table.concat(lit)
	end
	local senv, SK, scrown = Secret(3)
	-- The engine's aura buttons are forbidden to addon code while auras are secret, so the stub's own fields are read.
	local node = scrown.pips[3].aura.still
	while node and rawget(node, "_shown") do node = rawget(node, "_parent") end
	assert(node == nil and rawget(scrown.pips[3].aura.still, "_rectInvalid"), class .. ": under secret auras the third piece first shows its still copy, not yet anchored")
	senv._aurasSecret = false
	senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	local undrawn = Pieces(scrown)
	assert(#undrawn == 0, class .. ": once the restriction ends " .. #undrawn .. " shown crown textures still have an invalid rect, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
	assert(Loops(scrown) == Want(3), class .. ": and its three held stacks burn, no more: " .. Loops(scrown))
	Clean(senv, SK, class .. " crown first shown under secret auras")

	-- KSTY-331: the maximum first reached while auras are secret, when Lua may touch nothing under the aura buttons, shows
	-- the ring's glyphs and halo, so they must draw then.
	senv, SK, scrown = Secret(spec.count)
	for i, part in ipairs({ "glyphs", "halo" }) do
		local drawn = Slots.Engine(senv, function()
			local art = scrown.ring[i]:GetStatusBarTexture()
			return Full(senv, scrown.ring[i]) and art:IsVisible() and art:IsRectValid()
		end)
		assert(drawn, class .. ": a maximum first reached under secret auras shows the ring's " .. part .. " and they draw then")
	end
	senv._aurasSecret = false
	senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	undrawn = Pieces(scrown)
	assert(#undrawn == 0, class .. ": once the restriction ends " .. #undrawn .. " shown crown textures still have an invalid rect, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
	assert(Loops(scrown) == Want(spec.count), class .. ": and every held stack burns: " .. Loops(scrown))
	Clean(senv, SK, class .. " crown first full under secret auras")
end

-- The hunter's arrows stay clear of the hawk perches.
do
	local env, K, ns = New("HUNTER")
	local hawks = ns.SlabHawks.state.perches
	assert(#hawks == 2 and hawks[1].holder:IsShown(), "the hunter knows Summon Hawk, so the perches show")
	for _, p in ipairs(ns.SlabCrown.state.crown.pips) do
		local _, _, _, x, y = p.frame:GetPoint(1)
		for _, perch in ipairs(hawks) do
			local _, _, _, hx, hy = perch.holder:GetPoint(1)
			local side = math.rad(p.axis)
			local across = math.abs((hx - x) * math.sin(side) - (hy - y) * math.cos(side))
			assert(across > 21 + 6, "arrow " .. p.i .. " passes the perch at " .. hx .. " by " .. across)
		end
	end
	Clean(env, K, "hunter perches")
end


-- Classes with no crown, and a priest without Shadow Weaving, create no slots and listen for nothing new.
for _, class in ipairs({ "PALADIN", "WARLOCK", "ROGUE", "SHAMAN", "PRIEST" }) do
	local env, K, ns = New(class, { known = class ~= "PRIEST" })
	assert(not ns.SlabCrown.state.crown and #env._slotContainers == 0, class .. " has no fed crown")
	local events = { "PLAYER_TOTEM_UPDATE", "PLAYER_TARGET_CHANGED", unpack(EXTRA) }
	local on = {}
	for i, event in ipairs(events) do on[i] = Listening(env, event) end
	K.Store.Profile().UnitFrames = { resource = { classPips = false } }
	K.Callbacks.Fire("SettingChanged", "UnitFrames", "resource.classPips", false)
	for i, event in ipairs(events) do
		local crowned = class == "ROGUE" and event ~= "PLAYER_TOTEM_UPDATE" and event ~= "PLAYER_REGEN_ENABLED" and 1 or 0
		assert(on[i] == Listening(env, event) + crowned, class .. " listens for " .. event .. " only for its own crown")
	end
	Clean(env, K, class)
end

print("actionbars medallions class crowns ok")
