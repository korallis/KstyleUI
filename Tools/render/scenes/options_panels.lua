-- options_panels.lua: the settings window's Panels page over every addon after the default setup and a reload; RENDER_HIDE lists panel keys to switch off with their Show switch (comma separated), RENDER_SECTION scrolls to a module's header, RENDER_END=1 scrolls to Show all at the foot, RENDER_PANELS_MODULES=off leaves every module off as on a fresh install.
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

return Common.Run(function()
	local w, h = Common.SCREEN.width, Common.SCREEN.height
	local function screen(env) Common.ForceScreen(env) end
	local env, K
	if os.getenv("RENDER_PANELS_MODULES") == "off" then
		env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, w, h, screen)
	else
		local first, kit = Suite.New(nil, w, h, screen)
		assert(kit.Setup.Apply(kit.Setup.NewChoice()))
		first.RunTimers()
		first.FireEvent("PLAYER_LOGOUT")
		env, K = Suite.New(CoreEnv.DeepCopy(first.KstyleUIDB), w, h, screen)
		env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
		env.RunTimers()
	end
	assert(K.Options.Open("Panels"))
	env.RunTimers(); W.Settle(env); env.RunTimers()
	local ns = env._addons.KstyleUI_Options
	for key in (os.getenv("RENDER_HIDE") or ""):gmatch("[^,]+") do
		assert(ns.Pages.ShowPanel(key, false), "could not hide " .. key)
	end
	env.RunTimers(); W.Settle(env); env.RunTimers()
	local section = os.getenv("RENDER_SECTION")
	if os.getenv("RENDER_END") == "1" then
		ns.Window.Parts().content:ScrollToIndex(#ns.Window.State().items, true, "BOTTOM")
		env.RunTimers(); W.Settle(env); env.RunTimers()
	elseif section then
		for i, item in ipairs(ns.Window.State().items) do
			if item.kind == "header" and item.label == section then ns.Window.Parts().content:ScrollToIndex(i, true, "TOP"); break end
		end
		env.RunTimers(); W.Settle(env); env.RunTimers()
	end
	local err = Common.Errors(env, K)
	assert(not err, tostring(err))
	local scene = Gallery.Build(env)
	scene.log[#scene.log + 1] = "Panels page, " .. #ns.Window.State().items .. " rows"
	return scene
end)
