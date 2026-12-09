-- test-settings-effect-bags-recent-pins.lua: under both HUD styles, each Bags row that acts only once another row is on, a pair is filled in or the list is folded changes the bag window in that setup, live, the same as a fresh load and back on its old value: Recent's clear button, new items only and picked-up amounts in sections, and pinned items in a grid and in sections.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Families("recent-pins", "bags settings sweep of recent-pins")
