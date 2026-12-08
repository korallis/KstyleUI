-- test-options-preview-restyle-order.lua: the settings preview draws from its own restyle, whichever order the kit restyles it in, with no frame of waiting (DC-20261207-9, crew 19:26). The HUD style, the Interface size and Slim bright switches each change on built-in and module pages, Nameplates also with its module running, once in the kit's own walk, which reaches the pane before the preview it holds, and once with the preview restyled before the walk reaches the pane. Before any timer runs, the pane and the list beside it already match a fresh open of the page, and running the timers afterwards changes nothing.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

-- The pane's fit, every shown rect of its preview and the list's right edge.
local function Window(view)
	local rects = Lib.Rects(view.pane.current)
	rects[#rects + 1] = "fit " .. Lib.Fit(view.pane)
	rects[#rects + 1] = string.format("list right %.3f", view.ns.Window.Parts().content:GetRight())
	return rects
end

-- Runs change in one restyle order and returns the order the pane and its preview restyled in. In the kit's walk the
-- pane comes before the preview it holds; with the preview first, the pane's restyle waits until change has restyled
-- everything else, and runs straight after it, still before any timer.
local function InOrder(view, previewFirst, change)
	local pane, frame = view.pane, view.pane.current
	local seen = {}
	local function Spy(object, name)
		local restyle = object.Restyle
		object.Restyle = function(...)
			seen[#seen + 1] = name
			return restyle(...)
		end
		return restyle
	end
	local paneRestyle = Spy(pane, "pane")
	local frameRestyle = frame.Restyle and Spy(frame, "preview")
	local spied = pane.Restyle
	if previewFirst then
		local asked = false
		pane.Restyle = function() asked = true end
		change()
		pane.Restyle = spied
		if asked then pane:Restyle() end
	else
		change()
	end
	pane.Restyle = paneRestyle
	if frameRestyle then frame.Restyle = frameRestyle end
	return seen
end

local function First(seen, name)
	for i, entry in ipairs(seen) do
		if entry == name then return i end
	end
end

local function Last(seen, name)
	for i = #seen, 1, -1 do
		if seen[i] == name then return i end
	end
end

local CHANGES = {
	{ "the HUD style", "HudStyle", "style" },
	{ "the Interface size", "Appearance", "uiScale" },
	{ "Slim bright switches", "OptionsPresentation", "switches" },
}
-- Each page, and Nameplates again with its module running, whose own HUD style handler runs after the kit's restyle.
local PAGES = {
	{ "General" }, { "Elements" }, { "Profiles" }, { "Minimap" }, { "Cooldowns" }, { "Nameplates" },
	{ "Nameplates", running = true },
}

local checked = 0
for _, spec in ipairs(PAGES) do
	local page = spec[1]
	local view = Lib.Open(page, { before = function(K)
		K.Options.Write("Appearance", "uiScaleAuto", false)
		if spec.running then K.Options.Write(page, "enabled", true) end
	end })
	local K = view.K
	if spec.running then
		page = page .. " with its module running"
		assert(K.Modules.IsRunning("Nameplates"), "positive control: Nameplates runs")
	end
	for _, previewFirst in ipairs({ false, true }) do
		for _, change in ipairs(CHANGES) do
			local label, module, key = change[1], change[2], change[3]
			local how = string.format("%s on %s, %s", label, page, previewFirst and "the preview restyled first" or "in the kit's walk")
			local value = K.Options.Read(module, key)
			local seen = InOrder(view, previewFirst, function()
				K.Options.Write(module, key, Lib.Other(K, K.Options.Row(module, key), value))
			end)
			local pane = First(seen, "pane")
			assert(pane, "positive control: " .. how .. " restyles the pane")
			if First(seen, "preview") then
				local order = previewFirst and First(seen, "preview") < pane or not previewFirst and Last(seen, "preview") > pane
				assert(order, "positive control: " .. how .. " restyles in that order: " .. table.concat(seen, ", "))
			end
			local live = Window(view)
			view.Settle()
			local later = Lib.FirstDifference(live, Window(view))
			assert(not later, how .. ": the window changed after a frame of waiting: " .. tostring(later))
			view.Fresh()
			local fresh = Lib.FirstDifference(live, Window(view))
			assert(not fresh, how .. ": the window differs from a fresh open before any timer runs: " .. tostring(fresh))
			checked = checked + 1
		end
	end
	assert(#view.env._errors == 0 and K.ErrorCount() == 0, "no Lua errors on " .. page .. ": " .. tostring(view.env._errors[1]))
end
assert(checked == #PAGES * #CHANGES * 2, "every page, change and order is checked: " .. checked)

print("ok - the preview draws from its own restyle in either order, with no frame of waiting")
