-- test-settings-effect-unitframes-cast-icon-rows-target.lua: on the target cast bar, Icon on the right, Spell icon size and the spell icon's X and Y rows show exactly where the cast bar places the icon by them, as test-settings-effect-unitframes-cast-icon-rows.lua checks the player.
assert(loadfile("Tools/regression/test-settings-effect-unitframes-cast-icon-rows.lua"))("target")
