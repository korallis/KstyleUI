-- test-options-preview-follows-lanes-features.lua: The boss lanes previewed on General's Existing addons section follow only what they draw across every feature module's settings and switches (DC-20261207-9): none of them touches the lanes, and the announcement lane's switch, the control write, still shows at once.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "General", section = "Existing addons", half = "features", rows = 4000, control = { "Integrations", "announcementLane" },
	before = function(K) K.Options.Write("Integrations", "timerLane", true) end,
	unrelated = { "Cooldowns.utility.statues" },
})
