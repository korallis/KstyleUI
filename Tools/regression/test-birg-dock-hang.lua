-- test-birg-dock-hang.lua: the Birg layout's bare dock clock and what stands on its hang, as the real addon draws it
-- (the Birg build specification, section 6). Every addon is booted and Birg is picked through Setup.Apply under
-- Medallions, so the bundle is worn and the strip sits in the bare dock. The clock, drawn at the text floor, stays 17
-- from the screen's bottom on small automatic sizes and at 60%; where its line outgrows the room under the experience
-- line, the line, the dock, the tray and the bars stand higher together (Setup.Layouts.SetDockHang), and every change
-- that moves the hang or bar 3 moves them at once, with one re-place for each change of Birg's lift and none when the
-- lift stays where it was.
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local F = EditModeFake
local EDGE = 17
local EPS = 0.01

local function NoErrors(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end

-- Boots at width x height and applies Birg; env._rehangs counts Setup.RestyleOwn's calls from the login on.
local function Boot(width, height, edit, natives)
	local env, K = Suite.New(nil, width, height, function(e) F.Install(e, edit or { saved = {}, active = 1 }) end, function(e, k)
		local restyle = k.Setup.RestyleOwn
		e._rehangs = 0
		k.Setup.RestyleOwn = function(...)
			e._rehangs = e._rehangs + 1
			return restyle(...)
		end
	end)
	env.RunTimers()
	if natives then K.Setup.EditMode.NativeRows(natives) end
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = "Birg", "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply takes Birg")
	env.RunTimers()
	assert(K.Store.Module("Layout").preset == "Birg" and K.HudStyle.Current() == "medallions", "Birg is applied under Medallions")
	assert(K.Store.Module("Bundle").applied == "Birg", "the Birg bundle is worn")
	NoErrors(env, K, string.format("%dx%d, Birg applied", width, height))
	return env, K
end

-- An element's rectangle as its frame stands, in the root's units: Layout.Rect computes where Layout means to put it
-- from the frame's live size, so the frame must agree with its place (its size agrees by construction), and the
-- measured bounds are what every check reads. Layout places no frame of a module that is off: such a frame must be
-- hidden, and the element stands where Layout.Rect puts it once its module runs.
local function Rect(K, key)
	local l, b, w, h = K.Layout.Rect(key)
	assert(l and b and w and h, key .. ": Layout places it")
	local el, root = K.Layout.Element(key), K.Scale.Root()
	local frame = el.frame
	if el.module and K.Modules.IsRegistered(el.module) and not K.Modules.IsRunning(el.module) then
		assert(not frame:IsVisible(), key .. ": its module is off, so its frame is hidden")
		return { l = l, b = b, r = l + w, t = b + h, key = key }
	end
	local k = frame:GetEffectiveScale() / root:GetEffectiveScale()
	local fl, fb = frame:GetLeft(), frame:GetBottom()
	assert(fl and fb, key .. ": its frame is anchored")
	fl, fb = fl * k - root:GetLeft(), fb * k - root:GetBottom()
	local fw, fh = frame:GetWidth() * k, frame:GetHeight() * k
	assert(math.abs(fl - l) <= EPS and math.abs(fb - b) <= EPS and math.abs(fw - w) <= EPS and math.abs(fh - h) <= EPS,
		string.format("%s: the frame stands where Layout puts it, %.2f, %.2f, %.2f x %.2f, got %.2f, %.2f, %.2f x %.2f", key, l, b, w, h, fl, fb, fw, fh))
	return { l = fl, b = fb, r = fl + fw, t = fb + fh, key = key }
end

-- One Birg boot carries every part, moved between screens and sizes as the game moves it (DISPLAY_SIZE_CHANGED,
-- UI_SCALE_CHANGED, the Interface size settings): a boot with Setup.Apply costs seconds. The Cooldowns module hands the utility row to Blizzard (EditMode.NativeRows) so 2b can
-- read where Edit Mode seats it. Each re-place the dock clock's hang makes (Setup.Layouts.SetDockHang) refreshes the
-- elements standing on the line and restyles Birg's Edit Mode layout once (Setup.RestyleOwn, which nothing else
-- calls), so the restyles counted are the re-places: one when Birg's lift changes, none when it does not.
local edit = { saved = {}, active = 1 }
local env, K = Boot(1280, 1080, edit, function(group) return group == "utility" end)
assert(env._rehangs == 1, "1280x1080, Birg applied: the clock's hang re-places the line, tray and bars once, got " .. env._rehangs)
local L = K.Setup.Layouts

local function Resize(w, h)
	env.GetPhysicalScreenSize = function() return w, h end
	env.UIParent._width, env.UIParent._height = 768 * w / h / env.UIParent._scale, 768 / env.UIParent._scale
	env.FireEvent("DISPLAY_SIZE_CHANGED")
	env.FireEvent("UI_SCALE_CHANGED")
	env.FireEvent("CVAR_UPDATE", "uiScale")
	local root = K.Scale.Root()
	root:GetScript("OnSizeChanged")(root)
	env.RunTimers()
end

-- 1. The bare dock's clock, drawn at the text floor, stays 17 from the screen's bottom at every Interface size: on
-- screens whose automatic size is small (1280x1080, 1024x1080, 1280x1440) and at the smallest size the setting allows
-- (60%) on 1080 and 1440 lines. Where the clock's line outgrows the room under the experience line, the line, the dock,
-- the tray and the bars stand higher together (Setup.Layouts.SetDockHang): the clock's letters stay under the line's
-- foot, the line clear of the tray, and bars 1 and 2 clear of bar 3. With the tray standing, the clock's plate fills the band between the line's foot and the clock's. A change that leaves Birg's lift where it was
-- (1920x1080 to 2560x1440 at Auto, where the clock fits under the line) re-places nothing.
local Scene = dofile("Tools/render/scene.lua")
local clocks = 0
for _, case in ipairs({ { 1280, 1080 }, { 1024, 1080 }, { 1280, 1440 }, { 1920, 1080 }, { 2560, 1440, nil, 0 }, { 1920, 1080, 0.6 }, { 2560, 1440, 0.6 } }) do
	local was = env._rehangs
	Resize(case[1], case[2])
	if case[3] then
		K.Options.Write("Appearance", "uiScaleAuto", false)
		K.Options.Write("Appearance", "uiScale", case[3])
	else
		K.Options.Write("Appearance", "uiScaleAuto", true)
	end
	env.RunTimers()
	local label = string.format("%dx%d at %s", case[1], case[2], case[3] and (case[3] * 100 .. "%") or "Auto")
	local made = env._rehangs - was
	assert(made <= (case[3] and 3 or 1), string.format("%s: one re-place per change of Birg's lift, got %d", label, made))
	assert(not case[4] or made == case[4], string.format("%s: Birg's lift is unchanged, so nothing re-places, got %d", label, made))
	local view = env._addons.KstyleUI_DataBars.Strip.view
	assert(view.slab and view.bareDock, label .. ": the clock sits in the bare dock")
	local clock = view.items.time.value
	assert(clock:IsVisible(), label .. ": the clock shows")
	local solver, scale = Scene.RectSolver(env), K.Scale.AppliedUserScale()
	local _, y, _, h = Scene.RectIn(solver, clock)
	local _, ly, _, lh = Scene.RectIn(solver, view.slab.holder)
	local foot, top, line = (1080 - y - h) / scale, (1080 - y) / scale, (1080 - ly - lh) / scale
	local _, size = clock:GetFont()
	assert(foot >= EDGE - EPS, string.format("%s: the clock's foot stands 17 from the bottom, got %.2f", label, foot))
	assert(top - (h / scale - size) / 2 <= line + EPS, string.format("%s: the clock's letters stay under the line's foot %.2f, got %.2f", label, line, top - (h / scale - size) / 2))
	-- With the tray standing (DC-20261207-9), the clock still shows and its forged plate fills only the clock's band:
	-- its top on the line's foot, its own foot 17 up. The tray is published by hand, as this boot hands the utility row
	-- to Blizzard, and withdrawn again so the next size starts as before.
	L.SetTrayFramed(true)
	env.RunTimers()
	assert(clock:IsVisible(), label .. ": under the tray the clock still shows")
	local plates, plateSolver = 0, Scene.RectSolver(env)
	for _, piece in ipairs({ view.frame:GetRegions() }) do
		local texture = piece.GetTexture and piece:GetTexture()
		if type(texture) == "string" and texture:find("Tray\\Plate", 1, true) and piece:IsShown() then
			plates = plates + 1
			local _, py, _, ph = Scene.RectIn(plateSolver, piece)
			local pfoot, ptop = (1080 - py - ph) / scale, (1080 - py) / scale
			assert(pfoot >= EDGE - EPS, string.format("%s: the clock's plate stands 17 from the bottom, got %.2f", label, pfoot))
			assert(math.abs(ptop - line) <= EPS, string.format("%s: the clock's plate meets the line's foot %.2f, got %.2f", label, line, ptop))
		end
	end
	assert(plates == 3, string.format("%s: the clock wears the plate's three pieces, got %d", label, plates))
	L.SetTrayFramed(false)
	env.RunTimers()
	local rw, rh = K.Layout.RootSize()
	local function Fit(key)
		local w, fh, ox, oy = L.Footprint("Birg", key, K.Scale.Aspect(), "medallions")
		local l, b, r, t = L.Rect({ key = key, width = w, height = fh, offsetX = ox, offsetY = oy }, L.Style("Birg", key, "medallions"), rw, rh, "medallions")
		assert(l and b and r and t, label .. ": " .. key .. " has a fitted rectangle")
		return { l = l, b = b, r = r, t = t }
	end
	local keys = { "databars.xp", "cooldowns.utility", "actionbars.bar3", "actionbars.bar1", "actionbars.bar2" }
	for i = 1, #keys do
		for j = i + 1, #keys do
			local a, b = Fit(keys[i]), Fit(keys[j])
			local meet = a.l < b.r - EPS and b.l < a.r - EPS and a.b < b.t - EPS and b.b < a.t - EPS
			assert(not meet, string.format("%s: %s (%.1f to %.1f) stands clear of %s (%.1f to %.1f)", label, keys[i], a.b, a.t, keys[j], b.b, b.t))
		end
	end
	NoErrors(env, K, label)
	clocks = clocks + 1
end
assert(clocks == 7, "every clock case ran, got " .. clocks)

-- 2. What a lift reads is live: a setting or a module switch that changes it moves what stands on it at once, without
-- a reload or a layout refresh. Each element is measured where its frame stands (Rect), its bottom within a pixel of
-- the place Birg declares for the settings now saved (Layouts.Style).
local function Stands(label, keys)
	local tol = K.Scale.Pixel(1) + EPS
	local out = {}
	for _, key in ipairs(keys) do
		local r, want = Rect(K, key), L.Style("Birg", key, "medallions").y
		assert(math.abs(r.b - want) <= tol, string.format("%s: %s stands at its place %.2f, got %.2f", label, key, want, r.b))
		out[key] = r
	end
	return out
end

-- 2a. Bar 3's Button size, rows, switch and finish move bars 1 and 2 (and pet and stance on them), which stand 2 over
-- bar 3's real top while it is on and finished and at 150 when it is not. None of it moves the clock's hang, so none of
-- it re-places through the hang.
do
	Resize(1920, 1080)
	K.Options.Write("Appearance", "uiScaleAuto", true)
	K.Options.Write("ActionBars", "bar3.enabled", true)
	env.RunTimers()
	local was = env._rehangs
	local STACK = { "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance" }
	local steps = 0
	for _, step in ipairs({
		{ "bar3.size", 42, 154 }, { "bar3.rows", 2, 199 }, { "bar3.enabled", false, 150 }, { "bar3.enabled", true, 199 },
		{ "bar3.finished", false, 150 }, { "bar3.finished", true, 199 }, { "bar3.rows", 1, 154 }, { "bar3.size", 38, 150 },
	}) do
		K.Options.Write("ActionBars", step[1], step[2])
		env.RunTimers()
		local label = string.format("1920x1080, %s set to %s", step[1], tostring(step[2]))
		local at = Stands(label, STACK)
		local tol = K.Scale.Pixel(1) + EPS
		assert(math.abs(at["actionbars.bar1"].b - step[3]) <= tol, string.format("%s: bars 1 and 2 stand at %d, got %.2f", label, step[3], at["actionbars.bar1"].b))
		local cfg = K.Store.Module("ActionBars").bar3
		if cfg.enabled ~= false and cfg.finished ~= false then
			local third = Rect(K, "actionbars.bar3")
			for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
				assert(at[key].b >= third.t + 2 - tol, string.format("%s: %s stands 2 over bar 3's top %.2f, got %.2f", label, key, third.t, at[key].b))
			end
		end
		steps = steps + 1
	end
	assert(steps == 8, "every bar 3 step ran, got " .. steps)
	assert(env._rehangs == was, "1920x1080, bar 3's settings: the clock's hang re-places nothing, got " .. env._rehangs - was)
	K.Options.Write("ActionBars", "bar3.enabled", false)
	env.RunTimers()
	NoErrors(env, K, "1920x1080, bar 3's settings")
end

-- 2b. On 1280x1080 at Auto the clock hangs past the dock and lifts the line, tray and bars. Switching the data bars off,
-- moving the strip off the dock or switching it off withdraws the hang and puts them back on their own places (the line
-- at 34, the tray at 42, bars 1 and 2 at 150); switching or docking it again lifts them again, each switch with at most
-- one re-place. Where the Cooldowns module hands the utility row back to Blizzard (EditMode.NativeRows), Edit Mode seats
-- that row on the tray's place, so each change of the hang writes Birg's Edit Mode layout again and the row follows the
-- tray.
do
	Resize(1280, 1080)
	local LIFTED = { "databars.xp", "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance" }
	local steps, was = 0, env._rehangs
	local function Check(label, lifted)
		local hang = L.DockHang()
		if lifted then
			assert(hang > 0, label .. ": the clock hangs past the dock")
		else
			assert(hang == 0, label .. ": the hang is withdrawn, got " .. hang)
		end
		assert(env._rehangs - was <= 1, string.format("%s: one re-place, got %d", label, env._rehangs - was))
		was = env._rehangs
		local tray = L.Style("Birg", "cooldowns.utility", "medallions").y
		assert(lifted and tray > 42 + EPS or not lifted and math.abs(tray - 42) <= EPS, string.format("%s: the tray stands at %s, got %.2f", label, lifted and "over 42" or "42", tray))
		local at = Stands(label, LIFTED)
		local tol = K.Scale.Pixel(1) + EPS
		local row = F.Find(assert(F.Named(edit, "KstyleUI Birg"), label .. ": the KstyleUI Birg Edit Mode layout is written"), F.VIEWER, F.UTILITY).anchorInfo
		local k = K.Scale.Root():GetEffectiveScale() / env.UIParent:GetEffectiveScale()
		assert(math.abs(row.offsetY / k - tray) <= tol, string.format("%s: Blizzard's utility row stands on the tray's place %.2f, got %.2f", label, tray, row.offsetY / k))
		local bars = at["actionbars.bar1"].b
		assert(lifted and bars > 150 + tol or not lifted and math.abs(bars - 150) <= tol, string.format("%s: bars 1 and 2 stand at %s, got %.2f", label, lifted and "over 150" or "150", bars))
		steps = steps + 1
	end
	Check("1280x1080 at Auto", true)
	K.Modules.Disable("DataBars")
	env.RunTimers()
	Check("1280x1080, the data bars off", false)
	K.Modules.Enable("DataBars")
	env.RunTimers()
	Check("1280x1080, the data bars on again", true)
	for _, step in ipairs({ { "strip.placement", "rail", false }, { "strip.placement", "dock", true }, { "strip.enabled", false, false }, { "strip.enabled", true, true } }) do
		K.Options.Write("DataBars", step[1], step[2])
		env.RunTimers()
		Check(string.format("1280x1080, %s set to %s", step[1], tostring(step[2])), step[3])
	end
	assert(steps == 7, "every hang step ran, got " .. steps)
	NoErrors(env, K, "1280x1080, the hang's switches")
end
collectgarbage("collect")


print("birg dock hang ok")
