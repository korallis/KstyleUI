-- test-perf-birg.lua: with Birg's bundle on, the player's power event into the crest's power gauge, the cooldown event into the utility row in its tray (a tray spell cooling, and ending and starting again, its own icon leaving and coming back) and the health event into the player's line readout allocate nothing on addon lines (measured in the Birg reference, where each piece is drawn, with a control that the event redrew it: the gauge's value, the tray icon drawn and gone by its own visibility, the readout's text following a changed health). test-perf-birg-idle.lua counts the idle OnUpdate scripts.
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

-- An object's effective alpha, its own times each parent's up to one that ignores its parent's, each read through
-- env.Look: an alpha the addon set from a secret (a readout's UnitHealthPercent curve) is a secret the stub's
-- GetEffectiveAlpha cannot multiply.
local function Alpha(env, object)
	local alpha = 1
	while object do
		alpha = alpha * env.Look(object:GetAlpha())
		if object:IsIgnoringParentAlpha() then break end
		object = object._parent
	end
	return alpha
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
	-- Whether the icon is drawn, read from the frames alone and not the row's flags (onCooldown, ruleHidden): the icon and
	-- its art shown up to the screen, at an effective alpha above 0. The tray hides a ready spell by its alpha (Row:Visible).
	local function Drawn()
		for _, object in ipairs({ icon, icon.icon }) do
			if not (object:IsVisible() and Alpha(cooldowns, object) > 0) then return false end
		end
		return true
	end
	assert(Drawn(), "the tray draws the cooling spell's icon")
	ready = true
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(not Drawn(), "the tray spell ready, its icon leaves the tray")
	ready = false
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(Drawn(), "the tray spell cooling again, its icon comes back")
	-- Measured with the spell cooling, and with it ending and starting again on alternate events.
	reads = 0
	local r = Check("the tray's utility row", cooldowns, "SPELL_UPDATE_COOLDOWN")
	assert(reads >= r.calls * r.rounds and Drawn(), string.format("every measured event reads the tray spell's cooldown, %d reads in %d events", reads, r.calls * r.rounds))
	reads = 0
	r = Report("the tray's utility row, a spell ending and starting", "SPELL_UPDATE_COOLDOWN", Measure.Run(function()
		ready = not ready
		cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	end, { calls = CALLS, rounds = 2 }))
	assert(reads >= r.calls * r.rounds, string.format("every measured event reads the tray spell's cooldown, %d reads in %d events", reads, r.calls * r.rounds))
	ready = false
	cooldowns.FireEvent("SPELL_UPDATE_COOLDOWN")
	cooldowns.C_Spell.GetSpellCooldown = GetSpellCooldown
	assert(Drawn(), "the tray spell's icon is back after the measure")

	-- The player's line readout: the health event redraws it. The player's health changes, and the readout must draw the
	-- new whole percent (Format.Hurt) at an alpha above 0, then the old one when it changes back, so a path that enters
	-- the line's health and leaves the readout stale fails here, before it is measured.
	local units = envOf("unitframes")
	local view = units._addons.KstyleUI_UnitFrames.Frames.Get("player").views[1]
	assert(view.form == "line", "the player's frame is a line frame")
	local readout, player = assert(view.lineReadout, "the player's line frame has its readout"), units._units.player
	local function Reads()
		local stored = readout._lastText
		if not stored then return "(no text)" end
		local args = {}
		for i = 1, stored.n do args[i] = units.Look(stored[i]) end
		local text = stored == readout._state.FormattedText and string.format(unpack(args, 1, stored.n)) or tostring(args[1])
		return readout:IsVisible() and Alpha(units, readout) > 0 and text or "(not drawn: " .. text .. ")"
	end
	local health = player.health
	for _, value in ipairs({ math.floor(player.healthMax / 2), health }) do
		player.health = value
		units.FireEvent("UNIT_HEALTH", "player")
		local want = string.format("%.0f", value / player.healthMax * 100)
		assert(Reads() == want, "the health event redraws the player's line readout: health " .. value .. " reads " .. want .. ", got " .. Reads())
	end
	Check("the player's line readout", units, "UNIT_HEALTH", "player")
	assert(Reads() == string.format("%.0f", health / player.healthMax * 100), "the readout still reads the player's health after the measure, got " .. Reads())
end })
collectgarbage("collect")

assert(#problems == 0, table.concat(problems, "\n"))
assert(measured == 4, "four paths are measured, got " .. measured)

print(string.format("perf Birg ok: %d event paths allocate nothing", measured))
