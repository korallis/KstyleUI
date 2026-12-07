-- test-actionbars-layout-live.lua: a layout written live draws the bar buttons as a fresh load with it does, under both HUD styles: joining or splitting the slab and the extra bars' layout re-dress each button's socket, whose icon inset follows the layout, a countdown placed and set back to its default returns to the icon's centre, where the slot puts it, and a count placed and set back keeps the right justification a fresh load gives it. Each row is judged against a fresh load with its value, with the count text's font as the sibling that shows a text change is seen.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "ActionBars"
local KEYS = { "slab", "extraBarsLayout", "bar1.placement.count.anchor", "bar1.placement.cooldown.anchor" }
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

local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	results[#results + 1] = Effect.Judge({
		module = MODULE, resolved = true, label = "Bar layout under " .. style, boot = Boot,
		profile = { HudStyle = { style = style } }, control = "text.count.font", keys = KEYS,
	})
end
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, { "bar1.placement.count.anchor", "bar1.placement.cooldown.anchor" }))
print("test-actionbars-layout-live: ok")
