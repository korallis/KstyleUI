-- test-settings-effect-unitframes-auras.lua: under Medallions, the player and target aura rows each layout reads move or resize the aura block a player sees, or change what its engine container is told to draw, live: the rows above the frames (rowsAura*, the player's Which auras among them), the target's second row with debuffs and buffs (rowsBothAuraRows), the crest fan's slab (slabAura*) and the thin line (lineAura*), each in every style where its rows show; a fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local UNIT = { name = "Ogre Mage", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true }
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
		show = function(kind) return U.EffectShow(kind, UNIT) end,
		observe = U.ObserveAuras,
	}
	for field, value in pairs(more or {}) do family[field] = value end
	return family
end

local function Rows(_, context) return context.hud == "medallions" and context.form ~= "line" end
local results, problems = U.SweepAll(Effect, {
	{ { "player", "target" }, Family("rows auras", Keys("rows", KEYS, { player = { "medallionsAuraFilter" } }), nil, { when = Rows }) },
	{ { "target" }, Family("rows auras, debuffs and buffs", Keys("rowsBoth", { "Rows" }), { auraFilter = "both" }, { when = Rows, reload = false }) },
	{ { "target" }, Family("slab auras", Keys("slab", { "Growth", "Size", "Spacing", "Columns" }), nil, {
		when = function(_, context) return context.hud == "medallions" and context.form == "slab" end,
		shared = function() return { auraLayout = "fan" } end,
	}) },
	{ { "target" }, Family("line auras", Keys("line", KEYS), nil, { when = function(_, context) return context.form == "line" end }) },
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames aura layout settings effect ok")
