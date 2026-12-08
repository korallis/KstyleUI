-- test-settings-effect-actionbars-text-medallions-readable-on.lua: the bar text rows under Medallions with Readable countdowns on, in each of the consumables bar's three forms, show exactly where they act (the shared scene and its reasons are in actionbars_text_lib.lua). The outline rows stay hidden here: the slab outlines every countdown and key label itself. It also opens the settings preview of the consumables bar while that bar is off, and of bar 1 while Action Bars is off.
local Text = dofile("Tools/regression/actionbars_text_lib.lua")

local results = Text.Judge("medallions", true)
for _, result in ipairs(Text.Preview()) do results[#results + 1] = result end
for _, result in ipairs(Text.PreviewOff()) do results[#results + 1] = result end
Text.Assert(results, { "text.cooldown.size", "text.hotkey.size" })
print("test-settings-effect-actionbars-text-medallions-readable-on: ok")
