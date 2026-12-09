-- test-settings-effect-unitframes-icons-small.lua: on the target of target, focus target and pet frames, the leader and PvP icon Size, X and Y rows change the icon a player sees, live, in every style (the pet frame has no leader rows) each frame offers under both HUD styles; a fresh load draws the same, and a write in combat lands once combat ends with no anchoring the game blocks.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- The unit leads its group and is flagged for PvP, as the game reports a party leader in a battleground; the player is
-- the Alliance leader. The name is longer than any frame: the stub measures no text, so every name binds to its room
-- as a long name does in game.
local LEADER = { name = "Archmage Arugal of Shadowfang Keep", level = 60, health = 3000, healthMax = 4000, reaction = 5, isPlayer = true,
	class = "WARRIOR", leader = true, pvp = true, faction = "Horde" }

local results, problems = U.Sweep(Effect, { "targettarget", "focustarget", "pet" }, {
	label = "icons",
	-- The pet frame shows no leader rows (test-settings-effect-unitframes-icons-focus-boss.lua checks them), so there PvP X is the control.
	keys = function(kind)
		if kind == "pet" then return { kind .. ".pvpSize", kind .. ".pvpY" } end
		return { kind .. ".leaderSize", kind .. ".pvpSize", kind .. ".pvpX", kind .. ".pvpY" }
	end,
	control = function(kind) return kind .. (kind == "pet" and ".pvpX" or ".leaderX") end,
	own = function() return { leader = true, pvp = true } end,
	show = function(kind) return U.EffectShow(kind, LEADER, { leader = true, pvp = true, faction = "Alliance" }) end,
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames icon settings effect ok")
