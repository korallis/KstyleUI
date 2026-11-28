-- test-actionbars-crest-melee-reach-rogue-wide.lua: the crest reach check (Tools/regression/ranged_reach.lua) for the rogue's Assassination and Subtlety trees in the centred layout: the rail and the vial, Venom's, Premeditation's and Death Mark's procs included, at 5120x1440 and 3840x2160 (test-actionbars-crest-melee-reach-rogue.lua names the rest).
dofile("Tools/regression/ranged_reach.lua").Check({ { 5120, 1440 }, { 3840, 2160 } }, true, { "ROGUE" }, { 1, 3 }, { "crestRail", "crestOrb" })
print("actionbars crest melee reach rogue-wide ok")
