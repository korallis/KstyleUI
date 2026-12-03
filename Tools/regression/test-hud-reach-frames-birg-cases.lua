-- test-hud-reach-frames-birg-cases.lua: the shared HUD reach check for a Birg profile under Frames, which draws DPS's places, on the edge-case screens (4236x1495, 2266x1000 and 3247x1359), with the role waivers.
dofile("Tools/regression/hud_reach_lib.lua").Run("frames", "Birg", "cases")
