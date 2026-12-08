-- test-options-preview-follows-profiles-core.lua: The Profiles page's typography preview follows only what it draws across the interface's own settings (DC-20261207-9): the font and font scale show at once, as a fresh open would, nothing else touches it, and switching "Previews on Elements and Profiles" off from a search takes the preview away at once and on again brings it back.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

local view = Lib.Run({
	page = "Profiles", half = "core", rows = 200,
	related = { "Appearance.font", "Appearance.fontScale" },
	unrelated = { "Appearance.auraEndings", "Integrations.timerLane" },
})
local K, pane = view.K, view.pane

-- The switch is an account setting the window writes itself, so it reaches the preview through the window's refresh.
local label = K.L["Previews on Elements and Profiles"]
Lib.Search(view, label)
for _, on in ipairs({ false, true }) do
	local toggle = Lib.Toggle(view, function(item) return item.label == label end)
	local related = Lib.Check(view, "Previews on Elements and Profiles " .. (on and "on" or "off") .. " from search on Profiles", function() W.Click(toggle) end)
	assert(related and pane:IsShown() == on and (pane.current ~= nil) == on, "Previews on Elements and Profiles " .. (on and "on shows" or "off hides") .. " the Profiles preview at once")
end
assert(#view.env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(view.env._errors[1]))
print("ok options preview follows the Profiles preview switch")
