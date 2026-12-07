-- test-skins-button-state-fonts-hooks.lua: test-skins-button-state-fonts.lua's walk under the other client rule, where the swap runs the label's Lua hooks, in a process of its own so each file stays inside the CPU budget.
rawset(_G, "SKINS_STATE_FONTS_HOOKS", true)
dofile("Tools/regression/test-skins-button-state-fonts.lua")
