-- test-settings-effect-unitframes-icons-leaderless.lua: the pet frame, or the frame kinds given, shows no leader rows (test-settings-effect-unitframes-icons-focus-boss.lua), and no value written to one moves what the frame shows, in every style the frame offers under both HUD styles, whether the saved crown sits in the icon row, in a corner or at its own size. test-settings-effect-unitframes-icons-leaderless-boss.lua runs it on the boss frames.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KINDS = { ... }
if #KINDS == 0 then KINDS = { "pet" } end
local results = {}
-- Hidden rows must not act either: on a pet or boss in combat, with its Combat icon showing, no value written to a leader
-- row may move what the frame shows, whether the saved crown sits in the icon row, in a corner or at its own size
-- (Codex round 2 #1 to #6). Combat icon X is the control, so the show reaches the icons.
local IN_COMBAT = {
	pet = { name = "Wolf", level = 60, health = 3000, healthMax = 4000, reaction = 5, combat = true },
	boss = { name = "Onyxia", level = 63, health = 3000, healthMax = 4000, reaction = 2, canAttack = true, combat = true },
}
for _, kind in ipairs(KINDS) do
	local keys = {}
	for i, suffix in ipairs({ "", "Size", "X", "Y", "Place" }) do keys[i] = kind .. ".leader" .. suffix end
	for _, context in ipairs(U.Contexts(kind)) do
		for _, saved in ipairs({ { "in the row" }, { "in a corner", leaderPlace = "BOTTOMRIGHT" }, { "at its own size", leaderSize = 32 } }) do
			local own = { leader = true, combat = true, leaderPlace = saved.leaderPlace, leaderSize = saved.leaderSize }
			local result = Effect.Inert({ boot = U.EffectBoot, resolved = true, module = "UnitFrames",
				label = context.label .. ", saved crown " .. saved[1], profile = context.profile(own),
				show = U.EffectShow(kind, IN_COMBAT[kind]), control = kind .. ".combatX", keys = keys })
			result.env, result.K = nil, nil
			results[#results + 1] = result
			collectgarbage()
		end
	end
end

Effect.Print(results)
Effect.Assert(results)
print("unit frames " .. table.concat(KINDS, " and ") .. " leaderless icon settings effect ok")
