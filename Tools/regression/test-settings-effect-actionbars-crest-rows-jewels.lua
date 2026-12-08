-- test-settings-effect-actionbars-crest-rows-jewels.lua: the jewel rows show for exactly the classes whose crest holds jewels (the shared scene and its reasons are in actionbars_crest_rows_lib.lua).
local Rows = dofile("Tools/regression/actionbars_crest_rows_lib.lua")

Rows.Jewels()
print("test-settings-effect-actionbars-crest-rows-jewels: ok")
