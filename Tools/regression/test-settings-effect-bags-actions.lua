-- test-settings-effect-bags-actions.lua: under both HUD styles, each Bags row that acts on an action in the bag window changes what the player sees, live, the same as a fresh load and back on its old value: sorting, a window held while open, the corner a dragged window holds, and the rows and height the window shows.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Visit("actions", "bags settings sweep of actions on the bag window")
