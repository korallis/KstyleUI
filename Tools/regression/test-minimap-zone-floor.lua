-- test-minimap-zone-floor.lua: at small Interface sizes the round map's zone plaque widens for a name the text floor pushed past it, so the name shows whole, and stays inside the ring's outer edge.
local M = dofile("Tools/regression/minimap_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Reported on a 1920 by 1080 screen at 60% under Medallions: the strict render guard found WINDFIELD ORCHARD, the
-- reference scene's zone, cut to "WINDFIELD ORCH..." (needs 132.2 units, has 121.0). The text floor holds the zone
-- at 11 pixels while its plaque shrank with the map. Staging also cut it at 62.5% and 65%, and on 2560x1440 and
-- 3440x1440 screens.
local ZONE = "Windfield Orchard"
local SHORT = "Ironforge"

local function Measure(text, path, size)
	return Scene.TextWidth(Scene.PlainText(text), size, path)
end

local function New(screen, size, frame)
	local env, K, ns = M.New({
		enabled = true, zone = ZONE, settings = { frame = frame },
		width = screen[1], height = screen[2], size = size,
		setup = function(e) e._textWidth = Measure end,
	})
	M.Settle(env)
	return env, K, ns
end

local function Edges(env, object)
	local x, y, w, h = Scene.Rect(env, object)
	return { left = x, right = x + w, top = y, bottom = y + h }
end

local function Cut(env, face)
	for _, finding in ipairs(Guard.Check(Scene.Build(env))) do
		if finding.kind == "ellipsis" and finding.object == face.zone then
			return finding.detail
		end
	end
end

-- Whole(label, env, K, ns): the zone shows whole on its plaque, and the plaque stays inside the ring's outer edge.
local function Whole(label, env, K, ns)
	local face = ns.Map.face
	assert(face.zone:GetText() == K.Locale.Upper(ZONE), label .. ": the zone reads " .. tostring(face.zone:GetText()))
	local cut = Cut(env, face)
	assert(not cut, label .. ": the zone shows whole, read " .. tostring(cut))
	local pixel = K.Scale.Pixel(1)
	local zone, plaque, ring = Edges(env, face.zone), Edges(env, face.plaques[1]), Edges(env, face.ring)
	assert(zone.left >= plaque.left - pixel and zone.right <= plaque.right + pixel,
		string.format("%s: the zone %.2f..%.2f stays on its plaque %.2f..%.2f", label, zone.left, zone.right, plaque.left, plaque.right))
	assert(plaque.left >= ring.left - pixel and plaque.right <= ring.right + pixel,
		string.format("%s: the plaque %.2f..%.2f stays inside the ring's outer edge %.2f..%.2f", label, plaque.left, plaque.right, ring.left, ring.right))
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
	return plaque
end

local function Travel(env, zone)
	env._zone.text = zone
	env.FireEvent("ZONE_CHANGED_NEW_AREA")
	M.Settle(env)
end

local cases = 0
for _, frame in ipairs({ "medallion", "ring" }) do
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
		for _, size in ipairs({ 0.6, 0.625, 0.65 }) do
			local label = string.format("%s %dx%d at %g", frame, screen[1], screen[2], size)
			local env, K, ns = New(screen, size, frame)
			local face = ns.Map.face
			local wide = Whole(label, env, K, ns)
			local card = Edges(env, face.card)
			if frame == "ring" then
				local row = Edges(env, face.plaques[2])
				assert(math.abs(row.left - wide.left) <= K.Scale.Pixel(1) and math.abs(row.right - wide.right) <= K.Scale.Pixel(1),
					label .. ": the lower plaque keeps the zone plaque's width")
			end
			Travel(env, SHORT)
			local short = Edges(env, face.plaques[1])
			assert(math.abs(short.left - card.left) <= K.Scale.Pixel(1) and math.abs(short.right - card.right) <= K.Scale.Pixel(1),
				string.format("%s: a short name keeps the plaque at the card's width, %.2f..%.2f against %.2f..%.2f", label, short.left, short.right, card.left, card.right))
			Travel(env, ZONE)
			Whole(label .. " back from " .. SHORT, env, K, ns)
			cases = cases + 1
			collectgarbage("collect")
		end
	end
end

do
	local label = "medallion 1920x1080 moved from 100% to 60% and back"
	local env, K, ns = New({ 1920, 1080 }, 1, "medallion")
	local face = ns.Map.face
	local full, card = Edges(env, face.plaques[1]), Edges(env, face.card)
	assert(math.abs(full.left - card.left) < 1e-6 and math.abs(full.right - card.right) < 1e-6, label .. ": at 100% the plaque keeps the card's width")
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 0.6)
	M.Settle(env)
	assert(math.abs(K.Scale.AppliedUserScale() - 0.6) < 0.01, label .. ": the Interface size applies, read " .. K.Scale.AppliedUserScale())
	Whole(label, env, K, ns)
	K.Options.Write("Appearance", "uiScale", 1)
	M.Settle(env)
	local back = Edges(env, face.plaques[1])
	assert(math.abs(back.left - full.left) < 1e-6 and math.abs(back.right - full.right) < 1e-6, label .. ": back at 100% the plaque returns to the card's width")
	cases = cases + 1
end

print("test-minimap-zone-floor: " .. cases .. " cases passed")
