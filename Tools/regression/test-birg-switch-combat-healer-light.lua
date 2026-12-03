-- test-birg-switch-combat-healer-light.lua: test-birg-switch-healer-light.lua's journeys picked in combat: nothing protected is touched, the bundle waits for combat's end, and Healer and Light come back as out of combat; Bar 1's size changed in combat under Birg or Healer, with the other picked before combat ends, leaves the first one's Edit Mode layout as it left it. In its own file so each stays inside its CPU budget.
rawset(_G, "BIRG_SWITCH", { layouts = { "Healer", "Light" }, combat = true })
dofile("Tools/regression/test-birg-switch.lua")
