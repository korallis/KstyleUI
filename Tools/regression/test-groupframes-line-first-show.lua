-- test-groupframes-line-first-show.lua: Thin-line party rows laid out while hidden draw every shown texture when they show: a profile that starts with the line, a party formed after login, the switch turned on and off while the party shows, a member joining later, aggro after the row shows, and the switch made in combat and applied when it ends.
local G = dofile("Tools/regression/group_env.lua")

-- Owner's in-game reading 2026-11-27: a texture anchored while its frame was hidden read IsRectValid false and was not drawn.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Name(region)
	return tostring(region:GetTexture() or region:GetAtlas() or "a colour fill")
end

local function Rows(ns)
	local out = {}
	ns.Unit.ForEach(function(f) if f.unit and f.kind == "party" and f:IsVisible() then out[#out + 1] = f end end)
	return out
end

local function Drawn(ns, what, want)
	local rows = Rows(ns)
	assert(#rows >= (want or 1), what .. ": the party rows show")
	for _, f in ipairs(rows) do
		assert(f.parts.line, what .. ": " .. f.unit .. " is a line row")
		local undrawn = Undrawn(f, {})
		assert(#undrawn == 0, what .. ": " .. f.unit .. " shows " .. #undrawn .. " textures with an invalid rect, the first " .. (undrawn[1] and Name(undrawn[1]) or "") .. "; lay the row out again when it shows")
	end
end

local MEMBERS = {
	{ name = "Thessaly", class = "PALADIN", role = "TANK", health = 92, maxHealth = 100, incoming = 6, absorb = 9, healAbsorb = 4, marker = 1 },
	{ name = "Brannoc", class = "HUNTER", role = "DAMAGER", health = 64, maxHealth = 100 },
	{ name = "Ilyra", class = "PRIEST", role = "HEALER", health = 100, maxHealth = 100, dead = true },
}

-- A profile that starts with the line, the party formed after login: every row is laid out before it first shows.
do
	local env, _, ns = G.New({ saved = { version = 2, profiles = { Default = { GroupFrames = { enabled = true, party = { line = true } } } }, characters = {} } })
	env.RunTimers()
	G.SetRoster(env, "party", { MEMBERS[1], MEMBERS[2] })
	env.RunTimers()
	Drawn(ns, "party formed with the line on", 2)
	-- A member joins: a new button shows.
	G.SetRoster(env, "party", MEMBERS)
	env.RunTimers()
	Drawn(ns, "a member joins", 3)
	-- Aggro after the row shows: the round halo draws.
	MEMBERS[2].threat = 3
	env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "party2")
	Drawn(ns, "aggro on a shown row", 3)
	MEMBERS[2].threat = nil
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The switch while the party shows: the header is quiet while it applies, so the rows are laid out hidden.
do
	local env, K, ns = G.New()
	G.SetRoster(env, "party", MEMBERS)
	assert(K.Modules.Enable("GroupFrames"))
	env.RunTimers()
	K.Options.Write("GroupFrames", "party.line", true)
	env.RunTimers()
	Drawn(ns, "switched on with the party shown", 3)
	MEMBERS[1].threat = 2
	env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "party1")
	Drawn(ns, "aggro after switching on", 3)
	-- In combat the switch waits, and applies when combat ends.
	env.SetCombat(true)
	K.Options.Write("GroupFrames", "party.line", false)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	env.SetCombat(true)
	K.Options.Write("GroupFrames", "party.line", true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	Drawn(ns, "switched off and on again across combat", 3)
	-- Leaving: the slab row draws too.
	K.Options.Write("GroupFrames", "party.line", false)
	env.RunTimers()
	for _, f in ipairs(Rows(ns)) do
		local undrawn = Undrawn(f, {})
		assert(not f.parts.line and #undrawn == 0, "after leaving the line, " .. f.unit .. " shows " .. #undrawn .. " textures with an invalid rect, the first " .. (undrawn[1] and Name(undrawn[1]) or ""))
	end
	MEMBERS[1].threat = nil
	assert(#env._blocked == 0, "no protected calls")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("ok groupframes line first show: profile, party formed, member joins, aggro, switch, combat, leaving")
