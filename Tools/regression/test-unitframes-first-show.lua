-- test-unitframes-first-show.lua: AGENTS.md's Draw on first show for the unit frames under Medallions and Frames. At login the player's frame, and on its first show each frame the unit watch shows (target, target of target, focus, focus target, pet, five bosses), shows no texture with an invalid rect: the scrim, caption rule and badge disc shown after their layout, the medallion's sheen and low-health ring, and every piece a frame laid out while its unit was absent. So do the frames shown again after a restyle while hidden, out of combat and in combat with no anchoring the game blocks in lockdown, at motion Full, Calm and Off, the player and target restyled at Off and back to Full, and every frame after a reload with all its units there. A protected frame shown in combat draws its open children at once and its own textures once combat ends.
local U = dofile("Tools/regression/unitframes_env.lua")

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it, and unitframes_env shows a frame only while its unit exists.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

-- In game a secure button and every frame above it report protected, and in lockdown the game blocks anchoring a
-- protected frame or a region one owns (docs/ORNAMENT-SPEC.md, Combat lockdown). Lockdown models both.
local KINDS = { "player", "target", "targettarget", "focus", "focustarget", "pet", "boss" }
local ANCHORING = { SetPoint = true, SetAllPoints = true, ClearAllPoints = true, SetSize = true, SetWidth = true, SetHeight = true }
local REGIONS = { Texture = true, FontString = true, MaskTexture = true, Line = true }
local function Protected()
	return true, true
end
local recording = {}

local function Lockdown(env, ns)
	for _, kind in ipairs(KINDS) do
		for _, view in ipairs(ns.Frames.Get(kind).views) do
			local frame = view.button
			while frame and frame ~= env.UIParent do
				frame.IsProtected = Protected
				frame = frame:GetParent()
			end
		end
	end
	env._blockedAnchors = {}
	local meta = getmetatable(env.UIParent)
	if recording[meta] then return end
	recording[meta] = true
	local index = meta.__index
	meta.__index = function(object, key)
		local method = index(object, key)
		if not ANCHORING[key] or type(method) ~= "function" then return method end
		return function(self, ...)
			local e = self._env
			if e and e._blockedAnchors and e.InCombatLockdown() then
				local owner = REGIONS[self._type] and self._parent or self
				if owner and rawget(owner, "IsProtected") == Protected then
					e._blockedAnchors[#e._blockedAnchors + 1] = tostring(self._type) .. ":" .. key
				end
			end
			return method(self, ...)
		end
	end
end

local UNITS = {
	target = { name = "Kodo", level = 32, health = 3650, healthMax = 36500, reaction = 2, canAttack = true },
	targettarget = { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" },
	focus = { name = "Ogre", level = 33, health = 100, healthMax = 200, reaction = 2, canAttack = true, classification = "elite" },
	focustarget = { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" },
	pet = { name = "Wolf", level = 58, health = 450, healthMax = 900, reaction = 5 },
}
for i = 1, 5 do
	UNITS["boss" .. i] = { name = "Boss " .. i, level = 63, health = 9000, healthMax = 9000, reaction = 2, canAttack = true, classification = "worldboss" }
end

local function Acquire(env)
	for unit, fields in pairs(UNITS) do
		local copy = {}
		for key, value in pairs(fields) do copy[key] = value end
		U.SetUnit(env, unit, copy)
	end
	env.SetTarget(true)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.FireEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
	env.FireEvent("UNIT_PET", "player")
	env.RunTimers()
end

local function Gone(env)
	for unit in pairs(UNITS) do U.SetUnit(env, unit, nil) end
	env.SetTarget(false)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.FireEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
	env.RunTimers()
end

local function Drawn(env, K, ns, kinds, what)
	for _, kind in ipairs(kinds) do
		local uf = ns.Frames.Get(kind)
		for _, view in ipairs(uf.views) do assert(view.button:IsVisible(), kind .. " shows " .. what) end
		local undrawn = Undrawn(uf.holder, {})
		local first = undrawn[1]
		assert(#undrawn == 0, kind .. " " .. what .. ": " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first "
			.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
	assert(#env._blockedAnchors == 0, what .. ": the game blocks " .. #env._blockedAnchors .. " anchoring calls made in lockdown on a protected frame or its regions, the first "
		.. tostring(env._blockedAnchors[1]) .. "; queue them for the end of combat")
end

local SHOWN = { "target", "targettarget", "focus", "focustarget", "pet", "boss" }
for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns = U.New({ frames = style == "frames" })
	Lockdown(env, ns)
	assert(K.HudStyle.Current() == style, "the HUD is in " .. style)
	for _, kind in ipairs(SHOWN) do
		assert(not ns.Frames.Get(kind).views[1].button:IsVisible(), style .. ": " .. kind .. " is hidden at login with no unit")
	end
	Drawn(env, K, ns, { "player" }, style .. ", at login")
	Acquire(env)
	Drawn(env, K, ns, SHOWN, style .. ", on its first show")
	for _, level in ipairs({ "full", "calm", "off" }) do
		K.Options.Write("Medallions", "motion", level)
		env.RunTimers()
		for _, combat in ipairs({ false, true }) do
			Gone(env)
			K.Options.Write("UnitFrames", "target.healthText", "percent")
			env.RunTimers()
			K.Options.Write("UnitFrames", "target.healthText", "both")
			env.RunTimers()
			if combat then env.SetCombat(true) end
			Acquire(env)
			Drawn(env, K, ns, SHOWN, style .. ", shown again at motion " .. level .. (combat and " in combat" or "") .. " after a restyle while hidden")
			Drawn(env, K, ns, { "player" }, style .. ", the player's frame at motion " .. level .. (combat and " in combat" or ""))
			if combat then env.SetCombat(false) end
		end
	end
	for _, kind in ipairs({ "player", "target" }) do
		K.Options.Write("UnitFrames", kind .. ".healthText", "percent")
		env.RunTimers()
	end
	K.Options.Write("Medallions", "motion", "full")
	env.RunTimers()
	Drawn(env, K, ns, { "player", "target" }, style .. ", restyled at motion Off and back to Full")
end
-- A reload with every unit there: the unit watch shows each frame before its first layout.
for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns = U.New({ frames = style == "frames", before = function(e)
		for unit, fields in pairs(UNITS) do
			local copy = {}
			for key, value in pairs(fields) do copy[key] = value end
			e._units[unit] = copy
		end
	end })
	Lockdown(env, ns)
	env.SetTarget(true)
	env.RunTimers()
	Drawn(env, K, ns, KINDS, style .. ", after a reload with every unit there")
end
-- A protected frame shown in combat: its open children draw at once, its own textures once combat ends.
do
	local env, K, ns = U.New({})
	Lockdown(env, ns)
	local frame = env.CreateFrame("Frame", nil, env.UIParent)
	frame.IsProtected = Protected
	frame:SetSize(40, 40)
	frame:SetPoint("CENTER")
	frame:Hide()
	local own, child = frame:CreateTexture(nil, "ARTWORK"), env.CreateFrame("Frame", nil, frame)
	local inner = child:CreateTexture(nil, "ARTWORK")
	own:SetAllPoints(frame)
	child:SetAllPoints(frame)
	inner:SetAllPoints(child)
	env.SetCombat(true)
	frame:Show()
	K.Widgets.ReanchorWhenMovable(frame)
	assert(inner:IsRectValid(), "in combat a protected frame's open child draws at once")
	assert(not own:IsRectValid() and #env._blockedAnchors == 0, "its own texture waits, with no anchoring the game blocks: " .. tostring(env._blockedAnchors[1]))
	env.SetCombat(false)
	assert(own:IsRectValid(), "and draws once combat ends")
end
print("ok unitframes first show: the player's frame at login and every frame the unit watch shows draw each texture, also after a restyle while hidden, in and out of combat with nothing the game blocks, at every motion level")
