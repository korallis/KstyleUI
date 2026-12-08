-- test-options-preview-show.lua: a settings preview catches up as it shows, once and only when it shows (DC-20261207-9, interrogate round 9). The window opened again on another page does no work on the old screen map; a targeted open lands on its row in one measurement and one draw; the Cooldowns preview shows a size or profile change made while the UI was hidden as the UI returns, and opened again on Cooldowns after combat started draws once, while opened on General it draws nothing; a refresh that fails, in any pass of the fit, or a box that fails to paint, is not counted as drawn, so the next comparison draws it; a preview with no model, Action Bars, shows a profile switched while the UI was hidden as it returns; the Cooldowns preview built on a plain frame, as the render gallery does, follows combat without errors.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local C = dofile("Tools/regression/cooldowns_env.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")

local function NoErrors(view, label)
	assert(#view.env._errors == 0 and view.K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(view.env._errors[1]))
end

-- Count(view, map, action) -> the measurements the map took and the anchors of its first box while action runs.
local function Count(view, map, action)
	local pages, first = view.ns.Pages, map.boxes[1]
	local elements, setPoint, measures, points = pages.Elements, first.SetPoint, 0, 0
	pages.Elements = function(...)
		if debug.getinfo(2, "S").source:find("KstyleUI_Options[/\\]Preview%.lua$") then measures = measures + 1 end
		return elements(...)
	end
	first.SetPoint = function(...)
		points = points + 1
		return setPoint(...)
	end
	action()
	pages.Elements, first.SetPoint = elements, setPoint
	return measures, points
end

-- The window closed on Elements, Data Bars switched off, and the window opened on About: the old map does no work.
do
	local view = Lib.Open("Elements", { before = function(K) K.Options.Write("DataBars", "enabled", true) end })
	local K, map = view.K, view.pane.current
	K.Options.Open(false)
	view.Settle()
	assert(not map:IsVisible(), "positive control: the closed window hides the map")
	K.Options.Write("DataBars", "enabled", false)
	view.Settle()
	local measures, points = Count(view, map, function()
		K.Options.Open("About")
		view.Settle()
	end)
	assert(view.ns.Window.State().page == "About" and not view.pane:IsShown(), "positive control: About opens with no preview")
	assert(measures == 0 and points == 0, "the window opened on About measures and draws the old map " .. measures .. " and " .. points .. " times")
	NoErrors(view, "the window opened on About")
end

-- A targeted open of a row in another Elements section, as a Layout Mode plate's double-click asks: one measurement
-- and one draw, colouring the row's section, as the open returns.
for _, closed in ipairs({ false, true }) do
	local view = Lib.Open("Elements", { before = function(K) K.Options.Write("UnitFrames", "enabled", true) end })
	local K, pane, window = view.K, view.pane, view.ns.Window
	local section = view.ns.Pages.ModuleLabel("UnitFrames")
	local target, inSection
	for _, item in ipairs(window.State().items) do
		if item.kind == "header" and not item.element then
			inSection = item.label == section
		elseif inSection and item.kind ~= "header" and item.element and item.label then
			target = { page = "Elements", element = item.element, module = item.module, key = item.key, labelTarget = item.label }
			break
		end
	end
	assert(target and pane.section ~= section, "positive control: a row under " .. section .. ", out of view")
	if closed then
		K.Options.Open(false)
		view.Settle()
	end
	local label = "a targeted open of " .. section .. (closed and " with the window closed" or " with the window open")
	local map, shown = pane.current, nil
	local measures, points = Count(view, map, function()
		assert(K.Options.Open(target), label .. ": the open lands on its row")
		shown = pane.section
		view.Settle()
	end)
	assert(shown == section and pane.section == section, label .. ": the map colours " .. tostring(shown) .. " as the open returns and " .. tostring(pane.section) .. " after the timers")
	assert(measures <= 1 and points == 1, label .. ": at most one measurement and one draw, took " .. measures .. " measurements and anchored the first box " .. points .. " times")
	NoErrors(view, label)
end

-- A refresh that fails is not counted as drawn: the next comparison draws the map, and it matches a fresh open.
do
	local view = Lib.Open("Elements")
	local K, map = view.K, view.pane.current
	local function Shown()
		local count = 0
		for _, box in ipairs(map.boxes) do
			if box:IsVisible() then count = count + 1 end
		end
		return count
	end
	assert(K.Options.Read("Integrations", "timerLane"), "positive control: the timer lane is on")
	local before, refresh = Shown(), map.Refresh
	map.Refresh = function() error("a drawing failure for the test", 0) end
	K.Options.Write("Integrations", "timerLane", false)
	map.Refresh = refresh
	assert(K.ErrorCount() > 0 and Shown() == before, "positive control: the failed refresh is reported and drew nothing")
	view.ns.Changed()
	local next = Shown()
	view.Fresh()
	assert(next == Shown() and next == before - 1, "the next comparison draws the lane's box away: " .. next .. " boxes, a fresh open " .. Shown())
end

-- A box that fails to paint is reported once, and the next comparison paints the map again, as a fresh open draws it.
do
	local view = Lib.Open("Elements")
	local K, map = view.K, view.pane.current
	local box, setPoint, failed = map.boxes[1], map.boxes[1].SetPoint, 0
	box.SetPoint = function(...)
		box.SetPoint = setPoint
		failed = failed + 1
		error("a box that fails to paint for the test", 0)
	end
	K.Options.Write("Integrations", "timerLane", false)
	box.SetPoint = setPoint
	assert(failed == 1 and K.ErrorCount() == 1, "positive control: one box failed to paint and was reported, " .. failed .. " failures and " .. K.ErrorCount() .. " reports")
	view.ns.Changed()
	local repaired = Lib.Content(view.pane)
	view.Fresh()
	assert(repaired == Lib.Content(view.pane), "the next comparison paints the map a box failed to paint, as a fresh open does")
end

-- A refresh that fails in the last passes of the fit, after the first pass drew: Bigger previews switched on fits the
-- preview again, and every snug pass throws. Each failure is reported, and the next comparison draws the preview as a
-- fresh open does.
for _, page in ipairs({ "Nameplates", "General", "Elements" }) do
	local view = Lib.Open(page)
	local K, frame = view.K, view.pane.current
	local refresh, drew, failed = frame.Refresh, 0, 0
	frame.Refresh = function(...)
		if debug.traceback("", 2):find("in function 'Snug'", 1, true) then
			failed = failed + 1
			error("a snug pass that fails for the test", 0)
		end
		drew = drew + 1
		return refresh(...)
	end
	K.Options.Write("OptionsPresentation", "preview", not K.Options.Read("OptionsPresentation", "preview"))
	view.Settle()
	frame.Refresh = refresh
	local label = page .. ", the snug passes failed"
	assert(drew >= 1 and failed >= 1, label .. ": positive control: an earlier pass drew and the snug passes failed, " .. drew .. " drew and " .. failed .. " failed")
	assert(K.ErrorCount() == failed, label .. ": positive control: each failure is reported once, " .. K.ErrorCount() .. " reports of " .. failed)
	view.ns.Changed()
	local repaired = Lib.Content(view.pane) .. "\n" .. Lib.Fit(view.pane)
	view.Fresh()
	assert(repaired == Lib.Content(view.pane) .. "\n" .. Lib.Fit(view.pane), label .. ": the next comparison draws and fits the preview as a fresh open does")
end

-- A preview with no model, Action Bars: a profile switched while the UI is hidden, to one that shows other keybinds,
-- shows as the UI returns.
do
	local view = Lib.Open("ActionBars")
	local K, env, pane = view.K, view.env, view.pane
	assert(pane.current and not pane.current.Model, "positive control: the Action Bars preview has no model")
	local hotkey = K.Options.Read("ActionBars", "bar1.hotkey")
	assert(K.Store.CopyProfile("Default", "Other keys") and K.Store.SetProfile("Other keys"), "positive control: the profile is made")
	K.Options.Write("ActionBars", "bar1.hotkey", not hotkey)
	view.Settle()
	local other = Lib.Content(pane)
	assert(K.Store.SetProfile("Default"), "positive control: back to the default profile")
	view.Settle()
	assert(Lib.Content(pane) ~= other, "positive control: the two profiles' previews differ")
	env.UIParent:Hide()
	view.Settle()
	assert(K.Store.SetProfile("Other keys"), "the profile switches while the UI is hidden")
	view.Settle()
	env.UIParent:Show()
	local atReturn = Lib.Content(pane)
	view.Settle()
	assert(atReturn == Lib.Content(pane), "the Action Bars preview changed after the UI returned")
	view.Fresh()
	assert(atReturn == Lib.Content(pane), "the Action Bars preview shows the profile switched while the UI was hidden as the UI returns, as a fresh open does")
	NoErrors(view, "the Action Bars profile switch")
end

-- The Cooldowns preview after Alt+Z: a size written and a profile switched while the UI is hidden show as it returns.
do
	local view = Lib.Open("Cooldowns")
	local K, env, pane = view.K, view.env, view.pane
	local frame = pane.current
	local function Width() return frame.rows.essential.icons[1]:GetWidth() end
	local function Returns(label, hidden)
		env.UIParent:Hide()
		view.Settle()
		assert(not frame:IsVisible(), label .. ": positive control: the hidden UI hides the preview")
		hidden()
		view.Settle()
		env.UIParent:Show()
		local atReturn = Width()
		view.Settle()
		local later = Width()
		view.Fresh()
		assert(atReturn == Width() and later == Width(), string.format("%s: the preview's icons are %g wide as the UI returns and %g after the timers; a fresh open draws %g", label, atReturn, later, Width()))
		NoErrors(view, label)
	end
	local size = K.Options.Read("Cooldowns", "essential.size")
	local other = size == 48 and 36 or 48
	Returns("the Essential size written while the UI was hidden", function() K.Options.Write("Cooldowns", "essential.size", other) end)
	assert(K.Store.CopyProfile("Default", "Other sizes") and K.Store.SetProfile("Other sizes"), "positive control: the profile is made")
	K.Options.Write("Cooldowns", "essential.size", size)
	view.Settle()
	Returns("a profile switched while the UI was hidden", function() assert(K.Store.SetProfile("Default")) end)
end

-- The Cooldowns preview with Glows only in combat, the window closed, combat started, and the window opened again: on
-- Cooldowns the preview draws once, on General it does no work.
local function CooldownsView()
	local saved = {
		version = 42,
		profiles = { Default = { Cooldowns = {
			enabled = true, path = "mirror", glowsInCombat = true,
			essential = { readyGlow = true, procGlow = true, onlyCooling = false },
		} } },
		characters = {},
	}
	local env, K = C.New({ saved = saved, cooldowns = C.Sample(), setup = function(e)
		e.SetCallLog(false)
		C.Game(e)
		e.C_AddOns = e.C_AddOns or {}
		e.C_AddOns.LoadAddOn = function(name)
			if name == "KstyleUI_Options" and not e._addons[name] then Load(O.Files(), e) end
			return true
		end
	end })
	K.Options.Open("Cooldowns")
	local view = Lib.Attach(env, K)
	view.Settle()
	return view
end
for _, page in ipairs({ "Cooldowns", "General" }) do
	local view = CooldownsView()
	local K, env = view.K, view.env
	local cooldowns = view.pane.current
	K.Options.Open(false)
	view.Settle()
	env.SetCombat(true)
	view.Settle()
	local refresh, redrawn = cooldowns.Refresh, 0
	cooldowns.Refresh = function(...)
		redrawn = redrawn + 1
		return refresh(...)
	end
	K.Options.Open(page)
	view.Settle()
	cooldowns.Refresh = refresh
	local want = page == "Cooldowns" and 1 or 0
	assert(redrawn == want, string.format("the window opened on %s after combat started while it was closed redraws the Cooldowns preview %d times, not %d", page, redrawn, want))
	NoErrors(view, "the window opened on " .. page)
	env.SetCombat(false)
end

-- The Cooldowns preview built on a plain frame, as the render gallery builds it, follows combat without errors.
do
	local env, K = C.New({ setup = C.Game })
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(280, 460)
	local preview = K.Options.Preview("Cooldowns")(parent)
	assert(preview:IsVisible() and K.ErrorCount() == 0, "positive control: the preview builds on a plain frame")
	env.SetCombat(true)
	env.SetCombat(false)
	assert(K.ErrorCount() == 0 and #env._errors == 0, "the preview on a plain frame follows combat without errors: " .. tostring(env._errors[1]))
end

print("ok - a settings preview catches up as it shows, once, and only when it shows")
