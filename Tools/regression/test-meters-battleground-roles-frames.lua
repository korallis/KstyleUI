-- test-meters-battleground-roles-frames.lua: test-meters-battleground-roles.lua under the Frames HUD style, in its own file so neither stays over its CPU budget.
rawset(_G, "BATTLEGROUND_STYLE", "frames")
dofile("Tools/regression/test-meters-battleground-roles.lua")
