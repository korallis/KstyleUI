-- test-minimap-battleground-capture.lua: in the Birg layout a capture bar alone in Blizzard's battleground column (no flag taken) has Blizzard's frame art faded over a backing of Birg's and its fills in the zone's colours, through Blizzard's updates, a second bar and a bar reusing a pooled frame; leaving Birg or the Minimap module off hands back Blizzard's look, and picking Birg again dresses the bars again. The field guard sees a field KstyleUI adds to a capture bar, replaces on it or deletes from it. -pool covers releases and reuse during a wait.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local env, K = Checks.Boot("Birg")
local blizzard, Untouched = Checks.Guard(env)
Battleground.Enter(env)
Battleground.Capture(env, 7, 50)
env.RunTimers()
local _, relativeTo, relativePoint = env.RightManagedFrameContainer:GetPoint(1)
assert(relativeTo == env.UIParent and relativePoint == "BOTTOMLEFT", "a capture bar alone: the column stays at Blizzard's place")
Checks.CaptureStyled(env, blizzard, "a capture bar alone in Birg")
-- Positive control: the field guard sees a field written on a capture bar after Blizzard first showed it.
local planted = Checks.CaptureBars(env)[1]
planted.addonWritesHere = true
assert(not pcall(Untouched, "a planted field"), "positive control: the guard misses a field written on a capture bar")
planted.addonWritesHere = nil
local setup = planted.Setup
planted.Setup = function(...) return setup(...) end
assert(not pcall(Untouched, "a replaced field"), "positive control: the guard misses a field replaced on a capture bar")
planted.Setup = nil
assert(not pcall(Untouched, "a deleted field"), "positive control: the guard misses a field deleted from a capture bar")
planted.Setup = setup

-- Blizzard's updates set the bar's atlases again; a second bar shows later; a bar taken away goes back to the pool in
-- Blizzard's look, and the next bar reuses its frame and takes Birg's look again.
Battleground.Capture(env, 7, 80)
Checks.CaptureStyled(env, blizzard, "after Blizzard updates the capture bar")
Battleground.Capture(env, 9, 30)
Checks.CaptureStyled(env, blizzard, "a second capture bar")
Battleground.Capture(env, 9, nil)
Battleground.Capture(env, 11, 60)
Checks.CaptureStyled(env, blizzard, "a capture bar on a pooled frame")
local reused = env.UIWidgetBelowMinimapContainerFrame.widgetFrames[11]
Checks.Valid(Checks.Backing(env, reused, blizzard), "a pooled capture bar shown again")
Untouched("capture bars in Birg")

-- Leaving Birg hands back Blizzard's look, and Blizzard's updates keep it.
Battleground.Apply(env, K, "DPS", "medallions")
env.RunTimers()
Checks.CapturePlain(env, blizzard, "DPS")
Battleground.Capture(env, 7, 40)
Checks.CapturePlain(env, blizzard, "Blizzard updates a capture bar in DPS")
Battleground.Apply(env, K, "Birg", "medallions")
env.RunTimers()
Checks.CaptureStyled(env, blizzard, "Birg again")

-- The Minimap module off: the frame a bar gives back to the pool while Birg's look is on comes back plain for the
-- next bar.
Battleground.Capture(env, 11, nil)
K.Modules.Disable("Minimap")
env.RunTimers()
Checks.CapturePlain(env, blizzard, "Minimap off")
Battleground.Capture(env, 13, 20)
Checks.CapturePlain(env, blizzard, "a capture bar on a pooled frame with Minimap off")
K.Modules.Enable("Minimap")
env.RunTimers()
Checks.CaptureStyled(env, blizzard, "Minimap on again")
Untouched("the capture bars")
Checks.NoErrors(env, K, "the capture bars")
print("minimap battleground capture ok: capture bars in Birg's look in Birg, Blizzard's look out of it")
