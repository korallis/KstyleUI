-- test-settings-effect-cooldowns.lua: every Cooldowns colour source, custom colour, threshold colour and bar fill or line setting changes what a player sees, live, on KstyleUI icons and on Blizzard's restyled viewers, in both HUD styles; a fresh load draws the same as the live write.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Cooldowns"
local CANDIDATES = { "bars.fillOpacity", "bars.lineColor", "timerSource", "tintSource", "tintColor", "glowSource", "thresholdColor" }
local SPELL_IDS = { EssentialCooldownViewer = 1000, UtilityCooldownViewer = 2000, BuffIconCooldownViewer = 3000, BuffBarCooldownViewer = 4000 }

-- Game(env) is the Cooldown Manager at login: spell 1001 cooling, 1002 ready with one of its two charges spent, and the
-- tracked buff 3001 and bar 4001 on the player, so whatever a context lists acts from the first frame and a write must
-- repaint it in place. Blizzard's own items answer GetSpellID as CooldownViewerItemMixin does.
local function Game(env)
	env.SetCallLog(false)
	C.Game(env)
	local cdm = env._cdm
	cdm.cooldown[1001] = { active = true }
	cdm.charges[1002] = { current = 1, max = 2 }
	cdm.auras[3001], cdm.auras[4001] = { auraInstanceID = 71 }, { auraInstanceID = 81 }
	for name, viewer in pairs(env._viewers) do
		for i, item in ipairs(viewer._items) do
			item.GetSpellID = function() return SPELL_IDS[name] + i end
		end
	end
end

-- Tick(env) steps every OnUpdate through two seconds of 16 ms frames, so fades that ease in after login, such as the
-- clean screen's rest opacity, end where a live write puts them at once; glows keep their own OnUpdate, so this never
-- waits for every OnUpdate to stop.
local function Tick(env)
	for _ = 1, 125 do C.W.Tick(env, 0.016) end
	C.W.FinishGroups(env)
	env.RunTimers()
end

local function Boot(saved)
	local env, K = C.New({ saved = saved, setup = Game })
	if not K.Modules.IsRunning(MODULE) then C.Enable(env, K) end
	env.RunTimers()
	return env, K
end

-- Countdowns(env) -> what the engine draws through each visible cooldown's countdown formatter with 2 and 30 seconds
-- left. The formatter's breakpoints carry the threshold colour, deeper than a frame's line spells out.
local function Countdowns(env)
	local out = {}
	for _, frame in ipairs(env._frames) do
		local set = frame:IsVisible() and frame._state.CountdownFormatter
		local formatter = set and set[1]
		if type(formatter) == "table" and type(formatter.FormatNumber) == "function" then
			out[#out + 1] = "countdown " .. formatter:FormatNumber(2) .. " " .. formatter:FormatNumber(30)
		end
	end
	return out
end

local function Keys(list)
	local wanted = {}
	for _, key in ipairs(list) do wanted[key] = true end
	return function(key) return wanted[key] == true end
end

local function Merge(base, extra)
	local out = {}
	for key, value in pairs(base) do out[key] = value end
	for key, value in pairs(extra or {}) do out[key] = value end
	return out
end

local RULES = { timerColour = "1001, 2001", tint = "1001, 2001", glow = "1002, 2002", threshold = "1001, 2001", activeGlow = "3001" }
local ICON_KEYS = { "timerSource", "timerColor", "tintSource", "tintColor", "glowSource", "glowColor", "thresholdColor" }
local GLOWS = { readyGlow = true }

-- The forms a context puts on screen, each in both HUD styles: icons listed in every colour rule, first with each
-- source on the class colour and then on its custom colour; the tracked buff bars, plain, as thin lines, with Thin-line
-- bars on but too short to become lines, and as cooldown bars split by charge. A bar's control is its width on KstyleUI
-- bars and its name size on Blizzard's, which keeps its own width.
local BAR_CONTROL = { mirror = "bars.width", reskin = "bars.nameSize" }
local FORMS = {
	{ label = "listed icons", settings = { rules = RULES, essential = GLOWS, utility = GLOWS }, control = "essential.timerSize", keys = ICON_KEYS },
	{ label = "listed icons on custom colours", control = "essential.timerSize", keys = ICON_KEYS,
		settings = { rules = RULES, essential = GLOWS, utility = GLOWS, timerSource = "custom", tintSource = "custom", glowSource = "custom" } },
	{ label = "tracked buff bars", settings = {}, control = BAR_CONTROL, keys = { "bars.fillOpacity" } },
	{ label = "thin-line buff bars", settings = { bars = { line = true, height = 30 } }, control = BAR_CONTROL, keys = { "bars.fillOpacity" } },
	{ label = "thin-line bars too short for their text", settings = { bars = { line = true, height = 12 } }, control = BAR_CONTROL, keys = { "bars.fillOpacity" } },
	{ label = "cooldown bars with charge lines", settings = { rules = { cdBars = "1002" }, bars = { hashLines = true } },
		control = BAR_CONTROL, keys = { "bars.lineColor", "bars.fillOpacity" } },
}

local results = {}
for _, path in ipairs({ "mirror", "reskin" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		for _, form in ipairs(FORMS) do
			results[#results + 1] = Effect.Judge({
				module = MODULE, label = form.label .. " on the " .. path .. " path under " .. style, boot = Boot, show = Tick, observe = Countdowns,
				profile = { HudStyle = { style = style }, Cooldowns = Merge({ enabled = true, path = path }, form.settings) },
				control = type(form.control) == "table" and form.control[path] or form.control, match = Keys(form.keys),
			})
		end
	end
end

-- Expect(label, key, state) -> a problem unless key is in state ("acts" or "disabled") in every context whose label starts
-- with label: a row greyed where it would act passes the judge unseen, so the short bars prove Fill opacity stays live.
local function Expect(problems, label, key, state)
	for _, result in ipairs(results) do
		if result.label:sub(1, #label) == label then
			local verdict = result.keys[key]
			local got = verdict and (verdict.shown ~= "shown" and verdict.shown or verdict.acts and "acts" or "dead") or "missing"
			if got ~= state then problems[#problems + 1] = result.label .. ": " .. key .. " is " .. got .. ", not " .. state end
		end
	end
end

local problems = Effect.Covered(results, CANDIDATES)
Expect(problems, "thin-line buff bars", "bars.fillOpacity", "disabled")
Expect(problems, "thin-line bars too short", "bars.fillOpacity", "acts")
Expect(problems, "tracked buff bars", "bars.fillOpacity", "acts")
Effect.Print(results)
Effect.Assert(results, problems)
print("cooldowns settings effect ok")
