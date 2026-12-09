-- test-options-preview-follows-elements-core-1.lua: part 1 of 3 of a sweep: The Elements page's screen preview, with its Existing addons section in view, follows only what it draws across the interface's own settings (DC-20261207-9): a lane or anchor switched on or off moves the highlighted boxes at once, as a fresh open would, and the font leaves the screen alone. Appearance's settings are split along the sweep's own halving: this part sweeps every other setting and writes Appearance's all together and each of its halves together, and parts 2 and 3, run through this file, sweep the halves of its first and second half below that, so the three parts write every frame one sweep would.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "Elements", section = "Existing addons", half = "core", rows = 200, part = rawget(_G, "FOLLOWS_PART") or 1,
	split = { module = "Appearance", cuts = { ["11"] = 2, ["12"] = 2, ["21"] = 3, ["22"] = 3 } },
	related = { "Integrations.timerLane", "Integrations.weakAuras" },
	unrelated = { "Appearance.font", "Appearance.auraEndings" },
})
