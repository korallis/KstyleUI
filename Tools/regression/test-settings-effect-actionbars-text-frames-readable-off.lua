-- test-settings-effect-actionbars-text-frames-readable-off.lua: the bar text rows under Frames with Readable countdowns off, in each of the consumables bar's three forms, show exactly where they act (the shared scene and its reasons are in actionbars_text_lib.lua).
local Text = dofile("Tools/regression/actionbars_text_lib.lua")

Text.Assert(Text.Judge("frames", false), { "text.cooldown.size", "text.cooldown.outline", "text.hotkey.size", "text.hotkey.outline" })
print("test-settings-effect-actionbars-text-frames-readable-off: ok")
