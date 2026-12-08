-- test-settings-effect-actionbars-crest-rows-hidden.lua: where the crest's rows hide (Medallions with the crest off or bars 1 and 2 off, and Frames), each is hidden and no value written to it changes the screen (the shared scene and its reasons are in actionbars_crest_rows_lib.lua).
local Rows = dofile("Tools/regression/actionbars_crest_rows_lib.lua")

Rows.Assert(Rows.Judge(false), {})
print("test-settings-effect-actionbars-crest-rows-hidden: ok")
