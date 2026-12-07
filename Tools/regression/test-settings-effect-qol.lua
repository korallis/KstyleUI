-- test-settings-effect-qol.lua: every QoL alert, cursor and movement colour setting changes what a player sees, live, in both HUD styles and every form its row allows; a fresh load draws the same as the live write.
local Q = dofile("Tools/regression/qol_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "QoL"
local CANDIDATES = {
	"combatEnterText", "combatEnterColor", "combatEnterClass", "combatLeaveText", "combatLeaveColor", "combatLeaveClass",
	"cursorClass", "cursorColor", "moveClass", "moveColor",
}
local SPRINT, GCD_SPELL = 8696, 29515
local TICKS = 60

-- Stand(env) is a Rogue who knows Sprint, with the spell, cast and global cooldown answers the game gives for it. From
-- the first frame the pointer rests mid-screen, Sprint and the global cooldown are cooling, a cast runs and talent points
-- wait unspent, so whatever a context switches on is on screen at login and a write must repaint it in place.
local function Stand(env)
	env.SetCallLog(false)
	env.UnitClass = function() return "Rogue", "ROGUE", 4 end
	env._unspent, env._cursor, env._cast = true, { 400, 300 }, { 100000, 102500 }
	env._cd = { [SPRINT] = { start = 100, duration = 180 }, [GCD_SPELL] = { gcd = true, start = 100, duration = 1.5 } }
	env.C_SpellBook = { IsSpellKnown = function(id) return id == SPRINT end }
	env.C_Spell = {
		GetSpellName = function(id) return id == SPRINT and "Sprint" or nil end,
		GetSpellTexture = function() return 132307 end,
		GetSpellCooldown = function(id)
			local cd = env._cd[id]
			if cd then return { isActive = true, isEnabled = true, isOnGCD = cd.gcd == true, startTime = cd.start, duration = cd.duration } end
			return { isActive = false, isEnabled = true, isOnGCD = false, startTime = 0, duration = 0 }
		end,
		GetSpellCooldownDuration = function(id)
			local cd = env._cd[id]
			return cd and { spell = id, start = cd.start, duration = cd.duration } or nil
		end,
	}
	env.UnitCastingInfo = function(unit)
		if unit == "player" and env._cast then return "Shoot", "Shoot", 132317, env._cast[1], env._cast[2], false, 7, false, 5019 end
	end
	env.UnitChannelInfo = function() end
end

local function Boot(saved)
	local env, K = Q.New({ saved = saved, setup = Stand })
	if not K.Modules.IsRunning(MODULE) then Q.Enable(env, K) end
	env.RunTimers()
	return env, K
end

-- Steps every frame's OnUpdate a fixed number of 16 ms frames, so fades end the same way on every show; the cursor
-- ring's own OnUpdate keeps running while it shows, so this never waits for every OnUpdate to stop.
local function Tick(env)
	for _ = 1, TICKS do Q.W.Tick(env, 0.016) end
	Q.W.FinishGroups(env)
	env.RunTimers()
end

-- Flashes(env) plays entering and leaving combat, each kept as a round: the two alerts share one line. A first pass
-- builds the alert's empty holder and the fade driver, which a fresh load would otherwise build only in the round whose
-- alert shows, so both loads start the rounds alike.
local function Flashes(env)
	env.SetCombat(true)
	env.SetCombat(false)
	env.Release()
	Tick(env)
	env.SetCombat(true)
	Tick(env)
	Effect.Keep(env, 1)
	env.SetCombat(false)
	Tick(env)
	Effect.Keep(env, 2)
end

local function Keys(list)
	local wanted = {}
	for _, key in ipairs(list) do wanted[key] = true end
	return function(key) return wanted[key] == true end
end

local CONTEXTS = {}
for _, on in ipairs({ "both", "enter", "leave" }) do
	CONTEXTS[#CONTEXTS + 1] = {
		label = "combat alert shown on " .. on, settings = { combatAlert = true, combatAlertOn = on }, show = Flashes, control = "alertSize",
		keys = { "combatEnterText", "combatEnterColor", "combatEnterClass", "combatLeaveText", "combatLeaveColor", "combatLeaveClass" },
	}
end
CONTEXTS[#CONTEXTS + 1] = {
	label = "talent alert", settings = { talentAlert = true }, show = Tick, control = "alertSize",
	keys = { "talentText", "talentColor", "talentClass" },
}
for _, aid in ipairs({ { "cursor ring", "cursorRing" }, { "cast circle", "castRing" }, { "global cooldown circle", "gcdRing" } }) do
	CONTEXTS[#CONTEXTS + 1] = {
		label = aid[1], settings = { [aid[2]] = true }, show = Tick, control = "cursorOpacity", keys = { "cursorClass", "cursorColor" },
	}
end
for _, mode in ipairs({ "text", "timeFirst", "time", "bar" }) do
	CONTEXTS[#CONTEXTS + 1] = {
		label = "movement alert as " .. mode, settings = { moveAlert = true, moveMode = mode }, show = Tick, control = "moveSize",
		keys = { "moveClass", "moveColor" },
	}
end

local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, context in ipairs(CONTEXTS) do
		local settings = { enabled = true }
		for key, value in pairs(context.settings) do settings[key] = value end
		results[#results + 1] = Effect.Judge({
			module = MODULE, label = context.label .. " under " .. style, boot = Boot, show = context.show,
			profile = { HudStyle = { style = style }, QoL = settings },
			control = context.control, match = Keys(context.keys),
		})
	end
end

-- Expect(label, keys, state) -> a problem unless every key is in state ("acts" or "disabled") in every context whose label
-- starts with label: a row greyed where it would act passes the judge unseen, so each Show on choice is pinned both ways.
local function Expect(problems, label, keys, state)
	for _, result in ipairs(results) do
		if result.label:sub(1, #label) == label then
			for _, key in ipairs(keys) do
				local verdict = result.keys[key]
				local got = verdict and (verdict.shown ~= "shown" and verdict.shown or verdict.acts and "acts" or "dead") or "missing"
				if got ~= state then problems[#problems + 1] = result.label .. ": " .. key .. " is " .. got .. ", not " .. state end
			end
		end
	end
end

local ENTER = { "combatEnterText", "combatEnterColor", "combatEnterClass" }
local LEAVE = { "combatLeaveText", "combatLeaveColor", "combatLeaveClass" }
local problems = Effect.Covered(results, CANDIDATES)
Expect(problems, "combat alert shown on both", ENTER, "acts")
Expect(problems, "combat alert shown on both", LEAVE, "acts")
Expect(problems, "combat alert shown on enter", ENTER, "acts")
Expect(problems, "combat alert shown on enter", LEAVE, "disabled")
Expect(problems, "combat alert shown on leave", ENTER, "disabled")
Expect(problems, "combat alert shown on leave", LEAVE, "acts")
Effect.Print(results)
Effect.Assert(results, problems)
print("qol settings effect ok")
