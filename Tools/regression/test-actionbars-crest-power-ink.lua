-- test-actionbars-crest-power-ink.lua: the crest's power number reads on the orb's black glass (step 31, finding 6). The number is outlined; where the power colour is dark (a linear luminance under 0.19, the line Widgets.InkFor draws, as mana's blue is) the number is mixed halfway to textEmphasis, while the gauge keeps the pure colour; a light colour such as rage's red stays itself on both; a shift back to mana lifts the number again.
local R = dofile("Tools/regression/ranged_env.lua")

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local LIFT_BELOW = 0.19

local function Install(e)
	e._power = { kind = 0, token = "MANA", value = 600, max = 1000 }
	e.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 } }
	e.UnitPowerType = function() return e._power.kind, e._power.token end
	e.UnitPower = function(unit) return unit == "player" and e._power.value or 0 end
	e.UnitPowerMax = function(unit) return unit == "player" and e._power.max or 0 end
	e.UnitPowerPercent = function(_, _, _, curve)
		local p = e._power
		local share = p.max > 0 and p.value / p.max or 0
		return curve and curve.points and curve.points[2][2] * share or share
	end
	e.C_CurveUtil = { CreateCurve = function()
		local curve = { points = {} }
		function curve:AddPoint(x, y) self.points[#self.points + 1] = { x, y } end
		return curve
	end }
	e.AbbreviateLargeNumbers = function(v) return v end
	e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
	e.Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
end

local env, K, ns = R.New("MAGE", { known = ARCANE, before = function(e) Install(e) end })
local Widgets, Tokens = K.Widgets, K.Tokens

local function Near(a, b, what)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-4, what .. ": " .. tostring(a) .. " against " .. tostring(b))
end

local function Same(r, g, b, er, eg, eb, what)
	Near(r, er, what .. " red")
	Near(g, eg, what .. " green")
	Near(b, eb, what .. " blue")
end

K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
local st = ns.SlabPower.state
local text, fill = st.text, st.bar:GetStatusBarTexture()
assert(text and text:IsVisible(), "the number shows")
assert(#env._errors == 0, "no error turning the readout on: " .. tostring(env._errors[1]))

local function Check(token, where)
	local pr, pg, pb = ns.SlabGlyphs.PowerRGB(token)
	local fr, fg, fb = fill:GetVertexColor()
	Same(fr, fg, fb, pr, pg, pb, where .. ": the gauge is the pure power colour")
	local tr, tg, tb = text:GetTextColor()
	local dark = Widgets.InkLuminance(pr, pg, pb) < LIFT_BELOW
	if dark then
		local er, eg, eb = Tokens.Color("textEmphasis")
		Same(tr, tg, tb, (pr + er) / 2, (pg + eg) / 2, (pb + eb) / 2, where .. ": the dark colour's number is lifted halfway to the emphasis ink")
		assert(Widgets.InkLuminance(tr, tg, tb) >= 0.3, where .. ": the lifted number reads on the black glass, luminance " .. tostring(Widgets.InkLuminance(tr, tg, tb)))
	else
		Same(tr, tg, tb, pr, pg, pb, where .. ": a light colour's number is the power colour")
	end
	local flags = select(3, text:GetFont()) or ""
	assert(flags:find("OUTLINE", 1, true), where .. ": the number is outlined, got '" .. flags .. "'")
	return dark
end

assert(Check("MANA", "mana") == true, "mana's blue is a dark colour")
env._power.kind, env._power.token, env._power.value, env._power.max = 1, "RAGE", 35, 100
env.FireEvent("UNIT_DISPLAYPOWER", "player")
env.RunTimers()
assert(Check("RAGE", "rage") == false, "rage's red is a light colour")
env._power.kind, env._power.token, env._power.value, env._power.max = 0, "MANA", 600, 1000
env.FireEvent("UNIT_DISPLAYPOWER", "player")
env.RunTimers()
Check("MANA", "back to mana")
-- A resize (the font set again) keeps the outline.
ns.SlabPower.Size()
Check("MANA", "after a resize")
assert(#env._errors == 0, "no error: " .. tostring(env._errors[1]))

print("test-actionbars-crest-power-ink: ok")
