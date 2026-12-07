-- test-settings-effect-bags-sections-frames.lua: under Frames, every Bags row that draws in the bag window changes it in sections, live, the same as a fresh load and back on its old value, with Slot size as the sibling that shows the window is reached.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Finish({ S.Window("sections", "frames", { compactBags = true }) }, "bags settings sweep under frames, sections")
