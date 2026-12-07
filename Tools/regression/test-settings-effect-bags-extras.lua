-- test-settings-effect-bags-extras.lua: under both HUD styles, each Bags row that acts only once another row is on, a pair is filled in or the list is folded changes the bag window in that setup, live, the same as a fresh load and back on its old value: label size with slot labels on, the accent source with a custom colour, the custom colour once picked, and the reagent marker's size.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Families("extras", "bags settings sweep of extras")
