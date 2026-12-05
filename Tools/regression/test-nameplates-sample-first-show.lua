-- test-nameplates-sample-first-show.lua: AGENTS.md's Draw on first show for the sample nameplate in Layout Mode, under Medallions and Frames. The sample is built and restyled while it hides, so the first time Layout Mode opens, each time it opens again, and after the sample is resized or the HUD style switches while it hides, every shown texture of the sample draws: none is left with an invalid rect.
local N = dofile("Tools/regression/nameplates_env.lua")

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

local function Drawn(env, K, ns, what)
	assert(K.Layout.Enter(), what .. ": Layout Mode opens")
	env.RunTimers()
	assert(ns.Sample:IsVisible(), what .. ": the sample plate shows")
	local undrawn = Undrawn(ns.Sample, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": the sample plate shows " .. #undrawn .. " textures with an invalid rect, not drawn, the first "
		.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when it shows")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
	K.Layout.Exit(true)
	env.RunTimers()
	assert(not ns.Sample:IsShown(), what .. ": the sample hides after Layout Mode")
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns = N.New({ frames = style == "frames" })
	assert(K.HudStyle.Current() == style, "the HUD is in " .. style)
	Drawn(env, K, ns, style .. ", Layout Mode's first open")
	Drawn(env, K, ns, style .. ", Layout Mode opened again")
	assert(K.Layout.Set("nameplates.plate", "width", 180) and K.Layout.Set("nameplates.plate", "height", 16))
	env.RunTimers()
	Drawn(env, K, ns, style .. ", after the sample is resized while it hides")
	K.Options.Write("HudStyle", "style", style == "frames" and "medallions" or "frames")
	env.RunTimers()
	Drawn(env, K, ns, style .. ", after the HUD style switches while it hides")
end

print("nameplates sample first show ok")
