-- test-options-preview-follows-general-features.lua: General's typography preview follows only what it draws across every feature module's settings and switches (DC-20261207-9): none of them redraws, refits or shows it again, and the interface's font, the control write, still shows at once.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "General", half = "features", rows = 4000, control = { "Appearance", "font" },
	unrelated = { "Cooldowns.utility.statues", "Cooldowns.enabled" },
})
