-- test-actionbars-crest-badge-order-healers-slab.lua: every crest piece of the priest's, druid's and shaman's crest draws below the level badge, except the five-second ring round it, and the crest and the badge draw below the action slots, with the Medallions slab off, at six screens (Tools/regression/crest_badge_order.lua).
dofile("Tools/regression/crest_badge_order.lua").Check("slab", { "PRIEST", "DRUID", "SHAMAN" })
print("actionbars crest badge order healers slab ok")
