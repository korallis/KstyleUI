-- actionbars_crest_rows_lib.lua: the scene the test-settings-effect-actionbars-crest-rows-*.lua files share, split so each file
-- stays inside the CPU budget. The crest's own rows show only where the crest is built, and the jewel rows only for classes
-- whose crest holds jewels. Show the crest off "builds none", the slab builds none while bars 1 and 2 are both off, and the
-- cooldown rail and the crest's timer rings and sigils exist only under Medallions, so Seat the crest, Crest travel clicks,
-- Glow at max, Spell icons on the rail, Rail seats 1 to 4 and Expiring ember hide with the crest off, with bars 1 and 2 off
-- and under Frames, and act under Medallions with the crest on and with either bar alone (Glow at max is pinned hidden
-- only: it lights while the jewels are full, which this boot never reaches). Rail seat 1 is the sibling that shows the
-- crest is drawn and read wherever it shows.
--
--   local Rows = dofile("Tools/regression/actionbars_crest_rows_lib.lua")
--   local results = Rows.Judge(true)     -- the contexts where the rows show; false for those where they hide
--   Rows.Assert(results, Rows.ACTING)     -- every problem, and each row of the list judged acting in some context
--   Rows.Jewels()                         -- the jewel rows, class by class
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")

local Rows = {}

local MODULE = "ActionBars"
local ACTING = { "seatedCrest", "crestTravel", "crestRailIcons", "crestEmber" }
Rows.ACTING = ACTING
local KEYS = { "seatedCrest", "crestTravel", "crestJewelGlow", "crestRailIcons", "crestEmber" }
local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }

-- Boot(saved) -> env, K: an Arcane mage logs in and fights once, as the rail tests boot; Lua reads the player's auras
-- from the aura slots' feed (Slots.Readings), as the client answers both from one aura list.
local function Boot(saved)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = saved, before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
		Slots.Readings(e)
	end })
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	return env, K
end

-- Upgraded(saved) -> env, K: Boot, with a first load's profile read as saved by a version that has bar 2 on by default.
-- A profile with no version runs every migration, and migration 11 drops bar 2's off as that old default.
local BAR2_ON_BY_DEFAULT = 11
local function Upgraded(saved)
	saved.version = math.max(saved.version, BAR2_ON_BY_DEFAULT)
	return Boot(saved)
end

-- Expire(env): Arcane Power was cast 13 s ago and its 15 s buff is in its last fifth, so the rail seat that holds it
-- lights its amber ember, as the game draws it; before, the scene ran no timer down and Expiring ember was judged on
-- holders that drew nothing (round 4 review).
local ARCANE_POWER = 12042
local function Expire(env)
	local now = env.GetTime()
	Slots.Deliver(env, "player", { { id = ARCANE_POWER, start = now - 13, duration = 15 } })
	env.RunTimers()
end

-- Lit(env) is the positive control where the crest's rows show and Expiring ember is on: an ember layer is armed on the
-- buff and drawn.
local function Lit(env)
	for _, late in ipairs(env._addons.KstyleUI_ActionBars.SlabRings.state.lates) do
		if late.start and late:IsVisible() and late:GetAlpha() == 1 then return end
	end
	error("positive control: no expiring ember draws on the crest", 2)
end

-- Clicks(env) -> what Crest travel clicks changes, which draws nothing: whether the crest's travel click target is up, so
-- a click on the crest reaches it (test-actionbars-travel.lua: a right click on it opens the travel menu, and Crest
-- travel clicks off hides it once combat ends). Its size, which Seat the crest sets, stays out of the line.
local function Clicks(env)
	local crest = env.KstyleUI_CrestTravel
	return { "crest travel clicks " .. tostring(crest ~= nil and crest:IsVisible()) }
end

local function Medallions(bars)
	return { HudStyle = { style = "medallions" }, ActionBars = bars }
end

-- CONTEXTS: whether the crest's rows show in each. The slab builds no crest while bars 1 and 2 are both off
-- (Slab.Builds), so there the rows hide as with the crest off (round 4 A1: they stayed shown and did nothing); either
-- bar alone builds the crest apart, and there they act again, live as after a reload, though the other bar was never
-- built. With bars 1 and 2 off, bar 4 shows its empty sockets so Quiet empty sockets has some to dim.
-- Under Frames the crest trackers' row of medals also uses Expiring ember, but this mage's scene never runs a medal's
-- timer down, so skip leaves it out there; test-actionbars-crest-hidden.lua's Frames warrior judges it.
-- The Light crest draws no piece but the power readout (Crest.lua LIGHT_KEEPS), so the rail, jewel and ember rows hide
-- there as on the Crest page (Slab.Pieces), and so does Seat the crest, since Light draws no crest to seat; Crest travel
-- clicks still acts on the crest itself. Seat the crest's one reader under Light was the size of the crest Light hides,
-- which the travel button copies, and no client rule settles that rect (round 7 trace, test-actionbars-crest-light.lua).
local CONTEXTS = {
	{ label = "Medallions, crest on", profile = Medallions(), control = "crestRailSeat1", shows = true },
	{ label = "Medallions, bar 1 alone", profile = Medallions({ bar2 = { enabled = false } }), boot = Upgraded, control = "crestRailSeat1", shows = true },
	{ label = "Medallions, bar 2 alone", profile = Medallions({ bar1 = { enabled = false } }), boot = Upgraded, control = "crestRailSeat1", shows = true },
	{ label = "Medallions, crest off", profile = Medallions({ crest = false }), control = "quietSockets" },
	{ label = "Medallions, bars 1 and 2 off", profile = Medallions({ bar1 = { enabled = false }, bar2 = { enabled = false }, bar4 = { showEmpty = true } }),
		boot = Upgraded, control = "quietSockets" },
	{ label = "Frames", profile = { HudStyle = { style = "frames" } }, control = "useTray", skip = { crestEmber = true } },
	{ label = "Medallions, Light crest", profile = { HudStyle = { style = "medallions" }, Crest = { look = "light" } }, control = "quietSockets",
		acting = { crestTravel = true } },
	{ label = "Medallions, Light crest, travel clicks off", profile = { HudStyle = { style = "medallions" }, Crest = { look = "light" }, ActionBars = { crestTravel = false } },
		control = "quietSockets", acting = { crestTravel = true } },
}
local HIDDEN = { "crestRailSeat1", "crestRailSeat2", "crestRailSeat3", "crestRailSeat4" }
for _, key in ipairs(KEYS) do HIDDEN[#HIDDEN + 1] = key end

local function Without(keys, skip)
	local out = {}
	for _, key in ipairs(keys) do
		if not (skip and skip[key]) then out[#out + 1] = key end
	end
	return out
end

-- Judge(shows) -> results: Effect.Exact for each context where the crest's rows show (true) or hide (false); a hiding
-- context's acting rows must show and act there. Exact also writes every value of each row a context hides and fails
-- on any change on screen.
function Rows.Judge(shows)
	local results = {}
	for _, c in ipairs(CONTEXTS) do
		if (c.shows == true) == shows then
			local function Want(key) return (c.shows or c.acting and c.acting[key]) and "shown" or "hidden" end
			for _, result in ipairs(Effect.Exact({
				module = MODULE, resolved = true, label = c.label, boot = c.boot or Boot, profile = c.profile, control = c.control, observe = Clicks,
					show = function(env, K) Expire(env); if c.shows and K.Store.Module(MODULE).crestEmber ~= false then Lit(env) end end,
				keys = Without(c.shows and ACTING or HIDDEN, c.skip),
			})) do
				for _, verdict in ipairs(result.rows) do
					if verdict.shown ~= Want(verdict.key) then
						result.problems[#result.problems + 1] = c.label .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not " .. Want(verdict.key)
					end
				end
				results[#results + 1] = result
			end
		end
	end
	return results
end

-- Assert(results, covered) fails on every problem, and on each covered row no context judged acting.
function Rows.Assert(results, covered)
	Effect.Print(results)
	Effect.Assert(results, Effect.Covered(results, covered))
end

local AB = dofile("Tools/regression/actionbars_env.lua")
local ENERGY, MANA = 3, 0
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- Jewels() asserts the jewel rows show for exactly the classes whose crest can hold jewels. Each class boots with the
-- crest built in the state where its jewels show (a druid in cat form, a paladin's holy power with Vengeance jewels off),
-- and Crest resource jewels must change the crest's jewel count there (Codex round 1 #21; Jewels showed for every class).
-- The Light crest draws no jewels, so there the rows hide for every class and the switch changes nothing.
function Rows.Jewels()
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
		K.Options.Write("Crest", "look", "light")
		env.RunTimers()
		local light = jewels.count
		K.Options.Write(MODULE, "crestJewels", false)
		env.RunTimers()
		if light ~= jewels.count then jewelProblems[#jewelProblems + 1] = class .. ": Crest resource jewels changes the Light crest" end
		K.Options.Write(MODULE, "crestJewels", true)
		env.RunTimers()
		for module, keys in pairs(wants) do
			for _, entry in ipairs(Effect.Rows(K, module)) do
				if keys[entry.row.key] ~= nil and Effect.Shown(K, module, entry) ~= "hidden" then
					jewelProblems[#jewelProblems + 1] = class .. ": " .. entry.row.key .. " is " .. Effect.Shown(K, module, entry) .. " under the Light crest, which draws no jewels"
				end
			end
		end
		assert(#env._errors == 0 and K.ErrorCount() == 0, class .. ": " .. tostring(env._errors[1]))
	end
	jewelProblems[#jewelProblems + 1] = (jeweled ~= 3 or plain ~= 6) and ("positive control: jewels acted for " .. jeweled .. " classes and not for " .. plain .. ", not 3 and 6") or nil
	assert(#jewelProblems == 0, #jewelProblems .. " jewel row problems:\n  " .. table.concat(jewelProblems, "\n  "))
end

return Rows
