-- test-layout-cooldown-split.lua: the layout side of the essential row's centre gap and the utility row's tray frame: Layouts.CooldownGrid resolves both (gap only for the essential row under Medallions and not vertical, clamped 0 to 400; frame only for the utility row under Medallions and not vertical), Footprint gives the split width and the framed box while defaults return today's two values, SplitSpan cuts a span in two, the fit counts a split row as two rectangles so a crest ring inside the gap fits and one wider than the gap does not (at 1, 4/3 and 3/4 pixels per unit, the gap floored to whole pixels), the framed box catches what stands within a cap's reach, CooldownSignature is empty at defaults so ScaleLimit is unchanged for DPS, Tank and Healer in both styles, a split or framed row's grid signs it too so a changed grid is fitted again, a native essential row Edit Mode places on a split row lies right-aligned in its left half, Edit Mode's obstacle box for a framed tray takes TrayOffsets for its anchor, and a mirrored split row is two obstacles with its gap clear.
local CoreEnv = dofile("Tools/regression/core_env.lua")
local env, K = CoreEnv.New({ fit = true, size = "auto" })
CoreEnv.Boot(env)
local Layouts = K.Setup.Layouts
local saved = K.Store.Module("Cooldowns")
local BIRG_FLANK = { size = 32, spacing = 0, columns = 4, rows = 1, centreGap = 200 }
local BIRG_TRAY = { columns = 8, rows = 1, frame = true }

local function near(a, b, what)
	assert(type(a) == "number" and math.abs(a - b) < 1e-6, what .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end

local function Set(group, values)
	saved[group] = {}
	for k, v in pairs(values or {}) do saved[group][k] = v end
end

-- 1. CooldownGrid's fifth and sixth returns: the gap and the frame, from settings and style only.
Set("essential")
Set("utility")
for _, style in ipairs({ "medallions", "frames" }) do
	for _, key in ipairs({ "cooldowns.essential", "cooldowns.utility" }) do
		local n = select("#", Layouts.CooldownGrid(key, style))
		local centre, framed = select(5, Layouts.CooldownGrid(key, style))
		assert(n == 6 and centre == 0 and framed == false, key .. " under " .. style .. ": no gap and no frame by default")
	end
end
Set("essential", BIRG_FLANK)
Set("utility", BIRG_TRAY)
assert(select(5, Layouts.CooldownGrid("cooldowns.essential", "medallions")) == 200, "the essential row's gap under Medallions")
assert(select(5, Layouts.CooldownGrid("cooldowns.essential", "frames")) == 0, "no gap under Frames")
assert(select(6, Layouts.CooldownGrid("cooldowns.utility", "medallions")) == true, "the utility row's frame under Medallions")
assert(select(6, Layouts.CooldownGrid("cooldowns.utility", "frames")) == false, "no frame under Frames")
saved.utility.centreGap, saved.essential.frame = 150, true
assert(select(5, Layouts.CooldownGrid("cooldowns.utility", "medallions")) == 0, "the utility row never splits")
assert(select(6, Layouts.CooldownGrid("cooldowns.essential", "medallions")) == false, "the essential row has no tray frame")
saved.essential.vertical = true
assert(select(5, Layouts.CooldownGrid("cooldowns.essential", "medallions")) == 0, "a vertical row has no gap")
saved.essential.vertical = nil
for _, case in ipairs({ { -5, 0 }, { 999, 400 }, { 0 / 0, 0 }, { 200.4, 200 }, { "200", 0 }, { 0, 0 } }) do
	saved.essential.centreGap = case[1]
	local got = select(5, Layouts.CooldownGrid("cooldowns.essential", "medallions"))
	assert(got == case[2], "a saved gap of " .. tostring(case[1]) .. " resolves to " .. case[2] .. ", got " .. tostring(got))
end
saved.utility.frame = "yes"
assert(select(6, Layouts.CooldownGrid("cooldowns.utility", "medallions")) == false, "only a true frame frames")
saved.utility.frame, saved.utility.vertical = true, true
assert(select(6, Layouts.CooldownGrid("cooldowns.utility", "medallions")) == false, "a vertical row has no tray frame")
local vsize, vgap, vcolumns, vrows = Layouts.CooldownGrid("cooldowns.utility", "medallions")
local vw, vh = Layouts.Footprint("DPS", "cooldowns.utility", nil, "medallions")
assert(select("#", Layouts.Footprint("DPS", "cooldowns.utility", nil, "medallions")) == 2 and vw == vcolumns * vsize + (vcolumns - 1) * vgap and vh == vrows * vsize + (vrows - 1) * vgap, "a vertical row reserves no tray")
saved.utility.vertical = nil

-- 2. Footprints. Defaults return today's two values; Birg's flank is 328 x 32, its framed tray 477 x 62 lowered by 2.
Set("essential")
Set("utility")
for _, style in ipairs({ "medallions", "frames" }) do
	for _, key in ipairs({ "cooldowns.essential", "cooldowns.utility" }) do
		local size, gap, columns, rows = Layouts.CooldownGrid(key, style)
		local out = { Layouts.Footprint("DPS", key, nil, style) }
		assert(select("#", Layouts.Footprint("DPS", key, nil, style)) == 2, key .. " under " .. style .. ": the default footprint returns two values")
		assert(out[1] == columns * size + (columns - 1) * gap and out[2] == rows * size + (rows - 1) * gap, key .. " under " .. style .. ": the default footprint is the plain grid")
	end
end
Set("essential", BIRG_FLANK)
local w, h = Layouts.Footprint("DPS", "cooldowns.essential", nil, "medallions")
near(w, 328, "the split flank's width")
near(h, 32, "the split flank's height")
assert(select("#", Layouts.Footprint("DPS", "cooldowns.essential", nil, "medallions")) == 2, "a split row carries no offsets")
near((Layouts.Footprint("DPS", "cooldowns.essential", nil, "frames")), 128, "under Frames the same settings make one 128 row")
saved.essential.centreGap = 194
near((Layouts.Footprint("DPS", "cooldowns.essential", nil, "medallions")), 322, "the cooldowns plan's 194 gap makes 322")
saved.essential.columns = 5
near((Layouts.Footprint("DPS", "cooldowns.essential", nil, "medallions")), 2 * 96 + 194, "five columns split as three and two take two halves of three")
Set("utility", { columns = 8, rows = 1 })
local tw, th = Layouts.Footprint("DPS", "cooldowns.utility", nil, "medallions")
near(tw, 325, "the unframed tray grid's width")
near(th, 38, "the unframed tray grid's height")
Set("utility", BIRG_TRAY)
local fw, fh, fx, fy = Layouts.Footprint("DPS", "cooldowns.utility", nil, "medallions")
near(fw, 477, "the framed tray's width: the grid, two pads and two caps less their overlap")
near(fh, 62, "the framed tray's height: the grid, two pads and the timer room")
assert(fx == 0 and fy == -2, "the framed tray is lowered by its pad, got " .. tostring(fx) .. ", " .. tostring(fy))
local pw, ph = Layouts.Footprint("DPS", "cooldowns.utility", nil, "frames")
assert(pw == 325 and ph == 38 and select("#", Layouts.Footprint("DPS", "cooldowns.utility", nil, "frames")) == 2, "under Frames the tray has no frame")

-- 3. SplitSpan.
local l, r = Layouts.SplitSpan(0, 328, 200, 1)
assert(l == 0 and r == 64, "the left part of a 328 span round a 200 gap")
l, r = Layouts.SplitSpan(0, 328, 200, 2)
assert(l == 264 and r == 328, "the right part of a 328 span round a 200 gap")
l, r = Layouts.SplitSpan(10, 20, 50, 2)
assert(l == 20 and r == 20, "a gap wider than the span leaves empty parts")

-- 4. CooldownSignature: empty at defaults, so ActionBarSignature and every saved scale key stay byte for byte.
Set("essential")
Set("utility")
assert(Layouts.CooldownSignature("medallions") == "" and Layouts.CooldownSignature("frames") == "", "no cooldown signature at defaults")
local plainBars = Layouts.ActionBarSignature("medallions")
Set("essential", { centreGap = 0 })
Set("utility", { frame = false, onlyCooling = false })
assert(Layouts.CooldownSignature("medallions") == "" and Layouts.ActionBarSignature("medallions") == plainBars, "keys written at their defaults sign nothing")
Set("essential", BIRG_FLANK)
Set("utility", BIRG_TRAY)
assert(Layouts.CooldownSignature("medallions") ~= "", "a gap and a frame sign the scale key")
assert(Layouts.ActionBarSignature("medallions") == plainBars .. Layouts.CooldownSignature("medallions"), "the cooldown signature closes the bar signature")
assert(Layouts.CooldownSignature("frames") == "", "under Frames the gap and frame resolve to nothing and sign nothing")
saved.utility.frame = false
local gapOnly = Layouts.CooldownSignature("medallions")
saved.utility.frame, saved.essential.centreGap = true, 0
assert(gapOnly ~= "" and Layouts.CooldownSignature("medallions") ~= "" and gapOnly ~= Layouts.CooldownSignature("medallions"), "the gap and the frame each sign apart")
-- A split or framed row's footprint follows its grid, so its size, spacing, columns and rows sign the key too.
Set("essential", BIRG_FLANK)
Set("utility", BIRG_TRAY)
local signed = Layouts.CooldownSignature("medallions")
for _, change in ipairs({ { "essential", "columns", 6 }, { "essential", "size", 40 }, { "essential", "spacing", 2 }, { "essential", "rows", 2 }, { "utility", "columns", 6 }, { "utility", "size", 40 }, { "utility", "spacing", 2 }, { "utility", "rows", 2 } }) do
	local before = saved[change[1]][change[2]]
	saved[change[1]][change[2]] = change[3]
	assert(Layouts.CooldownSignature("medallions") ~= signed, "the " .. change[1] .. " row's " .. change[2] .. " signs the key while it is split or framed")
	saved[change[1]][change[2]] = before
end
assert(Layouts.CooldownSignature("medallions") == signed, "the signature is a function of the settings")
Set("essential", { centreGap = 0, columns = 9 })
Set("utility", { frame = false, columns = 9 })
assert(Layouts.CooldownSignature("medallions") == "", "a row neither split nor framed signs nothing, whatever its grid")

-- 5. PrepareFits: the split row reports its gap in [9]; the framed tray's offsets follow its anchor.
local function Index(state, key)
	for i, size in ipairs(state.sizes) do
		if size[6] == key then return i, size end
	end
end
local SCREEN_W, SCREEN_H = 1920, 1080
local positions = Layouts.Positions("DPS", "medallions", "16:9")
local enabled = {}
for key in pairs(positions) do enabled[key] = false end
enabled["skins.guide"], enabled["skins.quests"], enabled["meters.damage"] = false, false, false
Set("essential", BIRG_FLANK)
Set("utility")
local state = Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, enabled, positions, nil, "medallions")
local _, flank = Index(state, "cooldowns.essential")
near(flank[1], 328, "PrepareFits takes the split width")
assert(flank[9] == 200, "PrepareFits marks the split row with its gap")
local _, tray = Index(state, "cooldowns.utility")
assert(tray[9] == nil, "an unsplit row has no gap mark")
Set("essential")
assert(Index(Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, enabled, positions, nil, "medallions"), "cooldowns.essential") and
	select(2, Index(Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, enabled, positions, nil, "medallions"), "cooldowns.essential"))[9] == nil, "no gap, no mark")
Set("essential", BIRG_FLANK)
assert(select(2, Index(Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, enabled, positions, nil, "frames"), "cooldowns.essential"))[9] == nil, "no mark under Frames")
Set("utility", BIRG_TRAY)
local framedState = Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, enabled, positions, nil, "medallions")
tray = select(2, Index(framedState, "cooldowns.utility"))
near(tray[1], 477, "PrepareFits takes the framed width")
assert(tray[3] == 0 and tray[4] == -2, "a BOTTOM tray grows evenly and drops by its pad")
local moved = {}
for key, position in pairs(positions) do moved[key] = position end
moved["cooldowns.utility"] = { anchor = "TOPLEFT", x = 300, y = -300 }
tray = select(2, Index(Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, enabled, moved, nil, "medallions"), "cooldowns.utility"))
assert(tray[3] == -76 and tray[4] == 22, "a TOPLEFT tray reaches 76 left of its holder and 22 above it, got " .. tostring(tray[3]) .. ", " .. tostring(tray[4]))

-- 6. The fit: a split row is two rectangles. The crest ring stands free on Birg's axis (410) with the row centred on
-- it; only the row and bar 1 (far off, so the ring test runs without a joined slab) are on.
local function RingCase(gap, ring, width, height, user)
	width, height, user = width or SCREEN_W, height or SCREEN_H, user or 1
	Set("essential", { size = 32, spacing = 0, columns = 4, rows = 1, centreGap = gap })
	Set("utility")
	local on = {}
	for key, value in pairs(enabled) do on[key] = value end
	on["cooldowns.essential"], on["actionbars.bar1"] = true, true
	local where = {}
	for key, position in pairs(positions) do where[key] = position end
	where["actionbars.bar1"] = { anchor = "TOPLEFT", x = 200, y = -200 }
	local s = Layouts.PrepareFits("DPS", width, height, on, where, nil, "medallions")
	assert(s.hub, "the crest is on")
	s.ring, s.free, s.crestY = ring, true, 410
	s.positions["cooldowns.essential"] = { anchor = "BOTTOM", x = 0, y = s.crestY - 16 }
	return Layouts.Fits("DPS", width, height, user, on, where, s, "medallions")
end
assert(RingCase(200, 90), "a 90 ring fits in a 200 gap")
assert(RingCase(200, 150), "a 150 ring fits in a 200 gap")
assert(RingCase(200, 200), "a 200 ring just fits in a 200 gap")
assert(not RingCase(200, 210), "a 210 ring does not fit in a 200 gap")
assert(not RingCase(0, 90), "without a gap the row covers a 90 ring")
assert(not RingCase(60, 90), "a 60 gap is too narrow for a 90 ring")
-- The gap is in root units and the fit in pixels: at 4/3 and 3/4 pixels per unit the same rings fit or not as at 1,
-- so the gap is converted with the rest of the row, not read as pixels.
for _, screen in ipairs({ { 2560, 1440, 1 }, { 1920, 1080, 0.75 } }) do
	local what = string.format(" at %dx%d, user scale %.2f", screen[1], screen[2], screen[3])
	assert(RingCase(200, 190, screen[1], screen[2], screen[3]), "a 190 ring fits in a 200 gap" .. what)
	assert(not RingCase(200, 210, screen[1], screen[2], screen[3]), "a 210 ring does not fit in a 200 gap" .. what)
end
-- At 4/3 the 200 gap is 266.67 pixels, floored to 266 so each half errs larger: a 199 ring (265.3) fits and a 200
-- ring (266.7) does not.
assert(RingCase(200, 199, 2560, 1440, 1), "a 199 ring fits in a 200 gap at 2560x1440")
assert(not RingCase(200, 200, 2560, 1440, 1), "the gap is floored to whole pixels, so a 200 ring does not fit at 2560x1440")

-- The framed tray: a row standing 40 left of the tray's holder is clear of the bare grid and inside the left cap.
local function TrayCase(frame)
	Set("essential", { size = 32, spacing = 0, columns = 4, rows = 1 })
	Set("utility", { columns = 8, rows = 1, frame = frame })
	local on = {}
	for key, value in pairs(enabled) do on[key] = value end
	on["cooldowns.essential"], on["cooldowns.utility"], on["actionbars.bar1"] = true, true, true
	local where = {}
	for key, position in pairs(positions) do where[key] = position end
	where["actionbars.bar1"] = { anchor = "TOPLEFT", x = 200, y = -200 }
	where["cooldowns.utility"] = { anchor = "BOTTOM", x = 0, y = 300 }
	where["cooldowns.essential"] = { anchor = "BOTTOM", x = -(325 / 2 + 40 + 64), y = 300 }
	local s = Layouts.PrepareFits("DPS", SCREEN_W, SCREEN_H, on, where, nil, "medallions")
	s.hub = false
	return Layouts.Fits("DPS", SCREEN_W, SCREEN_H, 1, on, where, s, "medallions")
end
assert(TrayCase(false), "a row 40 left of the bare tray grid is clear")
assert(not TrayCase(true), "the same row is inside the framed tray's left cap")

-- 7. ScaleLimit: the keys written at their defaults, or a gap and a frame under Frames, change no role's size on any
-- screen. A call at another screen between the two evicts the one-entry cache, so each value is computed afresh.
local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 } }
local cases = 0
for _, preset in ipairs({ "DPS", "Tank", "Healer" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		for _, screen in ipairs(SCREENS) do
			local function Limit()
				Layouts.ScaleLimit(1000, 1000, preset, nil, style)
				return (Layouts.ScaleLimit(screen[1], screen[2], preset, nil, style))
			end
			saved.essential, saved.utility = nil, nil
			local absent = Limit()
			Set("essential", { centreGap = 0 })
			Set("utility", { frame = false, onlyCooling = false })
			local zero = Limit()
			assert(zero == absent, string.format("%s %s %dx%d: keys at their defaults keep %.17g, got %.17g", preset, style, screen[1], screen[2], absent, zero))
			if style == "frames" then
				Set("essential", { centreGap = 200 })
				Set("utility", { frame = true, onlyCooling = true })
				local frames = Limit()
				assert(frames == absent, string.format("%s frames %dx%d: a gap and a frame under Frames keep %.17g, got %.17g", preset, screen[1], screen[2], absent, frames))
			end
			cases = cases + 1
		end
	end
end
-- A split row whose grid changes refits: the cached limit for four icons is not reused for twelve wide ones.
local function Wide(columns, size, spacing)
	Set("essential", { size = size, spacing = spacing, columns = columns, rows = 1, centreGap = 400 })
	return (Layouts.ScaleLimit(1920, 1080, "DPS", nil, "medallions"))
end
Wide(4, 32, 0)
local stale = Wide(12, 64, 12)
Layouts.ScaleLimit(1000, 1000, "DPS", nil, "medallions")
local fresh = Wide(12, 64, 12)
assert(stale == fresh, string.format("a split row's new grid is fitted again: %.17g, got the cached %.17g", fresh, stale))
saved.essential, saved.utility = nil, nil
assert(#env._errors == 0, tostring(env._errors[1]))

-- 8. Edit Mode: when the mirror falls back to Blizzard's essential viewer on a split row, the viewer takes the left
-- half, right-aligned against the gap, clear of the orb; the framed tray's native slot is the bare grid.
local W = dofile("Tools/regression/widget_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local edit = { saved = {}, active = 1 }
local wenv, WK = W.New({ boot = false, width = 1920, height = 1080, setup = function(e) EditModeFake.Install(e, edit) end })
CoreEnv.Boot(wenv)
WK.Options.Write("HudStyle", "style", "medallions")
WK.Setup.EditMode.CountTracked(function(group) return ({ essential = 2, utility = 4, buffs = 5, bars = 2 })[group] end)
WK.Setup.EditMode.NativeRows(function(group) return group == "essential" end)
local wsaved = WK.Store.Module("Cooldowns")
wsaved.essential = { size = 32, spacing = 0, columns = 4, rows = 1, centreGap = 200 }
assert(WK.Setup.Apply({ layout = "DPS", modules = {} }))
local layout = EditModeFake.Named(edit, "KstyleUI DPS")
local entry = EditModeFake.Find(layout, EditModeFake.VIEWER, EditModeFake.ESSENTIAL)
assert(entry.isInDefaultPosition == false, "Blizzard's essential viewer is placed on the split row")
assert(entry.anchorInfo.point == "BOTTOMRIGHT", "it grows left from the gap, got " .. tostring(entry.anchorInfo.point))
local k = WK.Scale.Root():GetEffectiveScale() / wenv.UIParent:GetEffectiveScale()
local origin = WK.Scale.Origin() or 0
local bl, bb, br = EditModeFake.RowRect(entry, 2, k, 50)
bl, br = bl - origin, br - origin
local rw, rh = WK.Layout.RootSize()
local place = WK.Setup.Layouts.Place("DPS", "medallions", WK.Scale.Aspect(), "cooldowns.essential", WK.Scale.Band())
local hl, hb, hr = WK.Setup.Layouts.Rect({ width = 328, height = 32 }, place, rw, rh)
assert(math.abs(br - (hl + 64)) < 0.6, string.format("the viewer ends against the gap at %.1f, got %.1f", hl + 64, br))
assert(bl < br - 1 and bl < hl + 64, string.format("the viewer grows outward from the gap, got %.1f-%.1f", bl, br))
assert(math.abs(bb - hb) < 0.6, string.format("the viewer stands on the row's baseline %.1f, got %.1f", hb, bb))
assert(br < (hl + hr) / 2 - 99, "the viewer stays clear of the gap's middle, where the orb stands")
assert(#wenv._errors == 0, tostring(wenv._errors[1]))

-- The framed tray falling back: Blizzard's utility viewer starts at the bare grid's left edge (BOTTOMLEFT), not 76
-- further out where the frame's cap ends.
local edit2 = { saved = {}, active = 1 }
local uenv, UK = W.New({ boot = false, width = 1920, height = 1080, setup = function(e) EditModeFake.Install(e, edit2) end })
CoreEnv.Boot(uenv)
UK.Options.Write("HudStyle", "style", "medallions")
UK.Setup.EditMode.CountTracked(function(group) return ({ essential = 6, utility = 4, buffs = 5, bars = 2 })[group] end)
UK.Setup.EditMode.NativeRows(function(group) return group == "utility" end)
UK.Store.Module("Cooldowns").utility = { columns = 8, rows = 1, frame = true }
local ULayouts = UK.Setup.Layouts
local realRect, framedBoxes = ULayouts.Rect, {}
ULayouts.Rect = function(element, position, ...)
	if element.width == 477 then framedBoxes[#framedBoxes + 1] = { element.offsetX, element.offsetY, position.anchor } end
	return realRect(element, position, ...)
end
assert(UK.Setup.Apply({ layout = "DPS", modules = {} }))
ULayouts.Rect = realRect
assert(#framedBoxes > 0, "Edit Mode keeps the framed tray as an obstacle for the other viewers")
for _, box in ipairs(framedBoxes) do
	local wantX, wantY = ULayouts.TrayOffsets(box[3])
	assert(box[1] == wantX and box[2] == wantY, string.format("the framed tray's obstacle box takes its %s offsets %s, %s, got %s, %s", tostring(box[3]), wantX, wantY, tostring(box[1]), tostring(box[2])))
end
local tx, ty = ULayouts.TrayOffsets("BOTTOM")
assert(tx == 0 and ty == -2, "a BOTTOM tray's offsets are 0, -2")
tx, ty = ULayouts.TrayOffsets("TOPLEFT")
assert(tx == -76 and ty == 22, "a TOPLEFT tray's offsets are -76, 22")
tx, ty = ULayouts.TrayOffsets("RIGHT")
assert(tx == 76 and ty == 10, "a RIGHT tray's offsets are 76, 10")
local uentry = EditModeFake.Find(EditModeFake.Named(edit2, "KstyleUI DPS"), EditModeFake.VIEWER, EditModeFake.UTILITY)
assert(uentry.isInDefaultPosition == false, "Blizzard's utility viewer is placed on the framed tray")
local uk = UK.Scale.Root():GetEffectiveScale() / uenv.UIParent:GetEffectiveScale()
local ul, ub = EditModeFake.RowRect(uentry, 4, uk, 30)
ul = ul - (UK.Scale.Origin() or 0)
local urw, urh = UK.Layout.RootSize()
local uplace = UK.Setup.Layouts.Place("DPS", "medallions", UK.Scale.Aspect(), "cooldowns.utility", UK.Scale.Band())
local gl, gb = UK.Setup.Layouts.Rect({ width = 325, height = 38 }, uplace, urw, urh)
assert(math.abs(ul - gl) < 0.6 and math.abs(ub - gb) < 0.6, string.format("the utility viewer starts at the bare grid's corner %.1f, %.1f, got %.1f, %.1f", gl, gb, ul, ub))
assert(#uenv._errors == 0, tostring(uenv._errors[1]))

-- A mirrored split row is two obstacles, not one: Blizzard's utility viewer may stand under the essential row's gap.
local edit3 = { saved = {}, active = 1 }
local senv, SK = W.New({ boot = false, width = 1920, height = 1080, setup = function(e) EditModeFake.Install(e, edit3) end })
CoreEnv.Boot(senv)
SK.Options.Write("HudStyle", "style", "medallions")
SK.Setup.EditMode.CountTracked(function(group) return ({ essential = 6, utility = 4, buffs = 5, bars = 2 })[group] end)
SK.Setup.EditMode.NativeRows(function(group) return group == "utility" end)
SK.Store.Module("Cooldowns").essential = { size = 32, spacing = 0, columns = 4, rows = 4, centreGap = 400 }
assert(SK.Setup.Apply({ layout = "DPS", modules = {} }))
local sentry = EditModeFake.Find(EditModeFake.Named(edit3, "KstyleUI DPS"), EditModeFake.VIEWER, EditModeFake.UTILITY)
assert(sentry.isInDefaultPosition == false, "Blizzard's utility viewer is placed clear of the split row's two halves")
local srw, srh = SK.Layout.RootSize()
local sk = SK.Scale.Root():GetEffectiveScale() / senv.UIParent:GetEffectiveScale()
local sl, sb, sr, st = EditModeFake.RowRect(sentry, 4, sk, 30)
sl, sr = sl - (SK.Scale.Origin() or 0), sr - (SK.Scale.Origin() or 0)
local splace = SK.Setup.Layouts.Place("DPS", "medallions", SK.Scale.Aspect(), "cooldowns.essential", SK.Scale.Band())
local el, eb, er, et = SK.Setup.Layouts.Rect({ width = 528, height = 128 }, splace, srw, srh)
for part = 1, 2 do
	local pl, pr = SK.Setup.Layouts.SplitSpan(el, er, 400, part)
	assert(not (sl < pr and pl < sr and sb < et and eb < st), string.format("the utility viewer %.1f-%.1f stays off the essential row's half %.1f-%.1f", sl, sr, pl, pr))
end
assert(#senv._errors == 0, tostring(senv._errors[1]))
print("layout cooldown split: grid, footprints, fit, " .. cases .. " scale limits and the native row pass")
