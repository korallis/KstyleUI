-- test-actionbars-crest-hidden.lua: a built crest that hides (bars 1 and 2 off, Show the crest off, the Frames style, or its split Crest element and combat gate) handles no PLAYER_TARGET_CHANGED, target UNIT_HEALTH or UNIT_AURA of its own, the Frames row keeps exactly what it needs, and showing the crest again brings its listeners back with what they drive (the target lock's claws, the kill window's burn, the target medals' refresh, the expiring ember's flicker and a pop-off's target check), also when it hides while auras are secret.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")
local FX = dofile("Tools/regression/effects_env.lua")

-- Source: the owner's report that a hidden crest kept its target lock, rings and medals listening, so a crest no one
-- could see still handled every target change, target health change and aura change.
local EVENTS = { PLAYER_TARGET_CHANGED = true, UNIT_HEALTH = true, UNIT_AURA = true }

-- A level 60 arms warrior: Execute gives the kill window, Rend and Thunder Clap put target auras on the crest.
local WARRIOR = { 6673, 20662, 772, 6343, 2687, 12294, 7384, 78, 100, 1715, 355, 1160, 7386, 12292, 1719, 871, 20230, 18499 }
-- A level 60 discipline priest: Power Infusion gives the pop-off that watches the target and focus.
local PRIEST = { 10060, 14751, 1243, 17, 139, 589, 588, 8092, 2061, 2060 }

local function CrestFile(owner)
	return owner:find("^ActionBars%.Slab") ~= nil or owner:find("^ActionBars%.Travel") ~= nil or owner == "SlabEffects"
end

local function Start(class, known, opts)
	local heard = {}
	local saved = { version = 49, profiles = { Default = { HudStyle = { style = opts.style or "medallions" }, ActionBars = { crest = opts.crest ~= false } } } }
	local env, K, ns = AB.New({ class = class, width = 2560, height = 1440, saved = saved, setup = function(e)
		FX.Install(e)
		e._known = {}
		for _, id in ipairs(known) do e._known[id] = true end
		e.C_SpellBook = e.C_SpellBook or {}
		e.C_SpellBook.IsSpellKnown = function(id) return e._known[id] == true end
		e.C_Secrets = { ShouldAurasBeSecret = function() return e._aurasSecret == true end }
		e.C_Spell.IsSpellUsable = function() return false, false end
		e.C_Spell.GetSpellCooldown = function() return { isActive = false, isOnGCD = false } end
		e.C_Spell.GetSpellCooldownDuration = function() return { start = 0, finish = 0 } end
		e.C_Spell.GetSpellTexture = function(id) return 100000 + id end
		e.UnitCanAttack = function() return e._target == true end
		e.UnitIsDead = function() return false end
		e.UnitIsDeadOrGhost = function() return false end
		e._same = {}
		e.UnitIsUnit = function(a, b) return a == b or e._same[a .. "=" .. b] or e._same[b .. "=" .. a] or false end
		e._now, e._auraData = 0, {}
		e.GetTime = function() return e._now end
		e.C_UnitAuras = { GetUnitAuraBySpellID = function(unit, id) return e._auraData[unit .. id] end }
		e._slotGroups = true
		Slots.Install(e)
		e.AuraContainerSortMethod, e.AuraContainerSortDirection = { Default = 0, AuraInstanceIDOnly = 8 }, { Normal = 0, Reverse = 1 }
	end, beforeAddon = function(e, core)
		-- Each handler counts its own calls, so a listener left registered on a hidden crest shows up when it runs.
		local Events = core.Events
		local function Counted(owner, event, fn)
			if not (EVENTS[event] and CrestFile(owner)) then return fn end
			return function(...)
				heard[owner .. " " .. event] = true
				return fn(...)
			end
		end
		local register, registerUnit = Events.Register, Events.RegisterUnit
		Events.Register = function(owner, event, fn) return register(owner, event, Counted(owner, event, fn)) end
		Events.RegisterUnit = function(owner, event, fn, ...) return registerUnit(owner, event, Counted(owner, event, fn), ...) end
	end })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.FireEvent("PLAYER_ENTERING_WORLD", true, false)
	env.RunTimers()
	return env, K, ns, heard
end

-- A hostile target comes and goes, its health changes, and auras change on it and on the player.
local function Heard(env, heard)
	for key in pairs(heard) do heard[key] = nil end
	env.SetTarget(true)
	env.FireEvent("UNIT_HEALTH", "target")
	env.FireEvent("UNIT_AURA", "target")
	env.FireEvent("UNIT_AURA", "player")
	env.SetTarget(false)
	env.RunTimers()
	local list = {}
	for key in pairs(heard) do list[#list + 1] = key end
	table.sort(list)
	return list
end

local function Same(a, b)
	return table.concat(a, ", ") == table.concat(b, ", ")
end

local function Has(list, key)
	for _, each in ipairs(list) do
		if each == key then return true end
	end
	return false
end

local function Crest(ns, key)
	for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
		if p.spec.key == key and p:IsVisible() then return p end
	end
end

local function Alpha(env, region)
	local a = region:GetAlpha()
	return env.issecretvalue(a) and env.Reveal(a) or a
end

-- One effect from each listener the shown crest keeps, driven through the event it listens for.
local EFFECTS = {
	WARRIOR = function(env, ns, where)
		env.SetTarget(false)
		env.RunTimers()
		env.SetTarget(true)
		local lock = ns.SlabTarget.lock
		assert(lock:IsVisible() and lock.claws[1].play:IsPlaying(), where .. ": a new hostile target closes the claws")
		local kill = assert(Crest(ns, "crestKill"), where .. ": the kill window shows")
		env._health = 0.1
		env.FireEvent("UNIT_HEALTH", "target")
		assert(Alpha(env, kill) == 1, where .. ": a target under 20% health burns the kill window")
		env._health = 1
		env.FireEvent("UNIT_HEALTH", "target")
		assert(Alpha(env, kill) == 0, where .. ": and it goes dark again above the line")
		local refreshed, counted = 0, {}
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
			for _, lit in ipairs(p.lits or {}) do
				local c = lit.container
				if c and c.on and c._unit == "target" and not counted[c] then
					counted[c] = c.UpdateAllAuras
					c.UpdateAllAuras = function(...) refreshed = refreshed + 1 return counted[c](...) end
				end
			end
		end
		env.SetTarget(false)
		for c, update in pairs(counted) do c.UpdateAllAuras = update end
		assert(refreshed > 0, where .. ": a target change refreshes the target medals")
		local shout = assert(Crest(ns, "crestShout"), where .. ": Battle Shout's medal shows")
		local watched
		for _, e in ipairs(ns.SlabRings.state.watched) do
			if e.piece == shout and e.flicker then watched = e end
		end
		assert(watched, where .. ": Battle Shout's medal has an expiring ember")
		env._now = 100
		env._auraData["player6673"] = { auraInstanceID = 1, expirationTime = 110, duration = 120, sourceUnit = "player" }
		env.FireEvent("UNIT_AURA", "player")
		assert(watched.flicker:IsPlaying(), where .. ": Battle Shout with 10 s of 120 left flickers its medal")
		env._auraData["player6673"] = nil
		env.FireEvent("UNIT_AURA", "player")
		env.RunTimers()
	end,
	PRIEST = function(env, ns, where)
		local infusion = assert(Crest(ns, "crestPopoffs"), where .. ": Power Infusion's pop-off shows")
		local target
		for _, lit in ipairs(infusion.lits) do
			if lit.container._unit == "target" then target = lit end
		end
		assert(target, where .. ": the pop-off has a slot for the target")
		env.SetTarget(true)
		Slots.Set(env, "target", { { id = 10060, start = env._now, duration = 15, mine = true } })
		assert(target:IsShown() and target:IsVisible(), where .. ": the priest's Power Infusion on a target who is someone else draws")
		env._same["target=player"] = true
		env.FireEvent("PLAYER_TARGET_CHANGED")
		assert(target:IsShown() and not target:IsVisible(), where .. ": a new target who is the priest draws it only once")
		env._same["target=player"] = nil
		Slots.Set(env, "target", nil)
		env.SetTarget(false)
		env.RunTimers()
	end,
}

local function Bars(env, K, on)
	K.Options.Write("ActionBars", "bar1.enabled", on)
	K.Options.Write("ActionBars", "bar2.enabled", on)
	env.RunTimers()
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
end

local CREST = "actionbars.crest"

-- Bar 2 off splits the crest onto its own Crest element, whose Shown setting hides it: Never at once, Out of combat
-- only through the secure gate once combat starts.
local function Element(env, K, ns, heard, class, effects)
	local Slab = ns.Slab
	K.Options.Write("ActionBars", "bar2.enabled", false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and Slab.hub:GetParent() == Slab.crest, class .. ": bar 2 off splits the crest onto its element and keeps it shown")
	local split = Heard(env, heard)
	local lock, kill, opening = ns.SlabTarget.lock, Crest(ns, "crestKill"), Crest(ns, "crestOpening")
	assert(class ~= "WARRIOR" or kill and opening, class .. ": the split crest shows the kill window and the opening medal")
	assert(K.Layout.Set(CREST, "shown", "never"))
	env.RunTimers()
	assert(not Slab.hub:IsVisible(), class .. ": Shown never on the Crest element hides the split crest")
	local hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": with its Crest element Shown never the crest still handles " .. table.concat(hidden, ", "))
	local size = K.Store.Module("ActionBars").bar1.size
	K.Options.Write("ActionBars", "bar1.size", size + 4)
	env.RunTimers()
	hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": bar 1 resized while its Crest element is Shown never, the crest still handles " .. table.concat(hidden, ", "))
	K.Options.Write("ActionBars", "bar1.size", size)
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "always"))
	env.RunTimers()
	assert(Slab.hub:IsVisible() and Same(Heard(env, heard), split), class .. ": Shown always brings the crest back with the same listeners")
	-- Shown only with a target: a hostile target at 10% health, on which Execute is usable, brings the crest in, and the
	-- crest reads the target change it was too hidden to hear.
	assert(K.Layout.Set(CREST, "shown", "target"))
	env.RunTimers()
	assert(not Slab.hub:IsVisible() and Slab.Resting() and not lock.hostile, class .. ": with no target a crest shown only with a target hides, resting, its target lock reading no hostile target")
	local usable = env.C_Spell.IsSpellUsable
	env.C_Spell.IsSpellUsable = function(id) return id == 20662 and env._target == true, false end
	env._health = 0.1
	env.SetTarget(true)
	assert(Slab.hub:IsVisible() and not Slab.Resting(), class .. ": a hostile target brings the crest in, awake")
	assert(lock.hostile == true and lock.claws[1].play:IsPlaying(), class .. ": the claws close on the target that brought the crest in")
	assert(not kill or Alpha(env, kill) == 1, class .. ": the kill window burns for the target's 10% health")
	assert(not opening or opening.lit:IsShown(), class .. ": Execute's medal lights for the target that brought the crest in")
	env.C_Spell.IsSpellUsable = usable
	env._health = 1
	env.SetTarget(false)
	env.RunTimers()
	assert(not Slab.hub:IsVisible(), class .. ": clearing the target hides the crest again")
	assert(K.Layout.Set(CREST, "shown", "always"))
	env.RunTimers()
	if effects then effects(env, ns, class .. " with its Crest element Shown always again") end
	assert(K.Layout.Set(CREST, "shown", "noCombat"))
	env.RunTimers()
	env.SetCombat(true)
	env.RunTimers()
	assert(not Slab.hub:IsVisible(), class .. ": in combat the secure gate hides a crest shown only out of combat")
	hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": hidden by the gate in combat the crest still handles " .. table.concat(hidden, ", "))
	env.SetCombat(false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and Same(Heard(env, heard), split), class .. ": after combat the gate shows the crest with the same listeners")
	if effects then effects(env, ns, class .. " shown by the gate after combat") end
	assert(K.Layout.Set(CREST, "shown", "always"))
	K.Options.Write("ActionBars", "bar2.enabled", true)
	env.RunTimers()
end

local CASES = {
	{ "WARRIOR", WARRIOR, { "ActionBars.Slab PLAYER_TARGET_CHANGED", "ActionBars.SlabTarget PLAYER_TARGET_CHANGED", "ActionBars.SlabTarget UNIT_HEALTH",
		"ActionBars.SlabRings UNIT_AURA", "ActionBars.SlabRings PLAYER_TARGET_CHANGED", "ActionBars.SlabMedals PLAYER_TARGET_CHANGED" } },
	{ "PRIEST", PRIEST, { "ActionBars.SlabPopoffs PLAYER_TARGET_CHANGED", "ActionBars.SlabTarget PLAYER_TARGET_CHANGED", "ActionBars.SlabRings UNIT_AURA" } },
}

for _, case in ipairs(CASES) do
	local class, known, crest = case[1], case[2], case[3]
	local env, K, ns, heard = Start(class, known, {})
	local Slab = ns.Slab
	assert(Slab.HubShown(), class .. " shows its crest")
	local shown = Heard(env, heard)
	for _, key in ipairs(crest) do
		assert(Has(shown, key), class .. ": the shown crest handles " .. key .. "; it handled " .. table.concat(shown, ", "))
	end
	EFFECTS[class](env, ns, class .. " at login")

	Bars(env, K, false)
	assert(not Slab.HubShown(), class .. ": bars 1 and 2 off hide the crest")
	local hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": with bars 1 and 2 off the hidden crest still handles " .. table.concat(hidden, ", "))

	Bars(env, K, true)
	assert(Slab.HubShown() and table.concat(Heard(env, heard), ", ") == table.concat(shown, ", "), class .. ": the bars back on show the crest and it handles the same events again")
	EFFECTS[class](env, ns, class .. " with the bars back on")

	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(not Slab.HubShown(), class .. ": Frames hides the crest")
	local frames = Heard(env, heard)
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(table.concat(Heard(env, heard), ", ") == table.concat(shown, ", "), class .. ": back on Medallions the crest handles the same events again")
	EFFECTS[class](env, ns, class .. " back on Medallions")

	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": with Show the crest off the hidden crest still handles " .. table.concat(hidden, ", "))
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(Slab.HubShown() and table.concat(Heard(env, heard), ", ") == table.concat(shown, ", "), class .. ": Show the crest on again shows it and it handles the same events again")
	EFFECTS[class](env, ns, class .. " with Show the crest on again")
	Element(env, K, ns, heard, class, EFFECTS[class])
	Clean(env, K, class .. " hide and show")

	-- Frames from login builds no crest, so what it handles is what the Frames row itself needs.
	local plain, PK, PN, plainHeard = Start(class, known, { style = "frames" })
	assert(PN.Slab.hub == nil, class .. ": Frames from login builds no crest")
	local row = Heard(plain, plainHeard)
	assert(table.concat(frames, ", ") == table.concat(row, ", "), class .. ": Frames over a built crest handles " .. table.concat(frames, ", ") .. "; the Frames row alone handles " .. table.concat(row, ", "))
	Clean(plain, PK, class .. " Frames without a crest")
end

-- A rogue's combo jewels follow the target and a shaman's Lightning Shield orbs their own aura; the split crest's
-- Crest element quiets both.
for _, case in ipairs({ { "ROGUE", { 1752, 2098 }, "ActionBars.SlabJewels PLAYER_TARGET_CHANGED" }, { "SHAMAN", { 324 }, "ActionBars.SlabStorm UNIT_AURA" } }) do
	local env, K, ns, heard = Start(case[1], case[2], {})
	assert(Has(Heard(env, heard), case[3]), case[1] .. ": the shown crest handles " .. case[3])
	Element(env, K, ns, heard, case[1])
	Clean(env, K, case[1] .. " Crest element")
end

-- Hidden in combat while auras are secret: the bars change once combat ends, and the hidden crest hears nothing even
-- before the restriction lifts. Shown again while auras are still secret, it rereads the target medals for the
-- target picked while it was hidden, and once the restriction lifts it works whole.
do
	local env, K, ns, heard = Start("WARRIOR", WARRIOR, {})
	env._combat, env._aurasSecret = true, true
	env.FireEvent("PLAYER_REGEN_DISABLED")
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Bars(env, K, false)
	env._combat = false
	env.FireEvent("PLAYER_REGEN_ENABLED")
	env.RunTimers()
	assert(not ns.Slab.HubShown(), "out of combat bars 1 and 2 off hide the crest while auras are still secret")
	local hidden = Heard(env, heard)
	assert(#hidden == 0, "hidden while auras are secret, the crest still handles " .. table.concat(hidden, ", "))
	local reread = 0
	for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
		for _, lit in ipairs(p.lits or {}) do
			local c = lit.container
			if c and c.on and c._unit == "target" then
				local update = c.UpdateAllAuras
				c.UpdateAllAuras = function(...) reread = reread + 1 return update(...) end
			end
		end
	end
	env.SetTarget(true)
	Bars(env, K, true)
	assert(reread > 0, "shown again while auras are secret, the crest rereads its target medals for the target picked while it was hidden")
	env.SetTarget(false)
	Bars(env, K, false)
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	hidden = Heard(env, heard)
	assert(#hidden == 0, "once the restriction lifts, the hidden crest handles " .. table.concat(hidden, ", "))
	Bars(env, K, true)
	EFFECTS.WARRIOR(env, ns, "shown again after hiding while auras were secret")
	Clean(env, K, "hidden while auras are secret")
end

print("test-actionbars-crest-hidden: ok")
