-- test-settings-effect-unitframes-cast-rows-off-pet.lua: on the pet, the cast bar rows that follow the cast bar's layout show the same with Unit Frames off as on and agree with the settings preview, as test-settings-effect-unitframes-cast-rows-off.lua checks the player and target.
assert(loadfile("Tools/regression/test-settings-effect-unitframes-cast-rows-off.lua"))("pet")
