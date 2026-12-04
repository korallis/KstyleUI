-- test-actionbars-birg-orb.lua: the Medallions crest as the Birg layout's stand-alone orb, worn through Setup.Apply and the settings bundle (Core/Setup/Bundle.lua): with the bundle's three structural rows in its own order (the crest Free to move and Minimal before Join bars 1 and 2 in the slab goes off) and in the other order (the slab first, so the joined crest is kept on the Crest element and given back when Free to move follows), out of combat and picked in combat (nothing worn until combat ends, then one pass with no blocked action), the crest ends the same way every time: the bars detached, the crest Free to move and Minimal on the live Crest element at Birg's own place on the axis, the joined plate hidden, no saved crest place, no kept mark and no crest scale held on the slab; the travel button hidden, the badge clear, the power readout and class energy shown; bars 1, 2 and the stance bar at alpha 0 with their key bindings casting in and out of combat, bars 4 and 5 off, and hover, a drag, Layout Mode, keybind mode and a vehicle page each showing them until they end; bar 1 at two rows or a larger Button size, and the slab joined again by hand, move neither the crest nor the column Birg stands round it; a shaman's Spirit Poles stay seated on the orb, also when Birg is picked in combat; a Frames round trip gives every crest and bar value back and wears it again; and leaving Birg for DPS, Tank or Healer leaves what that role leaves without Birg, a hand-set value included, whose places stay the same while a Birg profile is live.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")
local D = dofile("Tools/regression/birg_dump.lua")
local W = AB.W

local CREST_KEY = "actionbars.crest"
-- SPEC section 6: the orb is 98 units at the Minimal look, its centre on the axis.
local MINIMAL_SIDE = 98
-- What Birg places round the orb (SPEC section 6), each of which a bar 1 change must not lift under Birg.
local COLUMN = {
	"unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player",
	"unitframes.castbar.target", "unitframes.resource", "cooldowns.essential", "cooldowns.utility", "cooldowns.buffs",
	"cooldowns.bars", "meters.swing", "combattext.player", "auras.debuffs",
}
local KNOWN = { [1] = { 3599, 8190, 8227 }, [2] = { 8075, 8071 }, [3] = { 5394 }, [4] = { 8512 } }
-- SPEC section 5 rows 1 to 18 less the consumables bar's fade (the owner took it out on 2026-12-04, so the
-- consumables bar never fades): the crest's and the bars' 17 values under Birg, written here, not read from the bundle.
local WORN = {
	{ "Crest", "placement", "free" }, { "Crest", "look", "minimal" }, { "ActionBars", "slab", false },
	{ "ActionBars", "bar1.fade", true }, { "ActionBars", "bar2.fade", true }, { "ActionBars", "bar3.fade", true },
	{ "ActionBars", "bar4.fade", true }, { "ActionBars", "bar5.fade", true }, { "ActionBars", "bar6.fade", true },
	{ "ActionBars", "pet.fade", true }, { "ActionBars", "stance.fade", true },
	{ "ActionBars", "crestTravel", false }, { "ActionBars", "crestRail", false }, { "ActionBars", "crestTide", false },
	{ "ActionBars", "crestPower", true }, { "ActionBars", "crestEnergy", true }, { "ActionBars", "hubBadge", false },
}
-- A player's own choice, not a bundle row, made under DPS before Birg; every journey must leave it.
local OWN_SECTION, OWN_KEY, OWN_VALUE = "Crest", "powerNumber", "value"

-- The power readout reads these once crestPower is worn; rage as a plain value.
local function Power(e)
	e.UnitPowerType = function() return 1, "RAGE" end
	e.UnitPower = function() return 40 end
	e.UnitPowerMax = function() return 100 end
	e.UnitPowerPercent = function() return 0.4 end
	e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
	e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
end

-- A shaman's game as test-actionbars-totems.lua builds it.
local function Totems(e)
	e._totems, e._known = {}, { [66842] = true, [36936] = true }
	e.C_ActionBar.GetMultiCastBarIndex = function() return 12 end
	e.GetMultiCastTotemSpells = function(slot) return unpack(KNOWN[slot] or {}) end
	e.GetTotemInfo = function(slot)
		local t = e._totems[slot]
		if not t then return false, "", 0, 0, 0 end
		return t.have, "Totem", t.start, t.duration, 135825, 1, 3599
	end
	e.GetTotemDuration = function(slot)
		local t = e._totems[slot]
		return { start = t and t.start or 0, finish = t and t.finish or 0 }
	end
	e.C_SpellBook = e.C_SpellBook or {}
	e.C_SpellBook.IsSpellKnown = function(id) return e._known[id] == true end
	e._game.forms[1] = { texture = 136095, isActive = false, spellID = 2645 }
	e._game.slots[133] = { texture = 135825, type = "spell", id = 3599 }
	e.CreateFrame("Frame", "MultiCastActionBarFrame", e.UIParent)
end

local function New(class)
	-- Free the last environment before the next one, so the file holds about one HUD at a time.
	collectgarbage("collect")
	local env, K, ns = AB.New({ class = class or "WARRIOR", setup = function(e)
		Power(e)
		e._game.bindings.ACTIONBUTTON1 = { "1" }
		e._game.bindings.MULTIACTIONBAR1BUTTON1 = { "Q" }
		if class == "SHAMAN" then
			e._resolveRects = true
			Totems(e)
		else
			e._game.forms[1] = { texture = 132349, isActive = true, spellID = 2457 }
		end
	end })
	AB.Enable(env, K)
	env.RunTimers()
	return env, K, ns
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
	assert(#env._blocked == 0, what .. ": blocked " .. table.concat(env._blocked, ", "))
end

local function Pick(K, name, style)
	assert(K.Setup.Apply({ layout = name, hudStyle = style or "medallions", modules = { ActionBars = true } }), "Setup.Apply refused " .. name)
end

local function Apply(env, K, name, style)
	Pick(K, name, style)
	env.RunTimers()
	W.Settle(env)
end

local function Alpha(env, frame)
	W.Settle(env)
	return frame:GetAlpha()
end

local function Near(a, b)
	return math.abs(a - b) < 0.01
end

-- In the slab: DPS's crest, joined in the gap, with its travel button.
local function Slabbed(env, K, ns, what)
	local Slab = ns.Slab
	assert(K.Store.Module("Crest").placement == "slab" and K.Store.Module("ActionBars").slab ~= false, what .. ": the crest sits in the slab")
	assert(Slab.frame:IsShown() and Slab.hub:GetParent() ~= Slab.crest, what .. ": the joined plate shows and the crest stands in its gap")
	assert(ns.Travel.crest and ns.Travel.crest:IsShown(), what .. ": the travel button rides the crest")
	assert(Slab.hub.plaque:GetAlpha() == 1, what .. ": the level badge shows")
	assert(not ns.SlabPower.state.shown and not ns.SlabEnergy.state.shown, what .. ": no power readout and no class energy")
	Clean(env, K, what)
end

-- The orb: what Birg's bundle leaves on the crest.
local function Orb(env, K, ns, what)
	local ab, crest, Slab, L = K.Store.Module("ActionBars"), K.Store.Module("Crest"), ns.Slab, K.Setup.Layouts
	assert(K.Layout.Setting("preset") == "Birg" and K.HudStyle.Current() == "medallions", what .. ": Birg under Medallions")
	assert(K.Setup.Bundle.Applied() == "Birg" and K.Store.Module("Bundle").pending == "", what .. ": the bundle is worn and nothing is owed")
	assert(ab.slab == false and ab.slabApplied == "detached", what .. ": bars 1 and 2 are detached, read " .. tostring(ab.slabApplied))
	assert(crest.placement == "free", what .. ": the crest is Free to move")
	assert(crest.look == "minimal" and L.CrestLook(ab) == "minimal", what .. ": the crest is Minimal")
	assert(not Slab.frame:IsShown(), what .. ": the joined plate is hidden")
	assert(Slab.hub:GetParent() == Slab.crest and Slab.hub:IsVisible(), what .. ": the crest stands shown on the Crest element")
	assert(K.Layout.Saved(CREST_KEY) == nil, what .. ": no crest place is saved, so Birg's own place holds: " .. D.Ser(K.Layout.Saved(CREST_KEY)))
	assert(next(crest.kept) == nil, what .. ": no kept mark is left on the Crest page: " .. D.Ser(crest.kept))
	assert(ab.slabPrevious.crest == nil, what .. ": no crest scale is held on the slab")
	local l, b, w, h = K.Layout.Rect(CREST_KEY)
	local axis, width = L.Metric("Birg", "axis"), K.Scale.Root():GetWidth()
	assert(Near(w, MINIMAL_SIDE) and Near(h, MINIMAL_SIDE), string.format("%s: the orb is %d units across, got %.2f x %.2f", what, MINIMAL_SIDE, w, h))
	assert(Near(l + w / 2, width / 2) and Near(b + h / 2, axis), string.format("%s: the orb's centre stands on the axis, %.2f, %.2f against %.2f, %d", what, l + w / 2, b + h / 2, width / 2, axis))
	assert(not (ns.Travel.crest and ns.Travel.crest:IsShown()), what .. ": the travel button is hidden")
	assert(Slab.hub.plaque:GetAlpha() == 0 and Slab.hub.level:GetAlpha() == 0, what .. ": the level badge is clear")
	assert(ns.SlabPower.state.shown and ns.SlabEnergy.state.shown, what .. ": the power readout and class energy show on the orb")
	Clean(env, K, what)
end

-- Bars 1, 2 and the stance bar rest at alpha 0; bars 4 and 5 are off.
local function Faded(env, ns, what)
	for _, key in ipairs({ "bar1", "bar2", "stance" }) do
		local bar = ns.bars[key]
		assert(bar.header:IsShown() and Alpha(env, bar.header) == 0, what .. ": " .. key .. " is shown at alpha 0, read " .. tostring(bar.header:GetAlpha()))
	end
	for _, key in ipairs({ "bar4", "bar5" }) do
		assert(not ns.bars[key].header:IsShown(), what .. ": " .. key .. " is off")
	end
end

-- Each of the 17 crest and bar rows reads its Birg value.
local function Worn(K, what)
	for i, row in ipairs(WORN) do
		local value = K.Options.Read(row[1], row[2])
		assert(value == row[3], string.format("%s: row %d, %s.%s reads %s, SPEC says %s", what, i, row[1], row[2], tostring(value), tostring(row[3])))
	end
end

local function Shown(env, ns, what, keys)
	for _, key in ipairs(keys or { "bar1", "bar2", "stance" }) do
		assert(Alpha(env, ns.bars[key].header) == 1, what .. ": " .. key .. " shows, read " .. tostring(ns.bars[key].header:GetAlpha()))
	end
end

-- What a layout leaves behind (Birg.Snapshot), without Layout Mode's own toolbar, which registers as an element the
-- first time Layout Mode opens.
local function Snapshot(K)
	return (Birg.Snapshot(K):gsub("rect Layout%.[^\n]*\n", ""))
end

-- The bundle's first three rows, swapped to the other order (the slab first) and back.
local function Swap(K)
	local rows = K.Setup.Bundle.ROWS.Birg
	rows[1], rows[3] = rows[3], rows[1]
	return rows[1].key
end

-- 1. Both orders, in and out of combat: the same orb every time.

local first, kept = nil, {}
for _, case in ipairs({ { "slab", false }, { "slab", true }, { "crest", false }, { "crest", true } }) do
	local env, K, ns = New()
	local order, combat = case[1], case[2]
	local what = "Birg with the " .. (order == "slab" and "slab row first" or "crest rows first") .. (combat and ", picked in combat" or "")
	local rows = K.Setup.Bundle.ROWS.Birg
	assert(rows[1].key == "placement" and rows[2].key == "look" and rows[3].key == "slab", "the bundle moves the crest Free and Minimal before the slab splits")
	if order == "slab" then assert(Swap(K) == "slab", what .. ": the slab row leads") end
	local keep = ns.CrestShow.Keep
	kept[what] = 0
	ns.CrestShow.Keep = function(...)
		kept[what] = kept[what] + 1
		return keep(...)
	end
	Apply(env, K, "DPS")
	Slabbed(env, K, ns, what .. ": DPS before")
	if combat then
		env.SetCombat(true)
		Pick(K, "Birg")
		env.RunTimers()
		W.Settle(env)
		assert(K.Setup.Bundle.Applied() == "" and K.Store.Module("Bundle").pending == "Birg", what .. ": the bundle waits for combat to end")
		Slabbed(env, K, ns, what .. ": in combat")
		env.SetCombat(false)
		env.RunTimers()
		W.Settle(env)
	else
		Apply(env, K, "Birg")
	end
	Orb(env, K, ns, what)
	local snapshot = Snapshot(K)
	if first then
		assert(snapshot == first, what .. ": leaves what the bundle's own order leaves out of combat")
	else
		first = snapshot
	end
	if order == "slab" then Swap(K) end
	ns.CrestShow.Keep = keep
end
assert(kept["Birg with the slab row first"] > 0 and kept["Birg with the slab row first, picked in combat"] > 0, "the slab row first keeps the joined crest on the Crest element, which Free to move then gives back")
assert(kept["Birg with the crest rows first"] == 0 and kept["Birg with the crest rows first, picked in combat"] == 0, "the bundle's own order keeps nothing")
print("both orders, in and out of combat, wear the same orb")

-- Sections 2 to 5 share one profile; the block frees it before section 6 builds the shaman's.
do
	-- 2. The orb's bars: faded, bound, and shown when they are needed.

	local env, K, ns = New()
	Apply(env, K, "DPS")
	assert(K.Options.Read(OWN_SECTION, OWN_KEY) ~= OWN_VALUE, OWN_KEY .. " starts at its default")
	K.Options.Write(OWN_SECTION, OWN_KEY, OWN_VALUE)
	env.RunTimers()
	W.Settle(env)
	local dps = Snapshot(K)
	assert(dps:find("profile " .. OWN_SECTION .. "." .. OWN_KEY .. '="' .. OWN_VALUE .. '"', 1, true), "DPS's snapshot holds the hand-set " .. OWN_KEY)
	local L = K.Setup.Layouts
	local function Places()
		local out = {}
		for _, role in ipairs(L.Roles()) do
			for _, style in ipairs({ "medallions", "frames" }) do
				out[#out + 1] = role .. " " .. style .. " " .. D.Ser(L.Positions(role, style, K.Scale.Aspect(), K.Scale.Band()))
			end
		end
		return table.concat(out, "\n")
	end
	local roles = Places()
	Apply(env, K, "Birg")
	Orb(env, K, ns, "Birg")
	assert(Places() == roles, "DPS, Tank and Healer resolve the same places under either style while a Birg profile is live")
	local bar1, bar2 = ns.bars.bar1, ns.bars.bar2
	Faded(env, ns, "at rest")

	AB.Slot(env, 1, { texture = 135489, type = "spell", id = 100 })
	AB.Slot(env, bar2.buttons[1].slot, { texture = 135490, type = "spell", id = 101 })
	for _, combat in ipairs({ false, true }) do
		env.SetCombat(combat)
		local label = combat and " in combat" or ""
		assert(AB.PressKey(env, "1") and AB.Used(env) == 1, "bar 1's key casts its action" .. label)
		assert(AB.PressKey(env, "Q") and AB.Used(env) == bar2.buttons[1].slot, "bar 2's key casts its action" .. label)
		Faded(env, ns, "keys pressed" .. label)
		Clean(env, K, "the faded bars' keys" .. label)
	end
	env.SetCombat(false)

	W.Enter(bar1.buttons[1])
	Shown(env, ns, "hover", { "bar1" })
	assert(Alpha(env, bar2.header) == 0, "hover: bar 2 stays faded")
	W.Leave(bar1.buttons[1])
	env.RunTimers()
	Faded(env, ns, "the pointer gone")

	env.FireEvent("ACTIONBAR_SHOWGRID")
	Shown(env, ns, "a spell on the cursor")
	env.FireEvent("ACTIONBAR_HIDEGRID")
	Faded(env, ns, "the spell dropped")

	assert(K.Layout.Enter() and K.Layout.IsActive(), "Layout Mode opens")
	Shown(env, ns, "Layout Mode")
	K.Layout.Exit(true)
	Faded(env, ns, "Layout Mode closed")

	assert(ns.Keybind.Enter(), "/kb opens")
	Shown(env, ns, "/kb")
	ns.Keybind.Exit()
	Faded(env, ns, "/kb closed")

	local g, api = env._game, env.C_ActionBar
	api.HasVehicleActionBar = function() return g.vehicle ~= nil end
	api.GetVehicleBarIndex = function() return g.vehicle end
	for _, combat in ipairs({ false, true }) do
		env.SetCombat(combat)
		local label = combat and " in combat" or ""
		g.vehicle = 12
		env.RunStateDrivers()
		Shown(env, ns, "a vehicle page" .. label, { "bar1" })
		assert(bar1.header:GetAttribute("state-page") ~= nil and Alpha(env, bar2.header) == 0, "a vehicle page" .. label .. ": only the paged bar shows")
		g.vehicle = nil
		env.RunStateDrivers()
		Faded(env, ns, "the vehicle left" .. label)
		Clean(env, K, "the vehicle page" .. label)
	end
	env.SetCombat(false)
	Orb(env, K, ns, "Birg after the reveals")
	print("the orb's bars rest at alpha 0, keep their keys and show while needed")

	-- 3. A Frames round trip gives every crest and bar value back and wears it again.

	Worn(K, "Birg before Frames")
	local before = Snapshot(K)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	W.Settle(env)
	assert(K.Setup.Bundle.Applied() == "", "Frames suspends the bundle")
	local given = 0
	for _, row in ipairs(K.Setup.Bundle.ROWS.Birg) do
		local ok, _, default = K.Setup.Bundle.Check(row)
		if ok then
			assert(K.Options.Equal(K.Options.Read(row.section, row.key), default), "under Frames " .. row.section .. "." .. row.key .. " reads its default")
			given = given + 1
		end
	end
	-- The core's Rest section always registers, so the last row (Rest panels.pet, step 32) loads here beside them.
	assert(given == #WORN + 1, "the crest's and the bars' 17 rows and the core's Rest row load here, got " .. given)
	for _, row in ipairs(WORN) do
		local ok, _, default = K.Setup.Bundle.Check({ section = row[1], key = row[2], value = row[3] })
		assert(ok and K.Options.Equal(K.Options.Read(row[1], row[2]), default), "under Frames SPEC's " .. row[1] .. "." .. row[2] .. " reads its default")
	end
	assert(not ns.Slab.hub:IsShown() and Alpha(env, bar1.header) == 1, "under Frames there is no crest and bar 1 shows")
	Clean(env, K, "Frames")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	W.Settle(env)
	Orb(env, K, ns, "back on Medallions")
	Worn(K, "back on Medallions")
	Faded(env, ns, "back on Medallions")
	assert(Snapshot(K) == before, "the round trip leaves what Birg left")
	print("a Frames round trip gives the orb back and wears it again")

	-- 4. Leaving Birg for DPS leaves what DPS leaves without it.

	Apply(env, K, "DPS")
	Slabbed(env, K, ns, "DPS after Birg")
	-- Only the slab's own record differs: DPS from a fresh profile has never applied the switch, and DPS after Birg has
	-- joined the bars again, as turning Join bars 1 and 2 in the slab off and on by hand leaves it. With that line taken
	-- out, the whole snapshot matches both ways, so a value lost on the way back fails as surely as one left behind.
	local back, record = Snapshot(K), 'profile ActionBars%.slabApplied="joined"\n'
	assert(not dps:find(record), "DPS from a fresh profile has no slab record")
	local normal, found = back:gsub(record, "")
	if normal ~= dps then
		local lines = {}
		for line in dps:gmatch("[^\n]+") do lines[line] = (lines[line] or 0) - 1 end
		for line in normal:gmatch("[^\n]+") do lines[line] = (lines[line] or 0) + 1 end
		local diff = {}
		for line, n in pairs(lines) do
			if n ~= 0 then diff[#diff + 1] = (n > 0 and "+ " or "- ") .. line end
		end
		table.sort(diff)
		error("DPS after Birg leaves what DPS leaves: " .. table.concat(diff, " | "))
	end
	assert(found == 1, "DPS after Birg holds the slab's record once, found " .. found)
	assert(K.Options.Read(OWN_SECTION, OWN_KEY) == OWN_VALUE, "the hand-set " .. OWN_KEY .. " survives the journey")
	assert(Places() == roles, "DPS, Tank and Healer resolve the same places after the journey")
	print("leaving Birg for DPS leaves what DPS leaves without it")

	-- 5. Bar 1's shape and the slab joined by hand move neither the orb nor the column round it. Last on this profile:
	-- a value written by hand under Birg is the player's, which the bundle never gives back.

	Apply(env, K, "Birg")
	Orb(env, K, ns, "Birg again")
	-- The column's modules are not loaded here: stand-ins registered at their defaults, as test-actionbars-medallions-
	-- panel-life does for the player frame, give Layout Mode live elements whose rects the bar 1 lift would move.
	for _, key in ipairs(COLUMN) do
		local stand = env.CreateFrame("Frame", nil, K.Scale.Root())
		stand:SetSize(100, 20)
		K.Layout.Register(stand, key, L.Default(key))
	end
	env.RunTimers()
	W.Settle(env)

	local function Column()
		local out, aspect, band = {}, K.Scale.Aspect(), K.Scale.Band()
		for _, key in ipairs(COLUMN) do
			local lift = L.BarLift(aspect, key, "medallions", true, "Birg")
			assert(lift == 0, key .. " takes no bar lift under Birg, got " .. tostring(lift))
			assert(K.Layout.Live(key), key .. " is a live element")
			out[#out + 1] = key .. " " .. D.Ser(L.Place("Birg", "medallions", aspect, key, band)) .. " rect " .. D.Ser({ K.Layout.Rect(key) })
		end
		out[#out + 1] = "crest " .. D.Ser({ K.Layout.Rect(CREST_KEY) })
		out[#out + 1] = "hub " .. D.Ser({ ns.Slab.hub:GetCenter() }) .. " " .. D.Ser(ns.Slab.hub:GetEffectiveScale())
		return table.concat(out, "\n")
	end
	local still = Column()
	for _, case in ipairs({ { "bar1.rows", 2 }, { "bar1.size", 48 }, { "slab", true } }) do
		local key, value = case[1], case[2]
		local was = K.Options.Read("ActionBars", key)
		K.Options.Write("ActionBars", key, value)
		env.RunTimers()
		W.Settle(env)
		assert(K.Options.Read("ActionBars", key) == value, key .. " is written")
		if key == "slab" then
			assert(K.Store.Module("ActionBars").slabApplied == "joined" and ns.Slab.frame:IsShown(), "the slab joined by hand draws its plate")
		end
		assert(ns.Slab.hub:GetParent() == ns.Slab.crest, key .. " " .. tostring(value) .. ": the orb stays on the Crest element")
		assert(Column() == still, key .. " " .. tostring(value) .. " moves neither the orb nor the column round it")
		K.Options.Write("ActionBars", key, was)
		env.RunTimers()
		W.Settle(env)
		Clean(env, K, key .. " " .. tostring(value))
	end
	assert(Column() == still, "the column stands where it stood")
	print("bar 1's shape and a joined slab move nothing round the orb")
end

-- 6. A shaman's Spirit Poles stay seated on the orb, also when Birg is picked in combat.

local env, K, ns = New("SHAMAN")
local poles, hub = ns.Totems.state, ns.Slab.hub
local function Seated(what, parent)
	assert(hub:GetParent() == parent and hub:IsVisible(), what .. ": the crest is " .. (parent == ns.Slab.crest and "on the Crest element" or "in the gap"))
	assert(poles.header:IsShown() and K.Safe.IsHidden(env.MultiCastActionBarFrame), what .. ": Spirit Poles stay")
	local hx, hy = hub:GetCenter()
	local cx, cy = poles.header:GetCenter()
	local hs, cs = hub:GetEffectiveScale(), poles.header:GetEffectiveScale()
	assert(math.abs(hs - cs) < 1e-6, string.format("%s: the poles take the crest's scale, %.3f against %.3f", what, cs, hs))
	assert(math.abs(hx * hs - cx * cs) < 0.5 and math.abs(hy * hs - cy * cs) < 0.5, string.format("%s: the poles sit over the crest, %.1f %.1f against %.1f %.1f", what, cx * cs, cy * cs, hx * hs, hy * hs))
	Clean(env, K, what)
end
Apply(env, K, "DPS")
Seated("DPS", K.Scale.Root())
env.SetCombat(true)
Pick(K, "Birg")
env.RunTimers()
Seated("Birg picked in combat", K.Scale.Root())
for slot = 1, 4 do
	env._totems[slot] = { have = true, start = 10, duration = 20, finish = 30 }
	env.FireEvent("PLAYER_TOTEM_UPDATE", slot)
end
local function Lit(what)
	for i, socket in ipairs(poles.sockets) do
		assert(socket.spire.gate:IsShown(), what .. ": spire " .. i .. " is lit")
	end
end
Lit("totems dropped in combat")
env.SetCombat(false)
env.RunTimers()
W.Settle(env)
Orb(env, K, ns, "the shaman's orb")
Seated("Birg after combat", ns.Slab.crest)
Lit("the orb after combat")
Apply(env, K, "DPS")
Seated("DPS after Birg", K.Scale.Root())
print("a shaman's Spirit Poles stay seated on the orb")

print("actionbars birg orb ok")
