-- test-actionbars-crest-power-number.lua: the crest's power number stands clear of the glass's baked key glint (step 32, finding M4 of step 27's pictures). Glass/Orb.png and Glass/Sheen.png carry a short white glint up and left of the middle; centred, the number's first glyph met it. The number hangs 5 hub units under the hub's centre, or further where the text floor grows its font at a small crest scale, so its cap top stays a hub unit or more under the glint's lowest bright row, over the stand-in body and over the orb piece's own glass: in a role layout's slab at element scales 0.5, 1 and 2, which leave the hub's scale alone, and on Birg's Free crest at 1920x1080 at element scales 0.5, 1 and 2, which reach the hub, where at 0.5 the text floor raises the number over its own size (Codex, step 32 round 1: a fixed drop let the floored number's cap top into the glint); on Birg's Free crest at 3840x2160 with the automatic Interface size, at the corners of the element scale (0.5, 2) and Crest > Centrepiece size (0.6, 1.3), which scales the orb piece's glass and its glint, checked after each change, with the orb piece and the stand-in body (Codex, step 32 round 2: at element scale 0.5 and Centrepiece size 0.6 the drop worked from a 119-unit glass put the cap top 1.23 hub units into the smaller orb's glint); and a hidden number does no anchor work: back in DPS from Birg the readout is off, its font string stays built, and a change of Medallions motion, which sizes the badge again, sends it no SetPoint (Codex, step 32 round 2: two).
local R = dofile("Tools/regression/ranged_env.lua")
local G = dofile("Tools/regression/geometry.lua")
local Png = dofile("Tools/regression/png.lua")

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }
local CAP = 0.7
local CLEAR = 1
local BRIGHT = 100
local NUMBER = 26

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

-- Glasses(hub) -> every shown glass body over the hub: the stand-in body's or the orb piece's Glass/Orb.png.
local function Glasses(hub)
	local out = {}
	for _, object in ipairs(G.Tree(hub)) do
		if object.GetTexture and object:IsVisible() then
			local file = object:GetTexture()
			if type(file) == "string" and file:find("Glass\\Orb.png", 1, true) then out[#out + 1] = object end
		end
	end
	return out
end

-- Check(env, st, where) -> the side of each shown glass in hub units: the number hangs from the hub's centre (across, within the half pixel the kit's snap moves it), under it, with its cap top (CAP of its font over its
-- centre, the font as the text floor left it) CLEAR hub units or more under the glint's lowest bright row of every
-- shown glass, each measured where the engine draws it in the hub's units.
local function Check(env, st, where)
	local K = env.KstyleUI
	local text, hub = st.text, st.hub
	assert(text:IsVisible(), where .. ": the number shows")
	local point, relativeTo, relativePoint, x, y = text:GetPoint(1)
	local half = K.Scale.Pixel(1) / K.Widgets.ScaleFactor(text) / 2
	assert(point == "CENTER" and relativeTo == hub and relativePoint == "CENTER" and math.abs(x) <= half + 1e-6, where .. ": the number hangs from the hub's centre, got x " .. tostring(x))
	assert(y < 0, where .. ": the number stands under the hub's centre, got " .. tostring(y))
	local hr = G.ScaledRect(hub, env.UIParent, hub)
	local centre = (hr.bottom + hr.top) / 2
	local _, size = text:GetFont()
	local capTop = centre + y + CAP * size / 2
	local glasses, sides = Glasses(hub), {}
	assert(#glasses >= 1, where .. ": a glass shows behind the number")
	for _, glass in ipairs(glasses) do
		local g = G.ScaledRect(glass, env.UIParent, hub)
		local glint = g.top - share * (g.top - g.bottom)
		assert(capTop <= glint - CLEAR, string.format("%s: the number's cap top (%.2f hub units over the centre, font %.2f) stays %d under the glint's lowest bright row (%.2f)", where, capTop - centre, size, CLEAR, glint - centre))
		sides[#sides + 1] = g.top - g.bottom
	end
	return sides
end

-- 1. A mage's crest in the slab: the orb piece's glass, then the stand-in body at element scales that leave the hub be.
do
	local env, K, ns = R.New("MAGE", { known = ARCANE, before = function(e) Install(e) end })
	K.Options.Write("ActionBars", "crestPower", true)
	env.RunTimers()
	local st = ns.SlabPower.state
	assert(st.text and st.text:IsVisible(), "the number shows")
	Check(env, st, "over the orb piece's glass")
	assert(ns.SlabOrb.Showing(), "the orb piece shows")
	K.Options.Write("ActionBars", "crestOrb", false)
	env.RunTimers()
	assert(st.body:IsVisible(), "the stand-in body shows")
	for _, scale in ipairs({ 0.5, 2, 1 }) do
		assert(K.Layout.Set("actionbars.crest", "scale", scale))
		env.RunTimers()
		Check(env, st, "in the slab over the stand-in body at element scale " .. scale)
	end
	K.Options.Write("ActionBars", "crestOrb", true)
	env.RunTimers()
	Check(env, st, "over the orb piece again")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- 2. A mage's crest under Birg, Free to move, at 1920x1080: its element scale reaches the hub's effective scale, and at
-- 0.5 the text floor raises the number over its own size; over the orb piece's glass and over the stand-in body, at 0.5,
-- 1 and 2.
do
	collectgarbage("collect")
	local env, K, ns = R.New("MAGE", { known = ARCANE, size = { 1920, 1080 }, before = function(e) Install(e) end })
	assert(K.Setup.Apply({ layout = "Birg", hudStyle = "medallions", modules = { ActionBars = true } }), "Setup.Apply refused Birg")
	env.RunTimers()
	R.AB.W.Settle(env)
	assert(K.Store.Module("Crest").placement == "free" and K.Store.Module("ActionBars").crestPower == true, "Birg wears a Free crest with its power number")
	local st = ns.SlabPower.state
	local nominal = NUMBER * K.Theme.FontScale()
	for _, orb in ipairs({ true, false }) do
		K.Options.Write("ActionBars", "crestOrb", orb)
		env.RunTimers()
		assert(orb and ns.SlabOrb.Showing() or not orb and st.body:IsVisible(), "the orb piece or the stand-in body shows")
		local factor = {}
		for _, scale in ipairs({ 0.5, 1, 2 }) do
			assert(K.Layout.Set("actionbars.crest", "scale", scale))
			env.RunTimers()
			factor[scale] = K.Widgets.ScaleFactor(st.hub)
			local where = string.format("Birg's Free crest at element scale %s with the orb %s", scale, orb and "on" or "off")
			Check(env, st, where)
			local _, size = st.text:GetFont()
			if scale == 0.5 then
				assert(size > nominal + 1, where .. ": the text floor raises the number over its own size, got " .. size)
			end
		end
		assert(math.abs(factor[1] - 2 * factor[0.5]) < 1e-6 and math.abs(factor[2] - 2 * factor[1]) < 1e-6, "the Free crest's element scale reaches the hub")
	end
	assert(K.Layout.Set("actionbars.crest", "scale", 1))
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 3. The same crest at 3840x2160 with the automatic Interface size, where the text floor grows the number most, at the
-- corners of the element scale and the Centrepiece size, checked after each change: the orb piece's glass, and so its
-- glint, scales with the Centrepiece size; the stand-in body's does not.
do
	collectgarbage("collect")
	local made = setmetatable({}, { __newindex = function(list, n, e)
		rawset(list, n, e)
		e._size, e._fitScale = "auto", true
	end })
	rawset(_G, "STUB_ENVS", made)
	local env, K, ns = R.New("MAGE", { known = ARCANE, size = { 3840, 2160 }, before = function(e) Install(e) end })
	rawset(_G, "STUB_ENVS", nil)
	assert(K.Scale.IsAuto(), "the Interface size is automatic")
	assert(K.Setup.Apply({ layout = "Birg", hudStyle = "medallions", modules = { ActionBars = true } }), "Setup.Apply refused Birg")
	env.RunTimers()
	R.AB.W.Settle(env)
	assert(K.Store.Module("Crest").placement == "free" and K.Store.Module("ActionBars").crestPower == true, "Birg wears a Free crest with its power number")
	local st = ns.SlabPower.state
	local nominal = NUMBER * K.Theme.FontScale()
	local light = 2 * 56 / 0.94
	local min, max = K.Layout.SCALE_MIN, K.Layout.SCALE_MAX
	assert(min == 0.5 and max == 2, "the element scale runs from 0.5 to 2")
	for _, orb in ipairs({ true, false }) do
		K.Options.Write("ActionBars", "crestOrb", orb)
		env.RunTimers()
		assert(orb and ns.SlabOrb.Showing() or not orb and st.body:IsVisible(), "the orb piece or the stand-in body shows")
		local what = orb and "the orb" or "the stand-in body"
		Check(env, st, "at 3840x2160 Auto, " .. what)
		for _, scale in ipairs({ min, max }) do
			assert(K.Layout.Set("actionbars.crest", "scale", scale))
			env.RunTimers()
			Check(env, st, string.format("at 3840x2160 Auto, element scale %s, %s", scale, what))
			for _, centre in ipairs({ 0.6, 1.3 }) do
				K.Options.Write("Crest", "centrepiece", centre)
				env.RunTimers()
				local where = string.format("at 3840x2160 Auto, element scale %s, Centrepiece size %s, %s", scale, centre, what)
				local sides = Check(env, st, where)
				local want = orb and light * centre or 119
				for _, side in ipairs(sides) do
					assert(math.abs(side - want) <= 2 * K.Scale.Pixel(1) / K.Widgets.ScaleFactor(st.hub), string.format("%s: the glass is %.2f hub units across, want %.2f", where, side, want))
				end
				local _, size = st.text:GetFont()
				if scale == min then
					assert(size > nominal + 1, where .. ": the text floor raises the number over its own size, got " .. size)
				end
			end
		end
	end
	K.Options.Write("Crest", "centrepiece", 1)
	assert(K.Layout.Set("actionbars.crest", "scale", 1))
	env.RunTimers()
	Check(env, st, "at 3840x2160 Auto, back at the defaults")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 4. A hidden number does no anchor work: back in DPS from Birg the readout is off and its font string stays built; a
-- change of Medallions motion sizes the badge again and sends it no SetPoint. Shown again, it hangs where it should.
do
	collectgarbage("collect")
	local env, K, ns = R.New("MAGE", { known = ARCANE, size = { 1920, 1080 }, before = function(e) Install(e) end })
	assert(K.Setup.Apply({ layout = "Birg", hudStyle = "medallions", modules = { ActionBars = true } }), "Setup.Apply refused Birg")
	env.RunTimers()
	R.AB.W.Settle(env)
	local st = ns.SlabPower.state
	Check(env, st, "under Birg")
	assert(K.Setup.Apply({ layout = "DPS", hudStyle = "medallions", modules = { ActionBars = true } }), "Setup.Apply refused DPS")
	env.RunTimers()
	R.AB.W.Settle(env)
	assert(K.Store.Module("ActionBars").crestPower ~= true and st.text and not st.text:IsShown(), "back in DPS the readout is off and its number hidden")
	local points, sized = 0, 0
	local set, size = st.text.SetPoint, ns.SlabPower.Size
	st.text.SetPoint = function(...)
		points = points + 1
		return set(...)
	end
	ns.SlabPower.Size = function(...)
		sized = sized + 1
		return size(...)
	end
	for _, motion in ipairs({ "calm", "off", "full" }) do
		K.Options.Write("Medallions", "motion", motion)
		env.RunTimers()
	end
	ns.SlabPower.Size = size
	assert(sized > 0, "a change of Medallions motion sizes the readout again")
	assert(points == 0, "the hidden number takes no SetPoint, got " .. points)
	K.Options.Write("ActionBars", "crestPower", true)
	env.RunTimers()
	assert(points > 0, "switched on again, the number is hung")
	Check(env, st, "switched on again in DPS")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

print("ok actionbars crest power number")
