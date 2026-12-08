-- test-options-preview-map-once.lua: one change draws the Elements map once and in the same frame (DC-20261207-9: Codex r5 Major 1, crew 00:40, Lee 00:43). With Data Bars running, the Interface size, the Data bar switched off and on from a search, and a profile switch each measure the layout once and draw the map once before the change returns. The map then already equals a fresh open, and running the timers changes nothing, so no in-between layout is ever shown. Changes the layout applies with no layout setting of their own reach the map before they return too: Nameplates switched on adds its box, the Essential size widens the cooldown box, a module resizing its own frame moves its box, and a move made in combat lands on the map as combat ends.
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

-- Follows(view, label, action): the map is current when action returns, before any timer runs.
local function Follows(view, label, action)
	local before = Map(view)
	action()
	local live = Map(view)
	NoErrors(view, label)
	view.Settle()
	Current(view, label, before, live)
end

-- Nameplates switched on: its plate joins the layout without a layout setting written.
do
	local view = Lib.Open("Elements")
	Follows(view, "Nameplates switched on", function() view.K.Options.Write("Nameplates", "enabled", true) end)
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
	Follows(view, "the Essential size at 48", function() K.Options.Write("Cooldowns", "essential.size", 48) end)
end

-- A module resizing its own frame: the timer lane grows wider with nothing written.
do
	local view = Lib.Open("Elements")
	local frame = view.K.Layout.Element("integrations.timerLane").frame
	Follows(view, "the timer lane's frame grown", function() frame:SetWidth(frame:GetWidth() + 37) end)
end

-- A move made in combat: the player frame is protected, so the layout moves it when combat ends.
do
	local view = Lib.Open("Elements", { before = function(K) K.Options.Write("UnitFrames", "enabled", true) end })
	local K, env = view.K, view.env
	U.Lockdown(env, env._addons.KstyleUI_UnitFrames)
	assert(K.Layout.Element("unitframes.player").frame:IsProtected(), "positive control: the player frame is protected")
	env.SetCombat(true)
	view.Settle()
	local x = K.Layout.Get("unitframes.player").x
	assert(K.Layout.Set("unitframes.player", "x", x + 280), "the move is saved in combat")
	view.Settle()
	Follows(view, "the player frame moved in combat, as combat ends", function() env.SetCombat(false) end)
end

print("ok - one change measures and draws the Elements map once, in the same frame, and the map follows every layout change")
