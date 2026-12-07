-- test-settings-effect-cooldowns-attached.lua: with Blizzard's essential and utility rows restyled, Attach cooldowns to the HUD moves them live, in the active KstyleUI Edit Mode layout, to the place a reload and an Apply give them, under both HUD styles; written in combat it waits for combat to end; on KstyleUI icons Blizzard's rows keep their default places.
local C = dofile("Tools/regression/cooldowns_env.lua")
local CoreEnv = dofile("Tools/regression/widget_env.lua").CoreEnv
local F = dofile("Tools/regression/editmode_fake.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Cooldowns"
local problems, checks = {}, 0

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

local function Apply(env, K)
	assert(K.Setup.Apply({ layout = "DPS", modules = { [MODULE] = true } }), "Apply takes the DPS layout")
	env.RunTimers()
end

local function Write(env, K, value)
	K.Options.Write(MODULE, "attached", value)
	env.RunTimers()
end

for _, style in ipairs({ "medallions", "frames" }) do
	for _, path in ipairs({ "reskin", "mirror" }) do
		local label = style .. ", " .. path
		local state = { saved = {}, active = 1 }
		local env, K, ns = Boot(state, Effect.FreshSaved({ HudStyle = { style = style }, Cooldowns = { enabled = true, path = path } }))
		Apply(env, K)
		Expect(label, "the essential row's path", tostring(ns.Path.Get("essential")), path)
		local on, saves = Rows(state), state.saves
		Write(env, K, false)
		local off = Rows(state)
		if path == "mirror" then
			-- KstyleUI's own rows draw the cooldowns here (test-hud-attached.lua); Blizzard's rows keep their default
			-- places, which the restyle path below shows the write would otherwise move.
			Expect(label, "Blizzard's rows with Attach off", off, on)
		else
			Differ(label, "Blizzard's rows move with Attach off", off, on)
			Expect(label, "one save of the layout", tostring(state.saves - saves), "1")
			Expect(label, "the layout it saved is active", tostring(state.activated), tostring(state.active))
			local edit = CoreEnv.DeepCopy(state)
			local env2, K2 = Boot(edit, Effect.Saved(env, K))
			Expect(label, "a reload with Attach off saved", tostring(K2.Store.Module(MODULE).attached), "false")
			Expect(label, "Blizzard's rows after a reload", Rows(edit), off)
			Expect(label, "reload errors", tostring(#env2._errors), "0")
			Apply(env, K)
			Expect(label, "Blizzard's rows after an Apply", Rows(state), off)
			Write(env, K, true)
			Expect(label, "Blizzard's rows with Attach on again", Rows(state), on)
			saves = state.saves
			env.SetCombat(true)
			Write(env, K, false)
			Expect(label, "Blizzard's rows while Attach is turned off in combat", Rows(state), on)
			Expect(label, "saves in combat", tostring(state.saves - saves), "0")
			env.SetCombat(false)
			env.RunTimers()
			Expect(label, "Blizzard's rows once combat ends", Rows(state), off)
		end
		Expect(label, "errors", tostring(#env._errors) .. " " .. tostring(env._errors[1]), "0 nil")
	end
end

Effect.Assert({}, problems)
print("cooldowns attached settings effect ok: " .. checks .. " checks passed")
