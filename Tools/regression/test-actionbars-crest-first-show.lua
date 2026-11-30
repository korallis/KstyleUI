-- test-actionbars-crest-first-show.lua: AGENTS.md's Draw on first show for the Medallions crest: for every class, no shown texture under the crest hub has an invalid rect on its first show, each time it shows again (Show the crest Off or Minimal and back, Frames and back, Free with its element hidden and shown, shown only in combat) or through its own states (Seat the crest, each motion level, a target, combat, the rail's icons, the hunter's pet out, dead and gone), a hub shown again while auras are secret raises no error, laying it out again never reads the engine's aura buttons, and the hunter's active Rapid Fire draws its crown and seat backing, whether its buff arrives with auras readable or secret, and hides them when the buff ends.
local R = dofile("Tools/regression/ranged_env.lua")
local Slots = R.Slots

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- The owner's in-game reading of 2026-11-27 on the setup's Your addons step: a texture anchored while it or a parent was
-- hidden read IsRectValid false and was not drawn when it showed. stubs/wow.lua models it. The walk reads as the
-- engine, so it also sees the addon's textures inside the engine's aura buttons while auras are secret.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

-- AGENTS.md: never read state back from the engine's aura buttons. aura_slots.lua marks each one with _shownAspect.
local WALK = { CanBeAccessedInContext = true, IsProtected = true, GetRegions = true, GetChildren = true, GetNumPoints = true, GetPoint = true, IsRectValid = true }
local function Buttons(frame, into)
	if rawget(frame, "_shownAspect") then into[#into + 1] = frame end
	for _, child in ipairs({ frame:GetChildren() }) do Buttons(child, into) end
	return into
end

for _, class in ipairs(CLASSES) do
	local env, K, ns = R.New(class, { trinket = true })
	local hub = ns.Slab.hub
	local function Drawn(what, hidden)
		env.RunTimers()
		assert(hub:IsVisible() == not hidden, class .. ": the crest is " .. (hidden and "hidden" or "shown") .. " " .. what)
		local undrawn = Slots.Engine(env, Undrawn, hub, {})
		local first = undrawn[1]
		assert(#undrawn == 0, class .. " " .. what .. ": " .. #undrawn .. " shown textures under the crest have an invalid rect and are not drawn, the first "
			.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	end
	Drawn("on its first show")

	local buttons, from = Slots.Engine(env, Buttons, hub, {}), {}
	for _, button in ipairs(buttons) do from[button] = #button._calls end
	for _, look in ipairs({ "off", "minimal" }) do
		K.Options.Write("Crest", "look", look)
		env.RunTimers()
		K.Options.Write("Crest", "look", "full")
		Drawn("shown Full again after " .. look)
	end
	for _, button in ipairs(buttons) do
		for i = from[button] + 1, #button._calls do
			local method = button._calls[i].method
			assert(not WALK[method], class .. ": the crest shown again calls " .. method .. " on the engine's aura button")
		end
	end
	K.Options.Write("Crest", "look", "minimal")
	Drawn("shown Minimal")
	K.Options.Write("Crest", "look", "full")
	K.Options.Write("HudStyle", "style", "frames")
	Drawn("under Frames", true)
	K.Options.Write("HudStyle", "style", "medallions")
	Drawn("back under Medallions")

	K.Options.Write("ActionBars", "seatedCrest", false)
	Drawn("with Seat the crest off")
	K.Options.Write("ActionBars", "seatedCrest", true)
	Drawn("with Seat the crest on again")
	for _, level in ipairs({ "off", "calm", "full" }) do
		K.Options.Write("Medallions", "motion", level)
		Drawn("at motion " .. level)
	end
	K.Options.Write("ActionBars", "crestRailIcons", false)
	Drawn("with Spell icons on the rail off")
	K.Options.Write("ActionBars", "crestRailIcons", true)
	Drawn("with Spell icons on the rail on again")
	env.SetTarget(true)
	Drawn("with a target")
	env.SetCombat(true)
	Drawn("in combat")
	env.SetCombat(false)
	env.SetTarget(false)
	Drawn("after combat")

	if class == "HUNTER" then
		env._pet = { max = 100, missing = 0, mood = 3, focus = 50 }
		env.FireEvent("UNIT_PET", "player")
		Drawn("with the pet out")
		env._pet.dead = true
		env.FireEvent("UNIT_PET", "player")
		Drawn("with the pet dead")
		env._pet = nil
		env.FireEvent("UNIT_PET", "player")
		Drawn("with the pet gone")
	end

	K.Options.Write("Crest", "placement", "free")
	K.Options.Write("Crest", "rail", "free")
	Drawn("Free to move")
	K.Layout.Set("actionbars.crest", "shown", "never")
	Drawn("on a hidden element", true)
	K.Layout.Set("actionbars.crest", "shown", "always")
	Drawn("on its element shown again")
	K.Layout.Set("actionbars.crest", "shown", "combat")
	Drawn("out of combat on an In combat element", true)
	env.SetCombat(true)
	Drawn("shown by combat")
	assert(#env._blocked == 0, class .. ": a crest shown by combat makes no protected call: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	K.Layout.Set("actionbars.crest", "shown", "always")
	K.Options.Write("Crest", "rail", "crest")
	K.Options.Write("Crest", "placement", "slab")
	Drawn("back in the slab")

	-- Aura data turns secret during a boss pull before combat lockdown, and the engine's aura buttons then refuse addon calls.
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("Crest", "look", "off")
	env.RunTimers()
	K.Options.Write("Crest", "look", "full")
	Drawn("shown again while auras are secret")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Drawn("once auras read again")
	R.Clean(env, K)
end

-- The engine shows the Rapid Fire seat's and the crown's aura slots when the buff arrives, after the addon placed its
-- textures under them while they were hidden, so a crown or seat backing kept under a slot stays undrawn.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local function Lit(env, root)
	local lit = {}
	for _, t in ipairs(Slots.Engine(env, function(frame, into)
		local function Walk(f)
			for _, region in ipairs({ f:GetRegions() }) do
				if region:IsVisible() and region:GetObjectType() == "Texture" and region:GetEffectiveAlpha() > 0 then into[#into + 1] = region end
			end
			for _, child in ipairs({ f:GetChildren() }) do
				if child:IsVisible() then Walk(child) end
			end
		end
		Walk(frame)
		return into
	end, root, {})) do
		lit[tostring(t:GetTexture())] = true
	end
	return lit
end
for _, secret in ipairs({ false, true }) do
	local when = secret and "arriving while auras are secret" or "arriving"
	local env, K, ns = L.New("HUNTER", { known = { 13165, 883, 75, 19574, 3045, 19577, 14305 }, tree = 1, sigils = true })
	local r, ENAMEL = L.Rail(ns), tostring((K.Tokens.Texture("medEnamel")))
	L.Awake(env)
	assert(not Lit(env, r.crown)[ENAMEL], "the crown's enamel is hidden before Rapid Fire's buff")
	if secret then
		env._aurasSecret = true
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	end
	L.Cast(env, 3045)
	L.Auras(env, { { 3045, 15 } })
	env.RunTimers()
	assert(r.owner == r.made.rapid, "Rapid Fire owns the crown with its buff " .. when)
	for what, root in pairs({ crown = r.crown, ["Rapid Fire seat"] = r.made.rapid }) do
		local undrawn = Slots.Engine(env, Undrawn, root, {})
		assert(#undrawn == 0, "Rapid Fire's buff " .. when .. ": " .. #undrawn .. " shown textures under the " .. what
			.. " have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
	end
	assert(Lit(env, r.crown)[ENAMEL], "the crown's enamel shows with Rapid Fire's buff " .. when)
	L.Auras(env, {})
	env.RunTimers()
	assert(not Lit(env, r.crown)[ENAMEL], "the crown's enamel hides when Rapid Fire's buff " .. when .. " ends")
	R.Clean(env, K)
end
print("crest first show ok")
