-- test-settings-effect-actionbars-crest-rows-shown.lua: where the crest's rows show (Medallions with the crest on, and with bar 1 or bar 2 alone), each acting row acts live as after a reload (the shared scene and its reasons are in actionbars_crest_rows_lib.lua).
local Rows = dofile("Tools/regression/actionbars_crest_rows_lib.lua")

Rows.Assert(Rows.Judge(true), Rows.ACTING)
print("test-settings-effect-actionbars-crest-rows-shown: ok")
