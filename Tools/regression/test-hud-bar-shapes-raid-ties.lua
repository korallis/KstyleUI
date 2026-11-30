-- test-hud-bar-shapes-raid-ties.lua: under Frames at 1920x1200 with bars 1 and 2 in two rows and Interface size 0.7875, in a raid of 25 with a focus set, the HUD's fit counts the raid card at the size it draws where its tiles and rows land on exactly half a pixel, and the focus frame and its debuffs stand clear of the card.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- At 1920x1200 and size 0.7875 one unit is 0.875 pixels, so a 116-unit tile is 101.5 pixels and a 36-unit row 31.5.
-- Group Frames drew them at 102 and 32, while the fit's own arithmetic landed just under the half and counted 101 and
-- 31: a card 4 pixels narrower and 11 shorter than the one drawn, so the fit could pass a size at which the drawn card
-- already reaches the focus frame.
local env, K = Raid.New(1920, 1200, "DPS", "NONE", 25)
K.Options.Write("Appearance", "uiScaleAuto", false)
K.Options.Write("Appearance", "uiScale", 0.7875)
env.RunTimers()
assert(K.Scale.AppliedUserScale() == 0.7875, "the HUD must take Interface size 0.7875, took " .. K.Scale.AppliedUserScale())
Raid.Check(env, K, "Frames, DPS layout, no assigned role, Interface size 0.7875, bars 1 and 2 in two rows at 1920x1200 in a raid of 25")
print("hud bar shapes raid ties ok: the fit counts the raid card as drawn where its parts land on half a pixel at 1920x1200")
