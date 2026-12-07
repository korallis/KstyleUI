-- test-birg-switch-healer-light.lua: test-birg-switch.lua's journeys for Healer and Light out of combat: Healer, Birg, Healer gives Healer back whole; Light arranges only the action bars and keeps Edit Mode, so Light, Birg, Light must leave what Light, DPS, Light leaves. In its own file so each stays inside its CPU budget.
rawset(_G, "BIRG_SWITCH", { layouts = { "Healer", "Light" }, combat = false })
dofile("Tools/regression/test-birg-switch.lua")
