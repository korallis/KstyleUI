-- test-perf-birg.lua: with Birg's bundle on, the player's power event into the crest's power gauge, the cooldown event into the utility row in its tray (a tray spell cooling, and ending and starting again, its own icon leaving and coming back) and the health event into the player's line readout allocate nothing on addon lines (measured in the Birg reference, where each piece is drawn, with a control that the event reached it). test-perf-birg-idle.lua counts the idle OnUpdate scripts.
rawset(_G, "RENDER_SCENE_LIB", true)
local Measure = dofile("Tools/regression/measure.lua")
local Reference = dofile("Tools/render/scenes/_reference.lua")

local CALLS = 200
local problems, measured = {}, 0

local function Report(name, event, r)
	if r.addonKb > 0 then
		local sites = {}
		for i = 1, math.min(#r.sites, 6) do sites[i] = string.format("%s (%.0f bytes)", r.sites[i].where, r.sites[i].bytes) end
		problems[#problems + 1] = string.format("%s: %s allocates %.0f bytes per event on addon lines: %s", name, event, r.addonKb * 1024, table.concat(sites, ", "))
	end
	measured = measured + 1
	return r
end

local function Check(name, env, event, ...)
	local args = { ... }
	return Report(name, event, Measure.Run(function() env.FireEvent(event, unpack(args)) end, { calls = CALLS, rounds = 2 }))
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

	-- The utility row in its tray: a tray spell's cooldown ending and starting again turns its own icon off and on, and
	-- the measured events each go through that icon (they read its spell's cooldown), ending and starting it in turn.
	local cooldowns = envOf("cooldowns")
	local row = assert(cooldowns._addons.KstyleUI_Cooldowns.Mirror.Row("utility"), "the utility row is mirrored")
	local icon
	for i = 1, row.count do
		local candidate = row.icons[i]
		if not icon and candidate.entry and type(candidate.entry.spell) == "number" and candidate.onCooldown and not candidate.ruleHidden then icon = candidate end
	end
	assert(icon, "the tray shows a cooling spell")
	local spell, GetSpellCooldown = icon.entry.spell, cooldowns.C_Spell.GetSpellCooldown
	local ready, reads = false, 0
	local READY = { startTime = 0, duration = 0, isEnabled = true, isActive = false, isOnGCD = false, modRate = 1 }
	cooldowns.C_Spell.GetSpellCooldown = function(id, ...)
		if id == spell then
			reads = reads + 1
			if ready then return READY end
		end
		return GetSpellCooldown(id, ...)
	end
	local function Shown() return icon.onCooldown == true and not icon.ruleHidden and icon:GetAlpha() > 0 end
	ready = true
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not Shown(), "the tray spell ready, its icon leaves the tray")
	ready = false
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(Shown(), "the tray spell cooling again, its icon comes back")
	-- Measured with the spell cooling, and with it ending and starting again on alternate events.
	reads = 0
	local r = Check("the tray's utility row", cooldowns, "SPELL_UPDATE_COOLDOWN")
	assert(reads >= r.calls * r.rounds and Shown(), string.format("every measured event reads the tray spell's cooldown, %d reads in %d events", reads, r.calls * r.rounds))
	reads = 0
	r = Report("the tray's utility row, a spell ending and starting", "SPELL_UPDATE_COOLDOWN", Measure.Run(function()
		ready = not ready
		cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	end, { calls = CALLS, rounds = 2 }))
	assert(reads >= r.calls * r.rounds, string.format("every measured event reads the tray spell's cooldown, %d reads in %d events", reads, r.calls * r.rounds))
	ready = false
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	cooldowns.C_Spell.GetSpellCooldown = GetSpellCooldown
	assert(Shown(), "the tray spell's icon is back after the measure")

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
assert(measured == 4, "four paths are measured, got " .. measured)

print(string.format("perf Birg ok: %d event paths allocate nothing", measured))
