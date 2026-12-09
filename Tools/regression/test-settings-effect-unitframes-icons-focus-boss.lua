-- test-settings-effect-unitframes-icons-focus-boss.lua: on the focus and boss frames, the leader and PvP icon Size, X and Y rows change the icon a player sees, live, in every style each frame offers (the boss frame has no leader rows) under both HUD styles; a fresh load draws the same, and a write in combat lands once combat ends with no anchoring the game blocks. test-settings-effect-unitframes-icons-leaderless.lua checks that the pet's and boss's hidden leader rows change nothing.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- The unit leads its group and is flagged for PvP, as the game reports a party leader in a battleground; the player is
-- the Alliance leader. The name is longer than any frame: the stub measures no text, so every name binds to its room
-- as a long name does in game.
local LEADER = { name = "Archmage Arugal of Shadowfang Keep", level = 60, health = 3000, healthMax = 4000, reaction = 5, isPlayer = true,
	class = "WARRIOR", leader = true, pvp = true, faction = "Horde" }

local results, problems = U.Sweep(Effect, { "focus", "boss" }, {
	label = "icons",
	-- The boss frame shows no leader rows (see the leader check below), so there PvP X is the control.
	keys = function(kind)
		if kind == "boss" then return { kind .. ".pvpSize", kind .. ".pvpY" } end
		return { kind .. ".leaderSize", kind .. ".pvpSize", kind .. ".pvpX", kind .. ".pvpY" }
	end,
	control = function(kind) return kind .. (kind == "boss" and ".pvpX" or ".leaderX") end,
	own = function() return { leader = true, pvp = true } end,
	show = function(kind) return U.EffectShow(kind, LEADER, { leader = true, pvp = true, faction = "Alliance" }) end,
})

-- The leader icon asks UnitIsGroupLeader(unit) for the frame's own unit (UnitDocumentation.lua, wow-ui-source 9dc84f0).
-- A boss or your pet never leads a group, and Blizzard's own frames agree: BossTargetFrameMixin sets no showLeader
-- (Mainline/TargetFrame.lua) and neither PetFrame.lua draws a leader icon. So every leader row shows on the other
-- frames and on neither of those two, whose saved values stay (Codex round 1 #24, #25).
do
	local KINDS = { "player", "target", "targettarget", "focus", "focustarget", "pet", "boss" }
	local LEADERLESS = { pet = true, boss = true }
	local own = { enabled = true }
	for _, kind in ipairs(KINDS) do own[kind] = { leader = true } end
	local env, K = U.EffectBoot(Effect.FreshSaved({ UnitFrames = own }))
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do rows[entry.row.key] = entry end
	for _, kind in ipairs(KINDS) do
		K.Options.Write("UnitFrames", "edit", kind)
		env.RunTimers()
		for _, suffix in ipairs({ "", "Size", "X", "Y", "Place" }) do
			local key = kind .. ".leader" .. suffix
			local entry = rows[key]
			local want = LEADERLESS[kind] and "hidden" or "shown"
			local got = entry and Effect.Shown(K, "UnitFrames", entry) or "missing"
			if got ~= want then problems[#problems + 1] = key .. " is " .. got .. ", not " .. want end
		end
		assert(K.Options.Read("UnitFrames", kind .. ".leader") == true, kind .. ": the saved leader switch stays")
	end
end

Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames icon settings effect ok")
