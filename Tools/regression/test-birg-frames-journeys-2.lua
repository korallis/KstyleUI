-- test-birg-frames-journeys-2.lua: test-birg-frames.lua's part 2 for the even 12 of the 24 orders of picking Birg and DPS with Frames and Medallions: each leaves the style, every HudStyle.FRAMES_LOOK key and its mark where the same journey without Birg (DPS picked under Medallions in its place) leaves them. In its own file so each stays inside its CPU budget.
rawset(_G, "BIRG_FRAMES", { part1 = false, half = 2 })
dofile("Tools/regression/test-birg-frames.lua")
