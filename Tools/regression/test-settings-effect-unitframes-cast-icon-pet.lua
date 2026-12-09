-- test-settings-effect-unitframes-cast-icon-pet.lua: on the pet cast bar, the Spell icon row shows exactly where the cast bar can draw the spell's icon, as test-settings-effect-unitframes-cast-icon.lua checks the player and target.
assert(loadfile("Tools/regression/test-settings-effect-unitframes-cast-icon.lua"))("pet")
