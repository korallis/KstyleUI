-- test-unitframes-line-cast.lua: under Thin-line frames the player's and target's cast bars leave the Medallions slab for a thin bar on their own elements: the element bar runs and the frame's inline bar does not; on Birg's 376 x 42 element the player's bar is the thin-line frames' 2-unit line (the owner, 2026-12-04: every Birg bar is the line) across the full width at the top, with no edge, inner edge, backing, lit line, glass or spark, and the spell name on its own row 4 units under it, centred, in capitals, in the label face, a flat fill in the class accent; the timer, when on, sits at the row's right end in the number face and the name stays centred under the bar; the fill stays flat whatever the hidden texture row holds; a restyle after layout and each cast start keep the thin look, the empty idle track keeps its spark off through a relayout and a restyle, a channel runs on the same bar, a secret spell name reaches SetText untouched, Spell name inside the bar puts the name in a 14-unit bar, the target keeps its name inside and, under its bar, centred past the caster glyph's slot, a narrow element gives up the centring to keep the name clear of the timer, an element too short for the name's row holds the name inside the bar, a resize that moves a running cast's name keeps an uninterruptible cast's tint, a held failure's red and a fitted name's size, refitted after the spell target takes its room, Frames never takes the thin route in its own texture, the line form stays off until its renderer loads, and switching the frames off gives back the slab bar on the player's frame exactly as before.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local env, K, ns = U.New()
local CastBars, Settings, Tokens = ns.CastBars, ns.Settings, K.Tokens
local Snap = K.Widgets.Snap

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function near(a, b, eps)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6)
end

local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

-- Switch(on) sets Thin-line frames and runs the cast bars' Apply, the call the frames' switch handler makes.
local function Switch(on)
	Write("lineFrames", on)
	CastBars.Apply()
	env.RunTimers()
end

local element = CastBars.Get("player")[1]
local inline = CastBars.Inline("player")[1]
local bar = element.bar
local flat = Tokens.Texture("barFlat")
local GAP = 4
local LINE = K.Widgets.LINE_BAR

local cast = 0
local function Cast(unit, name, secret)
	cast = cast + 1
	local u = env._units[unit]
	u.secretCast = secret or nil
	u.cast = { name = name, texture = 136048, start = env._time * 1000, finish = env._time * 1000 + 2500, spellID = 188196 }
	env.FireEvent("UNIT_SPELLCAST_START", unit, "Cast-" .. cast, 188196)
	W.Tick(env, 0.1)
end

local function Stop(unit)
	env._units[unit].cast = nil
	env._units[unit].secretCast = nil
	env.FireEvent("UNIT_SPELLCAST_STOP", unit, "Cast-" .. cast, 188196)
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

-- Record(cb) -> what the slab bar draws, so the switch off can be compared with the run before it.
local function Record(cb)
	local w, h = cb.bar:GetSize()
	local p, _, rp, x, y = cb.bar:GetPoint(1)
	local tp, _, trp, tx, ty = cb.text:GetPoint(1)
	return table.concat({ tostring(cb.medal), tostring(cb.thin), tostring(cb.mode), tostring(cb.geometry and cb.geometry.medal),
		string.format("%.3f", w), string.format("%.3f", h), p, rp, string.format("%.3f", x), string.format("%.3f", y),
		tp, trp, string.format("%.3f", tx), string.format("%.3f", ty), cb.text:GetJustifyH(), tostring(cb.bar.texturePath),
		tostring(cb.bar.innerEdgeToken), tostring(cb.text:GetFont()), tostring(cb.slab and cb.slab[5]:IsShown()) }, " ")
end

env.SetTarget(true)
env.RunTimers()
noErrors("login")

-- Off: the player's cast is the Medallions slab on its frame, as before the thin bar existed.
assert(Settings.Module().lineFrames == false, "Thin-line frames is off by default")
assert(element.medal == true and not element.thin and element.mode == nil, "off, the element bar is the Medallions slab")
assert(not CastBars.ElementLive("player"), "off, the player's cast sits on its frame")
Cast("player", "Lightning Bolt")
assert(inline.frame:IsShown() and inline.medal and not element.frame:IsShown(), "off, the frame's own slab bar shows the cast")
Stop("player")
local before = { element = Record(element), inline = Record(inline) }

-- The thin bar draws flat whatever texture the hidden texture row holds.
local statusbars = Tokens.MediaList("statusbar")
local glass = statusbars[2].path
assert(glass ~= statusbars[1].path and Tokens.Texture("barFlat") ~= glass, "Glass is not the flat fill")
Write("player.castbarTexture", glass)
Write("target.castbarTexture", glass)

-- Until the line renderer loads, the switch keeps the slab bar.
assert(ns.Line == nil or type(ns.Line) == "table", "the line renderer is a table when it exists")
local renderer = ns.Line
ns.Line = nil
Switch(true)
assert(element.medal and not element.thin and not CastBars.ElementLive("player"), "without the line renderer the switch keeps the slab bar on the frame")
Switch(false)
ns.Line = renderer or {}
noErrors("switch without the renderer")

-- On: the player's cast leaves its frame for the thin bar on Birg's 376 x 42 element.
assert(K.Layout.Set("unitframes.castbar.player", "width", 376), "the player cast element can be 376 units wide")
assert(K.Layout.Set("unitframes.castbar.player", "height", 42), "and 42 units tall")
-- Birg's bundle writes these three; the player's defaults put the name inside the bar.
assert(Settings.Value("player", "castbarInside") == true, "the player's name sits inside its bar by default")
Write("player.castbarInside", false)
Write("player.castbarIcon", false)
Write("player.castbarTimer", false)
Switch(true)
assert(Settings.Form("player") == "line", "the player is a line frame")
assert(CastBars.ElementLive("player"), "the player's cast runs on its own element")
assert(element.thin == true and element.medal == false and element.line == false and element.mode == "below", "the element bar is the thin bar with its name below, got thin " .. tostring(element.thin) .. " mode " .. tostring(element.mode))
assert(inline.medal == true and not inline.thin, "the frame's inline bar keeps its slab form")

local function Thin(where)
	assert(element.thin and element.mode == "below" and element.geometry.caption == "below", where .. ": the thin caption layout")
	local frameW, frameH = element.frame:GetSize()
	assert(near(frameW, 376, 0.6) and near(frameH, 42, 0.6), where .. ": the element is 376 x 42, got " .. tostring(frameW) .. "x" .. tostring(frameH))
	local row = Settings.FontSize("player", "cast") + 3
	local barW, barH = bar:GetSize()
	assert(near(barW, 376, 0.6), where .. ": the bar spans the element, got " .. tostring(barW))
	assert(row > 0 and near(barH, Snap(bar, LINE), 0.6), where .. ": the bar is the 2-unit line, got " .. tostring(barH))
	assert(bar.lineOn and not bar.glassOn and not bar.lit:IsShown() and not bar.shade:IsShown() and not bar.spark:IsShown(), where .. ": the line's finish: no lit line, shade, glass or spark")
	local bp, brel, brp, bx, by = bar:GetPoint(1)
	assert(bp == "TOPLEFT" and brel == element.frame and brp == "TOPLEFT" and near(bx, 0) and near(by, 0), where .. ": the bar sits at the element's top")
	local tp, trel, trp, tx, ty = element.text:GetPoint(1)
	assert(tp == "TOPLEFT" and trel == element.frame and trp == "TOPLEFT" and near(tx, 0), where .. ": the name starts at the element's left end")
	assert(near(ty, -Snap(element.frame, barH + GAP), 0.6), where .. ": the name sits 4 units under the line, got " .. tostring(ty))
	assert(near(W.LastCall(element.text, "SetWidth")[1], 376, 0.6) and element.text:GetJustifyH() == "CENTER", where .. ": the name spans the element, centred")
	assert(element.text:GetJustifyV() == "TOP" and element.text:IsShown(), where .. ": the name shows from the top of its row")
	assert(element.text:GetFont() == K.Widgets.LabelFace(), where .. ": the name is in the label face, not Cinzel capitals, got " .. tostring(element.text:GetFont()))
	assert(not element.timer:IsShown() and not element.iconFrame:IsShown(), where .. ": no timer and no icon")
	assert(bar.texturePath == flat, where .. ": a flat fill")
	assert(bar.keyline:IsShown() == false and not (bar.innerEdge and bar.innerEdge[1]:IsShown()) and not (bar.backing and bar.backing:IsShown()), where .. ": no keyline, inner edge or backing on the line")
	assert(not (element.slab and element.slab[5]:IsShown()), where .. ": no slab material")
	local ar, ag, ab = K.Theme.Accent()
	local fill = W.LastCall(bar, "SetStatusBarColor")
	assert(fill and near(fill[1], ar) and near(fill[2], ag) and near(fill[3], ab), where .. ": the player's cast fills in the class accent")
	assert(not (bar.fillCursor and bar.fillCursor:IsShown()), where .. ": no fill cursor on the line")
end

Cast("player", "Lightning Bolt")
assert(element.frame:IsShown() and element.active and not inline.frame:IsShown() and not inline.active, "the thin element bar shows the cast and the frame's bar does not")
Thin("first cast")
assert(U.Shown(env, element.text) == "LIGHTNING BOLT", "the spell name is in capitals: " .. U.Shown(env, element.text))
assert(not element.label:IsShown() and not element.lock:IsShown(), "no Casting or Locked word")
noErrors("thin cast")

-- A restyle after the layout and a new cast keep the thin look.
CastBars.Restyle(element)
Thin("restyle after layout")
CastBars.LayoutElement("player")
CastBars.Restyle(element)
Thin("layout then restyle")
Cast("player", "Healing Wave")
Thin("next cast")
assert(U.Shown(env, element.text) == "HEALING WAVE", "the next spell's name: " .. U.Shown(env, element.text))
Stop("player")
assert(not element.frame:IsShown(), "Hide when idle: the thin bar hides between casts")
Write("player.castbarHideIdle", false)
assert(element.frame:IsShown() and element.empty, "Hide when idle off: the empty thin track stays")
assert(not bar.fillCursor:IsShown(), "no spark on the empty track")
CastBars.LayoutElement("player")
assert(not bar.fillCursor:IsShown(), "a relayout of the empty track keeps the spark off")
CastBars.Restyle(element)
assert(not bar.fillCursor:IsShown(), "and so does a restyle")
Cast("player", "Lightning Bolt")
Thin("cast from the empty track")
Stop("player")
Write("player.castbarHideIdle", true)
noErrors("restyle and casts")

-- The timer, when on, takes the row's right end and the name stays centred under the bar.
Write("player.castbarTimer", true)
Cast("player", "Lightning Bolt")
do
	local rp, rrel, rrp, rx = element.timer:GetPoint(1)
	local barH = select(2, bar:GetSize())
	assert(element.timer:IsShown() and rp == "TOPRIGHT" and rrel == element.frame and rrp == "TOPRIGHT" and near(rx, 0), "the timer sits at the row's right end")
	assert(near(select(5, element.timer:GetPoint(1)), -Snap(element.frame, barH + GAP), 0.6), "on the name's row")
	assert(element.timer:GetFont() == Tokens.Font("number"), "in the number face")
	assert(U.Shown(env, element.timer):match("^%d%.%d$"), "the time left, in seconds, without a unit: " .. U.Shown(env, element.timer))
	local tx = select(4, element.text:GetPoint(1))
	local tw = element.text:GetWidth()
	assert(tx > 0 and near(tx + tw / 2, 376 / 2, 0.6), "the name keeps the bar's centre, from " .. tostring(tx) .. " over " .. tostring(tw))
	assert(near(376 - (tx + tw), tx, 0.6), "with the timer's room kept on both sides")
end
Stop("player")
Write("player.castbarTimer", false)
noErrors("timer")

-- A channel runs on the same thin bar, its name centred under it.
do
	local u = env._units.player
	u.channel = { name = "Drain Life", texture = 136048, start = env._time * 1000, finish = env._time * 1000 + 5000, spellID = 689 }
	env.FireEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-ch", 689)
	W.Tick(env, 0.5)
	assert(element.channel and element.active and element.frame:IsShown() and not inline.frame:IsShown(), "the channel shows on the thin element bar")
	assert(U.Shown(env, element.text) == "DRAIN LIFE", "the channel's name: " .. U.Shown(env, element.text))
	Thin("channel")
	u.channel = nil
	env.FireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-ch", 689)
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
	assert(not element.active and not element.frame:IsShown(), "the channel's end hides the thin bar")
end
noErrors("channel")

-- A secret spell name passes to SetText untouched.
Cast("player", "Frost Shock", true)
assert(env.issecretvalue(W.LastCall(element.text, "SetText")[1]), "the secret spell name reaches SetText")
Thin("secret cast")
Stop("player")
noErrors("secret name")

-- Spell name inside the bar: a 14-unit bar holds the name.
Write("player.castbarInside", true)
Cast("player", "Lightning Bolt")
assert(element.thin and element.mode == "inside" and element.geometry.caption == "inside", "the thin bar takes the name inside")
assert(near(select(2, bar:GetSize()), 14, 0.6) and not bar.lineOn and bar.innerEdge[1]:IsShown(), "inside a 14-unit bar with its edge, not a line")
assert(select(2, element.text:GetPoint(1)) == bar, "the name sits on the bar")
assert(element.text:GetFont() == K.Widgets.LabelFace() and bar.texturePath == flat, "in the label face, on the flat fill")
Stop("player")
Write("player.castbarInside", false)
assert(element.mode == "below", "and back under the bar")
noErrors("inside")

-- The target's thin bar keeps its name inside, on its own element.
U.SetUnit(env, "target", { name = "Wolf", level = 10, health = 50, healthMax = 100, reaction = 2, canAttack = true })
env.SetTarget(true)
env.RunTimers()
local tcb = CastBars.Get("target")[1]
Cast("target", "Howl")
assert(CastBars.ElementLive("target") and tcb.thin and tcb.mode == "inside" and not tcb.medal, "the target's thin bar keeps the name inside, on its element")
assert(tcb.frame:IsShown() and tcb.bar.texturePath == flat and tcb.text:GetFont() == K.Widgets.LabelFace(), "drawn flat in the label face")
assert(not ns.Frames.Get("target").views[1].castbar.frame:IsShown(), "and the target's frame carries no second bar")
Stop("target")
noErrors("target")

-- The target's name under its bar keeps the bar's centre past the caster glyph's slot.
assert(K.Layout.Set("unitframes.castbar.target", "width", 300), "the target cast element can be 300 units wide")
assert(K.Layout.Set("unitframes.castbar.target", "height", 42), "and 42 units tall")
Write("target.castbarInside", false)
Write("target.castbarIcon", false)
Cast("target", "Howl")
do
	assert(tcb.thin and tcb.mode == "below" and tcb.text:GetJustifyH() == "CENTER", "the target's name sits under its bar, centred")
	assert(tcb.slot and tcb.slot > 0, "the caster glyph keeps its slot")
	local tx = select(4, tcb.text:GetPoint(1))
	local tw = W.LastCall(tcb.text, "SetWidth")[1]
	assert(tx > 0 and near(tx + tw / 2, 150, 0.6), "the name keeps the bar's centre, from " .. tostring(tx) .. " over " .. tostring(tw))
end
Stop("target")
-- On an 80-unit element the mirrored room would leave the name none: it gives up the centring and stays clear of the timer.
assert(Settings.Value("target", "castbarTimer") == true, "the target's timer is on by default")
assert(K.Layout.Set("unitframes.castbar.target", "width", 80), "the target cast element can be 80 units wide")
env.RunTimers()
Cast("target", "Howl")
do
	assert(tcb.thin and tcb.mode == "below" and tcb.timer:IsShown() and tcb.slot and tcb.slot > 0, "the narrow target bar keeps its name below, its timer and its glyph slot")
	local tx = select(4, tcb.text:GetPoint(1))
	local tw = W.LastCall(tcb.text, "SetWidth")[1]
	local mw = W.LastCall(tcb.timer, "SetWidth")[1]
	assert(tcb.text:IsShown() and tw > 0, "the name keeps a width, got " .. tostring(tw))
	assert(tx >= 0 and tx + tw <= 80 - mw + 1e-6, "and ends before the timer, from " .. tostring(tx) .. " over " .. tostring(tw) .. " with a " .. tostring(mw) .. "-unit timer")
end
Stop("target")
Write("target.castbarInside", true)
Write("target.castbarIcon", true)
assert(K.Layout.Reset("unitframes.castbar.target"), "the target cast element back at its place and size")
env.RunTimers()
noErrors("target below")

-- Frames never takes the thin route.
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
Cast("player", "Lightning Bolt")
assert(not element.thin and not element.medal and element.mode ~= nil and bar.textureKey == glass and bar.texturePath ~= flat, "Frames draws its own caption bar in the settings' texture")
assert(not tcb.thin and not tcb.medal, "and the target no thin bar")
Stop("player")
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
noErrors("frames")

-- An element too short for the name's row under the bar holds the name inside it.
assert(K.Layout.Reset("unitframes.castbar.player"), "the cast element back at its place and size")
env.RunTimers()
do
	local h = select(2, element.frame:GetSize())
	assert(h - GAP - (Settings.FontSize("player", "cast") + 3) < LINE, "the default element has no room for the line and the row, at " .. tostring(h))
	assert(Settings.Value("player", "castbarInside") == false and element.thin and element.mode == "inside", "so the thin bar holds the name inside, got " .. tostring(element.mode))
	Cast("player", "Lightning Bolt")
	assert(element.text:IsShown() and select(2, element.text:GetPoint(1)) == bar and near(select(2, bar:GetSize()), 14, 0.6), "the name shows on a 14-unit bar")
	local function Face()
		local path, size, flags = element.text:GetFont()
		local sx, sy = element.text:GetShadowOffset()
		return table.concat({ tostring(path), tostring(size), tostring(flags), tostring(sx), tostring(sy), element.text:GetJustifyH() }, " ")
	end
	local flipped = Face()
	assert(element.styledMode == "inside", "the resize that moved the name restyled the bar for it")
	CastBars.Restyle(element)
	assert(Face() == flipped, "as a fresh restyle draws it\n  " .. flipped .. "\n  " .. Face())
	Stop("player")
	assert(K.Layout.Set("unitframes.castbar.player", "height", 42), "a taller element")
	env.RunTimers()
	assert(element.mode == "below" and element.styledMode == "below" and element.text:GetJustifyH() == "CENTER", "puts the name back under the bar, centred")
	assert(K.Layout.Reset("unitframes.castbar.player"), "and back")
	env.RunTimers()
end
noErrors("short element")


-- A resize that moves a running cast's name keeps an uninterruptible cast's tint and a fitted name's size.
Write("player.castbarFit", true)
assert(K.Layout.Set("unitframes.castbar.player", "height", 42), "a 42-unit element")
env.RunTimers()
do
	local full = Settings.FontSize("player", "cast")
	local locked = Settings.Value("player", "castbarLockedColor")
	local ar, ag, ab = K.Theme.Accent()
	assert(not (near(locked.r, ar) and near(locked.g, ag) and near(locked.b, ab)), "the locked colour is not the accent")
	local function Tinted(where)
		local fill = W.LastCall(bar, "SetStatusBarColor")
		assert(fill and near(fill[1], locked.r) and near(fill[2], locked.g) and near(fill[3], locked.b), where .. ": the uninterruptible cast keeps the locked colour")
	end
	local function Fitted(where)
		local size = W.LastCall(element.text, "SetFont")[2]
		assert(type(size) == "number" and size < full, where .. ": the long name stays fitted under " .. tostring(full) .. ", got " .. tostring(size))
	end
	-- The stub measures text only through env._textWidth, and the earlier secret name left the string's aspect secret.
	env._textWidth = function(text, _, size) return #text * size * 0.6 end
	element.text:ClearText()
	cast = cast + 1
	env._units.player.cast = { name = string.rep("Arcane ", 24), texture = 136048, start = env._time * 1000, finish = env._time * 1000 + 2500, spellID = 188196, notInterruptible = true }
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-" .. cast, 188196)
	W.Tick(env, 0.1)
	assert(element.active and element.mode == "below", "the cast runs with its name below")
	Tinted("below")
	Fitted("below")
	assert(K.Layout.Reset("unitframes.castbar.player"), "the short element")
	env.RunTimers()
	assert(element.active and element.mode == "inside" and element.styledMode == "inside", "the resize moved the running cast's name inside")
	Tinted("after the resize")
	Fitted("after the resize")
	Stop("player")
	-- With the spell target beside the name, the name refits to the room the target leaves it.
	Write("player.castbarTarget", true)
	Write("player.castbarTargetPlace", "RIGHT")
	assert(K.Layout.Set("unitframes.castbar.player", "height", 42), "a 42-unit element again")
	env.RunTimers()
	Cast("player", "Chain Lightning Storm")
	assert(element.active and element.mode == "below" and element.targetOn == "RIGHT", "the cast runs with its name below and the spell target beside it")
	assert(K.Layout.Reset("unitframes.castbar.player"), "the short element again")
	env.RunTimers()
	assert(element.mode == "inside" and element.targetOn == "RIGHT", "the resize moved the name inside, the spell target still beside it")
	do
		local room, need = element.text:GetWidth(), element.text:GetUnboundedStringWidth()
		assert(type(room) == "number" and type(need) == "number" and need <= room + 0.5, "the name fits the room the spell target leaves: " .. tostring(need) .. " in " .. tostring(room))
	end
	Stop("player")
	Write("player.castbarTarget", false)
	Write("player.castbarTargetPlace", "")
	env._textWidth = nil
	-- A failed cast held on the bar keeps its red through a resize that moves its name.
	assert(K.Layout.Set("unitframes.castbar.player", "height", 42), "a 42-unit element once more")
	env.RunTimers()
	Cast("player", "Lightning Bolt")
	env._units.player.cast = nil
	env.FireEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
	assert(element.error and not element.active and element.frame:IsShown() and element.mode == "below", "the interrupted cast holds on the bar")
	local hr, hg, hb = Tokens.Color("hostile")
	local function Red(where)
		local fill = W.LastCall(bar, "SetStatusBarColor")
		assert(fill and near(fill[1], hr) and near(fill[2], hg) and near(fill[3], hb), where .. ": the held failure fills in the hostile colour")
	end
	Red("held below")
	assert(K.Layout.Reset("unitframes.castbar.player"), "the short element during the hold")
	CastBars.LayoutElement("player")
	assert(element.mode == "inside" and element.styledMode == "inside" and element.error and element.hold == element.token, "the resize moved the held failure's name inside")
	Red("after the resize")
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end
Write("player.castbarFit", false)
noErrors("resize during a cast")

-- Off again: the slab bar returns to the frame as it was.
Write("player.castbarTexture", statusbars[1].path)
Write("target.castbarTexture", statusbars[1].path)
Write("player.castbarIcon", true)
Write("player.castbarTimer", true)
Write("player.castbarInside", true)
Switch(false)
assert(element.medal and not element.thin and element.mode == nil and not CastBars.ElementLive("player"), "off restores the slab bar on the frame")
Cast("player", "Lightning Bolt")
assert(inline.frame:IsShown() and not element.frame:IsShown(), "the frame's own bar shows the cast again")
Stop("player")
assert(Record(element) == before.element, "the element bar is the slab it was\n  " .. before.element .. "\n  " .. Record(element))
assert(Record(inline) == before.inline, "the frame's bar is the slab it was\n  " .. before.inline .. "\n  " .. Record(inline))
noErrors("off")

-- Birg's 21-unit target cast at 32:9: the layout snaps it to the nearest pixel, 20.8 units, under the 21 that holds the
-- line and the spell's row exactly by less than half a pixel; it is still the line with the spell under it.
do
	local Common = dofile("Tools/render/scenes/_common.lua")
	local previous = rawget(_G, "RENDER_SCREEN")
	rawset(_G, "RENDER_SCREEN", { width = 5120, height = 1440, uiScale = 768 / 1080, size = "auto" })
	local wide, WK, wns = U.New({ setup = function(e) Common.ForceScreen(e) end })
	WK.Options.Write("HudStyle", "style", "medallions")
	WK.Options.Write("UnitFrames", "lineFrames", true)
	WK.Options.Write("UnitFrames", "target.castbarInside", false)
	wide.RunTimers()
	assert(WK.Layout.Set("unitframes.castbar.target", "width", 176) and WK.Layout.Set("unitframes.castbar.target", "height", 21), "Birg's 176 by 21 target cast element")
	wns.CastBars.Apply()
	wide.RunTimers()
	local target = wns.CastBars.Get("target")[1]
	local h = target.layoutH
	local px = WK.Scale.Pixel(1) / WK.Widgets.ScaleFactor(target.holder)
	assert(h and h < 21 and h >= 21 - px / 2 - 1e-6, "at 32:9 the element snaps a hair under 21 units, got " .. tostring(h) .. " with a pixel of " .. tostring(px))
	assert(target.thin and target.mode == "below", "the target's cast is still the line with the spell under it, got " .. tostring(target.mode))
	assert(target.text:IsShown(), "and the spell's row shows under it, though the 2-unit line snaps up to 3 pixels there")
	assert(#wide._errors == 0 and WK.ErrorCount() == 0, "32:9: no error: " .. tostring(wide._errors[1]))
	rawset(_G, "RENDER_SCREEN", previous)
end

print("unitframes line cast ok")
