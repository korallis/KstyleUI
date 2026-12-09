-- nameplates_env.lua: load the core and KstyleUI_Nameplates into a stub environment with fake nameplates, units and CVars.
--
--   local N = dofile("Tools/regression/nameplates_env.lua")
--   local env, K, ns = N.New()                         -- core booted, module loaded, logged in, switched on
--   local base = N.Add(env, "nameplate1", { name = "Kobold", health = 40 })
--   local plate = ns.Plates.Get("nameplate1")
--   N.Remove(env, "nameplate1")
--
-- Units are tables in env._units, keyed by unit token. N.UNIT lists the fields and their defaults.
-- The unit APIs read them: UnitHealth and UnitHealthPercent always return secrets, UnitName returns a
-- secret when the unit has secretName, and GetRaidTargetIndex returns a secret index or nil, as on
-- Forever. A nameplate's base frame is a stub frame with a UnitFrame child, as Blizzard's driver
-- gives it. C_CVar keeps CVars in env._cvars and records each write in env._cvarWrites; a write in
-- combat raises an error, as the game blocks nameplate CVars then.
local CoreEnv = dofile("Tools/regression/core_env.lua")
local TocFiles = dofile("Tools/regression/toc_files.lua")
local Load = dofile("Tools/regression/load_files.lua")
local Engine = dofile("Tools/regression/auras_env.lua").Engine

local N = { CoreEnv = CoreEnv }

N.UNIT = {
	name = "Kobold Miner",
	health = 40,
	maxHealth = 100,
	level = 10,
	classification = "normal",
	reaction = 2,
	canAttack = true,
	isPlayer = false,
	class = "WARRIOR",
	threat = nil,
	raid = nil,
	tapped = false,
	gameObject = false,
	widgetsOnly = false,
	secretName = false,
	secretClass = false,
	powerType = 0,
	powerMax = 0,
	quest = false,
	afk = false,
	dnd = false,
	pvp = false,
	faction = "Horde",
}

-- Blizzard's class colours for the classes the tests use.
N.CLASS = {
	HUNTER = { 0.67, 0.83, 0.45 },
	WARRIOR = { 0.78, 0.61, 0.43 },
	MAGE = { 0.25, 0.78, 0.92 },
}

N.CVAR_DEFAULTS = {
	nameplateShowSelf = "1",
	nameplateMaxDistance = "60",
	nameplateMaxVerticalDistance = "0",
	nameplateSelectedScale = "1.2",
	nameplateMinScale = "0.8",
	nameplateMaxScale = "1",
	nameplateSize = "2",
	nameplateShowEnemies = "1",
	nameplateShowFriendlyPlayers = "1",
	nameplateShowEnemyMinions = "1",
	nameplateShowFriendlyPlayerMinions = "0",
	nameplateShowFriendlyNpcs = "0",
	nameplateShowOnlyNameForFriendlyPlayerUnits = "0",
}

local moduleFiles
function N.Files()
	if not moduleFiles then
		moduleFiles = {}
		for _, path in ipairs(TocFiles("%.lua$")) do
			if path:match("^KstyleUI_Nameplates/") then
				moduleFiles[#moduleFiles + 1] = path
			end
		end
		assert(#moduleFiles > 0, "no KstyleUI_Nameplates files found")
	end
	return moduleFiles
end

local function colorObject(c)
	return {
		r = c[1], g = c[2], b = c[3],
		GetRGB = function(self)
			return self.r, self.g, self.b
		end,
	}
end

-- Install(env, opts) adds the fake game APIs, starting with the fake AuraContainer engine from
-- auras_env.lua. opts.noBitfield leaves out nameplateStackingTypes, opts.motion adds the older
-- nameplateMotion CVar, and opts.noAuraContainer makes the engine refuse to build a container.
function N.Install(env, opts)
	opts = opts or {}
	Engine(env, { noContainer = opts.noAuraContainer })
	env._units = {}
	env._bases = {}
	env._targetUnit, env._focusUnit = nil, nil
	env._role = "DAMAGER"
	-- WorldFrame is the engine's full-screen root that nameplates hang from; the stand-in covers the screen as UIParent does.
	env.WorldFrame = env.CreateFrame("Frame", nil, nil)
	env.WorldFrame:SetAllPoints(env.UIParent)

	local function unit(token)
		if token == "target" then
			token = env._targetUnit
		elseif token == "focus" then
			token = env._focusUnit
		elseif token == "mouseover" then
			token = env._mouseUnit
		end
		return token and env._units[token], token
	end
	N.ResolveUnit = unit

	env._playerClass = opts.playerClass or "HUNTER"
	function env.UnitClass(token)
		if token == "player" then
			return env._playerClass:sub(1, 1) .. env._playerClass:sub(2):lower(), env._playerClass, 3
		end
		local u = unit(token)
		if u then
			if u.secretClass then
				return env.Secret(u.class), env.Secret(u.class), 1
			end
			return u.class, u.class, 1
		end
	end
	env.C_ClassColor = {
		GetClassColor = function(name)
			if env.issecretvalue(name) then
				local c = N.CLASS[env.Reveal(name)]
				return c and colorObject({ env.Secret(c[1]), env.Secret(c[2]), env.Secret(c[3]) }) or nil
			end
			local c = N.CLASS[name]
			return c and colorObject(c) or nil
		end,
	}

	function env.UnitExists(token)
		if token == "player" then
			return true
		end
		return unit(token) ~= nil
	end
	function env.UnitName(token)
		if token == "player" then
			return "Tester"
		end
		local u = unit(token)
		if u then
			return u.secretName and env.Secret(u.name) or u.name
		end
	end
	function env.UnitHealth(token)
		local u = unit(token)
		return env.Secret(u and u.health or 0)
	end
	function env.UnitHealthMax(token)
		local u = unit(token)
		return u and u.maxHealth or 1
	end
	function env.UnitIsDeadOrGhost(token)
		local u = unit(token)
		return u ~= nil and u.dead == true
	end
	-- A curve from N.Curves evaluates in Lua; any other curve stands for CurveConstants.ScaleTo100.
	function env.UnitHealthPercent(token, usePredicted, curve)
		local u = unit(token)
		local pct = u and u.health and u.health / u.maxHealth or 0
		if curve and curve.Evaluate then
			return env.Secret(curve:Evaluate(pct))
		elseif curve then
			pct = pct * 100
		end
		return env.Secret(pct)
	end
	env.CurveConstants = { ScaleTo100 = { curve = "ScaleTo100" } }
	dofile("Tools/regression/abbreviate_env.lua")(env)
	function env.UnitLevel(token)
		local u = unit(token)
		return u and u.level or 0
	end
	env.UnitEffectiveLevel = env.UnitLevel
	function env.UnitClassification(token)
		local u = unit(token)
		return u and u.classification or "normal"
	end
	function env.UnitReaction(a, b)
		local u = unit(a) or unit(b)
		return u and u.reaction
	end
	function env.UnitCanAttack(a, b)
		local u = unit(b) or unit(a)
		return u and u.canAttack or false
	end
	function env.UnitIsFriend(a, b)
		local u = unit(b) or unit(a)
		return u ~= nil and not u.canAttack
	end
	function env.UnitIsPlayer(token)
		if token == "player" then
			return true
		end
		local u = unit(token)
		return u and u.isPlayer or false
	end
	function env.UnitIsGameObject(token)
		local u = unit(token)
		return u and u.gameObject or false
	end
	function env.UnitIsTapDenied(token)
		local u = unit(token)
		return u and u.tapped or false
	end
	function env.UnitNameplateShowsWidgetsOnly(token)
		local u = unit(token)
		return u and u.widgetsOnly or false
	end
	function env.UnitThreatSituation(a, b)
		local u = unit(b)
		return u and u.threat
	end
	-- unit.threatPct is the player's scaled threat percent, returned as a secret, as when threat values are restricted.
	function env.UnitDetailedThreatSituation(a, b)
		local u = unit(b)
		if not (u and u.threatPct) then return nil end
		return env.Secret(u.threat == 3), env.Secret(u.threat or 0), env.Secret(u.threatPct), env.Secret(u.threatPct), env.Secret(1000)
	end
	function env.UnitIsAFK(token)
		local u = unit(token)
		return u ~= nil and u.afk == true
	end
	function env.UnitIsDND(token)
		local u = unit(token)
		return u ~= nil and u.dnd == true
	end
	function env.UnitIsPVP(token)
		local u = unit(token)
		return u ~= nil and u.pvp == true
	end
	function env.UnitFactionGroup(token)
		if token == "player" then return "Alliance", "Alliance" end
		local u = unit(token)
		return u and u.faction, u and u.faction
	end
	function env.UnitSpellTargetName(token)
		local u = unit(token)
		return u and u.spellTarget and env.Secret(u.spellTarget) or nil
	end
	env._inGroup = false
	function env.IsInGroup()
		return env._inGroup
	end
	function env.UnitGroupRolesAssigned(token)
		return token == "player" and env._role or "NONE"
	end
	function env.GetRaidTargetIndex(token)
		local u = unit(token)
		if u and u.raid then
			return env.Secret(u.raid)
		end
		return nil
	end
	function env.SetRaidTargetIconTexture(texture, index)
		texture:SetSpriteSheetCell(index, 4, 4)
	end
	function env.UnitIsUnit(a, b)
		local _, ta = unit(a)
		local _, tb = unit(b)
		return ta ~= nil and ta == tb
	end
	function env.GetQuestDifficultyColor(level)
		return { r = 1, g = 0.82, b = 0, font = "QuestDifficulty_Difficult" }
	end
	function env.UnitPowerType(token)
		local u = unit(token)
		return u and u.powerType or 0, "MANA"
	end
	function env.UnitPowerMax(token)
		local u = unit(token)
		return u and u.powerMax or 0
	end
	function env.UnitPower(token)
		local u = unit(token)
		return env.Secret(u and u.power or 0)
	end
	function env.UnitPowerPercent(token, _, _, curve)
		local u = unit(token)
		local share = u and u.powerMax > 0 and (u.power or 0) / u.powerMax or 0
		return env.Secret(curve and share * 100 or share)
	end
	function env.UnitGetTotalAbsorbs(token)
		local u = unit(token)
		return env.Secret(u and u.absorb or 0)
	end
	-- unit.pvpName is the name with a title, unit.guild the guild (secret with unit.secretGuild), unit.pet a player's pet,
	-- unit.ownerGUID its owner in env._players; env._instance is IsInInstance's answer and unit.outOfRange the range check's.
	function env.UnitPVPName(token)
		local u = unit(token)
		return u and (u.pvpName or u.name)
	end
	function env.GetGuildInfo(token)
		local u = unit(token)
		if u and u.guild then return u.secretGuild and env.Secret(u.guild) or u.guild, "Member", 1 end
	end
	function env.UnitPlayerControlled(token)
		local u = unit(token)
		return u ~= nil and u.pet == true
	end
	function env.UnitOwnerGUID(token)
		local u = unit(token)
		return u and u.ownerGUID
	end
	env._players = {}
	function env.GetPlayerInfoByGUID(guid)
		local name = env._players[guid]
		if name then return "Paladin", "PALADIN", "Human", "Human", 2, name, "" end
	end
	env._instance = false
	function env.IsInInstance()
		return env._instance, env._instance and "party" or "none"
	end
	env.C_QuestLog = env.C_QuestLog or {}
	function env.C_QuestLog.UnitIsRelatedToActiveQuest(token)
		local u = unit(token)
		return u ~= nil and u.quest == true
	end

	-- The player's spells: env._known[id] = true for a learned spell (either spell bank), env._cooldowns[id]
	-- a SpellCooldownInfo (default: nothing running), env._spellIDs[name] the ID a spell name resolves to.
	env._known = opts.known or {}
	env._cooldowns = {}
	env._spellIDs = {}
	env.C_SpellBook = env.C_SpellBook or {}
	function env.C_SpellBook.IsSpellKnown(id)
		return env._known[id] == true
	end
	env.C_Spell = env.C_Spell or {}
	function env.C_Spell.GetSpellCooldown(identifier)
		return env._cooldowns[identifier] or { startTime = 0, duration = 0, isEnabled = true, isActive = false, modRate = 1, isOnGCD = false }
	end
	function env.C_Spell.IsSpellInRange(_, token)
		local u = unit(token)
		if u then return u.secretRange and env.Secret(not u.outOfRange) or not u.outOfRange end
	end
	function env.C_Spell.GetSpellIDForSpellIdentifier(identifier)
		if type(identifier) == "number" then
			return identifier
		end
		return env._spellIDs[identifier]
	end

	-- The player's debuffs on a unit, as GetAuraSlots counts them: unit.debuffCount slots, up to maxSlots,
	-- after a continuation token. While auras are secret the call raises, as RequiresUnitAuraAccess does.
	env.C_UnitAuras = env.C_UnitAuras or {}
	env.C_UnitAuras._calls = env.C_UnitAuras._calls or {}
	function env.C_UnitAuras.GetAuraSlots(token, filter, maxSlots)
		env.C_UnitAuras._calls[#env.C_UnitAuras._calls + 1] = { method = "GetAuraSlots", args = { token, filter, maxSlots } }
		if env._aurasSecret then
			error("Usage: GetAuraSlots requires unit aura access")
		end
		local u = unit(token)
		local count = math.min(u and u.debuffCount or 0, maxSlots or math.huge)
		local slots = {}
		for i = 1, count do
			slots[i] = i
		end
		return nil, unpack(slots)
	end

	env.Enum = env.Enum or {}
	env.Enum.PowerType = env.Enum.PowerType or { Mana = 0, Rage = 1, Energy = 3 }
	env.Enum.SpellBookSpellBank = env.Enum.SpellBookSpellBank or { Player = 0, Pet = 1 }
	env.Enum.StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }
	env.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
	function env.CreateColor(r, g, b, a)
		return {
			r = r, g = g, b = b, a = a,
			GetRGBA = function(self)
				return self.r, self.g, self.b, self.a
			end,
		}
	end
	env._time = 1.5
	function env.GetTime()
		return env._time
	end

	-- A cast is unit.cast = { name, text, texture, notInterruptible, channel, secret, secretDuration }. It runs from
	-- 1000 to 3000 ms; its duration object reports 1.5 s remaining as a secret.
	local function castInfo(token, channel)
		local u = unit(token)
		local c = u and u.cast
		if not c or (c.channel and true or false) ~= channel then
			return nil
		end
		local function wrap(v)
			return c.secret and env.Secret(v) or v
		end
		return wrap(c.name), wrap(c.text), wrap(c.texture), wrap(1000), wrap(3000), c.notInterruptible ~= nil and wrap(c.notInterruptible) or nil
	end
	function env.UnitCastingInfo(token)
		local name, text, texture, startMs, endMs, flag = castInfo(token, false)
		if name == nil then
			return
		end
		return name, text, texture, startMs, endMs, false, "cast-guid", flag, 133
	end
	function env.UnitChannelInfo(token)
		local name, text, texture, startMs, endMs, flag = castInfo(token, true)
		if name == nil then
			return
		end
		return name, text, texture, startMs, endMs, false, flag, 689
	end
	local function duration(token, channel)
		local u = unit(token)
		if not (u and u.cast and (u.cast.channel and true or false) == channel) then
			return nil
		end
		if not u.castDuration then
			u.castDuration = {
				GetRemainingDuration = function()
					return env.Secret(1.5)
				end,
			}
			if u.cast.secretDuration then
				u.castDuration = env.Secret(u.castDuration)
			end
		end
		return u.castDuration
	end
	function env.UnitCastingDuration(token)
		return duration(token, false)
	end
	function env.UnitChannelDuration(token)
		return duration(token, true)
	end

	env.C_NamePlate = {
		GetNamePlateForUnit = function(token)
			if opts.strictTokens and not token:match("^nameplate%d+$") then
				error("GetNamePlateForUnit: bad unit token " .. token)
			end
			local _, resolved = unit(token)
			if token == "player" then
				resolved = env._playerPlate
			end
			return resolved and env._bases[resolved] or nil
		end,
		GetNamePlates = function()
			local out = {}
			for _, base in pairs(env._bases) do
				out[#out + 1] = base
			end
			return out
		end,
		-- The size the game stacks and clicks plates by: Blizzard's driver sets 110 x 45; a write in
		-- combat raises, as the restricted API does.
		GetNamePlateSize = function()
			return env._plateSize[1], env._plateSize[2]
		end,
		-- The engine sizes every nameplate base to this size, in the base's own units.
		SetNamePlateSize = function(w, h)
			assert(not env._combat, "C_NamePlate.SetNamePlateSize in combat")
			env._plateSize = { w, h }
			env._plateSizeWrites[#env._plateSizeWrites + 1] = { w, h }
			for _, base in ipairs(env._allBases or {}) do
				base:SetSize(w, h)
			end
		end,
	}
	env._plateSize, env._plateSizeWrites, env._driverSize = { 110, 45 }, {}, { 110, 45 }
	env.NamePlateDriverFrame = env.CreateFrame("Frame", "NamePlateDriverFrame", nil)
	function env.NamePlateDriverFrame.UpdateNamePlateSize()
		env.C_NamePlate.SetNamePlateSize(env._driverSize[1], env._driverSize[2])
	end

	env._cvars, env._cvarWrites, env._cvarDefaults = {}, {}, {}
	for name, value in pairs(N.CVAR_DEFAULTS) do
		env._cvars[name], env._cvarDefaults[name] = value, value
	end
	local bits = {}
	if not opts.noBitfield then
		env._cvars.nameplateStackingTypes = "0"
		env._cvarDefaults.nameplateStackingTypes = "0"
		env._stacking = bits
	end
	if opts.motion then
		env._cvars.nameplateMotion, env._cvarDefaults.nameplateMotion = "0", "0"
	end
	local function write(name, value)
		assert(not env._combat, "C_CVar write in combat: " .. tostring(name))
		env._cvarWrites[#env._cvarWrites + 1] = { name = name, value = value }
	end
	env.C_CVar = {
		GetCVar = function(name)
			return env._cvars[name]
		end,
		GetCVarInfo = function(name)
			local value = env._cvars[name]
			if value then return value, env._cvarDefaults[name], false, false, false, false, false end
		end,
		GetCVarDefault = function(name)
			return env._cvarDefaults[name]
		end,
		SetCVar = function(name, value)
			if env._cvars[name] == nil then
				return false
			end
			write(name, value)
			env._cvars[name] = tostring(value)
			if name == "nameplateStackingTypes" then
				for index = 1, 2 do
					bits[index] = math.floor(tonumber(value) / 2 ^ (index - 1)) % 2 == 1
				end
			end
			return true
		end,
		GetCVarBitfield = function(name, index)
			return env._cvars[name] ~= nil and bits[index] == true or nil
		end,
		SetCVarBitfield = function(name, index, value)
			if env._cvars[name] == nil then
				return false
			end
			write(name .. "[" .. index .. "]", value)
			local bit = 2 ^ (index - 1)
			local current = tonumber(env._cvars[name])
			local present = math.floor(current / bit) % 2 == 1
			env._cvars[name] = tostring(current + (present == value and 0 or (value and bit or -bit)))
			bits[index] = value and true or false
			return true
		end,
	}
	if opts.stackingBounds then
		local blizzard = N.Blizzard(opts.nameplateSize or 3)
		env.NamePlateScriptBaseMixin = { SetStackingBoundsFrame = function() end }
		env.NamePlateSetupOptions = blizzard.options
		env._plateSize, env._driverSize = { blizzard.width, blizzard.height }, { blizzard.width, blizzard.height }
	end
end

-- Curves(env) adds C_CurveUtil.CreateCurve, whose curves evaluate in Lua as a step or a line through their points.
function N.Curves(env)
	env.Enum.LuaCurveType = env.Enum.LuaCurveType or { Linear = "Linear", Step = "Step" }
	env.C_CurveUtil.CreateCurve = function()
		local curve = { points = {} }
		function curve.SetType(self, kind) self.kind = kind end
		function curve.AddPoint(self, x, y) self.points[#self.points + 1] = { x, y } end
		function curve.Evaluate(self, x)
			local value = self.points[1][2]
			for _, p in ipairs(self.points) do if x >= p[1] then value = p[2] end end
			return value
		end
		return curve
	end
end

-- Blizzard(size) -> Blizzard's own plate at a nameplateSize (1 Small to 5 Huge) in the Modern style, the 70862
-- default: the driver's NamePlateSetupOptions, its nameplate size (width, height) and its health bar's bottom
-- above the base's bottom (rise). Blizzard_NamePlates.lua:347-536 sizes the box: one aura row, the health bar,
-- the cast bar and the cast icon row (the name sits inside the bar in Modern), with nameplateDebuffPadding at 0.
-- Blizzard_NamePlateUnitFrame.lua:216-217 and 693-716 lay it out from the bottom: the cast block, its spacing,
-- then the health bar. Camelot/Blizzard_NamePlateConstants.lua holds the constants and the size scales.
N.BLIZZARD_SCALES = { 0.8, 1.0, 1.25, 1.4, 1.6 }
N.BLIZZARD_WIDTH_SCALES = { 0.75, 1.0, 1.25, 1.4, 1.6 }
function N.Blizzard(size)
	local v, h = N.BLIZZARD_SCALES[size], N.BLIZZARD_WIDTH_SCALES[size]
	local aura = size == 1 and 0.75 or v
	local options = {
		castBarHeight = 6 * v,
		castIconHeight = 10 * v,
		castBarToHealthBarSpacing = 2 * v,
		healthBarHeight = 20 * v,
		spellNameInsideCastBar = false,
	}
	return {
		options = options,
		width = 190 * h,
		height = 25 * aura + options.healthBarHeight + options.castBarHeight + 10 * v,
		rise = options.castBarHeight + options.castIconHeight + options.castBarToHealthBarSpacing,
	}
end

-- New(opts) -> env, KstyleUI, the module's addon table. opts: saved, setup(env), noBitfield, motion,
-- login (false: stop before PLAYER_LOGIN), enable (false: leave the module off), width and height
-- (the physical screen, default 1920x1080). VARIABLES_LOADED fires before PLAYER_LOGIN, as on a reload;
-- opts.lateVariables holds it back for the test to fire, as a first login can send it after the modules start.
-- opts.frames picks the Frames HUD style as the Options row does, which writes its plate look (Medallions is the default).
function N.New(opts)
	opts = opts or {}
	local env, K = CoreEnv.New({
		saved = opts.saved,
		width = opts.width,
		height = opts.height,
		uiScale = opts.uiScale,
		size = opts.size,
		setup = function(env)
			N.Install(env, opts)
			if opts.setup then
				opts.setup(env)
			end
		end,
	})
	CoreEnv.LoadSaved(env)
	Load(N.Files(), env)
	if opts.frames then
		K.Options.Write("HudStyle", "style", "frames")
	end
	env.FireEvent("ADDON_LOADED", "KstyleUI_Nameplates", false)
	if not opts.lateVariables then
		env.FireEvent("VARIABLES_LOADED")
	end
	if opts.login ~= false then
		CoreEnv.Login(env)
		env.RunTimers()
		if opts.enable ~= false then
			K.Modules.Enable("Nameplates")
			env.RunTimers()
		end
	end
	return env, K, env._addons.KstyleUI_Nameplates
end

-- Base(env, opts) -> a nameplate base frame as the game creates it, with Blizzard's UnitFrame, its
-- selectionHighlight and its SoftTargetFrame, which holds the soft-target icon. opts.scale is the
-- scale the game gives the base: UIParent's effective scale times the plate's own factor (its
-- distance and target scaling), which C code changes per frame with no event. The game restricts a base's anchoring,
-- so measuring anything anchored to it raises, as in the game; opts.free gives a base the game would not hand out. The
-- engine places a base over its unit with no Lua anchor, and Blizzard's code anchors only the unit frame inside it
-- (Blizzard_NamePlates/Blizzard_NamePlateBase.lua:20 at Gethe/wow-ui-source 9dc84f0: self.UnitFrame:SetAllPoints(self)),
-- so the stand-in base sits at the middle of WorldFrame and its unit frame covers it.
function N.Base(env, opts)
	local base = env.CreateFrame("Frame", nil, env.WorldFrame)
	base:SetSize(env._plateSize[1], env._plateSize[2])
	base:SetPoint("CENTER", env.WorldFrame, "CENTER", 0, 0)
	env._allBases = env._allBases or {}
	env._allBases[#env._allBases + 1] = base
	if opts and opts.scale then
		base:SetScale(opts.scale)
	end
	base.UnitFrame = env.CreateFrame("Button", nil, base)
	base.UnitFrame:SetAllPoints(base)
	base.UnitFrame.selectionHighlight = base.UnitFrame:CreateTexture(nil, "OVERLAY")
	base.UnitFrame.selectionHighlight:SetAlpha(0.25)
	local soft = env.CreateFrame("Frame", nil, base.UnitFrame)
	soft.Icon = soft:CreateTexture(nil, "ARTWORK")
	base.UnitFrame.SoftTargetFrame = soft
	base._calls = {}
	if not (opts and opts.free) then
		env.RestrictAnchoring(base)
	end
	return base
end

-- Add(env, token, data, opts) -> base. Registers the unit, gives it a base frame (opts.base reuses
-- one, opts.scale sets a new one's scale) and fires NAME_PLATE_UNIT_ADDED. opts.lateUnitFrame
-- attaches Blizzard's UnitFrame only after the event, as when KstyleUI's handler runs before
-- Blizzard's driver.
function N.Add(env, token, data, opts)
	opts = opts or {}
	local u = {}
	for k, v in pairs(N.UNIT) do
		u[k] = v
	end
	for k, v in pairs(data or {}) do
		u[k] = v
	end
	env._units[token] = u
	local base = opts.base or N.Base(env, opts)
	local unitFrame = base.UnitFrame
	if not unitFrame then
		unitFrame = env.CreateFrame("Button", nil, base)
		unitFrame:SetAllPoints(base)
	end
	if opts.lateUnitFrame then
		base.UnitFrame = nil
	else
		base.UnitFrame = unitFrame
	end
	env._bases[token] = base
	env.FireEvent("NAME_PLATE_UNIT_ADDED", token)
	if opts.lateUnitFrame then
		base.UnitFrame = unitFrame
	end
	local plate = env._addons.KstyleUI_Nameplates.Plates.Get(token)
	if plate and plate.auraChip then
		dofile("Tools/regression/auras_env.lua").Ghosts(plate.auraChip, u.debuffCount or 0)
	end
	return base
end

-- Align(env, base, region) moves a base by less than a physical pixel so the region's top-left corner lands on the
-- physical pixel grid. A restricted plate places its ornament from its own layout, on the grid of its health bar's
-- corner, because the game will not say where the plate is on screen; a test that measures pieces against the
-- screen's grid aligns the plate first, as the game would show it when the corner falls on a pixel.
function N.Align(env, base, region)
	local Scene = dofile("Tools/render/scene.lua")
	local _, height = env.GetPhysicalScreenSize()
	local unit = 1080 / height
	local function at()
		env._rectSolver = nil
		local x, y = Scene.RectIn(Scene.RectSolver(env), region)
		return x / unit, y / unit
	end
	local point, relative, relPoint, bx, by = base:GetPoint(1)
	local x0, y0 = at()
	base:SetPoint(point, relative, relPoint, bx + 1, by + 1)
	local x1, y1 = at()
	base:SetPoint(point, relative, relPoint, bx - (x0 - math.floor(x0 + 0.5)) / (x1 - x0), by - (y0 - math.floor(y0 + 0.5)) / (y1 - y0))
end

function N.Remove(env, token)
	env.FireEvent("NAME_PLATE_UNIT_REMOVED", token)
	local base = env._bases[token]
	env._bases[token] = nil
	env._units[token] = nil
	if base then
		base._released = base.UnitFrame
		base.UnitFrame = nil
	end
	return base
end

-- Debuffs(env, token, count) assigns `count` of the player's debuffs to the unit's plate, as the engine's
-- frame refresh does for every group on the plate's container, and lays out the overflow chip's counting
-- containers as the engine's layout pass would.
function N.Debuffs(env, token, count)
	local plate = env._addons.KstyleUI_Nameplates.Plates.Get(token)
	local container = assert(plate and plate.auras, "no debuff container on " .. token)
	local A = dofile("Tools/regression/auras_env.lua")
	env._units[token].debuffCount = count
	for key in pairs(container._groups) do
		A.Assign(env, container, key, count)
	end
	if plate.auraChip then
		A.Ghosts(plate.auraChip, count)
	end
	env.FireEvent("UNIT_AURA", token)
end

-- Cast(env, token, cast) starts a cast or channel on a unit and fires its start event.
function N.Cast(env, token, cast)
	local copy = {}
	for k, v in pairs(cast) do
		copy[k] = v
	end
	env._units[token].cast = copy
	env._units[token].castDuration = nil
	env.FireEvent(copy.channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", token)
end

local function updating(env)
	local out = {}
	for _, frame in ipairs(env._frames) do
		if frame:GetScript("OnUpdate") then
			out[#out + 1] = frame
		end
	end
	return out
end

-- Tick(env, dt) runs every OnUpdate once; Settle(env) runs them in 16 ms steps until none is left.
function N.Tick(env, dt)
	for _, frame in ipairs(updating(env)) do
		frame:GetScript("OnUpdate")(frame, dt or 0.016)
	end
end

function N.Settle(env)
	for _ = 1, 1000 do
		if #updating(env) == 0 then
			return
		end
		N.Tick(env, 0.016)
	end
	error("Settle: an OnUpdate kept running for 1000 frames")
end

function N.Target(env, token)
	env._targetUnit = token
	env._target = token ~= nil
	env.FireEvent("PLAYER_TARGET_CHANGED")
end

function N.Focus(env, token)
	env._focusUnit = token
	env.FireEvent("PLAYER_FOCUS_CHANGED")
end

-- Calls(frame, method) -> the recorded calls of one method on a stub frame, oldest first.
function N.Calls(frame, method)
	local out = {}
	for _, call in ipairs(frame._calls) do
		if call.method == method then
			out[#out + 1] = call.args
		end
	end
	return out
end

function N.Last(frame, method)
	local calls = N.Calls(frame, method)
	return calls[#calls]
end

-- Color(name) -> r, g, b of a token, through the loaded core.
function N.Same(a, b)
	return math.abs(a - b) < 1e-6
end

function N.SameColor(r1, g1, b1, r2, g2, b2)
	return N.Same(r1, r2) and N.Same(g1, g2) and N.Same(b1, b2)
end

return N
