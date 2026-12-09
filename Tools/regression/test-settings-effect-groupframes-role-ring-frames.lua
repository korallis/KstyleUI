-- test-settings-effect-groupframes-role-ring-frames.lua: under frames, Role rings draw in the portrait's place, live, on party frames with portraits on, and the row is hidden where no ring can stand: party frames with portraits off and raid frames.
local E = dofile("Tools/regression/groupframes_effect_env.lua")

local problems = {}
local off, raid = E.RoleRing("frames", "party", false), E.RoleRing("frames", "raid")
E.Hidden(off, "party.roleRing", problems)
E.Hidden(raid, "raid.roleRing", problems)
E.Check({ E.RoleRing("frames", "party", true), off, raid }, { "party.roleRing" }, "group frames Role rings settings effect ok (frames)", problems)
