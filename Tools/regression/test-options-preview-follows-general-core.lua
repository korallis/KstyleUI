-- test-options-preview-follows-general-core.lua: General's typography preview follows only what it draws across the interface's own settings (DC-20261207-9): a write that changes nothing it draws leaves it alone, and the font, font scale, class colours and HUD style show at once, as a fresh open would.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "General", half = "core", rows = 200,
	related = { "Appearance.font", "Appearance.fontScale", "Appearance.classColors.ROGUE", "HudStyle.style" },
	unrelated = { "Appearance.auraEndings", "Integrations.timerLane" },
})
