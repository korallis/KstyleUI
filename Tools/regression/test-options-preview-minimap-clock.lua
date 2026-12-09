-- test-options-preview-minimap-clock.lua: the Minimap preview's clock follows the Data bar's hold on the clock while the preview shows, from the bar's own BarClockChanged (DC-20261207-9: Codex r5 Major 2, crew 00:40). With the bar's Shown rule on Target, selecting and clearing a target hands the clock over; the preview matches a fresh open as each handoff returns, before any timer. A handoff made while the whole UI or the window is hidden (Alt+Z) shows in the preview as it returns, because the preview reads the clock again each time it shows. A profile switch between two profiles that both keep the clock on a bar publishes no in-between value, so neither the live minimap nor the preview shows the clock for a moment. Letting go of the clock and taking it back inside one change never shows it, even to a redraw in between. The preview's own clock switch redraws it even when another module's request merges into the same change. With the window closed a handoff does no preview work.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local Mini = dofile("Tools/regression/minimap_env.lua")
local W = dofile("Tools/regression/widget_env.lua")

-- The settings window open on the Minimap page, Data Bars and the minimap running, the bar's clock on Target.
local function Open()
	local env, K = Suite.New(nil, 1920, 1080, function(e) e.SetCallLog(false); Mini.Blizzard(e, {}) end)
	K.Options.Write("DataBars", "enabled", true)
	K.Options.Write("Minimap", "enabled", true)
	env.SetTarget(true)
	assert(K.Layout.Set("databars.strip", "shown", "target"), "the bar follows the target")
	K.Options.Open("Minimap")
	local view = Lib.Attach(env, K)
	view.Settle()
	assert(K.Modules.IsRunning("DataBars") and K.Modules.IsRunning("Minimap"), "positive control: Data Bars and the minimap run")
	return view
end

local function Clock(view)
	return view.pane.current.face.clock:IsShown()
end

local function NoErrors(view, label)
	assert(#view.env._errors == 0 and view.K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(view.env._errors[1]))
end

-- The preview as action left it, before any timer, is what it shows after the timers and on a fresh open, and the
-- clock it shows is shown (positive control that the handoff reached the minimap).
local function Current(view, label, action, shown)
	action()
	local live, clock = Lib.Content(view.pane), Clock(view)
	NoErrors(view, label)
	view.Settle()
	assert(Lib.Content(view.pane) == live, label .. ": the preview changed after a frame of waiting")
	view.Fresh()
	assert(Clock(view) == shown, label .. ": positive control: a fresh open " .. (shown and "shows" or "hides") .. " the clock")
	assert(clock == shown and Lib.Content(view.pane) == live, label .. ": the preview differs from a fresh open; its clock is " .. (clock and "shown" or "hidden"))
end

-- The Shown rule on Target, while the preview shows.
do
	local view = Open()
	local env = view.env
	assert(not Clock(view), "positive control: the bar holds the clock, so the minimap hides its own")
	Current(view, "the target cleared", function() env.SetTarget(false) end, true)
	Current(view, "a target selected", function() env.SetTarget(true) end, false)
	Current(view, "the target cleared again", function() env.SetTarget(false) end, true)
end

-- The Clock row stays in view while the bar takes and lets go of the clock, by a setting write and by a target with no
-- write at all: as each returns, before any timer, the row paints what the minimap does, ON and enabled while the
-- minimap shows its clock, OFF and disabled while the bar holds it.
do
	local view = Open()
	local K, env = view.K, view.env
	local function IsClock(item) return item.module == "Minimap" and item.key == "clock.shown" end
	Lib.Toggle(view, IsClock)
	local function Row()
		for _, row in ipairs(view.ns.Window.Parts().content.rows) do
			if row:IsShown() and row.item and IsClock(row.item) then return row.controls.toggle end
		end
		error("the Clock row left the list")
	end
	local function Paints(label, action, minimap)
		action()
		local toggle = Row()
		assert(toggle:GetValue() == minimap and toggle:IsEnabled() == minimap, string.format("%s: the Clock row paints %s and %s as it returns, the minimap %s its clock",
			label, toggle:GetValue() and "ON" or "OFF", toggle:IsEnabled() and "enabled" or "disabled", minimap and "shows" or "hides"))
		assert(Clock(view) == minimap, label .. ": positive control: the preview " .. (minimap and "shows" or "hides") .. " the clock")
		NoErrors(view, label)
		view.Settle()
	end
	Paints("the bar holding the clock", function() end, false)
	Paints("the Data bar switched off", function() K.Options.Write("DataBars", "strip.enabled", false) end, true)
	Paints("the Data bar switched on", function() K.Options.Write("DataBars", "strip.enabled", true) end, false)
	Paints("the target cleared", function() env.SetTarget(false) end, true)
	Paints("a target selected", function() env.SetTarget(true) end, false)
end

-- Alt+Z: the target is lost while the whole UI is hidden, and the preview shows the clock as the UI returns.
do
	local view = Open()
	local env = view.env
	env.UIParent:Hide()
	view.Settle()
	assert(not view.pane.current:IsVisible(), "positive control: the hidden UI hides the preview")
	env.SetTarget(false)
	view.Settle()
	Current(view, "the UI shown again after the target was lost", function() env.UIParent:Show() end, true)
end

-- The window hidden and shown again around a handoff, as the whole UI is with Alt+Z: the preview reads the clock again
-- as it shows.
do
	local view = Open()
	local env, window = view.env, view.ns.Window.Frame()
	window:Hide()
	view.Settle()
	assert(not view.pane.current:IsVisible(), "positive control: the hidden window hides the preview")
	env.SetTarget(false)
	view.Settle()
	Current(view, "the window shown again after the target was lost", function() window:Show() end, true)
end

-- A profile switch between two profiles whose clock sits on a bar: the main strip in Default, the second strip in the
-- other. Nothing about the clock changes, so nothing is published and no clock shows for a moment.
do
	local view = Open()
	local K = view.K
	assert(K.Layout.Set("databars.strip", "shown", "always"), "the bar always shows")
	local entries = W.CoreEnv.DeepCopy(K.Store.Module("DataBars").strip.secondModules)
	for _, entry in ipairs(entries) do entry.shown = entry.id == "time" end
	K.Options.Write("DataBars", "strip.secondModules", entries)
	assert(K.Store.CopyProfile("Default", "Second") and K.Store.SetProfile("Second"), "positive control: the profile is made")
	K.Options.Write("DataBars", "strip.second", true)
	K.Options.Write("DataBars", "strip.enabled", false)
	view.Settle()
	assert(K.Setup.Layouts.BarClock() and not Clock(view), "positive control: the second strip holds the clock")
	local live = view.env._addons.KstyleUI_Minimap.Map.face.clock
	local published, flashed = 0, 0
	K.Callbacks.Register("BarClockChanged", "test", function()
		published = published + 1
		if live:IsShown() or Clock(view) then flashed = flashed + 1 end
	end)
	for _, name in ipairs({ "Default", "Second", "Default" }) do
		published, flashed = 0, 0
		Current(view, "a switch to " .. name, function() assert(K.Store.SetProfile(name)) end, false)
		assert(published == 0 and flashed == 0, "a switch to " .. name .. " publishes no in-between clock: published " .. published .. " times, the clock showed after " .. flashed)
		assert(not live:IsShown(), "a switch to " .. name .. ": the live minimap keeps its clock hidden")
	end
	K.Callbacks.Unregister("BarClockChanged", "test")
end

-- The bar lets go of the clock and takes it back inside one change, with the minimap redrawn in between, as leaving
-- Birg for another layout does: anything that reads the clock during the change sees the value last announced, so the
-- minimap never draws its clock and no announcement is needed to take it down again.
do
	local view = Open()
	local K = view.K
	local map = view.env._addons.KstyleUI_Minimap.Map
	assert(K.Setup.Layouts.BarClock() and not map.face.clock:IsShown(), "positive control: the bar holds the clock")
	Current(view, "the bar let go of the clock and took it back in one change", function()
		K.Callbacks.Change(function()
			K.Setup.Layouts.SetBarClock(false)
			map.Refresh()
			K.Setup.Layouts.SetBarClock(true)
		end)
	end, false)
	assert(not map.face.clock:IsShown(), "the minimap keeps its clock hidden")
end

-- The preview's own clock switch and a request from another module merged into the same change: the window asks the
-- preview to redraw for its own write and to look again for the role change, and the merged request still redraws it.
do
	local view = Open()
	local K, env = view.K, view.env
	env.SetTarget(false)
	view.Settle()
	assert(Clock(view), "positive control: the bar let go of the clock")
	Current(view, "the clock switched off with a role change in the same change", function()
		K.Callbacks.Change(function()
			K.Options.Write("Minimap", "clock.shown", false)
			K.Callbacks.Fire("PlayerRoleChanged")
		end)
	end, false)
end

-- With the window closed, a handoff does no preview work; open, the same handoff redraws it (positive control).
do
	local view = Open()
	local K, env = view.K, view.env
	local face = view.pane.current.face
	local refresh, work = face.Refresh, 0
	face.Refresh = function(...)
		work = work + 1
		return refresh(...)
	end
	view.ns.Window.Frame():Close()
	view.Settle()
	work = 0
	for _, target in ipairs({ false, true, false }) do
		env.SetTarget(target)
		view.Settle()
	end
	assert(work == 0, "three handoffs with the window closed did preview work " .. work .. " times")
	K.Options.Open("Minimap")
	view.Settle()
	assert(Clock(view), "the window opened again shows the clock the bar let go")
	work = 0
	env.SetTarget(true)
	assert(work >= 1 and not Clock(view), "positive control: a handoff with the window open redraws the preview")
	NoErrors(view, "the closed window")
end

print("ok - the Minimap preview's clock follows the bar's hold on it while shown, at once, with no in-between value")
