-- test-hud-bar-shapes-raid-ties.lua: under Frames at 1920x1200 with bars 1 and 2 in two rows and Interface size 0.7875, in a raid of 25 with a focus set, the HUD's fit counts the raid card's parts that land on exactly half a pixel at their larger pixel, so it counts the card no smaller than it draws, and the focus frame and its debuffs stand clear of the card.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- At 1920x1200 and size 0.7875 one unit is 0.875 pixels, so a 116-unit tile is 101.5 pixels, a 36-unit row 31.5 and the
-- card's 60 units of pad, cap and gap 52.5. Counted at their larger pixel, four 102-pixel tiles, three 11-pixel group
-- gaps and 35 pixels of pad make the card 476 pixels wide, and two lines of five 32-pixel rows 8 pixels apart, an
-- 11-pixel group gap and 53 pixels of pad, cap and gap make it 448 tall. Rounding the raw products lands just under the
-- half on these and counts 472 by 437 while Group Frames draws 476 by 448, so the fit could pass a size at which the
-- drawn card already reaches the focus frame. The game's float arithmetic may draw a half-pixel part either way, so
-- the drawn card may be smaller than the fit, never larger.
local env, K = Raid.New(1920, 1200, "DPS", "NONE", 25)
K.Options.Write("Appearance", "uiScaleAuto", false)
K.Options.Write("Appearance", "uiScale", 0.7875)
env.RunTimers()
assert(K.Scale.AppliedUserScale() == 0.7875, "the HUD must take Interface size 0.7875, took " .. K.Scale.AppliedUserScale())
Raid.Check(env, K, "Frames, DPS layout, no assigned role, Interface size 0.7875, bars 1 and 2 in two rows at 1920x1200 in a raid of 25", { 476, 448 })
print("hud bar shapes raid ties ok: the fit counts the raid card no smaller than drawn where its parts land on half a pixel at 1920x1200")
