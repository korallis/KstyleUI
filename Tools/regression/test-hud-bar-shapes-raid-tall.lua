-- test-hud-bar-shapes-raid-tall.lua: under Frames on 16:10 screens with bars 1 and 2 in two rows, in a full raid with a focus set, the focus frame and its debuffs stand clear of the raid card and the HUD's fit counts that card at the size it draws.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- The fit counted the raid frames at 401 units, but a raid of 21 to 25 draws its card about 505 tall, so with two-row bars
-- 1 and 2 the focus frame stood 11 units inside that card at 2560x1600, and 41 for an assigned healer at 3456x2234.
local RAIDS = {
	{ 2560, 1600, "DPS", "DAMAGER", 25 },
	{ 3456, 2234, "Healer", "HEALER", 25 },
}

for _, case in ipairs(RAIDS) do
	local width, height, layout, role, members = case[1], case[2], case[3], case[4], case[5]
	local env, K = Raid.New(width, height, layout, role, members)
	Raid.Check(env, K, "Frames, " .. layout .. " layout, assigned " .. role:lower() .. ", bars 1 and 2 in two rows at " .. width .. "x" .. height .. " in a raid of " .. members)
end
print("hud bar shapes raid tall ok: the focus and its debuffs stand clear of the raid card in " .. #RAIDS .. " raids on 16:10 screens with two-row bars")
