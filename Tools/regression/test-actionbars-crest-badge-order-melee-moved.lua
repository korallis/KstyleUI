-- test-actionbars-crest-badge-order-melee-moved.lua: every crest piece of the warrior's, paladin's and rogue's crest draws below the level badge, except the five-second ring round it, and the crest and the badge draw below the action slots, with bar 2 moved up out of line, at six screens (Tools/regression/crest_badge_order.lua).
dofile("Tools/regression/crest_badge_order.lua").Check("moved", { "WARRIOR", "PALADIN", "ROGUE" })
print("actionbars crest badge order melee moved ok")
