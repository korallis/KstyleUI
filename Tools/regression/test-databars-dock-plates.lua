-- test-databars-dock-plates.lua: Plates behind the dock (DataBars strip.plates, step 31, finding 3). On by default, the Medallions dock keeps its two framed plates, glyph segments and muted values, with the clock in the left wing, as before. Off, the dock draws no plate, wing, glyph or highlight, the clock is centred under the experience line on its own centre zone and drawn in giltLit, and the row shows only under Medallions with the bar docked; on again, the plates come back. Birg's bundle (row 70) turns it off with only the clock shown.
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

print("test-databars-dock-plates: ok")
