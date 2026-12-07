-- test-hud-reach-frames-birg-small.lua: the shared HUD reach check for a Birg profile under Frames, which draws DPS's places, on the small screens (1280x720, 1366x768, 2560x1080), with the role waivers.
dofile("Tools/regression/hud_reach_lib.lua").Run("frames", "Birg", "small")
