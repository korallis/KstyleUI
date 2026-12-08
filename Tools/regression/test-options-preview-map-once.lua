-- test-options-preview-map-once.lua: one change draws the Elements map once and in the same frame (DC-20261207-9: Codex r5 Major 1, crew 00:40, Lee 00:43). With Data Bars running, the Interface size, the Data bar switched off and on from a search, and a profile switch each measure the layout once and draw the map once before the change returns. The map then already equals a fresh open, and running the timers changes nothing, so no in-between layout is ever shown. Under Birg the Interface size also moves the dock's hang, and the bars it carries stand at their new height before the write returns (Codex r6 Major 1). Changes the layout applies with no layout setting of their own also measure once, draw once and reach the map before they return: Unit Frames switched on adds their boxes, and Nameplates adds or takes away its box whether its setting is written, Modules.Enable or Modules.Disable switches it, or combat holds the switch until combat ends (Codex r6 Major 2); the Essential size widens the cooldown box, a module resizing its own frame moves its box, and moves made in combat land on the map together as combat ends. Layout's own operations called outside any change move an element and the one linked to it in one measurement and one draw: a module's update, a switch off and on, a refresh after its saved place changed, and leaving Layout Mode without saving.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")
local C = dofile("Tools/regression/cooldowns_env.lua")
local O = dofile("Tools/regression/options_env.lua")
local U = dofile("Tools/regression/unitframes_env.lua")
local Load = dofile("Tools/regression/load_files.lua")

-- The map as a player sees it: every shown rect under it, and the pane's fit.
local function Map(view)
	local rects = Lib.Rects(view.pane.current)
	rects[#rects + 1] = "fit " .. Lib.Fit(view.pane)
	return rects
end

-- Count(view, action) -> the measurements the map took and the anchors of its first box while action runs. A
-- measurement is one walk of the layout's elements by the map; reads made by anything else, such as a placement row,
-- are not counted.
local function Count(view, action)
	local pages, first = view.ns.Pages, view.pane.current.boxes[1]
	local elements, setPoint, measures, draws = pages.Elements, first.SetPoint, 0, 0
	pages.Elements = function(...)
		if debug.getinfo(2, "S").source:find("KstyleUI_Options[/\\]Preview%.lua$") then measures = measures + 1 end
		return elements(...)
	end
	first.SetPoint = function(...)
		draws = draws + 1
		return setPoint(...)
	end
	action()
	pages.Elements, first.SetPoint = elements, setPoint
	return measures, draws
end

local function NoErrors(view, label)
	assert(#view.env._errors == 0 and view.K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(view.env._errors[1]))
end

-- What the map shows when the change returns, before any timer, is what it shows after the timers and on a fresh
-- open, and the change moved it there (positive control).
local function Current(view, label, before, live)
	local later = Lib.FirstDifference(live, Map(view))
	assert(not later, label .. ": the map changed after the change returned, so it showed an in-between layout: " .. tostring(later))
	view.Fresh()
	local fresh = Map(view)
	assert(Lib.FirstDifference(before, fresh), label .. ": positive control: the change moves what a fresh open draws")
	local stale = Lib.FirstDifference(live, fresh)
	assert(not stale, label .. ": the map differs from a fresh open: " .. tostring(stale))
	NoErrors(view, label)
end

-- One measurement and one draw for the change and its timers, and the map current before any timer runs.
local function Once(view, label, action)
	local before, live = Map(view), nil
	local measures, draws = Count(view, function()
		action()
		live = Map(view)
		view.Settle()
	end)
	NoErrors(view, label)
	assert(measures == 1 and draws == 1, label .. ": one measurement and one draw, took " .. measures .. " measurements and anchored the first box " .. draws .. " times")
	Current(view, label, before, live)
end

-- Positive control: the counter sees a fresh open measure and draw.
do
	local view = Lib.Open("Elements")
	local measures, draws = Count(view, view.Fresh)
	assert(measures >= 1 and draws >= 1, "positive control: a fresh open counts " .. measures .. " measurements and " .. draws .. " draws")
end

local function DataBarsElements()
	return Lib.Open("Elements", { before = function(K)
		K.Options.Write("Appearance", "uiScaleAuto", false)
		K.Options.Write("DataBars", "enabled", true)
	end })
end

-- The Interface size, both ways, with Data Bars laying out their bars again after the layout applies.
do
	local view = DataBarsElements()
	local K = view.K
	assert(K.Modules.IsRunning("DataBars"), "positive control: Data Bars runs")
	local row, value = K.Options.Row("Appearance", "uiScale"), K.Options.Read("Appearance", "uiScale")
	for _, to in ipairs({ Lib.Other(K, row, value), value }) do
		Once(view, "the Interface size at " .. tostring(to) .. " with Data Bars running", function()
			K.Options.Write("Appearance", "uiScale", to)
		end)
	end
end

-- The Data bar switched off and on from a search.
do
	local view = DataBarsElements()
	local K = view.K
	Lib.Search(view, K.Options.Row("DataBars", "strip.enabled").label)
	local toggle = Lib.Toggle(view, function(item) return item.module == "DataBars" and item.key == "strip.enabled" end)
	for _, state in ipairs({ "off", "on" }) do
		Once(view, "the Data bar switched " .. state .. " from a search", function() W.Click(toggle) end)
	end
end

-- A profile switch both ways, to a profile without the Data bar and back.
do
	local view = DataBarsElements()
	local K = view.K
	assert(K.Store.CopyProfile("Default", "Without the bar") and K.Store.SetProfile("Without the bar"), "positive control: the profile is made")
	K.Options.Write("DataBars", "strip.enabled", false)
	view.Settle()
	for _, name in ipairs({ "Default", "Without the bar" }) do
		Once(view, "a profile switch to " .. name, function() assert(K.Store.SetProfile(name)) end)
	end
end

-- The Interface size under Birg, both ways, with Data Bars running: the size moves the dock's hang, and the line, the
-- tray and the bars it carries stand at their new height before the write returns.
do
	local view = Lib.Open("Elements", { before = function(K)
		local choice = K.Setup.NewChoice()
		choice.layout, choice.hudStyle = "Birg", "medallions"
		assert(K.Setup.Apply(choice), "Setup.Apply takes Birg")
		K.Options.Write("Appearance", "uiScaleAuto", false)
		K.Options.Write("DataBars", "enabled", true)
	end })
	local K = view.K
	assert(K.Modules.IsRunning("DataBars") and K.Setup.Layouts.IsOwn(K.Layout.Setting("preset")), "positive control: Birg with Data Bars running")
	local row, value = K.Options.Row("Appearance", "uiScale"), K.Options.Read("Appearance", "uiScale")
	for _, to in ipairs({ Lib.Other(K, row, value), value }) do
		local hang = K.Setup.Layouts.DockHang()
		Once(view, "the Interface size at " .. tostring(to) .. " under Birg with Data Bars running", function()
			K.Options.Write("Appearance", "uiScale", to)
		end)
		assert(K.Setup.Layouts.DockHang() ~= hang, "positive control: the Interface size at " .. tostring(to) .. " moves Birg's dock hang")
	end
end

-- Module switches: a plate or a whole set of frames joins the layout without a layout setting written.
do
	local view = Lib.Open("Elements")
	Once(view, "UnitFrames switched on", function() view.K.Options.Write("UnitFrames", "enabled", true) end)
end

-- Nameplates on, off and on again by its setting, then off and on by the module switch a slash command or another
-- module uses, then off and on written in combat, which the plate takes as combat ends: each adds or takes its box away.
do
	local view = Lib.Open("Elements")
	local K, env = view.K, view.env
	for _, on in ipairs({ true, false, true }) do
		Once(view, "Nameplates written " .. (on and "on" or "off"), function() K.Options.Write("Nameplates", "enabled", on) end)
	end
	Once(view, "Nameplates switched off by Modules.Disable", function() assert(K.Modules.Disable("Nameplates")) end)
	Once(view, "Nameplates switched on by Modules.Enable", function() assert(K.Modules.Enable("Nameplates")) end)
	for _, on in ipairs({ false, true }) do
		env.SetCombat(true)
		K.Options.Write("Nameplates", "enabled", on)
		view.Settle()
		assert(K.Modules.IsRunning("Nameplates") == not on, "positive control: Nameplates written " .. (on and "on" or "off") .. " in combat waits for combat to end")
		Once(view, "Nameplates written " .. (on and "on" or "off") .. " in combat, as combat ends", function() env.SetCombat(false) end)
		assert(K.Modules.IsRunning("Nameplates") == on, "Nameplates " .. (on and "runs" or "stops") .. " as combat ends")
	end
end

-- The Essential size: the cooldown holder grows to fit its icons, a size the layout applies without a setting of its own.
do
	local saved = { version = 42, profiles = { Default = { Cooldowns = { enabled = true, path = "mirror" } } }, characters = {} }
	local env, K = C.New({ saved = saved, setup = function(e) e.SetCallLog(false); C.Game(e) end })
	Load(O.Files(), env)
	K.Options.Open("Elements")
	local view = Lib.Attach(env, K)
	view.Settle()
	assert(K.Modules.IsRunning("Cooldowns"), "positive control: Cooldowns runs")
	Once(view, "the Essential size at 48", function() K.Options.Write("Cooldowns", "essential.size", 48) end)
end

-- A module resizing its own frame with nothing written: the timer lane grows by a width the layout snaps again, and
-- by whole pixels, which it keeps as they are.
do
	local view = Lib.Open("Elements")
	local K = view.K
	local frame = K.Layout.Element("integrations.timerLane").frame
	local pixel = K.Scale.Pixel(1) * K.Scale.Root():GetEffectiveScale() / frame:GetEffectiveScale()
	Once(view, "the timer lane's frame grown by 37 units", function() frame:SetWidth(frame:GetWidth() + 37) end)
	Once(view, "the timer lane's frame grown by whole pixels", function() frame:SetWidth(frame:GetWidth() + 40 * pixel) end)
end

-- Moves made in combat: the player and target frames are protected, so the layout moves both as combat ends.
do
	local view = Lib.Open("Elements", { before = function(K) K.Options.Write("UnitFrames", "enabled", true) end })
	local K, env = view.K, view.env
	U.Lockdown(env, env._addons.KstyleUI_UnitFrames)
	env.SetCombat(true)
	view.Settle()
	for _, key in ipairs({ "unitframes.player", "unitframes.target" }) do
		assert(K.Layout.Element(key).frame:IsProtected(), "positive control: " .. key .. " is protected")
		assert(K.Layout.Set(key, "x", K.Layout.Get(key).x + 140), key .. " moves in combat")
	end
	view.Settle()
	Once(view, "the player and target frames moved in combat, as combat ends", function() env.SetCombat(false) end)
end

-- The window closed on Elements, an element moved, and the window opened on Elements again: the map shows the move in
-- one measurement and one draw as the open returns.
do
	local view = Lib.Open("Elements", { before = function(K) K.Options.Write("UnitFrames", "enabled", true) end })
	local K = view.K
	view.ns.Window.Frame():Close()
	view.Settle()
	assert(not view.pane.current:IsVisible(), "positive control: the closed window hides the map")
	assert(K.Layout.Set("unitframes.player", "x", K.Layout.Get("unitframes.player").x + 160), "the player frame moves while the window is closed")
	view.Settle()
	Once(view, "Elements opened again after an element moved while the window was closed", function() K.Options.Open("Elements") end)
end

-- Alt+Z: the moves made in combat land while the whole UI is hidden, and the map shows them as the UI returns, in one
-- measurement and one draw as Show returns.
do
	local view = Lib.Open("Elements", { before = function(K) K.Options.Write("UnitFrames", "enabled", true) end })
	local K, env = view.K, view.env
	U.Lockdown(env, env._addons.KstyleUI_UnitFrames)
	env.SetCombat(true)
	view.Settle()
	for _, key in ipairs({ "unitframes.player", "unitframes.target" }) do
		assert(K.Layout.Set(key, "x", K.Layout.Get(key).x - 120), key .. " moves in combat")
	end
	view.Settle()
	env.UIParent:Hide()
	view.Settle()
	assert(not view.pane.current:IsVisible(), "positive control: the hidden UI hides the map")
	env.SetCombat(false)
	view.Settle()
	Once(view, "the UI shown after combat moves landed while it was hidden", function() env.UIParent:Show() end)
end

-- Layout's own operations, called outside any change by a module's event, Setup or Layout Mode: an element and the one
-- linked to it move together in one measurement and one draw.
local function Linked()
	local view = Lib.Open("Elements")
	local K, env = view.K, view.env
	for _, key in ipairs({ "Map.Target", "Map.Follower" }) do
		local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
		frame:SetSize(160, 40)
		K.Layout.Register(frame, key, { anchor = "BOTTOMLEFT", x = 400, y = 300 }, { label = key })
	end
	assert(K.Layout.Update("Map.Follower", { attachTo = "Map.Target", side = "above", offset = 8 }), "the follower links to the target")
	view.Settle()
	view.Fresh()
	return view, K.Layout, K
end

do
	local view, L = Linked()
	Once(view, "an element with one linked to it moved by a module's Layout.Update", function() assert(L.Update("Map.Target", { x = 520 })) end)
	Once(view, "an element with one linked to it switched off by its module", function() assert(L.SetLive("Map.Target", false)) end)
	Once(view, "an element with one linked to it switched on again", function() assert(L.SetLive("Map.Target", true)) end)
end

do
	local view, L, K = Linked()
	K.Store.Layout()["Map.Target"] = { x = 640 }
	Once(view, "an element with one linked to it refreshed after its saved place changed underneath", function() assert(L.Refresh("Map.Target")) end)
end

do
	local view, L = Linked()
	assert(L.Enter(), "positive control: Layout Mode opens")
	assert(L.Set("Map.Target", "x", 560) and L.Set("Map.Follower", "offset", 24))
	view.Settle()
	Once(view, "Layout Mode left without saving, putting two elements back", function() L.Exit(false) end)
end

-- A named layout applied by the setup wizard while the map shows: every module switch, place and setting it writes
-- lands in one measurement and one draw.
do
	local view = Lib.Open("Elements")
	local K = view.K
	local choice = K.Setup.NewChoice()
	choice.hudStyle, choice.layout = "frames", "DPS"
	Once(view, "the DPS layout applied by the setup wizard", function() assert(K.Setup.Apply(choice), "Setup.Apply takes DPS") end)
end

print("ok - one change measures and draws the Elements map once, in the same frame, and the map follows every layout change")
