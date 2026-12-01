-- test-unitframes-medallions-dock.lua: with the real action bars, a fitted player or target slab docks its arm to the crest only while bars 1 and 2 stand at home; moving action bar 1 splits the bars, which keeps the crest on its own element (KSTY-171 part 1) but takes the arms away, and a reset docks them again. From a player's ask to turn the Medallions crest off or shrink it with the layout reflowing cleanly: the Crest page's Show the crest on Minimal keeps each arm plugged into the smaller ring, and Off takes both arms away, also from Free to move, where bars 1 and 2 do not move, and Full docks them again.
local Suite = dofile("Tools/regression/suite_env.lua")
local env, K = Suite.New(nil, 1920, 1080)
local choice = K.Setup.NewChoice()
choice.hudStyle, choice.layout = "medallions", "DPS"
assert(K.Setup.Apply(choice))
env.RunTimers()
local frames, slab = env._addons.KstyleUI_UnitFrames.Frames, env._addons.KstyleUI_ActionBars.Slab

local function check(label, docked, crest)
	env.RunTimers()
	assert(slab.hub:IsVisible() == (crest ~= false), label .. ": the crest shows " .. tostring(crest ~= false))
	for _, kind in ipairs({ "player", "target" }) do
		local arm = frames.Get(kind).views[1].dock
		assert(arm and arm:IsShown() == docked, label .. ": the " .. kind .. " arm docks " .. tostring(docked))
	end
end

check("default", true)
local key = "actionbars.bar1"
assert(K.Layout.Set(key, "y", K.Layout.Get(key).y + 80))
check("bar 1 moved up 80", false)
K.Layout.Reset(key)
check("bar 1 reset", true)

local function Look(look, placement)
	K.Options.Write("Crest", "look", look)
	if placement then K.Options.Write("Crest", "placement", placement) end
end
Look("minimal")
check("Minimal", true)
env._resolveRects = true
-- The arms and the crest hang from roots of different scales, so their edges compare in screen pixels.
local function Edges(region)
	local s = region:GetEffectiveScale()
	return region:GetLeft() * s, region:GetRight() * s
end
local left, right = Edges(slab.hub)
local middle = (left + right) / 2
local player, target = select(2, Edges(frames.Get("player").views[1].dock)), Edges(frames.Get("target").views[1].dock)
assert(player > left and player < middle, string.format("Minimal: the player arm ends under the smaller ring (%.1f, ring %.1f to %.1f)", player, left, right))
assert(target < right and target > middle, string.format("Minimal: the target arm ends under the smaller ring (%.1f, ring %.1f to %.1f)", target, left, right))
env._resolveRects = false
Look("off")
check("Off", false, false)
Look("full")
check("Full again", true)
Look("full", "free")
check("Free to move", true)
Look("off")
check("Off from Free to move", false, false)
Look("full", "slab")
check("Full in the slab again", true)
assert(#env._errors == 0 and K.ErrorCount() == 0, "no errors: " .. tostring(env._errors[1]))
print("unitframes medallions dock ok")
