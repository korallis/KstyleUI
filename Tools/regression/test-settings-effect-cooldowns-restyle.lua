-- test-settings-effect-cooldowns-restyle.lua: every Cooldowns row that only KstyleUI's own icons and bars read hides while its group restyles Blizzard's viewer, where it would change nothing, and shows while the group is mirrored; Fill opacity greys on Blizzard's thin lines whatever orientation is saved, as they never stand upright.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Cooldowns"
local GROUPS = { "essential", "utility", "buffs", "bars" }

-- The rows each group's KstyleUI icons or bars read and its restyled Blizzard viewer does not: Reskin.lua, NativeBar.lua
-- and Cap.lua read the rest, so the tracked buffs' icon size, icons per row and rows (CHIP_ROWS) show on every path: they
-- cap Blizzard's restyled row and size its +N chip.
local COOLDOWN_ROWS = { "size", "spacing", "columns", "rows", "growth", "wrap", "gcd", "desaturate", "usable", "readyGlow", "procGlow" }
local MIRROR_ONLY = {
	essential = COOLDOWN_ROWS,
	utility = COOLDOWN_ROWS,
	buffs = { "spacing", "growth", "wrap", "inactive" },
	bars = { "width", "spacing", "count", "growth", "orientation", "reverse", "icon", "name", "timer", "inactive" },
}
local CHIP_ROWS = { "buffs.size", "buffs.columns", "buffs.rows" }

-- The groups each Display choice restyles. The env's auras can turn secret, as on Forever, so Automatic restyles the
-- tracked buff icons and bars and mirrors the cooldowns.
local RESTYLED = {
	reskin = { essential = true, utility = true, buffs = true, bars = true },
	auto = { buffs = true, bars = true },
	mirror = {},
}

-- Thin-line bars tall enough to draw as lines, saved upright: KstyleUI's bars stand upright and keep their fill, while
-- Blizzard's restyled bars stay across and draw the line at full strength. A bar's control is its width on KstyleUI
-- bars and its name size on Blizzard's, which keeps its own width.
local UPRIGHT_LINES = { line = true, height = 30, orientation = "VERTICAL" }
local BAR_CONTROL = { reskin = "bars.nameSize", auto = "bars.nameSize", mirror = "bars.width" }

-- Game(env) is the Cooldown Manager at login with the tracked buff 3001 and bar 4001 on the player.
local function Game(env)
	env.SetCallLog(false)
	C.Game(env)
	env._cdm.auras[3001], env._cdm.auras[4001] = { auraInstanceID = 71 }, { auraInstanceID = 81 }
end

local function Boot(saved)
	local env, K = C.New({ saved = saved, setup = Game })
	if not K.Modules.IsRunning(MODULE) then C.Enable(env, K) end
	env.RunTimers()
	return env, K
end

-- Tick(env) steps two seconds of 16 ms frames, so the clean screen's rest fade ends where a live write puts it at once.
local function Tick(env)
	for _ = 1, 125 do C.W.Tick(env, 0.016) end
	C.W.FinishGroups(env)
	env.RunTimers()
end

-- Quieter cooldowns quiets KstyleUI's cooldown icons only, so it follows the cooldown groups as the cooldown rules do.
local ROWS = {}
for _, group in ipairs(GROUPS) do
	for _, key in ipairs(MIRROR_ONLY[group]) do ROWS[#ROWS + 1] = { key = group .. "." .. key, group = group } end
end
ROWS[#ROWS + 1] = { key = "quietCooldown", group = "essential" }
local mirrorOnly = {}
for _, row in ipairs(ROWS) do mirrorOnly[row.key] = row.group end

-- On Blizzard's restyled viewers the judge also writes every mirror-only row that shows, so one that shows there is
-- named dead as well as shown.
local function Match(path)
	return function(key) return key == "bars.fillOpacity" or (path == "reskin" and mirrorOnly[key] ~= nil) end
end

local function States(K)
	local states = {}
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do states[entry.row.key] = Effect.Shown(K, MODULE, entry) end
	return states
end

local results, problems = {}, {}
local function Expect(label, key, got, want)
	if got ~= want then problems[#problems + 1] = label .. ": " .. key .. " is " .. tostring(got) .. ", not " .. want end
end

for _, path in ipairs({ "reskin", "auto", "mirror" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		local result = Effect.Judge({
			module = MODULE, label = "upright thin-line bars on the " .. path .. " path under " .. style, boot = Boot, show = Tick,
			profile = { HudStyle = { style = style }, Cooldowns = { enabled = true, path = path, bars = UPRIGHT_LINES } },
			control = BAR_CONTROL[path], match = Match(path),
		})
		results[#results + 1] = result
		local states = States(result.K)
		for _, row in ipairs(ROWS) do
			Expect(result.label, row.key, states[row.key], RESTYLED[path][row.group] and "hidden" or "shown")
		end
		for _, key in ipairs(CHIP_ROWS) do Expect(result.label, key, states[key], "shown") end
		local fill = result.keys["bars.fillOpacity"]
		local got = fill and (fill.shown ~= "shown" and fill.shown or fill.acts and "acts" or "dead") or "missing"
		Expect(result.label, "bars.fillOpacity", got, RESTYLED[path].bars and "disabled" or "acts")
	end
end

Effect.Print(results)
Effect.Assert(results, problems)
print("cooldowns restyle settings effect ok")
