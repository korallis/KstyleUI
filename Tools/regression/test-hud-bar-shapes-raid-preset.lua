-- test-hud-bar-shapes-raid-preset.lua: under Frames at 2560x1440 with bars 1 and 2 in two rows, in a raid of 21 to 25 with a focus set, the focus frame and its debuffs stand clear of the raid card with Group Frames' Healer raid preset in either role, the HUD's fit counts the card at the size it draws, and going back to the Compact preset gives back the earlier size.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- Group Frames' Healer raid preset draws 128 by 44 tiles, so a damage dealer's card grows and its lower edge reached
-- down onto the focus frame. The preset's width replaces the healer role's 136, so an assigned healer keeps the
-- preset's narrower tiles. Going back to the Compact preset must give back the size the HUD had before.
local env, K = Raid.New(2560, 1440, "Tank", "DAMAGER", 25)
local function Check(role, members, preset)
	local label = "Frames, Tank layout, assigned " .. role .. ", the " .. preset .. " raid preset, bars 1 and 2 in two rows at 2560x1440 in a raid of " .. members
	if preset == "Healer" then
		local width, height = Raid.Tile(env)
		assert(math.abs(width - 128) < 1 and math.abs(height - 44) < 1, string.format("%s: the preset must draw 128 by 44 tiles, drew %.2f by %.2f", label, width, height))
	end
	return Raid.Check(env, K, label)
end
local before = Check("damager", 25, "Compact")
K.Options.Write("GroupFrames", "presets.raid", "Healer")
env.RunTimers()
Check("damager", 25, "Healer")
Raid.SetRole(env, "HEALER")
Check("healer", 25, "Healer")
Raid.SetMembers(env, 21)
Check("healer", 21, "Healer")
Raid.SetRole(env, "DAMAGER")
K.Options.Write("GroupFrames", "presets.raid", "Compact")
env.RunTimers()
local after = Check("damager", 21, "Compact")
assert(after == before, "going back to the Compact raid preset must give back the size " .. before .. ", took " .. after)
print("hud bar shapes raid preset ok: the focus and its debuffs stand clear of the raid card at 2560x1440 with two-row bars under the Healer raid preset")
