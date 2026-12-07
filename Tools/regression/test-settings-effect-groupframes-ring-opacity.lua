-- test-settings-effect-groupframes-ring-opacity.lua: under Frames with role rings on, Ring opacity tints the rings, live, on party frames with portraits on, and the row is hidden with portraits off, where no ring can stand.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local problems = {}
local off = E.RingOpacity("frames", false)
E.Hidden(off, "party.portraitRingAlpha", problems)
E.Check({ E.RingOpacity("frames", true), off }, { "party.portraitRingAlpha" }, "group frames Ring opacity settings effect ok", problems)
