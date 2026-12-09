-- combattext_env.lua: load the core and KstyleUI_CombatText into a stub environment, as the game does, and fire UNIT_COMBAT.
--
--   local CT = dofile("Tools/regression/combattext_env.lua")
--   local env, K, ns = CT.New()          -- core, saved data, the module's files, then PLAYER_LOGIN
--   CT.Enable(env, K)                    -- switch the module on
--   CT.Hit(env, "player", "WOUND", "", env.Secret(1234), 4)
--
-- The game functions the module calls and the shared stubs lack are faked here, so other modules'
-- tests never see them: GetTime (env._now), AbbreviateNumbers and BreakUpLargeNumbers (each returns
-- "short(<n>)" or "full(<n>)", and a secret for a secret, so a test sees which formatter ran and that
-- the amount reached it untouched), and C_NamePlate.GetNamePlateForUnit (env._plates[unit]).
-- CT.New also adds C_CVar with Blizzard's combat text CVars on (CT.CVars).
local W = dofile("Tools/regression/widget_env.lua")
local CoreEnv = W.CoreEnv
local TocFiles = dofile("Tools/regression/toc_files.lua")
local Load = dofile("Tools/regression/load_files.lua")

local CT = { W = W, CoreEnv = CoreEnv }

local files
function CT.Files()
	if not files then
		files = {}
		for _, path in ipairs(TocFiles("%.lua$")) do
			if path:match("^KstyleUI_CombatText/") then
				files[#files + 1] = path
			end
		end
	end
	return files
end

local function formatter(env, label)
	return function(n)
		env._formatted[#env._formatted + 1] = label
		if env.issecretvalue(n) then
			return env.Secret(label .. "(" .. tostring(env.Reveal(n)) .. ")")
		end
		return label .. "(" .. tostring(n) .. ")"
	end
end

-- Fakes(env) adds each fake the environment lacks, so another module's test environment keeps its own.
function CT.Fakes(env)
	local function fill(name, value)
		if rawget(env, name) == nil then
			env[name] = value
		end
	end
	env._formatted = {}
	env._plates = {}
	fill("GetTime", function()
		return env._now
	end)
	fill("AbbreviateNumbers", formatter(env, "short"))
	fill("BreakUpLargeNumbers", formatter(env, "full"))
	fill("C_NamePlate", {
		GetNamePlateForUnit = function(unit)
			return env._plates[unit]
		end,
	})
	local words = {
		MISS = "Miss", DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block", ABSORB = "Absorb", RESIST = "Resist",
		IMMUNE = "Immune", EVADE = "Evade", DEFLECT = "Deflect", REFLECT = "Reflect", INTERRUPT = "Interrupt",
	}
	for name, word in pairs(words) do
		fill(name, word)
	end
	fill("DAMAGE_TEXT_FONT", "Fonts\\FRIZQT__.TTF")
end

CT.SELF = "enableFloatingCombatText"
CT.TARGETS = { "floatingCombatTextCombatDamage_v2", "floatingCombatTextCombatHealing_v2", "floatingCombatTextPetMeleeDamage_v2", "floatingCombatTextPetSpellDamage_v2" }

-- CVars(env, opts) adds C_CVar with Blizzard's combat text CVars at "1". SetCVar records each write in
-- env._cvarWrites, stores it and fires CVAR_UPDATE inside the call, as the client does; it refuses a name in
-- env._secureCVars as the client refuses a secure CVar, storing and returning nothing. GetCVarInfo says only
-- enableFloatingCombatText is saved per character. opts.noSetCVar leaves SetCVar out.
function CT.CVars(env, opts)
	env._cvars, env._cvarWrites, env._secureCVars = { [CT.SELF] = "1" }, {}, {}
	for _, name in ipairs(CT.TARGETS) do
		env._cvars[name] = "1"
	end
	env.C_CVar = {
		GetCVar = function(name)
			return env._cvars[name]
		end,
		GetCVarInfo = function(name)
			if env._cvars[name] then
				return env._cvars[name], "1", false, name == CT.SELF, false, false, false
			end
		end,
	}
	if not (opts and opts.noSetCVar) then
		env.C_CVar.SetCVar = function(name, value)
			env._cvarWrites[#env._cvarWrites + 1] = { name = name, value = value }
			if env._secureCVars[name] then
				return
			end
			env._cvars[name] = value
			env.FireEvent("CVAR_UPDATE", name, value)
			return true
		end
	end
end

-- New(opts) -> env, KstyleUI, ns (the module's addon table). opts: the widget_env options, plus
--   login   false to stop before PLAYER_LOGIN
--   before  function(env, K) that runs after the saved data loads and before the module's files run
--   cvar    the CT.CVars options
function CT.New(opts)
	opts = opts or {}
	local setup = opts.setup
	local env, K = W.New({
		saved = opts.saved,
		width = opts.width,
		height = opts.height,
		player = opts.player,
		boot = false,
		setup = function(e)
			CT.Fakes(e)
			CT.CVars(e, opts.cvar)
			if setup then
				setup(e)
			end
		end,
	})
	CoreEnv.LoadSaved(env)
	if opts.before then
		opts.before(env, K)
	end
	Load(CT.Files(), env)
	if opts.login ~= false then
		CoreEnv.Login(env)
		env.RunTimers()
	end
	return env, K, env._addons.KstyleUI_CombatText
end

-- Saved(settings) -> a KstyleUIDB whose Default profile holds the CombatText section given.
function CT.Saved(settings)
	return { version = 2, profiles = { Default = { CombatText = settings } }, characters = {} }
end

function CT.Enable(env, K)
	assert(K.Modules.Enable("CombatText"), "the switch could not change")
	env.RunTimers()
	assert(K.Modules.IsRunning("CombatText"), "CombatText did not start: " .. tostring(env._errors[1]))
end

function CT.Hit(env, unit, event, flag, amount, school)
	env.FireEvent("UNIT_COMBAT", unit, event, flag or "", amount, school or 1)
end

-- Fresh(env, ns) releases every number and hands the next ones out in the order a fresh pool makes them, the first frame
-- made first. The pool (KstyleUI_CombatText/Pool.lua) takes the last free number, so which frame a number gets, and
-- which of two overlapping numbers draws on top, would otherwise follow the pool's history; a look that starts here
-- shows only what a write changed.
function CT.Fresh(env, ns)
	local made = {}
	for i, frame in ipairs(env._frames) do made[frame] = i end
	for _, pool in ipairs({ ns.Module.pool, ns.Module.framePool }) do
		pool:ReleaseAll()
		table.sort(pool.free, function(a, b) return made[a.frame] > made[b.frame] end)
	end
end

-- Shown(ns) -> the numbers on screen: the player's field first, then the frames', each oldest first.
function CT.Shown(ns)
	local out = {}
	for _, pool in ipairs({ ns.Module.pool, ns.Module.framePool }) do
		for _, number in ipairs(pool and pool.active or {}) do
			out[#out + 1] = number
		end
	end
	return out
end

-- On(ns, frame) -> the numbers anchored to frame, oldest first.
function CT.On(ns, frame)
	local out = {}
	for _, number in ipairs(CT.Shown(ns)) do
		local _, relative = number.frame:GetPoint(1)
		if relative == frame then
			out[#out + 1] = number
		end
	end
	return out
end

-- Running(env, K, name) registers a stand-in for another module, such as UnitFrames, and starts it.
function CT.Running(env, K, name)
	local registered = false
	for _, listed in ipairs(K.Modules.List()) do
		registered = registered or listed == name
	end
	if not registered then
		K.Modules.Register(CoreEnv.Module(name))
	end
	K.Modules.Enable(name)
	env.RunTimers()
	assert(K.Modules.IsRunning(name), name .. " did not start")
end

-- UnitHolder(env, K, key, module, units) -> holder, buttons: a Layout element like the ones KstyleUI_UnitFrames
-- and KstyleUI_GroupFrames build. units lists the unit attribute of each secure button. With group = true the
-- buttons sit in a header inside the holder, as SecureGroupHeaderTemplate makes them. Each piece sits where its owner
-- places it, so the frames anchored to it have a rect: a lone button at its holder's top left, as KstyleUI_UnitFrames
-- places a frame's button (Frames.lua:779); a header at its holder's corner, as KstyleUI_GroupFrames places it
-- (Headers.lua:384), sized to its column of buttons, as the header sizes itself; and the header's buttons down from its
-- top, each under the one before, the header's default layout (SecureGroupHeaders.lua:134-138, 202, 211, 243-244 at
-- Gethe/wow-ui-source 9dc84f0: point TOP, offsets 0).
function CT.UnitHolder(env, K, key, module, units, group)
	local root = K.Scale.Root()
	local holder = env.CreateFrame("Frame", nil, root)
	local element = K.Setup.Layouts.Element(key)
	holder:SetSize(element.width, element.height)
	local parent = holder
	if group then
		parent = env.CreateFrame("Frame", nil, holder, "SecureGroupHeaderTemplate")
		parent:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
		parent:SetSize(72, 40 * #units)
	end
	local buttons = {}
	for i, unit in ipairs(units) do
		local button = env.CreateFrame("Button", nil, parent, "SecureUnitButtonTemplate")
		button:SetSize(72, 40)
		button:SetAttribute("unit", unit)
		if not group then
			button:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
		elseif i == 1 then
			button:SetPoint("TOP", parent, "TOP", 0, 0)
		else
			button:SetPoint("TOP", buttons[i - 1], "BOTTOM", 0, 0)
		end
		buttons[i] = button
	end
	K.Layout.Register(holder, key, K.Setup.Layouts.Default(key), { label = element.label, module = module })
	return holder, buttons
end

-- Plate(env, unit) -> a stand-in for Blizzard's nameplate base frame of a nameplate unit. The engine places a base over
-- its unit in the world, with no Lua anchor (Blizzard_NamePlates/Blizzard_NamePlateBase.lua at 9dc84f0 anchors only the
-- unit frame inside it, :20), so the stand-in sits at the middle of the screen.
function CT.Plate(env, unit)
	local plate = env.CreateFrame("Frame", nil, env.UIParent)
	plate:SetSize(110, 45)
	plate:SetPoint("CENTER", env.UIParent, "CENTER", 0, 0)
	env._plates[unit] = plate
	return plate
end

-- Text(number) -> what the number's font string shows: the text, or the format and its argument.
-- A secret is revealed, so a test can check that the amount arrived untouched.
function CT.Text(env, number)
	local reveal = function(v)
		if env.issecretvalue(v) then
			return "secret:" .. tostring(env.Reveal(v))
		end
		return v
	end
	local calls = number.text._calls
	for i = #calls, 1, -1 do
		local call = calls[i]
		if call.method == "SetText" then
			return reveal(call.args[1])
		elseif call.method == "SetFormattedText" then
			return string.format(call.args[1], reveal(call.args[2]))
		end
	end
end

-- Called(object, method) -> true when the object's method was called.
function CT.Called(object, method)
	for _, call in ipairs(object._calls) do
		if call.method == method then
			return true
		end
	end
	return false
end

-- LastCall(object, method) -> the arguments of the object's last call to method, or nil.
function CT.LastCall(object, method)
	local calls = object._calls
	for i = #calls, 1, -1 do
		if calls[i].method == method then
			return unpack(calls[i].args, 1, calls[i].args.n)
		end
	end
end

-- Finish(number) ends the number's animation, as the game does when the AnimationGroup completes.
function CT.Finish(number)
	local onFinished = number.group:GetScript("OnFinished")
	assert(onFinished, "the number's animation has no OnFinished handler")
	onFinished(number.group, false)
end

-- Anim(number, name) -> the stored settings of one of the number's animations.
function CT.Anim(number, name)
	local anim = assert(number[name], "the number has no animation " .. name)
	local s = anim._state
	local function get(field)
		local v = s[field]
		if v then
			return unpack(v, 1, v.n)
		end
	end
	return {
		offsetX = (select(1, get("Offset"))), offsetY = (select(2, get("Offset"))),
		duration = get("Duration"), delay = get("StartDelay") or 0, smoothing = get("Smoothing"),
		fromAlpha = get("FromAlpha"), toAlpha = get("ToAlpha"),
		scaleFrom = (select(1, get("ScaleFrom"))), scaleTo = (select(1, get("ScaleTo"))),
	}
end

return CT
