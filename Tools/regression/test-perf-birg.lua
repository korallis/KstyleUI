-- test-perf-birg.lua: with Birg's bundle on, the player's power event into the crest's power gauge, the cooldown event into the utility row in its tray and the health event into the player's line readout allocate nothing on addon lines (measured in the Birg reference, where each piece is drawn, with a control that the event reached it); and once idle the Birg HUD runs as many OnUpdate scripts as DPS's.
rawset(_G, "RENDER_SCENE_LIB", true)
local Measure = dofile("Tools/regression/measure.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")
local Suite = dofile("Tools/regression/suite_env.lua")

local CALLS = 200
local problems, measured = {}, 0

local function Check(name, env, event, ...)
	local args = { ... }
	local r = Measure.Run(function() env.FireEvent(event, unpack(args)) end, { calls = CALLS, rounds = 2 })
	if r.addonKb > 0 then
		local sites = {}
		for i = 1, math.min(#r.sites, 6) do sites[i] = string.format("%s (%.0f bytes)", r.sites[i].where, r.sites[i].bytes) end
		problems[#problems + 1] = string.format("%s: %s allocates %.0f bytes per event on addon lines: %s", name, event, r.addonKb * 1024, table.concat(sites, ", "))
	end
	measured = measured + 1
end

Reference.SCREEN = { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" }
Reference.Build({ layout = "Birg", inspect = function(_, envOf)
	-- The crest's power gauge: the shown status bar the readout's file made follows UnitPower on the event.
	local bars = envOf("actionbars")
	assert(bars.KstyleUI.Setup.Bundle.Applied() == "Birg", "the reference wears Birg's bundle")
	local gauge
	for _, frame in ipairs(bars._frames) do
		if frame._type == "StatusBar" and frame:IsVisible() then
			assert(not gauge, "one status bar shows in the action bars: the crest's power gauge")
			gauge = frame
		end
	end
	assert(gauge, "the crest's power gauge is drawn")
	local token = select(2, bars.UnitPowerType("player"))
	assert(type(token) == "string", "the fixture's player has a power token")
	local unitPower = bars.UnitPower
	bars.UnitPower = function() return 37 end
	bars.FireEvent("UNIT_POWER_FREQUENT", "player", token)
	assert(gauge:GetValue() == 37, "the power event reaches the gauge, got " .. tostring(gauge:GetValue()))
	bars.UnitPower = unitPower
	Check("the crest's power gauge", bars, "UNIT_POWER_FREQUENT", "player", token)

	-- The utility row in its tray: the cooldown event reads each icon's cooldown again.
	local cooldowns = envOf("cooldowns")
	local read, GetSpellCooldown = 0, cooldowns.C_Spell.GetSpellCooldown
	cooldowns.C_Spell.GetSpellCooldown = function(...)
		read = read + 1
		return GetSpellCooldown(...)
	end
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	cooldowns.C_Spell.GetSpellCooldown = GetSpellCooldown
	assert(read > 0, "the cooldown event reaches the tray's icons")
	Check("the tray's utility row", cooldowns, "SPELL_UPDATE_COOLDOWN")

	-- The player's line readout: the health event runs the line form's health.
	local units = envOf("unitframes")
	local Line = units._addons.KstyleUI_UnitFrames.Line
	local health, ran = Line.Health, 0
	Line.Health = function(...)
		ran = ran + 1
		return health(...)
	end
	units.FireEvent("UNIT_HEALTH", "player")
	Line.Health = health
	assert(ran > 0, "the health event reaches the player's line readout")
	Check("the player's line readout", units, "UNIT_HEALTH", "player")
end })
collectgarbage("collect")

assert(#problems == 0, table.concat(problems, "\n"))
assert(measured == 3, "three paths are measured, got " .. measured)

-- Idle: after the per-frame scripts settle, Birg runs as many OnUpdate scripts as DPS.
local SETTLE = 600
local function Idle(layout)
	local env, K = Suite.New(nil, 1920, 1080, function(e)
		e.SetQuiet(true)
		e.SetCallLog(false)
	end)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
	local running
	for _ = 1, SETTLE do
		env._now = env._now + 1 / 60
		env.RunTimers()
		running = 0
		for _, frame in ipairs(env._frames) do
			local update = frame._scripts.OnUpdate
			if update and frame:IsVisible() then
				running = running + 1
				update(frame, 1 / 60)
			end
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, layout .. ": the addon raised " .. tostring(env._errors[1]))
	return running
end
local birg, dps = Idle("Birg"), Idle("DPS")
assert(birg == dps, string.format("idle, Birg runs %d OnUpdate scripts, DPS %d", birg, dps))

print(string.format("perf Birg ok: %d event paths allocate nothing; %d OnUpdate scripts idle, as DPS", measured, birg))
