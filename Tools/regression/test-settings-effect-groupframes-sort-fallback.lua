-- test-settings-effect-groupframes-sort-fallback.lua: with FrameSort not loaded, a raid Sort by saved as FrameSort lays the raid out as its fallback, groups side by side (Settings.Get), so Merge groups, Groups per row, Centre groups and Close up empty groups show and act, live and written in combat, and Frames per column, which only one block of members uses, hides and changes nothing (round 4 G1).
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

-- Six players in groups 1 and 3, so group 2 is an empty group between two with members: Close up empty groups and
-- Centre groups both move group 3, Merge groups runs the six on in one block and Groups per row stacks the groups.
local RAID = {}
for i, class in ipairs({ "WARRIOR", "PRIEST", "MAGE", "DRUID", "ROGUE", "HUNTER" }) do
	RAID[i] = { name = "Raider" .. i, class = class, role = i == 1 and "TANK" or (i == 2 or i == 4) and "HEALER" or "DAMAGER",
		group = i <= 3 and 1 or 3, health = 50 + i * 5, maxHealth = 100 }
end
local SIDE_BY_SIDE = { "raid.merge", "raid.groupsPerRow", "raid.center", "groups.hideEmpty" }
local ONE_BLOCK = { "raid.unitsPerColumn" }

local keys = {}
for _, list in ipairs({ SIDE_BY_SIDE, ONE_BLOCK }) do
	for _, key in ipairs(list) do keys[#keys + 1] = key end
end
local results = Effect.Exact({
	module = E.MODULE, resolved = true, label = "raid of 6 in groups 1 and 3, Sort by saved as FrameSort without FrameSort, under frames",
	boot = E.Boot("raid", RAID), profile = E.Profile("frames", { raid = { sortBy = "FRAMESORT" } }),
	control = "raid.spacing", keys = keys, combat = true, observe = E.Order,
})
local problems = Effect.Covered(results, SIDE_BY_SIDE)
for _, key in ipairs(ONE_BLOCK) do
	local verdict = results[2] and results[2].keys[key] or results[1].keys[key]
	local shown = verdict and verdict.shown or "not judged"
	if shown ~= "hidden" then problems[#problems + 1] = key .. " is " .. shown .. ", but the raid's groups sit side by side" end
end
E.Check(results, {}, "group frames raid rows follow a saved FrameSort sort's fallback", problems)
