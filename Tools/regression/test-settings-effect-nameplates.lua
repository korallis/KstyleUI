-- test-settings-effect-nameplates.lua: every unit type colour changes the bar of the plates of that type, live, in both HUD styles, with thin-line bars on and off; a fresh load draws the same as the live write.
local N = dofile("Tools/regression/nameplates_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Nameplates"
local CANDIDATES = {
	"types.rareColor", "types.eliteColor", "types.casterColor", "types.bossColor", "types.miniBossColor", "types.minorColor",
	"types.normalColor",
}
local PLAYER_LEVEL = 60
local TYPES = { "quest", "boss", "rare", "miniBoss", "elite", "caster", "casting", "neutral", "minor", "normal" }

-- One enemy of each type, each matching only its own type with every type switched on (Logic.UnitType's order).
local PLATES = {
	{ "nameplate1", { name = "Quest Kobold", quest = true, level = 58 } },
	{ "nameplate2", { name = "World Boss", classification = "worldboss", level = -1 } },
	{ "nameplate3", { name = "Rare Wolf", classification = "rare", level = 58 } },
	{ "nameplate4", { name = "Ogre Lord", classification = "elite", level = 62 } },
	{ "nameplate5", { name = "Ogre Guard", classification = "elite", level = PLAYER_LEVEL } },
	{ "nameplate6", { name = "Kobold Geomancer", powerType = 0, powerMax = 2400, level = 58 } },
	{ "nameplate7", { name = "Kobold Shaman", level = 58 }, { name = "Frostbolt", text = "Frostbolt", texture = 135846 } },
	{ "nameplate8", { name = "Wild Boar", reaction = 4, level = 58 } },
	{ "nameplate9", { name = "Rat", classification = "minus", level = 55 } },
	{ "nameplate10", { name = "Kobold Miner", classification = "normal", level = 58 } },
}

-- Stand(env) is a level 60 player: UnitLevel and UnitEffectiveLevel answer for the player as they do for a plate's unit.
-- A status bar's colour set with a nil alpha draws as one set with no alpha, as in the client; the stub would keep the
-- trailing nil, so Bar:SetFillColor(r, g, b) and Bar:Paint's replay of it would read as two colours.
local function Stand(env)
	env.SetCallLog(false)
	local create = env.CreateFrame
	env.CreateFrame = function(kind, ...)
		local frame = create(kind, ...)
		if kind == "StatusBar" then
			local set = frame.SetStatusBarColor
			frame.SetStatusBarColor = function(self, r, g, b, a)
				if a == nil then return set(self, r, g, b) end
				return set(self, r, g, b, a)
			end
		end
		return frame
	end
	local level = env.UnitLevel
	env.UnitLevel = function(token)
		if token == "player" then return PLAYER_LEVEL end
		return level(token)
	end
	env.UnitEffectiveLevel = env.UnitLevel
end

-- Boot(saved) -> env, K: the plates are on screen from login, so a write must recolour them in place.
local function Boot(saved)
	local env, K = N.New({ saved = saved, setup = Stand })
	for _, plate in ipairs(PLATES) do
		N.Add(env, plate[1], plate[2])
		if plate[3] then N.Cast(env, plate[1], plate[3]) end
	end
	env.RunTimers()
	return env, K
end

local types, wanted = {}, {}
for _, name in ipairs(TYPES) do types[name] = true end
for _, key in ipairs(CANDIDATES) do wanted[key] = true end

local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, line in ipairs({ false, true }) do
		results[#results + 1] = Effect.Judge({
			module = MODULE, label = "unit types under " .. style .. (line and " with thin-line bars" or ""), boot = Boot,
			profile = { HudStyle = { style = style }, Nameplates = { types = types, lineBars = line } },
			control = "types.questColor",
			match = function(key) return wanted[key] == true end,
		})
	end
end

Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, CANDIDATES))
print("nameplates settings effect ok")
