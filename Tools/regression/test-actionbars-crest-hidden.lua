-- test-actionbars-crest-hidden.lua: a built crest that hides (bars 1 and 2 off, Show the crest off, or the Frames style) handles no PLAYER_TARGET_CHANGED, target UNIT_HEALTH or UNIT_AURA of its own, the Frames row keeps exactly what it needs, and showing the crest again brings its listeners back, also when it hides while auras are secret.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Slots = dofile("Tools/regression/aura_slots.lua")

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

local function Has(list, key)
	for _, each in ipairs(list) do
		if each == key then return true end
	end
	return false
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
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

	K.Options.Write("ActionBars", "bar1.enabled", false)
	K.Options.Write("ActionBars", "bar2.enabled", false)
	env.RunTimers()
	assert(not Slab.HubShown(), class .. ": bars 1 and 2 off hide the crest")
	local hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": with bars 1 and 2 off the hidden crest still handles " .. table.concat(hidden, ", "))

	K.Options.Write("ActionBars", "bar1.enabled", true)
	K.Options.Write("ActionBars", "bar2.enabled", true)
	env.RunTimers()
	assert(Slab.HubShown() and table.concat(Heard(env, heard), ", ") == table.concat(shown, ", "), class .. ": the bars back on show the crest and it handles the same events again")

	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(not Slab.HubShown(), class .. ": Frames hides the crest")
	local frames = Heard(env, heard)
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(table.concat(Heard(env, heard), ", ") == table.concat(shown, ", "), class .. ": back on Medallions the crest handles the same events again")

	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	hidden = Heard(env, heard)
	assert(#hidden == 0, class .. ": with Show the crest off the hidden crest still handles " .. table.concat(hidden, ", "))
	Clean(env, K, class .. " hide and show")

	-- Frames from login builds no crest, so what it handles is what the Frames row itself needs.
	local plain, PK, PN, plainHeard = Start(class, known, { style = "frames" })
	assert(PN.Slab.hub == nil, class .. ": Frames from login builds no crest")
	local row = Heard(plain, plainHeard)
	assert(table.concat(frames, ", ") == table.concat(row, ", "), class .. ": Frames over a built crest handles " .. table.concat(frames, ", ") .. "; the Frames row alone handles " .. table.concat(row, ", "))
	Clean(plain, PK, class .. " Frames without a crest")
end

-- Hidden while auras are secret: the medals cannot change until the restriction lifts, then the crest's listeners go.
do
	local env, K, ns, heard = Start("WARRIOR", WARRIOR, {})
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("ActionBars", "bar1.enabled", false)
	K.Options.Write("ActionBars", "bar2.enabled", false)
	env.RunTimers()
	assert(not ns.Slab.HubShown(), "bars 1 and 2 off hide the crest while auras are secret")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	local hidden = Heard(env, heard)
	assert(#hidden == 0, "once the restriction lifts, the crest hidden under it handles " .. table.concat(hidden, ", "))
	K.Options.Write("ActionBars", "bar1.enabled", true)
	K.Options.Write("ActionBars", "bar2.enabled", true)
	env.RunTimers()
	assert(Has(Heard(env, heard), "ActionBars.SlabMedals PLAYER_TARGET_CHANGED"), "shown again, its target medals refresh on a new target")
	Clean(env, K, "hidden while auras are secret")
end

print("test-actionbars-crest-hidden: ok")
