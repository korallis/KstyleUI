-- test-settings-effect-cooldowns-restyle.lua: on Blizzard's restyled Cooldown Manager viewers every Cooldowns row either acts on the restyled items or, where Blizzard's own layout owns what it sets, hides while its group restyles and shows while the group is mirrored; Fill opacity greys on Blizzard's thin lines whatever orientation is saved, as they never stand upright.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Cooldowns"
local GROUPS = { "essential", "utility", "buffs", "bars" }

-- WIRED: rows the restyle applies to Blizzard's own items, so each must change what a restyled viewer draws.
local WIRED = {
	bars = { "name", "timer", "reverse" },
}

-- HIDDEN: rows whose effect Blizzard's layout or Edit Mode owns on a restyled viewer (the module README gives each
-- row's proof). The tracked buffs' icon size, icons per row and rows (CHIP_ROWS) show on every path: they cap
-- Blizzard's restyled row and size its +N chip.
local COOLDOWN_ROWS = { "size", "spacing", "columns", "rows", "growth", "wrap", "gcd", "desaturate", "usable", "readyGlow", "procGlow" }
local HIDDEN = {
	essential = COOLDOWN_ROWS,
	utility = COOLDOWN_ROWS,
	buffs = { "spacing", "growth", "wrap", "inactive" },
	bars = { "width", "spacing", "count", "growth", "orientation", "icon", "inactive" },
}
local CHIP_ROWS = { "buffs.size", "buffs.columns", "buffs.rows" }

-- The groups each Display choice restyles. The env's auras can turn secret, as on Forever, so Automatic restyles the
-- tracked buff icons and bars and mirrors the cooldowns.
local RESTYLED = {
	reskin = { essential = true, utility = true, buffs = true, bars = true },
	auto = { buffs = true, bars = true },
	mirror = {},
}

-- The bar forms: plain bars at the default height, and thin-line bars tall enough to draw as lines, saved upright:
-- KstyleUI's bars stand upright and keep their fill, while Blizzard's restyled bars stay across and draw the line at
-- full strength. A bar's control is its width on KstyleUI bars and its name size on Blizzard's, which keeps its own
-- width.
local FORMS = {
	{ label = "plain bars", bars = {} },
	{ label = "upright thin-line bars", bars = { line = true, height = 30, orientation = "VERTICAL" } },
}
local BAR_CONTROL = { reskin = "bars.nameSize", auto = "bars.nameSize", mirror = "bars.width" }

-- Game(env) is the Cooldown Manager at login with the tracked buff 3001 and bar 4001 on the player. Blizzard's bar
-- texts start at full alpha and its bars fill forward, as the template gives them; the stub would otherwise tell a
-- value never set from the same value set back.
local function Game(env)
	env.SetCallLog(false)
	C.Game(env)
	env._cdm.auras[3001], env._cdm.auras[4001] = { auraInstanceID = 71 }, { auraInstanceID = 81 }
	for _, item in ipairs(env._viewers.BuffBarCooldownViewer._items) do
		item.Bar.Name:SetAlpha(1)
		item.Bar.Duration:SetAlpha(1)
		item.Bar:SetReverseFill(false)
	end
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
local function Rows(list)
	local rows = {}
	for _, group in ipairs(GROUPS) do
		for _, key in ipairs(list[group] or {}) do rows[#rows + 1] = { key = group .. "." .. key, group = group } end
	end
	return rows
end
local HIDDEN_ROWS, WIRED_ROWS = Rows(HIDDEN), Rows(WIRED)
HIDDEN_ROWS[#HIDDEN_ROWS + 1] = { key = "quietCooldown", group = "essential" }
local judged = { ["bars.fillOpacity"] = "bars" }
for _, row in ipairs(HIDDEN_ROWS) do judged[row.key] = row.group end
for _, row in ipairs(WIRED_ROWS) do judged[row.key] = row.group end

-- Match(path) judges every listed row whose group the path restyles, so a hidden row that shows there is named dead
-- as well as shown, and a wired row must act.
local function Match(path)
	return function(key)
		local group = judged[key]
		return key == "bars.fillOpacity" or (group ~= nil and RESTYLED[path][group] == true)
	end
end

local function States(K)
	local states = {}
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do states[entry.row.key] = Effect.Shown(K, MODULE, entry) end
	return states
end

local function Verdict(result, key)
	local verdict = result.keys[key]
	return verdict and (verdict.shown ~= "shown" and verdict.shown or verdict.acts and "acts" or "dead") or "missing"
end

local results, problems = {}, {}
local function Expect(label, key, got, want)
	if got ~= want then problems[#problems + 1] = label .. ": " .. key .. " is " .. tostring(got) .. ", not " .. want end
end

for _, path in ipairs({ "reskin", "auto", "mirror" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		for _, form in ipairs(FORMS) do
			local result = Effect.Judge({
				module = MODULE, label = form.label .. " on the " .. path .. " path under " .. style, boot = Boot, show = Tick,
				profile = { HudStyle = { style = style }, Cooldowns = { enabled = true, path = path, bars = form.bars } },
				control = BAR_CONTROL[path], match = Match(path),
			})
			results[#results + 1] = result
			local states = States(result.K)
			for _, row in ipairs(HIDDEN_ROWS) do
				Expect(result.label, row.key, states[row.key], RESTYLED[path][row.group] and "hidden" or "shown")
			end
			for _, row in ipairs(WIRED_ROWS) do
				Expect(result.label, row.key, RESTYLED[path][row.group] and Verdict(result, row.key) or states[row.key], RESTYLED[path][row.group] and "acts" or "shown")
			end
			for _, key in ipairs(CHIP_ROWS) do Expect(result.label, key, states[key], "shown") end
			local lines = form.bars.line == true
			Expect(result.label, "bars.fillOpacity", Verdict(result, "bars.fillOpacity"), lines and RESTYLED[path].bars and "disabled" or "acts")
		end
	end
end

Effect.Print(results)
Effect.Assert(results, problems)
print("cooldowns restyle settings effect ok")
