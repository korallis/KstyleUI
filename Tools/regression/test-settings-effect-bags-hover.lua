-- test-settings-effect-bags-hover.lua: under both HUD styles, each Bags row that acts when the player points at something changes what they see, live, the same as a fresh load and back on its old value: the gold list and its coins, alt counts on an item, and Quick actions' cast button over an item held with Alt.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Visit("hover", "bags settings sweep of hover")
