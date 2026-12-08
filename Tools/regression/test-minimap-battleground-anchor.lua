-- test-minimap-battleground-anchor.lua: a battleground column whose anchor KstyleUI cannot read (secret offsets, or no anchor at all) stays where Blizzard put it in Birg, through a flag taken, and the Minimap module off leaves Blizzard's anchor exactly as it was.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local function Case(what, Answer)
	local env, K = Checks.Boot(nil)
	local column = env.RightManagedFrameContainer
	local read = column.GetPoint
	local function Stock()
		local point, relativeTo, relativePoint, x, y = read(column, 1)
		return column:GetNumPoints() == 1 and point == "TOPRIGHT" and relativeTo == env.UIParent and relativePoint == "TOPRIGHT"
			and x == Battleground.RIGHT and y == Battleground.TOP
	end
	column.GetPoint = function(self, i) return Answer(env, read(self, i)) end
	Battleground.Apply(env, K, "Birg", "medallions")
	Battleground.Enter(env)
	env.RunTimers()
	assert(Stock(), what .. ": KstyleUI moved a column whose anchor it cannot read")
	Checks.Prime(env, K)
	assert(Stock(), what .. ": KstyleUI moved a column whose anchor it cannot read after a flag was taken")
	K.Modules.Disable("Minimap")
	env.RunTimers()
	assert(Stock(), what .. ": the Minimap module off left the column off Blizzard's anchor")
	Checks.NoErrors(env, K, what)
end

Case("secret offsets", function(env, point, relativeTo, relativePoint, x, y)
	return point, relativeTo, relativePoint, env.Secret(x), env.Secret(y)
end)
collectgarbage("collect")
Case("no anchor", function() return nil end)
print("minimap battleground anchor ok: an anchor KstyleUI cannot read keeps the column at Blizzard's place")
