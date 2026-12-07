-- test-settings-effect-actionbars-crest-rows.lua: the crest's own rows show only where the crest is built. Show the crest off "builds none", and the cooldown rail and the crest's timer rings and sigils exist only under Medallions, so Seat the crest, Crest travel clicks, Glow at max, Spell icons on the rail and Expiring ember hide with the crest off and under Frames, and act under Medallions with the crest on (Glow at max is pinned hidden only: it lights while the jewels are full, which this boot never reaches). Rail seat 1 is the sibling that shows the crest is drawn and read wherever it shows.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "ActionBars"
local ACTING = { "seatedCrest", "crestTravel", "crestRailIcons", "crestEmber" }
local KEYS = { "seatedCrest", "crestTravel", "crestJewelGlow", "crestRailIcons", "crestEmber" }
local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }

-- Boot(saved) -> env, K: an Arcane mage logs in and fights once, as the rail tests boot.
local function Boot(saved)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = saved, before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
	end })
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	return env, K
end

-- CONTEXTS: label, profile, control, and whether the crest's rows show there.
local CONTEXTS = {
	{ "Medallions, crest on", { HudStyle = { style = "medallions" } }, "crestRailSeat1", true },
	{ "Medallions, crest off", { HudStyle = { style = "medallions" }, ActionBars = { crest = false } }, "quietSockets", false },
	{ "Frames", { HudStyle = { style = "frames" } }, "useTray", false },
}

local results = {}
for _, c in ipairs(CONTEXTS) do
	local result = Effect.Judge({
		module = MODULE, resolved = true, label = c[1], boot = Boot, profile = c[2], control = c[3],
		keys = c[4] and ACTING or KEYS,
	})
	for _, verdict in ipairs(result.rows) do
		local want = c[4] and "shown" or "hidden"
		if verdict.shown ~= want then
			result.problems[#result.problems + 1] = c[1] .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not " .. want
		end
	end
	results[#results + 1] = result
end
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, ACTING))
print("test-settings-effect-actionbars-crest-rows: ok")
