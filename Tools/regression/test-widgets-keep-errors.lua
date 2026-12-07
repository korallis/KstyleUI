-- test-widgets-keep-errors.lua: Widgets.Keep puts the live places back when the game refuses a call part way through a
-- kept pass: the root keeps its live size, the child its live place, and the next placement still reaches the kept
-- layout, so the crest's usual places come back when Birg is left.
local W = dofile("Tools/regression/widget_env.lua")
local env, K = W.New()
local Widgets = K.Widgets

local function X(frame)
	local _, _, _, x = frame:GetPoint(1)
	return x
end

local root = env.CreateFrame("Frame", nil, env.UIParent)
root:SetPoint("CENTER")
Widgets.Size(root, 100, 100)
local child = env.CreateFrame("Frame", nil, root)
Widgets.Size(child, 10, 10)
Widgets.Point(child, "TOPLEFT", root, "TOPLEFT", 20, 0)
local kept = Widgets.Keep({ [root] = true })

Widgets.Own(function()
	root:SetSize(60, 60)
	Widgets.Point(child, "TOPLEFT", root, "TOPLEFT", 40, 0)
end)
local live = X(child)
assert(math.abs(live - 40) < 1, "the child stands at its live place, got " .. tostring(live))

local real, refused = child.GetWidth, 0
rawset(child, "GetWidth", function(self)
	if math.abs(root:GetWidth() - 100) < 0.5 then
		refused = refused + 1
		error("refused")
	end
	return real(self)
end)
pcall(Widgets.Point, child, "TOPLEFT", root, "TOPLEFT", 45, 0)
rawset(child, "GetWidth", nil)
assert(refused > 0, "the game refused a call at the kept size, so the test sees the case it is about")
assert(math.abs(root:GetWidth() - 60) < 0.5, "the root keeps its live size, got " .. root:GetWidth())
assert(X(child) > 39, "the child is not left at its kept place, got " .. tostring(X(child)))

Widgets.Point(child, "TOPLEFT", root, "TOPLEFT", 70, 0)
assert(math.abs(X(child) - 70) < 1 and math.abs(root:GetWidth() - 60) < 0.5, "a later placement is live, got " .. tostring(X(child)))
Widgets.Return(kept)
assert(math.abs(X(child) - 70) < 1, "the kept layout took the later placement too, got " .. tostring(X(child)))
print("widgets keep errors ok: a refused call leaves the live places, and the kept layout goes on")
