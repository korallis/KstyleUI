-- test-layout-roles-frozen-applied.lua: Setup.Apply with every module loaded leaves the DPS, Tank, Healer and Light setups at 1920x1080, under the style each applies with and after a switch to the other, exactly as fixtures/roles-frozen.tsv recorded them on origin/staging before the Birg layout was built (birg_dump.lua's applied blocks: every element's live K.Layout.Get and Layout.Rect, the saved positions, the profile, the Edit Mode layouts), so a change made for Birg that moves a role through the live layout path fails here and names the block it moved.
local Dump = dofile("Tools/regression/birg_dump.lua")

local count = Dump.Check("applied")
assert(count == 8, "four layouts applied and switched make eight blocks, got " .. count)
print("roles frozen: " .. count .. " applied blocks of DPS, Tank, Healer and Light match fixtures/roles-frozen.tsv")
