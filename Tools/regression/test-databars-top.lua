-- test-databars-top.lua: the Frames top bar's zones, saved placement, inset, fit matrix, migration and shared clock; Layout Mode nudges, drops and anchor changes that keep the inset; and saved or imported bar entries that Layout rejects, clamps or ignores, which leave the inset matching the drawn bar.
local D = dofile("Tools/regression/databars_env.lua")
local M = dofile("Tools/regression/minimap_env.lua")
local Load = dofile("Tools/regression/load_files.lua")

local function near(a, b, pixel)
	assert(math.abs(a - b) <= (pixel or 0.001), tostring(a) .. " differs from " .. tostring(b))
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 } }) do
	local env, K, ns = D.New({ width = screen[1], height = screen[2], size = "auto", setup = M.Blizzard })
	K.Options.Write("HudStyle", "style", "frames")
	local Layout, Layouts = K.Layout, K.Setup.Layouts
	local view = ns.Strip.view
	local Scene = dofile("Tools/render/scene.lua")
	do
		local x, y, w, h = Scene.Rect(env, view.frame)
		local cx, cy, cw, ch = Scene.Rect(env, view.card)
		near(cx, x)
		near(cy, y)
		near(cw, w)
		near(ch, h)
		assert(not view.chrome.shadowOn, "the top bar draws its chrome inside the screen without shadow bleed")
	end
	assert(view.zones.left and view.zones.centre and view.zones.right)
	assert(view.topBar and view.lineMode)
	assert(table.concat(ns.Strip.order, ",") == "hearth,time,friends,durability,bags,fps,latency,gold", "the default readouts occupy their zones")
	near(Layout.Get("databars.strip").width, Layout.RootSize())
	assert(view.items.fps.button._points[1][2] == view.zones.right)
	for _, id in ipairs(ns.Strip.order) do
		local x, y, w, h = Scene.Rect(env, view.items[id].button)
		assert(x and y and w > 0 and h > 0, "the zone anchor must resolve the " .. id .. " text rectangle")
	end
	for _, artwork in ipairs({ "forged", "plain" }) do
		K.Options.Write("DataBars", "strip.artwork", artwork)
		assert((view.chrome:Material() ~= nil) == (artwork == "forged"))
		assert(view.chrome.visible)
		for _, texture in ipairs(view.art) do assert(texture:IsShown() == (artwork == "forged")) end
		near(view.art[1]:GetWidth(), K.Widgets.Snap(view.art[1], 18), K.Scale.Pixel(1))
	end
	K.Options.Write("DataBars", "strip.artwork", "forged")
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(300, 500)
	local preview = ns.Preview(parent).strip
	near(preview.frame:GetHeight(), 14)
	local _, _, _, x, y = preview.card:GetPoint()
	near(x, 0)
	near(y, 0)
	assert(table.concat(ns.Strip.Order({ modules = { { id = "fps", shown = true }, { id = "latency", shown = true }, { id = "gold", shown = true }, { id = "durability", shown = true }, { id = "time", shown = true } } }), ",") == "fps,latency,gold,durability,time")
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(100, 40)
	Layout.Register(frame, "minimap.main", { anchor = "TOPRIGHT", x = -17, y = -40 })
	assert(Layout.Update("minimap.main", { anchor = "TOPRIGHT", x = -33, y = -55 }))
	local function inset(want)
		near(Layouts.TopInset(), want)
		local _, _, _, _, drawnY = frame:GetPoint()
		near(drawnY, K.Scale.Snap(-55 - want), K.Scale.Pixel(1))
		local _, bottom, _, h = Layout.Rect("minimap.main")
		local rw, rh = Layout.RootSize()
		local _, guardBottom = Layouts.Rect({ key = "minimap.main", width = 100, height = 40 }, Layout.Get("minimap.main"), rw, rh)
		near(bottom, guardBottom, K.Scale.Pixel(1))
		near(bottom + h, rh - 55 - want, K.Scale.Pixel(1))
	end
	inset(0)
	local left, bottom, width, height = Layout.Rect("databars.strip")
	local rw, rh = Layout.RootSize()
	local anchor, barX, barY = Layout.Geometry.Position(left, bottom, width, height, rw, rh)
	assert(Layout.Update("databars.strip", { anchor = anchor, x = barX, y = barY }))
	inset(0)
	local signature = Layouts.ActionBarSignature()
	assert(Layout.Update("databars.strip", { anchor = "BOTTOM", x = 0, y = 80 }))
	inset(0)
	assert(signature ~= Layouts.ActionBarSignature(), "both scale caches include the bar placement")
	assert(Layout.Get("databars.strip").y == 80, "Layout honours the player's saved bar placement")
	assert(Layout.Update("databars.strip", { anchor = "TOP", x = 0, y = 0 }))
	inset(0)
	K.Options.Write("DataBars", "strip.height", 32)
	inset(22)
	K.Options.Write("DataBars", "strip.height", 12)
	inset(0)
	K.Options.Write("DataBars", "strip.enabled", false)
	inset(0)
	assert(not view.frame:IsShown())
	K.Options.Write("DataBars", "strip.enabled", true)
	inset(0)
	K.Options.Write("DataBars", "strip.placement", "rail")
	inset(0)
	assert(not view.topBar)
	K.Options.Write("DataBars", "strip.placement", "top")
	K.Options.Write("DataBars", "strip.height", 20)
	K.Options.Write("HudStyle", "style", "medallions")
	assert(not view.topBar and view.slab and Layout.Get("databars.strip").anchor == "BOTTOM", "Medallions docks below the slab")
	near(Layouts.TopInset(), 0)
	K.Options.Write("HudStyle", "style", "frames")
	assert(view.topBar and Layout.Get("databars.strip").anchor == "TOP")
	inset(10)
	local saved = D.CoreEnv.DeepCopy(env.KstyleUIDB)
	saved.layouts.Default = saved.layouts.Default or {}
	saved.layouts.Default["databars.strip"] = { anchor = "BOTTOM", x = 0, y = 80 }
	local _, reloaded = D.New({ width = screen[1], height = screen[2], saved = saved })
	assert(reloaded.Layout.Get("databars.strip").anchor == "BOTTOM" and reloaded.Layout.Get("databars.strip").y == 80, "a saved moved bar survives login")
	near(reloaded.Setup.Layouts.TopInset(), 0)
	Load(M.Files(), env)
	K.Modules.Enable("Minimap")
	local clock = env._addons.KstyleUI_Minimap.Map.face.clock
	assert(not clock:IsShown(), "the default bar clock hides the minimap clock")
	local row = K.Options.Row("Minimap", "clock.shown")
	assert(row.disableWhen() and not row.shown(true))
	assert(row.help == "Hidden while the data bar shows the clock.")
	local O = dofile("Tools/regression/options_env.lua")
	Load(O.Files(), env)
	local options = env._addons.KstyleUI_Options
	local items = options.Model.SchemaItems("Minimap", { row }, "Minimap")
	local list = env.CreateFrame("Frame", nil, K.Scale.Root())
	list:SetSize(700, 300)
	list.view = list
	list.GetViewWidth = function() return 700 end
	local clockRow = options.Rows.Create(list)
	clockRow:SetSize(700, 48)
	options.Rows.Update(clockRow, items[1], nil, list)
	assert(not clockRow.controls.toggle:GetValue() and not clockRow.controls.toggle:IsEnabled(), "the hidden minimap clock paints OFF and disabled")
	local modules = D.CoreEnv.DeepCopy(ns.Settings().strip.modules)
	K.Options.Write("DataBars", "strip.modules", modules)
	assert(not clock:IsShown(), "the minimap foot yields to the bar's clock")
	K.Options.Write("DataBars", "strip.enabled", false)
	assert(clock:IsShown(), "turning the bar off returns the minimap clock")
	options.Rows.Update(clockRow, items[1], nil, list)
	assert(clockRow.controls.toggle:GetValue() and clockRow.controls.toggle:IsEnabled(), "the minimap clock row restores its saved value when the bar is off")
	K.Options.Write("DataBars", "strip.enabled", true)
	assert(not clock:IsShown())
	modules[4].shown = false
	K.Options.Write("DataBars", "strip.modules", modules)
	assert(clock:IsShown(), "turning only the bar's clock off returns the minimap clock")
	modules[4].shown = true
	K.Options.Write("DataBars", "strip.modules", modules)
	K.Modules.Disable("DataBars")
	assert(clock:IsShown(), "disabling DataBars also returns the minimap clock")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K = D.New({ width = 1920, height = 1080, size = "auto", setup = function(e)
		e._physical = { 1920, 1080 }
		e.GetPhysicalScreenSize = function() return e._physical[1], e._physical[2] end
	end })
	K.Options.Write("HudStyle", "style", "frames")
	for _, screen in ipairs({ { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 }, { 1920, 1080 } }) do
		env._physical = screen
		env.FireEvent("DISPLAY_SIZE_CHANGED")
		env.RunTimers()
		near(K.Layout.Get("databars.strip").width, K.Layout.RootSize())
	end
end

do
	local env, K = D.New({ enable = false, saved = { version = 40, profiles = { Default = { DataBars = { enabled = false, strip = { enabled = false, placement = "rail" } } } } } })
	assert(not K.Store.Module("DataBars").enabled and K.Store.Module("DataBars").strip.enabled)
	assert(K.Store.Module("DataBars").strip.placement == "dock", "migration 41 moves the old rail to the top bar, and migration 45 docks it")
	assert(env.KstyleUIDB.version == K.Store.DB_VERSION)
	local data = { profiles = { Default = {} }, layouts = { Default = { ["databars.strip"] = { anchor = "BOTTOM", x = 37, y = 80, width = 500, height = 22 } } } }
	K.Store.migrations[41](data)
	assert(data.layouts.Default["databars.strip"] == nil, "migration resets the old rail geometry to the top bar")
	assert(data.layouts.Default["medallions:databars.strip"].x == 37, "the Medallions rail keeps its saved position")
end

do
	local env, K = D.New({ fit = true })
	K.Options.Write("HudStyle", "style", "frames")
	local Layouts, Scale = K.Setup.Layouts, K.Scale
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 } }) do
		for _, arrangement in ipairs({ "centred", "spread" }) do
			K.Options.Write("Layout", "arrangement", arrangement)
			local width, height = Scale.CanvasWidth(screen[1], screen[2]), screen[2]
			for _, style in ipairs({ "frames", "medallions" }) do
				for _, preset in ipairs(Layouts.Roles()) do
					local on = Layouts.Enabled(preset)
					on["consumables.bar"] = false
					on["meters.damage"], on["meters.threat"] = preset ~= "Tank", preset == "Tank"
					local cap, fits = Layouts.ScaleLimit(width, height, preset, on, style)
					local scale = Scale.Auto(height, cap, fits)
					assert(fits(scale), table.concat({ style, preset, screen[1], height, arrangement }, " "))
					assert(Layouts.Fits(preset, width, height, scale, on, nil, nil, style))
					local positions = Layouts.Positions(preset, style, Scale.AspectClass(width, height))
					positions["minimap.main"] = { anchor = "TOPRIGHT", x = -20, y = -38 }
					assert(Layouts.Fits(preset, width, height, scale, on, positions, nil, style), "saved top anchors use the same inset in Fits")
					positions["databars.strip"] = { anchor = "BOTTOM", x = 0, y = 500, width = 100, height = 20 }
					near(Layouts.TopInset(style, on, positions["databars.strip"]), 0)
				end
			end
		end
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end
-- The minimap clock follows the bar's clock as it shows: a Shown rule that hides the bar returns the minimap clock,
-- and a second bar showing the time hides it as the first bar does. AB.Hiding runs OnHide as the client does.
local AB = dofile("Tools/regression/actionbars_env.lua")
for _, style in ipairs({ "frames", "medallions" }) do
	local env, K, ns = D.New({ width = 1920, height = 1080, size = "auto", setup = M.Blizzard })
	AB.Hiding(env)
	K.Options.Write("HudStyle", "style", style)
	Load(M.Files(), env)
	K.Modules.Enable("Minimap")
	local clock = env._addons.KstyleUI_Minimap.Map.face.clock
	local view = ns.Strip.view
	local function Settle()
		env.RunTimers()
		D.W.Settle(env)
		env.RunTimers()
	end
	env.SetTarget(true)
	K.Layout.Update("databars.strip", { shown = "target" })
	Settle()
	assert(view.frame:IsShown() and not clock:IsShown(), style .. ": with a target the bar shows the clock")
	env.SetTarget(false)
	Settle()
	assert(not view.frame:IsShown() and not view.visible, style .. ": clearing the target hides the bar and stops its readouts")
	assert(clock:IsShown(), style .. ": and the minimap clock returns")
	env.SetTarget(true)
	Settle()
	assert(view.frame:IsShown() and view.visible and not clock:IsShown(), style .. ": a new target brings the bar's clock back")
	-- In combat the bar's layout waits for combat to end, but a bar the rule shows again reads its clock at once.
	local now, time = env._clock, view.items.time.value
	env.SetCombat(true)
	env.SetTarget(false)
	Settle()
	assert(clock:IsShown(), style .. ": in combat, clearing the target returns the minimap clock")
	now.hour, now.minute = 12, 9
	env.SetTarget(true)
	Settle()
	assert(view.visible and not clock:IsShown(), style .. ": a target in combat brings the bar's clock back")
	assert(time:GetText() == "12:09", style .. ": and it reads the time at once, got " .. tostring(time:GetText()))
	now.minute = 10
	ns.Strip.Tick()
	assert(time:GetText() == "12:10", style .. ": and on each tick in combat, got " .. tostring(time:GetText()))
	env.SetCombat(false)
	Settle()
	K.Layout.Update("databars.strip", { shown = "always" })
	local second = D.CoreEnv.DeepCopy(ns.Settings().strip.secondModules)
	for _, entry in ipairs(second) do
		entry.shown = entry.id == "time"
	end
	K.Options.Write("DataBars", "strip.secondModules", second)
	K.Options.Write("DataBars", "strip.second", true)
	K.Options.Write("DataBars", "strip.enabled", false)
	Settle()
	assert(ns.Strip.second.visible and not clock:IsShown(), style .. ": a second bar showing the time hides the minimap clock")
	-- A clock the bar has no room for is not shown, so the minimap clock shows: here more gold pushes it off the bar.
	local SHOWN = { spec = true, hearth = true, guild = true, friends = true, durability = true, gold = true, time = true }
	local crowded = D.CoreEnv.DeepCopy(second)
	for i, entry in ipairs(crowded) do
		entry.shown = SHOWN[entry.id] == true
		if entry.id == "time" then table.insert(crowded, table.remove(crowded, i)) end
	end
	env._game.money = 1
	K.Options.Write("DataBars", "strip.secondModules", crowded)
	Settle()
	local time2 = ns.Strip.second.items.time
	assert(not time2.overflow and not clock:IsShown(), style .. ": the crowded bar still has room for its clock")
	env._game.money = 99999999999
	env.FireEvent("PLAYER_MONEY")
	Settle()
	assert(time2.overflow, style .. ": more gold leaves no room for the clock")
	assert(clock:IsShown(), style .. ": so the minimap clock shows")
	env._game.money = 1
	env.FireEvent("PLAYER_MONEY")
	Settle()
	assert(not time2.overflow and not clock:IsShown(), style .. ": and hides once the bar has room for its clock again")
	K.Options.Write("DataBars", "strip.secondModules", second)
	Settle()
	K.Options.Write("DataBars", "strip.second", false)
	Settle()
	assert(clock:IsShown(), style .. ": and with no bar showing the time the minimap clock returns")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A Time readout drawn as its glyph alone shows no time, so the minimap clock stays, on either bar, whether the
-- readout or the bar's Icons choice makes it bare; with the value back the bar takes the clock again.
do
	local env, K, ns = D.New({ setup = M.Blizzard })
	K.Options.Write("HudStyle", "style", "frames")
	Load(M.Files(), env)
	K.Modules.Enable("Minimap")
	local clock = env._addons.KstyleUI_Minimap.Map.face.clock
	K.Options.Write("DataBars", "strip.line", true)
	local second = D.CoreEnv.DeepCopy(ns.Settings().strip.secondModules)
	for _, entry in ipairs(second) do
		entry.shown = entry.id == "time"
	end
	K.Options.Write("DataBars", "strip.secondModules", second)
	for _, which in ipairs({ "first", "second" }) do
		K.Options.Write("DataBars", "strip.second", which == "second")
		K.Options.Write("DataBars", "strip.enabled", which == "first")
		local item = (which == "first" and ns.Strip.view or ns.Strip.second).items.time
		for _, bare in ipairs({ { show = "icon", icons = "off" }, { show = "bar", icons = "only" } }) do
			local how = which .. " bar, Time " .. bare.show .. ", Icons " .. bare.icons
			K.Options.Write("DataBars", "strip.icons", bare.icons)
			K.Options.Write("DataBars", "strip.blocks.time.show", bare.show)
			env.RunTimers()
			assert(item.button:IsVisible() and item.icon:IsShown() and not item.value:IsShown(), how .. ": the readout is its glyph alone")
			assert(clock:IsShown(), how .. ": the minimap clock stays")
			K.Options.Write("DataBars", "strip.blocks.time.show", "both")
			env.RunTimers()
			assert(item.value:IsShown() and not clock:IsShown(), how .. ": with the value back the bar takes the clock")
		end
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K = D.New({ width = 1920, height = 1080 })
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("DataBars", "strip.height", 32)
	near(K.Setup.Layouts.TopInset(), 22)
	local Layout, pixel = K.Layout, K.Scale.Pixel(1)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(100, 40)
	Layout.Register(frame, "minimap.main", { anchor = "TOPRIGHT", x = -33, y = -155 }, { label = "Minimap" })
	assert(Layout.Enter())
	local Mode = Layout.Mode
	Mode.Select("minimap.main")
	local left, bottom = Layout.Rect("minimap.main")
	local overlay = Mode.Overlay()
	overlay:GetScript("OnKeyDown")(overlay, "UP")
	local nudgedLeft, nudgedBottom = Layout.Rect("minimap.main")
	near(nudgedLeft, left, pixel / 2)
	near(nudgedBottom, bottom + pixel, pixel / 2)
	local function Cursor(x, y)
		local scale = K.Scale.Root():GetEffectiveScale()
		env._cursor = { (x + K.Scale.Origin()) * scale, y * scale }
	end
	K.Options.Write("Layout", "snap", false)
	local plate = Mode.Plate("minimap.main")
	Cursor(nudgedLeft + 50, nudgedBottom + 20)
	plate:GetScript("OnDragStart")(plate, "LeftButton")
	Cursor(nudgedLeft - 150, nudgedBottom - 40)
	overlay:GetScript("OnUpdate")(overlay, 0.016)
	local previewLeft, previewBottom = Layout.Rect("minimap.main")
	plate:GetScript("OnDragStop")(plate)
	local droppedLeft, droppedBottom = Layout.Rect("minimap.main")
	near(droppedLeft, previewLeft, pixel)
	near(droppedBottom, previewBottom, pixel)
	Layout.Exit(true)
	assert(Layout.Set("minimap.main", "anchor", "RIGHT"))
	local anchoredLeft, anchoredBottom = Layout.Rect("minimap.main")
	near(anchoredLeft, droppedLeft, pixel)
	near(anchoredBottom, droppedBottom, pixel)
	assert(#env._errors == 0, tostring(env._errors[1]))
end
-- Layout reads every field of the strip in Frames from the plain key, so a Frames-prefixed entry moves nothing.
for _, case in ipairs({
	{ { ["databars.strip"] = { height = "24" } } },
	{ { ["frames:databars.strip"] = { height = "24" } } },
	{ { ["databars.strip"] = { anchor = 5, x = "0", y = true, width = "wide", height = "24", shown = false } } },
	{ { ["databars.strip"] = { height = 1000000 } } },
	{ { ["databars.strip"] = { height = 40 } }, 30 },
	{ { ["databars.strip"] = { height = 5000 } }, 790 },
	{ { ["frames:databars.strip"] = { height = 5000 } } },
	{ { ["databars.strip"] = { height = 40 }, ["frames:databars.strip"] = { height = 5000, y = -50 } }, 30 },
}) do
	local layout, want = case[1], case[2] or 22
	local key = next(layout)
	local env, K = D.New({ width = 1920, height = 1080 })
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("DataBars", "strip.height", 32)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(100, 40)
	K.Layout.Register(frame, "minimap.main", { anchor = "TOPRIGHT", x = -33, y = -155 })
	local payload = assert(K.Store.Decode(K.Store.Export()))
	payload.layout = layout
	assert(K.Store.Import(D.CoreEnv.CraftLua(payload), "Malformed"), "a layout entry of the wrong types still imports")
	assert(#env._errors == 0 and K.ErrorCount() == 0, "an imported " .. key .. " of the wrong types must not stop reapplying the layout: " .. tostring(env._errors[1]))
	near(K.Setup.Layouts.TopInset(), want)
	near(K.Layout.Get("databars.strip").height, want == 22 and 32 or want + 10)
	local _, bottom, _, h = K.Layout.Rect("minimap.main")
	local _, rh = K.Layout.RootSize()
	near(bottom + h, rh - 155 - want, K.Scale.Pixel(1))
	assert(K.Setup.Layouts.ActionBarSignature(), "the bar signature reads the checked placement")
	local saved = D.CoreEnv.DeepCopy(env.KstyleUIDB)
	local _, reloaded = D.New({ width = 1920, height = 1080, saved = saved })
	near(reloaded.Setup.Layouts.TopInset(), want)
	assert(reloaded.ErrorCount() == 0, "saved " .. key .. " of the wrong types must not stop login")
end
print("databars top ok: saved placements, inset, clock, migration and all styles/layouts/screens")
