-- test-unitframes-focus-line-cast.lua: under Thin-line frames on Medallions, the focus slab's attached cast takes the thin-line frames' cast form. In the default 16-unit strip there is no room for the line and the spell under it, so it is the 14-unit bar with the name inside; in Birg's 21-unit strip (its bundle sets the focus cast bar's height to 21 and its focus place grows 5 units, so the slab keeps its size) it is the 2-unit line with the spell under it, and a cast shows there. Off, the Medallions slab cast comes back as it was.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local env, K, ns = U.New()
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
local focus = ns.Frames.Get("focus")
local cb = focus.views[1].castbar

local function Settle()
	ns.CastBars.Apply()
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

local function near(a, b, eps)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6)
end

assert(cb.medal and not cb.thin, "off, the focus cast is the Medallions slab cast")
local slotH = select(2, focus.holder:GetSize())
local _, _, _, _, castY = cb.frame:GetPoint(1)

K.Options.Write("UnitFrames", "lineFrames", true)
Settle()
assert(cb.thin and not cb.medal and cb.mode == "inside", "in the 16-unit strip the thin form holds the name inside its bar, got " .. tostring(cb.mode))
assert(select(2, cb.bar:GetSize()) <= 14 + 0.6, "a 14-unit bar")

-- Birg's strip: the place grows 5 units and the cast bar is 21 units tall.
K.Layout.Set("unitframes.focus", "height", slotH + 5)
K.Options.Write("UnitFrames", "focus.castbarHeight", 21)
Settle()
assert(cb.thin and cb.mode == "below", "in a 21-unit strip the focus cast is a line with the spell under it, got " .. tostring(cb.mode))
local px = K.Widgets.Border(cb.bar)
local h = select(2, cb.bar:GetSize())
assert(h >= px - 1e-6 and h <= K.Widgets.LINE_BAR + px + 1e-6 and cb.bar.lineOn, "a 2-unit line, got " .. tostring(h))
local _, _, _, _, y = cb.frame:GetPoint(1)
assert(near(y, castY, 0.6), "the slab keeps its height: the strip starts where it did, got " .. tostring(y) .. " for " .. tostring(castY))
assert(near(select(2, cb.frame:GetSize()), 21, 0.6), "and runs 21 units, got " .. tostring(select(2, cb.frame:GetSize())))

env._units.focus = env._units.focus or {}
env._units.focus.cast = { name = "Frostbolt", texture = 135846, start = env._time * 1000, finish = env._time * 1000 + 2500, spellID = 116 }
env.FireEvent("UNIT_SPELLCAST_START", "focus", "Cast-focus", 116)
W.Tick(env, 0.1)
assert(#env._errors == 0 and K.ErrorCount() == 0, "the cast raised no error: " .. tostring(env._errors[1]))
assert(cb.frame:IsShown() and cb.active, "the focus cast shows")
assert(cb.text:GetText() ~= nil and cb.text:GetTop() <= cb.bar:GetBottom() + 1e-6, "the spell stands under the line")

env._units.focus.cast = nil
env.FireEvent("UNIT_SPELLCAST_STOP", "focus", "Cast-focus", 116)
env.RunTimers()

-- Off: the slab cast comes back.
K.Options.Write("UnitFrames", "lineFrames", false)
Settle()
assert(cb.medal and not cb.thin and not cb.bar.lineOn, "off, the Medallions slab cast is back")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("ok unitframes focus line cast: the focus cast is a line in Birg's strip, and back")
