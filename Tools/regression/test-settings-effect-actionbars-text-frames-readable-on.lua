-- test-settings-effect-actionbars-text-frames-readable-on.lua: the bar text rows under Frames with Readable countdowns on, in each of the consumables bar's three forms, show exactly where they act (the shared scene and its reasons are in actionbars_text_lib.lua). Cooldown text outline stays hidden here: Readable countdowns outlines every countdown itself.
local Text = dofile("Tools/regression/actionbars_text_lib.lua")

Text.Assert(Text.Judge("frames", true), { "text.cooldown.size", "text.hotkey.size", "text.hotkey.outline" })
print("test-settings-effect-actionbars-text-frames-readable-on: ok")
