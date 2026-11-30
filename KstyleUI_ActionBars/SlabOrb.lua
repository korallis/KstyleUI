-- SlabOrb.lua: each class's centrepiece in the crest's opening, the mage's power orb, the hunter's bow, the rogue's vial, the warrior's shield, the paladin's hammer, the warlock's soul shard, the shaman's totem, the druid's antlers and the priest's halo (docs/medallions-effects.md#mage-power-orb, #hunters-bow, #rogues-vial, #warriors-shield, #paladins-hammer, #warlocks-soul-shard, #shamans-totem, #druids-antlers, #priests-halo).
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Effects = K.Widgets, K.Tokens, K.Effects
local Medals = ns.SlabMedals

local Orb = {}
local NONE = {}
ns.SlabOrb = Orb

local OPENING, VESSEL, LIGHT, CORE, BURST, MENISCUS = 118, 1.05, 2.05, 2.9, 1.5, 8
local GLOW, GLOW_ALPHA, COVER, RIM = 1.3, 0.55, 2, 1.3
local CLEAR_BURST, FREE_BURST = 1.35, 1.47
local CENTRE_MIN, CENTRE_MAX = 0.6, 1.3
local RACES = { Human = 0.78, Gnome = 0.72, Orc = 0.74, Scourge = 0.76, Troll = 0.74, Skyborne = 0.74, Dwarf = 0.74, NightElf = 0.76, Tauren = 0.72 }
local SWAP, ENTER, GROW = 0.25, 0.25, 0.85
local FLARES = { { 0, 1, 0.05 }, { 1, 0, 0.25 } }
local SHOWS = {
	ready = { ready = 1, spent = 0 },
	spent = { ready = 0, spent = 1 },
	window = { ready = 1, spent = 1 },
}
local CLASSES = {
	MAGE = {
		art = "orb", overlay = "orbGlass", blend = "ADD", burst = "medBurstMage", flare = BURST,
		levels = { spent = 3, ready = 3, timer = 3, flare = 4, procs = 5, overlay = 26 },
		trees = {
			{ school = "Arcane", color = "schoolArcane", great = { 12042 } },
			{ school = "Fire", color = "schoolFire", great = { 11129 } },
			{ school = "Frost", color = "schoolFrost", great = { 12472, 11958 } },
		},
		fallback = { { 12051 }, { 25306, 10151, 10150, 10149, 10148, 8402, 8401, 8400, 3140, 145, 143, 133 } },
		procs = {
			{ token = "orbClear", spells = { 12536 } },
			{ token = "orbBarrage", spells = { 400589, 1326083 } },
			{ token = "orbHeat", spells = { 400625 }, stacks = 3, bands = true, school = "Fire" },
			{ token = "orbRime", spells = { 400670 }, stacks = 2, school = "Frost" },
		},
	},
	HUNTER = {
		art = "bow", overlay = "bowFrame", blend = "BLEND", burst = "medBurstHunter", flare = CLEAR_BURST,
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Beast", great = { 19574 } },
			{ school = "Marks", great = { 3045 } },
			{ school = "Survival", window = { 1310726 }, talent = { 1310532 } },
		},
		fallback = { { 3045 }, { 75 } },
		procs = {
			{ token = "bowRapid", spells = { 415407 }, school = "Marks" },
		},
	},
	ROGUE = {
		art = "vial", overlay = "vialFrame", blend = "BLEND", mask = "vialMask", burst = "medBurstRogue", flare = CLEAR_BURST, fill = { -0.77, 0.62 },
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Assassination", great = { 14177 } },
			{ school = "Combat", great = { 13750, 13877 } },
			{ school = "Subtlety", great = { 14183 } },
		},
		fallback = { { 1857, 1856 }, { 5277 } },
		procs = {
			{ token = "vialCold", spells = { 14177 } },
			{ token = "vialVenom", spells = { 1310703 }, school = "Assassination" },
			{ token = "vialPremeditation", spells = { 14183 }, school = "Subtlety" },
			{ token = "vialMark", spells = { 1316709, 1325756, 1325757, 1325758 }, unit = "target", filter = "HARMFUL|PLAYER", school = "Subtlety" },
		},
	},
	WARLOCK = {
		art = "shard", overlay = "shardFrame", blend = "BLEND", burst = "medBurstWarlock", flare = CLEAR_BURST,
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Affliction", great = { 18288 } },
			{ school = "Demonology", window = { 440873 }, talent = { 440870 } },
			{ school = "Destruction", talent = { 18096 }, steps = { { school = "Destruction", spells = { 426311 } }, { school = "Affliction", spells = { 1293816 } } } },
		},
		fallback = { { 17926, 17925, 6789 }, { 25307, 11661, 11660, 11659, 7641, 1106, 1088, 705, 695, 686 } },
		procs = {
			{ token = "shardAmplify", spells = { 18288 }, school = "Affliction" },
			{ token = "shardTrance", spells = { 17941 }, school = "Affliction" },
		},
	},
	WARRIOR = {
		art = "shield", overlay = "shieldFrame", blend = "BLEND", burst = "medBurstWarrior", flare = CLEAR_BURST,
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Arms", great = { 12292 } },
			{ school = "Fury", great = { 12328 } },
			{ school = "Prot", great = { 12975 } },
		},
		fallback = { { 1719 }, { 25286, 11567, 11566, 11565, 11564, 1608, 285, 284, 78 } },
		procs = {
			{ token = "shieldGore", spells = { 1323969 }, school = "Fury" },
			{ token = "shieldReckless", spells = { 1329555 }, stacks = 4, bands = true, school = "Fury", when = { 12319, 12971, 12972, 12973, 12974, 12292 } },
		},
	},
	DRUID = {
		art = "antler", overlay = "antlerFrame", under = true, blend = "BLEND", burst = "medBurstDruid", flare = CLEAR_BURST,
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Balance", window = { 408255 }, talent = { 408248 }, stacks = 4 },
			{ school = "Feral", great = { 22842 }, form = { forms = { 1 }, window = { 5217 } } },
			{ school = "Restoration", great = { 17116 } },
		},
		fallback = { { 29166 }, { 9912, 8905, 6780, 5180, 5179, 5178, 5177, 5176 } },
		procs = {
			{ token = "antlerSwift", spells = { 17116 }, school = "Restoration" },
			{ token = "antlerClear", spells = { 16870, 457342, 467735 }, school = "Feral" },
			{ token = "antlerClear", spells = { 16870, 457342, 467735 }, school = "Restoration" },
			{ token = "antlerLacerate", spells = { 1328617, 1328616, 414644, 1235826, 1235827, 414647 }, unit = "target", filter = "HARMFUL|PLAYER", stacks = 5, bands = true, school = "Feral", forms = { 5, 8 } },
		},
	},
	PALADIN = {
		art = "hammer", overlay = "hammerFrame", blend = "BLEND", burst = "medBurstPaladin", flare = CLEAR_BURST, compact = true,
		levels = { spent = 2, procs = 3, overlay = 14, ready = 15, timer = 15, flare = 16 },
		trees = {
			{ school = "Holy", great = { 20216 } },
			{ school = "Prot", great = { 1311015 } },
			{ school = "Ret", window = { 20050 }, talent = { 20049, 20056, 20057, 20058, 20059 }, stacks = 5 },
		},
		fallback = { { 10310, 2800, 633 }, { 20154, 21084 } },
		procs = {
			{ token = "hammerFavor", spells = { 20216 }, school = "Holy" },
			{ token = "hammerInfusion", spells = { 426065 }, school = "Holy" },
			{ token = "hammerShieldsworn", spells = { 1328544 }, school = "Prot" },
			{ token = "hammerReckoning", spells = { 1326084 }, stacks = 4, bands = true, school = "Prot" },
		},
	},
	SHAMAN = {
		art = "totem", overlay = "totemFrame", blend = "BLEND", burst = "medBurstShaman", flare = CLEAR_BURST, compact = true,
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Elemental", great = { 16166 } },
			{ school = "Enhancement", great = { 425336 } },
			{ school = "Restoration", great = { 16188 } },
		},
		fallback = { { 556 }, { 15208, 15207, 10392, 10391, 6041, 943, 915, 548, 529, 403 } },
		procs = {
			{ token = "totemStatic", spells = { 16246 }, school = "Elemental" },
			{ token = "totemGlobe", spells = { 408510 }, stacks = 3, school = "Elemental" },
			{ token = "totemMaelstrom", spells = { 408505 }, stacks = 5, bands = true, school = "Enhancement" },
			{ token = "totemStormstrike", spells = { 1238931 }, school = "Enhancement" },
			{ token = "totemSwift", spells = { 16188 }, school = "Restoration" },
			{ token = "totemGlobe", spells = { 408510 }, stacks = 3, school = "Restoration" },
		},
	},
	PRIEST = {
		art = "halo", overlay = "haloFrame", blend = "BLEND", burst = "medBurstPriest", flare = CLEAR_BURST, compact = true,
		levels = { spent = 2, procs = 3, overlay = 14, ready = 15, timer = 15, flare = 16 },
		trees = {
			{ school = "Disc", great = { 10060 } },
			{ school = "Holy", great = { 14751 } },
			{ school = "Shadow", window = { 15258 }, unit = "target", filter = "HARMFUL|PLAYER", talent = { 15334, 15333, 15332, 15331, 15257 }, stacks = 5 },
		},
		fallback = { { 10934, 10933, 6060, 1004, 984, 598, 591, 585 } },
		procs = {
			{ token = "haloFocus", spells = { 14751 }, school = "Holy" },
			{ token = "haloPurpose", spells = { 1284536 }, school = "Holy" },
		},
	},
}
Orb.RACES, Orb.CLASSES = RACES, CLASSES

local function Class()
	return CLASSES[ns.class] or CLASSES.MAGE
end

local function Tree()
	if Orb.tree == nil or not Medals.Locked() then
		Orb.tree = ns.SlabRail.Tree()
	end
	local trees = Class().trees
	return trees[Orb.tree] or trees[1]
end

function Orb.School()
	return Tree().school
end

local function On()
	if Orb.on == nil or not Medals.Locked() then
		Orb.on = ns.SlabRail.form == "crest" and ns.Stored("crestOrb") ~= false
	end
	return Orb.on
end

function Orb.Window()
	if Orb.window == nil or not Medals.Locked() then
		local tree = Tree()
		Orb.window = tree.talent and Medals.Known(tree.talent) or false
	end
	return On() and Orb.window or nil
end

function Orb.Spell()
	if Orb.spell ~= nil and Medals.Locked() then
		return Orb.spell or nil
	end
	local tree, id = Tree(), false
	if not (tree.talent and Medals.Known(tree.talent)) then
		id = tree.great and Medals.Known(tree.great)
		for _, spells in ipairs(Class().fallback) do
			id = id or Medals.Known(spells)
		end
	end
	Orb.spell = id or false
	return id or nil
end

function Orb.Want()
	return CLASSES[ns.class] and On() and Orb.Spell() or nil
end

function Orb.Held()
	return Orb.held
end

function Orb.Holding()
	return Orb.shown == true and Medals.Locked()
end

function Orb.Expected()
	return not Orb.missed and Orb.Want() or nil
end

function Orb.Commit()
	if Medals.Locked() then
		return false
	end
	local p, want = Orb.piece, Orb.Want()
	local shown = p ~= nil and p:IsShown() and p.school == Orb.School()
	local held = shown and want or nil
	local missed = want ~= nil and held == nil
	local changed = held ~= Orb.held or missed ~= (Orb.missed == true)
	Orb.held, Orb.missed, Orb.shown = held, missed, shown
	return changed
end

Orb.kept = {}

function Orb.Kept(spells)
	if Orb.kept[spells] == nil or not Medals.Locked() then
		Orb.kept[spells] = Medals.Known(spells) or false
	end
	return Orb.kept[spells] or nil
end

function Orb.Choices(class)
	local choices = {}
	for _, tree in ipairs(CLASSES[class].trees) do
		local school, when, form = tree.school, nil, tree.form
		if form then
			choices[#choices + 1] = { school = school, forms = form.forms, feed = "aura", unit = "player", filter = "HELPFUL", spells = form.window, window = true,
				known = function() return Orb.School() == school and On() and Medals.Known(form.window) or nil end }
		end
		local only
		for _, each in ipairs(CLASSES[class].procs) do
			when = each.school == school and each.when or when
			only = each.school == school and each.forms or only
		end
		for _, forms in ipairs(only and { only, NONE } or { NONE }) do
			for _, with in ipairs(when and { true, false } or { "any" }) do
				choices[#choices + 1] = { school = school, forms = forms ~= NONE and forms or nil, known = function()
					return Orb.School() == school and (with == "any" or (Orb.Kept(when) ~= nil) == with) and Orb.Want() or nil
				end }
			end
		end
		local spells = tree.window
		if tree.steps then
			spells = {}
			for _, step in ipairs(tree.steps) do
				for _, id in ipairs(step.spells) do spells[#spells + 1] = id end
			end
		end
		if spells then
			choices[#choices + 1] = { school = school, feed = "aura", unit = tree.unit or "player", filter = tree.filter or "HELPFUL", spells = spells, window = true, stacks = tree.stacks, steps = tree.steps,
				known = function() return Orb.School() == school and Orb.Window() or nil end }
		end
	end
	return choices
end

function Orb.Holds(spells)
	local held = Orb.Expected()
	for _, id in ipairs(held and spells or NONE) do
		if id == held then
			return true
		end
	end
	return false
end

local function Race()
	local race = K.Medallions and K.Medallions.Identity and K.Medallions.Identity("player")
	return RACES[race] and race or "Human"
end

local function Path(token)
	return (Tokens.Texture(token))
end

local function Band(p, parent, level, radius, n, of, wide, fill)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetFrameLevel(level)
	bar:SetOrientation("VERTICAL")
	bar:SetStatusBarTexture(Path("dot"))
	bar:GetStatusBarTexture():SetAlpha(0)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local from, high = -radius, of and 2 * radius / of or 2 * radius
	if fill then
		from, high = radius * fill[1], radius * (fill[2] - fill[1])
	end
	local low, top = Widgets.Snap(p, from + (of and (n - 1) * high or 0)), Widgets.Snap(p, from + (of and n * high or high))
	bar:SetSize(Widgets.Snap(p, wide or p.light), top - low)
	bar:SetPoint("BOTTOM", p, "CENTER", 0, low)
	return bar
end

local function Clip(owner, bar, p, under)
	local clip = CreateFrame("Frame", nil, owner)
	clip:SetAllPoints(bar:GetStatusBarTexture())
	clip:SetClipsChildren(true)
	local seat = CreateFrame("Frame", nil, clip)
	if under then
		seat:SetFrameLevel(owner:GetFrameLevel())
	end
	seat:SetSize(1, 1)
	seat:SetPoint("CENTER", p, "CENTER", 0, 0)
	return seat
end

local function Enter(button, target)
	if not (button and button.container) then
		return
	end
	local group = ns.Slab.Group(target)
	ns.Slab.Fade(group, 0, 1, ENTER)
	ns.Slab.Grow(group, GROW, 1, ENTER, 1)
	button.enters = button.enters or {}
	button.enters[#button.enters + 1] = group
end

local function Proc(p, each, level, class)
	local spec = { feed = "aura", unit = each.unit or "player", filter = each.filter or "HELPFUL", spells = each.spells }
	local lit = Medals.Lit(p, spec, level)
	lit.fires = {}
	if not each.stacks then
		local lights = Medals.Lights(p, lit, level + 1, p)
		lit.fires[1] = Medals.Aura(p, lights.flame, each.token, p.light, "white", nil, nil, nil, lights)
		Enter(lights.flame:GetParent(), lights.flame)
	else
		local hosts = Medals.Lights(p, lit, level + 1, false)
		local flame, calm = hosts.flame, hosts.calm
		if not flame.layers then
			flame.layers, calm.layers = Medals.Layer(flame, level + 2), Medals.Layer(calm, level + 2)
			Enter(flame, flame.layers)
		end
		for n = 1, lit.container and each.stacks or 0 do
			local slot = lit.container:AddAuraSlot("stack" .. n, spec.filter, spec.options)
			pcall(slot.EnableMouse, slot, false)
			slot:SetAllPoints(p)
			slot:SetFrameLevel(level + 1)
			slot.container, slot.hold = lit.container, lit.hold
			local reach = each.bands and RIM or 1
			local bar = Band(p, slot, level + 1, p.radius * reach, n, each.bands and each.stacks, p.light * reach)
			local token = each.bands and each.token or each.token .. n
			lit.fires[n] = Medals.Aura(p, flame.layers, token, p.light * reach, "white", nil, nil, nil, { flame = Clip(flame.layers, bar, p), calm = Clip(calm.layers, bar, p) })
			slot.bar = bar
			slot:SetApplicationBar(bar, { minApplications = n - 1, maxApplications = n })
			p.lits[#p.lits + 1] = slot
		end
	end
	for _, t in ipairs(Medals.Flare(p, lit, level + 4, class.burst, p.light * class.flare)) do p.bursts[#p.bursts + 1] = t end
	return lit
end

local function Meniscus(p, layer, token, bar)
	local surface = layer:CreateTexture(nil, "ARTWORK")
	surface:SetTexture(Path(token))
	surface:SetBlendMode("ADD")
	surface:SetSize(Widgets.Snap(p, p.light), Widgets.Snap(p, p.light / MENISCUS))
	surface:SetPoint("CENTER", bar:GetStatusBarTexture(), "TOP", 0, 0)
	local mask = layer:CreateMaskTexture()
	mask:SetTexture(Path(Class().mask or "orbMask"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetSize(Widgets.Snap(p, 2 * p.radius), Widgets.Snap(p, 2 * p.radius))
	mask:SetPoint("CENTER", p, "CENTER", 0, 0)
	surface:AddMaskTexture(mask)
	return surface
end

local function Countdown(slot, bar)
	local timer = Enum and Enum.StatusBarTimerDirection
	slot:SetDurationBar(bar, { direction = timer and timer.RemainingTime or 1 })
end

local function Fill(p, bar, token)
	local hosts, under = p.hosts, Class().under
	return Medals.Aura(p, hosts.flame.layers, token, p.light, "white", nil, nil, nil, { flame = Clip(hosts.flame.layers, bar, p, under), calm = Clip(hosts.calm.layers, bar, p, under) })
end

local function Step(p, lit, level, step, n, of, art, at)
	local ids = {}
	for _, id in ipairs(step.spells) do
		ids[id] = true
	end
	local slot = lit.container:AddAuraSlot("step" .. n, "HELPFUL", { candidateFilters = { includeSpellIDs = ids } })
	pcall(slot.EnableMouse, slot, false)
	slot:SetAllPoints(p)
	slot:SetFrameLevel(level)
	slot.container, slot.hold = lit.container, lit.hold
	slot.bar = Band(p, slot, level, p.radius, n, of)
	Countdown(slot, slot.bar)
	slot.school = step.school
	slot.fill = Fill(p, slot.bar, art .. "Light" .. step.school)
	slot.meniscus = Meniscus(p, Medals.Layer(slot, level - 1 + at.spent), art .. "Meniscus" .. step.school, slot.bar)
	p.lits[#p.lits + 1] = slot
	return slot
end

local function Swap(p, state, cut)
	p.state = state
	cut = cut or not (Effects.Allows("flare") and p:IsVisible())
	for name, to in pairs(SHOWS[state]) do
		local layer = p[name]
		if layer and layer.to ~= to then
			local from = layer.to or 1 - to
			layer.to = to
			layer.fade:Stop()
			layer:SetAlpha(to)
			if to == 1 then
				layer:Show()
			end
			if cut then
				layer:SetShown(to == 1)
			else
				layer.fade.alpha:SetFromAlpha(from)
				layer.fade.alpha:SetToAlpha(to)
				layer.fade.alpha:SetSmoothing(ns.Slab.Ease(layer.fade, from, to))
				layer.fade:Play()
			end
		end
	end
end

local function Fader(layer)
	layer.fade = ns.Slab.Group(layer)
	layer.fade.alpha = ns.Slab.Fade(layer.fade, 0, 1, SWAP)
	layer.fade:SetScript("OnFinished", function()
		if layer.to == 0 then
			layer:Hide()
		end
	end)
end

local function Settle(p)
	for name in pairs(SHOWS.window) do
		local layer = p[name]
		if layer and layer.to == 0 then
			layer:Hide()
		end
	end
end

function Orb.Build(parent, spec, level)
	local class, race = Class(), Race()
	local art, at = class.art, class.levels
	local units = OPENING / 2 * RACES[race]
	local p = Medals.Piece(parent, level, OPENING)
	p.race, p.radius, p.light, p.flares, p.bursts, p.spread = race, units, units * LIGHT, FLARES, {}, class.flare
	p.add(Medals.Texture(p, "BACKGROUND", -1, "dot", "black", OPENING + COVER))
	p.add(Medals.Texture(p, "BORDER", 0, "orbVessel" .. race, "white", OPENING * VESSEL))
	local lit = Medals.Lit(p, spec, level + 1)
	local school = spec.school or Orb.School()
	p.school, p.window = school, spec.window
	if spec.window then
		p.hosts = Medals.Lights(p, lit, level + 1, false)
		p.hosts.flame.layers, p.hosts.calm.layers = Medals.Layer(p.hosts.flame, level + 2), Medals.Layer(p.hosts.calm, level + 2)
	end
	if spec.steps then
		p.steps = {}
		for n, step in ipairs(spec.steps) do
			p.steps[n] = Step(p, lit, level + 1, step, n, #spec.steps, art, at)
		end
	else
		p.bar = Band(p, lit, level + 1, units, nil, nil, nil, class.fill)
		p.spent = Medals.Layer(lit, level + at.spent)
		if spec.window then
			if spec.stacks then
				lit:SetApplicationBar(p.bar, { minApplications = 0, maxApplications = spec.stacks })
			else
				Countdown(lit, p.bar)
			end
			p.fill = Fill(p, p.bar, art .. "Light" .. school)
		else
			p.keeps = true
			p.bar:SetValue(1)
			p.fill = Medals.Aura(p, Clip(lit, p.bar, p, Class().under), art .. "Light" .. school, p.light, "white")
			Medals.Burn(p.fill, true)
		end
		p.meniscus = Meniscus(p, p.spent, art .. "Meniscus" .. school, p.bar)
	end
	local tree = Tree()
	if not spec.window or tree.color then
		p.ready = Medals.Layer(lit, level + at.ready)
	end
	if tree.color then
		p.glow = p.add(Medals.Texture(p.ready, "BACKGROUND", 0, "glow", "white", p.light * GLOW, "ADD"))
		p.glow:SetAlpha(GLOW_ALPHA)
		p.glow:SetVertexColor(Tokens.Color(tree.color))
	end
	if spec.window then
		local flame, calm = Medals.Layer(p.hosts.flame, level + at.ready), Medals.Layer(p.hosts.calm, level + at.ready)
		p.core = Medals.Aura(p, flame, art .. "Core" .. school, units * CORE, "white", nil, nil, nil, { flame = flame, calm = calm })
	else
		p.core = Medals.Aura(p, p.ready, art .. "Core" .. school, units * CORE, "white")
		Medals.Burn(p.core, true)
		p.timer = p.add(Medals.Timer(lit, level + at.timer, "orbRing", "white"), 8)
		p.timer:SetDrawSwipe(false)
		p.timer:SetScript("OnCooldownDone", function()
			if p.cooled then
				Medals.Confirm(p, false)
			end
		end)
	end
	for _, t in ipairs(Medals.Flare(p, lit, level + at.flare, class.burst, p.light * class.flare)) do p.bursts[#p.bursts + 1] = t end
	p.procs = {}
	for i, each in ipairs(class.procs) do
		local stance = not each.forms
		for _, id in ipairs(stance and NONE or spec.forms or NONE) do
			for _, form in ipairs(each.forms) do
				stance = stance or id == form
			end
		end
		if stance and (not each.school or each.school == school) and (not each.when or Medals.Known(each.when)) then
			p.procs[#p.procs + 1] = Proc(p, each, level + at.procs + 5 * (class.compact and #p.procs or i - 1), class)
		end
	end
	local over = Medals.Layer(p, level + at.overlay)
	p.over = p.add(Medals.Texture(over, "OVERLAY", 0, class.overlay, "white", p.light, class.blend))
	for _, each in ipairs(p.lits) do
		Medals.Restless(each)
	end
	for name in pairs(SHOWS.window) do
		if p[name] then
			Fader(p[name])
		end
	end
	p.swap = Swap
	Swap(p, spec.window and "window" or "ready", true)
	p:HookScript("OnShow", Settle)
	return p
end

function Orb.Place(p, anchor)
	local crest = K.Store.Defaults("Crest") and K.Store.Module("Crest")
	local size = crest and tonumber(crest.centrepiece) or 1
	p:SetScale(math.min(CENTRE_MAX, math.max(CENTRE_MIN, size)))
	local free = p.spread == BURST and K.Setup and K.Setup.Layouts and K.Setup.Layouts.CrestFree and K.Setup.Layouts.CrestFree()
	local burst = p.light * (free and FREE_BURST or p.spread or BURST)
	if p.bursts and p.burst ~= burst then
		p.burst, p.sized = burst, nil
		for _, t in ipairs(p.bursts) do t.units = burst end
	end
	Medals.Place(p, anchor, 0, 0)
	Orb.piece = p
end
