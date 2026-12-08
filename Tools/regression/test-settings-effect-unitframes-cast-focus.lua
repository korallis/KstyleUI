-- test-settings-effect-unitframes-cast-focus.lua: on the focus cast bar, or on the cast bars of the frame kinds given, the spell name and timer X and Y rows move the text a player sees while the unit casts, live, in every style each frame offers under both HUD styles, the timer's on a Frames row or card wide enough to show it; a fresh load draws the same, and a write in combat lands once combat ends. test-settings-effect-unitframes-cast-pet-boss.lua runs it on the pet and boss frames.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- A Frames row or card keeps its cast bar on the frame's own line and drops the timer while the spell name lacks room
-- (CastForms.lua LayoutLine), as it does at these frames' default widths; these widths, set in Edit Mode, give it room.
local KINDS, WIDE = { ... }, { focus = 340, pet = 260, boss = 340 }
if #KINDS == 0 then KINDS = { "focus" } end
local function Lined(context) return context.hud == "frames" and (context.form == "row" or context.form == "card") end
local results, problems = U.SweepAll(Effect, {
	{ KINDS, U.CastFamily("cast text", { "castbarText", "castbarTimer" }, "castbarCaps", nil, {
		keys = function(kind, context)
			local keys = { kind .. ".castbarTextX", kind .. ".castbarTextY" }
			if not (context and Lined(context)) then keys[3], keys[4] = kind .. ".castbarTimerX", kind .. ".castbarTimerY" end
			return keys
		end,
	}) },
	{ KINDS, U.CastFamily("cast timer on a wide frame", { "castbarTimer" }, "castbarCaps", nil, {
		when = function(_, context) return Lined(context) end,
		layout = function(kind) return { width = WIDE[kind] } end,
	}) },
})
problems[#problems + 1] = U.CastTimerDrawn(Effect, KINDS)
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames " .. table.concat(KINDS, " and ") .. " cast text settings effect ok")
