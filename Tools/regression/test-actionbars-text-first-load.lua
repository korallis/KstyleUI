-- test-actionbars-text-first-load.lua: a fresh load sizes the action bars' text as any later restyle does, under both HUD styles: a load draws the same as the same load after a write put back to its default, and a load with Readable countdowns off draws the same as switching it off live; a write that does change a text size shows, so the comparison sees text.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "ActionBars"
local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }

local function Boot(profile)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = Effect.FreshSaved(profile), before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
	end })
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	return env, K
end

local function Write(env, K, key, value)
	assert(K.Options.Write(MODULE, key, value) ~= false, key)
	env.RunTimers()
end

local function Same(label, a, b)
	local lines, count = Effect.Mismatch(a, b, 4, { "fresh load only:", "live only:" })
	assert(count == 0, label .. ": " .. count .. " lines differ: " .. table.concat(lines, " || "))
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K = Boot({ HudStyle = { style = style } })
	local loaded = Effect.Snapshot(env)

	-- Positive control: a smaller cooldown text size redraws the countdowns, so a text size difference shows.
	local size = K.Options.Read(MODULE, "text.cooldown.size")
	Write(env, K, "text.cooldown.size", size - 4)
	local _, changed = Effect.Mismatch(loaded, Effect.Snapshot(env))
	assert(changed > 0, style .. ": a smaller cooldown text size shows")
	Write(env, K, "text.cooldown.size", size)

	-- Any write restyles every button; put back to its default it must draw what the fresh load drew.
	Write(env, K, "quietCooldown", false)
	Write(env, K, "quietCooldown", true)
	Same(style .. ", a restyle after a fresh load", loaded, Effect.Snapshot(env))

	-- Readable countdowns off, live and on a fresh load.
	Write(env, K, "readableCountdown", false)
	local live = Effect.Snapshot(env)
	local fresh = Boot({ HudStyle = { style = style }, ActionBars = { readableCountdown = false } })
	Same(style .. ", Readable countdowns off", Effect.Snapshot(fresh), live)
end
print("test-actionbars-text-first-load: ok")
