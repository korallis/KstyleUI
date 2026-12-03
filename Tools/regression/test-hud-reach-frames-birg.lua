-- test-hud-reach-frames-birg.lua: a Birg profile under Frames draws DPS's places, so the shared HUD reach matrix holds it with the role waivers on screens 1 to 3; its twins -screens-04-06, -07-09, -13-15, -16-18, -small and -cases hold the other 18 of Reach.screens, Centred and Spread.
dofile("Tools/regression/hud_reach_lib.lua").Run("frames", "Birg")
