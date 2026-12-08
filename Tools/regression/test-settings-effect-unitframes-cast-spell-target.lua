-- test-settings-effect-unitframes-cast-spell-target.lua: on the target cast bar, or on the cast bars of the frame kinds given, the spell target size, colour, X and Y rows change the spell target's own text a player sees while the unit casts at someone, live, in every style where the rows show under both HUD styles; each row the frame hides changes nothing. The target and focus read casts by their caster while cast targets and interrupts is on: their who text then names the spell target in its class colour in that text's place, so X and Y move it while size and colour hide, on the frame and in the settings window's live preview; off, all four act. A fresh load draws the same, and a write in combat lands once combat ends. test-settings-effect-unitframes-cast-spell-target-focus.lua runs it on the focus, and -others.lua on the player, pet and boss.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- The rows hide while the cast bar sits on the frame's own line (Settings.lua castbarTargetPlace, CastBars.Lined): under
-- Frames, the player's vitals, the target's sigil, and every row and card. Where the spell target's own text names the
-- target, its colour is the control. Where the who text takes its place, nothing but the who text hangs from it
-- (CastBar.lua Who), so X and Y acting proves the who text draws; the spell name in capitals is the control there.
local KINDS = { ... }
if #KINDS == 0 then KINDS = { "target" } end
local CASTERS = { target = true, focus = true }
local LINED = { vitals = true, sigil = true, row = true, card = true }
local OWN = { castbarTarget = true, castbarTargetPlace = "RIGHT" }
local function Shown(_, context) return not (context.hud == "frames" and LINED[context.form]) end
local function Keys(kind) return { kind .. ".castbarTargetX", kind .. ".castbarTargetY", kind .. ".castbarTargetSize" } end
local function WhoKeys(kind, context)
	local keys = { kind .. ".castbarTargetX", kind .. ".castbarTargetY" }
	if context then keys[3], keys[4] = kind .. ".castbarTargetSize", kind .. ".castbarTargetColor" end
	return keys
end
local function Off() return { castCaster = false } end

local sweeps = {}
for _, kind in ipairs(KINDS) do
	if CASTERS[kind] then
		sweeps[#sweeps + 1] = { { kind }, U.CastFamily("spell target, cast targets on", { "castbarTarget" }, "castbarCaps", OWN, { when = Shown, keys = WhoKeys, exact = true }) }
		sweeps[#sweeps + 1] = { { kind }, U.CastFamily("spell target, cast targets off", { "castbarTarget" }, "castbarTargetColor", OWN,
			{ when = Shown, keys = Keys, exact = true, reload = false, shared = Off }) }
	else
		sweeps[#sweeps + 1] = { { kind }, U.CastFamily("spell target", { "castbarTarget" }, "castbarTargetColor", OWN, { when = Shown, keys = Keys, exact = true }) }
	end
end
local results, problems = U.SweepAll(Effect, sweeps)
for _, kind in ipairs(KINDS) do
	if CASTERS[kind] then
		for _, text in ipairs(U.PreviewSpellTarget(Effect, kind, OWN, Shown)) do problems[#problems + 1] = text end
	end
end
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " spell target settings effect ok")
