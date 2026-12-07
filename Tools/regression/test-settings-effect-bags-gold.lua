-- test-settings-effect-bags-gold.lua: under both HUD styles, each Bags row that keeps gold on hand at the bank changes what the player sees there, live, the same as a fresh load and back on its old value: the switch, the amount to keep and the chat report of what moved.
local S = dofile("Tools/regression/bags_effect_env.lua")

S.Visit("gold", "bags settings sweep of gold kept on hand")
