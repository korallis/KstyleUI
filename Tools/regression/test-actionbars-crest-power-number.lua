-- test-actionbars-crest-power-number.lua: the crest's power number stands clear of the glass's baked key glint (step 32, finding M4 of step 27's pictures). Glass/Orb.png and Glass/Sheen.png carry a short white glint up and left of the middle; centred, the number's first glyph met it. The number now hangs 5 hub units under the hub's centre, so its cap top stays a hub unit or more under the glint's lowest bright row, over the stand-in body and over the orb piece's own glass, at element scales 0.5, 1 and 2.
local R = dofile("Tools/regression/ranged_env.lua")
local G = dofile("Tools/regression/geometry.lua")
local Png = dofile("Tools/regression/png.lua")

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local CAP = 0.7
local CLEAR = 1
local BRIGHT = 100

local function Install(e)
	e._power = { kind = 0, token = "MANA", value = 600, max = 1000 }
	e.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 } }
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

-- Glint(path) -> how far below the quad's top the glint's lowest bright texel ends, as a share of the quad: alpha over
-- BRIGHT inside 0.8 of the radius, so the rim's light is left out. Sheen.png holds only the highlights of the same render
-- as Orb.png (same sphere, same key light, Media/PROVENANCE.md), whose opaque body hides them from an alpha read.
local function Glint(path)
	local alpha, w, h = Png.Alpha(path)
	local lowest
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local dx, dy = (x + 0.5) / w - 0.5, (y + 0.5) / h - 0.5
			if dx * dx + dy * dy < 0.16 and alpha(x, y) > BRIGHT then
				lowest = y
				break
			end
		end
	end
	assert(lowest and lowest < h / 2, path .. " holds its key glint above the middle")
	return (lowest + 1) / h
end

local share = Glint("Media/Textures/Medallions/Glass/Sheen.png")

local env, K, ns = R.New("MAGE", { known = ARCANE, before = function(e) Install(e) end })
K.Options.Write("ActionBars", "crestPower", true)
env.RunTimers()
local st = ns.SlabPower.state
local text, hub = st.text, st.hub
assert(text and text:IsVisible(), "the number shows")

-- Glasses() -> every shown glass body over the hub: the stand-in body's or the orb piece's Glass/Orb.png.
local function Glasses()
	local out = {}
	for _, object in ipairs(G.Tree(hub)) do
		if object.GetTexture and object:IsVisible() then
			local file = object:GetTexture()
			if type(file) == "string" and file:find("Glass\\Orb.png", 1, true) then out[#out + 1] = object end
		end
	end
	return out
end

local function Check(where)
	local point, relativeTo, relativePoint, x, y = text:GetPoint(1)
	assert(point == "CENTER" and relativeTo == hub and relativePoint == "CENTER" and x == 0, where .. ": the number hangs from the hub's centre")
	assert(y < 0, where .. ": the number stands under the hub's centre, got " .. tostring(y))
	local hr = G.ScaledRect(hub, env.UIParent, hub)
	local centre = (hr.bottom + hr.top) / 2
	local _, size = text:GetFont()
	local capTop = centre + y + CAP * size / 2
	local glasses = Glasses()
	assert(#glasses >= 1, where .. ": a glass shows behind the number")
	for _, glass in ipairs(glasses) do
		local g = G.ScaledRect(glass, env.UIParent, hub)
		local glint = g.top - share * (g.top - g.bottom)
		assert(capTop <= glint - CLEAR, string.format("%s: the number's cap top (%.2f hub units over the centre) stays %d under the glint's lowest bright row (%.2f)", where, capTop - centre, CLEAR, glint - centre))
	end
end

Check("over the orb piece's glass")
assert(ns.SlabOrb.Showing(), "the orb piece shows")
K.Options.Write("ActionBars", "crestOrb", false)
env.RunTimers()
assert(st.body:IsVisible(), "the stand-in body shows")
for _, scale in ipairs({ 0.5, 2, 1 }) do
	assert(K.Layout.Set("actionbars.crest", "scale", scale))
	env.RunTimers()
	Check("over the stand-in body at element scale " .. scale)
end
K.Options.Write("ActionBars", "crestOrb", true)
env.RunTimers()
Check("over the orb piece again")
assert(#env._errors == 0, tostring(env._errors[1]))
print("ok actionbars crest power number")
