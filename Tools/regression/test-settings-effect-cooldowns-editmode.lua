-- test-settings-effect-cooldowns-editmode.lua: with Blizzard's essential and utility rows restyled, every Cooldowns row that Setup's Edit Mode writer reads to place them (Attach cooldowns to the HUD, Icon size, Spacing, the utility Icons per row) shows and moves them live, in the active KstyleUI Edit Mode layout, to the place a reload and an Apply give them, under both HUD styles; written in combat it waits for combat to end. The grid rows the writer never reads stay hidden there and move nothing, live, on a reload or on an Apply; on KstyleUI icons Blizzard's rows keep their default places.
local C = dofile("Tools/regression/cooldowns_env.lua")
local CoreEnv = dofile("Tools/regression/widget_env.lua").CoreEnv
local F = dofile("Tools/regression/editmode_fake.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Cooldowns"
local problems, checks = {}, 0

-- PLACED: each row Core/Setup/EditMode.lua reads for Blizzard's rows (Box and RowFit, through Layouts.Place and
-- Layouts.CooldownGrid), with a value that moves them under both HUD styles. Icon size below the writer's smallest
-- step and a wide utility row draw as the default does, so these values sit where each row acts.
local PLACED = {
	{ key = "attached", value = false },
	{ key = "essential.size", value = 64 },
	{ key = "essential.spacing", value = 0 },
	{ key = "utility.size", value = 16 },
	{ key = "utility.spacing", value = 0 },
	{ key = "utility.columns", value = 1 },
}
-- UNREAD: the grid rows the writer never reads (it always lays Blizzard's rows across and to the right, and fits
-- their lines to the tracked spells), at each end of their range.
local UNREAD = {
	{ key = "essential.columns", value = 1 }, { key = "essential.columns", value = 12 },
	{ key = "essential.rows", value = 1 }, { key = "essential.rows", value = 4 },
	{ key = "utility.rows", value = 1 }, { key = "utility.rows", value = 4 },
	{ key = "essential.growth", value = "LEFT" }, { key = "essential.wrap", value = "down" },
	{ key = "utility.growth", value = "LEFT" }, { key = "utility.wrap", value = "down" },
}

local function Expect(label, what, got, want)
	checks = checks + 1
	if got ~= want then problems[#problems + 1] = label .. ": " .. what .. "\n    got  " .. got .. "\n    want " .. want end
end

local function Differ(label, what, got, other)
	checks = checks + 1
	if got == other then problems[#problems + 1] = label .. ": " .. what .. ", both " .. got end
end

local function Boot(state, saved)
	local env, K, ns = C.New({ saved = saved, setup = function(env)
		C.Viewers(env)
		F.Install(env, state)
	end })
	env.RunTimers()
	return env, K, ns
end

-- Rows(state) -> where the active KstyleUI layout puts Blizzard's essential and utility viewers, the anchor and the
-- Edit Mode settings Blizzard lays them out from.
local function Rows(state)
	local layout = F.Named(state, "KstyleUI DPS")
	local out = {}
	for _, index in ipairs({ F.ESSENTIAL, F.UTILITY }) do
		local entry = F.Find(layout, F.VIEWER, index)
		local a, settings = entry.anchorInfo, {}
		for _, info in ipairs(entry.settings) do settings[#settings + 1] = info.setting .. "=" .. tostring(info.value) end
		table.sort(settings)
		out[#out + 1] = string.format("%d %s %.1f %.1f default=%s [%s]", index, a.point, a.offsetX, a.offsetY, tostring(entry.isInDefaultPosition), table.concat(settings, " "))
	end
	return table.concat(out, " | ")
end

local function Shown(K, key)
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do
		if entry.row.key == key then return Effect.Shown(K, MODULE, entry) end
	end
	return "missing"
end

-- Saved(K, key) -> the row's value now, to write back.
local function Saved(K, key)
	local value = K.Store.Module(MODULE)
	for part in key:gmatch("[^.]+") do value = value[part] end
	return value
end

local function Apply(env, K)
	assert(K.Setup.Apply({ layout = "DPS", modules = { [MODULE] = true } }), "Apply takes the DPS layout")
	env.RunTimers()
end

local function Write(env, K, key, value)
	K.Options.Write(MODULE, key, value)
	env.RunTimers()
end

local function Applied(style, path)
	local state = { saved = {}, active = 1 }
	local env, K, ns = Boot(state, Effect.FreshSaved({ HudStyle = { style = style }, Cooldowns = { enabled = true, path = path } }))
	Apply(env, K)
	return state, env, K, ns
end

-- Reload(state, env, K) -> Blizzard's rows after a reload: the same Edit Mode layouts and the saved profile.
local function Reload(label, state, env, K)
	local edit = CoreEnv.DeepCopy(state)
	local env2 = Boot(edit, Effect.Saved(env, K))
	Expect(label, "reload errors", tostring(#env2._errors) .. " " .. tostring(env2._errors[1]), "0 nil")
	return Rows(edit)
end

for _, style in ipairs({ "medallions", "frames" }) do
	for _, row in ipairs(PLACED) do
		local key, value = row.key, row.value
		local label = style .. ", " .. key .. " = " .. tostring(value)
		local state, env, K, ns = Applied(style, "reskin")
		Expect(label, "the essential row's path", tostring(ns.Path.Get("essential")), "reskin")
		Expect(label, "the row on Blizzard's restyled rows", Shown(K, key), "shown")
		local restore = Saved(K, key)
		local on, saves = Rows(state), state.saves
		Write(env, K, key, value)
		local off = Rows(state)
		Differ(label, "Blizzard's rows move live", off, on)
		Expect(label, "one save of the layout", tostring(state.saves - saves), "1")
		Expect(label, "the layout it saved is active", tostring(state.activated), tostring(state.active))
		Expect(label, "Blizzard's rows after a reload", Reload(label, state, env, K), off)
		Apply(env, K)
		Expect(label, "Blizzard's rows after an Apply", Rows(state), off)
		Write(env, K, key, restore)
		Expect(label, "Blizzard's rows with the row back at " .. tostring(restore), Rows(state), on)
		saves = state.saves
		env.SetCombat(true)
		Write(env, K, key, value)
		Expect(label, "Blizzard's rows while the row is written in combat", Rows(state), on)
		Expect(label, "saves in combat", tostring(state.saves - saves), "0")
		env.SetCombat(false)
		env.RunTimers()
		Expect(label, "Blizzard's rows once combat ends", Rows(state), off)
		Expect(label, "errors", tostring(#env._errors) .. " " .. tostring(env._errors[1]), "0 nil")
	end

	for _, row in ipairs(UNREAD) do
		local label = style .. ", " .. row.key .. " = " .. tostring(row.value)
		local state, env, K = Applied(style, "reskin")
		Expect(label, "the row on Blizzard's restyled rows", Shown(K, row.key), "hidden")
		local on = Rows(state)
		Write(env, K, row.key, row.value)
		Expect(label, "Blizzard's rows live", Rows(state), on)
		Expect(label, "Blizzard's rows after a reload", Reload(label, state, env, K), on)
		Apply(env, K)
		Expect(label, "Blizzard's rows after an Apply", Rows(state), on)
		Expect(label, "errors", tostring(#env._errors) .. " " .. tostring(env._errors[1]), "0 nil")
	end

	-- KstyleUI's own rows draw the cooldowns on the mirror path (test-hud-attached.lua): Blizzard's rows keep their
	-- default places there, which the restyle path above shows each write would otherwise move.
	for _, row in ipairs(PLACED) do
		local label = style .. ", mirror, " .. row.key .. " = " .. tostring(row.value)
		local state, env, K = Applied(style, "mirror")
		local on = Rows(state)
		Write(env, K, row.key, row.value)
		Expect(label, "Blizzard's rows", Rows(state), on)
		Expect(label, "errors", tostring(#env._errors) .. " " .. tostring(env._errors[1]), "0 nil")
	end
end

Effect.Assert({}, problems)
print("cooldowns Edit Mode rows settings effect ok: " .. checks .. " checks passed")
