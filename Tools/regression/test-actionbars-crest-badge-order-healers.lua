-- test-actionbars-crest-badge-order-healers.lua: every crest piece of the priest's, druid's and shaman's crest draws below the level badge, except the five-second ring round it, and the crest and the badge draw below the action slots, with bars 1 and 2 joined, at six screens (Tools/regression/crest_badge_order.lua).
dofile("Tools/regression/crest_badge_order.lua").Check(nil, { "PRIEST", "DRUID", "SHAMAN" })
print("actionbars crest badge order healers ok")
