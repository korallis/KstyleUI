-- test-hud-bar-shapes-raid.lua: under Frames at 2560x1440 with bars 1 and 2 in two rows, in a raid of 21 and of 25 with a focus set, the focus frame and its debuffs stand clear of the raid card whichever layout the player chose and whatever role the raid assigned, and the HUD's fit counts that card at the size it draws.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- The ask: at 2560x1440 with two-row bars 1 and 2, a raid of 21 to 25 with a focus draws the focus frame clear of the raid
-- frames. The raid card follows the assigned role, not the layout: an assigned healer's raid frames are 20 units wider on
-- any layout, so the DPS and Tank layouts get the wide card too and a non-healer on Healer gets the narrow one. A raid of
-- 21 shows the fifth group, so its card is as tall as a raid of 25's. A healer's card at size 0.890625 drew 741 pixels
-- wide where the fit, rounding the whole width once, counted 740. The Restoration druid reads as a healer before any
-- assignment, so the raid assigning it the healer role changes the card without changing the player's role, and the HUD
-- must still size itself again, smaller while it heals and back to its earlier size once the raid assigns another role.
local checked = 0
local function Run(layout, steps)
	local first = steps[1]
	local env, K = Raid.New(2560, 1440, layout, first[1], first[2])
	local sizes = {}
	for i, step in ipairs(steps) do
		local role, members = step[1], step[2]
		if i > 1 then
			if role ~= steps[i - 1][1] then Raid.SetRole(env, role) end
			if members ~= steps[i - 1][2] then Raid.SetMembers(env, members) end
		end
		sizes[i] = Raid.Check(env, K, "Frames, " .. layout .. " layout, assigned " .. role:lower() .. ", bars 1 and 2 in two rows at 2560x1440 in a raid of " .. members)
		checked = checked + 1
	end
	return sizes
end

Run("DPS", { { "HEALER", 21 }, { "HEALER", 25 } })
Run("Tank", { { "HEALER", 25 }, { "HEALER", 21 } })
local druid = Run("Healer", { { "NONE", 21 }, { "HEALER", 21 }, { "HEALER", 25 }, { "DAMAGER", 25 } })
assert(druid[2] < druid[1], "Healer layout: the HUD must shrink from " .. druid[1] .. " when the raid assigns the Restoration druid the healer role, took " .. druid[2])
assert(druid[4] == druid[1], "Healer layout: the HUD must return to " .. druid[1] .. " when the raid assigns the druid the damage role, took " .. druid[4])
print("hud bar shapes raid ok: the focus and its debuffs stand clear of the raid card in " .. checked .. " raids at 2560x1440 with two-row bars")
