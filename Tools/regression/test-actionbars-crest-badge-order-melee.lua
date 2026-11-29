-- test-actionbars-crest-badge-order-melee.lua: every crest piece of the warrior's, paladin's and rogue's crest draws below the level badge, except the five-second ring round it, and the crest and the badge draw below the action slots, with bars 1 and 2 joined, at six screens (Tools/regression/crest_badge_order.lua).
dofile("Tools/regression/crest_badge_order.lua").Check(nil, { "WARRIOR", "PALADIN", "ROGUE" })
print("actionbars crest badge order melee ok")
