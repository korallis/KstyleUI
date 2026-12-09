-- test-settings-effect-unitframes-auras.lua: under Medallions, the player and target aura rows each layout reads move or resize the aura block a player sees, or change what its engine container is told to draw, live: the rows above the frames (rowsAura*, the player's Which auras among them), the target's second row with debuffs and buffs (rowsBothAuraRows), the crest fan's slab (slabAura*) and the thin line (lineAura*), each in every style where its rows show; a fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- The unit wears auras of both kinds, so the engine fills and places buttons the rows move (aura_fixture_engine.lua lays
-- them out by the pinned flow layout, aura_flow.lua); an empty button stays unplaced and draws nothing, as in the game.
local AURAS = {
	{ id = 1, icon = 136197, left = 12, harmful = true, mine = true },
	{ id = 2, icon = 136118, left = 9, harmful = true, mine = true },
	{ id = 3, icon = 135813, left = 21, harmful = true, mine = false },
	{ id = 6, icon = 136207, left = 15, harmful = true, mine = false },
	{ id = 7, icon = 136026, left = 30, harmful = true, mine = false },
	{ id = 4, icon = 135987, left = 1500, harmful = false, mine = true },
	{ id = 5, icon = 136078, left = 600, harmful = false, mine = false },
}
local UNIT = { name = "Ogre Mage", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true, auras = AURAS }
local Engine = dofile("Tools/regression/aura_fixture_engine.lua")

-- Show(kind) -> show(env): the frame of kind on screen with the unit, and the player for the player frame, wearing
-- AURAS; the engine stand-in is installed once per load and refreshes on the unit's events.
local function Show(kind)
	local show = U.EffectShow(kind, UNIT, kind == "player" and { auras = AURAS } or nil)
	return function(env)
		show(env)
		if env._auraEngine then
			Engine.Refresh(env)
		else
			env._auraEngine = true
			Engine.Install(env)
		end
	end
end
local KEYS = { "Position", "Growth", "Size", "Spacing", "Rows", "Columns" }

local function Keys(layout, names, more)
	return function(kind)
		local keys = {}
		for _, name in ipairs(names) do keys[#keys + 1] = kind .. "." .. layout .. "Aura" .. name end
		for _, key in ipairs(more and more[kind] or {}) do keys[#keys + 1] = kind .. "." .. key end
		return keys
	end
end

local function Family(label, keys, own, more)
	local family = {
		label = label, keys = keys,
		control = function(kind) return kind .. ".auraX" end,
		own = function(kind)
			local saved = { medallionsAuras = kind == "player" or nil }
			for key, value in pairs(own or {}) do saved[key] = value end
			return saved
		end,
		show = Show,
		observe = U.ObserveAuras,
	}
	for field, value in pairs(more or {}) do family[field] = value end
	return family
end

local function Rows(_, context) return context.hud == "medallions" and context.form ~= "line" end
local results, problems = U.SweepAll(Effect, {
	{ { "player", "target" }, Family("rows auras", Keys("rows", KEYS, { player = { "medallionsAuraFilter" } }), nil, { when = Rows }) },
	{ { "target" }, Family("rows auras, debuffs and buffs", Keys("rowsBoth", { "Rows" }), { auraFilter = "both" }, { when = Rows, reload = false }) },
	-- The crest fan holds the player's own debuffs (Fan.lua), so under Your debuffs the slab row is empty in the game; under
	-- All debuffs it lays out other players' debuffs (Auras.lua ApplyContainer), which the slab rows place.
	{ { "target" }, Family("slab auras", Keys("slab", { "Growth", "Size", "Spacing", "Columns" }), { auraFilter = "debuffs" }, {
		when = function(_, context) return context.hud == "medallions" and context.form == "slab" end,
		shared = function() return { auraLayout = "fan" } end,
	}) },
	{ { "target" }, Family("line auras", Keys("line", KEYS), nil, { when = function(_, context) return context.form == "line" end }) },
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames aura layout settings effect ok")
