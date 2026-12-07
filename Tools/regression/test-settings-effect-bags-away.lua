-- test-settings-effect-bags-away.lua: under both HUD styles, each Bags row that acts changes what the player sees, live, the same as a fresh load and back on its old value: KstyleUI bags itself with the bags open, junk sold at a merchant, and the character window opening the bags.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Visit("away", "bags settings sweep of away")
