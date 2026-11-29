-- test-layout-scale-round-trip.lua: from a report that the Medallions Crest element at 1280x720 stood 99 pixels wide at scale 1 and 100 after its scale went to 0.5 and back to 1, its top a pixel higher, because Layout snapped an element it does not size from the size its own last snap left. A scalable element Layout does not size comes back to its pixel size and place when its scale returns, whether its owner sized it through the widget kit or with a plain SetSize, and a size its owner sets while it is scaled is the size it keeps.
local W = dofile("Tools/regression/widget_env.lua")

local CREST = 158 -- the Crest element's frame: RING + 2 * MARGIN units in KstyleUI_ActionBars/Slab.lua

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6
end

-- Screen(width, height) -> env, K at the interface size the Medallions DPS render scene applies on that screen (15/16),
-- where a pixel is 1.6 root units at 1280x720 and 1.6 / 3 at 3840x2160.
local function Screen(width, height)
	local env, K = W.New({ width = width, height = height })
	assert(K.Scale.SetUserScale(15 / 16))
	env.RunTimers()
	return env, K
end

-- Crest(env, K, key, kit) -> a frame the size of the Crest element, sized through the widget kit as Slab.lua sizes it,
-- or with a plain SetSize, and registered scalable at the crest's place.
local function Crest(env, K, key, kit)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	if kit then
		K.Widgets.Size(frame, CREST, CREST)
	else
		frame:SetSize(CREST, CREST)
	end
	K.Layout.Register(frame, key, K.Setup.Layouts.CrestPlace(K.Scale.Aspect(), "DPS"), { label = "Crest", scalable = true })
	env.RunTimers()
	return frame
end

local function Spot(frame)
	local point, relative, relativePoint, x, y = frame:GetPoint(1)
	return { point = point, relative = relative, relativePoint = relativePoint, x = x, y = y }
end

local function SameSpot(what, a, b)
	assert(a.point == b.point and a.relative == b.relative and a.relativePoint == b.relativePoint and near(a.x, b.x) and near(a.y, b.y),
		string.format("%s: back at its place, %s %.4f %.4f against %s %.4f %.4f", what, tostring(b.point), b.x or 0, b.y or 0, tostring(a.point), a.x or 0, a.y or 0))
end

local function Scales(env, K, key, list)
	for _, scale in ipairs(list) do
		assert(K.Layout.Set(key, "scale", scale))
		env.RunTimers()
	end
end

-- The report's own case: 1280x720, 0.5 and back to 1, the frame sized through the kit as the crest is, then with a plain SetSize.
for _, kit in ipairs({ true, false }) do
	local env, K = Screen(1280, 720)
	local what = kit and "a kit-sized crest" or "a crest sized with SetSize"
	local frame = Crest(env, K, "Test.Crest", kit)
	assert(near(frame:GetWidth(), 99 * 1.6) and near(frame:GetHeight(), 99 * 1.6), what .. " stands 99 pixels at 1280x720, got " .. frame:GetWidth())
	local before = Spot(frame)
	Scales(env, K, "Test.Crest", { 0.5, 1 })
	assert(near(frame:GetWidth(), 99 * 1.6) and near(frame:GetHeight(), 99 * 1.6), what .. " is 99 pixels again after 0.5 and back to 1, got " .. frame:GetWidth() / 1.6)
	SameSpot(what, before, Spot(frame))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- At 3840x2160 the kit snaps the crest again at each scale from the 158 units it was asked for; at scale 2 that is a
-- pixel more than twice its 296, and the element must still come back to 296 from there.
do
	local env, K = Screen(3840, 2160)
	local frame = Crest(env, K, "Test.Crest", true)
	local pixel = 1.6 / 3
	assert(near(frame:GetWidth(), 296 * pixel), "the crest stands 296 pixels at 3840x2160, got " .. frame:GetWidth() / pixel)
	local before = Spot(frame)
	Scales(env, K, "Test.Crest", { 0.75, 1.3, 2, 1 })
	assert(near(frame:GetWidth(), 296 * pixel) and near(frame:GetHeight(), 296 * pixel), "after 0.75, 1.3, 2 and back to 1 the crest is 296 pixels again, got " .. frame:GetWidth() / pixel)
	SameSpot("the crest at 3840x2160", before, Spot(frame))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A size the owner sets while the element is at half scale is the one it keeps: 203 units is 63 pixels at 0.5 and
-- 127 at 1, not the 99 it had before nor the 126 the half-scale pixels would give.
for _, kit in ipairs({ true, false }) do
	local env, K = Screen(1280, 720)
	local what = kit and "the kit" or "SetSize"
	local frame = Crest(env, K, "Test.Crest", kit)
	Scales(env, K, "Test.Crest", { 0.5 })
	if kit then
		K.Widgets.Size(frame, 203, 203)
	else
		frame:SetSize(203, 203)
	end
	env.RunTimers()
	assert(near(frame:GetWidth(), 63 * 1.6 / 0.5), "a new size through " .. what .. " at half scale lands on 63 pixels, got " .. frame:GetWidth() * 0.5 / 1.6)
	Scales(env, K, "Test.Crest", { 1 })
	assert(near(frame:GetWidth(), 127 * 1.6) and near(frame:GetHeight(), 127 * 1.6), "back at 1 the size set through " .. what .. " is 127 pixels, got " .. frame:GetWidth() / 1.6)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("layout scale round trip ok")
