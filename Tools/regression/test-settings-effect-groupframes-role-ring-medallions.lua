-- test-settings-effect-groupframes-role-ring-medallions.lua: under medallions, Role rings draw in the portrait's place, live, on party frames with portraits on, and the row is hidden where no ring can stand: party frames with portraits off and raid frames.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local problems = {}
local off, raid = E.RoleRing("medallions", "party", false), E.RoleRing("medallions", "raid")
E.Hidden(off, "party.roleRing", problems)
E.Hidden(raid, "raid.roleRing", problems)
E.Check({ E.RoleRing("medallions", "party", true), off, raid }, { "party.roleRing" }, "group frames Role rings settings effect ok (medallions)", problems)
