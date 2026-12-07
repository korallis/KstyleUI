-- test-settings-effect-actionbars-rail-crest.lua: each Rail seat row puts the known ability a mage picks on that seat of the crest's cooldown rail, live, and the same as a fresh load, whatever the Crest section sets: a minimal crest, the crest's look Off (the rail still stands) and the rail free to move.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "ActionBars"
local SEATS = { "crestRailSeat1", "crestRailSeat2", "crestRailSeat3", "crestRailSeat4" }

-- An Arcane mage who knows Arcane Power, Presence of Mind, Evocation, Combustion, Ice Block, Cold Snap, Fire Blast,
-- Blast Wave, Cone of Cold and Ice Barrier, with an on-use trinket: the rail seats Arcane's majors and offers the rest.
local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }

-- Boot(saved) -> env, K: the mage logs in and fights once. Entering combat flashes the power orb, whose layer is made on
-- that first flash; fighting once at every load, fresh or live, keeps that layer out of what a row is judged by.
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

-- resolved: undoing a seat pick keeps the seat built for it at alpha 0 for the next pick, and a write in combat makes
-- Core's event frame on first use, unnamed and unanchored. Neither draws anything; a fresh load makes neither.
local function Judge(label, profile)
	return Effect.Judge({
		module = MODULE, resolved = true, label = "Rail seats under Medallions, " .. label, boot = Boot,
		profile = profile, control = "crestRailIcons", keys = SEATS,
	})
end

local results = {
	Judge("minimal crest", { HudStyle = { style = "medallions" }, Crest = { look = "minimal" } }),
	Judge("crest look Off", { HudStyle = { style = "medallions" }, Crest = { look = "off" } }),
	Judge("rail free to move", { HudStyle = { style = "medallions" }, Crest = { rail = "free" } }),
}
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, SEATS))
print("actionbars rail crest settings effect ok")
