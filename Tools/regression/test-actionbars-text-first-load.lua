-- test-actionbars-text-first-load.lua: a fresh load draws the action bars' text and countdowns as the same choice made live does, under both HUD styles: Quieter cooldowns off restyles every button, whose text a fresh load sized before its bar was registered, and Readable countdowns off swaps each countdown's formatter, which a fresh load never set. Each row is judged against a fresh load with its value, with the count text's font as the sibling that shows a text change is seen.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "ActionBars"
local KEYS = { "quietCooldown", "readableCountdown" }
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

-- resolved: under Frames, Widgets.Reanchor replays a corner bracket's anchor on a fresh load with nil offsets, the
-- same point the live load set without them.
local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	results[#results + 1] = Effect.Judge({
		module = MODULE, resolved = true, label = "Bar text under " .. style, boot = Boot,
		profile = { HudStyle = { style = style } }, control = "text.count.font", keys = KEYS,
	})
end
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, KEYS))
print("test-actionbars-text-first-load: ok")
