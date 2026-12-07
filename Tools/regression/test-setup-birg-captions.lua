-- test-setup-birg-captions.lua: the caption over the big picture on setup's Layout step (the Birg build specification, step 29, review round 2) stays inside its column whichever card is pointed at: the long Centred and Spread captions ("Showing: Centred with the DPS layout") and every layout's, wrapped where they do not fit on one line, at 5120x1440 at the automatic Interface size and window scale 0.65, the sizes and window scales beside it, and in German; on one line where they fit; no word wider than the column; clear above the hint, which stays where it is from caption to caption; and the arrangement cards under the hint.
local W = dofile("Tools/regression/widget_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Scene = Common.Scene
local Guard = dofile("Tools/render/guard.lua")

local SLACK = 0.5

local function Boot(screen, locale)
	rawset(_G, "RENDER_SCREEN", { width = screen[1], height = screen[2], uiScale = 768 / 1080, size = screen.size })
	rawset(_G, "RENDER_LOCALE", locale or "enUS")
	local env, K = W.New(Common.ScreenOpts({ saved = Gallery.Saved({}), boot = false, setup = function(e)
		Gallery.Setup(e)
		e._textWidth = function(text, path, points) return Scene.TextWidth(Scene.PlainText(text), points, path) end
	end }))
	W.CoreEnv.Boot(env)
	return env, K
end

local function Settle(env)
	env.RunTimers(); W.Settle(env); env.RunTimers()
end

local function Clean(env, what)
	local findings = Guard.Check(Scene.Build(env))
	assert(#findings == 0, what .. ": " .. #findings .. " guard findings, the first " .. tostring(findings[1] and (findings[1].kind .. " " .. findings[1].subject .. " / " .. tostring(findings[1].other))))
end

-- Every caption over the big picture stays in its column, the long Centred and Spread ones too ----------------------

for _, case in ipairs({
	{ screen = { 5120, 1440 }, locale = "enUS" }, { screen = { 5120, 1440 }, locale = "deDE" },
	{ screen = { 3840, 1080 }, locale = "deDE" }, { screen = { 1920, 1080 }, locale = "deDE" },
}) do
	local env, K = Boot(case.screen, case.locale)
	assert(K.Setup.Open())
	local panel = K.Setup.window
	local page, text, hint = panel.pages[3], panel.previewName, panel.layoutHint
	local wide, wrapped, single = case.screen[1] > 1920, 0, 0
	for _, size in ipairs({ "auto", 0.6, 0.8, 1, 1.25 }) do
		K.Options.Write("Appearance", "uiScaleAuto", size == "auto")
		if size ~= "auto" then K.Options.Write("Appearance", "uiScale", size) end
		for _, scale in ipairs({ 0.65, 0.8, 1 }) do
			local what = string.format("%dx%d at %s, %s, window %s", case.screen[1], case.screen[2], tostring(size), case.locale, scale)
			K.Layout.Set("setup.window", "scale", scale)
			K.Setup.Go(3)
			Settle(env)
			local cards, names, first = {}, K.Setup.Layouts.Names(), nil
			names[#names + 1] = K.Setup.LIGHT
			for _, name in ipairs(names) do cards[#cards + 1] = { name, panel.cards[name] } end
			for _, name in ipairs(wide and { "centred", "spread" } or {}) do cards[#cards + 1] = { name, panel.arrangeCards[name] } end
			for _, entry in ipairs(cards) do
				local name, card = entry[1], entry[2]
				assert(card:IsVisible(), what .. ": the " .. name .. " card shows")
				W.Enter(card)
				local caption, set = text:GetText(), text:GetWidth() or 0
				local longest = K.Widgets.TextWidth(text, 0)
				if set > 0 and longest > set then
					longest = 0
					for word in caption:gmatch("%S+") do
						text:SetText(word)
						longest = math.max(longest, K.Widgets.TextWidth(text, 0))
					end
					text:SetText(caption)
					assert(longest <= set + SLACK, what .. ": no word of " .. name .. "'s caption is wider than its column")
					longest, wrapped = set, wrapped + 1
				else
					single = single + 1
				end
				assert(text:GetLeft() + longest <= page:GetRight() + SLACK, what .. string.format(": %s's caption ends inside the page, %.1f past it", name, text:GetLeft() + longest - page:GetRight()))
				assert(text:GetBottom() >= hint:GetTop() - SLACK and text:GetStringHeight() <= text:GetTop() - hint:GetTop() + SLACK, what .. ": " .. name .. "'s caption stands clear above the hint")
				first = first or hint:GetTop()
				assert(math.abs(hint:GetTop() - first) <= SLACK, what .. ": the hint stays where it is when " .. name .. "'s caption shows")
				W.Leave(card)
			end
			Clean(env, what)
			if wide then
				for key, card in pairs(panel.arrangeCards) do
					assert(card:GetTop() <= hint:GetBottom() + SLACK, what .. ": the " .. key .. " arrangement sits under the hint")
				end
			end
		end
	end
	assert(single > 0 and (not wide or wrapped > 0), case.locale .. ": the sizes cover captions on one line and, on wide screens, wrapped ones")
	assert(#env._errors == 0, tostring(env._errors[1]))
	panel:Close()
	collectgarbage("collect")
end

print("setup birg captions ok")
