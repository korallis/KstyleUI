-- test-options-preview-follows-elements-features.lua: The Elements page's screen preview, with its Existing addons section in view, follows only what it draws across every feature module's settings and switches (DC-20261207-9): switching a module on adds its boxes at once, as a fresh open would, and a setting of a module that is off leaves the screen alone.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

Lib.Run({
	page = "Elements", section = "Existing addons", half = "features", rows = 4000,
	related = { "UnitFrames.enabled", "Minimap.enabled" },
	unrelated = { "Cooldowns.utility.statues" },
})
