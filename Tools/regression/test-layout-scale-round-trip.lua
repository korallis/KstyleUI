-- test-layout-scale-round-trip.lua: from a report that the Medallions Crest element at 1280x720 stood 99 pixels wide at scale 1 and 100 after its scale went to 0.5 and back to 1, its top a pixel higher, because Layout snapped an element it does not size from the size its own last snap left. A scalable element Layout does not size comes back to its pixel size and place when its scale returns, whether its owner sized it through the widget kit or with a plain SetSize, and a size its owner sets while it is scaled, after a round trip, on one side only, on one side after asking the kit for both, or equal to the kit's size from before a rescale is the size it keeps.
local W = dofile("Tools/regression/widget_env.lua")

local CREST = 158 -- the Crest element's frame: RING + 2 * MARGIN units in KstyleUI_ActionBars/Slab.lua

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6
end

-- Screen(width, height, pixel) -> env, K at the interface size the Medallions DPS render scene applies on that screen (15/16),
-- where a pixel is 1.6 root units at 1280x720 and 1.6 / 3 at 3840x2160.
local function Screen(width, height, pixel)
	local env, K = W.New({ width = width, height = height })
	assert(K.Scale.SetUserScale(15 / 16))
	env.RunTimers()
	assert(near(K.Scale.Pixel(1), pixel), string.format("a pixel at %dx%d and interface size 15/16 is %.4f root units, got %.4f", width, height, pixel, K.Scale.Pixel(1)))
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
	local env, K = Screen(1280, 720, 1.6)
	local what = kit and "a kit-sized crest" or "a crest sized with SetSize"
	local frame = Crest(env, K, "Test.Crest", kit)
	assert(near(frame:GetWidth(), 99 * 1.6) and near(frame:GetHeight(), 99 * 1.6), what .. " stands 99 pixels at 1280x720, got " .. frame:GetWidth())
	local before = Spot(frame)
	Scales(env, K, "Test.Crest", { 0.5, 1 })
	assert(near(frame:GetWidth(), 99 * 1.6) and near(frame:GetHeight(), 99 * 1.6), what .. " is 99 pixels again after 0.5 and back to 1, got " .. frame:GetWidth() / 1.6)
	SameSpot(what, before, Spot(frame))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- At 3840x2160 Layout snaps the crest at each scale from the 158 units the kit was asked for; at scale 2 that is 593
-- pixels, a pixel more than twice its 296, and the element must still come back to 296 from there.
do
	local pixel = 1.6 / 3
	local env, K = Screen(3840, 2160, pixel)
	local frame = Crest(env, K, "Test.Crest", true)
	assert(near(frame:GetWidth(), 296 * pixel), "the crest stands 296 pixels at 3840x2160, got " .. frame:GetWidth() / pixel)
	local before = Spot(frame)
	Scales(env, K, "Test.Crest", { 0.75, 1.3, 2, 1 })
	assert(near(frame:GetWidth(), 296 * pixel) and near(frame:GetHeight(), 296 * pixel), "after 0.75, 1.3, 2 and back to 1 the crest is 296 pixels again, got " .. frame:GetWidth() / pixel)
	SameSpot("the crest at 3840x2160", before, Spot(frame))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

local function Resize(env, frame, kit, width, height)
	if kit then
		env.KstyleUI.Widgets.Size(frame, width, height)
	else
		frame:SetSize(width, height)
	end
	env.RunTimers()
end

local function Pixels(frame, scale)
	return frame:GetWidth() * scale / 1.6, frame:GetHeight() * scale / 1.6
end

local function HasPixels(what, frame, scale, width, height)
	local pw, ph = Pixels(frame, scale)
	assert(near(pw, width) and near(ph, height), string.format("%s: %dx%d pixels at scale %s, got %.4fx%.4f", what, width, height, tostring(scale), pw, ph))
end

-- A size the owner sets while the element is at half scale is the one it keeps: 203 units is 63 pixels at 0.5 and
-- 127 at 1, not the 99 it had before nor the 126 the half-scale pixels would give. One set after a whole round trip
-- is kept the same way: 130 units is 81 pixels at 1 and 41 at 0.5.
for _, kit in ipairs({ true, false }) do
	local env, K = Screen(1280, 720, 1.6)
	local what = kit and "the kit" or "SetSize"
	local frame = Crest(env, K, "Test.Crest", kit)
	Scales(env, K, "Test.Crest", { 0.5 })
	Resize(env, frame, kit, 203, 203)
	HasPixels("a new size through " .. what .. " at half scale", frame, 0.5, 63, 63)
	Scales(env, K, "Test.Crest", { 1 })
	HasPixels("back at 1 the size set through " .. what, frame, 1, 127, 127)
	Resize(env, frame, kit, 130, 130)
	HasPixels("a new size through " .. what .. " after the round trip", frame, 1, 81, 81)
	Scales(env, K, "Test.Crest", { 0.5 })
	HasPixels("that size at half scale", frame, 0.5, 41, 41)
	Scales(env, K, "Test.Crest", { 1 })
	HasPixels("that size back at 1", frame, 1, 81, 81)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- An owner that sets one side keeps the other: the kit-sized crest at half scale given a width of 190 units is 59
-- pixels wide there and 119 back at 1, and its untouched height comes back to 99, not the 98 its 49 half-scale pixels
-- would give.
do
	local env, K = Screen(1280, 720, 1.6)
	local frame = Crest(env, K, "Test.Crest", true)
	Scales(env, K, "Test.Crest", { 0.5 })
	frame:SetWidth(190)
	env.RunTimers()
	HasPixels("a new width at half scale", frame, 0.5, 59, 49)
	Scales(env, K, "Test.Crest", { 1 })
	HasPixels("back at 1 with the new width", frame, 1, 119, 99)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A side the owner changes after asking the kit for a size keeps the kit's request on the other side: at half scale
-- 203 units through the kit, then a width of 190, is 59x63 pixels there and 119x127 back at 1, not the 126 the kit's
-- half-scale 201.6 units would give.
do
	local env, K = Screen(1280, 720, 1.6)
	local frame = Crest(env, K, "Test.Crest", true)
	Scales(env, K, "Test.Crest", { 0.5 })
	K.Widgets.Size(frame, 203, 203)
	frame:SetWidth(190)
	env.RunTimers()
	HasPixels("a kit size and then a new width at half scale", frame, 0.5, 59, 63)
	Scales(env, K, "Test.Crest", { 1 })
	HasPixels("back at 1 with the kit's height and the new width", frame, 1, 119, 127)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A plain SetSize that matches what the kit set before Layout rescaled the frame is the owner's new size, not the kit's
-- old request: at scale 1.3 the kit's 158 units are 128 pixels, and 158.4 units, the kit's size at 1, are 129.
do
	local env, K = Screen(1280, 720, 1.6)
	local frame = Crest(env, K, "Test.Crest", true)
	Scales(env, K, "Test.Crest", { 1.3 })
	HasPixels("the kit's crest at 1.3", frame, 1.3, 128, 128)
	frame:SetSize(158.4, 158.4)
	env.RunTimers()
	HasPixels("158.4 units set at 1.3", frame, 1.3, 129, 129)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("layout scale round trip ok")
