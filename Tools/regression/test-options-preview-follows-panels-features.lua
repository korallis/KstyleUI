-- test-options-preview-follows-panels-features.lua: The Panels page's screen preview follows only what it draws across every feature module's settings and switches (DC-20261207-9): switching a module on or off adds or removes its boxes at once, as a fresh open would, and a setting of a module that is off leaves the screen alone.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "Panels", half = "features", rows = 4000,
	related = { "UnitFrames.enabled", "ActionBars.enabled", "Bags.enabled" },
	unrelated = { "Cooldowns.utility.statues", "UnitFrames.player.width" },
})
