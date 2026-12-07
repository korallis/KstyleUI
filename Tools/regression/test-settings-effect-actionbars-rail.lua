-- test-settings-effect-actionbars-rail.lua: each Rail seat row puts the known ability a mage picks on that seat of the crest's cooldown rail, live, and the same as a fresh load, under Medallions with the slab joined (written in combat too, landing once combat ends) and with it split; under Frames and with Show the crest off, where no crest and so no rail is built, the rows are hidden, while a sibling row there still acts.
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

-- Show(env, K) restyles the bars as any Action Bars write does. A fresh load sizes slab bar text before the bars are
-- registered and a write sizes it after, which the report lists on its own; restyling at every look keeps that out of
-- the rail's verdicts.
local function Show(env, K)
	K.Options.Write(MODULE, "quietCooldown", true)
	env.RunTimers()
	K.Options.Write(MODULE, "quietCooldown", false)
	env.RunTimers()
end

-- The show is exactly repeatable: twice on one load draws the same.
do
	local env, K = Boot(Effect.FreshSaved({ HudStyle = { style = "medallions" } }))
	Show(env, K)
	local first = Effect.Snapshot(env)
	Show(env, K)
	local lines, count = Effect.Mismatch(first, Effect.Snapshot(env))
	assert(count == 0, "the show draws the same twice on one load: " .. table.concat(lines, " || "))
end

-- resolved: undoing a seat pick keeps the seat built for it at alpha 0 for the next pick, and a write in combat makes
-- Core's event frame on first use, unnamed and unanchored. Neither draws anything; a fresh load makes neither.
local function Judge(label, profile, control, combat)
	return Effect.Judge({
		module = MODULE, resolved = true, label = "Rail seats under " .. label, boot = Boot, show = Show,
		profile = profile, control = control, keys = SEATS, combat = combat,
	})
end

local results = {
	Judge("Medallions, slab joined", { HudStyle = { style = "medallions" } }, "crestRailIcons", true),
	Judge("Medallions, slab split", { HudStyle = { style = "medallions" }, ActionBars = { slab = false } }, "crestRailIcons"),
}
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, SEATS))

-- No crest, no rail: the rail takes seats only in crest form (SlabRail.Pick), which needs the crest built and shown
-- (SlabTrackers' Form, Slab.HubShown). Frames builds no crest, nor does Medallions with Show the crest off ("Off builds
-- none"). The seat rows are hidden there, while a sibling row in the same section, judged in the same setup, still acts.
for _, context in ipairs({
	{ "Frames", { HudStyle = { style = "frames" } }, "useTray" },
	{ "Medallions, Show the crest off", { HudStyle = { style = "medallions" }, ActionBars = { crest = false } }, "quietSockets" },
}) do
	local result = Judge(context[1], context[2], context[3])
	Effect.Print({ result })
	assert(result.control and result.control.acts and not result.unreached, context[1] .. ": the sibling " .. context[3] .. " acts, so the show reaches the screen")
	for _, key in ipairs(SEATS) do
		local verdict = result.keys[key]
		assert(verdict and verdict.shown == "hidden", context[1] .. ": " .. key .. " is hidden, as no rail is built; it is " .. tostring(verdict and verdict.shown))
	end
end

print("actionbars rail settings effect ok")
