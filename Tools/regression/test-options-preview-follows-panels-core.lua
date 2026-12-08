-- test-options-preview-follows-panels-core.lua: The Panels page's screen preview follows only what it draws across the interface's own settings (DC-20261207-9): a lane switched on or off and the game's interface scale move its boxes at once, as a fresh open would, and the font, which draws no box, leaves it alone.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "Panels", half = "core", rows = 200,
	related = { "Integrations.timerLane", "Integrations.announcementLane", "Appearance.uiScaleGame" },
	unrelated = { "Appearance.font", "Appearance.auraEndings" },
})
