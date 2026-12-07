-- test-options-preview-follows-lanes-core.lua: The boss lanes previewed on General's Existing addons section follow only what they draw across the interface's own settings (DC-20261207-9): each lane's own switch and the font show at once, as a fresh open would, and nothing else touches them.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "General", section = "Existing addons", half = "core", rows = 200,
	before = function(K) K.Options.Write("Integrations", "timerLane", true) end,
	related = { "Integrations.timerLane", "Integrations.announcementLane", "Appearance.font" },
	unrelated = { "Integrations.weakAuras", "Appearance.auraEndings" },
})
