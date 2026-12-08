-- test-settings-effect-unitframes-cast-icon.lua: on the player and target cast bars, or on the cast bars of the frame kinds given, the Spell icon row shows exactly where the cast bar can draw the spell's icon while the unit casts, in every style each frame offers under both HUD styles, with the cast bar on its frame and, under Medallions, off it: where it shows, it puts the icon on or takes it off; where it hides, no value written to it changes the screen. A fresh load draws the same, and a write in combat lands once combat ends. test-settings-effect-unitframes-cast-icon-others.lua runs it on the focus and boss, and -pet.lua on the pet.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- Spell name in capitals is the control: it changes the spell name wherever the cast shows. Off the frame under
-- Medallions only the player's and target's line draws an icon, so that sweep asks no frame to act there.
local KINDS = { ... }
if #KINDS == 0 then KINDS = { "player", "target" } end
local function Icon(kind) return { kind .. ".castbarIcon" } end
local function Medallions(_, context) return context.hud == "medallions" end
local results, problems = U.SweepAll(Effect, {
	{ KINDS, U.CastFamily("spell icon", {}, "castbarCaps", nil, { keys = Icon, exact = true }) },
	{ KINDS, U.CastFamily("spell icon off the frame", {}, "castbarCaps", nil, {
		keys = function(kind, context) return context and Icon(kind) or {} end, exact = true, reload = false, when = Medallions,
		shared = function() return { castbarOnFrame = false } end,
	}) },
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " spell icon settings effect ok")
