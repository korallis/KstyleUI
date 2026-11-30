-- test-actionbars-crest-rail-icons.lua: Spell icons on the rail (KstyleUI_ActionBars/SlabRail.lua), asked for after a level 7 mage could not tell which spell a purple medal showed: every class's medals show their spell's own icon, the trinket its item's icon, inside the rail's Blender ring in the rail's colour; a secret or missing icon keeps the sigil; switched off, the sigils and their sheets come back; and pointing at a medal shows its spell's tooltip, never in Layout Mode or with the switch off.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local R = L.R
local Clean = R.Clean
local New, Rail, Awake, Burning = L.New, L.Rail, L.Awake, L.Burning

local TRINKET = 133434
local KNOWN = {
	HUNTER = { 13165, 883, 75, 19574, 3045, 19577, 14305 },
	MAGE = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 },
	WARLOCK = { 603, 18288, 6789, 18708, 6353, 1122, 17877 },
	WARRIOR = { 1719, 12328, 871, 12975, 2687, 20230, 676, 20560, 5246, 1161, 20572 },
	PALADIN = { 20216, 1311015, 642, 10310, 10278, 1310994, 5573, 19752, 20066, 10318, 1310897, 20594 },
	ROGUE = { 13750, 13877, 14177, 1856, 5277, 2983, 14183, 14185, 2094, 20554 },
	PRIEST = { 14751, 10060, 6346, 19243, 19275, 2651, 20594 },
	DRUID = { 22812, 22842, 29166, 20748, 9863, 17116, 5229, 5209, 17329, 9821, 1259799 },
	SHAMAN = { 16166, 1325256, 20608, 425336, 16188, 408345, 17364, 1239243, 20572 },
}

local function Trinket(env)
	env.GetInventoryItemTexture = function(_, slot) return slot == 13 and TRINKET or nil end
end

local function File(region)
	local t = region and region._state and region._state.Texture
	return t and t[1]
end

local function Grey(region)
	local call = R.AB.W.LastCall(region, "SetDesaturated")
	return call ~= nil and call[1] == true
end

local function Seats(rail)
	local all = {}
	for _, list in ipairs({ rail.order, rail.spare }) do
		for _, seat in ipairs(list) do all[#all + 1] = seat end
	end
	return all
end

local function Ring(seat)
	return seat.aura.moving == seat.aura.ring.moving and seat.aura.moving:IsShown() and File(seat.aura.moving):find("Auras\\RailRing.png", 1, true) ~= nil
end

-- Every class's medals carry their spell's icon (the stub's GetSpellTexture gives 1000000 plus the spell's ID), the trinket its
-- item's icon; the sigil hides, a ready medal burns the rail's ring in the rail's colour, and the lit face shows the icon in colour.
for class, known in pairs(KNOWN) do
	local env, K, ns = New(class, { known = known, tree = 1, trinket = true, before = Trinket })
	Awake(env)
	local rail = Rail(ns)
	local color = ns.SlabRail.data.color
	for _, seat in ipairs(Seats(rail)) do
		local at = class .. " " .. seat.key
		local want = seat.slot and TRINKET or 1000000 + seat.spell
		local face = seat.faces[1]
		assert(File(face.icon) == want and face.icon:IsShown() and Grey(face.icon), at .. ": the medal shows its own icon, greyed under the lit face: " .. tostring(File(face.icon)))
		assert(not face.sigil:IsShown(), at .. ": the sigil hides behind the icon")
		assert(Ring(seat) and R.Tint(seat.aura.moving, K, color) and Burning(seat), at .. ": ready, it burns the rail's ring in the rail's colour")
		assert(not seat.aura.sigil.moving or not seat.aura.sigil.moving:IsShown(), at .. ": the sigil's sheet stays hidden")
		assert(seat.aura.lit and File(seat.aura.lit) == want and seat.aura.lit:IsShown() and not Grey(seat.aura.lit), at .. ": lit, the icon shows in colour")
		local cold = seat.faces[2]
		assert(cold.cold and not cold.icon and not cold.sigil:IsShown(), at .. ": no steel mark covers the icon while it cools")
	end
	assert(rail.order[#rail.order].key == "trinket", class .. ": the trinket stands on the rail")
	Clean(env, K)
end

-- A secret or missing icon keeps the sigil and its own sheet: Lua never shows or compares a secret texture.
do
	local env, K, ns = New("MAGE", { known = { 12042, 12043, 11958 }, tree = 1, before = function(e)
		local plain = e.C_Spell.GetSpellTexture
		e.C_Spell.GetSpellTexture = function(id)
			if id == 12042 then return e.Secret(136048) elseif id == 12043 then return nil end
			return plain(id)
		end
	end })
	Awake(env)
	local rail = Rail(ns)
	for _, key in ipairs({ "power", "presence" }) do
		local seat = rail.made[key]
		assert(seat.faces[1].sigil:IsShown() and not seat.faces[1].icon:IsShown() and File(seat.faces[1].icon) == nil, key .. ": no readable icon, the sigil stays")
		assert(not Ring(seat) and Burning(seat) and File(seat.aura.moving):find("Auras\\Sigils\\", 1, true), key .. ": it burns its sigil's own sheet")
	end
	assert(Ring(rail.made.block), "Ice Block's readable icon still shows in the ring")
	Clean(env, K)
end

-- Switched off, every medal draws its sigil and burns its sheet with no icon anywhere on the rail; switched on again, the icons
-- and the ring come back on the same medals.
do
	local env, K, ns = New("WARLOCK", { known = KNOWN.WARLOCK, tree = 1, trinket = true, before = Trinket })
	Awake(env)
	local rail
	-- Switched off in combat, the medals change at once but their protected pointer switch waits for combat to end.
	env.SetCombat(true)
	K.Options.Write("ActionBars", "crestRailIcons", false)
	env.RunTimers()
	rail = Rail(ns)
	for _, seat in ipairs(Seats(rail)) do
		assert(not seat.faces[1].icon:IsShown() and seat.faces[1].sigil:IsShown() and R.AB.W.LastCall(seat, "SetMouseMotionEnabled")[1] == true,
			seat.key .. ": in combat, the sigil returns at once and the pointer waits")
	end
	env.SetCombat(false)
	for _, seat in ipairs(Seats(rail)) do
		assert(seat.faces[1].sigil:IsShown() and not seat.faces[1].icon:IsShown() and not Ring(seat) and Burning(seat), seat.key .. ": off, the sigil and its sheet return")
		assert(not seat.aura.ring.moving:IsShown() and not seat.aura.ring.loop:IsPlaying(), seat.key .. ": off, the ring neither shows nor plays")
		assert(R.AB.W.LastCall(seat, "SetMouseMotionEnabled")[1] == false, seat.key .. ": off, the medal takes no pointer")
	end
	for _, seat in ipairs(Seats(rail)) do
		assert(not seat.faces[1].icon:IsShown() and not (seat.aura.lit and seat.aura.lit:IsShown()), seat.key .. ": off, no icon shows on the medal")
	end
	K.Options.Write("ActionBars", "crestRailIcons", true)
	env.RunTimers()
	for _, seat in ipairs(Seats(Rail(ns))) do
		assert(seat.faces[1].icon:IsShown() and Ring(seat) and Burning(seat), seat.key .. ": on again, the icon and the ring return")
	end
	Clean(env, K)
end

-- Pointing at a medal shows its spell's tooltip (the trinket's item tooltip) and leaving hides it; the medal takes the pointer
-- but never a click, and shows nothing in Layout Mode.
do
	local env, K, ns = New("MAGE", { known = { 12042, 12043, 11958 }, tree = 1, trinket = true, before = Trinket })
	local tip = env.GameTooltip
	tip.SetSpellByID = function(self, id) self._calls[#self._calls + 1] = "SetSpellByID:" .. id end
	tip.SetInventoryItem = function(self, unit, slot) self._calls[#self._calls + 1] = "SetInventoryItem:" .. unit .. ":" .. slot end
	tip.IsOwned = function(self, owner) return self.owner == owner end
	Awake(env)
	local rail = Rail(ns)
	local power, trinket = rail.made.power, rail.made.trinket
	assert(R.AB.W.LastCall(power, "SetMouseMotionEnabled")[1] == true and R.AB.W.LastCall(power, "SetMouseClickEnabled")[1] == false,
		"a medal takes the pointer but lets clicks through")
	power:GetScript("OnEnter")(power)
	assert(tip.owner == power and tip._calls[#tip._calls] == "SetSpellByID:12042", "pointing at Arcane Power shows its spell's tooltip: " .. tostring(tip._calls[#tip._calls]))
	local hidden = false
	tip.Hide = function() hidden = true end
	power:GetScript("OnLeave")(power)
	assert(hidden, "leaving the medal hides its tooltip")
	trinket:GetScript("OnEnter")(trinket)
	assert(tip.owner == trinket and tip._calls[#tip._calls] == "SetInventoryItem:player:13", "pointing at the trinket shows the item's own tooltip")
	local n = #tip._calls
	tip.owner = nil
	assert(K.Layout.Enter() == true and K.Layout.IsActive(), "Layout Mode opens")
	power:GetScript("OnEnter")(power)
	assert(#tip._calls == n and tip.owner == nil, "in Layout Mode, pointing at a medal shows nothing")
	K.Layout.Exit(true)
	Clean(env, K)
end

print("actionbars crest rail icons ok")
