-- test-databars-dock-plates.lua: Plates behind the dock (DataBars strip.plates, step 31, finding 3). On by default, the Medallions dock keeps its two framed plates, glyph segments and muted values, with the clock in the left wing, as before. Off, the dock draws no plate, wing, glyph or highlight, the clock is centred under the experience line on its own centre zone and drawn in giltLit, and the row shows only under Medallions with the bar docked; on again, the plates come back. Birg's bundle (row 70) turns it off with only the clock shown. Round 1 review: the bare dock's centre readouts take only the room the caption and side readouts leave (a 180-unit line), a saved Icon only clock still draws only its value there and keeps the saved choice, the settings preview draws no glass behind the bare dock, and the plated dock and the role layouts allocate no new layout table and set no new view field.
local D = dofile("Tools/regression/databars_env.lua")
local W = D.W
local Scene = dofile("Tools/render/scene.lua")

local function near(a, b, eps, what)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) <= eps, (what or "dock geometry") .. ": " .. tostring(a) .. " differs from " .. tostring(b))
end

local Widgets
local function color(text, token, what)
	local c = W.LastCall(text, "SetTextColor")
	local r, g, b = Widgets.Rgba(token, 1)
	near(c[1], r, 1e-3, what .. " red") near(c[2], g, 1e-3, what .. " green") near(c[3], b, 1e-3, what .. " blue")
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 } }) do
	local env, K, ns = D.New({ width = screen[1], height = screen[2], size = "auto", setup = D.Menus })
	Widgets = K.Widgets
	local where = screen[1] .. "x" .. screen[2]
	local function settle() env.RunTimers() W.Settle(env) end
	settle()
	local view, row = ns.Strip.view, K.Options.Row("DataBars", "strip.plates")
	local xp = ns.Bars.views.xp
	assert(ns.Settings().strip.plates == true, "the plates are on by default")
	assert(row and row.type == "toggle", "the Data bar page carries the plates switch")
	K.Options.Write("HudStyle", "style", "medallions")
	settle()
	assert(row.showWhen(ns.Settings()), "the switch shows under Medallions with the bar docked")

	-- On: two plates, glyph segments, the clock in the left wing, muted values.
	local time = view.items.time
	assert(view.slab == xp and view.deco and not view.bareDock, where .. ": the dock wears its plates")
	assert(view.chrome.visible and view.wing.visible, where .. ": both plates show")
	assert(select(2, time.button:GetPoint()) == view.zones.left, where .. ": the clock joins the left wing")
	assert(time.icon:IsShown(), where .. ": the clock wears its glyph")
	color(time.value, "medTextMuted", where .. " plated clock")

	-- Off: no plate, wing or glyph; the clock centred under the line in giltLit.
	K.Options.Write("DataBars", "strip.plates", false)
	settle()
	assert(view.slab == xp and view.bareDock and not view.deco, where .. ": off, the dock is bare")
	assert(not view.chrome.visible and not view.wing.visible, where .. ": off, neither plate shows")
	assert(time.button:IsShown(), where .. ": the clock shows")
	assert(select(2, time.button:GetPoint()) == view.zones.centre, where .. ": the clock keeps the centre zone")
	assert(not (time.icon and time.icon:IsShown()), where .. ": the bare clock has no glyph")
	assert(not (time.hover and time.hover:IsShown()), where .. ": nor a highlight")
	color(time.value, "giltLit", where .. " bare clock")
	Scene.Build(env)
	local fl, _, fw = Scene.Rect(env, view.frame)
	local xl, _, xw = Scene.Rect(env, xp.holder)
	local tl, _, tw = Scene.Rect(env, time.button)
	near(tl + tw / 2, xl + xw / 2, 1, where .. ": the clock is centred under the experience line")
	near(fl + fw / 2, xl + xw / 2, 1, where .. ": the dock spans the line")
	for id, item in pairs(view.items) do
		if item.button:IsShown() and id ~= "time" then
			local il, _, iw = Scene.Rect(env, item.button)
			assert(il + iw <= tl or il >= tl + tw, where .. ": " .. id .. " clears the centred clock")
		end
	end

	-- Frames: the row hides.
	K.Options.Write("HudStyle", "style", "frames")
	settle()
	assert(not row.showWhen(ns.Settings()), "under Frames the switch hides")
	K.Options.Write("HudStyle", "style", "medallions")
	settle()
	assert(view.bareDock and not view.chrome.visible, where .. ": back under Medallions the dock is still bare")

	-- On again: the plates and the left-wing clock come back.
	K.Options.Write("DataBars", "strip.plates", true)
	settle()
	assert(view.deco and not view.bareDock and view.chrome.visible and view.wing.visible, where .. ": on again, both plates show")
	assert(select(2, time.button:GetPoint()) == view.zones.left and time.icon:IsShown(), where .. ": the clock is back in the left wing with its glyph")
	color(time.value, "medTextMuted", where .. " plated clock again")
	assert(#env._errors == 0, where .. ": no error: " .. tostring(env._errors[1]))
end

-- Round 1 review. The layout tables PlaceLine builds, caught by a line hook, and the strip's own fields.
local function layoutTables(run)
	local hiddens, limits = {}, {}
	debug.sethook(function()
		local info = debug.getinfo(2, "S")
		if not info or not info.source:find("Strip.lua", 1, true) then return end
		local i = 1
		while true do
			local name, value = debug.getlocal(2, i)
			if not name then break end
			if name == "hidden" and type(value) == "table" then hiddens[value] = true end
			if name == "limits" and type(value) == "table" then limits[value] = true end
			i = i + 1
		end
	end, "l")
	local ok, err = pcall(run)
	debug.sethook()
	assert(ok, err)
	return hiddens, limits
end

do
	local env, K, ns = D.New({ width = 1920, height = 1080, size = "auto", setup = D.Menus })
	Widgets = K.Widgets
	local function settle() env.RunTimers() W.Settle(env) end
	settle()
	local view, xp = ns.Strip.view, ns.Bars.views.xp
	local time = view.items.time
	local padding = K.Options.Read("DataBars", "strip.padding")
	local function relayout()
		K.Options.Write("DataBars", "strip.padding", padding + 1)
		settle()
		K.Options.Write("DataBars", "strip.padding", padding)
		settle()
	end

	-- The plated dock and the Frames role layout: no centre overflow list, no centre limit, no bare-dock fields.
	for _, style in ipairs({ "medallions", "frames" }) do
		K.Options.Write("HudStyle", "style", style)
		settle()
		local hiddens, limits = layoutTables(relayout)
		if style == "medallions" then assert(next(hiddens) and view.deco, "the plated dock lays its line out") end
		for t in pairs(hiddens) do
			assert(rawget(t, "centre") == nil, style .. ": the default layout allocates no centre overflow list")
			local n = 0
			for _ in pairs(t) do n = n + 1 end
			assert(n == 2, style .. ": the overflow lists are the left and right ones only, got " .. n)
		end
		for t in pairs(limits) do assert(rawget(t, "centre") == nil, style .. ": the default layout sets no centre limit") end
		assert(rawget(view, "bareDock") == nil and rawget(view, "paintBare") == nil, style .. ": the default strip carries no bare-dock field")
	end
	K.Options.Write("HudStyle", "style", "medallions")
	settle()

	-- Bare, the hook does see the centre list: the check above is live.
	K.Options.Write("DataBars", "strip.plates", false)
	settle()
	local hiddens = layoutTables(relayout)
	local centre = false
	for t in pairs(hiddens) do centre = centre or rawget(t, "centre") ~= nil end
	assert(view.bareDock and centre, "the bare dock keeps a centre overflow list")

	-- A 180-unit line: every shown readout clears the caption and the others.
	local width = K.Layout.Get("databars.xp").width
	assert(K.Layout.Update("databars.xp", { width = 180 }))
	settle()
	assert(xp.text:IsShown(), "the caption shows under the short line")
	Scene.Build(env)
	local cl, _, cw = Scene.Rect(env, xp.text)
	local spans = {}
	for id, item in pairs(view.items) do
		if item.button:IsShown() then
			local il, _, iw = Scene.Rect(env, item.button)
			assert(il + iw <= cl + 0.5 or il >= cl + cw - 0.5, "180 units: " .. id .. " (" .. il .. ", " .. il + iw .. ") clears the caption (" .. cl .. ", " .. cl + cw .. ")")
			for other, span in pairs(spans) do
				assert(il + iw <= span[1] + 0.5 or il >= span[2] - 0.5, "180 units: " .. id .. " clears " .. other)
			end
			spans[id] = { il, il + iw }
		end
	end
	assert(#env._errors == 0, "180 units: no error: " .. tostring(env._errors[1]))
	assert(K.Layout.Update("databars.xp", { width = width }))
	settle()
	assert(time.button:IsShown() and select(2, time.button:GetPoint()) == view.zones.centre, "back at full width the clock is centred again")

	-- A saved Icon only clock: the bare dock draws its value, no glyph, and keeps the choice.
	K.Options.Write("DataBars", "strip.blocks.time.show", "icon")
	settle()
	assert(time.button:IsShown() and time.value:IsShown(), "bare dock, Icon only: the clock still draws its value")
	assert(not (time.icon and time.icon:IsShown()), "bare dock, Icon only: no glyph")
	assert(K.Options.Read("DataBars", "strip.blocks.time.show") == "icon", "the saved Icon only choice is kept")
	K.Options.Write("DataBars", "strip.plates", true)
	settle()
	assert(time.icon:IsShown() and time.value:IsShown(), "plated again, the clock wears its glyph and value as before")
	K.Options.Write("DataBars", "strip.blocks.time.show", "bar")

	-- The settings preview: no glass behind the bare dock; the plated dock keeps its plate; Frames keeps the glass.
	K.Options.Write("DataBars", "strip.backdrop", true)
	settle()
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(300, 500)
	local preview = ns.Preview(parent)
	assert(preview.strip.chrome.visible, "the plated dock's preview shows its plate")
	K.Options.Write("DataBars", "strip.plates", false)
	settle()
	preview:Refresh()
	assert(not preview.strip.chrome.visible, "Glass on, the bare dock's preview draws no plate")
	assert(ns.Settings().strip.backdrop == true, "the saved Glass choice is untouched")
	K.Options.Write("HudStyle", "style", "frames")
	settle()
	preview:Refresh()
	assert(preview.strip.chrome.visible, "under Frames the preview keeps its glass")
	assert(#env._errors == 0, "round 1: no error: " .. tostring(env._errors[1]))
end

print("test-databars-dock-plates: ok")
