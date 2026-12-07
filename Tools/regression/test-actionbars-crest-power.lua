-- test-actionbars-crest-power.lua: the crest's power readout (ActionBars.crestPower, KstyleUI_ActionBars/SlabPower.lua).
-- The Birg layout's design (crest plan, section 5) puts the player's power in the crest: a number in the middle and a thin
-- gauge on the bezel's dark band, a status bar in the engine's Radial render mode over the crestGauge ring, its 80 degree
-- gap at the foot. It defaults off, so every existing layout builds, loads and listens to nothing for it. On, UnitPower
-- goes raw to SetValue and SetText and UnitPowerPercent to SetFormattedText, so a secret value passes unchanged and Lua
-- never compares it; the range is set only off the frequent event; a frequent event for another power is ignored; a
-- missing or secret UnitPowerType keeps the last plain pair. It listens only while the crest is visible: across the crest
-- shown and hidden, Frames, bar 2 off, its own rule in and out of combat and a Free crest's element. While no orb piece shows, a
-- stand-in glass body fills the opening, also while the medals are locked in combat. Without the Radial render mode the
-- gauge falls back to the texture's own radial percent, and without curves or any gap setter to the number alone (also
-- under a saved Line choice), with no error. The
-- number keeps the text floor at an element scale of 0.5 and 2, and twenty events a second allocate nothing, with
-- secret power or with a plain value under 1,000 (the client formats it; from 1,000 the abbreviator builds the text).
local R = dofile("Tools/regression/ranged_env.lua")
local Clean = R.Clean

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local OWNER = "ActionBars.SlabPower"
local EVENTS = { "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }

local function Install(e, opts)
	e._power = { kind = 0, token = "MANA", value = 600, max = 1000 }
	e.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 } }
	e.UnitPowerType = function(unit)
		local p = e._power
		assert(unit == "player", "the readout asks the player's power type")
		if p.none then return end
		if p.secretKind then return e.Secret(p.kind), e.Secret(p.token) end
		return p.kind, p.token
	end
	e._kinds = {}
	local function Value(unit, kind, field)
		local p = e._power
		if debug.getinfo(3, "S").source:find("SlabPower.lua", 1, true) then e._kinds[#e._kinds + 1] = kind == nil and "nil" or kind end
		local v = unit == "player" and p[field] or 0
		return p.secret and e.Secret(v) or v
	end
	e.UnitPower = function(unit, kind) return Value(unit, kind, "value") end
	e.UnitPowerMax = function(unit, kind) return Value(unit, kind, "max") end
	e.UnitPowerPercent = function(unit, kind, unmodified, curve)
		assert(unmodified == false, "the readout asks the modified percent")
		local p = e._power
		local share = p.max > 0 and p.value / p.max or 0
		local v = curve and curve.points and curve.points[2][2] * share or share
		return p.secret and e.Secret(v) or v
	end
	e.C_CurveUtil = not opts.noCurve and { CreateCurve = function()
		local curve = { points = {} }
		function curve:AddPoint(x, y) self.points[#self.points + 1] = { x, y } end
		return curve
	end } or nil
	e.AbbreviateLargeNumbers = function(v) return v end
	if not opts.noRadial then
		e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
	end
	e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
end

local function New(opts)
	opts = opts or {}
	local env, K, ns = R.New("MAGE", { known = opts.known or ARCANE, saved = opts.saved, before = function(e, core, abns)
		Install(e, opts)
		e._handlers = {}
		local register = core.Events.RegisterUnit
		core.Events.RegisterUnit = function(owner, event, fn, ...)
			if owner == OWNER then e._handlers[event] = fn end
			return register(owner, event, fn, ...)
		end
		if opts.before then opts.before(e, core, abns) end
	end })
	return env, K, ns
end

local function Listening(env)
	local owned = env._owned[OWNER]
	local n = 0
	for _, event in ipairs(EVENTS) do
		if owned and owned[event] then n = n + 1 end
	end
	assert(n == 0 or n == #EVENTS, "the readout registers all three power events or none, got " .. n)
	return n == #EVENTS
end

local function Gauge(K)
	local path = tostring((K.Tokens.Texture("crestGauge")))
	local found = 0
	local function Walk(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			if tostring((region._state.Texture or {})[1]) == path then found = found + 1 end
		end
		for _, child in ipairs({ frame:GetChildren() }) do Walk(child) end
	end
	Walk(K.Scale.Root())
	return found
end

local function Near(a, b, what)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-4, what .. ": " .. tostring(a) .. " against " .. tostring(b))
end

local function Same(r, g, b, er, eg, eb, what)
	Near(r, er, what .. " red")
	Near(g, eg, what .. " green")
	Near(b, eb, what .. " blue")
end

local function Rows(K)
	local rows = {}
	for _, row in ipairs(K.Options.Get("Crest")) do
		if row.key then rows[row.key] = row end
	end
	return rows
end

local function Shows(row)
	return row ~= nil and (row.showWhen == nil or row.showWhen() == true)
end

local function Value(region) return (region._state.Value or {})[1] end
local function Range(region) return (region._state.MinMaxValues or {})[2] end
local function Formatted(text) return text._lastText end
-- The number as the player reads it: a plain value under 1,000 goes to SetFormattedText("%d") so the client formats
-- it and no Lua string is built; anything else is the abbreviator's text, given to SetText.
local function Text(text)
	local last = text._lastText
	if last and rawequal(last[1], "%d") then return string.format("%d", last[2]) end
	return last and last[1]
end
local function Layer(region) return (region._state.DrawLayer or {})[1] end

-- Off by default: no piece built, no gauge art loaded, no event held; its rule is Never and its two dropdowns are hidden.
local env, K, ns = New()
assert(ns.SlabPower and ns.defaults.crestPower == false, "the crest has a power readout, off by default")
local Power, Slab = ns.SlabPower, ns.Slab
local st = Power.state
assert(ns.defaults.crestPower == false and K.Store.Module("ActionBars").crestPower == false, "the power readout defaults off")
assert(K.Store.Module("Crest").show.crestPower == "never", "its rule defaults to Never")
assert(K.Store.Module("Crest").powerShows == "both" and K.Store.Module("Crest").powerNumber == "auto", "the readout's choices default to Number and line, Automatic")
assert(Slab.hub and Slab.hub:IsShown(), "the crest shows")
assert(st.hub == nil and st.bar == nil and st.text == nil, "off, the readout builds nothing")
assert(Gauge(K) == 0, "off, the gauge art is never loaded")
assert(not Listening(env), "off, the readout listens to nothing")
local rows = Rows(K)
assert(rows["show.crestPower"] and rows["show.crestPower"].label == K.L["Power readout on the crest"], "the Crest page carries the readout's rule")
assert(Shows(rows["show.crestPower"]), "under Medallions its rule shows")
assert(not Shows(rows.powerShows) and not Shows(rows.powerNumber), "off, its two choices are hidden")

-- On: a radial gauge on the ring, the mana number as a percentage over the orb, all three events held.
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
assert(K.Store.Module("Crest").show.crestPower == "always", "the switch on reads as the Always rule")
rows = Rows(K)
assert(Shows(rows.powerShows) and Shows(rows.powerNumber), "on, both choices show")
local hub, bar, text = Slab.hub, st.bar, st.text
assert(bar and bar:IsVisible() and text:IsVisible(), "the gauge and the number show")
assert(bar:GetParent() == hub and bar:GetObjectType() == "StatusBar", "the gauge is a status bar on the hub")
assert(bar:GetFrameLevel() == hub:GetFrameLevel() + 1 and bar:GetFrameLevel() < hub.top:GetFrameLevel(), "the gauge sits under the crest's pieces")
assert(text:GetParent() == hub.badge, "the number sits on the badge layer, over the orb")
assert((bar._state.RenderMode or {})[1] == 1, "the gauge uses the Radial render mode")
local fill = bar:GetStatusBarTexture()
assert(st.fill == fill and st.radial == true, "the status bar's own texture is the fill")
Near(fill._state.RadialProgressBarStartOffset[1], 40 / 360, "the fill starts 40 degrees past the foot")
Near(fill._state.RadialProgressBarEndOffset[1], 40 / 360, "the fill ends 40 degrees before the foot")
assert(fill._state.RadialProgressBarReverse[1] == false, "the fill runs clockwise")
assert(tostring(fill:GetTexture()) == tostring((K.Tokens.Texture("crestGauge"))) and Gauge(K) == 2, "the fill and its track draw the gauge art")
Near(bar:GetWidth() / hub:GetWidth(), 148 / 150, "the gauge's quad is 148 hub units")
assert(math.abs(select(1, bar:GetCenter()) - select(1, hub:GetCenter())) < 0.01 and math.abs(select(2, bar:GetCenter()) - select(2, hub:GetCenter())) < 0.01, "the gauge is centred on the hub")
do
	local r, g, b = st.track:GetVertexColor()
	local lr, lg, lb = K.Tokens.Color("medSocketLip")
	Same(r, g, b, lr, lg, lb, "the track is the socket lip")
end
assert(Layer(st.track) == "BACKGROUND" and Layer(fill) == "ARTWORK", "the track draws under the fill, got " .. tostring(Layer(st.track)) .. " and " .. tostring(Layer(fill)))
local mr, mg, mb = ns.SlabGlyphs.PowerRGB("MANA")
local fr, fg, fb, fa = fill:GetVertexColor()
Same(fr, fg, fb, mr, mg, mb, "the fill is the power colour")
assert(fa == 1, "the fill's colour and alpha are written together")
local tr, tg, tb, ta = text:GetTextColor()
local er, eg, eb = K.Tokens.Color("textEmphasis")
Same(tr, tg, tb, (mr + er) / 2, (mg + eg) / 2, (mb + eb) / 2, "the number is the dark mana colour lifted halfway to the emphasis ink")
assert(ta == 1, "the number's colour and alpha are written together")
assert(Range(bar) == 1000 and Value(bar) == 600, "the gauge reads 600 of 1000")
local shown = Formatted(text)
assert(shown and shown[1] == "%.0f" and shown[2] == 60, "Automatic shows mana as a whole percentage, got " .. tostring(shown and shown[2]))
assert(Listening(env), "on, the readout listens to the player's power")
assert(ns.SlabOrb.Showing() and not st.body:IsShown(), "with the orb shown, the stand-in body stays hidden")
local path, height = text:GetFont()
assert(path == (K.Tokens.Font("number")), "the number uses the tabular number face")
assert(height * K.Widgets.ScaleFactor(hub.badge) >= K.Scale.TextFloor() * K.Scale.Pixel(1) - 1e-6, "the number keeps the text floor")

-- Value and Percentage: the value goes raw to the abbreviator; Percentage shows a rage user's percent too.
K.Options.Write("Crest", "powerNumber", "value")
env.RunTimers()
assert(Text(text) == "600" and Formatted(text)[1] == "%d", "Value shows the power, formatted by the client, got " .. tostring(Text(text)))
env._power.value = 1240
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Text(text) == "1.2K" and Formatted(text).n == 1, "from 1,000 Value shows the abbreviated power, got " .. tostring(Text(text)))
env._power.value = 600
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Text(text) == "600", "back under 1,000 Value shows the whole power")
K.Options.Write("Crest", "powerNumber", "percent")
env.RunTimers()
shown = Formatted(text)
assert(shown[1] == "%.0f" and shown[2] == 60, "Percentage shows the percent")
K.Options.Write("Crest", "powerNumber", "auto")
env.RunTimers()

-- Events: a frequent event for another power is ignored; the range is set only off the frequent event.
env._power.value = 700
env.FireEvent("UNIT_POWER_FREQUENT", "player", "RAGE")
assert(Value(bar) == 600, "a frequent event for another power is ignored")
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Value(bar) == 700 and Formatted(text)[2] == 70, "a frequent mana event feeds the gauge and the number")
assert((bar._state.Value or {})[2] == 1, "at Full the gauge eases to the value")
env._power.max = 2000
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Range(bar) == 1000, "the frequent event leaves the range")
env.FireEvent("UNIT_MAXPOWER", "player", "MANA")
assert(Range(bar) == 2000 and Value(bar) == 700, "UNIT_MAXPOWER sets the range")
env._power.max = 1000
env.FireEvent("UNIT_MAXPOWER", "player", "MANA")
assert(#env._kinds > 0, "the readout's reads were seen")
for _, kind in ipairs(env._kinds) do assert(kind == 0, "every read names the player's power type, got " .. tostring(kind)) end
env._power.value = 650
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Value(bar) == 650 and (bar._state.Value or {})[2] == 1, "at Full the gauge is easing")
K.Motion.SetLevel("off")
env.RunTimers()
assert(Value(bar) == 650 and (bar._state.Value or {})[2] == 0, "motion switched Off mid-ease snaps the gauge with no power event")
env._power.value = 700
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert((bar._state.Value or {})[2] == 0, "with motion off the gauge snaps")
K.Motion.SetLevel("full")
env.RunTimers()

-- A shift to rage: the colour follows, Automatic shows the value.
env._power.kind, env._power.token, env._power.value, env._power.max = 1, "RAGE", 35, 100
env.FireEvent("UNIT_DISPLAYPOWER", "player")
local rr, rg, rb = ns.SlabGlyphs.PowerRGB("RAGE")
fr, fg, fb = fill:GetVertexColor()
Same(fr, fg, fb, rr, rg, rb, "after a shift the fill is rage's colour")
assert(Text(text) == "35" and Range(bar) == 100 and Value(bar) == 35, "after a shift Automatic shows rage as a value")
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Value(bar) == 35, "after a shift a mana event is ignored")

-- UnitPowerType returning nothing, then secret: the last plain pair stays.
env._power.none = true
env.FireEvent("UNIT_DISPLAYPOWER", "player")
assert(st.kind == 1 and st.token == "RAGE", "UnitPowerType returning nothing keeps the last pair")
env._power.none, env._power.secretKind = nil, true
env.FireEvent("UNIT_DISPLAYPOWER", "player")
assert(st.kind == 1 and st.token == "RAGE", "a secret power type keeps the last pair")
env._power.secretKind = nil
env._power.kind, env._power.token, env._power.value, env._power.max = 0, "MANA", 600, 1000
env.FireEvent("UNIT_DISPLAYPOWER", "player")

-- Secret power: the secrets go to SetValue, SetMinMaxValues, SetText and SetFormattedText unchanged, and nothing errors.
local IsSecret = K.Widgets.IsSecret
env._power.secret = true
env.SetCombat(true)
env.FireEvent("UNIT_MAXPOWER", "player", "MANA")
env.FireEvent("UNIT_POWER_FREQUENT", env.Secret("player"), env.Secret("MANA"))
assert(env.Reveal(Value(bar)) == 600, "the gauge holds the secret 600 the range event fed")
-- A secret token cannot be compared: in the stub a secret against a string is plain false and raises nothing, so the
-- guard is proven by what it does: the event is fed, where a bare token ~= state.token would drop it as another power.
env._power.value = 650
env.FireEvent("UNIT_POWER_FREQUENT", "player", env.Secret("MANA"))
assert(IsSecret(Value(bar)) and IsSecret(Range(bar)), "a secret value and range reach the gauge")
assert(env.Reveal(Value(bar)) == 650, "a frequent event with a secret power token is fed, not ignored, got " .. tostring(env.Reveal(Value(bar))))
assert(IsSecret(Formatted(text)[2]), "a secret percent reaches SetFormattedText")
Near(env.Reveal(Formatted(text)[2]), 65, "the secret percent the frequent event fed")
env._power.value = 600
K.Options.Write("Crest", "powerNumber", "value")
env.RunTimers()
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(IsSecret(Text(text)), "a secret value reaches SetText through the abbreviator")
K.Options.Write("Crest", "powerNumber", "auto")
env.SetCombat(false)
env._power.secret = false
env.RunTimers()
Clean(env, K)

-- What it draws: Number and line, Number only, Line only (the number's choice hides with the number).
K.Options.Write("Crest", "powerShows", "line")
env.RunTimers()
assert(bar:IsVisible() and not text:IsShown(), "Line shows the gauge only")
assert(not Shows(Rows(K).powerNumber), "with Line only, Power number hides")
K.Options.Write("Crest", "powerShows", "number")
env.RunTimers()
assert(not bar:IsShown() and text:IsVisible(), "Number shows the number only")
assert(Shows(Rows(K).powerNumber), "with Number, Power number shows")
K.Options.Write("Crest", "powerShows", "both")
env.RunTimers()
assert(bar:IsVisible() and text:IsVisible(), "Number and line shows both")

-- Listeners follow the crest: Show the crest off and back, Frames and back, a Free crest's element hidden and shown.
K.Options.Write("Crest", "look", "off")
env.RunTimers()
assert(not Listening(env) and not bar:IsShown() and not text:IsShown(), "with the crest off the readout hides and stops listening")
K.Options.Write("Crest", "look", "minimal")
env.RunTimers()
assert(Listening(env) and bar:IsVisible() and text:IsVisible(), "with the crest back the readout shows and listens")
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(not Listening(env) and not bar:IsShown() and not text:IsShown(), "under Frames the readout hides and stops listening")
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
assert(Listening(env) and bar:IsVisible(), "back under Medallions the readout shows and listens")
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
assert(Listening(env) and bar:IsVisible(), "on a Free crest the readout shows and listens")
K.Layout.Set("actionbars.crest", "shown", "never")
env.RunTimers()
assert(not Listening(env) and not bar:IsVisible(), "on a hidden Free crest the readout stops listening")
K.Options.Write("Crest", "powerNumber", "value")
env.RunTimers()
assert(not Listening(env), "a choice changed on a hidden Free crest does not start listening")
K.Options.Write("Crest", "powerNumber", "auto")
env.RunTimers()
env._power.value = 300
K.Layout.Set("actionbars.crest", "shown", "always")
env.RunTimers()
assert(Listening(env) and bar:IsVisible() and Value(bar) == 300, "shown again, it listens and reads the power it missed")
assert((bar._state.Value or {})[2] == 0, "shown again with no event, the gauge snaps to the power rather than easing from a stale value")
K.Layout.Set("actionbars.crest", "shown", "combat")
env.RunTimers()
assert(not Listening(env), "out of combat on an In combat element it does not listen")
env.SetCombat(true)
env.RunTimers()
assert(Listening(env) and bar:IsVisible(), "shown by combat it listens")
env.SetCombat(false)
env.RunTimers()
K.Layout.Set("actionbars.crest", "shown", "always")
env.RunTimers()

-- Element scale 0.5 and 2: the gauge keeps its share of the hub and the number keeps the text floor. The secret power fed
-- above veils the gauge's own geometry, as the client does, while the hub's stays plain.
assert(bar:IsAnchoringSecret() and not hub:IsAnchoringSecret(), "a secret value veils the gauge's geometry and not the hub's")
for _, scale in ipairs({ 0.5, 2, 1 }) do
	assert(K.Layout.Set("actionbars.crest", "scale", scale))
	env.RunTimers()
	env.SecretAnchoring(false)
	Near(bar:GetWidth() / hub:GetWidth(), 148 / 150, "at element scale " .. scale .. " the gauge's quad")
	env.SecretAnchoring(true)
	local _, h = text:GetFont()
	assert(h * K.Widgets.ScaleFactor(hub.badge) >= K.Scale.TextFloor() * K.Scale.Pixel(1) - 1e-6, "at element scale " .. scale .. " the number keeps the text floor")
end
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()

-- Its own rule: In combat shows and listens in combat only; the switch written in combat applies at once.
K.Options.Write("Crest", "show.crestPower", "combat")
env.RunTimers()
assert(not Listening(env) and not bar:IsShown() and not text:IsShown(), "In combat, out of combat: hidden and silent")
env.SetCombat(true)
env.RunTimers()
assert(Listening(env) and bar:IsVisible() and text:IsVisible(), "In combat, in combat: shown and listening")
assert(#env._blocked == 0, "the readout shown in combat makes no protected call")
env.SetCombat(false)
env.RunTimers()
assert(not Listening(env) and not bar:IsShown(), "In combat, after combat: hidden and silent again")
K.Options.Write("Crest", "show.crestPower", "never")
env.RunTimers()
assert(K.Store.Module("ActionBars").crestPower == false and not Listening(env) and not bar:IsShown(), "Never switches the readout off")
env.SetCombat(true)
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
assert(Listening(env) and bar:IsVisible(), "switched on in combat, the readout shows at once")
assert(#env._blocked == 0, "switching it on in combat makes no protected call")
env.SetCombat(false)
env.RunTimers()

-- Light (Slab.Refresh) lays the crest again: the readout stays listening; a crest the totems pin stays as drawn.
Slab.Refresh()
env.RunTimers()
assert(Listening(env) and bar:IsVisible(), "a refresh keeps the readout")

-- The orb switched off: the stand-in body fills the opening; switched off in combat, it waits for the orb to go.
K.Options.Write("ActionBars", "crestOrb", false)
env.RunTimers()
assert(not ns.SlabOrb.Showing() and st.body:IsVisible(), "with the orb off the stand-in body shows")
K.Options.Write("ActionBars", "crestOrb", true)
env.RunTimers()
assert(ns.SlabOrb.Showing() and not st.body:IsShown(), "with the orb back the body hides")
env.SetCombat(true)
K.Options.Write("ActionBars", "crestOrb", false)
env.RunTimers()
assert(ns.SlabOrb.Showing() == not st.body:IsShown(), "in combat the body follows the orb piece as it stands")
env.SetCombat(false)
env.RunTimers()
assert(not ns.SlabOrb.Showing() and st.body:IsVisible(), "after combat the orb is gone and the body shows")
K.Options.Write("ActionBars", "crestOrb", true)
env.RunTimers()

-- Twenty events a second allocate nothing: the handler runs with secret power and the widget calls recorded in place.
do
	local feed = env._handlers.UNIT_POWER_FREQUENT
	assert(feed, "the readout's frequent handler was captured")
	env._power.secret = true
	local secrets = { value = env.Secret(600), max = env.Secret(1000), percent = env.Secret(60) }
	env.UnitPower = function() return secrets.value end
	env.UnitPowerMax = function() return secrets.max end
	env.UnitPowerPercent = function() return secrets.percent end
	for _, target in ipairs({ bar, text }) do
		for _, method in ipairs({ "SetValue", "SetMinMaxValues", "SetText", "SetFormattedText" }) do
			rawset(target, method, function(self, a, b) self._a, self._b = a, b end)
		end
	end
	local token = "MANA"
	feed("UNIT_POWER_FREQUENT", "player", token)
	collectgarbage("collect")
	collectgarbage("stop")
	local before = collectgarbage("count")
	for _ = 1, 200 do feed("UNIT_POWER_FREQUENT", "player", token) end
	local grown = collectgarbage("count") - before
	collectgarbage("restart")
	assert(grown == 0, string.format("two hundred frequent events allocate nothing, grew %.3f KB", grown))
	assert(bar._a == secrets.value and text._b == secrets.percent, "the measured events fed the gauge and the number")
	-- Plain power under 1,000 in Value: each event a new value, formatted by the client, so no string is built.
	K.Options.Write("Crest", "powerNumber", "value")
	env.RunTimers()
	local plain = 300
	env.UnitPower = function() plain = plain + 1; return plain end
	feed("UNIT_POWER_FREQUENT", "player", token)
	collectgarbage("collect")
	collectgarbage("stop")
	before = collectgarbage("count")
	for _ = 1, 200 do feed("UNIT_POWER_FREQUENT", "player", token) end
	grown = collectgarbage("count") - before
	collectgarbage("restart")
	assert(grown == 0, string.format("two hundred plain values in Value allocate nothing, grew %.3f KB", grown))
	-- Each event reads the power once for the gauge and once for the number, so the counter moves twice.
	assert(bar._a == 701 and text._a == "%d" and text._b == 702, "the measured plain events fed the gauge and the number")
	K.Options.Write("Crest", "powerNumber", "auto")
	env.RunTimers()
end
Clean(env, K)

-- A character with no great cooldown: the stand-in body shows from the start, the same in combat, and nothing errors.
env, K, ns = New({ known = { 168 } })
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
st = ns.SlabPower.state
assert(not ns.SlabOrb.Showing(), "Frost Armor alone shows no orb")
assert(st.body:IsVisible(), "with no orb the stand-in body fills the opening")
local textures = {}
for _, region in ipairs({ st.body:GetRegions() }) do textures[#textures + 1] = region end
assert(#textures == 3, "the body is a dark well, the glass and its sheen")
Near(textures[1]:GetWidth() / ns.Slab.hub:GetWidth(), 120 / 150, "the well is 120 hub units")
Near(textures[2]:GetWidth() / ns.Slab.hub:GetWidth(), 119 / 150, "the glass is 119 hub units")
assert(select(1, textures[1]:GetVertexColor()) == 0 and (textures[3]._state.BlendMode or {})[1] == "ADD", "the well is black and the sheen adds light")
env.SetCombat(true)
env.RunTimers()
assert(st.body:IsVisible(), "the body stays while the medals are locked")
env.SetCombat(false)
env.RunTimers()
Clean(env, K)

-- No Radial render mode: the gauge falls back to the texture's own radial percent of a 0 to 1 curve.
env, K, ns = New({ noRadial = true })
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
st = ns.SlabPower.state
assert(st.radial ~= true and st.fill ~= nil and st.fill ~= st.bar:GetStatusBarTexture(), "without Radial the gauge draws its own fill texture")
assert(st.bar:GetStatusBarTexture():GetAlpha() == 0, "the unused status bar texture is clear")
assert(Layer(st.track) == "BACKGROUND" and Layer(st.fill) == "ARTWORK", "in the fallback the track draws under the fill")
Near(st.fill._state.RadialProgressBarStartOffset[1], 40 / 360, "the fallback keeps the gap")
Near(st.fill._state.RadialProgressBarPercent[1], 0.6, "the fallback fills to the power's share")
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
Clean(env, K)

-- No Radial render mode and no curves: the number alone, as a value, and nothing errors.
env, K, ns = New({ noRadial = true, noCurve = true })
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
st = ns.SlabPower.state
assert(st.fill == nil and not st.bar:IsShown() and st.text:IsVisible(), "without Radial or curves the readout draws its number only")
assert(Text(st.text) == "600", "without curves mana shows as a value")
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
K.Options.Write("Crest", "powerShows", "line")
env.RunTimers()
assert(K.Store.Module("Crest").powerShows == "line", "the saved Line choice is kept")
assert(not st.bar:IsShown() and st.text:IsVisible() and Text(st.text) == "600", "with no gauge to draw, Line still shows the number")
env._power.value = 450
env.FireEvent("UNIT_POWER_FREQUENT", "player", "MANA")
assert(Text(st.text) == "450", "with no gauge, Line keeps the number current")
Clean(env, K)

-- Radial percent and a start offset but no end offset: the fallback checks every setter the gap needs, draws the number
-- only and never calls the missing one.
env, K, ns = New({ noRadial = true, before = function(e)
	local create = e.CreateFrame
	e.CreateFrame = function(kind, ...)
		local frame = create(kind, ...)
		if kind == "StatusBar" then
			local make = frame.CreateTexture
			rawset(frame, "CreateTexture", function(self, ...)
				local t = make(self, ...)
				rawset(t, "SetRadialProgressBarEndOffset", false)
				return t
			end)
		end
		return frame
	end
end })
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
st = ns.SlabPower.state
assert(st.bar ~= nil and st.fill == nil and not st.bar:IsShown(), "without the end offset setter the gauge is skipped")
assert(st.text:IsVisible() and Formatted(st.text)[1] == "%.0f" and Formatted(st.text)[2] == 60, "without the end offset setter the number still shows")
Clean(env, K)

-- No power type at all from the start: the readout reads the default power, in a neutral colour.
env, K, ns = New({ before = function(e) e._power.none = true end })
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
st = ns.SlabPower.state
assert(st.kind == nil and st.token == nil and st.text:IsVisible(), "with no power type the readout still shows")
assert(Text(st.text) == "600", "with no power type the number shows the value")
do
	local r, g, b = st.fill:GetVertexColor()
	local lr, lg, lb = K.Tokens.Color("medSocketLip")
	Same(r, g, b, lr, lg, lb, "with no power type the fill is neutral")
end
env.FireEvent("UNIT_POWER_FREQUENT", "player", "RAGE")
Clean(env, K)

-- Saved on, from a fresh load: built and listening at login; switched off, it hides and stops listening.
env, K, ns = New({ saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { crestPower = true } } } } })
st = ns.SlabPower.state
assert(st.bar and st.bar:IsVisible() and Listening(env), "saved on, the readout shows and listens from login")
K.Options.Write("ActionBars", "crestPower", false)
env.RunTimers()
assert(not st.bar:IsShown() and not st.text:IsShown() and not Listening(env), "switched off, it hides and stops listening")
K.Options.Write("ActionBars", "enabled", false)
env.RunTimers()
assert(not Listening(env), "with Action Bars off it holds nothing")
Clean(env, K)

-- Bar 2 off: the crest still shows, but the two-bar slab refresh returns early, so the switch itself must reach the
-- readout, both ways.
env, K, ns = New({ saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { bar2 = { enabled = false } } } } } })
st = ns.SlabPower.state
assert(ns.bars.bar2 == nil and ns.Slab.hub and ns.Slab.hub:IsVisible(), "with bar 2 off the crest shows")
K.Options.Write("Crest", "show.crestPower", "always")
env.RunTimers()
assert(st.bar and st.bar:IsVisible() and st.text:IsVisible() and Listening(env), "with bar 2 off, Always builds the readout and listens")
K.Options.Write("Crest", "show.crestPower", "never")
env.RunTimers()
assert(not st.bar:IsShown() and not st.text:IsShown() and not Listening(env), "with bar 2 off, Never hides the readout and stops listening")
Clean(env, K)

-- Under Frames its rule stays hidden, as for every piece only the crest draws.
env, K = New({ before = function(_, core) core.Options.Write("HudStyle", "style", "frames") end })
assert(not Shows(Rows(K)["show.crestPower"]), "under Frames the readout's rule stays hidden")
Clean(env, K)

print("test-actionbars-crest-power: ok")
