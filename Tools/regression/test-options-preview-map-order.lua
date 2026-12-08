-- test-options-preview-map-order.lua: the Elements and Panels screen maps draw every box whatever the order it is anchored and shown in, and measure and draw once per change (DC-20261207-9, B1). A map built while the pane is hidden (anchored, then shown) and a pooled box hidden and used again (a lane switched off and on, on Elements and on Panels) draw at once; the cached map shown again from a search measures once and anchors each box once, and the previews switched off and on show or hide it as the click returns; a module switched off while its section shows, by its setting or by Modules.Disable, colours the section that now shows in one draw as the switch returns; the window scaled draws the boxes again at the new scale without measuring; every time the map draws what a fresh open draws.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

local function Boxes(map)
	local shown, drawn = 0, 0
	for _, box in ipairs(map.boxes) do
		if box:IsVisible() then
			shown = shown + 1
			if box:IsRectValid() then drawn = drawn + 1 end
		end
	end
	return shown, drawn
end

-- Count(view, map, action) -> the measurements map took and the anchors of its first box while action runs. A
-- measurement is one walk of the layout's elements by the map; reads made by anything else are not counted.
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

-- Every shown box draws, and the map draws what a fresh open of the page draws.
local function Right(view, label)
	assert(#view.env._errors == 0 and view.K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(view.env._errors[1]))
	local map = view.pane.current
	local shown, drawn = Boxes(map)
	assert(map:IsVisible() and shown > 0 and drawn == shown, label .. ": " .. shown .. " boxes shown, " .. drawn .. " drawn")
	local live = Lib.Content(view.pane)
	view.Fresh()
	assert(Lib.Content(view.pane) == live, label .. ": the map differs from a fresh open")
end

-- Anchored, then shown: the first open of Elements after a page with no preview builds and draws the map while the
-- pane is hidden, and the pane shows it after, with one measurement and one draw as the open returns and none after.
do
	local view = Lib.Open("General")
	local K, pages = view.K, view.ns.Pages
	K.Options.Open("About")
	view.Settle()
	assert(not view.pane:IsShown(), "About shows no preview")
	local elements, settle, measures, draws = pages.Elements, K.Callbacks.Settle, 0, 0
	pages.Elements = function(...)
		if debug.getinfo(2, "S").source:find("KstyleUI_Options[/\\]Preview%.lua$") then measures = measures + 1 end
		return elements(...)
	end
	K.Callbacks.Settle = function(owner, fn, phase)
		if owner ~= view.pane and debug.getinfo(2, "S").source:find("KstyleUI_Options[/\\]Preview%.lua$") then
			local draw = fn
			fn = function(...) draws = draws + 1 return draw(...) end
		end
		return settle(owner, fn, phase)
	end
	K.Options.Open("Elements")
	local atReturn = { measures, draws }
	view.Settle()
	pages.Elements, K.Callbacks.Settle = elements, settle
	assert(view.pane.current and view.pane.current.boxes[1], "positive control: the first open builds the map and draws its boxes")
	assert(atReturn[1] == 1 and atReturn[2] == 1, string.format("the first open of Elements measures once and draws once as it returns, took %d measurements and %d draws", atReturn[1], atReturn[2]))
	assert(measures == 1 and draws == 1, string.format("the first open of Elements does no more work after it returns, %d measurements and %d draws in all", measures, draws))
	Right(view, "the map built while the pane was hidden")
end

-- A pooled box hidden and used again: a lane switched off and on, on Elements and on Panels. Each change measures the
-- layout once and anchors each box once.
for _, page in ipairs({ "Elements", "Panels" }) do
	local view = Lib.Open(page)
	local K = view.K
	local shownBefore = Boxes(view.pane.current)
	for _, on in ipairs({ false, true }) do
		local label = page .. ", the timer lane " .. (on and "on" or "off")
		local measures, points = Count(view, view.pane.current, function()
			K.Options.Write("Integrations", "timerLane", on)
			view.Settle()
		end)
		assert(measures == 1 and points == 1, label .. ": one measurement and one draw, took " .. measures .. " measurements and anchored the first box " .. points .. " times")
		assert(Boxes(view.pane.current) == shownBefore - (on and 0 or 1), label .. ": the lane's box " .. (on and "shows" or "goes"))
		Right(view, label)
	end
end

-- Shown, then anchored: the cached Elements map shown again from a search measures once and anchors each box once.
do
	local view = Lib.Open("Elements")
	local K, pane = view.K, view.pane
	local map = pane.current
	local label = K.L["Previews on Elements and Profiles"]
	Lib.Search(view, label)
	local function Switch()
		W.Click(Lib.Toggle(view, function(item) return item.label == label end))
		local atReturn = pane:IsShown() and Lib.Content(pane)
		view.Settle()
		assert(atReturn == (pane:IsShown() and Lib.Content(pane)), "the previews switched " .. (pane:IsShown() and "on" or "off") .. " show or hide the map as the click returns, not at the window's refresh")
	end
	Switch()
	assert(not pane:IsShown(), "the previews switched off from the search hide the pane")
	local measures, points = Count(view, map, Switch)
	assert(pane:IsVisible() and pane.current == map, "the previews switched on again show the cached map")
	assert(measures == 1 and points == 1, "the cached map shows with one measurement and one draw, took " .. measures .. " measurements and anchored the first box " .. points .. " times")
	Lib.Search(view, "")
	Right(view, "the cached map shown again from a search")
end

-- A module switched off while its section shows on Elements, by its setting or by Modules.Disable: the list loses the
-- section, and the map colours the section that now shows, in one draw, as the switch returns.
local function Colours(map)
	local out = {}
	for _, box in ipairs(map.boxes) do
		if box:IsVisible() then out[#out + 1] = string.format("%.2f/%.2f/%.2f/%.2f", box:GetVertexColor()) end
	end
	return table.concat(out, " ")
end

local SWITCHED_OFF = {
	{ module = "DataBars", how = "written off", run = function(K) K.Options.Write("DataBars", "enabled", false) end },
	{ module = "UnitFrames", how = "switched off by Modules.Disable", run = function(K) assert(K.Modules.Disable("UnitFrames")) end },
}
for _, case in ipairs(SWITCHED_OFF) do
	local module = case.module
	local view = Lib.Open("Elements", { before = function(K)
		for _, each in ipairs({ "DataBars", "UnitFrames", "Nameplates" }) do K.Options.Write(each, "enabled", true) end
	end })
	local K, pane = view.K, view.pane
	local section = view.ns.Pages.ModuleLabel(module)
	local list = view.ns.Window.Parts().content
	for i, item in ipairs(view.ns.Window.State().items) do
		if item.kind == "header" and item.label == section then list:ScrollToIndex(i, true, "TOP") break end
	end
	view.Settle()
	assert(pane.section == section, "positive control: the map colours " .. section .. ", not " .. tostring(pane.section))
	local label = module .. " " .. case.how .. " while its section shows"
	local colours, shown
	local measures, points = Count(view, pane.current, function()
		case.run(K)
		colours, shown = Colours(pane.current), pane.section
		view.Settle()
	end)
	assert(pane.section ~= section, label .. ": positive control: another section shows")
	assert(shown == pane.section and colours == Colours(pane.current), label .. ": the map colours " .. tostring(shown) .. " as the write returns and " .. tostring(pane.section) .. " after the window's refresh")
	assert(measures == 1 and points == 1, label .. ": one measurement and one draw, took " .. measures .. " measurements and anchored the first box " .. points .. " times")
	Right(view, label)
end

-- A search result clicked on Elements jumps to a row in another section: the map draws once, already colouring the
-- section the jump puts in view, as the click returns.
do
	local view = Lib.Open("Elements", { before = function(K)
		for _, each in ipairs({ "DataBars", "UnitFrames", "Nameplates" }) do K.Options.Write(each, "enabled", true) end
	end })
	local pane, window = view.pane, view.ns.Window
	local section = view.ns.Pages.ModuleLabel("UnitFrames")
	local target, inSection
	for _, item in ipairs(window.State().items) do
		if item.kind == "header" and not item.element then
			inSection = item.label == section
		elseif inSection and item.kind ~= "header" and item.element and item.label then
			target = item
			break
		end
	end
	assert(target, "positive control: Elements lists a row of an element under " .. section)
	assert(pane.section ~= section, "positive control: another section is in view before the jump")
	Lib.Search(view, target.label)
	local list, result = window.Parts().content, nil
	for index, item in ipairs(window.State().items) do
		if item.page == "Elements" and item.element == target.element and item.label == target.label then
			list:ScrollToIndex(index, true)
			view.Settle()
			for _, row in ipairs(list.rows) do
				if row:IsShown() and row.index == index then result = row end
			end
			break
		end
	end
	assert(result and window.Taking(result.item), "positive control: the search lists the row as a result that jumps")
	local colours, shown
	local measures, points = Count(view, pane.current, function()
		W.Up(result, "LeftButton")
		colours, shown = Colours(pane.current), pane.section
		view.Settle()
	end)
	local label = "a search result jumping to " .. section
	assert(pane.section == section, label .. ": the jump puts the section in view, got " .. tostring(pane.section))
	assert(shown == section and colours == Colours(pane.current), label .. ": the map colours " .. tostring(shown) .. " as the click returns and " .. tostring(pane.section) .. " after the timers")
	assert(measures <= 1 and points == 1, label .. ": at most one measurement and one draw, took " .. measures .. " measurements and anchored the first box " .. points .. " times")
	Right(view, label)
end

-- Alt+Z: the accent changes while the whole UI is hidden and no box moves. As the UI returns the map's highlighted
-- section wears the new accent at once, drawn from the measurement it has.
do
	local view = Lib.Open("Elements", { before = function(K)
		K.Options.Write("UnitFrames", "enabled", true)
		K.Options.Write("Appearance", "accentSource", "custom")
	end })
	local K, env, pane = view.K, view.env, view.pane
	local section = view.ns.Pages.ModuleLabel("UnitFrames")
	local list = view.ns.Window.Parts().content
	for i, item in ipairs(view.ns.Window.State().items) do
		if item.kind == "header" and not item.element and item.label == section then list:ScrollToIndex(i, true, "TOP") break end
	end
	view.Settle()
	assert(pane.section == section, "positive control: the map colours " .. section .. ", not " .. tostring(pane.section))
	local before = Colours(pane.current)
	env.UIParent:Hide()
	view.Settle()
	assert(not pane.current:IsVisible(), "positive control: the hidden UI hides the map")
	local accent = { K.Tokens.Color("accent") }
	K.Options.Write("Appearance", "accentColor", Lib.Other(K, K.Options.Row("Appearance", "accentColor"), K.Options.Read("Appearance", "accentColor")))
	view.Settle()
	assert(K.Tokens.Color("accent") ~= accent[1], "positive control: the accent colour changes while the UI is hidden")
	local atReturn
	local measures, points = Count(view, pane.current, function()
		env.UIParent:Show()
		atReturn = Colours(pane.current)
		view.Settle()
	end)
	local label = "the accent changed while the UI was hidden"
	assert(atReturn ~= before, label .. ": the map wears the new accent as the UI returns")
	assert(atReturn == Colours(pane.current), label .. ": the map changed after the UI returned")
	assert(measures == 0 and points <= 1, label .. ": no measurement and at most one draw, took " .. measures .. " measurements and anchored the first box " .. points .. " times")
	Right(view, label)
end

-- The window scaled: the boxes draw again at the new scale from the last measurement.
do
	local view = Lib.Open("Elements")
	for _, scale in ipairs({ 0.8, 1 }) do
		local _, points = Count(view, view.pane.current, function()
			view.K.Layout.Set("Options.Window", "scale", scale)
			view.Settle()
		end)
		assert(points >= 1, "the window at scale " .. scale .. " draws the boxes again")
		Right(view, "the window at scale " .. scale)
	end
end

print("ok - the screen maps draw every box whatever the order, measuring and drawing once per change")
