-- test-options-preview-restyle.lua: a widget-kit restyle that changes nothing a preview draws restyles the preview's widgets and lays nothing out (DC-20261207-9, r4.3, B4). Slim bright switches, written directly and from a search, on General's sample, its Existing addons lanes, Elements, Profiles and a module's preview, and with the window closed, shows, places and redraws no preview and anchors no sample text, while the restyle still reaches the sample; a change of the HUD style, which changes the theme, or of the profile refits the preview as a fresh open would; and the sample lays itself out in one pass.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

-- Watches what a restyle does to the shown preview: its own Restyle runs, and every anchor of its regions and children.
local function Anchors(frame)
	local count, restyles, undo = 0, 0, {}
	local function Wrap(object)
		local setPoint = object.SetPoint
		undo[#undo + 1] = function() object.SetPoint = setPoint end
		object.SetPoint = function(...)
			count = count + 1
			return setPoint(...)
		end
		if object.GetRegions then
			for _, region in ipairs({ object:GetRegions() }) do Wrap(region) end
		end
		if object.GetChildren then
			for _, child in ipairs({ object:GetChildren() }) do Wrap(child) end
		end
	end
	Wrap(frame)
	local restyle = frame.Restyle
	frame.Restyle = function(...)
		restyles = restyles + 1
		return restyle(...)
	end
	return function()
		for i = #undo, 1, -1 do undo[i]() end
		frame.Restyle = restyle
		return count, restyles
	end
end

local function Switches(view, search)
	local K = view.K
	local value = K.Options.Read("OptionsPresentation", "switches")
	if search then
		W.Click(Lib.Toggle(view, function(item) return item.module == "OptionsPresentation" and item.key == "switches" end))
	else
		K.Options.Write("OptionsPresentation", "switches", not value)
	end
	assert(K.Options.Read("OptionsPresentation", "switches") == not value, "Slim bright switches changes")
	view.Settle()
end

local PAGES = {
	{ "General" },
	{ "General", "Existing addons" },
	{ "Elements" },
	{ "Profiles" },
	{ "Minimap" },
}
for _, spec in ipairs(PAGES) do
	local where = spec[1] .. (spec[2] and (" at " .. spec[2]) or "")
	local view = Lib.Open(spec[1], { section = spec[2] })
	local pane = view.pane
	for _, search in ipairs({ false, true }) do
		local how = where .. (search and ", from a search" or "")
		if search then Lib.Search(view, view.K.L["Slim bright switches"]) end
		local frame, before = pane.current, Lib.Content(pane)
		local stop = Anchors(frame)
		local did, restyled, done = view.Watch(function() Switches(view, search) end)
		local anchors, restyles = stop()
		assert(not restyled and did == 0, string.format("Slim bright switches on %s works on the preview: shown %d, placed %d, redrawn %d", how, done.show, done.place, done.refresh))
		-- A module's preview restyles as its module chose; the built-in previews lay nothing out.
		assert(spec[1] == "Minimap" or anchors == 0, "Slim bright switches on " .. how .. " anchors the preview " .. anchors .. " times")
		assert(Lib.Content(pane) == before, "Slim bright switches on " .. how .. " changes what the preview draws")
		if frame.Restyle then assert(restyles >= 1, "positive control: the restyle reaches the preview on " .. how) end
		if search then Lib.Search(view, "") end
	end
end

-- With the window closed, the restyle lays nothing out.
do
	local view = Lib.Open("General")
	local frame = view.pane.current
	view.K.Options.Open(false)
	view.Settle()
	local stop = Anchors(frame)
	local did, _, done = view.Watch(function() Switches(view, false) end)
	local anchors, restyles = stop()
	assert(did == 0 and anchors == 0, string.format("Slim bright switches with the window closed works on the preview: placed %d, redrawn %d, anchored %d", done.place, done.refresh, anchors))
	assert(restyles >= 1, "positive control: the restyle reaches the closed window's sample")
end

-- A theme change (the HUD style) refits the preview, which then matches a fresh open.
for _, page in ipairs({ "General", "Elements" }) do
	local view = Lib.Open(page)
	for _, style in ipairs({ "frames", "medallions" }) do
		local did, restyled = view.Watch(function()
			view.K.Options.Write("HudStyle", "style", style)
			view.Settle()
		end)
		assert(restyled and did > 0, "positive control: the HUD style " .. style .. " refits the preview on " .. page)
		local live, fit = Lib.Content(view.pane), Lib.Fit(view.pane)
		local _, freshFit = view.Fresh()
		assert(Lib.Content(view.pane) == live and freshFit == fit, "the HUD style " .. style .. " on " .. page .. " leaves the preview as a fresh open shows it")
	end
end

-- The typography sample lays itself out in one pass. The pane centres a sized preview, so the sample's own size moves its
-- left edge, and its texts snap to that edge on screen; laid out once from a size another scale left, every text sits
-- where a second layout puts it.
do
	local view = Lib.Open("General")
	local K = view.K
	local holder = view.env.CreateFrame("Frame", nil, K.Scale.Root())
	holder:SetSize(301, 401)
	holder:SetPoint("CENTER", K.Scale.Root(), "CENTER", 0.3, 0)
	local sample = view.ns.Preview.Sample(holder)
	sample:SetPoint("CENTER", holder, "CENTER")
	local function Places()
		local out = {}
		for _, region in ipairs({ sample:GetRegions() }) do
			if region.GetText and region:GetNumPoints() > 0 then
				local point, _, relative, x, y = region:GetPoint(1)
				out[#out + 1] = string.format("%s %s %.4f %.4f", point, relative, x, y)
			end
		end
		return table.concat(out, " | ")
	end
	K.Widgets.Size(sample, 37, 11)
	sample:Refresh()
	local once = Places()
	sample:Refresh()
	assert(once ~= "" and Places() == once, "one layout of the sample leaves its texts where a second puts them\n  once:  " .. once .. "\n  twice: " .. Places())
end

-- A profile change refits the preview, which then matches a fresh open: to a copy under the other HUD style and back.
for _, page in ipairs({ "General", "Elements" }) do
	local view = Lib.Open(page)
	local K = view.K
	local style = K.Options.Read("HudStyle", "style")
	assert(K.Store.CopyProfile("Default", "Other"), "a copy of the profile")
	assert(K.Store.SetProfile("Other"), "the copy is chosen")
	K.Options.Write("HudStyle", "style", style == "frames" and "medallions" or "frames")
	view.Settle()
	for _, name in ipairs({ "Default", "Other", "Default" }) do
		local did = view.Watch(function()
			assert(K.Store.SetProfile(name), "the profile " .. name .. " is chosen")
			view.Settle()
		end)
		assert(did > 0, "positive control: choosing the profile " .. name .. " refits the preview on " .. page)
		local live, fit = Lib.Content(view.pane), Lib.Fit(view.pane)
		local _, freshFit = view.Fresh()
		assert(Lib.Content(view.pane) == live and freshFit == fit, "choosing the profile " .. name .. " on " .. page .. " leaves the preview as a fresh open shows it")
	end
end

print("ok - a restyle that changes nothing a preview draws lays nothing out")
