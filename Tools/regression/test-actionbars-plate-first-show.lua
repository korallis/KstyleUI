-- test-actionbars-plate-first-show.lua: AGENTS.md's Draw on first show for the Medallions bar plates. After a reload under DPS the slab's plate round the joined bars 1 and 2, and under Birg each detached bar's own plate, shows no texture with an invalid rect; neither does a plate shown again after Frames and back, after bar 2 is switched off (bar 1 then wears its own plate) and on, or when Birg's bar 2, saved off, is switched on and builds its plate.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it. A plate is built hidden, so its nine-slice's edges and
-- centre are anchored to its corners while hidden.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Reload(layout, before)
	local first, kit = Suite.New(nil, 1920, 1080)
	local choice = kit.Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", layout
	assert(kit.Setup.Apply(choice), layout .. ": the setup applies")
	first.RunTimers()
	if before then
		before(first, kit)
		first.RunTimers()
	end
	first.FireEvent("PLAYER_LOGOUT")
	local env, K = Suite.New(CoreEnv.DeepCopy(first.KstyleUIDB), 1920, 1080)
	env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	env.RunTimers()
	return env, K, env._addons.KstyleUI_ActionBars
end

local function Drawn(env, K, plate, what)
	assert(plate and plate:IsVisible(), what .. ": the plate shows")
	local undrawn = Undrawn(plate, {})
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown plate textures have an invalid rect and are not drawn, the first "
		.. tostring(undrawn[1] and undrawn[1]:GetTexture()) .. "; anchor the plate's slice again when it shows")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Write(env, K, key, value)
	K.Options.Write("ActionBars", key, value)
	env.RunTimers()
end

do
	local env, K, ns = Reload("DPS")
	assert(K.Store.Module("ActionBars").slabApplied ~= "detached", "DPS joins bars 1 and 2 in the slab")
	Drawn(env, K, ns.Slab.frame, "DPS, after a reload")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(not ns.Slab.frame:IsVisible(), "DPS: Frames hides the slab's plate")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	Drawn(env, K, ns.Slab.frame, "DPS, Frames and back to Medallions")
	Write(env, K, "bar2.enabled", false)
	Drawn(env, K, ns.Slab.sides.bar1, "DPS, bar 2 off: bar 1's own plate")
	Write(env, K, "bar2.enabled", true)
	Drawn(env, K, ns.Slab.frame, "DPS, bar 2 on again")
end

do
	local env, K, ns = Reload("Birg")
	assert(K.Store.Module("ActionBars").slabApplied == "detached", "Birg detaches bars 1 and 2")
	for _, key in ipairs({ "bar1", "bar2" }) do
		Drawn(env, K, ns.Slab.sides[key], "Birg, after a reload: " .. key .. "'s plate")
	end
end

do
	local env, K, ns = Reload("Birg", function(_, kit) kit.Options.Write("ActionBars", "bar2.enabled", false) end)
	assert(not ns.Slab.sides.bar2, "Birg, bar 2 saved off: its plate is not built at login")
	Write(env, K, "bar2.enabled", true)
	Drawn(env, K, ns.Slab.sides.bar2, "Birg, bar 2 switched on after a reload with it off: its new plate")
	Drawn(env, K, ns.Slab.sides.bar1, "Birg, bar 1 while bar 2 came back")
end

print("ok actionbars plate first show: the slab's plate and each bar's own plate draw every texture after a reload and each time they show again")
