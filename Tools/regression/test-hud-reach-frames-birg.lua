-- test-hud-reach-frames-birg.lua: a Birg profile under Frames draws DPS's places, so the shared HUD reach matrix holds it with the role waivers on screens 1 to 3.
dofile("Tools/regression/hud_reach_lib.lua").Run("frames", "Birg")
