-- unitframes_env.lua: load the core and KstyleUI_UnitFrames into a stub environment with fake units.
--
--   local U = dofile("Tools/regression/unitframes_env.lua")
--   local env, K, ns = U.New()             -- core booted, the module loaded, PLAYER_LOGIN fired
--   U.SetUnit(env, "target", { name = "Wolf", health = 50, healthMax = 200 })
--   env.SetTarget(true)
--
-- Units live in env._units[unit]. UnitHealth and UnitHealthPercent always return secrets, as on Forever;
-- UnitPower and UnitHealthMax return secrets while env._restricted is true. Fields a unit takes:
--   name, class (file name such as "MAGE"), level, health, healthMax, power, powerMax, powerType,
--   powerToken, isPlayer, reaction, dead, ghost, offline, tapDenied, classification, incoming, absorb,
--   race (file name such as "Dwarf"), sex (2 male, 3 female), secretIdentity (race, class and sex are secrets),
--   secretReaction (UnitReaction returns the reaction as a secret)
-- env._portraits[texture] is the unit SetPortraitTexture last drew there, and env._unmasked[texture] whether
-- it asked for the square, unmasked image.
-- U.Shown(fontString) gives the text a font string shows, with secrets revealed, so a test can check
-- what SetText or SetFormattedText drew without the module ever reading a secret.
local W = dofile("Tools/regression/widget_env.lua")
local TocFiles = dofile("Tools/regression/toc_files.lua")
local Load = dofile("Tools/regression/load_files.lua")

local U = { W = W }

local moduleFiles
function U.Files()
	if not moduleFiles then
		moduleFiles = {}
		for _, path in ipairs(TocFiles("%.lua$")) do
			if path:match("^KstyleUI_UnitFrames/") then
				moduleFiles[#moduleFiles + 1] = path
			end
		end
		assert(#moduleFiles > 0, "no KstyleUI_UnitFrames files found")
	end
	return moduleFiles
end

local POWER_TYPES = { MANA = 0, RAGE = 1, FOCUS = 2, ENERGY = 3, COMBO_POINTS = 4 }

-- Curves evaluate linearly between their points, as Enum.LuaCurveType.Linear does.
local function NewCurve()
	local curve = { points = {} }
	function curve:SetType(kind)
		self.kind = kind
	end
	function curve:AddPoint(x, y)
		self.points[#self.points + 1] = { x, y }
		table.sort(self.points, function(a, b)
			return a[1] < b[1]
		end)
	end
	function curve:Evaluate(x)
		local p = self.points
		if x <= p[1][1] then
			return p[1][2]
		end
		for i = 2, #p do
			if x <= p[i][1] then
				local a, b = p[i - 1], p[i]
				return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
			end
		end
		return p[#p][2]
	end
	return curve
end

-- Colour curves evaluate linearly between colour points. The result is a colour object, as the game's
-- LuaCurveEvaluatedResult is; through UnitHealthPercent its channels are secrets.
local function NewColorCurve()
	local curve = { points = {}, color = true }
	function curve:SetType(kind)
		self.kind = kind
	end
	function curve:AddPoint(x, color)
		self.points[#self.points + 1] = { x, color }
		table.sort(self.points, function(a, b)
			return a[1] < b[1]
		end)
	end
	function curve:EvaluateUnpacked(x)
		local p = self.points
		local function unpackColor(c)
			return c.r, c.g, c.b, c.a or 1
		end
		if x <= p[1][1] then
			return unpackColor(p[1][2])
		end
		for i = 2, #p do
			if x <= p[i][1] then
				local a, b = p[i - 1], p[i]
				local t = (x - a[1]) / (b[1] - a[1])
				local ar, ag, ab, aa = unpackColor(a[2])
				local br, bg, bb, ba = unpackColor(b[2])
				return ar + (br - ar) * t, ag + (bg - ag) * t, ab + (bb - ab) * t, aa + (ba - aa) * t
			end
		end
		return unpackColor(p[#p][2])
	end
	return curve
end

local function ColorResult(wrap, r, g, b, a)
	local c = { r = wrap(r), g = wrap(g), b = wrap(b), a = wrap(a) }
	function c:GetRGBA()
		return self.r, self.g, self.b, self.a
	end
	function c:GetRGB()
		return self.r, self.g, self.b
	end
	return c
end

-- InstallTooltip(env) adds GameTooltip and Blizzard's unit frame tooltip helpers as Forever has them (wow-ui-source
-- 9dc84f0). GameTooltip_SetDefaultAnchor gives the tooltip its owner, which clears it, then reads
-- SharedTooltipDefaultContainer's point and anchors the tooltip there (Blizzard_SharedXML/SharedTooltipTemplates.lua:87-114;
-- the corner arithmetic between is left out, its dependencies kept); SetUnit writes the unit's lines, here its name,
-- and answers whether the unit exists. UnitFrame_OnEnter runs UnitFrame_UpdateTooltip, which adds a blank line and the UNIT_POPUP_RIGHT_CLICK hint
-- under the unit and makes itself the owner's UpdateTooltip (Blizzard_UnitFrame/Mainline/UnitFrame.lua:387-408).
-- U.TooltipTick runs that refresh as GameTooltip_OnUpdate does; U.Tooltip reads what the tooltip shows.
function U.InstallTooltip(env)
	env.UNIT_POPUP_RIGHT_CLICK = "<Right click for Frame Settings>"
	local tip = { _lines = {}, _shown = false }
	function tip:SetOwner(owner)
		self._owner, self._unit, self._lines = owner, nil, {}
	end
	function tip:GetOwner()
		return self._owner
	end
	function tip:SetPoint(point, relativeTo)
		self._point = { point, relativeTo }
	end
	function tip:SetUnit(token)
		local u = env._units[token]
		self._unit, self._lines = u and token, { u and u.name }
		return u ~= nil
	end
	function tip:AddLine(text)
		self._lines[#self._lines + 1] = text
	end
	function tip:Show()
		self._shown = true
	end
	function tip:FadeOut()
		self._shown = false
	end
	env.GameTooltip = tip
	local container = {}
	function container:GetPoint()
		return "BOTTOMRIGHT", env.UIParent, "BOTTOMRIGHT", -95, 110
	end
	env.SharedTooltipDefaultContainer = container
	function env.GameTooltip_SetDefaultAnchor(tooltip, parent)
		tooltip:SetOwner(parent, "ANCHOR_NONE")
		local point = env.SharedTooltipDefaultContainer:GetPoint(1)
		tooltip:SetPoint(point, env.SharedTooltipDefaultContainer)
	end
	function env.GameTooltip_AddBlankLineToTooltip(tooltip)
		tooltip:AddLine(" ")
	end
	function env.GameTooltip_AddInstructionLine(tooltip, text)
		tooltip:AddLine(text)
	end
	function env.UnitFrame_UpdateTooltip(frame)
		env.GameTooltip_SetDefaultAnchor(tip, frame)
		if tip:SetUnit(frame.unit, frame.hideStatusOnTooltip) then
			env.GameTooltip_AddBlankLineToTooltip(tip)
			env.GameTooltip_AddInstructionLine(tip, env.UNIT_POPUP_RIGHT_CLICK)
			tip:Show()
			frame.UpdateTooltip = env.UnitFrame_UpdateTooltip
		else
			frame.UpdateTooltip = nil
		end
	end
	function env.UnitFrame_OnEnter(frame)
		env.UnitFrame_UpdateTooltip(frame)
	end
	function env.UnitFrame_OnLeave(frame)
		frame.UpdateTooltip = nil
		tip:FadeOut()
	end
end

-- Tooltip(env, tooltip) -> the unit the tooltip shows, nil while it is closed, and its lines, top first. The tooltip is
-- GameTooltip unless a test passes the stand-in itself, as it does while GameTooltip is taken away.
function U.Tooltip(env, tooltip)
	local tip = tooltip or env.GameTooltip
	if not tip._shown then
		return nil, {}
	end
	local lines = {}
	for i, text in ipairs(tip._lines) do
		lines[i] = text
	end
	return tip._unit, lines
end

-- TooltipTick(env) refreshes the open tooltip as GameTooltip_OnUpdate does: through its owner's UpdateTooltip. With no
-- GameTooltip there is no tick.
function U.TooltipTick(env)
	local tip = env.GameTooltip
	local owner = tip and tip._shown and tip:GetOwner()
	if owner and owner.UpdateTooltip then
		owner:UpdateTooltip()
	end
end

-- Install(env) adds the unit API fakes to an environment before the core loads.
function U.Install(env)
	env._units = {
		player = {
			name = "Tester", class = "HUNTER", level = 60, health = 3120, healthMax = 3980,
			power = 2000, powerMax = 4000, powerType = 0, powerToken = "MANA", isPlayer = true, reaction = 5,
		},
	}
	env._restricted = false
	env._watched = {}
	env._portraits = {}
	env._unmasked = {}

	local function unitOf(token)
		return env._units[token]
	end

	local function secretWhen(restricted, value)
		if restricted and value ~= nil then
			return env.Secret(value)
		end
		return value
	end

	function env.UnitExists(token)
		return unitOf(token) ~= nil
	end
	-- UnitIsUnit(a, b): the same unit table under both tokens; secret while env._secretCompare is set, as a restricted
	-- comparison is in the game.
	function env.UnitIsUnit(a, b)
		local u = unitOf(a)
		return secretWhen(env._secretCompare, u ~= nil and u == unitOf(b))
	end
	function env.UnitName(token)
		local u = unitOf(token)
		if u then
			return secretWhen(u.secretName, u.name), nil
		end
	end
	function env.UnitClass(token)
		local u = unitOf(token)
		if u and u.class then
			local file = u.class
			local secret = u.secretClass or u.secretIdentity
			return secretWhen(secret, file:sub(1, 1) .. file:sub(2):lower()), secretWhen(secret, file), 1
		end
	end
	function env.UnitRace(token)
		local u = unitOf(token)
		if u and u.race then
			return secretWhen(u.secretIdentity, u.race), secretWhen(u.secretIdentity, u.race), 1
		end
	end
	function env.UnitSex(token)
		local u = unitOf(token)
		return secretWhen(u and u.secretIdentity, u and u.sex or 1)
	end
	env.C_Secrets = env.C_Secrets or {}
	function env.C_Secrets.ShouldUnitIdentityBeSecret(token)
		local u = unitOf(token)
		return u ~= nil and u.secretIdentity == true
	end
	function env.UnitLevel(token)
		local u = unitOf(token)
		return u and u.level or 0
	end
	function env.UnitEffectiveLevel(token)
		return env.UnitLevel(token)
	end
	function env.UnitClassification(token)
		local u = unitOf(token)
		return u and u.classification or "normal"
	end
	function env.UnitIsPlayer(token)
		local u = unitOf(token)
		return u ~= nil and u.isPlayer == true
	end
	function env.UnitReaction(token)
		local u = unitOf(token)
		return secretWhen(u and u.secretReaction, u and u.reaction)
	end
	function env.UnitIsDeadOrGhost(token)
		local u = unitOf(token)
		return u ~= nil and (u.dead == true or u.ghost == true)
	end
	function env.UnitIsGhost(token)
		local u = unitOf(token)
		return u ~= nil and u.ghost == true
	end
	function env.UnitIsConnected(token)
		local u = unitOf(token)
		return u ~= nil and u.offline ~= true
	end
	function env.UnitIsTapDenied(token)
		local u = unitOf(token)
		return u ~= nil and u.tapDenied == true
	end
	function env.UnitHealth(token)
		local u = unitOf(token)
		return env.Secret(u and u.health or 0)
	end
	function env.UnitGetTotalAbsorbs(token)
		local u = unitOf(token)
		return env.Secret(u and u.absorb or 0)
	end
	function env.UnitHealthMax(token)
		local u = unitOf(token)
		return secretWhen(env._restricted, u and u.healthMax or 0)
	end
	function env.UnitHealthPercent(token, _, curve)
		local u = unitOf(token)
		local share = 0
		if u and u.healthMax and u.healthMax > 0 then
			share = u.health / u.healthMax
		end
		if curve and curve.color then
			return ColorResult(env.Secret, curve:EvaluateUnpacked(share))
		end
		return env.Secret(curve and curve:Evaluate(share) or share)
	end
	function env.UnitCreatureType(token)
		local u = unitOf(token)
		if u and u.creature then
			return secretWhen(u.secretCreature, u.creature), 1
		end
	end
	env._creatureTypes = { "Beast", "Dragonkin", "Demon", "Elemental", "Giant", "Undead", "Humanoid", "Critter", "Mechanical", "Not specified", "Totem", "Non-combat Pet", "Gas Cloud", "Wild Pet", "Aberration" }
	env.C_CreatureInfo = env.C_CreatureInfo or {}
	function env.C_CreatureInfo.GetCreatureTypeIDs()
		local ids = {}
		for id in ipairs(env._creatureTypes) do ids[#ids + 1] = id end
		return ids
	end
	function env.C_CreatureInfo.GetCreatureTypeInfo(id)
		return { id = id, name = env._creatureTypes[id] }
	end
	-- Stances and forms: env._forms is a list of { spellID, name }; env._form the active index, 0 for none.
	env._forms, env._form = {}, 0
	function env.GetShapeshiftForm()
		return env._form
	end
	function env.GetShapeshiftFormInfo(index)
		local form = env._forms[index]
		if form then
			return 136000 + index, index == env._form, true, form[1]
		end
	end
	env._spec = nil
	env.C_Spell = env.C_Spell or {}
	env.C_Spell.GetSpellName = function(spellID)
		for _, form in ipairs(env._forms) do
			if form[1] == spellID then
				return form[2]
			end
		end
	end
	env.C_SpecializationInfo = {
		GetSpecialization = function()
			return env._spec and 1 or nil
		end,
		GetSpecializationInfo = function(index)
			if index == 1 and env._spec then
				return 71, env._spec, "", 132355, "DAMAGER"
			end
		end,
	}
	function env.UnitPowerType(token)
		local u = unitOf(token)
		if u then
			return u.powerType or 0, u.powerToken or "MANA"
		end
	end
	function env.UnitPower(token, powerType)
		local u = unitOf(token)
		local value = u and u.power or 0
		if powerType and u and u.powers and u.powers[powerType] then
			value = u.powers[powerType]
		end
		return secretWhen(env._restricted, value)
	end
	function env.UnitPowerMax(token, powerType)
		local u = unitOf(token)
		local value = u and u.powerMax or 0
		if powerType and u and u.powerMaxes and u.powerMaxes[powerType] then
			value = u.powerMaxes[powerType]
		end
		return secretWhen(env._restricted, value)
	end
	function env.UnitPowerPercent(token, powerType, _, curve)
		local u = unitOf(token)
		local share = 0
		if u and u.powerMax and u.powerMax > 0 then
			share = u.power / u.powerMax
		end
		return secretWhen(env._restricted, curve and curve:Evaluate(share) or share)
	end
	dofile("Tools/regression/abbreviate_env.lua")(env)
	-- Unit watches show a frame while its unit exists, as SecureStateDriverManager does, and run the
	-- frame's OnShow and OnHide scripts on a change. They rescan with the state drivers.
	local function setVisible(frame, shown)
		local was = frame:IsShown()
		if shown then
			frame:Show()
		else
			frame:Hide()
		end
		local script = not shown and frame:GetScript("OnHide")
		if was ~= shown and script then
			script(frame)
		end
	end
	function env.RunUnitWatches()
		for frame in pairs(env._watched) do
			setVisible(frame, env.UnitExists(frame:GetAttribute("unit")))
		end
	end
	function env.RegisterUnitWatch(frame)
		env._watched[frame] = true
		setVisible(frame, env.UnitExists(frame:GetAttribute("unit")))
	end
	function env.UnregisterUnitWatch(frame)
		env._watched[frame] = nil
	end
	function env.SetPortraitTexture(texture, token, disableMasking)
		env._portraits[texture] = token
		env._unmasked[texture] = disableMasking == true
	end
	function env.GetClassAtlas(class)
		return "classicon-" .. tostring(class)
	end
	env.CLASS_ICON_TCOORDS = { HUNTER = { 0, 0.25, 0.25, 0.5 }, MAGE = { 0.25, 0.5, 0, 0.25 } }
	env.PowerBarColor = {
		MANA = { r = 0, g = 0, b = 1 },
		RAGE = { r = 1, g = 0, b = 0 },
		ENERGY = { r = 1, g = 1, b = 0 },
		FOCUS = { r = 1, g = 0.5, b = 0.25 },
	}
	env.Enum = env.Enum or {}
	env.Enum.LuaCurveType = { Linear = 0, Step = 1 }
	env.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
	env.Enum.PowerType = POWER_TYPES
	env.Enum.UnitHealAbsorbClampMode = { CurrentHealth = 0, MaximumHealth = 1 }
	env.C_CurveUtil = { CreateCurve = NewCurve, CreateColorCurve = NewColorCurve }
	env.C_Secrets = {
		ShouldAurasBeSecret = function()
			return env._restricted == true
		end,
	}
	function env.CreateUnitHealPredictionCalculator()
		local calc = { incoming = 0, absorb = 0 }
		function calc:GetIncomingHeals()
			return env.Secret(self.incoming), env.Secret(0), env.Secret(0), false
		end
		function calc:GetDamageAbsorbs()
			return env.Secret(self.absorb), self.over or false
		end
		function calc:SetIncomingHealClampMode(mode)
			self.clamp = mode
		end
		function calc:SetHealAbsorbClampMode(mode)
			self.healAbsorbClamp = mode
		end
		function calc:GetHealAbsorbs()
			return env.Secret(self.healAbsorb or 0), false
		end
		return calc
	end
	function env.UnitGetDetailedHealPrediction(token, _, calc)
		local u = unitOf(token)
		calc.incoming = u and u.incoming or 0
		calc.absorb = u and u.absorb or 0
		calc.over = u and u.overshield
		local clamp = u and (calc.healAbsorbClamp == 0 and u.health or calc.healAbsorbClamp == 1 and u.healthMax)
		calc.healAbsorb = u and math.min(u.healAbsorb or 0, clamp or math.huge) or 0
	end
	function env.UnitIsGroupLeader(token)
		local u = unitOf(token)
		return u ~= nil and u.leader or false
	end
	function env.UnitGroupRolesAssigned(token)
		local u = unitOf(token)
		return u and u.role or "NONE"
	end
	function env.UnitIsPVP(token)
		local u = unitOf(token)
		return u ~= nil and u.pvp or false
	end
	function env.UnitIsPVPFreeForAll(token)
		local u = unitOf(token)
		return u ~= nil and u.ffa == true
	end
	function env.UnitFactionGroup(token)
		local u = unitOf(token)
		return u and u.faction, u and u.faction
	end
	function env.UnitAffectingCombat(token)
		local u = unitOf(token)
		return u ~= nil and u.combat or false
	end
	function env.UnitCanAttack(_, token)
		local u = unitOf(token)
		return u ~= nil and u.canAttack == true
	end
	env._resting = false
	function env.IsResting()
		return env._resting
	end
	-- Threat: a unit's own status in u.threat, and the player's status on a unit in u.threatOn.
	function env.UnitThreatSituation(token, mob)
		if mob then
			local u = unitOf(mob)
			return u and u.threatOn
		end
		local u = unitOf(token)
		return u and u.threat
	end
	env.THREAT_COLORS = { [1] = { 1, 1, 0.47 }, [2] = { 1, 0.6, 0 }, [3] = { 1, 0, 0 } }
	function env.GetThreatStatusColor(status)
		local c = env.THREAT_COLORS[status] or { 0.69, 0.69, 0.69 }
		return c[1], c[2], c[3]
	end
	-- GetRaidTargetIndex is always secret, even its nil for an unmarked unit.
	function env.GetRaidTargetIndex(token)
		local u = unitOf(token)
		return env.Secret(u and u.marker)
	end
	env._comboPoints = 0
	function env.GetComboPoints(unit, target)
		assert(unit == "player" and target == "target", "GetComboPoints reads the player's points on the target")
		return secretWhen(env._restricted, env._comboPoints)
	end
	-- Casts: u.cast and u.channel = { name, text, texture, start, finish (ms), notInterruptible, spellID }.
	-- u.secretCast makes every cast value secret but isTradeSkill, which Forever never makes secret.
	env._time = 1
	function env.GetTime()
		return env._time
	end
	local function castValues(u, info)
		local function wrap(value)
			if u.secretCast and value ~= nil then
				return env.Secret(value)
			end
			return value
		end
		return wrap(info.name), wrap(info.text or info.name), wrap(info.texture), wrap(info.start), wrap(info.finish), wrap(info.notInterruptible or false), wrap(info.spellID)
	end
	function env.UnitCastingInfo(token)
		local u = unitOf(token)
		if not (u and u.cast) then
			return
		end
		local name, text, texture, start, finish, locked, spell = castValues(u, u.cast)
		return name, text, texture, start, finish, false, "Cast-1", locked, spell, u.cast.barID or 1, 0
	end
	function env.UnitChannelInfo(token)
		local u = unitOf(token)
		if not (u and u.channel) then
			return
		end
		local name, text, texture, start, finish, locked, spell = castValues(u, u.channel)
		return name, text, texture, start, finish, false, locked, spell, false, 0, u.channel.barID or 1
	end
	local function duration(u, info)
		local d = { start = info.start / 1000, finish = info.finish / 1000 }
		local function seconds(value)
			if u.secretCast then
				return env.Secret(value)
			end
			return value
		end
		function d:GetRemainingDuration()
			return seconds(math.max(0, self.finish - env._time))
		end
		function d:GetElapsedDuration()
			return seconds(math.max(0, env._time - self.start))
		end
		function d:GetTotalDuration()
			return seconds(self.finish - self.start)
		end
		if u.secretDuration then
			return env.Secret(d)
		end
		return d
	end
	function env.UnitCastingDuration(token)
		local u = unitOf(token)
		if u and u.nilDuration then
			return env.Secret(nil)
		end
		if u and u.cast then
			return duration(u, u.cast)
		end
	end
	function env.UnitChannelDuration(token)
		local u = unitOf(token)
		if u and u.channel then
			return duration(u, u.channel)
		end
	end
	env.Enum.StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }
	env.Enum.DurationTextBindingProperty = { RemainingDuration = 0, RemainingPercent = 1 }
	env.Enum.CustomAuraButtonDispelTypeTextureStyle = { Border = 0, BorderWithIcon = 1, Icon = 2, PreserveAsset = 3, CustomAsset = 4 }
	env.Enum.CustomAuraButtonDispelTypeStealableFilter = { Stealable = 0, NotStealable = 1 }
	function env.CreateColor(r, g, b, a)
		return { r = r, g = g, b = b, a = a or 1 }
	end
	U.InstallTooltip(env)

	-- A fake AuraContainer engine: CreateFrame("AuraContainer", ..., "CustomAuraContainerTemplate") returns a
	-- frame with the container's methods. AddAuraGroup makes a batch of aura buttons and runs initializeFrame
	-- on each, as the engine does; it lays out nothing, so a test or scene sizes the container as the flow layout
	-- would. The buttons refuse SetSize while auras are secret, as DenyTaintedAccessWhenAurasAreSecret does. Once a
	-- container has a group, the engine gives it the UntrustedLayoutScriptExecution forbidden aspect, and the game
	-- refuses an anchor onto it from any frame that lacks the aspect (Blizzard_CustomAuraContainer.lua, AddAuraGroup):
	-- an addon frame opts in with DisableUntrustedLayoutScriptsTemplate, or inherits the aspect from a parent that has
	-- it when it is created (the aura tiles are children of the engine's buttons). A texture or font string runs no layout
	-- script, so the stub lets one hang from an opted-in frame, but never straight from a container.
	env.AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
	env.AuraContainerSortMethod = { Default = 0, UnitFrameDebuff = 2, Expiration = 4, ExpirationOnly = 5 }
	env.AuraContainerSortDirection = { Normal = 0, Reverse = 1 }
	env._containers = {}
	local rawCreate = env.CreateFrame
	local LAYOUT_TEMPLATE = "DisableUntrustedLayoutScriptsTemplate"
	local function guard(object, region)
		for _, method in ipairs({ "SetPoint", "SetAllPoints" }) do
			local original = object[method]
			object[method] = function(self, ...)
				local relative = select(method == "SetPoint" and 2 or 1, ...)
				local refused = type(relative) == "table" and relative._layoutForbidden and not self._layoutForbidden
				if region then
					refused = refused and relative._groups ~= nil
				end
				if refused then
					error("Cannot anchor to a frame with the UntrustedLayoutScriptExecution aspect without it", 2)
				end
				return original(self, ...)
			end
		end
	end
	local function createFrame(frameType, name, parent, template)
		local frame = rawCreate(frameType, name, parent, template)
		frame._layoutForbidden = (template == LAYOUT_TEMPLATE or (type(parent) == "table" and parent._layoutForbidden)) or nil
		guard(frame)
		for _, maker in ipairs({ "CreateTexture", "CreateFontString", "CreateMaskTexture" }) do
			local make = frame[maker]
			if make then
				frame[maker] = function(...)
					local region = make(...)
					guard(region, true)
					return region
				end
			end
		end
		return frame
	end
	local function auraButton(parent)
		local button = createFrame("AuraButton", nil, parent)
		button._layoutForbidden = true
		button._aura = {}
		for _, method in ipairs({ "SetIcon", "SetDurationCooldown", "SetApplicationCount", "SetDurationText", "ClearDurationText", "ClearDispelTypeTextures", "AddPandemicRegion", "SetHideTooltipInCombat" }) do
			button[method] = function(self, ...)
				self._aura[method] = { ... }
			end
		end
		button.AddDispelTypeTexture = function(self, texture, options)
			self._aura.dispel = self._aura.dispel or {}
			table.insert(self._aura.dispel, texture)
			self._aura.dispelOptions = options
			self._aura.dispelFor = self._aura.dispelFor or {}
			self._aura.dispelFor[texture] = options
		end
		button.RemoveDispelTypeTexture = function(self, texture)
			for i, added in ipairs(self._aura.dispel or {}) do
				if added == texture then
					table.remove(self._aura.dispel, i)
					return
				end
			end
		end
		local setSize = button.SetSize
		button.SetSize = function(self, ...)
			if env.C_Secrets and env.C_Secrets.ShouldAurasBeSecret() then
				error("attempt to access a restricted aura button")
			end
			return setSize(self, ...)
		end
		return button
	end
	function env.CreateFrame(frameType, name, parent, template)
		if frameType ~= "AuraContainer" then
			return createFrame(frameType, name, parent, template)
		end
		assert(template == "CustomAuraContainerTemplate", "aura containers use CustomAuraContainerTemplate")
		local c = createFrame("Frame", name, parent, template)
		c._groups, c._order = {}, {}
		-- The engine's layout pass never sizes a container under one unit (AnchorUtil.ApplyFlowLayout's floor).
		c:SetSize(1, 1)
		env._containers[#env._containers + 1] = c
		function c:SetUnit(unit) self._unit = unit end
		function c:SetEnabled(on) self._enabled = on end
		function c:AddAuraGroup(key, filter, options)
			assert(not self._groups[key], "aura group " .. key .. " already exists")
			local group = { filter = filter, options = options, enabled = true, layout = options.layout, max = options.maxFrameCount, buttons = {} }
			self._groups[key] = group
			self._order[#self._order + 1] = key
			self._layoutForbidden = true
			self:_Acquire(key, 3)
		end
		-- _Acquire(key, n) makes the group's buttons up to n, as the engine's batched allocator does when more
		-- auras arrive; scenes call it to lay out a long row.
		function c:_Acquire(key, n)
			local group = self._groups[key]
			while #group.buttons < n do
				local button = auraButton(self)
				group.buttons[#group.buttons + 1] = button
				if group.options.initializeFrame then
					group.options.initializeFrame(button)
				end
			end
			return group.buttons
		end
		function c:SetAuraGroupEnabled(key, on) self._groups[key].enabled = on end
		function c:SetAuraGroupFilterString(key, filter) self._groups[key].filter = filter end
		function c:SetAuraGroupLayout(key, layout) self._groups[key].layout = layout end
		function c:SetAuraGroupMaxFrameCount(key, n) self._groups[key].max = n end
		function c:SetAuraGroupSortMethod(key, method, direction) self._groups[key].sort = { method, direction } end
		-- As GetInboundCandidateFilters validates: a table or nil, a non-negative maxDuration, boolean flags and spell ID maps.
		function c:SetAuraGroupCandidateFilters(key, candidates)
			assert(candidates == nil or type(candidates) == "table", "candidateFilters must be a table or nil")
			if candidates then
				assert(candidates.maxDuration == nil or type(candidates.maxDuration) == "number" and candidates.maxDuration >= 0, "maxDuration must be a non-negative number or nil")
				assert(candidates.isStealable == nil or type(candidates.isStealable) == "boolean", "isStealable must be a boolean or nil")
				for _, field in ipairs({ "includeSpellIDs", "excludeSpellIDs" }) do
					assert(candidates[field] == nil or type(candidates[field]) == "table", field .. " must be a table or nil")
				end
			end
			self._groups[key].candidates = candidates
			self._candidateCalls = (self._candidateCalls or 0) + 1
		end
		function c:SetFlowLayoutAnchorPoint(point) self._anchor = point end
		function c:SetFlowLayoutGrowthDirection(h, v) self._growth = { h, v } end
		function c:SetFlowLayoutMaximumLineSize(n) self._line = n end
		-- Aura slots (Blizzard_CustomAuraContainer.lua, AddAuraSlot): one engine button per slot, made and initialised
		-- at once and hidden until an aura fills it; a test shows it to stand in for a matching debuff.
		c._slots = {}
		function c:AddAuraSlot(key, filter, options)
			assert(type(key) == "string" and key ~= "" and not self._slots[key], "aura slot keys are unique non-empty strings")
			assert(type(filter) == "string" and (filter:find("HARMFUL", 1, true) or filter:find("HELPFUL", 1, true)), "invalid filter string " .. tostring(filter))
			local button = auraButton(self)
			button:Hide()
			self._slots[key] = { filter = filter, enabled = true, frame = button }
			self._layoutForbidden = true
			if options and options.initializeFrame then options.initializeFrame(button) end
			return button
		end
		function c:SetAuraSlotFilterString(key, filter) self._slots[key].filter = filter end
		function c:SetAuraSlotEnabled(key, on)
			assert(type(on) == "boolean", "enabled must be a boolean")
			self._slots[key].enabled = on
		end
		function c:GetAuraSlotFrame(key) return self._slots[key] and self._slots[key].frame end
		return c
	end

	-- Blizzard's frames that the module hides. Each is a stub frame on UIParent.
	for _, name in ipairs({ "PlayerFrame", "TargetFrame", "FocusFrame", "PetFrame", "BossTargetFrameContainer", "PlayerCastingBarFrame", "PetCastingBarFrame" }) do
		env.CreateFrame("Button", name, env.UIParent)
	end
	for i = 1, 5 do
		env.CreateFrame("Button", "Boss" .. i .. "TargetFrame", env.BossTargetFrameContainer)
	end
	U.Hook(env)
end

-- SetUnit(env, token, fields) creates or replaces a unit. nil removes it. Unit watches rescan.
function U.SetUnit(env, token, fields)
	env._units[token] = fields
	env.RunUnitWatches()
end

-- Hook(env) makes the stub's state-driver rescans, which SetTarget and SetCombat run, rescan unit watches too.
function U.Hook(env)
	local run = env.RunStateDrivers
	env.RunStateDrivers = function()
		run()
		env.RunUnitWatches()
	end
end

-- SizeEvents(env) makes SetSize run a frame's OnSizeChanged script, as the engine does when the size changes.
function U.SizeEvents(env)
	local create = env.CreateFrame
	env.CreateFrame = function(...)
		local frame = create(...)
		local setSize = frame.SetSize
		frame.SetSize = function(self, w, h)
			local ow, oh = self:GetSize()
			setSize(self, w, h)
			local script = self:GetScript("OnSizeChanged")
			if script and (ow ~= w or oh ~= h) then
				script(self, w, h)
			end
		end
		return frame
	end
end

-- New(opts) -> env, KstyleUI, ns. opts: the widget_env options, plus
--   enabled  false to leave the module switched off (default: on)
--   before   function(env, K) that runs after the saved data loads and before the module loads
--   login    false to stop before PLAYER_LOGIN
--   plate    true to save every frame's style as the classic plate, for the tests that pin the plate
--   lumen    true to save the player's and target's style as the older Lumen vitals line and sigil
--   frames   true to pick the Frames HUD style after the saved data loads (Medallions is the default)
U.KINDS = { "player", "target", "targettarget", "focus", "focustarget", "pet", "boss" }

-- Lockdown(env, ns) models combat lockdown for the unit frames. In game a secure button and every frame above it report
-- protected, so it hands each view's button and the frames above it to the widget kit's W.Lockdown, which records each
-- anchoring call the game would block in env._blockedAnchors while InCombatLockdown is true.
U.Protected = W.Protected

function U.Lockdown(env, ns)
	local frames = {}
	for _, kind in ipairs(U.KINDS) do
		for _, view in ipairs(ns.Frames.Get(kind).views) do
			local frame = view.button
			while frame and frame ~= env.UIParent do
				frames[#frames + 1] = frame
				frame = frame:GetParent()
			end
		end
	end
	W.Lockdown(env, frames)
end

-- DbVersion() -> the saved-data version the core runs at, read from Core/Migrations.lua. A profile saved at the current
-- version skips the migrations, so the older styles' saved settings stay as they are written.
function U.DbVersion()
	local file = assert(io.open("Core/Migrations.lua", "rb"))
	local source = file:read("*a")
	file:close()
	return tonumber(assert(source:match("Store%.DB_VERSION = (%d+)")))
end

-- Older(kind) -> the player's and target's settings before the column style became their default: the glass-texture
-- bars, class and reaction colours, the sigil's centred sockets, the plain cast lines. The classic plate and Lumen
-- tests pin these so they keep exercising the styles the column style left selectable.
-- The target's aura values sit in the Medallions rows and fan keys too, as migration 48 copies them for an older profile.
local GLASS = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"
function U.Older(kind)
	if kind == "player" then
		return { castbarCaps = false, castbarColor = "class", powerHeight = 5, healthColor = "class", healthTexture = GLASS, powerTexture = GLASS, fonts = { name = { size = 17 } } }
	end
	if kind == "target" then
		return {
			castbarCaps = false, castbarIcon = true, healthColor = "reaction", healthOrientation = "RIGHT", powerOrientation = "RIGHT",
			healthTexture = GLASS, powerTexture = GLASS, auraSize = 28, auraColumns = 14, auraSpacing = 2, auraPosition = "CENTER",
			rowsAuraSize = 28, rowsAuraColumns = 14, rowsAuraSpacing = 2, rowsAuraPosition = "CENTER", slabAuraSize = 28, slabAuraColumns = 14, slabAuraSpacing = 2,
			fonts = { name = { size = 17 }, cast = { size = 13 } },
		}
	end
	return {}
end

function U.New(opts)
	opts = opts or {}
	local setup = opts.setup
	opts.setup = function(env)
		U.Install(env)
		if setup then
			setup(env)
		end
	end
	local older = opts.plate or opts.lumen
	if opts.enabled ~= false or older then
		opts.saved = opts.saved or {
			version = older and U.DbVersion() or 2,
			profiles = { Default = { UnitFrames = { enabled = opts.enabled ~= false } } },
			characters = {},
		}
	end
	if older then
		local module = opts.saved.profiles.Default.UnitFrames
		for _, kind in ipairs(U.KINDS) do
			module[kind] = module[kind] or {}
			for key, value in pairs(U.Older(kind)) do
				if module[kind][key] == nil then
					module[kind][key] = value
				end
			end
			module[kind].style = opts.plate and "plate" or "lumen"
		end
	end
	opts.boot = false
	local env, K = W.New(opts)
	W.CoreEnv.LoadSaved(env)
	if opts.frames then
		K.Options.Write("HudStyle", "style", "frames")
	end
	if opts.before then
		opts.before(env, K)
	end
	Load(U.Files(), env)
	if opts.login ~= false then
		W.CoreEnv.Login(env)
		env.RunTimers()
	end
	return env, K, env._addons.KstyleUI_UnitFrames
end

local function reveal(env, value)
	if env.issecretvalue(value) then
		return env.Reveal(value)
	end
	return value
end

-- Shown(env, fontString) -> the text the font string shows now, secrets revealed.
function U.Shown(env, text)
	for i = #text._calls, 1, -1 do
		local call = text._calls[i]
		if call.method == "SetText" then
			local value = reveal(env, call.args[1])
			return value == nil and "" or (tostring(value):gsub("\226\128\137", ""))
		elseif call.method == "SetFormattedText" then
			local args = {}
			for j = 2, call.args.n do
				args[j - 1] = reveal(env, call.args[j])
			end
			return string.format(call.args[1], unpack(args, 1, call.args.n - 1))
		end
	end
	return ""
end

-- Value(env, bar) -> the value and range a status bar was given last, secrets revealed.
function U.Bar(env, bar)
	local value = W.LastCall(bar, "SetValue")
	local range = W.LastCall(bar, "SetMinMaxValues")
	return value and reveal(env, value[1]), range and reveal(env, range[1]), range and reveal(env, range[2])
end

return U
