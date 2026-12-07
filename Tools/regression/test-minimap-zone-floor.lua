-- test-minimap-zone-floor.lua: at small Interface sizes the minimap's zone widens for a name the text floor pushed past it, so the name shows whole: inside the ring's outer edge on the crest maps, and short of the screen's edge under Classic and Frames.
local M = dofile("Tools/regression/minimap_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Reported on a 1920 by 1080 screen at 60% under Medallions: the strict render guard found WINDFIELD ORCHARD, the
-- reference scene's zone, cut to "WINDFIELD ORCH..." (needs 132.2 units, has 121.0). The text floor holds the zone
-- at 11 pixels while its plaque shrank with the map. Staging also cut it at 62.5% and 65%, and on 2560x1440 and
-- 3440x1440 screens.
-- After the crest maps were fixed, a sweep of the same scene still cut it under Frames (has 129.0 on 1920x1080 at 60%,
-- 128.2 and 133.5 on 2560x1440 and 3440x1440 at 60% and 62.5%) and under the Classic ring (has 127.0, 126.8 and 133.5).
local ZONE = "Windfield Orchard"
local SHORT = "Ironforge"
local LONG = "Lordamere Internment Camp"

local function Measure(text, path, size)
	return Scene.TextWidth(Scene.PlainText(text), size, path)
end

local function New(screen, size, frame)
	local env, K, ns = M.New({
		enabled = true, zone = ZONE, settings = { frame = frame ~= "frames" and frame or nil },
		width = screen[1], height = screen[2], size = size,
		setup = function(e) e._textWidth = Measure end,
	})
	if frame == "frames" then
		K.Options.Write("HudStyle", "style", "frames")
	end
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

-- Bounds(env, K, frame, face) -> the left and right edges the widened zone, or its plaque, may reach, in screen units:
-- the ring's outer edge on the crest maps; under Classic past the ring, and under Frames past the card's right edge,
-- by the screen margin less the kit's small gap, so the zone stays on screen wherever the clamp lets the map sit.
local function Bounds(env, K, frame, face)
	if frame == "medallion" or frame == "ring" then
		local ring = Edges(env, face.ring)
		return ring.left, ring.right
	end
	local root = K.Scale.Root()
	local screen = Edges(env, root)
	local reach = (K.Tokens.Size("screenMargin") - K.Tokens.Size("gapSmall")) * (screen.bottom - screen.top) / root:GetHeight()
	if frame == "frames" then
		local card = Edges(env, face.card)
		return card.left, card.right + reach
	end
	local ring = Edges(env, face.ring)
	return ring.left - reach, ring.right + reach
end

-- Within(label, env, K, ns, frame) -> the edges of what holds the zone: its plaque on a round map, the zone itself
-- under Frames, which still starts at the card's left edge. It stays within Bounds and on the screen.
local function Within(label, env, K, ns, frame)
	local face = ns.Map.face
	local pixel = K.Scale.Pixel(1)
	local zone, card = Edges(env, face.zone), Edges(env, face.card)
	local held = zone
	if frame == "frames" then
		assert(math.abs(zone.left - card.left) <= pixel, string.format("%s: the zone starts at the card's left edge, %.2f against %.2f", label, zone.left, card.left))
	else
		held = Edges(env, face.plaques[1])
		assert(zone.left >= held.left - pixel and zone.right <= held.right + pixel,
			string.format("%s: the zone %.2f..%.2f stays on its plaque %.2f..%.2f", label, zone.left, zone.right, held.left, held.right))
	end
	local left, right = Bounds(env, K, frame, face)
	assert(held.left >= left - pixel and held.right <= right + pixel,
		string.format("%s: %.2f..%.2f stays within %.2f..%.2f", label, held.left, held.right, left, right))
	local screen = Edges(env, K.Scale.Root())
	assert(held.left >= screen.left and held.right <= screen.right,
		string.format("%s: %.2f..%.2f stays on the screen, %.2f..%.2f", label, held.left, held.right, screen.left, screen.right))
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
	return held
end

-- Whole(label, env, K, ns, frame) -> Within's edges, once the zone shows whole.
local function Whole(label, env, K, ns, frame)
	local face = ns.Map.face
	assert(face.zone:GetText() == K.Locale.Upper(ZONE), label .. ": the zone reads " .. tostring(face.zone:GetText()))
	local cut = Cut(env, face)
	assert(not cut, label .. ": the zone shows whole, read " .. tostring(cut))
	return Within(label, env, K, ns, frame)
end

local function Travel(env, zone)
	env._zone.text = zone
	env.FireEvent("ZONE_CHANGED_NEW_AREA")
	M.Settle(env)
end

local cases = 0
for _, frame in ipairs({ "medallion", "ring", "classic", "frames" }) do
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
		for _, size in ipairs({ 0.6, 0.625, 0.65 }) do
			local label = string.format("%s %dx%d at %g", frame, screen[1], screen[2], size)
			local env, K, ns = New(screen, size, frame)
			local face = ns.Map.face
			local wide = Whole(label, env, K, ns, frame)
			local card = Edges(env, face.card)
			if frame == "ring" or frame == "classic" then
				local row = Edges(env, face.plaques[2])
				assert(math.abs(row.left - wide.left) <= K.Scale.Pixel(1) and math.abs(row.right - wide.right) <= K.Scale.Pixel(1),
					label .. ": the lower plaque keeps the zone plaque's width")
			end
			Travel(env, SHORT)
			local short = Edges(env, frame == "frames" and face.zone or face.plaques[1])
			assert(math.abs(short.left - card.left) <= K.Scale.Pixel(1) and math.abs(short.right - card.right) <= K.Scale.Pixel(1),
				string.format("%s: a short name keeps the card's width, %.2f..%.2f against %.2f..%.2f", label, short.left, short.right, card.left, card.right))
			Travel(env, ZONE)
			Whole(label .. " back from " .. SHORT, env, K, ns, frame)
			Travel(env, LONG)
			Within(label .. " in " .. LONG, env, K, ns, frame)
			cases = cases + 1
			collectgarbage("collect")
		end
	end
end

for _, frame in ipairs({ "medallion", "frames" }) do
	local label = frame .. " 1920x1080 moved from 100% to 60% and back"
	local env, K, ns = New({ 1920, 1080 }, 1, frame)
	local face = ns.Map.face
	local held = frame == "frames" and face.zone or face.plaques[1]
	local full, card = Edges(env, held), Edges(env, face.card)
	assert(math.abs(full.left - card.left) < 1e-6 and math.abs(full.right - card.right) < 1e-6, label .. ": at 100% the zone keeps the card's width")
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 0.6)
	M.Settle(env)
	assert(math.abs(K.Scale.AppliedUserScale() - 0.6) < 0.01, label .. ": the Interface size applies, read " .. K.Scale.AppliedUserScale())
	Whole(label, env, K, ns, frame)
	K.Options.Write("Appearance", "uiScale", 1)
	M.Settle(env)
	local back = Edges(env, held)
	assert(math.abs(back.left - full.left) < 1e-6 and math.abs(back.right - full.right) < 1e-6, label .. ": back at 100% the zone returns to the card's width")
	cases = cases + 1
	collectgarbage("collect")
end

print("test-minimap-zone-floor: " .. cases .. " cases passed")
