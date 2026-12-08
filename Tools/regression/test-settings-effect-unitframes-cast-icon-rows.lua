-- test-settings-effect-unitframes-cast-icon-rows.lua: on the player cast bar, or on the cast bars of the frame kinds given, with Spell icon on, Icon on the right, Spell icon size and the spell icon's X and Y rows show exactly where the cast bar places the icon by them while the unit casts, in every style each frame offers under both HUD styles, with the cast bar on its frame and, under Medallions, off it: where they show, each moves or sizes the icon; where they hide (the frame's own line, and the Medallions slab, which sizes and places the icon itself), no value written to one changes the screen. A fresh load draws the same, and a write in combat lands once combat ends. test-settings-effect-unitframes-cast-icon-rows-target.lua runs it on the target, and -rows-focus.lua, -rows-pet.lua and -rows-boss.lua on those frames.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- Spell name in capitals is the control. The icon is saved at 8 units, below every cast bar's height here, so both of
-- the size slider's ends change it: the size never grows past the bar's height, as the row's help says. Off the frame
-- under Medallions only the player's and target's line places the icon by these rows, so that sweep asks no frame to act.
local KINDS = { ... }
if #KINDS == 0 then KINDS = { "player" } end
local ICON = { castbarIcon = true, castbarIconSize = 8 }
local function Rows(kind)
	return { kind .. ".castbarIconRight", kind .. ".castbarIconSize", kind .. ".castbarIconX", kind .. ".castbarIconY" }
end
local function Medallions(_, context) return context.hud == "medallions" end
local results, problems = U.SweepAll(Effect, {
	{ KINDS, U.CastFamily("spell icon rows", {}, "castbarCaps", ICON, { keys = Rows, exact = true }) },
	{ KINDS, U.CastFamily("spell icon rows off the frame", {}, "castbarCaps", ICON, {
		keys = function(kind, context) return context and Rows(kind) or {} end, exact = true, reload = false, when = Medallions,
		shared = function() return { castbarOnFrame = false } end,
	}) },
})
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " spell icon rows settings effect ok")
