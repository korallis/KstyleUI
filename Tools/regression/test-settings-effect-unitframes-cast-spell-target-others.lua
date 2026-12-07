-- test-settings-effect-unitframes-cast-spell-target-others.lua: on the focus, pet and boss cast bars, the spell target X and Y rows move the spell target's own text a player sees while the unit casts at someone, live, in every style where the rows show under both HUD styles, with cast targets and interrupts on and, for the focus, off; a fresh load draws the same, and a write in combat lands once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- The rows hide while the cast bar sits on the frame's own line (Settings.lua castbarTargetPlace, CastBars.Lined): under
-- Frames, the player's vitals, the target's sigil, and every row and card.
local LINED = { vitals = true, sigil = true, row = true, card = true }
local OWN = { castbarTarget = true, castbarTargetPlace = "RIGHT" }
local function Shown(_, context) return not (context.hud == "frames" and LINED[context.form]) end
local results, problems = U.SweepAll(Effect, {
	{ { "focus", "pet", "boss" }, U.CastFamily("spell target", { "castbarTarget" }, "castbarTargetColor", OWN, { when = Shown }) },
	{ { "focus" }, U.CastFamily("spell target, cast targets off", { "castbarTarget" }, "castbarTargetColor", OWN,
		{ when = Shown, reload = false, shared = function() return { castCaster = false } end }) },
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames spell target settings effect ok")
