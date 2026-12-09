-- test-settings-effect-actionbars-text-medallions-readable-off.lua: the bar text rows under Medallions with Readable countdowns off, in each of the consumables bar's three forms, show exactly where they act (the shared scene and its reasons are in actionbars_text_lib.lua). Keybind text outline stays hidden here: the slab outlines every key label itself.
local Text = dofile("Tools/regression/actionbars_text_lib.lua")

Text.Assert(Text.Judge("medallions", false), { "text.cooldown.size", "text.cooldown.outline", "text.hotkey.size" })
print("test-settings-effect-actionbars-text-medallions-readable-off: ok")
