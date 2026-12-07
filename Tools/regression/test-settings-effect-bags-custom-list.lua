-- test-settings-effect-bags-custom-list.lua: under both HUD styles, each Bags row that acts only once another row is on, a pair is filled in or the list is folded changes the bag window in that setup, live, the same as a fresh load and back on its old value: the three custom categories' names and rules in sections, and the list view's row height, text size, gaps and stripes.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Families("custom-list", "bags settings sweep of custom-list")
