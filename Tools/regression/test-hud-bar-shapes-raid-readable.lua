-- test-hud-bar-shapes-raid-readable.lua: under Frames at 2560x1440 with bars 1 and 2 in two rows, in a raid of 21 to 25 with a focus set, the focus frame and its debuffs stand clear of the raid card with the Readable look, the HUD's fit counts the card at the size it draws, and going back to the Forged look gives back the earlier size.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- The captain chose to cover the built-in settings that draw 44-unit raid rows instead of 36. The Readable look raises
-- the raid rows to 44, and at the size an assigned healer's default card takes, that taller card's top sat on the focus
-- frame. Turning the look back off must give back the size the HUD had before.
local env, K = Raid.New(2560, 1440, "DPS", "HEALER", 21)
local function Check(members, look)
	return Raid.Check(env, K, "Frames, DPS layout, assigned healer, the " .. look .. " look, bars 1 and 2 in two rows at 2560x1440 in a raid of " .. members)
end
local before = Check(21, "Forged")
assert(K.Setup.Looks.Apply("Readable"), "the Readable look must apply")
env.RunTimers()
Check(21, "Readable")
Raid.SetMembers(env, 25)
Check(25, "Readable")
assert(K.Setup.Looks.Apply("Forged"), "the Forged look must apply")
env.RunTimers()
local after = Check(25, "Forged")
assert(after == before, "going back to the Forged look must give back the size " .. before .. ", took " .. after)
print("hud bar shapes raid readable ok: the focus and its debuffs stand clear of the raid card at 2560x1440 with two-row bars under the Readable look")
