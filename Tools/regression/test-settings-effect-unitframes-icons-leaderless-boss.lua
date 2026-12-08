-- test-settings-effect-unitframes-icons-leaderless-boss.lua: the boss frames show no leader rows, and no value written to one moves what they show, as test-settings-effect-unitframes-icons-leaderless.lua checks the pet.
assert(loadfile("Tools/regression/test-settings-effect-unitframes-icons-leaderless.lua"))("boss")
