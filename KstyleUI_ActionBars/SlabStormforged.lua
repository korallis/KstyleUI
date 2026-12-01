-- SlabStormforged.lua: the shaman's crest trackers beside the Spirit Poles and storm orbs, registered with SlabTrackers, each on its own switch: a rune stone set into the ring's lower left for the main hand's imbue and its lower right for the off hand's (only with an off-hand weapon), its rune lit in the imbue's element colour while the enchant's own frame shows, guttering through the last five minutes and dark under a pulsing gilt rim when there is none or another temporary enchant (under Frames the same stone inside a gilt ring the enchant's timer drains, guttering too); the shock cooldown, the shaman's interrupt, as a sweep that dims the class emblem until it is ready, then sparks, a bolt charging over it under Frames; on the left foot perch your Flame Shock's flame on an enemy, Stormstrike's bolt drawn over it, or Riptide's wave on a friend, burning down; Reincarnation's ankh charging on the right foot perch, greyed without an Ankh in the bags; the shaman's totem in the crest's opening (SlabOrb.lua); and the major cooldowns burning on the rim, or on the shaman's crest rail (SlabRail.lua), which takes them off the rim while it shows, as the totem takes its own great cooldown off both. The weapon enchant's frame and the cooldown's duration object draw the timers; the enchant, the cooldown state and the item count are values the client never makes secret.
local _, ns = ...
if not (UnitClass and select(2, UnitClass("player")) == "SHAMAN") then
	return
end

local K = KstyleUI
local Widgets, Tokens, Effects, Medals = K.Widgets, K.Tokens, K.Effects, ns.SlabMedals
local IsSecret = Widgets.IsSecret

local IMBUES = {
	16316, 16315, 16314, 10399, 8019, 8018, 8017, 16342, 16341, 16339, 8030, 8027, 8024,
	16356, 16355, 10456, 8038, 8033, 16362, 10486, 8235, 8232,
}
local SHOCKS = { 10414, 10413, 10412, 8046, 8045, 8044, 8042, 29228, 10448, 10447, 8053, 8052, 8050, 10473, 10472, 8058, 8056 }
local REINCARNATION, ANKH = { 20608 }, 17030
local FLAME, STORMSTRIKE, RIPTIDE = { 29228, 10448, 10447, 8053, 8052, 8050 }, { 17364 }, { 1239243, 1239242, 408521 }
local ELEMENTS = {}
for token, ids in pairs({
	totemEarth = { 29, 6, 1, 503, 1663, 683, 1664, 7568 },
	totemFire = { 5, 4, 3, 523, 1665, 1666, 7567 },
	totemWater = { 2, 12, 524, 1667, 1668, 7566 },
	totemAir = { 283, 284, 525, 1669, 7569 },
}) do
	for _, id in ipairs(ids) do ELEMENTS[id] = token end
end
local STONE, SETTING, RIM, LAST, GLOW = 16, 20, 22, 300, 0.55
local SLOTS = { MainHand = 16, OffHand = 17 }
local PULSE = { { 0.25, 1, 0.6 }, { 1, 0.25, 0.6 } }

local stones, ankhs = {}, {}

local function Stone(parent, spec, level, form)
	local k = (spec.size or SETTING) / SETTING
	local s = Medals.Piece(parent, level, SETTING * k)
	s.add(Medals.Texture(s, "BACKGROUND", 0, "glow", "black", SETTING * 1.6 * k)):SetAlpha(0.6)
	s.add(Medals.Texture(s, "BORDER", 0, "ring", "gilt", SETTING * k))
	s.add(Medals.Texture(s, "ARTWORK", 0, "trackerStone", "white", STONE * k))
	local lit = Medals.Feed(s, spec, level + 1)
	s.lit, s.lits[1] = lit, lit
	if form == "row" then
		lit:SetDurationCooldown(s.add(Medals.Timer(lit, level + 2, "orbRing", "gilt"), SETTING * k + 4))
	end
	s.light = Medals.Layer(s, level + 1)
	s.glow = s.add(Medals.Texture(s.light, "ARTWORK", 0, "glow", "white", SETTING * 1.6 * k, "ADD"))
	local stone = Medals.Mark(s, s.light, "trackerStone", STONE * k, "white")
	local rune = Medals.Mark(s, Medals.Layer(s.light, level + 2), "trackerRune", STONE * k, "white")
	s.rune, s.runes = rune, { stone, stone.still, rune, rune.still }
	s.rim = Medals.Layer(s, level + 2)
	s.add(Medals.Texture(s.rim, "OVERLAY", 0, "ring", "gilt", RIM * k, "ADD"))
	s.pulse = Medals.Steps(s.rim, PULSE, true)
	Medals.Flare(s, lit, level + 3, spec.burst, SETTING * 3 * k)
	s.slot, s.crest = SLOTS[spec.slot], form ~= "row"
	s.gutter = ns.Slab.Flicker(s.light)
	stones[#stones + 1] = s
	return s
end

local function Shock(parent, spec, level, form)
	local hub = ns.Slab.hub
	if form == "row" then
		return Medals.Figure(parent, spec, level)
	end
	local s = Medals.Piece(parent, level, 2)
	s.timer = CreateFrame("Cooldown", nil, s, "CooldownFrameTemplate")
	s.timer:SetAllPoints(hub.crest)
	s.timer:SetSwipeTexture(hub.crestPath or (Tokens.Texture("dot")))
	s.timer:SetSwipeColor(Widgets.Rgba("black", 0.6))
	s.timer:SetDrawEdge(false)
	s.timer:SetDrawBling(false)
	s.timer:SetHideCountdownNumbers(true)
	s.timer:SetScript("OnCooldownDone", function() Medals.Fire(s) end)
	Medals.Flare(s, s, level + 1, spec.burst, ns.Slab.RING)
	s.flare:SetAllPoints(hub)
	return s
end

local function Ankh(parent, spec, level)
	local a = Medals.Figure(parent, spec, level)
	ankhs[#ankhs + 1] = a
	return a
end

local function Stones()
	local info = C_PaperDollInfo
	local read = info and type(info.GetTemporaryEnchantmentInfo) == "function" and info.GetTemporaryEnchantmentInfo
	local now = type(GetTime) == "function" and GetTime()
	local pulse, flare, calm = Effects.Allows("pulse"), Effects.Allows("flare"), ns.Slab.Resting()
	for _, s in ipairs(stones) do
		local moving, warn = pulse and not (s.crest and calm), flare and not (s.crest and calm)
		if s.wake then
			s.wake:Cancel()
			s.wake = nil
		end
		ns.Slab.Warn(s.gutter, false)
		local shown = s:IsVisible()
		local enchant = shown and read and read(s.slot)
		local id, left = enchant and enchant.enchantID, enchant and enchant.remainingTimeMs
		if IsSecret(id) or IsSecret(left) then
			id, left = nil, nil
		end
		local element = ELEMENTS[id]
		local r, g, b = Tokens.Color(element or "gilt")
		s.light:SetShown(element ~= nil)
		for _, rune in ipairs(s.runes) do
			rune:SetVertexColor(r, g, b)
		end
		s.glow:SetVertexColor(r, g, b, GLOW)
		s.rim:SetShown(not element)
		if shown and not element and moving then
			s.pulse:Play()
		else
			s.pulse:Stop()
		end
		local due = element and type(left) == "number" and now and now + left / 1000 - LAST
		if due and warn and due <= now then
			ns.Slab.Warn(s.gutter, true)
		elseif due and warn and C_Timer and C_Timer.NewTicker then
			s.wake = C_Timer.NewTicker(due - now, Stones, 1)
		end
	end
end

local function Charm()
	local item = C_Item
	local count = item and type(item.GetItemCount) == "function" and item.GetItemCount(ANKH)
	local stocked = not IsSecret(count) and type(count) == "number" and count > 0
	for _, a in ipairs(ankhs) do
		for _, t in ipairs({ a.lit.bar:GetStatusBarTexture(), a.lit.aura, a.lit.aura and a.lit.aura.still }) do
			t:SetDesaturated(not stocked)
		end
		a.lit.bar:SetAlpha(stocked and 1 or 0.55)
		a.lit.bloom:SetShown(stocked)
	end
end

local function OffHand()
	local info = C_PaperDollInfo
	local has = info and type(info.OffhandHasWeapon) == "function" and info.OffhandHasWeapon()
	return not IsSecret(has) and has == true
end

local Rail, Trackers = ns.SlabRail, ns.SlabTrackers
Rail.Register("SHAMAN", {
	color = "pipStormGlow",
	tint = true,
	burst = "medBurstShaman",
	held = ns.SlabOrb.Expected,
	abilities = {
		mastery = { spells = { 16166 }, sigil = "Bolt", unit = "player" },
		tide = { spells = { 1325256, 17359, 17354, 16190 }, sigil = "ManaTide" },
		farseer = { spells = { 425336 }, sigil = "Farseer", unit = "player" },
		swiftness = { spells = { 16188 }, sigil = "Swift" },
		nova = { spells = { 408345, 408344, 408343, 408342, 408341 }, sigil = "Nova" },
		stormstrike = { spells = STORMSTRIKE, sigil = "Stormstrike" },
		riptide = { spells = RIPTIDE, sigil = "Riptide" },
	},
	majors = { "mastery", "farseer", "swiftness", "tide" },
	trees = {
		{ majors = { "mastery", "tide" }, fill = { "nova" } },
		{ majors = { "farseer" }, fill = { "nova", "stormstrike" } },
		{ majors = { "swiftness", "tide" }, fill = { "riptide" } },
	},
	signs = { { { 16166 }, { 16089 } }, { STORMSTRIKE, { 425336 } }, { { 16190 }, { 16188 } } },
})

Trackers.Register("SHAMAN", {
	{ key = "crestImbues", seat = "lowerLeft", feed = "enchant", slot = "MainHand", spells = IMBUES, build = Stone },
	{ key = "crestImbues", seat = "lowerRight", feed = "enchant", slot = "OffHand", spells = IMBUES, active = OffHand, build = Stone },
	{ key = "crestShock", seat = { 0, 0 }, feed = "cooldown", known = SHOCKS, build = Shock, figure = "figureShock", bloom = "totemEarth" },
	{ key = "crestAnkh", seat = { 30, -60 }, size = 22, feed = "cooldown", known = REINCARNATION, build = Ankh, figure = "figureAnkh", bloom = "gilt" },
	{ key = "crestFlameShock", seat = { -30, -60 }, size = 22, spells = FLAME, known = function() return Medals.Known(FLAME) or Medals.Known(STORMSTRIKE) or Medals.Known(RIPTIDE) end,
		build = Medals.Figure, feeds = {
			{ feed = "aura", unit = "target", filter = "HARMFUL|PLAYER", spells = FLAME, learn = FLAME, figure = "trackerFlame", color = "totemFire", bloom = "totemFire" },
			{ feed = "aura", unit = "target", filter = "HARMFUL|PLAYER", spells = STORMSTRIKE, learn = STORMSTRIKE, figure = "figureStrike", bloom = "totemAir" },
			{ feed = "aura", unit = "target", filter = "HELPFUL|PLAYER", spells = RIPTIDE, learn = RIPTIDE, figure = "figureTide", bloom = "totemWater" },
		} },
	{ key = "crestCooldowns", seat = "cooldowns", color = "pipStormGlow", bloom = "pipStormGlow", families = { { spells = { 16166 }, sigil = "Bolt", major = true }, { spells = { 16188 }, sigil = "Swift", major = true },
			{ spells = { 425336 }, sigil = "Farseer", major = true } }, railed = Trackers.Shown },
	{ key = "crestOrb", seat = "rim", build = ns.SlabOrb.Build, place = ns.SlabOrb.Place, feed = "cooldown", choices = ns.SlabOrb.Choices("SHAMAN"), hold = ns.SlabOrb.Holding, crestOnly = true },
	Trackers.RAIL_ROW,
}, Trackers.Railing({
	commit = Trackers.Commit,
	rail = Trackers.Shown,
	figures = true,
	burst = "medBurstShaman",
	events = { "WEAPON_ENCHANT_CHANGED", "BAG_UPDATE_DELAYED" },
	update = { "PLAYER_EQUIPMENT_CHANGED" },
	paint = function(_, event)
		if event == nil or event == "WEAPON_ENCHANT_CHANGED" then
			Stones()
		end
		if event == nil or event == "BAG_UPDATE_DELAYED" then
			Charm()
		end
	end,
	motion = Stones,
}))
