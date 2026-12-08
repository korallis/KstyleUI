-- test-settings-effect-unitframes-cast-player.lua: on the player cast bar, the spell name and timer X and Y rows move the text a player sees while the unit casts, live, in every style the frame offers under both HUD styles; with the name on its own line under a Frames column; and under Medallions with the bar off the frame, its name inside the bar or on its own line. A fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local PARTS, KINDS = { "castbarText", "castbarTimer" }, { "player" }
local function Medallions(_, context) return context.hud == "medallions" end
local results, problems = U.SweepAll(Effect, {
	{ KINDS, U.CastFamily("cast text", PARTS, "castbarCaps") },
	{ KINDS, U.CastFamily("cast text on its own line", PARTS, "castbarCaps", { castbarInside = false },
		{ reload = false, when = function(_, context) return context.form == "column" end }) },
	{ KINDS, U.CastFamily("cast text off the frame", PARTS, "castbarCaps", nil,
		{ reload = false, when = Medallions, shared = function() return { castbarOnFrame = false } end }) },
	{ KINDS, U.CastFamily("cast text off the frame on its own line", PARTS, "castbarCaps", { castbarInside = false },
		{ reload = false, when = function(_, context) return context.form == "line" end, shared = function() return { castbarOnFrame = false } end }) },
})
problems[#problems + 1] = U.CastTimerDrawn(Effect, KINDS)
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames player cast text settings effect ok")
