-- test-module-off-alpha-motion.lua: DC-20261211-7, with a module off, Layout's alpha on the re-apply a HUD style or a
-- scale change makes, the motion settings, combat calm, the clean screen, Layout Mode, the kit's pixel-grid follow, its combat key pass and
-- work queued just before the stop make no call on that module's frames, nor does Action Bars' crown on the unit frames'
-- class resource row. Each module turned on again shows its frames at the alpha, size and place they have when it stays on
-- through the same changes: its root frames for every module, every frame for QoL and Meters. Shown state is compared
-- only there, as the suite's unit watch never shows a restarted unit button. Single-module passes then show each catch-up
-- on start that another module's start would hide: the restyle an element's scale change queues just before Group Frames
-- stops, the player frame's idle opacity under a fixed scale and its portrait sheen, a target's death fade cut short by
-- the stop, the player frame joining a rest under way, Action Bars' slab after the clean screen wakes while it is off,
-- another panel's rest fade a module's start leaves running, the slab's rest fade cut short by Action Bars' stop, a
-- region the kit pins to a frame that resizes while its module is off, and the quest tracker combat calm dimmed when
-- Skins stops before calm wakes. The client's own secure state drivers, which keep Action Bars' hidden bars hidden,
-- are left out.
local M = dofile("Tools/regression/module_off_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

local ALPHA = { "DataBars", "Minimap", "UnitFrames", "ActionBars" }
local QUEUED = { "DataBars", "Meters", "UnitFrames" }
local IDLE = { "databars.xp", "minimap.main", "unitframes.player" }
local WHOLE = { QoL = true, Meters = true }
local SCALED = "groupframes.party"
local SETTLED, RESTING = 4000, 2000
local LAYOUT_MODE = "Layout Mode, left by its button and by its overlay hiding"

local function Settle(env)
	env.RunTimers()
end

local function Run(env, seconds)
	for _ = 1, math.ceil(seconds / 0.1) do W.Tick(env, 0.1) end
end

local function Prepare(env)
	env.GetTime = function() return 0 end
	local run = env.RunStateDrivers
	env.RunStateDrivers = function()
		local logging = not env._callLogOff
		env.SetCallLog(false)
		run()
		env.SetCallLog(logging)
	end
end

local function Flip(env, K)
	K.Options.Write("HudStyle", "style", K.HudStyle.Current() == "frames" and "medallions" or "frames")
	Settle(env)
end

local function Queue(env, K)
	assert(K.HudStyle.Current() == "medallions", "the setup starts under Medallions")
	K.Options.Write("HudStyle", "style", "frames")
	assert(K.Scale.SetUserScale(1.15))
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
	env.FireEvent("UNIT_AURA", "target", { isFullUpdate = true })
end

local CHANGES = {
	{ "a HUD style change", function(env, K)
		Flip(env, K)
		Flip(env, K)
	end },
	{ "a scale change", function(env, K)
		assert(K.Scale.SetUserScale(1))
		Settle(env)
	end },
	{ "an element's idle alpha", function(env, K)
		for _, key in ipairs(IDLE) do
			assert(K.Layout.Set(key, "alphaIdle", 0.6))
		end
		Settle(env)
	end },
	{ "combat calm", function(env, K)
		env.SetCombat(true)
		Settle(env)
		K.Options.Write("Layout", "calm", false)
		K.Options.Write("Layout", "calm", true)
		env.SetCombat(false)
		K.Options.Write("Layout", "calm", false)
		K.Options.Write("Layout", "calm", true)
		Settle(env)
	end },
	{ "the clean screen", function(env, K)
		env.UnitPower = function() return SETTLED end
		env.FireEvent("UNIT_HEALTH", "player")
		Settle(env)
		assert(K.Layout.Rest.Quiet(), "the clean screen rests")
		env.SetTarget(true)
		Settle(env)
		assert(not K.Layout.Rest.Quiet(), "a target wakes the clean screen")
		env.UnitPower = function() return RESTING end
		env.SetTarget(false)
		Settle(env)
		assert(not K.Layout.Rest.Quiet(), "power short of full keeps the clean screen awake")
	end },
	{ "the Motion setting", function(env, K)
		K.Options.Write("Appearance", "motion", "off")
		K.Options.Write("Appearance", "motion", "full")
		Settle(env)
	end },
	{ "the Medallions motion setting", function(env, K)
		K.Options.Write("Medallions", "motion", "calm")
		K.Options.Write("Medallions", "motion", "full")
		Settle(env)
	end },
	{ LAYOUT_MODE, function(env, K)
		assert(K.Layout.Enter())
		Settle(env)
		K.Layout.Exit(true)
		assert(K.Layout.Enter())
		K.Layout.Mode.Overlay():Hide()
		K.Layout.Exit(false)
		Settle(env)
	end },
}

local function Change(name)
	for _, change in ipairs(CHANGES) do
		if change[1] == name then return change[2] end
	end
	error("no change named " .. name)
end

local function Number(v)
	return type(v) == "number" and string.format("%.4f", v) or tostring(v)
end

local function Place(K, roots, whole)
	local list, paths = M.Tree(roots)
	if not whole then
		list, paths = {}, {}
		for i, at in ipairs(roots) do
			list[i], paths[at.frame] = at.frame, at.path
		end
	end
	local root = K.Scale.Root()
	local place = {}
	for _, object in ipairs(list) do
		local path = paths[object]
		place[path .. " alpha"] = Number(object:GetAlpha())
		if whole then
			place[path .. " shown"] = tostring(rawget(object, "_shown"))
		end
		place[path .. " size"] = Number(rawget(object, "_width")) .. " x " .. Number(rawget(object, "_height"))
		place[path .. " scale"] = Number(rawget(object, "_scale"))
		for _, p in ipairs(rawget(object, "_points") or {}) do
			local to = p[2]
			local named = tostring(to)
			if type(to) == "table" then
				named = paths[to] or to == root and "root" or rawget(to, "_name") or to:GetSourceLocation() or "elsewhere"
			end
			place[path .. " " .. p[1]] = tostring(named) .. " " .. tostring(p[3]) .. " " .. Number(p[4]) .. " " .. Number(p[5])
		end
	end
	return place
end

local function Each(env, K, modules, reskins, fn)
	for _, module in ipairs(modules) do
		fn(module, M.Tree(M.Roots(env, K, module, reskins)))
	end
end

local function Sheens(env, K, reskins)
	local file, shown = K.Tokens.Texture("medPortraitSheen"), 0
	for _, object in ipairs((M.Tree(M.Roots(env, K, "UnitFrames", reskins)))) do
		local texture = object._state.Texture
		if texture and texture[1] == file and rawget(object, "_shown") then
			shown = shown + 1
		end
	end
	return shown
end

local function WritesOn(env, K, module, reskins)
	return M.Writes((M.Tree(M.Roots(env, K, module, reskins))))
end

local function Rest(env, K)
	env.UnitPower = function() return SETTLED end
	env.FireEvent("UNIT_HEALTH", "player")
	Settle(env)
	assert(K.Layout.Rest.Quiet(), "the clean screen rests")
end

local function Pinned(env, K, module)
	local holder = K.Widgets.ModuleRoot(env.CreateFrame("Frame", nil, K.Scale.Root()), module)
	holder:SetPoint("CENTER")
	holder:SetSize(100, 50)
	local mark = holder:CreateTexture()
	mark:SetSize(3, 3)
	K.Widgets.Point(mark, "CENTER", holder, "CENTER")
	return holder, mark
end

local function Pin(region)
	local p = region._points[1]
	return p[1] .. " " .. Number(p[4]) .. " " .. Number(p[5])
end

local stayedOn, scaled, modules = {}
do
	local env, K, reskins = M.Boot()
	Prepare(env)
	modules = M.Running(K)
	assert(K.Layout.Set(SCALED, "scale", 1.37))
	M.Watch(env, function() Settle(env) end)
	assert(WritesOn(env, K, "GroupFrames", reskins) > 0, "with Group Frames on, the restyle an element's scale change queues reaches its frames, so counting none after a stop means something")
	M.Forget(env)
	scaled = M.Look(M.Elements(K, { SCALED }))
	Queue(env, K)
	M.Watch(env, function() Settle(env) end)
	for _, module in ipairs(QUEUED) do
		assert(WritesOn(env, K, module, reskins) > 0, "with " .. module .. " on, the work a HUD style or scale change queues reaches its frames, so counting none after a stop means something")
	end
	M.Forget(env)
	M.Watch(env, function() Change(LAYOUT_MODE)(env, K) end)
	assert(WritesOn(env, K, "Nameplates", reskins) > 0, "with Nameplates on, Layout Mode shows and hides its sample plate, so counting no call on it while off means something")
	M.Forget(env)
	M.Watch(env, function()
		for _, change in ipairs(CHANGES) do change[2](env, K) end
	end)
	for _, module in ipairs(ALPHA) do
		assert(WritesOn(env, K, module, reskins) > 0, "with " .. module .. " on, the changes reach its frames, so counting none while off means something")
	end
	M.Forget(env)
	for _, module in ipairs(modules) do
		stayedOn[module] = Place(K, M.Roots(env, K, module, {}), WHOLE[module])
	end
	M.Settled(env, K, "the changes with every module on")
end

local function OffThrough(env, K, reskins, off, changes)
	for _, module in ipairs(off) do
		assert(K.Modules.Disable(module))
		assert(not K.Modules.IsRunning(module), module .. " is off")
	end
	M.Forget(env)
	M.Watch(env, function() Settle(env) end)
	Each(env, K, off, reskins, function(module, list)
		local made, by = M.Writes(list)
		assert(made == 0, "work queued just before " .. module .. " stops makes no call on its frames: " .. by)
	end)
	M.Forget(env)
	for _, change in ipairs(changes) do
		M.Watch(env, function() change[2](env, K) end)
		Each(env, K, off, reskins, function(module, list)
			local made, by = M.Writes(list)
			assert(made == 0, "with " .. module .. " off, " .. change[1] .. " makes no call on its frames: " .. by)
		end)
		M.Forget(env)
	end
	for _, module in ipairs(off) do
		M.Cycle(env, K, module, true)
	end
end

local function Same(module, want, got, what)
	local differences = M.Differences(want, got)
	assert(#differences == 0, module .. " turned on " .. what .. ": " .. #differences .. " differ, first " .. tostring(differences[1]))
end

do
	local env, K, reskins = M.Boot()
	Prepare(env)
	assert(K.Layout.Set(SCALED, "scale", 1.37))
	assert(K.Modules.Disable("GroupFrames"))
	M.Forget(env)
	M.Watch(env, function() Settle(env) end)
	local made, by = WritesOn(env, K, "GroupFrames", reskins)
	assert(made == 0, "the restyle an element's scale change queues just before Group Frames stops makes no call on its frames: " .. by)
	M.Forget(env)
	M.Cycle(env, K, "GroupFrames", true)
	Same("GroupFrames", scaled, M.Look(M.Elements(K, { SCALED })), "after a scale change queued just before its stop draws its party frames at that scale")

	Queue(env, K)
	OffThrough(env, K, reskins, modules, CHANGES)
	for _, module in ipairs(modules) do
		Same(module, stayedOn[module], Place(K, M.Roots(env, K, module, {}), WHOLE[module]), "after the changes shows its frames as one that stayed on through them")
	end
	M.Settled(env, K, "the changes with every module off")

	assert(K.Modules.IsRunning("ActionBars"), "Action Bars runs, so its crown can move the unit frames' row")
	K.Options.Write("Appearance", "uiScaleAuto", false)
	Flip(env, K)
	assert(K.HudStyle.Current() == "medallions", "the Unit Frames pass runs under Medallions, where the portrait sheen runs")
	local row = M.Elements(K, { "unitframes.resource" })
	local before, sheens = Place(K, row, true), Sheens(env, K, reskins)
	assert(sheens > 0, "the unit frames' portrait sheen runs, so finding it again after a restart means something")
	M.Cycle(env, K, "UnitFrames", false)
	M.Forget(env)
	M.Watch(env, function()
		Change("a HUD style change")(env, K)
		assert(K.Layout.Set("unitframes.player", "alphaIdle", 0.8))
		Settle(env)
		Change("the Motion setting")(env, K)
		Change("the Medallions motion setting")(env, K)
	end)
	made, by = WritesOn(env, K, "UnitFrames", reskins)
	assert(made == 0, "with Unit Frames off under Medallions and Action Bars on, a HUD style change, an idle opacity and the motion settings make no call on its frames: " .. by)
	M.Forget(env)
	M.Cycle(env, K, "UnitFrames", true)
	Same("UnitFrames", before, Place(K, row, true), "after two HUD style changes shows its class resource row as before")
	local alpha = Number(K.Layout.Element("unitframes.player").frame:GetAlpha())
	assert(alpha == Number(0.8), "Unit Frames turned on again shows the player frame at once at the idle opacity set while it was off, not " .. alpha)
	assert(Sheens(env, K, reskins) == sheens, "Unit Frames turned on again runs its portrait sheen as before")
	K.Options.Write("Appearance", "motion", "off")
	assert(Sheens(env, K, reskins) == 0, "Unit Frames turned on again stops its portrait sheen when Motion turns off")
	K.Options.Write("Appearance", "motion", "full")
	assert(Sheens(env, K, reskins) == sheens, "Unit Frames turned on again runs its portrait sheen when Motion turns back on")

	env.SetTarget(true)
	Settle(env)
	env.UnitIsDeadOrGhost = function(unit) return unit == "target" end
	M.Watch(env, function() env.FireEvent("UNIT_HEALTH", "target") end)
	assert(M.Writes(M.Tree(M.Roots(env, K, "UnitFrames", reskins)), { SetDesaturation = true }) > 0, "a target's death starts its portrait's fade to grey, so finding none of it after the stop means something")
	M.Forget(env)
	assert(K.Modules.Disable("UnitFrames"))
	M.Forget(env)
	M.Watch(env, function()
		Settle(env)
		Change("the Motion setting")(env, K)
	end)
	made, by = WritesOn(env, K, "UnitFrames", reskins)
	assert(made == 0, "with Unit Frames stopped while a target's death fades in, the fade, its timer and the Motion setting make no call on its frames: " .. by)
	M.Forget(env)
	env.UnitIsDeadOrGhost = function() return false end
	env.SetTarget(false)
	M.Cycle(env, K, "UnitFrames", true)

	assert(K.Layout.Set("unitframes.player", "alphaIdle", 1))
	M.Cycle(env, K, "UnitFrames", false)
	Rest(env, K)
	Run(env, 0.2)
	local first, player = K.Layout.Element("actionbars.bar1").frame, K.Layout.Element("unitframes.player").frame
	local resting, easing, followers = Number(K.Layout.Rest.Level("actionbars.bar1")), Number(first:GetAlpha()), {}
	assert(easing ~= Number(1) and easing ~= resting, "bar 1 eases into the rest, so finding its fade untouched by another module's start means something: " .. easing)
	M.Cycle(env, K, "UnitFrames", true)
	assert(Number(first:GetAlpha()) == easing, "Unit Frames turned on while the clean screen eases into its rest leaves bar 1 where its fade was, " .. easing .. ", not " .. Number(first:GetAlpha()))
	alpha = Number(player:GetAlpha())
	assert(alpha == resting, "Unit Frames turned on while the clean screen rests shows the player frame at rest at once, " .. resting .. ", not " .. alpha)
	for _, at in ipairs(M.Made(env, { "KstyleUI_ActionBars/Slab.lua" })) do
		if Number(at.frame:GetAlpha()) == easing then followers[#followers + 1] = at.frame end
	end
	assert(#followers > 0, "Action Bars' slab eases into the rest with bar 1, so finding no call on it after the stop means something")
	M.Cycle(env, K, "ActionBars", false)
	M.Forget(env)
	M.Watch(env, function()
		Run(env, 1)
		env.SetTarget(true)
		Settle(env)
		Run(env, 1)
	end)
	made, by = WritesOn(env, K, "ActionBars", reskins)
	assert(made == 0, "with Action Bars stopped while the clean screen eases its slab into the rest, the fade and the wake after it make no call on its frames: " .. by)
	M.Forget(env)
	assert(not K.Layout.Rest.Quiet(), "a target wakes the clean screen")
	M.Cycle(env, K, "ActionBars", true)
	local bar = Number(first:GetAlpha())
	assert(bar ~= resting, "the clean screen woke, so bar 1 is back from its rest")
	for _, frame in ipairs(followers) do
		assert(Number(frame:GetAlpha()) == bar, "Action Bars turned on after the clean screen woke shows its slab at bar 1's opacity, " .. bar .. ", not " .. Number(frame:GetAlpha()))
	end
	env.SetTarget(false)
	Settle(env)

	local stays, stayed = Pinned(env, K, "Minimap")
	local stops, stopped = Pinned(env, K, "QoL")
	local placed = Pin(stayed)
	M.Cycle(env, K, "QoL", false)
	M.Forget(env)
	M.Watch(env, function()
		stays:SetSize(100.37, 50.37)
		stops:SetSize(100.37, 50.37)
	end)
	assert(Pin(stayed) ~= placed, "a size change moves a region the kit pins to a frame's centre onto the pixel grid, so following it later means something")
	made, by = M.Writes({ stopped })
	assert(made == 0, "with QoL off, its frame's size change makes no call on a region the kit pins to it: " .. by)
	M.Forget(env)
	M.Cycle(env, K, "QoL", true)
	assert(Pin(stopped) == Pin(stayed), "QoL turned on again places a region the kit pins to its frame as one that stayed on: " .. Pin(stopped) .. ", not " .. Pin(stayed))

	local tracker = env.CreateFrame("Frame", "ObjectiveTrackerFrame", env.UIParent)
	env.SetCombat(true)
	Settle(env)
	Run(env, 1)
	assert(Number(tracker:GetAlpha()) == Number(K.Layout.Calm.STORY), "combat calm dims Blizzard's quest tracker while Skins runs, so finding no call on it after Skins stops means something")
	env.SetCombat(false)
	Settle(env)
	M.Cycle(env, K, "Skins", false)
	assert(Number(tracker:GetAlpha()) == Number(1), "Skins stopping before combat calm wakes gives Blizzard's quest tracker back at full opacity at once, not " .. Number(tracker:GetAlpha()))
	M.Forget(env)
	M.Watch(env, function() Run(env, K.Layout.Calm.DELAY + 1) end)
	made, by = M.Writes({ tracker })
	assert(made == 0, "with Skins off, combat calm's wake makes no call on the quest tracker it dimmed: " .. by)
	M.Forget(env)
	M.Settled(env, K, "the single-module passes")
end

print("ok: a module that is off takes no alpha, motion, follow or queued work, and comes back at the alpha and place it would have")
