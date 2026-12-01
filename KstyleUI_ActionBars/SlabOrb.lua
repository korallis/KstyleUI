-- SlabOrb.lua: every class's centrepiece in the crest's opening, a dark glass orb in the tree's colour that answers events: a burst in the school of each spell you land, a flash as combat starts, a turning sigil while a proc lasts, grey glass and a violet refill arc while the tree's great cooldown is spent, a corona as it returns, and its light draining with a window (docs/medallions-effects.md#the-glass-orb).
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens, Effects, Events = K.Widgets, K.Tokens, K.Effects, K.Events
local Medals = ns.SlabMedals
local IsSecret = Widgets.IsSecret

local Orb = {}
local NONE = {}
local BUILT = setmetatable({}, { __mode = "k" })
ns.SlabOrb = Orb

local OWNER = "ActionBars.SlabOrb"
local OPENING, RADIUS, BODY, COVER, MENISCUS, VESSEL = 118, 56, 1 / 0.94, 2, 8, 1.05
local CORE, SIGIL, SIGIL_STEP, ARC, CORONA, LAND, START = 0.55, 1.04, 0.1, 1.06, 1.04, 1.04, 1.04
local LIGHT, ASH, GLASS, STAR = 0.34, 0.3, 0.414, 0.25
local LAND_CALM, CALM_CELL, CALM_SCALE, START_FULL, START_CALM = 0.35, 6, 0.8, 0.5, 0.3
local CENTRE_MIN, CENTRE_MAX = 0.6, 1.3
local FOLD_FULL, FOLD_CALM, FOLD_TO = 0.35, 0.2, 0.3
local RACES = { Human = 0.78, Gnome = 0.72, Orc = 0.74, Scourge = 0.76, Troll = 0.74, Skyborne = 0.74, Dwarf = 0.74, NightElf = 0.76, Tauren = 0.72 }
local SWAP, ENTER, GROW = 0.25, 0.25, 0.85
local FLARES = { { 0, 1, 0.05 }, { 1, 0, 0.25 } }
local SHOWS = {
	ready = { ready = 1, spent = 0 },
	spent = { ready = 0, spent = 1 },
	window = { ready = 1, spent = 1 },
}
local UNSEEN = { [75] = true, [5019] = true, [6603] = true }
local SCHOOLS = { [1] = "Physical", [2] = "Holy", [4] = "Fire", [8] = "Nature", [16] = "Frost", [32] = "Shadow", [64] = "Arcane" }
local CLASSES = {
	MAGE = {
		levels = { spent = 3, ready = 3, timer = 3, flare = 4, procs = 5, overlay = 26 },
		trees = {
			{ school = "Arcane", color = "schoolArcane", burst = "Arcane", great = { 12042 } },
			{ school = "Fire", color = "schoolFire", burst = "Fire", great = { 11129 } },
			{ school = "Frost", color = "schoolFrost", burst = "Frost", great = { 12472, 11958 } },
		},
		fallback = { { 12051 }, { 25306, 10151, 10150, 10149, 10148, 8402, 8401, 8400, 3140, 145, 143, 133 } },
		procs = {
			{ spells = { 12536 } },
			{ spells = { 400589, 1326083 } },
			{ spells = { 400625 }, stacks = 3, school = "Fire" },
			{ spells = { 400670 }, stacks = 2, school = "Frost" },
		},
	},
	HUNTER = {
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Beast", color = "schoolNature", burst = "Nature", great = { 19574 } },
			{ school = "Marks", color = "schoolArcane", burst = "Arcane", great = { 3045 } },
			{ school = "Survival", color = "schoolPhysical", burst = "Physical", window = { 1310726 }, talent = { 1310532 } },
		},
		fallback = { { 3045 }, { 75 } },
		procs = {
			{ spells = { 415407 }, school = "Marks" },
		},
	},
	ROGUE = {
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Assassination", color = "schoolNature", burst = "Nature", great = { 14177 } },
			{ school = "Combat", color = "schoolPhysical", burst = "Physical", great = { 13750, 13877 } },
			{ school = "Subtlety", color = "schoolShadow", burst = "Shadow", great = { 14183 } },
		},
		fallback = { { 1857, 1856 }, { 5277 } },
		procs = {
			{ spells = { 14177 } },
			{ spells = { 1310703 }, school = "Assassination" },
			{ spells = { 14183 }, school = "Subtlety" },
			{ spells = { 1316709, 1325756, 1325757, 1325758 }, unit = "target", filter = "HARMFUL|PLAYER", school = "Subtlety" },
		},
	},
	WARLOCK = {
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Affliction", color = "schoolShadow", burst = "Shadow", great = { 18288 } },
			{ school = "Demonology", color = "schoolShadow", burst = "Shadow", window = { 440873 }, talent = { 440870 } },
			{ school = "Destruction", color = "schoolFire", burst = "Fire", talent = { 18096 },
				steps = { { school = "Destruction", spells = { 426311 } }, { school = "Affliction", spells = { 1293816 } } } },
		},
		fallback = { { 17926, 17925, 6789 }, { 25307, 11661, 11660, 11659, 7641, 1106, 1088, 705, 695, 686 } },
		procs = {
			{ spells = { 18288 }, school = "Affliction" },
			{ spells = { 17941 }, school = "Affliction" },
		},
	},
	WARRIOR = {
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Arms", color = "schoolPhysical", burst = "Physical", great = { 12292 } },
			{ school = "Fury", color = "schoolFire", burst = "Physical", great = { 12328 } },
			{ school = "Prot", color = "schoolFrost", burst = "Physical", great = { 12975 } },
		},
		fallback = { { 1719 }, { 25286, 11567, 11566, 11565, 11564, 1608, 285, 284, 78 } },
		procs = {
			{ spells = { 1323969 }, school = "Fury" },
			{ spells = { 1329555 }, stacks = 4, school = "Fury", when = { 12319, 12971, 12972, 12973, 12974, 12292 } },
		},
	},
	DRUID = {
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Balance", color = "schoolArcane", burst = "Arcane", window = { 408255 }, talent = { 408248 }, stacks = 4 },
			{ school = "Feral", color = "schoolPhysical", burst = "Physical", great = { 22842 }, form = { forms = { 1 }, window = { 5217 } } },
			{ school = "Restoration", color = "schoolNature", burst = "Nature", great = { 17116 } },
		},
		fallback = { { 29166 }, { 9912, 8905, 6780, 5180, 5179, 5178, 5177, 5176 } },
		procs = {
			{ spells = { 17116 }, school = "Restoration" },
			{ spells = { 16870, 457342, 467735 }, school = "Feral" },
			{ spells = { 16870, 457342, 467735 }, school = "Restoration" },
			{ spells = { 1328617, 1328616, 414644, 1235826, 1235827, 414647 }, unit = "target", filter = "HARMFUL|PLAYER", stacks = 5, school = "Feral", forms = { 5, 8 } },
		},
	},
	PALADIN = {
		compact = true,
		levels = { spent = 2, procs = 3, overlay = 14, ready = 15, timer = 15, flare = 16 },
		trees = {
			{ school = "Holy", color = "schoolHoly", burst = "Holy", great = { 20216 } },
			{ school = "Prot", color = "schoolHoly", burst = "Holy", great = { 1311015 } },
			{ school = "Ret", color = "schoolHoly", burst = "Holy", window = { 20050 }, talent = { 20049, 20056, 20057, 20058, 20059 }, stacks = 5 },
		},
		fallback = { { 10310, 2800, 633 }, { 20154, 21084 } },
		procs = {
			{ spells = { 20216 }, school = "Holy" },
			{ spells = { 426065 }, school = "Holy" },
			{ spells = { 1328544 }, school = "Prot" },
			{ spells = { 1326084 }, stacks = 4, school = "Prot" },
		},
	},
	SHAMAN = {
		compact = true,
		levels = { spent = 2, overlay = 3, ready = 4, timer = 4, flare = 5, procs = 6 },
		trees = {
			{ school = "Elemental", color = "schoolFire", burst = "Fire", great = { 16166 } },
			{ school = "Enhancement", color = "schoolNature", burst = "Nature", great = { 425336 } },
			{ school = "Restoration", color = "schoolFrost", burst = "Frost", great = { 16188 } },
		},
		fallback = { { 556 }, { 15208, 15207, 10392, 10391, 6041, 943, 915, 548, 529, 403 } },
		procs = {
			{ spells = { 16246 }, school = "Elemental" },
			{ spells = { 408510 }, stacks = 3, school = "Elemental" },
			{ spells = { 408505 }, stacks = 5, school = "Enhancement" },
			{ spells = { 1238931 }, school = "Enhancement" },
			{ spells = { 16188 }, school = "Restoration" },
			{ spells = { 408510 }, stacks = 3, school = "Restoration" },
		},
	},
	PRIEST = {
		compact = true,
		levels = { spent = 2, procs = 3, overlay = 14, ready = 15, timer = 15, flare = 16 },
		trees = {
			{ school = "Disc", color = "schoolHoly", burst = "Holy", great = { 10060 } },
			{ school = "Holy", color = "schoolHoly", burst = "Holy", great = { 14751 } },
			{ school = "Shadow", color = "schoolShadow", burst = "Shadow", window = { 15258 }, unit = "target", filter = "HARMFUL|PLAYER",
				talent = { 15334, 15333, 15332, 15331, 15257 }, stacks = 5 },
		},
		fallback = { { 10934, 10933, 6060, 1004, 984, 598, 591, 585 } },
		procs = {
			{ spells = { 14751 }, school = "Holy" },
			{ spells = { 1284536 }, school = "Holy" },
		},
	},
}
Orb.RACES, Orb.CLASSES = RACES, CLASSES

local function Race()
	local race = K.Medallions and K.Medallions.Identity and K.Medallions.Identity("player")
	return RACES[race] and race or "Human"
end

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

local function Named(school)
	for _, tree in ipairs(Class().trees) do
		if tree.school == school then
			return tree
		end
	end
	return Tree()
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

local function Path(token)
	return (Tokens.Texture(token))
end

local function Tint(color, share)
	local r, g, b = Tokens.Color(color)
	return r * share, g * share, b * share
end

local function Band(p, parent, level, radius, n, of, wide)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetFrameLevel(level)
	bar:SetOrientation("VERTICAL")
	bar:SetStatusBarTexture(Path("dot"))
	bar:GetStatusBarTexture():SetAlpha(0)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local from, high = -radius, of and 2 * radius / of or 2 * radius
	local low, top = Widgets.Snap(p, from + (of and (n - 1) * high or 0)), Widgets.Snap(p, from + (of and n * high or high))
	bar:SetSize(Widgets.Snap(p, wide or p.light), top - low)
	bar:SetPoint("BOTTOM", p, "CENTER", 0, low)
	return bar
end

local function Clip(owner, bar, p)
	local clip = CreateFrame("Frame", nil, owner)
	clip:SetAllPoints(bar:GetStatusBarTexture())
	clip:SetClipsChildren(true)
	local seat = CreateFrame("Frame", nil, clip)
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

local function Corona()
	return Effects.Allows("ambient") and "glassCorona" or "glassCoronaCalm"
end

local function Recoat(t, token)
	if t.corona ~= token then
		t:SetTexture(Path(token))
		t.corona = token
	end
end

local function Coat(t, token)
	if t.alt then
		return Medals.FlareMode(Effects.Allows("ambient") or Effects.Allows("flare") and "calm", t.alt) == "calm" and "glassCoronaCalm" or "glassCorona"
	end
	return token
end

local function Flares(p, lit, level, color)
	local token = Corona()
	for i, t in ipairs(Medals.Flare(p, lit, level, token, p.light * CORONA)) do
		t.corona, t.alt = token, lit.container and i or nil
		Recoat(t, Coat(t, token))
		t:SetVertexColor(Tokens.Color(color))
		p.bursts[#p.bursts + 1] = t
	end
end

local Watch

local function Proc(p, each, level, rank, color)
	local spec = { feed = "aura", unit = each.unit or "player", filter = each.filter or "HELPFUL", spells = each.spells }
	local size = p.light * SIGIL * (1 - SIGIL_STEP * (rank - 1))
	local lit = Medals.Lit(p, spec, level)
	lit.fires = {}
	if not each.stacks then
		local lights = Medals.Lights(p, lit, level + 1, p)
		lit.fires[1] = Medals.Aura(p, lights.flame, "glassSigil", size, color, nil, nil, nil, lights)
		Enter(lights.flame:GetParent(), lights.flame)
	else
		local hosts = Medals.Lights(p, lit, level + 1, false)
		local flame, calm = hosts.flame, hosts.calm
		if not flame.layers then
			flame.layers, calm.layers = Medals.Layer(flame, level + 2), Medals.Layer(calm, level + 2)
			Enter(flame, flame.layers)
		end
		for k = 1, lit.container and each.stacks or 0 do
			local slot = lit.container:AddAuraSlot("stack" .. k, spec.filter, spec.options)
			pcall(slot.EnableMouse, slot, false)
			slot:SetAllPoints(p)
			slot:SetFrameLevel(level + 1)
			slot.container, slot.hold = lit.container, lit.hold
			local bar = Band(p, slot, level + 1, size / 2, k, each.stacks, size)
			lit.fires[k] = Medals.Aura(p, flame.layers, "glassSigil", size, color, nil, nil, nil, { flame = Clip(flame.layers, bar, p), calm = Clip(calm.layers, bar, p) })
			slot.bar = bar
			slot:SetApplicationBar(bar, { minApplications = k - 1, maxApplications = k })
			p.lits[#p.lits + 1] = slot
		end
	end
	Flares(p, lit, level + 4, color)
	if lit.container and not Medals.twin then
		Watch(p, lit, size, color)
	end
	return lit
end

local function Meniscus(p, layer, color, bar)
	local surface = layer:CreateTexture(nil, "ARTWORK")
	surface:SetTexture(Path("glassMeniscus"))
	surface:SetBlendMode("ADD")
	surface:SetVertexColor(Tokens.Color(color))
	surface:SetSize(Widgets.Snap(p, p.light), Widgets.Snap(p, p.light / MENISCUS))
	surface:SetPoint("CENTER", bar:GetStatusBarTexture(), "TOP", 0, 0)
	local mask = layer:CreateMaskTexture()
	mask:SetTexture(Path("orbMask"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetSize(Widgets.Snap(p, 2 * p.radius), Widgets.Snap(p, 2 * p.radius))
	mask:SetPoint("CENTER", p, "CENTER", 0, 0)
	surface:AddMaskTexture(mask)
	return surface
end

local function Countdown(slot, bar)
	local timer = Enum and Enum.StatusBarTimerDirection
	slot:SetDurationBar(bar, { direction = timer and timer.RemainingTime or 1 })
end

local function Fill(p, bar, color)
	local hosts = p.hosts
	local r, g, b = Tint(color, LIGHT)
	return Medals.Aura(p, hosts.flame.layers, "glassLight", p.light, color, r, g, b, { flame = Clip(hosts.flame.layers, bar, p), calm = Clip(hosts.calm.layers, bar, p) })
end

local function Step(p, lit, level, step, n, of, at)
	local ids = {}
	for _, id in ipairs(step.spells) do
		ids[id] = true
	end
	local slot = lit.container:AddAuraSlot("step" .. n, "HELPFUL", { candidateFilters = { includeSpellIDs = ids } })
	pcall(slot.EnableMouse, slot, false)
	slot:SetAllPoints(p)
	slot:SetFrameLevel(level)
	slot.container, slot.hold = lit.container, lit.hold
	slot.bar = Band(p, slot, level, p.light * GLASS, n, of)
	Countdown(slot, slot.bar)
	slot.school = step.school
	local color = Named(step.school).color
	slot.fill = Fill(p, slot.bar, color)
	slot.meniscus = Meniscus(p, Medals.Layer(slot, level - 1 + at.spent), color, slot.bar)
	p.lits[#p.lits + 1] = slot
	return slot
end

local Flash

local function Swap(p, state, cut)
	local was = p.state
	p.state = state
	if p.keeps then
		local r, g, b = Tint(state == "spent" and "orbSpent" or p.color, state == "spent" and ASH or LIGHT)
		p.fill:SetVertexColor(r, g, b)
		p.fill.still:SetVertexColor(r, g, b)
	end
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
	if was == "spent" and state == "ready" and not cut and ns.Slab.Resting() then
		Flash(p)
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

local function Cell(t, cell)
	local x, y = cell % 4, math.floor(cell / 4)
	t:SetTexCoord(x / 4, (x + 1) / 4, y / 4, (y + 1) / 4)
end

local function Effect(p, token, units, color)
	local layer = Medals.Layer(p, p.effects)
	local t = layer:CreateTexture(nil, "ARTWORK")
	t:SetTexture(Path(token))
	t:SetBlendMode("ADD")
	t:SetPoint("CENTER", p, "CENTER", 0, 0)
	if color then
		t:SetVertexColor(Tokens.Color(color))
	end
	t:SetSize(Widgets.Snap(p, units), Widgets.Snap(p, units))
	t:Hide()
	return t
end

local function Once(t, group)
	group:SetScript("OnFinished", function()
		t:Hide()
	end)
	return group
end

local function Live(p)
	return Orb.live == true and Orb.piece == p and p:IsVisible() and Medals.Live(p) == true
end

local function Fold(p, lit, watch, size, color)
	if Medals.Restricted() or watch:IsPlaying() or not Effects.Allows("flare") or not Live(p) then
		return
	end
	local side = K.Safe.Side(lit)
	local t = side.fold
	if not t then
		local rows, columns, _, _, span = Tokens.Flipbook("glassSigil")
		t = Effect(p, "glassSigil", size * span, color)
		t:SetTexCoord(0, 1 / columns, 0, 1 / rows)
		t.full = Once(t, ns.Slab.Group(t))
		ns.Slab.Grow(t.full, 1, FOLD_TO, FOLD_FULL)
		ns.Slab.Fade(t.full, 1, 0, FOLD_FULL)
		t.calm = Once(t, ns.Slab.Group(t))
		ns.Slab.Fade(t.calm, 0.8, 0, FOLD_CALM)
		side.fold = t
		p.folds[#p.folds + 1] = t
	end
	t.full:Stop()
	t.calm:Stop()
	t:Show()
	if Effects.Allows("ambient") then
		t.full:Play()
	else
		t.calm:Play()
	end
end

function Watch(p, lit, size, color)
	local watch = ns.Slab.Group(Medals.Layer(lit, lit:GetFrameLevel()), "REPEAT")
	ns.Slab.Fade(watch, 1, 1, 1)
	watch:SetScript("OnStop", function()
		if not Medals.Restricted() and Live(p) and C_Timer and C_Timer.After then
			local mark, side = {}, K.Safe.Side(lit)
			side.settling = mark
			C_Timer.After(0, function()
				if side.settling == mark then
					side.settling = nil
					Fold(p, lit, watch, size, color)
				end
			end)
		end
	end)
	lit:AddAuraShownAnimation(watch)
	p.watched[#p.watched + 1] = lit
end

local function Landing(p, school)
	local t = p.landings[school]
	if t then
		return t
	end
	local token = "glassBurst" .. school
	t = Effect(p, token, p.light * LAND)
	local rows, columns, frames, seconds = Tokens.Flipbook(token)
	t.full = Once(t, ns.Slab.Group(t))
	local flip = t.full:CreateAnimation("FlipBook")
	flip:SetFlipBookRows(rows)
	flip:SetFlipBookColumns(columns)
	flip:SetFlipBookFrames(frames)
	flip:SetDuration(seconds)
	t.calm = Once(t, ns.Slab.Group(t))
	ns.Slab.Grow(t.calm, CALM_SCALE, CALM_SCALE, LAND_CALM)
	ns.Slab.Fade(t.calm, 1, 0, LAND_CALM)
	p.landings[school] = t
	return t
end

local function Play(t)
	local full = Effects.Allows("ambient")
	t.full:Stop()
	t.calm:Stop()
	Cell(t, full and 0 or CALM_CELL)
	t:Show()
	if full then
		t.full:Play()
	else
		t.calm:Play()
	end
end

function Orb.Land(spell)
	local p = Orb.piece
	if not (p and p.landings and p:IsVisible() and Effects.Allows("flare")) then
		return
	end
	local school
	if not IsSecret(spell) then
		if UNSEEN[spell] then
			return
		end
		school = K.SpellSchools and SCHOOLS[K.SpellSchools[spell]]
	end
	Play(Landing(p, school or Named(p.school).burst))
end

function Flash(p)
	local t = p.start
	if not t then
		t = Effect(p, Corona(), p.light * START, Named(p.school).color)
		t.corona = Corona()
		t.full = Once(t, ns.Slab.Group(t))
		ns.Slab.Grow(t.full, 0.85, 1.1, START_FULL)
		ns.Slab.Fade(t.full, 0.9, 0, START_FULL)
		t.calm = Once(t, ns.Slab.Group(t))
		ns.Slab.Fade(t.calm, 0.6, 0, START_CALM)
		p.start = t
	end
	t.full:Stop()
	t.calm:Stop()
	t:Show()
	if Effects.Allows("ambient") then
		t.full:Play()
	else
		t.calm:Play()
	end
end

function Orb.Start()
	local p = Orb.piece
	if p and p.landings and p:IsVisible() and Effects.Allows("flare") then
		Flash(p)
	end
end

local function Quiet(t)
	if t then
		t.full:Stop()
		t.calm:Stop()
		t:Hide()
	end
end

local function Cancel(p)
	for _, lit in ipairs(p and p.watched or NONE) do
		K.Safe.Side(lit).settling = nil
	end
	for _, t in ipairs(p and p.folds or NONE) do
		Quiet(t)
	end
end

local function Restrict()
	if Medals.Restricted() then
		Cancel(Orb.piece)
	end
end

local function Level()
	local token, moving, locked = Corona(), Effects.Allows("flare"), Medals.Restricted()
	for p in pairs(BUILT) do
		for _, t in ipairs(p.bursts) do
			if not (t.alt and locked) then
				Recoat(t, Coat(t, token))
			end
		end
		if p.start then
			Recoat(p.start, token)
		end
		for _, t in pairs(moving and NONE or p.landings or NONE) do
			Quiet(t)
		end
		if not moving then
			Quiet(p.start)
			for _, t in ipairs(p.folds) do
				Quiet(t)
			end
		end
	end
end

local function Cast(_, _, _, spell)
	Orb.Land(spell)
end

function Orb.Relisten()
	local p = Orb.piece
	local live = Orb.enabled == true and p ~= nil and p:IsShown() and Medals.Live(p) == true
	if live then
		Level()
	end
	if live == Orb.live then
		return
	end
	Orb.live = live
	if not live then
		Cancel(p)
	end
	Events.UnregisterAll(OWNER)
	K.Callbacks.Unregister("EffectsLevelChanged", OWNER)
	if live then
		Events.RegisterUnit(OWNER, "UNIT_SPELLCAST_SUCCEEDED", Cast, "player")
		Events.Register(OWNER, "PLAYER_REGEN_DISABLED", Orb.Start)
		Events.Register(OWNER, "ADDON_RESTRICTION_STATE_CHANGED", Restrict)
		K.Callbacks.Register("EffectsLevelChanged", OWNER, Level)
	end
end

function Orb.SetEnabled(on)
	Orb.enabled = on
	Orb.Relisten()
end

function Orb.Build(parent, spec, level)
	local class, race = Class(), Race()
	local at = class.levels
	local p = Medals.Piece(parent, level, OPENING)
	local light = 2 * RADIUS * BODY
	p.race, p.radius, p.light, p.flares, p.bursts, p.folds, p.watched, p.effects = race, RADIUS, light, FLARES, {}, {}, {}, level + at.flare + 1
	p.add(Medals.Texture(p, "BACKGROUND", -1, "dot", "black", OPENING + COVER))
	p.add(Medals.Texture(p, "BORDER", 0, "orbVessel" .. race, "white", OPENING * VESSEL))
	p.add(Medals.Texture(p, "BORDER", -1, "glassOrb", "white", light))
	local lit = Medals.Lit(p, spec, level + 1)
	local school = spec.school or Orb.School()
	local tree = Named(school)
	local color = tree.color
	p.school, p.window, p.color = school, spec.window, color
	if spec.window then
		p.hosts = Medals.Lights(p, lit, level + 1, false)
		p.hosts.flame.layers, p.hosts.calm.layers = Medals.Layer(p.hosts.flame, level + 2), Medals.Layer(p.hosts.calm, level + 2)
	end
	if spec.steps then
		p.steps = {}
		for n, step in ipairs(spec.steps) do
			p.steps[n] = Step(p, lit, level + 1, step, n, #spec.steps, at)
		end
	else
		p.bar = Band(p, lit, level + 1, p.light * GLASS)
		p.spent = Medals.Layer(lit, level + at.spent)
		if spec.window then
			if spec.stacks then
				lit:SetApplicationBar(p.bar, { minApplications = 0, maxApplications = spec.stacks })
			else
				Countdown(lit, p.bar)
			end
			p.fill = Fill(p, p.bar, color)
			p.meniscus = Meniscus(p, p.spent, color, p.bar)
		else
			p.keeps = true
			p.bar:SetValue(1)
			p.fill = Medals.Aura(p, Clip(lit, p.bar, p), "glassLight", light, color)
			Medals.Burn(p.fill, true)
			p.meniscus = Meniscus(p, p.spent, "orbSpent", p.bar)
		end
	end
	if spec.window then
		local flame, calm = Medals.Layer(p.hosts.flame, level + at.ready), Medals.Layer(p.hosts.calm, level + at.ready)
		local r, g, b = Tint(color, STAR)
		p.core = Medals.Aura(p, flame, "glassCore", light * CORE, color, r, g, b, { flame = flame, calm = calm })
	else
		p.ready = Medals.Layer(lit, level + at.ready)
		p.core = Medals.Aura(p, p.ready, "glassCore", light * CORE, color, Tint(color, STAR))
		Medals.Burn(p.core, true)
		p.timer = p.add(Medals.Timer(lit, level + at.timer, nil, "orbArc", nil, Path("glassArc")), light * ARC)
		p.timer:SetReverse(true)
		p.timer:SetScript("OnCooldownDone", function()
			if p.cooled then
				Medals.Confirm(p, false)
			end
		end)
	end
	Flares(p, lit, level + at.flare, color)
	p.procs = {}
	local stacked, ranks = 0, {}
	for i, each in ipairs(class.procs) do
		local stance = not each.forms
		for _, id in ipairs(stance and NONE or spec.forms or NONE) do
			for _, form in ipairs(each.forms) do
				stance = stance or id == form
			end
		end
		if stance and (not each.school or each.school == school) and (not each.when or Medals.Known(each.when)) then
			ranks[#ranks + 1] = i
			stacked = stacked + (each.stacks and 1 or 0)
		end
	end
	local outer, inner = 0, stacked
	for n, i in ipairs(ranks) do
		local each = class.procs[i]
		local rank
		if each.stacks then
			outer = outer + 1
			rank = outer
		else
			inner = inner + 1
			rank = inner
		end
		p.procs[n] = Proc(p, each, level + at.procs + 5 * (class.compact and n - 1 or i - 1), rank, color)
	end
	local over = Medals.Layer(p, level + at.overlay)
	p.over = p.add(Medals.Texture(over, "OVERLAY", 0, "glassSheen", "white", light, "ADD"))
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
	BUILT[p] = true
	return p
end

function Orb.Place(p, anchor)
	local crest = K.Store.Defaults("Crest") and K.Store.Module("Crest")
	local size = crest and tonumber(crest.centrepiece) or 1
	p:SetScale(math.min(CENTRE_MAX, math.max(CENTRE_MIN, size)))
	Medals.Place(p, anchor, 0, 0)
	p.landings = p.landings or {}
	if Orb.piece ~= p then
		Cancel(Orb.piece)
	end
	Orb.piece = p
end
