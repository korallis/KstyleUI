-- test-unitframes-line-first-show.lua: AGENTS.md's Draw on first show for the thin-line frames. The target, pet and target of target are laid out while hidden; each one acquired after login, out of combat and in combat, at motion Full, Calm and Off, shows no texture with an invalid rect, and neither does a frame shown again after Thin-line frames is switched on while it was hidden, or one laid out again while hidden by a restyle.
local U = dofile("Tools/regression/unitframes_env.lua")

local env, K, ns = U.New()

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local UNITS = {
	target = { name = "Kodo", level = 32, health = 18250, healthMax = 36500, reaction = 2, canAttack = true },
	pet = { name = "Wolf", level = 58, health = 450, healthMax = 900, reaction = 5 },
	targettarget = { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" },
}
local KINDS = { "target", "pet", "targettarget" }

local function Gone()
	U.SetUnit(env, "targettarget", nil)
	U.SetUnit(env, "pet", nil)
	U.SetUnit(env, "target", nil)
	env.SetTarget(false)
	env.RunTimers()
end

local function Acquire()
	for _, kind in ipairs(KINDS) do
		local fields = {}
		for key, value in pairs(UNITS[kind]) do fields[key] = value end
		U.SetUnit(env, kind, fields)
	end
	env.SetTarget(true)
	env.RunTimers()
end

local function Drawn(what)
	for _, kind in ipairs(KINDS) do
		local uf = ns.Frames.Get(kind)
		local view = uf.views[1]
		assert(view.form == "line" and view.button:IsVisible(), kind .. " shows as a line frame " .. what)
		local undrawn = Undrawn(uf.holder, {})
		local first = undrawn[1]
		assert(#undrawn == 0, kind .. " " .. what .. ": " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first "
			.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	end
end

-- Switched on while the three frames are hidden.
Gone()
K.Options.Write("UnitFrames", "lineFrames", true)
env.RunTimers()
for _, kind in ipairs(KINDS) do
	assert(not ns.Frames.Get(kind).views[1].button:IsVisible(), kind .. " is hidden with no unit")
end
Acquire()
Drawn("acquired after Thin-line frames came on")
noErrors("first show")

for _, level in ipairs({ "full", "calm", "off" }) do
	K.Options.Write("Medallions", "motion", level)
	env.RunTimers()
	for _, combat in ipairs({ false, true }) do
		Gone()
		K.Options.Write("UnitFrames", "target.healthText", "percent")
		env.RunTimers()
		K.Options.Write("UnitFrames", "target.healthText", "both")
		env.RunTimers()
		if combat then env.SetCombat(true) end
		Acquire()
		Drawn("acquired at motion " .. level .. (combat and " in combat" or " out of combat") .. " after a restyle while hidden")
		if combat then env.SetCombat(false) end
		noErrors("motion " .. level)
	end
end

-- Laid out once while shown: a second show needs nothing new and stays drawn.
Gone()
Acquire()
Drawn("shown again")
noErrors("shown again")

print("ok unitframes line first show: target, pet and target of target draw every texture when they show")
