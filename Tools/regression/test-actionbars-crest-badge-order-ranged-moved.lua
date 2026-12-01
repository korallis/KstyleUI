-- test-actionbars-crest-badge-order-ranged-moved.lua: every crest piece of the mage's, hunter's and warlock's crest draws below the level badge, except the five-second ring round it, and the crest and the badge draw below the action slots, with bar 2 moved up out of line, at six screens (Tools/regression/crest_badge_order.lua).
dofile("Tools/regression/crest_badge_order.lua").Check("moved", { "MAGE", "HUNTER", "WARLOCK" })
print("actionbars crest badge order ranged moved ok")
