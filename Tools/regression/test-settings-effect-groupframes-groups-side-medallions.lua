-- test-settings-effect-groupframes-groups-side-medallions.lua: each Show group row hides and shows its raid group's members, live and written in combat, in a raid of ten over all eight groups with groups side by side, under medallions; a fresh load draws the same as the live write.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

E.Check({ E.Groups("medallions", "GROUP", "groups side by side") }, E.Keys("groups.show", 1, 8), "group frames Show group settings effect ok (groups side by side, medallions)")
