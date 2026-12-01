-- test-unitframes-frames-crowns.lua: under Frames the player's class resource row holds the crowns the game feeds, upright, as the rogue's daggers stand: a warrior's 5 banners, a priest's 5 candles (with Shadow Weaving only), a mage's 4 shards, a hunter's 3 arrows, a bear's 5 talons standing on its druid bar's fill (one pixel lower than clear of it, so their glow clears the Frames swing timer on small screens), which sits where a cat's does (in the row's middle at full height without them, and keeping a pixel, as a cat's does, in a 6-unit row), and a shaman's 3 Lightning Shield storm orbs; each piece is the dagger's size, centred on the plain pips' places, its glow and lit art application bars Blizzard's aura slots feed (Immediate at Motion Off), the full row glows at the maximum, and the row has a mover; Class-themed pips off, Medallions or no source shows nothing; a spellbook update brings a learnt crown and secret auras put the build off until combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")
local W = U.W

local SPEC = {
	WARRIOR = { art = "PipBanner", count = 5, unit = "target", known = 7386, aura = 7386 },
	PRIEST = { art = "PipCandle", count = 5, unit = "target", known = 15257, aura = 15258 },
	MAGE = { art = "PipShard", count = 4, unit = "player", known = 400574, aura = 400573 },
	HUNTER = { art = "PipArrow", count = 3, unit = "player", known = 1310687, aura = 1310687 },
	DRUID = { art = "PipTalon", count = 5, unit = "target", known = 1328617, aura = 1328617 },
	SHAMAN = { art = "PipStorm", count = 3, unit = "player", known = 10432, aura = 10432 },
	PALADIN = { art = "PipShard", count = 5, unit = "player", known = 20049, aura = 20050 },
}
local ORDER = { "WARRIOR", "PRIEST", "MAGE", "HUNTER", "DRUID", "SHAMAN", "PALADIN" }
-- Each crown's upright aura sheet (Core/Tokens.lua auraPip<Name>90; the hunter's is the arrow figure's, the paladin's the
-- shard in holy light).
local SHEETS = { WARRIOR = "Auras\\Pips\\Banner90", PRIEST = "Auras\\Pips\\Candle90", MAGE = "Auras\\Pips\\Shard90", HUNTER = "Auras\\Figures\\Arrow90",
	DRUID = "Auras\\Pips\\Talon90", SHAMAN = "Auras\\Pips\\Storm90", PALADIN = "Auras\\Pips\\ShardHoly90" }

-- The target debuffs the crowns read by name with their filter (Sunder Armor's ranks share one name; 20243 is Devastate's own).
local NAMES = { [7386] = "Sunder Armor", [7405] = "Sunder Armor", [8380] = "Sunder Armor", [11596] = "Sunder Armor", [11597] = "Sunder Armor",
	[20243] = "Devastate", [15258] = "Shadow Weaving", [1328617] = "Lacerate", [1328616] = "Lacerate", [414644] = "Lacerate",
	[1235826] = "Lacerate", [1235827] = "Lacerate" }
local function Names(e)
	local base = e.C_Spell.GetSpellName
	e.C_Spell.GetSpellName = function(id) return NAMES[id] or base(id) end
end

-- AGENTS.md, Draw on first show: in game a texture anchored while hidden read IsRectValid false and was not drawn when it
-- showed, so every shown texture under the crown is walked: each piece, its aura's copies and the full row's glow at the
-- maximum (KSTY-331: that glow kept an invalid rect).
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
	local env, K, ns = U.New({
		saved = {
			version = U.DbVersion(),
			profiles = { Default = { UnitFrames = { enabled = true }, HudStyle = { style = opts.style or "frames" } } },
			characters = {},
		},
		setup = function(e)
			Slots.Install(e)
			local player = e._units.player
			player.class = class
			player.powerType, player.powerToken = class == "DRUID" and 1 or class == "ROGUE" and 3 or 0, class == "DRUID" and "RAGE" or "MANA"
			e.C_SpellBook = e.C_SpellBook or {}
			e.C_SpellBook.IsSpellKnown = function(id) return opts.known ~= false and SPEC[class] and id == SPEC[class].known end
			Names(e)
			Slots.Readings(e)
			if opts.setup then opts.setup(e) end
		end,
	})
	return env, K, ns
end

local function Reveal(env, value)
	return env.issecretvalue(value) and env.Reveal(value) or value
end

local function Lit(env, p)
	local bar = p.blade
	local low = bar:GetMinMaxValues()
	local value = W.LastCall(bar, "SetValue")
	return bar:IsShown() and bar:GetParent():IsShown() and value ~= nil and Reveal(env, value[1]) > low
end

-- The full row's glow is an application bar from one under the full count to it, so it is full only at the maximum.
local function Full(env, bar)
	local _, high = bar:GetMinMaxValues()
	local value = W.LastCall(bar, "SetValue")
	return bar:IsVisible() and value ~= nil and Reveal(env, value[1]) >= high
end

-- Dark draws no fill at all: hidden, or fed no more than its minimum, so a part-filled glow fails it as a full one does.
local function Dark(env, bar)
	local low = bar:GetMinMaxValues()
	local value = W.LastCall(bar, "SetValue")
	return not bar:IsVisible() or value == nil or Reveal(env, value[1]) <= low
end

local function Clean(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": " .. tostring(env._errors[1]))
end

local function Listening(env, event)
	local n = 0
	for _, f in ipairs(env._frames) do
		if f._events and f._events[event] then n = n + 1 end
	end
	return n
end

-- The rogue's daggers set the size every piece takes; a cat's claws, which share the row with the druid bar, a bear's.
local renv, RK, rns = New("ROGUE")
local dagger = rns.Pips.state.pips[1].frame:GetWidth()
assert(rns.Resource.state.themed and not rns.Resource.state.fed and dagger > 0 and not rns.Pips.state.watching, "a rogue keeps its combo row, no fed crown and no spellbook watch")
Clean(renv, RK, "rogue")
local cenv, CK, cns = New("DRUID", { setup = function(e) e._units.player.powerType, e._units.player.powerToken = 3, "ENERGY" end })
local claw = cns.Pips.state.pips[1].frame:GetWidth()
assert(cns.Resource.state.themed and not cns.Resource.state.fed and claw > 0, "a cat keeps its claws and no fed crown")
Clean(cenv, CK, "cat")

for _, class in ipairs(ORDER) do
	local spec = SPEC[class]
	local env, K, ns = New(class)
	local R, P = ns.Resource.state, ns.Pips.state
	local crown = P.crown
	assert(R.fed and crown and #crown.pips == spec.count, class .. ": the Frames row holds a fed crown of " .. spec.count)
	local function Loops()
		local undrawn = Pieces(crown)
		assert(#undrawn == 0, class .. ": " .. #undrawn .. " shown row textures have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
		local lit = 0
		for _, p in ipairs(crown.pips) do
			if p.aura.loop:IsPlaying() then lit = lit + 1 end
		end
		return lit
	end
	assert(Loops() == 0, class .. ": on its first show the dormant row draws every texture")
	assert(R.content:IsShown() and crown.holder:IsShown() and K.Layout.Live("unitframes.resource"), class .. ": the row shows and has a mover")
	for i, pip in ipairs(R.pips) do
		assert(not pip:IsShown(), class .. ": plain pip " .. i .. " stays hidden")
	end
	local n = spec.count
	for i, p in ipairs(crown.pips) do
		assert(tostring(W.LastCall(p.steel, "SetTexture")[1]):find(spec.art .. "Steel90.png", 1, true), class .. " piece " .. i .. " is upright dormant steel")
		-- The crown pip auras: under Frames too every crown's piece burns its upright figure's aura over its art drawn black.
		assert(tostring(W.LastCall(p.aura.moving, "SetTexture")[1]):find(SHEETS[class] .. ".png", 1, true), class .. " piece " .. i .. " burns its upright figure's aura")
		assert(not p.aura.loop:IsPlaying(), class .. ": and with no stack held its loop waits")
		assert(tostring(W.LastCall(p.blade, "SetStatusBarTexture")[1]):find(spec.art .. "90.png", 1, true), class .. " piece " .. i .. " lights its upright art")
		assert(math.abs(p.frame:GetWidth() - (class == "DRUID" and claw or dagger)) < 1e-6, class .. " piece " .. i .. " is the size of the combo pieces")
		local point, anchor, rel, x, y = p.frame:GetPoint(1)
		local mirror = select(4, crown.pips[n + 1 - i].frame:GetPoint(1))
		local centred = anchor == R.pips[3] and y == 0
		if class == "DRUID" then centred = point == "BOTTOM" and anchor == R.mana and rel == "TOP" and y == 0 end
		assert(centred and math.abs(x + mirror) < 1e-6, class .. " piece " .. i .. " is centred on the plain pips' places (a bear's standing on its druid bar's fill)")
		assert(not p.frame._scripts.OnUpdate, class .. ": no piece runs OnUpdate")
	end
	if n == 5 then
		local _, _, _, x2 = crown.pips[2].frame:GetPoint(1)
		local _, _, _, x1 = crown.pips[1].frame:GetPoint(1)
		local a, b = R.pips[1]:GetPoint(1), R.pips[2]:GetPoint(1)
		assert(a and b and x2 - x1 > 0, class .. ": five pieces keep the pips' order, left to right")
	end
	if class == "DRUID" then
		assert(R.showMana and R.mana:IsShown(), "a bear keeps its druid bar under the talons")
		-- Standing on the druid bar in the row's middle, the talons reached up into the swing timer the Frames layout
		-- stacks above the row; seated along the row's foot, where a cat's druid bar sits, they stand as low as its claws.
		local place, height = { R.mana:GetPoint(1) }, R.mana.opts.height
		local catBar = cns.Resource.state.mana
		local cat = { catBar:GetPoint(1) }
		assert(height == catBar.opts.height and place[4] == cat[4] and place[5] == cat[5], "the talons seat the druid bar where a cat's sits, at its height (" .. height .. " at " .. place[5] .. ", a cat's " .. catBar.opts.height .. " at " .. cat[5] .. ")")
		K.Options.Write("UnitFrames", "resource.classPips", false)
		local plain, rowHeight = { R.mana:GetPoint(1) }, K.Setup.Layouts.Element("unitframes.resource").height
		assert(R.mana.opts.height == ns.Resource.MANA_MAX and math.abs(plain[5] + (rowHeight - ns.Resource.MANA_MAX) / 2) < 1e-6, "without the talons the druid bar keeps its full height in the row's middle (" .. R.mana.opts.height .. " at " .. plain[5] .. ")")
		K.Options.Write("UnitFrames", "resource.classPips", true)
		-- A row resized to 6 units, one unit a pixel: the foot seat is the row's (6 - 2) / 2 = 2-unit mana share, all of it
		-- inside the bar's 2-unit inset from the row's foot, so the bar drew nothing. It keeps one pixel, its top 3 units down.
		for _, form in ipairs({ { "a bear's", R, K }, { "a cat's", cns.Resource.state, CK } }) do
			local S, width = form[2], form[2].holder:GetWidth()
			assert(form[3].Widgets.Border(S.content) == 1, "the test screen draws one unit a pixel")
			S.holder:SetSize(width, 6)
			local seat = { S.mana:GetPoint(1) }
			assert(S.mana:IsShown() and S.mana.opts.height == 1 and seat[5] == -3, form[1] .. " druid bar keeps one pixel in a 6-unit row (" .. S.mana.opts.height .. " at " .. seat[5] .. ")")
			S.holder:SetSize(width, rowHeight)
		end
	end

	local aura = { id = spec.aura, count = 1, harmful = spec.unit == "target", mine = true }
	Slots.Set(env, spec.unit, { aura })
	assert(Lit(env, crown.pips[1]) and not Lit(env, crown.pips[2]), class .. ": one stack lights one piece")
	-- The engine shows the piece's aura before the addon hears UNIT_AURA, so its first show draws without the event.
	local first = Pieces(crown)
	assert(#first == 0, class .. ": the first lit piece's aura draws on its first show, before UNIT_AURA, but " .. tostring(first[1] and first[1]:GetTexture()) .. " does not")
	env.FireEvent("UNIT_AURA", spec.unit, {})
	assert(Loops() == 1, class .. ": the event burns the first lit piece")
	assert(Dark(env, crown.glow), class .. ": one stack lights none of the full row's glow")
	local function Warmth(i)
		local slot = crown.container._slots["heat" .. i]
		local bar = slot and slot.frame._applicationBar[1]
		if not bar then return false end
		local low, high = bar:GetMinMaxValues()
		return bar:IsShown() and (Reveal(env, W.LastCall(bar, "SetValue")[1]) - low) / (high - low) >= 1, bar
	end
	if class == "PALADIN" then
		assert(not crown.container._slots.heat1, "a paladin's Vengeance row has no Rising heat")
	else
		assert(Warmth(1) and not Warmth(2), class .. ": Rising heat lights one step of the row's glow per stack")
	end
	aura.count = n - 1
	Slots.Set(env, spec.unit, { aura })
	assert(Dark(env, crown.glow), class .. ": one stack below the maximum the full row's glow draws no fill")
	aura.count = n
	Slots.Set(env, spec.unit, { aura })
	local art, peak = crown.glow:GetStatusBarTexture(), Pieces(crown)
	assert(Full(env, crown.glow) and art:IsVisible() and art:IsRectValid(), class .. ": the maximum lights the full row's glow and it draws on that first show, before UNIT_AURA")
	assert(#peak == 0, class .. ": the row draws on its first show at the maximum, but " .. tostring(peak[1] and peak[1]:GetTexture()) .. " does not")
	env.FireEvent("UNIT_AURA", spec.unit, {})
	for i, p in ipairs(crown.pips) do
		assert(p.aura.loop:IsPlaying() and p.aura.lit:IsShown(), class .. ": at Full under Frames the maximum burns piece " .. i)
	end
	K.Options.Write("Medallions", "motion", "calm")
	assert(not crown.pips[1].aura.loop:IsPlaying() and crown.pips[1].aura.gate:GetAlpha() == 1, class .. ": Calm shows the still frame")
	K.Options.Write("Medallions", "motion", "full")
	assert(crown.pips[1].aura.loop:IsPlaying(), class .. ": back to Full it burns")
	for i, p in ipairs(crown.pips) do
		assert(Lit(env, p) and env.issecretvalue(W.LastCall(p.blade, "SetValue")[1]), class .. " piece " .. i .. " lights from the game's secret count")
	end
	assert(Full(env, crown.glow), class .. ": the full row glows")
	if class ~= "PALADIN" then
		assert(Warmth(n), class .. ": every Rising heat step is warm at the maximum")
		K.Store.Profile().ActionBars = { crestHeat = false }
		K.Callbacks.Fire("SettingChanged", "ActionBars", "crestHeat", false)
		assert(select(2, Warmth(1)):GetAlpha() == 0, class .. ": the Rising heat switch hides the steps")
		K.Store.Profile().ActionBars = nil
		K.Callbacks.Fire("SettingChanged", "ActionBars", "crestHeat", true)
		assert(select(2, Warmth(1)):GetAlpha() > 0, class .. ": and brings them back")
	end
	assert(tostring(W.LastCall(crown.glow, "SetStatusBarTexture")[1]):find("Glow", 1, true) and W.LastCall(crown.glow:GetStatusBarTexture(), "SetBlendMode")[1] == "ADD", class .. ": a soft added glow, as under the combo row")
	K.Options.Write("Medallions", "motion", "off")
	aura.count = 2
	Slots.Set(env, spec.unit, { aura })
	assert(W.LastCall(crown.pips[1].blade, "SetValue")[2] == 0, class .. ": Motion Off shows the end state")
	K.Options.Write("Medallions", "motion", "full")
	Slots.Set(env, spec.unit, nil)
	assert(not Lit(env, crown.pips[1]) and crown.pips[1].frame:IsShown(), class .. ": a lost aura leaves the dormant row")
	aura.count = 3
	Slots.Set(env, spec.unit, { aura })
	env.FireEvent("UNIT_AURA", spec.unit, {})
	assert(Loops() == 3, class .. ": three stacks burn three pieces")
	R.content:Hide()
	R.content:Show()
	assert(Loops() == 3, class .. ": shown again, the three lit pieces draw and burn")
	-- A new target arrives with only PLAYER_TARGET_CHANGED: its auras are already the engine's, with no UNIT_AURA for it.
	if spec.unit == "target" then
		Slots.Set(env, "target", nil)
	end
	env.SetTarget(true)
	assert(Loops() == (spec.unit == "target" and 0 or 3), class .. ": a switch to a target without the stacks burns " .. (spec.unit == "target" and "none" or "the player's three still"))
	Slots.Set(env, spec.unit, { aura })
	env.SetTarget(true)
	assert(Loops() == 3, class .. ": back on a target with three stacks, the three burn again")
	Slots.Set(env, spec.unit, nil)
	env.FireEvent("UNIT_AURA", spec.unit, {})
	assert(Loops() == 0, class .. ": the aura gone, nothing burns")

	local target = Listening(env, "PLAYER_TARGET_CHANGED")
	K.Options.Write("UnitFrames", "resource.classPips", false)
	assert(not R.fed and not crown.holder:IsShown() and crown.container._enabled == false, class .. ": Class-themed pips off hides the row and stops the feed")
	assert(spec.unit ~= "target" or Listening(env, "PLAYER_TARGET_CHANGED") == target - 1, class .. ": off stops following the target")
	assert(class == "DRUID" or not K.Layout.Live("unitframes.resource"), class .. ": the empty element has no mover")
	K.Options.Write("UnitFrames", "resource.classPips", true)
	assert(R.fed and crown.holder:IsShown(), class .. ": on again")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(not R.fed and not crown.holder:IsShown(), class .. ": Medallions takes the row away")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(R.fed and crown.holder:IsShown(), class .. ": Frames brings it back")
	Clean(env, K, class)

	-- A row whose auras go secret before any stack shows its still copies first while it may not anchor them, so the
	-- restriction's end is what anchors them again.
	local secret = false
	local function Secret(count)
		local senv, SK, sns = New(class, { setup = function(e)
			e.C_Secrets = e.C_Secrets or {}
			e.C_Secrets.ShouldAurasBeSecret = function() return secret end
		end })
		secret = true
		senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
		aura.count = count
		Slots.Set(senv, spec.unit, { aura })
		senv.FireEvent("UNIT_AURA", spec.unit, {})
		return senv, SK, sns.Pips.state.crown
	end
	local function Burns(c, held)
		for i, p in ipairs(c.pips) do
			assert(p.aura.loop:IsPlaying() == (i <= held), class .. ": once the restriction ends piece " .. i .. (i <= held and " burns" or " stays still") .. " for " .. held .. " held stacks")
		end
	end
	local senv, SK, scrown = Secret(3)
	-- The engine's aura buttons are forbidden to addon code while auras are secret, so the stub's own fields are read.
	local node = scrown.pips[3].aura.still
	while node and rawget(node, "_shown") do node = rawget(node, "_parent") end
	assert(node == nil and rawget(scrown.pips[3].aura.still, "_rectInvalid"), class .. ": under secret auras the third piece first shows its still copy, not yet anchored")
	secret = false
	senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	local undrawn = Pieces(scrown)
	assert(#undrawn == 0, class .. ": once the restriction ends " .. #undrawn .. " shown row textures still have an invalid rect, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
	Burns(scrown, 3)
	Clean(senv, SK, class .. " row first shown under secret auras")

	-- KSTY-331: the maximum first reached while auras are secret, when Lua may touch nothing under the aura buttons, shows
	-- the full row's glow, so it must draw then.
	senv, SK, scrown = Secret(n)
	local drawn = Slots.Engine(senv, function()
		local glow = scrown.glow:GetStatusBarTexture()
		return Full(senv, scrown.glow) and glow:IsVisible() and glow:IsRectValid()
	end)
	assert(drawn, class .. ": a maximum first reached under secret auras shows the full row's glow and it draws then")
	secret = false
	senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	undrawn = Pieces(scrown)
	assert(#undrawn == 0, class .. ": once the restriction ends " .. #undrawn .. " shown row textures still have an invalid rect, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
	Burns(scrown, n)
	Clean(senv, SK, class .. " row first full under secret auras")

	local menv, MK, mns = New(class, { style = "medallions" })
	assert(not mns.Resource.state.fed and next(mns.Pips.state.fed) == nil, class .. ": under Medallions the unit frames build nothing")
	Clean(menv, MK, class .. " medallions")
	local nenv, NK, nns = New(class, { known = false })
	assert(not nns.Resource.state.fed and next(nns.Pips.state.fed) == nil, class .. " without the spell has no row")
	Clean(nenv, NK, class .. " unknown")
end

-- Learning the spell brings the row on the spellbook update; secret auras put the build off until combat ends.
do
	local known, lock = false, true
	local env, K, ns = New("PRIEST", { setup = function(e)
		e.C_SpellBook.IsSpellKnown = function(id) return known and id == 15257 end
		e.C_Secrets = e.C_Secrets or {}
		e.C_Secrets.ShouldAurasBeSecret = function() return lock end
	end })
	assert(not ns.Resource.state.fed, "an untalented priest has no row")
	known = true
	env.FireEvent("SPELLS_CHANGED")
	assert(not ns.Resource.state.fed and next(ns.Pips.state.fed) == nil and Listening(env, "PLAYER_REGEN_ENABLED") > 0, "learnt in combat: the build waits for combat to end")
	lock = false
	env.FireEvent("PLAYER_REGEN_ENABLED")
	assert(ns.Resource.state.fed and ns.Pips.state.crown.holder:IsShown(), "combat over: the candles show")
	Clean(env, K, "learn")
end

-- Other classes, a paladin with none of Vengeance, Holy Shield or Reckoning, and a caster-form druid, get no row.
for _, class in ipairs({ "WARLOCK" }) do
	local env, K, ns = New(class)
	assert(not ns.Resource.state.fed and next(ns.Pips.state.fed) == nil and not ns.Pips.state.watching, class .. " gets nothing and watches no spellbook")
	Clean(env, K, class)
end
do
	local env, K, ns = New("PALADIN", { known = false })
	assert(not ns.Resource.state.fed and next(ns.Pips.state.fed) == nil, "a paladin without the talents gets no jewels")
	Clean(env, K, "paladin without talents")
end
do
	local env, K, ns = New("DRUID", { setup = function(e) e._units.player.powerType, e._units.player.powerToken = 0, "MANA" end })
	assert(not ns.Resource.state.fed and not ns.Resource.state.content:IsShown(), "a caster-form druid has no row")
	Clean(env, K, "caster druid")
end

-- Rising heat's switch only repaints the steps: no relayout, and a step under an aura button waits until auras are readable and combat has ended.
do
	local env, K, ns = New("WARRIOR", { setup = function(e) e.C_Secrets = { ShouldAurasBeSecret = function() return e._aurasSecret == true end } end })
	local bar = ns.Pips.state.heat[1]
	local function Alpha() return Slots.Engine(env, function() return bar:GetAlpha() end) end
	assert(bar and bar.fed and Alpha() > 0, "the warrior's first heat step is lit by default")
	env._aurasSecret = true
	K.Store.Profile().ActionBars = { crestHeat = false }
	K.Callbacks.Fire("SettingChanged", "ActionBars", "crestHeat", false)
	assert(Alpha() > 0, "while auras are secret the step waits")
	env.SetCombat(true)
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	assert(Alpha() > 0, "readable auras in combat still write nothing under an aura button")
	env.SetCombat(false)
	assert(Alpha() == 0, "and the step hides once combat ends")
	K.Store.Profile().ActionBars = nil
	K.Callbacks.Fire("ProfileChanged")
	assert(Alpha() > 0, "a profile change paints it back")
	Clean(env, K, "heat switch")
end

print("unitframes frames crowns ok")
