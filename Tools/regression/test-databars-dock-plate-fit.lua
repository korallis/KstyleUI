-- test-databars-dock-plate-fit.lua: at small Interface sizes the Medallions dock's wing plates hold the readouts' floored caption font, and the reputation and honour bars keep clear of the taller plates.
local D = dofile("Tools/regression/databars_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Reported on a 1920 by 1080 screen at 68.75% under Medallions: the strict render guard found every docked readout
-- 3.2 units past its plate's glass. The text floor holds the shared XP caption font at 11 pixels below 1440 lines,
-- while the plates' fixed foot shrank with the Interface size.
local function Fits(label, env, ns)
	local view = ns.Strip.view
	assert(view.deco, label .. ": the strip docks under the slab on its plates")
	local outside = {}
	for _, finding in ipairs(Guard.Check(Scene.Build(env))) do
		if finding.kind == "outside" then outside[#outside + 1] = finding.subject .. " (" .. finding.detail .. ")" end
	end
	assert(#outside == 0, label .. ": " .. #outside .. " texts sit past their plate's glass, the first " .. tostring(outside[1]))
	local _, y, _, h = Scene.Rect(env, view.card)
	local _, wingY, _, wingH = Scene.Rect(env, view.wingCard)
	local foot = math.max(y + h, wingY + wingH)
	for _, id in ipairs({ "rep", "honor" }) do
		local holder = ns.Bars.views[id].holder
		assert(holder:IsVisible(), label .. ": the " .. id .. " bar shows under the dock")
		local _, top = Scene.Rect(env, holder)
		assert(top > foot, label .. ": the " .. id .. " bar's top at " .. top .. " meets the plates' foot at " .. foot)
	end
end

local function Docked(screen, size)
	local env, K, ns = D.New({ width = screen[1], height = screen[2], size = size })
	K.Options.Write("HudStyle", "style", "medallions")
	K.Options.Write("DataBars", "honor.show", "always")
	env.RunTimers()
	D.W.Settle(env)
	return env, K, ns
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
	for _, size in ipairs({ 0.6875, 0.6 }) do
		local label = screen[1] .. "x" .. screen[2] .. " at " .. size
		local env, K, ns = Docked(screen, size)
		Fits(label, env, ns)
		assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
		collectgarbage("collect")
	end
end

do
	local label = "1920x1080 moved from the automatic size to 68.75%"
	local env, K, ns = Docked({ 1920, 1080 }, "auto")
	local _, autoTop = Scene.Rect(env, ns.Bars.views.rep.holder)
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 0.6875)
	env.RunTimers()
	D.W.Settle(env)
	assert(math.abs(K.Scale.AppliedUserScale() - 0.6875) < 0.05, label .. ": the Interface size applies, read " .. K.Scale.AppliedUserScale())
	Fits(label, env, ns)
	K.Options.Write("Appearance", "uiScaleAuto", true)
	env.RunTimers()
	D.W.Settle(env)
	local _, top = Scene.Rect(env, ns.Bars.views.rep.holder)
	assert(math.abs(top - autoTop) < 0.01, label .. ": back at the automatic size the reputation bar returns to " .. autoTop .. ", read " .. top)
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

print("test-databars-dock-plate-fit: ok")
