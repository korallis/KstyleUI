-- test-birg-switch-combat.lua: test-birg-switch.lua's DPS and Tank journeys picked in combat: picking Birg and leaving it touch nothing protected, the bundle waits for combat's end and lands then, and leaving gives the layout back whole; Bar 1's size changed in combat under Birg or DPS, with the other picked before combat ends, leaves the first one's Edit Mode layout as it left it. In its own file so each stays inside its CPU budget.
rawset(_G, "BIRG_SWITCH", { layouts = { "DPS", "Tank" }, combat = true })
dofile("Tools/regression/test-birg-switch.lua")
