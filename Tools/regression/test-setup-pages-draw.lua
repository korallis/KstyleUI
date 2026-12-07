-- test-setup-pages-draw.lua: every setup step draws its content in enUS and deDE, on its first show and after moving back and forth, where content held in a ScrollFrame counts as undrawn as the client left it on Welcome and Modules; every shown texture has a valid rect, each step's own content sits inside its visible area and its scroll view clips it at an offset inside its range, a Modules list taller than its view scrolls to its last note and no further and keeps its offset through a layout replay, window scale changes and a shorter list, Your addons keeps its offset through scale changes with readable notes off, and All on and All off still set every module switch.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local Fake = dofile("Tools/regression/addons_fake.lua")

-- Reported 2026-12-06 on a deDE client (DC-20261206-1, then DC-20261206-2 after #1141): Modules drew its note and All on /
-- All off but no switch, still after going back and forth, and Welcome drew nothing but Keep my UI and Next. All the two
-- steps left undrawn sat in a ScrollFrame's scroll child; every frame outside one drew, there and on HUD style and Layout.
-- Why the client left those scroll children undrawn is not measured: two fixes to when their rect is taken (#792, #1141)
-- did not hold. This file models the reading: anything under a ScrollFrame is undrawn.
local NAMES = { "Welcome", "HUD style", "Layout", "Modules", "Your addons", "Summary" }

local function InScrollFrame(region)
	local node = region:GetParent()
	while node do
		if node:GetObjectType() == "ScrollFrame" then return true end
		node = node:GetParent()
	end
	return false
end

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and (InScrollFrame(region) or region:GetObjectType() == "Texture" and not region:IsRectValid()) then
			into[#into + 1] = region
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Clip(region)
	local node = region:GetParent()
	while node do
		if node:DoesClipChildren() then return node end
		node = node:GetParent()
	end
end

local function InView(region)
	local top, bottom = region:GetTop(), region:GetBottom()
	if not (region:IsVisible() and top and bottom and top > bottom) then return false end
	local clip = Clip(region)
	return not clip or bottom < clip:GetTop() and top > clip:GetBottom()
end

local function View(panel, step)
	if step == 1 then return panel.pages[1].scroll end
	if step == 4 then return panel.moduleScroll end
	if panel.pages[step] == panel.addonsPage then return panel.addons.scroll end
end

local function InBody(region, view)
	local top, bottom = region:GetTop(), region:GetBottom()
	return region:IsVisible() and top and bottom and top <= view.body:GetTop() + 0.01 and bottom >= view.body:GetBottom() - 0.01
end

local function AtOffset(view)
	return math.abs(view.body:GetTop() - view:GetTop() - view:Offset()) < 0.01
end

local function InRange(view)
	return view:Offset() >= 0 and (view:Offset() == 0 or view.body:GetBottom() <= view:GetBottom() + 0.01)
end

local function Content(K, panel, step)
	local regions = {}
	local function Add(region) regions[#regions + 1] = region end
	if step == 1 then
		local branded = panel.pages[1].branded
		Add(panel.welcomeTitle)
		Add(branded.body)
		Add(branded.pictures)
		Add(branded.list)
	elseif step == 2 then
		for _, card in pairs(panel.styleCards) do Add(card.title) end
	elseif step == 3 then
		for _, card in pairs(panel.cards) do Add(card.title) end
	elseif step == 4 then
		local toggles = panel.toggles
		Add(toggles[K.Setup.PICKER[1].name])
		Add(toggles[K.Setup.PICKER[9].name])
	elseif panel.pages[step] == panel.addonsPage then
		Add(panel.addons.active[1].title)
		Add(panel.addons.active[1].active[1].control)
	else
		Add(panel.summary)
	end
	return regions
end

local function Check(K, panel, label)
	local step = K.Setup.Step()
	local name = NAMES[step]
	local undrawn = Undrawn(panel, {})
	local first = undrawn[1]
	assert(#undrawn == 0, label .. ": " .. name .. " leaves " .. #undrawn .. " shown regions undrawn, the first a " .. tostring(first and first:GetObjectType())
		.. (first and InScrollFrame(first) and " held in a ScrollFrame" or " with an invalid rect"))
	local content = Content(K, panel, step)
	assert(#content > 0, label .. ": " .. name .. " has content to check")
	local view = View(panel, step)
	for i, region in ipairs(content) do
		assert(InView(region), label .. ": " .. name .. "'s content " .. i .. " shows inside its visible area")
		assert(not view or Clip(region) == view, label .. ": " .. name .. "'s scroll view clips its content " .. i)
	end
	assert(not view or AtOffset(view) and InRange(view), label .. ": " .. name .. "'s list sits at its offset, inside its range")
	if panel.pages[step] == panel.addonsPage then
		assert(#panel.addons.active > 0, label .. ": Your addons lists the fake addons")
		for _, group in ipairs(panel.addons.active) do
			assert(InBody(group.title, view), label .. ": " .. tostring(group.title:GetText()) .. " shows in the Your addons list")
			for _, item in ipairs(group.active) do
				assert(InBody(item.control, view) and InBody(item.note, view), label .. ": " .. item.row.module .. "." .. item.row.key .. " shows its control and note in the Your addons list")
			end
		end
	end
	if step == 4 then
		for _, entry in ipairs(K.Setup.PICKER) do
			local toggle = panel.toggles[entry.name]
			assert(toggle:IsVisible() and toggle:GetNumPoints() > 0, label .. ": " .. entry.name .. " has a shown, placed switch")
			assert(toggle:GetTop() <= panel.moduleBody:GetTop() + 0.01, label .. ": " .. entry.name .. " sits inside the list")
		end
	end
end

local function Lowest(K, panel)
	local lowest
	for _, entry in ipairs(K.Setup.PICKER) do
		local note = panel.toggles[entry.name].note
		if not lowest or note:GetBottom() < lowest:GetBottom() then lowest = note end
	end
	return lowest
end

local function AtEnd(K, view)
	local bottom, floor = view.body:GetBottom(), view:GetBottom()
	return bottom <= floor + 0.01 and bottom >= floor - K.Scale.Pixel(1) / K.Widgets.ScaleFactor(view)
end

local function CheckScales(K, view, label, Settle)
	local wheel, before = view:GetScript("OnMouseWheel"), K.Layout.Get("setup.window").scale
	for _, scale in ipairs({ 0.65, 1, 0.65 }) do
		for _ = 1, 60 do wheel(view, -1) end
		K.Layout.Set("setup.window", "scale", scale)
		Settle()
		assert(view.body:GetHeight() > view:GetHeight(), label .. ": the list still runs past its view at window scale " .. scale)
		assert(view:Offset() > 0 and AtOffset(view) and InRange(view), label .. ": window scale " .. scale .. " keeps the list at its offset and its end no higher than the view's")
	end
	K.Layout.Set("setup.window", "scale", before)
	Settle()
end

local function CheckAddonsScales(K, panel, label, Settle)
	assert(K.Setup.Go(5))
	for _, group in ipairs(panel.addons.active) do
		for _, item in ipairs(group.active) do item.note:SetText(string.rep(item.row.help .. " ", 12)) end
	end
	K.Options.Write("Setup", "readableNotes", false)
	Settle()
	CheckScales(K, panel.addons.scroll, label .. " Your addons with readable notes off", Settle)
	K.Options.Write("Setup", "readableNotes", true)
	panel.addons:Refresh()
	Settle()
end

local function CheckScrolling(K, panel, label, Settle)
	local view, note = panel.moduleScroll, panel.toggles[K.Setup.PICKER[#K.Setup.PICKER].name].note
	local text = note:GetText()
	note:SetText(string.rep(text .. " ", 24))
	assert(K.Setup.Go(3) and K.Setup.Go(4))
	local last = Lowest(K, panel)
	assert(last:GetBottom() < view:GetBottom() and panel.moduleBar:IsShown(), label .. ": a long note runs the Modules list past its view and shows the scroll thumb")
	local wheel = view:GetScript("OnMouseWheel")
	for _ = 1, 60 do wheel(view, -1) end
	assert(view:Offset() > 0 and AtOffset(view), label .. ": the wheel moves the list up by its offset")
	assert(AtEnd(K, view), label .. ": the wheel stops with the list's end on the view's last whole pixel, not past it")
	assert(InView(last), label .. ": the wheel reaches the last note")
	local offset = view:Offset()
	K.Widgets.PlaceAgain()
	assert(view:Offset() == offset and AtOffset(view), label .. ": a layout replay keeps the list at its offset")
	CheckScales(K, view, label .. " Modules", Settle)
	note:SetText(text)
	assert(K.Setup.Go(3) and K.Setup.Go(4))
	Settle()
	assert(AtOffset(view) and InRange(view), label .. ": a shorter list keeps its offset inside its range")
end

local function Button(frame, text)
	for _, child in ipairs({ frame:GetChildren() }) do
		if child.GetText and child:GetText() == text then return child end
	end
end

for _, locale in ipairs({ "enUS", "deDE" }) do
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
		local label = locale .. " " .. screen[1] .. "x" .. screen[2]
		local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, screen[1], screen[2], function(e)
			Fake.Install(e)
			e.GetLocale = function() return locale end
		end)
		local function Settle()
			W.Settle(env)
			env.RunTimers()
		end
		assert(K.Setup.Open(true))
		local panel = K.Setup.window
		for step = 1, #NAMES do
			if step > 1 then W.Click(panel.next) end
			assert(K.Setup.Step() == step, label .. ": Next reaches " .. NAMES[step])
			Check(K, panel, label .. " first show")
			Settle()
			Check(K, panel, label .. " a frame after the first show")
		end
		for _, target in ipairs({ 1, 4, 3, 4, 5, 4, 2, 1, 6, 4, 1 }) do
			assert(K.Setup.Go(target))
			Check(K, panel, label .. " back on step " .. target)
			Settle()
			Check(K, panel, label .. " a frame after going back to step " .. target)
		end

		assert(K.Setup.Go(4))
		for _, case in ipairs({ { K.L["All off"], false }, { K.L["All on"], true } }) do
			local button = assert(Button(panel.pages[4], case[1]), label .. ": Modules has " .. case[1])
			W.Click(button)
			Settle()
			for _, entry in ipairs(K.Setup.PICKER) do
				assert(panel.toggles[entry.name]:GetValue() == case[2] and K.Setup.Choice().modules[entry.name] == case[2], label .. ": " .. case[1] .. " sets " .. entry.name)
			end
			Check(K, panel, label .. " after " .. case[1])
		end

		CheckScrolling(K, panel, label, Settle)
		CheckAddonsScales(K, panel, label, Settle)
		Check(K, panel, label .. " after scrolling")

		panel:Close()
		assert(K.Setup.Open(true))
		Check(K, panel, label .. " reopened")
		assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	end
end
print("setup pages draw ok")
