-- test-settings-effect-combattext.lua: every Combat text setting changes the numbers a player sees, live, in both HUD styles, including the other style's default value; a fresh load draws the same as the live write.
local CT = dofile("Tools/regression/combattext_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "CombatText"
local CANDIDATES = { "damageColor", "missColor", "critTint", "fieldDistanceMedallions", "combatColor" }
local UNIT_FRAMES = {
	{ "unitframes.player", "player" }, { "unitframes.target", "target" }, { "unitframes.targettarget", "targettarget" },
	{ "unitframes.focus", "focus" }, { "unitframes.focustarget", "focustarget" }, { "unitframes.pet", "pet" },
	{ "unitframes.boss", "boss1" },
}
local GROUP_FRAMES = { { "groupframes.party", "party1" }, { "groupframes.raid", "raid1" } }
local FRAME_UNITS = { "target", "targettarget", "focus", "focustarget", "pet", "boss1", "party1", "raid1", "nameplate1" }

local modules = {}

local function StandIn(env, K, name, holders)
	K.Modules.Register(CT.CoreEnv.Module(name, {
		onEnable = function()
			for _, spec in ipairs(holders) do CT.UnitHolder(env, K, spec[1], name, { spec[2] }, name == "GroupFrames") end
		end,
	}))
	K.Modules.Enable(name)
end

-- Booter(unitFrames) -> Boot(saved) -> env, K: Combat text running beside stand-ins for the unit frames module with the
-- holders in unitFrames (no Unit Frames module when false), the group frames and nameplates modules and one plate, and a
-- client whose combat text API reports the player's power gains.
local function Booter(unitFrames)
	return function(saved)
		local env, K, ns = CT.New({
			saved = saved,
			setup = function(e)
				e.SetCallLog(false)
				e.C_CombatText = {
					GetActiveUnit = function() return "player" end,
					GetCurrentEventInfo = function() return 50, "MANA" end,
				}
			end,
		})
		if unitFrames then StandIn(env, K, "UnitFrames", unitFrames) end
		StandIn(env, K, "GroupFrames", GROUP_FRAMES)
		StandIn(env, K, "Nameplates", {})
		CT.Plate(env, "nameplate1")
		if not K.Modules.IsRunning(MODULE) then CT.Enable(env, K) end
		env.RunTimers()
		modules[env] = ns
		return env, K
	end
end
local Boot = Booter(UNIT_FRAMES)
local NO_TARGET_FRAME = {}
for _, spec in ipairs(UNIT_FRAMES) do
	if spec[2] ~= "target" then NO_TARGET_FRAME[#NO_TARGET_FRAME + 1] = spec end
end

local ROUNDS = {
	{ { "player", "WOUND", "", 1200, 1 }, { "player", "WOUND", "", 1500, 4 }, { "player", "WOUND", "CRITICAL", 3000, 1 } },
	{ { "player", "HEAL", "", 800, 2 }, { "player", "HEAL", "CRITICAL", 1600, 2 }, { "player", "DODGE", "", 0, 1 } },
	{ { event = "COMBAT_TEXT_UPDATE", "ENERGIZE" }, { event = "PLAYER_REGEN_DISABLED" } },
	{ { "player", "WOUND", "", 101, 1, times = 10 } },
}
for _, unit in ipairs(FRAME_UNITS) do ROUNDS[#ROUNDS + 1] = { { unit, "WOUND", "", 400, 1 } } end

-- Show(env) plays the hits a player takes in rounds: each round starts from an empty screen and is kept before the next,
-- so a per-frame cap never pushes one kind of number off screen before the snapshot sees it. The rounds are your hits,
-- your heals and a dodge, a power gain and entering combat, a burst past any cap, then one hit on every frame.
local function Show(env)
	local ns = modules[env]
	for round, hits in ipairs(ROUNDS) do
		for _, pool in ipairs({ ns.Module.pool, ns.Module.framePool }) do pool:ReleaseAll() end
		env._now = env._now + 10
		env.RunTimers()
		ns.Module.fieldEmitter.lane = 0
		for _, unit in ipairs(FRAME_UNITS) do
			for _, emitter in ipairs(ns.Anchors.Lookup(unit) or {}) do emitter.lane = 0 end
		end
		for _, hit in ipairs(hits) do
			for _ = 1, hit.times or 1 do
				if hit.event then env.FireEvent(hit.event, hit[1]) else CT.Hit(env, unpack(hit)) end
			end
		end
		env.RunTimers()
		Effect.Keep(env, round)
	end
end

local function Observe(env)
	return { "DAMAGE_TEXT_FONT=" .. tostring(env.DAMAGE_TEXT_FONT) }
end

-- OtherStyle(style) -> extra values: a styled setting's default under the other HUD style. A player can pick it, and it
-- must draw as picked, not as this style's default. Frames' defaults are the module's; Medallions' are KSTY-110's look.
local FRAMES = select(3, CT.New({ login = false })).Settings.defaults
local MEDALLIONS = {
	size = 20, critScale = 1.4, duration = 0.9, maxPerFrame = 6,
	damageColor = { r = 0xff / 255, g = 0xd2 / 255, b = 0x3f / 255 },
	critTint = { r = 0xff / 255, g = 0xf1 / 255, b = 0xa8 / 255 },
}
local function OtherStyle(style)
	return function(key)
		local base = key:match("^(.+)Medallions$") or key
		if MEDALLIONS[base] == nil then return {} end
		return { style == "medallions" and FRAMES[base] or MEDALLIONS[base] }
	end
end

local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	results[#results + 1] = Effect.Judge({
		module = MODULE, label = "Combat text under " .. style, boot = Boot, show = Show, observe = Observe,
		profile = { HudStyle = { style = style }, CombatText = { combat = true, power = true, calmNumbers = false } },
		control = "healColor",
		match = function(key) return key ~= "enabled" end,
		extra = OtherStyle(style),
	})
end

-- Keep combat text clear moves a KstyleUI target frame's own numbers (Display.lua) and, under Medallions, your numbers'
-- field (Core/Setup/Layouts.lua), so each style's row shows exactly where one of them draws numbers (Codex round 2 #14,
-- round 4 C2). Frames has nothing to move with Where numbers show > Target frame off, with Unit Frames off, or with Unit
-- Frames on but no target frame; Medallions has nothing with Target frame off and Your numbers on the player frame, where
-- the field stays empty. Your numbers on the player frame with no player frame fall back to the field, so the row acts
-- there. The scenes where the row shows are the positive controls: it must act. resolved: the empty field holder is an
-- unnamed frame with nothing shown in it, which the game draws nothing of.
local CLEAR = {
	{ "medallions", "Target frame off", UNIT_FRAMES, { units = { target = false } }, "shown" },
	{ "medallions", "Target frame off, Your numbers on the player frame", UNIT_FRAMES, { units = { target = false }, playerPlacement = "frame" }, "hidden" },
	{ "medallions", "Your numbers on the player frame", UNIT_FRAMES, { playerPlacement = "frame" }, "shown" },
	{ "medallions", "Unit Frames off, Your numbers on the player frame", false, { playerPlacement = "frame" }, "shown" },
	{ "frames", "Target frame off", UNIT_FRAMES, { units = { target = false } }, "hidden" },
	{ "frames", "Unit Frames off", false, {}, "hidden" },
	{ "frames", "Unit Frames on with no target frame", NO_TARGET_FRAME, {}, "hidden" },
	{ "frames", "a KstyleUI target frame", UNIT_FRAMES, {}, "shown" },
}
local STYLED_ROW = { medallions = "clearLanes", frames = "clearLanesFrames" }
local hidden = {}
for _, scene in ipairs(CLEAR) do
	local style, place, unitFrames, text, want = unpack(scene)
	text.combat, text.power, text.calmNumbers = true, true, false
	for _, result in ipairs(Effect.Exact({
		module = MODULE, label = "Combat text under " .. style .. ", " .. place, boot = Booter(unitFrames), show = Show, observe = Observe,
		profile = { HudStyle = { style = style }, CombatText = text },
		control = "healColor", keys = { "clearLanes", "clearLanesFrames" }, resolved = true,
	})) do
		results[#results + 1] = result
		for _, verdict in ipairs(result.rows) do
			local wanted = verdict.key == STYLED_ROW[style] and want or "hidden"
			if verdict.shown ~= wanted then hidden[#hidden + 1] = result.label .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not " .. wanted end
		end
	end
end

Effect.Print(results)
local problems = Effect.Covered(results, CANDIDATES)
for _, text in ipairs(hidden) do problems[#problems + 1] = text end
Effect.Assert(results, problems)
print("combat text settings effect ok")
