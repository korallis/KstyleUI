-- test-setup-modules-rows.lua: the setup's Modules list draws one switch per module, in enUS and deDE, on its first show and after moving away and back, and Your addons draws its rows, where a list that takes its scroll rect in the client frame its page shows takes none; All on and All off still set every row.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local Fake = dofile("Tools/regression/addons_fake.lua")

-- Reported 2026-12-06 on a deDE client (DC-20261206-1): the Modules step showed its note and All on / All off but no
-- switch. The client draws a scroll child only within the rect its scroll frame last took (test-setup-scroll-rect). On
-- the HUD style step, regions read nil from GetTop and GetBottom in the client frame the page showed and had rects a
-- frame later (test-setup-style-fit-nil-rects). The hypothesis this file models, on the two lists alone, is not
-- measured: a take in the frame a list's page shows leaves the list with an empty rect, and a frame later a take counts.
local function Model(env, scrolls)
	local frame, shownAt, takes = 0, {}, {}
	for _, scroll in ipairs(scrolls) do
		local take = scroll.UpdateScrollChildRect
		takes[scroll] = 0
		scroll.UpdateScrollChildRect = function(self)
			takes[self] = takes[self] + 1
			if self:IsVisible() then
				shownAt[self] = shownAt[self] or frame
				if shownAt[self] == frame then
					self._scrollW, self._scrollH = 0, 0
					return
				end
			else
				shownAt[self] = nil
			end
			return take(self)
		end
	end
	local function NextFrame()
		for _, scroll in ipairs(scrolls) do
			if scroll:IsVisible() then shownAt[scroll] = shownAt[scroll] or frame else shownAt[scroll] = nil end
		end
		frame = frame + 1
		env.RunTimers()
	end
	local function Takes(scroll) return takes[scroll] end
	return NextFrame, Takes
end

local function Button(frame, text)
	for _, child in ipairs({ frame:GetChildren() }) do
		if child.GetText and child:GetText() == text then return child end
	end
end

local function Rows(K, panel, label)
	local shown = 0
	for _, entry in ipairs(K.Setup.PICKER) do
		local toggle = panel.toggles[entry.name]
		assert(toggle:IsVisible() and toggle:GetNumPoints() > 0, label .. ": " .. entry.name .. " has a shown, placed switch")
		assert(toggle:GetTop() <= panel.moduleBody:GetTop() + 0.01, label .. ": " .. entry.name .. " sits inside the list")
		if K.Setup.Available(entry.name) then shown = shown + 1 end
	end
	assert(shown == #K.Setup.PICKER, label .. ": every module of the picker is available in this suite")
end

for _, locale in ipairs({ "enUS", "deDE" }) do
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
		local label = locale .. " " .. screen[1] .. "x" .. screen[2]
		local env, K = Suite.New({ version = 42, profiles = { Default = {} }, characters = {}, account = { setupSeen = true } }, screen[1], screen[2], function(e)
			Fake.Install(e)
			e.GetLocale = function() return locale end
		end)
		assert(K.Setup.Open(true))
		local panel = K.Setup.window
		local NextFrame, Takes = Model(env, { panel.moduleScroll, panel.addons.scroll })
		NextFrame()
		for _ = 2, 4 do
			W.Click(panel.next)
			NextFrame()
		end
		assert(K.Setup.Step() == 4, label .. ": Next reaches Modules")
		assert(env.Undrawn(panel.moduleScroll) == 0, label .. ": on its first show " .. env.Undrawn(panel.moduleScroll) .. " units of the Modules list stay undrawn; take the scroll rect again once the page is laid out")
		Rows(K, panel, label .. " first show")

		W.Click(panel.next)
		NextFrame()
		assert(K.Setup.Step() == 5 and panel.addons.scroll:IsVisible(), label .. ": Next reaches Your addons")
		assert(env.Undrawn(panel.addons.scroll) == 0, label .. ": " .. env.Undrawn(panel.addons.scroll) .. " units of Your addons stay undrawn on its first show")

		for _, back in ipairs({ 3, 1 }) do
			assert(K.Setup.Go(back))
			NextFrame()
			assert(K.Setup.Go(4))
			NextFrame()
			assert(env.Undrawn(panel.moduleScroll) == 0, label .. ": back on Modules from step " .. back .. ", " .. env.Undrawn(panel.moduleScroll) .. " units of the list stay undrawn")
			Rows(K, panel, label .. " back from step " .. back)
		end

		local L = K.L
		for _, case in ipairs({ { L["All off"], false }, { L["All on"], true } }) do
			local button = assert(Button(panel.pages[4], case[1]), label .. ": Modules has " .. case[1])
			W.Click(button)
			NextFrame()
			for _, entry in ipairs(K.Setup.PICKER) do
				assert(panel.toggles[entry.name]:GetValue() == case[2] and K.Setup.Choice().modules[entry.name] == case[2], label .. ": " .. case[1] .. " sets " .. entry.name)
			end
			assert(env.Undrawn(panel.moduleScroll) == 0, label .. ": the list stays drawn after " .. case[1])
		end

		local function LeaveBeforeNextFrame(leave, what)
			assert(K.Setup.Go(3))
			NextFrame()
			assert(K.Setup.Go(4))
			leave()
			local before = Takes(panel.moduleScroll)
			NextFrame()
			assert(Takes(panel.moduleScroll) == before, label .. ": " .. what .. " before the next frame, the Modules list takes no rect while hidden")
		end
		LeaveBeforeNextFrame(function() assert(K.Setup.Go(3)) end, "moving on from Modules")
		LeaveBeforeNextFrame(function() panel:Close() end, "closing the window")
		assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	end
end
print("setup modules rows ok")
