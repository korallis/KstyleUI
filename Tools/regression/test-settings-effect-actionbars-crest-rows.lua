-- test-settings-effect-actionbars-crest-rows.lua: the crest's own rows show only where the crest is built, and the jewel rows only for classes whose crest holds jewels. Show the crest off "builds none", and the cooldown rail and the crest's timer rings and sigils exist only under Medallions, so Seat the crest, Crest travel clicks, Glow at max, Spell icons on the rail and Expiring ember hide with the crest off and under Frames, and act under Medallions with the crest on (Glow at max is pinned hidden only: it lights while the jewels are full, which this boot never reaches). Rail seat 1 is the sibling that shows the crest is drawn and read wherever it shows.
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
-- Under Frames the crest trackers' row of medals also uses Expiring ember, but this mage's scene never runs a medal's
-- timer down, so the fifth field leaves it out there; test-actionbars-crest-hidden.lua's Frames warrior judges it.
local CONTEXTS = {
	{ "Medallions, crest on", { HudStyle = { style = "medallions" } }, "crestRailSeat1", true },
	{ "Medallions, crest off", { HudStyle = { style = "medallions" }, ActionBars = { crest = false } }, "quietSockets", false },
	{ "Frames", { HudStyle = { style = "frames" } }, "useTray", false, { crestEmber = true } },
}

local function Without(keys, skip)
	local out = {}
	for _, key in ipairs(keys) do
		if not (skip and skip[key]) then out[#out + 1] = key end
	end
	return out
end

local results = {}
for _, c in ipairs(CONTEXTS) do
	local result = Effect.Judge({
		module = MODULE, resolved = true, label = c[1], boot = Boot, profile = c[2], control = c[3],
		keys = Without(c[4] and ACTING or KEYS, c[5]),
	})
	for _, verdict in ipairs(result.rows) do
		local want = c[4] and "shown" or "hidden"
		if verdict.shown ~= want then
			result.problems[#result.problems + 1] = c[1] .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not " .. want
		end
	end
	results[#results + 1] = result
end
-- The jewel rows show for exactly the classes whose crest can hold jewels. Each class boots with the crest built in the
-- state where its jewels show (a druid in cat form, a paladin's holy power with Vengeance jewels off), and Crest
-- resource jewels must change the crest's jewel count there (Codex round 1 #21; Jewels showed for every class).
local AB = dofile("Tools/regression/actionbars_env.lua")
local ENERGY, MANA = 3, 0
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local jewelProblems, jeweled, plain = {}, 0, 0
for _, class in ipairs(CLASSES) do
	local saved = Effect.FreshSaved({ HudStyle = { style = "medallions" }, ActionBars = { crest = true, crestVengeance = false } })
	local env, K, ns = AB.New({ class = class, saved = saved, setup = function(e)
		e.SetCallLog(false)
		e.UnitPowerMax = function() return 5 end
		e.UnitPower = function() return 0 end
		e.GetComboPoints = function() return 0 end
		e.UnitPowerType = function() return (class == "DRUID" or class == "ROGUE") and ENERGY or MANA end
	end })
	AB.Enable(env, K)
	env.RunTimers()
	local jewels = ns.SlabJewels.state
	local on = jewels.count
	K.Options.Write(MODULE, "crestJewels", false)
	env.RunTimers()
	local acts = on ~= jewels.count
	K.Options.Write(MODULE, "crestJewels", true)
	env.RunTimers()
	if acts then jeweled = jeweled + 1 else plain = plain + 1 end
	-- Crest resource jewels itself is the Crest section's When it shows row; Glow at max and Vengeance jewels are Action Bars'.
	local wants = { Crest = { ["show.crestJewels"] = acts }, [MODULE] = { crestJewelGlow = acts, crestVengeance = acts and class == "PALADIN" } }
	for module, keys in pairs(wants) do
		local found = 0
		for _, entry in ipairs(Effect.Rows(K, module)) do
			local want = keys[entry.row.key]
			if want ~= nil then
				found = found + 1
				local got = Effect.Shown(K, module, entry)
				if got ~= (want and "shown" or "hidden") then
					jewelProblems[#jewelProblems + 1] = class .. ": " .. entry.row.key .. " is " .. got .. " where Crest resource jewels " .. (acts and "acts" or "changes nothing")
				end
			end
		end
		local expected = 0
		for _ in pairs(keys) do expected = expected + 1 end
		assert(found == expected, "positive control: " .. module .. " has " .. found .. " of the " .. expected .. " jewel rows")
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, class .. ": " .. tostring(env._errors[1]))
end
jewelProblems[#jewelProblems + 1] = (jeweled ~= 3 or plain ~= 6) and ("positive control: jewels acted for " .. jeweled .. " classes and not for " .. plain .. ", not 3 and 6") or nil

Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, ACTING))
assert(#jewelProblems == 0, #jewelProblems .. " jewel row problems:\n  " .. table.concat(jewelProblems, "\n  "))
print("test-settings-effect-actionbars-crest-rows: ok")
