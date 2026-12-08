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

-- The stubs record every widget call in each object's _calls, and no check here reads that record. One class's hides
-- and shows recorded over four million calls, 1.2 GB that took the file past its 4,096 MB memory limit on Windows, so
-- the records of UIParent, every frame from CreateFrame and their regions, animation groups and animations point at
-- one shared table that keeps nothing: once the crest is built, and before each measure for objects made since. Fonts
-- from CreateFont keep theirs.
local KEEP_NOTHING = setmetatable({}, { __newindex = function() end })

local function Unrecord(object)
	object._calls = KEEP_NOTHING
	for _, field in ipairs({ "_regions", "_groups", "_anims" }) do
		for _, child in ipairs(rawget(object, field) or {}) do Unrecord(child) end
	end
end

local function StopRecording(env)
	Unrecord(env.UIParent)
	for _, frame in ipairs(env._frames) do Unrecord(frame) end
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
		-- A creature's GUID in the client's form; the target lock tells one target from another by it.
		e._guid = "Creature-0-4469-229-30-9583-00004A1B2C"
		e.UnitGUID = function(unit) if unit == "target" and e._target == true then return e._guid end end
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
	StopRecording(env)
	return env, K, ns, heard
end

local function Keys(heard)
	local list = {}
	for key in pairs(heard) do list[#list + 1] = key end
	table.sort(list)
	return list
end

-- A hostile target comes and goes, its health changes, and auras change on it and on the player.
local function Heard(env, heard)
	StopRecording(env)
	for key in pairs(heard) do heard[key] = nil end
	env.SetTarget(true)
	env.FireEvent("UNIT_HEALTH", "target")
	env.FireEvent("UNIT_AURA", "target")
	env.FireEvent("UNIT_AURA", "player")
	env.SetTarget(false)
	env.RunTimers()
	return Keys(heard)
end

-- The target stays as it is while its health changes and auras change on it and on the player.
local function Felt(env, heard)
	StopRecording(env)
	for key in pairs(heard) do heard[key] = nil end
	env.FireEvent("UNIT_HEALTH", "target")
	env.FireEvent("UNIT_AURA", "target")
	env.FireEvent("UNIT_AURA", "player")
	return Keys(heard)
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

-- art picks one piece of a key that seats several: the priest's Power Infusion and Inner Focus pop-offs share
-- crestPopoffs, and pairs walks them in no fixed order: building another crest piece can change which comes first.
local function Crest(ns, key, art)
	for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
		if p.spec.key == key and (art == nil or p.spec.art == art) and p:IsVisible() then return p end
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
		local infusion = assert(Crest(ns, "crestPopoffs", "Infusion"), where .. ": Power Infusion's pop-off shows")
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
	local felt = Felt(env, heard)
	assert(class ~= "WARRIOR" or Has(felt, "ActionBars.SlabUnleashed UNIT_AURA"), class .. ": with Recklessness learned, the crest hears the player's auras for its Unleashed fire")
	-- In combat no rest repaint follows the hide, so only the crest's visibility hooks can quiet it.
	env.SetCombat(true)
	env.RunTimers()
	env.SetTarget(false)
	assert(not Slab.hub:IsVisible(), class .. ": in combat, clearing the target hides the crest again")
	hidden = Felt(env, heard)
	assert(#hidden == 0, class .. ": hidden in combat by clearing its target, the crest still handles " .. table.concat(hidden, ", "))
	env.SetTarget(true)
	assert(Slab.hub:IsVisible() and Same(Felt(env, heard), felt), class .. ": in combat a new target brings the crest back hearing the same auras and health")
	env.SetTarget(false)
	env.SetCombat(false)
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
	-- Back from a combat, the target lock rereads the target in place: the claws stay still for the same hostile target,
	-- the lock lets go of a target cleared while it was hidden, and only a new target closes them.
	env.SetTarget(true)
	env.RunTimers()
	local strikes, play = 0, lock.claws[1].play.Play
	lock.claws[1].play.Play = function(...) strikes = strikes + 1 return play(...) end
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and lock.hostile == true and strikes == 0, class .. ": back from a combat with the same hostile target, the crest reads it without closing the claws again")
	env.SetCombat(true)
	env.RunTimers()
	env.SetTarget(false)
	env.SetCombat(false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and not lock.hostile and not lock.shown and strikes == 0, class .. ": back from a combat in which the target was cleared, the lock lets it go")
	env.SetTarget(true)
	assert(strikes == 1, class .. ": a new hostile target then closes the claws")
	-- A different hostile target picked while the gate hid the crest is a new target the lock never heard, also when
	-- a layout while the crest was hidden already read it in place.
	local first = env._guid
	env.SetCombat(true)
	env.RunTimers()
	env._guid = "Creature-0-4469-229-30-9216-00004A1C7E"
	env.SetTarget(true)
	env.SetCombat(false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and lock.hostile == true and strikes == 2, class .. ": back from a combat in which a different hostile target was picked, the claws close on it")
	assert(K.Layout.Set(CREST, "shown", "never"))
	env.RunTimers()
	env._guid = "Creature-0-4469-229-30-9583-00004A1D15"
	env.SetTarget(true)
	K.Options.Write("ActionBars", "bar1.size", size + 4)
	env.RunTimers()
	assert(not Slab.hub:IsVisible() and strikes == 2, class .. ": a bar 1 resize reads the new target while the crest is hidden without closing claws no one can see")
	assert(K.Layout.Set(CREST, "shown", "noCombat"))
	env.RunTimers()
	assert(Slab.hub:IsVisible() and strikes == 3, class .. ": shown again after a bar 1 resize read a new hostile target while it was hidden, the claws close on it")
	K.Options.Write("ActionBars", "bar1.size", size)
	env.RunTimers()
	-- While the target's identity is secret the lock cannot tell, so it keeps the claws still rather than guess.
	env.SetCombat(true)
	env.RunTimers()
	env._guid = env.Secret(first)
	env.SetTarget(true)
	env.SetCombat(false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and lock.hostile == true and strikes == 3, class .. ": back from a combat with the target's identity secret, the claws stay still")
	-- A lock that held no hostile target cannot read a secret new target either, so it takes the target in quietly;
	-- a target change it hears while shown still closes the claws.
	env.SetTarget(false)
	env.SetCombat(true)
	env.RunTimers()
	env.SetTarget(true)
	env.SetCombat(false)
	env.RunTimers()
	assert(Slab.hub:IsVisible() and lock.hostile == true and strikes == 3, class .. ": back from a combat in which a target with a secret identity replaced none, the lock reads it without closing the claws")
	env.SetTarget(true)
	assert(strikes == 4, class .. ": a target change heard while shown closes the claws with the target's identity secret")
	Clean(env, K, class .. " with the target's identity secret")
	env._guid = first
	lock.claws[1].play.Play = play
	env.SetTarget(false)
	env.RunTimers()
	-- Mounting brings a crest shown only while mounted back through its gate alone, with no layout, so the kill
	-- window must burn for the health its target lost while the crest was hidden before that health changes again.
	assert(K.Layout.Set(CREST, "shown", "always"))
	env.RunTimers()
	env.IsMounted = function() return env._game.mounted == true end
	env.SetTarget(true)
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "mounted"))
	env.RunTimers()
	assert(not Slab.hub:IsVisible(), class .. ": a crest shown only while mounted hides on foot")
	env._health = 0.1
	env.FireEvent("UNIT_HEALTH", "target")
	env._game.mounted = true
	env.FireEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
	env.RunStateDrivers()
	assert(Slab.hub:IsVisible(), class .. ": mounting brings the crest back")
	assert(not kill or Alpha(env, kill) == 1, class .. ": back on a mount, the kill window burns for the 10% health the target fell to while the crest was hidden")
	env._game.mounted = nil
	env.FireEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
	env.RunStateDrivers()
	env._health = 1
	env.SetTarget(false)
	env.RunTimers()
	assert(K.Layout.Set(CREST, "shown", "always"))
	K.Options.Write("ActionBars", "bar2.enabled", true)
	env.RunTimers()
end

-- Bars 1 and 2 off, Frames and Show the crest off bring the crest back through its layout, where the target lock
-- rereads the target: the claws stay still for the hostile target it last heard and close on one picked meanwhile.
local HIDES = {
	{ "bars 1 and 2", function(env, K, on) Bars(env, K, on) end },
	{ "Medallions", function(env, K, on) K.Options.Write("HudStyle", "style", on and "medallions" or "frames") env.RunTimers() end },
	{ "Show the crest", function(env, K, on) K.Options.Write("ActionBars", "crest", on) env.RunTimers() end },
}
local OTHERS = { "Creature-0-4469-229-30-9216-00004A1C7E", "Creature-0-4469-229-30-9583-00004A1D15", "Creature-0-4469-229-30-9216-00004A1E02" }

local function Returns(env, K, ns, class)
	local lock, first = ns.SlabTarget.lock, env._guid
	env.SetTarget(true)
	env.RunTimers()
	local strikes, play = 0, lock.claws[1].play.Play
	lock.claws[1].play.Play = function(...) strikes = strikes + 1 return play(...) end
	for i, hide in ipairs(HIDES) do
		local what, Show = hide[1], hide[2]
		Show(env, K, false)
		Show(env, K, true)
		assert(ns.Slab.hub:IsVisible() and lock.hostile == true and strikes == i - 1, class .. ": " .. what .. " back on with the same hostile target, the claws stay still")
		Show(env, K, false)
		env._guid = OTHERS[i]
		env.SetTarget(true)
		Show(env, K, true)
		assert(ns.Slab.hub:IsVisible() and strikes == i, class .. ": " .. what .. " back on with a different hostile target picked while the crest was hidden, the claws close on it")
	end
	-- With the target's identity secret a restore cannot tell a new target from none, so it takes the target in
	-- quietly, while a target change heard on the shown crest still closes the claws.
	local heard = strikes
	for _, hide in ipairs(HIDES) do
		local what, Show = hide[1], hide[2]
		env._guid = first
		env.SetTarget(false)
		env.RunTimers()
		Show(env, K, false)
		env._guid = env.Secret(OTHERS[1])
		env.SetTarget(true)
		Show(env, K, true)
		assert(ns.Slab.hub:IsVisible() and lock.hostile == true and strikes == heard, class .. ": " .. what .. " back on with a target whose identity is secret, the lock reads it without closing the claws")
		env.SetTarget(true)
		heard = heard + 1
		assert(strikes == heard, class .. ": " .. what .. " back on, a target change heard with the identity secret closes the claws")
	end
	lock.claws[1].play.Play = play
	env._guid = first
	env.SetTarget(false)
	env.RunTimers()
end

-- Each class, the events its shown crest must handle, and whether its Frames row has a ring on the target.
local CASES = {
	{ "WARRIOR", WARRIOR, { "ActionBars.Slab PLAYER_TARGET_CHANGED", "ActionBars.SlabTarget PLAYER_TARGET_CHANGED", "ActionBars.SlabTarget UNIT_HEALTH",
		"ActionBars.SlabRings UNIT_AURA", "ActionBars.SlabRings PLAYER_TARGET_CHANGED", "ActionBars.SlabMedals PLAYER_TARGET_CHANGED" }, true },
	{ "PRIEST", PRIEST, { "ActionBars.SlabPopoffs PLAYER_TARGET_CHANGED", "ActionBars.SlabTarget PLAYER_TARGET_CHANGED", "ActionBars.SlabRings UNIT_AURA" }, false },
}

for _, case in ipairs(CASES) do
	local class, known, crest, rowTarget = case[1], case[2], case[3], case[4]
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
	Returns(env, K, ns, class)
	Element(env, K, ns, heard, class, EFFECTS[class])
	Clean(env, K, class .. " hide and show")

	-- Frames from login builds no crest, so what it handles is what the Frames row itself needs.
	local plain, PK, PN, plainHeard = Start(class, known, { style = "frames" })
	assert(PN.Slab.hub == nil, class .. ": Frames from login builds no crest")
	local row = Heard(plain, plainHeard)
	assert(table.concat(frames, ", ") == table.concat(row, ", "), class .. ": Frames over a built crest handles " .. table.concat(frames, ", ") .. "; the Frames row alone handles " .. table.concat(row, ", "))
	assert(Has(row, "ActionBars.SlabRings UNIT_AURA") and Has(row, "ActionBars.SlabRings PLAYER_TARGET_CHANGED") == rowTarget,
		class .. (rowTarget and ": the Frames row has a ring on the target, so its rings hear a new target" or ": the Frames row's rings watch only the player, so they ignore a new target"))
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

-- Frames over a built crest: the crest's own ring watchers are doused once as it goes, the row's rings read the
-- player's auras at once, then the row's aura and target work, restricted or not, touches only the row's watchers.
do
	local env, K, ns = Start("PRIEST", PRIEST, {})
	local R = ns.SlabRings.state
	env._now = 100
	env._auraData["player10060"] = { auraInstanceID = 3, expirationTime = 110, duration = 15, sourceUnit = "player" }
	env.FireEvent("UNIT_AURA", "player")
	local lit = {}
	for _, e in ipairs(R.live) do
		if e.lit and e.late.start == 95 then lit[#lit + 1] = e end
	end
	assert(lit[1], "Power Infusion on the player with 10 s of 15 left arms the crest's ring timing")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	local live, cached, touched, row = {}, 0, 0
	for _, e in ipairs(R.live) do
		live[e] = true
		if e.ids[10060] and e.unit == "player" then row = e end
	end
	for _, e in ipairs(lit) do
		assert(not live[e] and not e.lit and e.late.start == nil, "Frames clears the hidden crest's ring timing as it goes")
	end
	assert(row and row.lit and row.late.start == 95, "the Frames row's Power Infusion ring reads the player's aura at once")
	for _, e in ipairs(R.watched) do
		if not live[e] then
			cached = cached + 1
			for _, g in ipairs({ e.flicker or false, e.late and e.late.show or false }) do
				if g then
					local stop = g.Stop
					g.Stop = function(...) touched = touched + 1 return stop(...) end
				end
			end
		end
	end
	assert(cached > 0, "the hidden crest keeps cached ring watchers")
	env.FireEvent("UNIT_AURA", "player")
	assert(touched == 0, "an aura change on the player under Frames reworks " .. touched .. " of the hidden crest's ring watchers")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	env.FireEvent("UNIT_AURA", "player")
	env.SetTarget(true)
	env.SetTarget(false)
	assert(touched == 0, "while auras are secret, the Frames row's aura and target work reworks " .. touched .. " of the hidden crest's ring watchers")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	Clean(env, K, "priest Frames over a built crest")
end

-- Frames over a warrior's built crest, which watches the same units as the warrior's row: an expiring Battle Shout
-- stops flickering on the crest as it goes and flickers on the row at once.
do
	local env, K, ns = Start("WARRIOR", WARRIOR, {})
	local R, shout, crest = ns.SlabRings.state, Crest(ns, "crestShout")
	for _, e in ipairs(R.watched) do
		if e.piece == shout and e.flicker then crest = e end
	end
	env._now = 100
	env._auraData["player6673"] = { auraInstanceID = 1, expirationTime = 110, duration = 120, sourceUnit = "player" }
	env.FireEvent("UNIT_AURA", "player")
	assert(crest and crest.flicker:IsPlaying(), "Battle Shout with 10 s of 120 left flickers its crest medal")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	local row
	for _, e in ipairs(R.live) do
		if e.ids[6673] and e.flicker then row = e end
	end
	assert(not crest.flicker:IsPlaying(), "Frames stops the hidden crest's Battle Shout flicker")
	assert(row and row ~= crest and row.flicker:IsPlaying(), "the Frames row's Battle Shout flickers at once")
	-- Expiring ember drives that warning, so its row shows under Frames while the row's medals use it, and acts
	-- (Codex round 1 #20).
	local Effect = dofile("Tools/regression/settings_effect_lib.lua")
	local ember
	for _, entry in ipairs(Effect.Rows(K, "ActionBars")) do
		if entry.row.key == "crestEmber" then ember = Effect.Shown(K, "ActionBars", entry) end
	end
	assert(ember == "shown", "Expiring ember shows under Frames while the row's Battle Shout uses it, not " .. tostring(ember))
	K.Options.Write("ActionBars", "crestEmber", false)
	env.RunTimers()
	assert(not row.flicker:IsPlaying(), "Expiring ember off stops the row's Battle Shout warning")
	K.Options.Write("ActionBars", "crestEmber", true)
	env.RunTimers()
	env._auraData["player6673"] = nil
	Clean(env, K, "warrior Frames over a built crest")
end

-- In a boss pull auras are secret, and Show the crest off fades the crest at once. A priest's Power Infusion on the
-- target arms its ring's amber and red timing; a target swap while the crest is faded must not leave that timing
-- armed for the new target when it shows again before the restriction lifts.
do
	local env, K, ns, heard = Start("PRIEST", PRIEST, {})
	assert(Crest(ns, "crestPopoffs", "Infusion"), "Power Infusion's pop-off shows")
	env.SetTarget(true)
	Slots.Set(env, "target", { { id = 10060, start = 0, duration = 15, mine = true } })
	local ring
	for _, e in ipairs(ns.SlabRings.state.watched) do
		if e.unit == "target" and e.late and e.ids[10060] and e.piece:IsVisible() then ring = e end
	end
	assert(ring, "the pop-off's target slot shows with its ring")
	env._now = 100
	env._auraData["target10060"] = { auraInstanceID = 7, expirationTime = 110, duration = 15, sourceUnit = "player" }
	env.FireEvent("UNIT_AURA", "target")
	assert(ring.lit and ring.late.start == 95, "Power Infusion with 10 s of 15 left arms the target ring's timing")
	env._aurasSecret = true
	env.SetCombat(true)
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	assert(not ns.Slab.HubShown(), "in combat Show the crest off fades the crest at once")
	local hidden = Heard(env, heard)
	assert(#hidden == 0, "faded in combat while auras are secret, the crest still handles " .. table.concat(hidden, ", "))
	env._auraData["target10060"] = nil
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(not ns.Slab.HubShown(), "in combat Show the crest on waits for combat to end")
	env.SetCombat(false)
	env.RunTimers()
	assert(ns.Slab.HubShown(), "once combat ends the crest shows again, with auras still secret")
	assert(not ring.lit and ring.late.start == nil, "shown again while auras are secret after a target swap, the target ring holds no timing from the old target")
	Slots.Set(env, "target", nil)
	Clean(env, K, "priest faded in a boss pull")
end

-- The warrior's crest in a boss pull: Show the crest off quiets it at once; bars 1 and 2 off wait for combat to end;
-- the split crest's gate hides it at once. Shown again while auras are still secret, it rereads its target medals
-- for the target picked while it was hidden; once the restriction lifts it works whole.
do
	local env, K, ns, heard = Start("WARRIOR", WARRIOR, {})
	env._aurasSecret = true
	env.SetCombat(true)
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	assert(not ns.Slab.HubShown(), "in combat Show the crest off fades the crest at once")
	local hidden = Heard(env, heard)
	assert(#hidden == 0, "faded in combat while auras are secret, the crest still handles " .. table.concat(hidden, ", "))
	K.Options.Write("ActionBars", "crest", true)
	env.SetCombat(false)
	env.RunTimers()
	assert(ns.Slab.HubShown(), "once combat ends Show the crest on brings the crest back")
	env.SetCombat(true)
	env.RunTimers()

	Bars(env, K, false)
	assert(ns.Slab.HubShown(), "in combat bars 1 and 2 off wait for combat to end")
	env.SetCombat(false)
	env.RunTimers()
	assert(not ns.Slab.HubShown(), "once combat ends they hide the crest, with auras still secret")
	hidden = Heard(env, heard)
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

	K.Options.Write("ActionBars", "bar2.enabled", false)
	assert(K.Layout.Set(CREST, "shown", "noCombat"))
	env.RunTimers()
	env.SetCombat(true)
	env.RunTimers()
	assert(not ns.Slab.hub:IsVisible(), "in a boss pull the gate hides a split crest shown only out of combat")
	hidden = Heard(env, heard)
	assert(#hidden == 0, "hidden by the gate while auras are secret, the crest still handles " .. table.concat(hidden, ", "))
	env.SetCombat(false)
	assert(K.Layout.Set(CREST, "shown", "always"))
	K.Options.Write("ActionBars", "bar2.enabled", true)
	env.RunTimers()

	Bars(env, K, false)
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	hidden = Heard(env, heard)
	assert(#hidden == 0, "once the restriction lifts, the hidden crest handles " .. table.concat(hidden, ", "))
	Bars(env, K, true)
	EFFECTS.WARRIOR(env, ns, "shown again after hiding while auras were secret")
	Clean(env, K, "warrior hidden in a boss pull")
end

print("test-actionbars-crest-hidden: ok")
