-- test-settings-effect-bags-grid-frames.lua: under Frames, every Bags row that draws in the bag window changes it in the fixed grid, live, the same as a fresh load and back on its old value, with Slot size as the sibling that shows the window is reached.
local S = dofile("Tools/regression/bags_effect_env.lua")

-- The rows that show only in sections are judged in test-settings-effect-bags-sections-frames.lua.
S.Finish({ S.Window("the fixed grid", "frames", {}) }, "bags settings sweep under frames, the fixed grid", true)
