-- test-options-preview-follows-lanes-core-1.lua: part 1 of 3 of a sweep: The boss lanes previewed on General's Existing addons section follow only what they draw across the interface's own settings (DC-20261207-9): each lane's own switch and the font show at once, as a fresh open would, and nothing else touches them. Appearance's settings are split along the sweep's own halving: this part sweeps every other setting and writes Appearance's all together and each of its halves together, and parts 2 and 3, run through this file, sweep the halves of its first and second half below that, so the three parts write every frame one sweep would.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "General", section = "Existing addons", half = "core", rows = 200, part = rawget(_G, "FOLLOWS_PART") or 1,
	split = { module = "Appearance", cuts = { ["11"] = 2, ["12"] = 2, ["21"] = 3, ["22"] = 3 } },
	before = function(K) K.Options.Write("Integrations", "timerLane", true) end,
	related = { "Integrations.timerLane", "Integrations.announcementLane", "Appearance.font" },
	unrelated = { "Integrations.weakAuras", "Appearance.auraEndings" },
})
