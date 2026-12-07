-- test-options-preview-follows-elements-core.lua: The Elements page's screen preview, with its Existing addons section in view, follows only what it draws across the interface's own settings (DC-20261207-9): a lane or anchor switched on or off moves the highlighted boxes at once, as a fresh open would, and the font leaves the screen alone.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "Elements", section = "Existing addons", half = "core", rows = 200,
	related = { "Integrations.timerLane", "Integrations.weakAuras" },
	unrelated = { "Appearance.font", "Appearance.auraEndings" },
})
