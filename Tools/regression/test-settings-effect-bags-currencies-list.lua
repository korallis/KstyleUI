-- test-settings-effect-bags-currencies-list.lua: under both HUD styles, each Bags row that acts only once another row is on, a pair is filled in or the list is folded changes the bag window in that setup, live, the same as a fresh load and back on its old value: the three tracked currencies, and the category list's add entry, empty categories in sections and the folded list's hiding.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Families("currencies-list", "bags settings sweep of currencies-list")
