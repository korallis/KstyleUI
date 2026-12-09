-- test-skins-button-font-owners-hooks.lua: test-skins-button-font-owners.lua's cases under the other client rule, where the swap runs the label's Lua hooks, in a process of its own so each file stays inside the CPU budget.
rawset(_G, "SKINS_BUTTON_FONT_OWNERS_HOOKS", true)
dofile("Tools/regression/test-skins-button-font-owners.lua")
