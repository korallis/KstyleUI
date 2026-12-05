-- test-widgets-panel-first-show.lua: AGENTS.md's Draw on first show for the titled panel, the frame of the bag window, the options, Layout Mode and the other KstyleUI windows. A closed panel is restyled while hidden (a scale or theme change, a layout pass at login), so on its first open, and on a reopen after a restyle while closed, its title cap's gem and rule and its close glyph draw: none is left with an invalid rect.
local W = dofile("Tools/regression/widget_env.lua")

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

local function Drawn(env, K, panel, what)
	assert(panel:IsVisible(), what .. ": the panel shows")
	local undrawn = Undrawn(panel, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": the panel shows " .. #undrawn .. " textures with an invalid rect, not drawn, the first "
		.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local env, K = W.New()
local panel = K.Widgets.Panel(K.Scale.Root(), { title = "Bags", close = true, escape = true, hidden = true, movable = true, width = 300, height = 200 })
panel:SetPoint("CENTER")
panel:Open()
env.RunTimers()
Drawn(env, K, panel, "the first open")
for _, restyle in ipairs({
	{ "the panel restyled while closed", function() panel:Restyle() end },
	{ "every widget restyled while closed", function() K.Widgets.RestyleAll() end },
}) do
	panel:Close()
	restyle[2]()
	panel:Open()
	env.RunTimers()
	Drawn(env, K, panel, "reopened after " .. restyle[1])
	panel:Close()
	panel:Open()
	env.RunTimers()
	Drawn(env, K, panel, "a plain reopen after " .. restyle[1])
end

print("widgets panel first show ok")
