-- test-cooldowns-tray-frame.lua: Utility cooldowns > Tray frame draws a forged tray behind the mirrored utility row under Medallions, with a winged statue at each end unless Tray statues is off: off it builds nothing and loads no tray art; on it is parented to the holder under the icons, its body is the grid plus its pads in three pieces of the trayBody art (each end a 12-unit finish, the right one mirrored, the middle stretched between them) with the trayInlay at its centre, each 76-unit statue overlaps a body end by 10 and hangs 10 below it, the right statue is the left mirrored, and no rail draws; Layouts.TrayFramed() is true exactly while the live row's tray is switched on and can stand, whatever its Shown rule: a row hidden out of combat stays published and fires no TrayChanged as it hides and shows; Tray statues (on by default, shown only while the tray can stand and is on) hides the statues and nothing else, keeps the tray's footprint, and a tray that starts with it off loads no statue art; the tray hides on Blizzard's restyled row, a failed mirror, a disabled module, Frames and a vertical row, and comes back with each; it draws on first show; the settings preview draws it with room for the statues and lays it out on each show from the settings it was last synced with; switching Tray statues applies no row, restores no layout and leaves the spell rules and the tray's frame, body and inlay alone; switched off or with the module disabled, an icon size or HUD scale change lays nothing out on it.
local C = dofile("Tools/regression/cooldowns_env.lua")
local U = C.CATEGORY.Utility

-- Ten known utility spells, 2004 to 2011 added to C.Sample's 2001 and 2002; 203 stays unlearned.
local function Sample()
	local sample = C.Sample()
	for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = U } end
	return sample
end

local TRAY = { onlyCooling = true, frame = true, columns = 8, rows = 1, growth = "left" }
local PLAIN = { columns = 8, rows = 1, growth = "left" }
local UNFRAMED = { onlyCooling = true, columns = 8, rows = 1, growth = "left" }

local function Copy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = Copy(v) end
	return out
end

local function New(utility, opts)
	opts = opts or {}
	local saved = {
		version = 42,
		profiles = { Default = { Cooldowns = { enabled = true, path = opts.path or "mirror", utility = Copy(utility) } } },
		layouts = opts.layouts,
		characters = {},
	}
	if opts.style then saved.profiles.Default.HudStyle = { style = opts.style } end
	local env, K, ns = C.New({ saved = saved, cooldowns = opts.cooldowns or Sample(), setup = function(e)
		C.Game(e)
		if opts.setup then opts.setup(e) end
	end })
	env.RunTimers()
	local function Write(key, value, module)
		K.Options.Write(module or "Cooldowns", key, value)
		env.RunTimers()
	end
	return env, K, ns, Write
end

local function Clean(env, K, label)
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

local function Near(a, b, label)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6, label .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end

-- Every frame and region the stub game holds, how many textures name the statue's file and how many any tray art.
local function Counts(env)
	local frames, regions, caps, art = #env._frames, 0, 0, 0
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs({ frame:GetRegions() }) do
			regions = regions + 1
			local texture = region.GetTexture and region:GetTexture()
			if type(texture) == "string" and texture:find("Tray\\Cap", 1, true) then caps = caps + 1 end
			if type(texture) == "string" and texture:find("Medallions\\Tray\\", 1, true) then art = art + 1 end
		end
	end
	return frames, regions, caps, art
end

local function Shown(row)
	return row.tray ~= nil and row.tray:IsShown() and row.framed == true
end

local function Hidden(row)
	return (row.tray == nil or not row.tray:IsShown()) and not row.framed
end

local function Rails(row)
	local n = 0
	for _, rail in ipairs(row.rails or {}) do if rail[1]:IsShown() then n = n + 1 end end
	return n
end

local function Cool(env, spells)
	env._cdm.cooldown = env._cdm.cooldown or {}
	for spell in pairs(env._cdm.cooldown) do if spell >= 2000 and spell < 3000 then env._cdm.cooldown[spell] = nil end end
	for _, spell in ipairs(spells) do env._cdm.cooldown[spell] = { active = true } end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
end

-- 1. The setting: off by default, a toggle on the Utility cooldowns rows, shown under Medallions while the row is
-- KstyleUI icons and not vertical.
do
	local env, K, ns, Write = New(nil)
	assert(ns.Settings.defaults.utility.frame == false, "Tray frame is off by default")
	assert(ns.Settings.defaults.essential.frame == nil, "the essential row has no tray frame")
	local row = K.Options.Row("Cooldowns", "utility.frame")
	assert(row and row.type == "toggle", "Tray frame is a toggle")
	assert(K.Options.Row("Cooldowns", "essential.frame") == nil, "no Tray frame row on the essential row")
	local section = K.Store.Module("Cooldowns")
	assert(row.showWhen(section), "shown under Medallions on the mirror")
	section.utility.vertical = true
	assert(not row.showWhen(section), "hidden while the row is vertical, which has no tray")
	section.utility.vertical = false
	section.path = "reskin"
	assert(not row.showWhen(section), "hidden on Blizzard's restyled row, which cannot draw it")
	section.path = "mirror"
	Write("style", "frames", "HudStyle")
	assert(not row.showWhen(section), "hidden under Frames")
	Write("style", "medallions", "HudStyle")
	assert(ns.Settings.Read().utility.frame == false, "reads false while unset")
	Clean(env, K, "setting")
end

-- 2. Off: no frame, no rail change and no cap art; the frames and regions made equal a profile that never saved the
-- key, and a framed row under Frames, where the tray resolves off.
local baseline = { Counts((New(PLAIN))) }
do
	local env, K, ns = New({ frame = false, columns = 8, rows = 1, growth = "left" })
	local row = ns.Mirror.Row("utility")
	assert(row.tray == nil and row.framed == nil, "off, no tray frame is built")
	local got = { Counts(env) }
	assert(got[1] == baseline[1] and got[2] == baseline[2], "off, the frames and regions made equal the baseline: " .. got[1] .. "/" .. got[2] .. " against " .. baseline[1] .. "/" .. baseline[2])
	assert(got[3] == 0 and baseline[3] == 0 and got[4] == 0, "off, no texture names any tray art")
	assert(K.Setup.Layouts.TrayFramed() == false, "off, no tray is published")
	Clean(env, K, "off")
	local framesBase = { Counts((New(UNFRAMED, { style = "frames" }))) }
	local fenv, FK, fns = New(TRAY, { style = "frames" })
	assert(FK.HudStyle.Current() == "frames", "the Frames run is under Frames")
	local frow = fns.Mirror.Row("utility")
	assert(frow.cfg.frame == false and frow.tray == nil, "under Frames the tray resolves off and nothing is built")
	local fgot = { Counts(fenv) }
	assert(fgot[3] == 0 and fgot[4] == 0, "under Frames no tray art loads")
	assert(FK.Setup.Layouts.TrayFramed() == false, "under Frames no tray is published")
	assert(fgot[1] == framesBase[1], "under Frames a framed row makes the frames an unframed one makes: " .. fgot[1] .. " against " .. framesBase[1])
	Clean(fenv, FK, "Frames")
end

-- 3. On: parented to the holder at its level, under the icons; body, inlay and statues as COOLDOWN_TRAY sizes them;
-- the right end and statue mirrored; no rail even with several medals cooling; one frame and six textures more than
-- off; the live tray published.
local env, K, ns, Write = New(TRAY)
local Layouts, Widgets = K.Setup.Layouts, K.Widgets
local TRAY_SIZES = Layouts.COOLDOWN_TRAY
local row = ns.Mirror.Row("utility")
assert(K.HudStyle.Current() == "medallions" and ns.Path.Get("utility") == "mirror", "the tray runs on the mirror under Medallions")
assert(row.cfg.frame == true and Shown(row), "the tray frame is built and shown")
assert(Layouts.TrayFramed() == true, "the standing tray is published")
local frame = row.tray
assert(frame:GetParent() == row.holder, "the frame is the holder's child")
assert(frame:GetFrameLevel() == row.holder:GetFrameLevel() and row.content:GetFrameLevel() > frame:GetFrameLevel(), "the frame stands at the holder's level, under the icons")
assert(frame:IsMouseEnabled() ~= true, "the frame takes no mouse")
do
	local benv, _, bns = New(UNFRAMED)
	local base, got = { Counts(benv) }, { Counts(env) }
	local railed, framedRails = 2 * #(bns.Mirror.Row("utility").rails or {}), 2 * #(row.rails or {})
	assert(framedRails == 0, "the framed row never builds a rail")
	assert(got[1] == base[1] + 1 and got[2] == base[2] - railed + 6, "on, one frame and six textures more than the same row unframed, less its rail: " .. got[1] .. "/" .. got[2] .. " against " .. base[1] .. "/" .. base[2] .. " with " .. railed .. " rail textures")
	assert(got[3] == 2 and got[4] == 6, "both statues draw the one statue file and the body and inlay the rest, got " .. got[3] .. " and " .. got[4])
end
local function Box(region)
	return region:GetLeft(), region:GetBottom(), region:GetRight(), region:GetTop()
end
local function Check(label)
	local unit = Widgets.Snap(frame, 1)
	local hl, hb, hr, ht = Box(row.holder)
	local fl, fb, fr, ft = Box(frame)
	Near(fl, hl - Widgets.Snap(row.holder, TRAY_SIZES.padX), label .. ": the body's left is the grid's less its pad")
	Near(fr, hr + Widgets.Snap(row.holder, TRAY_SIZES.padX), label .. ": the body's right is the grid's plus its pad")
	Near(fb, hb - Widgets.Snap(row.holder, TRAY_SIZES.padY), label .. ": the body's bottom is the grid's less its pad")
	Near(ft, ht + Widgets.Snap(row.holder, TRAY_SIZES.padY), label .. ": the body's top is the grid's plus its pad")
	local finish = Widgets.Snap(frame, 12)
	local left, middle, right = frame.body[1], frame.body[2], frame.body[3]
	for i, piece in ipairs(frame.body) do
		assert(piece:GetDrawLayer() == "BACKGROUND", label .. ": body piece " .. i .. " is in the background layer")
		assert(piece:GetTexture() == (K.Tokens.Texture("trayBody")), label .. ": body piece " .. i .. " is the trayBody art")
		assert(select(4, piece:GetVertexColor()) == 1, label .. ": body piece " .. i .. " is drawn untinted at full alpha")
		local _, pb, _, pt = Box(piece)
		Near(pb, fb, label .. ": body piece " .. i .. " stands on the body's bottom")
		Near(pt, ft, label .. ": body piece " .. i .. " reaches the body's top")
	end
	local ll, _, lr = Box(left)
	local ml, _, mr = Box(middle)
	local rl, _, rr = Box(right)
	Near(ll, fl, label .. ": the left finish starts at the body's left")
	Near(lr - ll, finish, label .. ": the left finish is 12 wide")
	Near(rr, fr, label .. ": the right finish ends at the body's right")
	Near(rr - rl, finish, label .. ": the right finish is 12 wide")
	Near(ml, lr, label .. ": the middle starts where the left finish ends")
	Near(mr, rl, label .. ": the middle ends where the right finish starts")
	local l1, l2 = left:GetTexCoord()
	local m1, m2 = middle:GetTexCoord()
	local r1, r2 = right:GetTexCoord()
	assert(l1 == 0 and l2 == 0.3 and m1 == 0.75 and m2 == 1 and r1 == 0.3 and r2 == 0, label .. ": the ends draw the art's finish, the right mirrored, and the middle its stretch")
	local inlay = frame.inlay
	assert(inlay:IsShown() and inlay:GetDrawLayer() == "BORDER", label .. ": the inlay draws over the body")
	assert(inlay:GetTexture() == (K.Tokens.Texture("trayInlay")), label .. ": the inlay is the trayInlay art")
	local il, ib, ir, it = Box(inlay)
	-- Centred within half a pixel, so its edges stay on whole pixels when the body is an odd number of pixels across.
	local px = K.Scale.Pixel(1) / Widgets.ScaleFactor(frame)
	assert(math.abs((il + ir) / 2 - (fl + fr) / 2) <= px / 2 + 1e-6, label .. ": the inlay is centred across the body")
	assert(math.abs((ib + it) / 2 - (fb + ft) / 2) <= px / 2 + 1e-6, label .. ": the inlay is centred up the body")
	for _, edge in ipairs({ { "left", il - fl }, { "top", ft - it } }) do
		local pixels = edge[2] / px
		assert(math.abs(pixels - math.floor(pixels + 0.5)) < 1e-3, label .. ": the inlay's " .. edge[1] .. " edge is on a whole pixel, " .. pixels .. " in")
	end
	Near(ir - il, Widgets.Snap(frame, 40), label .. ": the inlay is 40 wide")
	local cap, overlap, drop = Widgets.Snap(frame, TRAY_SIZES.cap), Widgets.Snap(frame, TRAY_SIZES.overlap), Widgets.Snap(frame, TRAY_SIZES.drop)
	left, right = frame.caps[1], frame.caps[2]
	for i, quad in ipairs({ left, right }) do
		assert(quad:IsShown() and quad:GetDrawLayer() == "ARTWORK", label .. ": statue " .. i .. " draws over the body")
		assert(quad:GetTexture() == (K.Tokens.Texture("trayCap")), label .. ": cap " .. i .. " is the trayCap art")
		local ql, qb, qr, qt = Box(quad)
		Near(qr - ql, cap, label .. ": cap " .. i .. " is 76 wide")
		Near(qt - qb, cap, label .. ": cap " .. i .. " is 76 tall")
		Near(qb, fb - drop, label .. ": cap " .. i .. " hangs 10 below the body")
	end
	Near(select(3, Box(left)), fl + overlap, label .. ": the left cap overlaps the body's left end by 10")
	Near(select(1, Box(right)), fr - overlap, label .. ": the right cap overlaps the body's right end by 10")
	local a1, a2 = left:GetTexCoord()
	local b1, b2, b3, b4 = right:GetTexCoord()
	assert(not (a1 == 1 and a2 == 0), label .. ": the left cap draws the art as baked")
	assert(b1 == 1 and b2 == 0 and b3 == 0 and b4 == 1, label .. ": the right cap draws it mirrored, got " .. tostring(b1) .. ", " .. tostring(b2) .. ", " .. tostring(b3) .. ", " .. tostring(b4))
	assert(unit > 0, label .. ": the frame has a scale")
end
Check("on")
Cool(env, { 2004, 2005, 2006 })
assert(Rails(row) == 0, "the framed tray draws no rail under three cooling medals, got " .. Rails(row))
Clean(env, K, "on")

-- The tray switched off: no frame and the rail is back; on again: the frame returns without a second build.
Write("utility.frame", false)
assert(Hidden(row) and row.tray == frame, "switched off, the frame hides and is kept")
assert(Layouts.TrayFramed() == false, "switched off, the tray is no longer published")
assert(Rails(row) == 1, "switched off, the medals stand on their rail again, got " .. Rails(row))
Write("utility.frame", true)
assert(Shown(row) and row.tray == frame and Rails(row) == 0, "switched on again, the same frame shows and the rail goes")
assert(Layouts.TrayFramed() == true, "switched on again, the tray is published again")
Check("on again")

-- Tray statues off: the statues hide and nothing else does; the body, inlay and footprint stay; on again they return.
do
	local statues = K.Options.Row("Cooldowns", "utility.statues")
	assert(ns.Settings.defaults.utility.statues == true, "Tray statues is on by default")
	assert(statues and statues.type == "toggle", "Tray statues is a toggle")
	local section = K.Store.Module("Cooldowns")
	assert(statues.showWhen(section), "shown while the tray stands")
	section.utility.frame = false
	assert(not statues.showWhen(section), "hidden while Tray frame is off")
	section.utility.frame = true
	section.utility.vertical = true
	assert(not statues.showWhen(section), "hidden while the row is vertical, which has no tray")
	section.utility.vertical = false
	local before = { ns.Tray.Reach(row.cfg) }
	local fl, fb, fr, ft = Box(frame)
	-- Review finding 5: the switch touches only the statues: no row applies its settings again and no layout is
	-- restored. The counters record a full settings pass (Timers) first, so their silence below means something.
	local applied, restored, reset = 0, 0, 0
	local mirrored, Restore, Reset = {}, K.Layout.Restore, ns.Rules.Reset
	for _, group in ipairs({ "essential", "utility", "buffs" }) do
		local each = ns.Mirror.Row(group)
		if each then
			local own, apply = rawget(each, "Apply"), each.Apply
			mirrored[#mirrored + 1] = { each, own }
			each.Apply = function(...)
				applied = applied + 1
				return apply(...)
			end
		end
	end
	K.Layout.Restore = function(...)
		restored = restored + 1
		return Restore(...)
	end
	ns.Rules.Reset = function(...)
		reset = reset + 1
		return Reset(...)
	end
	local timer = row.cfg.timer
	Write("utility.timer", not timer)
	Write("utility.timer", timer)
	assert(applied > 0 and restored > 0 and reset > 0, "a full settings pass applies the rows, restores their layouts and resets the spell rules, got " .. applied .. ", " .. restored .. " and " .. reset)
	applied, restored, reset = 0, 0, 0
	-- Review round 8: nor does it lay the tray's frame, body or inlay again; only the statues change.
	local writes, kept = 0, {}
	for _, region in ipairs({ frame, frame.body[1], frame.body[2], frame.body[3], frame.inlay }) do
		for _, method in ipairs({ "ClearAllPoints", "SetPoint", "SetSize", "SetWidth", "SetHeight", "SetShown", "Show", "Hide", "SetFrameLevel" }) do
			local original = region[method]
			if original then
				kept[#kept + 1] = { region, method, rawget(region, method) }
				region[method] = function(...)
					writes = writes + 1
					return original(...)
				end
			end
		end
	end
	Write("utility.statues", false)
	for _, entry in ipairs(kept) do entry[1][entry[2]] = entry[3] end
	assert(applied == 0 and restored == 0 and reset == 0, "Tray statues applies no row, restores no layout and resets no spell rule, got " .. applied .. ", " .. restored .. " and " .. reset)
	assert(writes == 0, "Tray statues leaves the tray's frame, body and inlay alone, got " .. writes .. " writes")
	K.Layout.Restore, ns.Rules.Reset = Restore, Reset
	for _, entry in ipairs(mirrored) do entry[1].Apply = entry[2] end
	assert(row.cfg.statues == false and Shown(row) and row.tray == frame, "statues off, the tray stays")
	assert(not frame.caps[1]:IsShown() and not frame.caps[2]:IsShown(), "statues off, both statues hide")
	for i, piece in ipairs(frame.body) do assert(piece:IsShown(), "statues off, body piece " .. i .. " stays") end
	assert(frame.inlay:IsShown(), "statues off, the inlay stays")
	local nl, nb, nr, nt = Box(frame)
	assert(nl == fl and nb == fb and nr == fr and nt == ft, "statues off, the body keeps its place")
	local after = { ns.Tray.Reach(row.cfg) }
	assert(after[1] == before[1] and after[2] == before[2] and after[3] == before[3], "statues off, the tray keeps its footprint, so nothing moves")
	assert(Layouts.TrayFramed() == true, "statues off, the tray is still published")
	assert(Rails(row) == 0, "statues off, no rail draws")
	Write("utility.statues", true)
	assert(frame.caps[1]:IsShown() and frame.caps[2]:IsShown(), "statues on again, both statues show")
	-- Review round 9: anchored while shown, so the client draws them (Draw on first show).
	assert(frame.caps[1]:IsRectValid() and frame.caps[2]:IsRectValid(), "statues on again, both statues draw")
	Check("statues on again")
	Clean(env, K, "statues")
end

-- A tray that starts with its statues off loads no statue art; switching them on builds them.
do
	local senv, SK, sns, Set = New({ onlyCooling = true, frame = true, statues = false, columns = 8, rows = 1, growth = "left" })
	local srow = sns.Mirror.Row("utility")
	assert(Shown(srow) and srow.tray.caps == nil, "statues off from the start, no statue is built")
	local got = { Counts(senv) }
	assert(got[3] == 0 and got[4] == 4, "statues off from the start, only the body and inlay art load, got " .. got[3] .. " and " .. got[4])
	Set("utility.statues", true)
	assert(srow.tray.caps and srow.tray.caps[1]:IsShown() and srow.tray.caps[2]:IsShown(), "switched on, the statues are built and show")
	Clean(senv, SK, "statues off from the start")
end

-- A scale change lays it out again at the new scale.
K.Callbacks.Fire("ScaleChanged")
env.RunTimers()
assert(Shown(row), "a scale change keeps the frame")
Check("after a scale change")

-- 4. Blizzard's restyled row cannot draw it: the frame hides on path = reskin and returns on the mirror.
Write("path", "reskin")
assert(ns.Path.Get("utility") == "reskin" and Hidden(row), "on Blizzard's restyled row the frame hides")
assert(Layouts.TrayFramed() == false, "on Blizzard's restyled row no tray is published")
Write("path", "mirror")
assert(ns.Path.Get("utility") == "mirror" and Shown(row), "back on the mirror the frame shows")
Check("back on the mirror")

-- 5. Frames: the tray resolves off and the frame hides; Medallions brings it back.
Write("style", "frames", "HudStyle")
assert(row.cfg.frame == false and Hidden(row), "under Frames the frame hides")
assert(Layouts.TrayFramed() == false, "under Frames no tray is published")
Write("style", "medallions", "HudStyle")
assert(Shown(row), "back under Medallions the frame shows")

-- 6. A vertical row has no tray.
Write("utility.vertical", true)
assert(Hidden(row), "a vertical row hides the frame")
assert(Layouts.TrayFramed() == false, "a vertical row publishes no tray")
Write("utility.vertical", false)
assert(Shown(row), "a horizontal row shows it again")

-- 7. Disabling the module hides it; enabling shows it again.
K.Modules.Disable("Cooldowns")
env.RunTimers()
assert(Hidden(row), "the disabled module hides the frame")
assert(Layouts.TrayFramed() == false, "the disabled module publishes no tray")
C.Enable(env, K)
env.RunTimers()
row = ns.Mirror.Row("utility")
assert(Shown(row) and Layouts.TrayFramed() == true, "the enabled module shows and publishes it again")
Check("re-enabled")
Clean(env, K, "paths, style, vertical, disable")

-- 8. A failed mirror: with Only while cooling off, an unreadable potion (in a row wide enough to track it) sends the
-- row to Blizzard's viewer, and the frame goes with it.
do
	local sample = Sample()
	sample[212] = { spellCategoryID = 30, category = U }
	local fenv, FK, fns = New({ frame = true, columns = 12, rows = 1, growth = "left" }, { cooldowns = sample, setup = function(game)
		game.C_Spell.GetLastCategoryCooldownSource = function() return nil, 5512 end
		game.C_Spell.GetItemCooldown = function()
			return { startTime = game.Secret(5), duration = 120, modRate = 1, isEnabled = true, isActive = true, isOnGCD = false }
		end
	end })
	local frow = fns.Mirror.Row("utility")
	assert(fns.Path.Get("utility") == "reskin", "the unreadable potion fails the mirror")
	assert(Hidden(frow), "the failed mirror hides the frame")
	assert(FK.Setup.Layouts.TrayFramed() == false, "the failed mirror publishes no tray")
	Clean(fenv, FK, "failed mirror")
end

-- 9. First show: the holder hidden by a Shown rule while the frame is built, toggled and laid out, then shown;
-- every shown texture has a valid rect.
local function Undrawn(region, into)
	for _, r in ipairs({ region:GetRegions() }) do
		if r:IsVisible() and r:GetObjectType() == "Texture" and not r:IsRectValid() then into[#into + 1] = r end
	end
	for _, child in ipairs({ region:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end
do
	local henv, HK, hns, Set = New(TRAY, { layouts = { Default = { ["cooldowns.utility"] = { shown = "combat" } } } })
	local hrow = hns.Mirror.Row("utility")
	assert(not hrow.holder:IsShown() and hrow.framed, "out of combat the Shown rule hides the holder of a framed row")
	local function Seen(label)
		assert(hrow.holder:IsVisible() and hrow.tray:IsVisible(), label .. ": the holder and frame show")
		local undrawn = Undrawn(hrow.holder, {})
		assert(#undrawn == 0, label .. ": " .. #undrawn .. " shown textures have an invalid rect, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or "a colour fill")))
		for _, cap in ipairs(hrow.tray.caps) do assert(cap:IsVisible(), label .. ": the caps draw") end
	end
	-- The tray stays published while its Shown rule hides it, so the dock's plate does not come and go with each pull.
	local changes = 0
	HK.Callbacks.Register("TrayChanged", "test-first-show", function() changes = changes + 1 end)
	assert(HK.Setup.Layouts.TrayFramed() == true, "hidden by its Shown rule, the framed row is still published")
	Cool(henv, { 2004 })
	henv.SetCombat(true)
	Seen("built hidden, shown by combat")
	henv.SetCombat(false)
	assert(not hrow.holder:IsShown(), "out of combat again the Shown rule hides the holder")
	assert(HK.Setup.Layouts.TrayFramed() == true and changes == 0, "the Shown rule hiding and showing the row neither withdraws the tray nor fires TrayChanged, fired " .. changes)
	Set("utility.frame", false)
	Set("utility.frame", true)
	Cool(henv, { 2004, 2005 })
	henv.SetCombat(true)
	Seen("toggled while hidden, then shown")
	Clean(henv, HK, "first show")
end

-- 10. The settings preview draws the tray behind its utility row on the mirror, narrows the row so body and caps fit
-- the pane, and leaves the caps room above and below; off, or on Blizzard's restyled row, it draws none and the rows
-- stand as before.
do
	local penv, PK, pns, Set = New(PLAIN)
	local pane = penv.CreateFrame("Frame", nil, penv.UIParent)
	pane:SetSize(400, 600)
	pane:SetPoint("TOPLEFT", penv.UIParent, "TOPLEFT", 0, 0)
	local preview = pns.Preview.Build(pane)
	local utility, buffs, essential = preview.rows.utility, preview.rows.buffs, preview.rows.essential
	local function Gaps()
		return essential.holder:GetBottom() - utility.holder:GetTop(), utility.holder:GetBottom() - buffs.holder:GetTop()
	end
	local plainAbove, plainBelow = Gaps()
	assert(utility.tray == nil, "off, the preview builds no tray")
	Set("utility.frame", true)
	preview:Refresh()
	assert(Shown(utility), "on, the preview draws the tray")
	local side, above, below = pns.Tray.Reach(pns.Settings.current.utility)
	Near(side, TRAY_SIZES.padX + TRAY_SIZES.cap - TRAY_SIZES.overlap, "the caps reach 76 beyond the grid")
	Near(below, TRAY_SIZES.padY + TRAY_SIZES.drop, "the caps hang 12 below the grid")
	assert(pns.Grid.Size(utility.cfg) <= 400 - 2 * side + 1e-9, "the framed row narrows to fit the pane with its caps, got " .. pns.Grid.Size(utility.cfg))
	assert(pns.Settings.current.utility.columns == 8, "narrowing the preview's copy leaves the setting alone")
	local framedAbove, framedBelow = Gaps()
	assert(framedAbove - plainAbove >= above - 1 and framedBelow - plainBelow >= below - 1, "the rows stand apart to leave the caps room: " .. framedAbove - plainAbove .. " above and " .. framedBelow - plainBelow .. " below")
	assert(Rails(utility) == 0, "the preview's framed row draws no rail")
	Set("path", "reskin")
	preview:Refresh()
	assert(Hidden(utility), "on Blizzard's restyled row the preview draws no tray")
	local reskinAbove, reskinBelow = Gaps()
	assert(math.abs(reskinAbove - plainAbove) < 1e-6 and math.abs(reskinBelow - plainBelow) < 1e-6, "without the tray the rows stand as before")
	-- Review finding 4: shown again, the tray lays itself out from the settings it was just synced with, not from the
	-- fitted copy the row still holds from the refresh before. A 180-unit pane narrows even the unframed row, so that
	-- copy is a snapshot, not the live settings.
	pane:SetWidth(180)
	Set("path", "mirror")
	Set("utility.statues", false)
	preview:Refresh()
	Set("utility.frame", false)
	Set("utility.statues", true)
	preview:Refresh()
	assert(Hidden(utility), "Tray frame off, the preview hides the tray")
	Set("utility.frame", true)
	Set("utility.statues", false)
	preview:Refresh()
	local caps = utility.tray.caps
	assert(Shown(utility) and not (caps and (caps[1]:IsShown() or caps[2]:IsShown())), "on again with the statues off, the preview's tray shows no statue")
	-- Review round 9: the open settings window hands a Tray statues write to the preview (ApplySetting), which lays only
	-- the statues, as the live HUD does: no row applies its settings again and the tray's frame, body and inlay stay.
	-- A Timers write is not the preview's to answer, so the window refreshes it as before.
	assert(preview.ApplySetting and preview:ApplySetting("utility.timer") == false, "the preview leaves a Timers write to the window's refresh")
	local tray, applied, writes, kept = utility.tray, 0, 0, {}
	for _, each in pairs(preview.rows) do
		local apply = each.Apply
		kept[#kept + 1] = { each, "Apply", rawget(each, "Apply") }
		each.Apply = function(...)
			applied = applied + 1
			return apply(...)
		end
	end
	for _, region in ipairs({ tray, tray.body[1], tray.body[2], tray.body[3], tray.inlay }) do
		for _, method in ipairs({ "ClearAllPoints", "SetPoint", "SetSize", "SetWidth", "SetHeight", "SetShown", "Show", "Hide", "SetFrameLevel" }) do
			local original = region[method]
			kept[#kept + 1] = { region, method, rawget(region, method) }
			region[method] = function(...)
				writes = writes + 1
				return original(...)
			end
		end
	end
	Set("utility.statues", true)
	assert(preview:ApplySetting("utility.statues") == true, "the preview answers a Tray statues write itself")
	for _, entry in ipairs(kept) do entry[1][entry[2]] = entry[3] end
	caps = tray.caps
	assert(caps and caps[1]:IsShown() and caps[2]:IsShown() and caps[1]:IsRectValid() and caps[2]:IsRectValid(), "statues on, the preview's statues show and draw")
	assert(applied == 0 and writes == 0, "the preview's Tray statues path applies no row and leaves the tray's frame, body and inlay alone, got " .. applied .. " and " .. writes)
	Clean(penv, PK, "preview")
end

-- 11. Off, the frame does no work: shown once and switched off, a new icon size lays out, shows or hides nothing on it; shown again
-- and the module disabled, a HUD scale change lays nothing out on it either.
do
	local wenv, WK, wns, Set = New(TRAY)
	local wrow = wns.Mirror.Row("utility")
	local tray = wrow.tray
	assert(Shown(wrow), "the tray shows before it is switched off")
	local work = 0
	for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "SetWidth", "SetHeight", "Show", "Hide", "SetShown", "SetFrameLevel" }) do
		local original = tray[method]
		tray[method] = function(self, ...)
			work = work + 1
			return original(self, ...)
		end
	end
	local Fill = WK.Widgets.Fill
	WK.Widgets.Fill = function(region, ...)
		if region == tray then work = work + 1 end
		return Fill(region, ...)
	end
	Set("utility.frame", false)
	assert(Hidden(wrow), "switched off, the tray hides")
	local hiding = work
	local size = wns.Settings.Read().utility.size
	Set("utility.size", size + 6)
	assert(wrow.cfg.size == size + 6, "the icon size changed")
	assert(work == hiding, "switched off, a new icon size lays out, shows or hides the hidden tray " .. work - hiding .. " times")
	Set("utility.frame", true)
	assert(Shown(wrow) and wrow.tray == tray, "switched on again, the same frame shows")
	WK.Modules.Disable("Cooldowns")
	wenv.RunTimers()
	assert(Hidden(wrow), "the disabled module hides the tray")
	hiding = work
	Set("uiScale", 1.25, "Appearance")
	assert(work == hiding, "with Cooldowns disabled, a HUD scale change lays out the hidden tray " .. work - hiding .. " times")
	Set("utility.size", size)
	assert(work == hiding, "with Cooldowns disabled, a new icon size lays out the hidden tray " .. work - hiding .. " times")
	WK.Widgets.Fill = Fill
	Clean(wenv, WK, "no work while off")
end

print("cooldowns tray frame: off builds nothing; on draws the forged body, inlay and mirrored statues behind the mirrored row and publishes it; statues off hides only them; hides on every other path and draws on first show")
