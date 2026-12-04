-- test-unitframes-line-cast-ink.lua: a thin target cast bar too short for its line (step 31, finding 1; Birg's own place until 2026-12-04, when it grew to 21 units tall, 168 wide, and its name went under a line). On a 176 x 14 target cast element under Thin-line frames the thin bar holds its name inside, over both its gold fill and the dark track, so it is never inked: the name keeps the light emphasis colour and its outline at any fill, where the dark ink a light fill picks for a Medallions slab or a Frames inside bar would vanish over the track. With the timer on, the name gets less room than "Terrifying Screech" needs; Birg's bundle turns the target's timer off (row 69), and then the name gets the bar's width. Off Thin-line frames, the Medallions slab still takes the dark ink over its gold fill, as before.
local U = dofile("Tools/regression/unitframes_env.lua")

local env, K, ns = U.New()
local CastBars, Settings, Tokens, Widgets = ns.CastBars, ns.Settings, K.Tokens, K.Widgets

local NAME_NEEDS = 104

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function near(a, b, eps)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-3)
end

local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

local function Switch(on)
	Write("lineFrames", on)
	CastBars.Apply()
	env.RunTimers()
end

local cast = 0
local function Cast(unit, name)
	cast = cast + 1
	env._units[unit].cast = { name = name, texture = 136048, start = env._time * 1000, finish = env._time * 1000 + 2500, spellID = 188196 }
	env.FireEvent("UNIT_SPELLCAST_START", unit, "Cast-" .. cast, 188196)
	U.W.Tick(env, 0.1)
end

local function Stop(unit)
	env._units[unit].cast = nil
	env.FireEvent("UNIT_SPELLCAST_STOP", unit, "Cast-" .. cast, 188196)
	env.RunTimers()
	U.W.Settle(env)
	env.RunTimers()
end

local function SameColor(text, token, where)
	local r, g, b = text:GetTextColor()
	local tr, tg, tb = Tokens.Color(token)
	assert(near(r, tr) and near(g, tg) and near(b, tb), where .. ": the name is " .. token .. ", got " .. tostring(r) .. ", " .. tostring(g) .. ", " .. tostring(b))
end

local function Flags(text)
	return select(3, text:GetFont()) or ""
end

U.SetUnit(env, "target", { name = "Matriarch", level = 12, health = 80, healthMax = 100, reaction = 2, canAttack = true })
env.SetTarget(true)
env.RunTimers()
noErrors("login")
assert(Widgets.Readability("readableBars"), "Readable text on bars is on by default")
assert(Settings.Value("target", "castbarTimer") == true, "the target's timer is on by default")
local tcb = CastBars.Get("target")[1]

-- Off Thin-line frames the Medallions slab still inks its name dark over the gold fill.
Cast("target", "Terrifying Screech")
assert(tcb.medal and not tcb.thin, "off, the target's cast is the Medallions slab")
local fr, fg, fb = tcb.pr, tcb.pg, tcb.pb
assert(Widgets.InkLuminance(fr, fg, fb) >= 0.19, "the target's gold fill is light enough to pick the dark ink")
SameColor(tcb.text, "slabBottom", "the slab")
assert(Flags(tcb.text) == "", "the slab's dark ink has no outline")
Stop("target")
noErrors("slab")

-- On: a 176 x 14 target cast element holds the name inside a thin bar, light and outlined.
assert(K.Layout.Set("unitframes.castbar.target", "width", 176), "the target cast element can be 176 units wide")
assert(K.Layout.Set("unitframes.castbar.target", "height", 14), "and 14 units tall")
Switch(true)
Cast("target", "Terrifying Screech")
assert(CastBars.ElementLive("target") and tcb.thin and tcb.mode == "inside", "the target's thin bar holds the name inside, got mode " .. tostring(tcb.mode))
fr, fg, fb = tcb.pr, tcb.pg, tcb.pb
assert(Widgets.InkLuminance(fr, fg, fb) >= 0.19, "the thin bar's fill is the same light gold")
SameColor(tcb.text, "textEmphasis", "the thin bar")
assert(Flags(tcb.text):find("OUTLINE", 1, true), "the thin bar's name is outlined, got '" .. Flags(tcb.text) .. "'")
assert(tcb.textW < NAME_NEEDS, "with the timer on the name gets " .. tostring(tcb.textW) .. " units, too few for the long name")
U.W.Tick(env, 1.5)
SameColor(tcb.text, "textEmphasis", "the thin bar further on")
Stop("target")
noErrors("thin")

-- Birg's row 69: the target's timer off gives the name the bar.
Write("target.castbarTimer", false)
Cast("target", "Terrifying Screech")
assert(tcb.thin and tcb.mode == "inside" and not tcb.timer:IsShown(), "the timer is off")
assert(tcb.textW >= NAME_NEEDS, "with the timer off the name gets " .. tostring(tcb.textW) .. " units, room for the long name")
SameColor(tcb.text, "textEmphasis", "the thin bar without its timer")
Stop("target")
noErrors("no timer")

-- Back off: the slab inks dark again.
Write("target.castbarTimer", true)
Switch(false)
assert(K.Layout.Reset("unitframes.castbar.target"), "the target cast element back at its place and size")
env.RunTimers()
Cast("target", "Terrifying Screech")
assert(tcb.medal and not tcb.thin, "off again, the slab")
SameColor(tcb.text, "slabBottom", "the slab again")
Stop("target")
noErrors("off again")

print("test-unitframes-line-cast-ink: ok")
