-- test-options-preview-follows-general-core-1.lua: part 1 of 3 of a sweep: General's typography preview follows only what it draws across the interface's own settings (DC-20261207-9): a write that changes nothing it draws leaves it alone, and the font, font scale, class colours and HUD style show at once, as a fresh open would. Appearance's settings are split along the sweep's own halving: this part sweeps every other setting and writes Appearance's all together and each of its halves together, and parts 2 and 3, run through this file, sweep the halves of its first and second half below that, so the three parts write every frame one sweep would.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "General", half = "core", rows = 200, part = rawget(_G, "FOLLOWS_PART") or 1,
	split = { module = "Appearance", cuts = { ["11"] = 2, ["12"] = 2, ["21"] = 3, ["22"] = 3 } },
	related = { "Appearance.font", "Appearance.fontScale", "Appearance.classColors.ROGUE", "HudStyle.style" },
	unrelated = { "Appearance.auraEndings", "Integrations.timerLane" },
})
