-- test-actionbars-crest-melee-reach-rogue-1440.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the rogue's Assassination and Subtlety trees in the centred layout: the rail and the vial, Venom's, Premeditation's and Death Mark's procs included, at 2560x1440 and 3440x1440 (test-actionbars-crest-melee-reach-rogue.lua names the rest).
dofile("Tools/regression/ranged_reach.lua").Check({ { 2560, 1440 }, { 3440, 1440 } }, true, { "ROGUE" }, { 1, 3 }, { "crestRail", "crestOrb" })
print("actionbars crest melee reach rogue-1440 ok")
