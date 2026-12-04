-- test-birg-consumables.lua: the Birg layout shows the consumables bar (the owner, 2026-12-04: it must not hide), never faded, at its own place and clear of the HUD at 1920x1080 and 2560x1440, Centred and Spread (birg_consumables_lib.lua).
dofile("Tools/regression/birg_consumables_lib.lua")({ { 1920, 1080 }, { 2560, 1440 } })
