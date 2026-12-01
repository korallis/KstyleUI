-- test-actionbars-crest-badge-order-ranged.lua: every crest piece of the mage's, hunter's and warlock's crest draws below the level badge, except the five-second ring round it, and the crest and the badge draw below the action slots, with bars 1 and 2 joined, at six screens (Tools/regression/crest_badge_order.lua).
dofile("Tools/regression/crest_badge_order.lua").Check(nil, { "MAGE", "HUNTER", "WARLOCK" })
print("actionbars crest badge order ranged ok")
