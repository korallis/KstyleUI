-- test-unitframes-castbar-first-show.lua: AGENTS.md's Draw on first show for the unit frames' cast bars under Medallions and Frames. Each cast bar is laid out while hidden and shows when a cast starts, so on the player's, target's and focus's first cast after login, on the next cast, after the HUD style is switched and back, after a layout switch and on a cast that starts in combat, every shown cast bar draws every shown texture: none is left with an invalid rect.
local U = dofile("Tools/regression/unitframes_env.lua")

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

local CASTERS = { "player", "target", "focus" }
local casts = 0

local function Bars(ns, unit)
	local out = {}
	for _, list in ipairs({ ns.CastBars.Get(unit) or {}, ns.CastBars.Inline(unit) or {} }) do
		for _, cb in ipairs(list) do
			if cb.frame:IsVisible() then out[#out + 1] = cb end
		end
	end
	return out
end

local function Cast(env, K, ns, what)
	for _, unit in ipairs(CASTERS) do
		casts = casts + 1
		local start = casts * 10000
		env._units[unit].cast = { name = "Frostbolt", texture = 135846, start = start, finish = start + 2500, spellID = 116, barID = casts }
		env.FireEvent("UNIT_SPELLCAST_START", unit, "Cast-" .. casts, 116, casts)
		env.RunTimers()
		local shown = Bars(ns, unit)
		assert(#shown > 0, what .. ": " .. unit .. "'s cast bar shows")
		for _, cb in ipairs(shown) do
			local undrawn = Undrawn(cb.frame, {})
			local first = undrawn[1]
			assert(#undrawn == 0, what .. ": " .. unit .. "'s cast bar shows " .. #undrawn .. " textures with an invalid rect, not drawn, the first "
				.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when the bar shows")
		end
		env._units[unit].cast = nil
		env.FireEvent("UNIT_SPELLCAST_STOP", unit, "Cast-" .. casts, 116, casts)
		env.RunTimers()
		U.W.Settle(env)
		for _, cb in ipairs(Bars(ns, unit)) do assert(cb.empty, what .. ": " .. unit .. "'s cast bar hides once the cast ends") end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns = U.New({ frames = style == "frames" })
	assert(K.HudStyle.Current() == style, "the HUD is in " .. style)
	U.SetUnit(env, "target", { name = "Kodo", level = 32, health = 18250, healthMax = 36500, reaction = 2, canAttack = true })
	U.SetUnit(env, "focus", { name = "Ogre", level = 33, health = 100, healthMax = 200, reaction = 2, canAttack = true })
	env.SetTarget(true)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
	Cast(env, K, ns, style .. ", the first cast after login")
	Cast(env, K, ns, style .. ", the next cast")
	local other = style == "frames" and "medallions" or "frames"
	K.Options.Write("HudStyle", "style", other)
	env.RunTimers()
	Cast(env, K, ns, style .. ", after switching to " .. other)
	K.Options.Write("HudStyle", "style", style)
	env.RunTimers()
	Cast(env, K, ns, style .. ", after switching back")
	for _, preset in ipairs({ "Tank", "Birg", "DPS" }) do
		K.Options.Write("Layout", "preset", preset)
		env.RunTimers()
		Cast(env, K, ns, style .. ", after the " .. preset .. " layout")
	end
	env.SetCombat(true)
	env.RunTimers()
	Cast(env, K, ns, style .. ", a cast in combat")
	env.SetCombat(false)
	env.RunTimers()
end

print("unitframes cast bar first show ok")
