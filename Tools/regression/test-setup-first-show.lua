-- test-setup-first-show.lua: on the setup's first open, every step reached by Next as a player does draws every shown texture, none left with an invalid rect.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local Fake = dofile("Tools/regression/addons_fake.lua")

-- Owner's in-game reading 2026-11-27 (Your addons): a texture anchored while its page was hidden read IsRectValid false and was not drawn.
-- Owner's screenshot 2026-11-28: on Modules only Unit frames drew its track; the other fourteen switches showed a bare knob.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local NAMES = { "Welcome", "HUD style", "Layout", "Modules", "Your addons", "Summary" }
for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 } }) do
	local label = screen[1] .. "x" .. screen[2]
	local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, screen[1], screen[2], Fake.Install)
	K.Motion.SetLevel("full")
	assert(K.Setup.Open(true))
	local panel = K.Setup.window
	for step = 1, #NAMES do
		if step > 1 then W.Click(panel.next) end
		assert(K.Setup.Step() == step, label .. ": Next reaches " .. NAMES[step])
		local undrawn = Undrawn(panel, {})
		assert(#undrawn == 0, label .. ": on " .. NAMES[step] .. "'s first show, " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or undrawn[1]:GetAtlas() or "a colour fill")) .. "; lay the page out again when it shows")
	end
	assert(not panel.next:IsShown(), label .. ": the summary is the last step")
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end
print("setup first show ok")
