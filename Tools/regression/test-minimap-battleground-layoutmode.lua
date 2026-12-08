-- test-minimap-battleground-layoutmode.lua: Layout Mode never writes Blizzard's battleground column: a minimap moved or nudged and Blizzard's own re-anchor while Layout Mode is open leave the column where they find it, and the column takes its place left of the moved map once Layout Mode closes; a map moved to the screen's left or bottom edge, where the column cannot stand beside it on the screen, leaves the column at Blizzard's place; and a profile change that closes Layout Mode while the Minimap module is off still hands Blizzard's place and look back.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local env, K = Checks.Boot("Birg")
local blizzard = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)
Checks.LeftOfMap(env, K, "Birg")

-- Every write KstyleUI makes on the column: one made outside Blizzard's secure code.
local column, writes = env.RightManagedFrameContainer, {}
for _, method in ipairs({ "ClearAllPoints", "SetPoint", "SetAllPoints" }) do
	local original = column[method]
	column[method] = function(self, ...)
		if not env._secure then writes[#writes + 1] = method end
		return original(self, ...)
	end
end
local function Points()
	local out = {}
	for i = 1, column:GetNumPoints() do out[#out + 1] = table.concat({ tostring(select(1, column:GetPoint(i))), tostring(select(3, column:GetPoint(i))), tostring(select(4, column:GetPoint(i))), tostring(select(5, column:GetPoint(i))) }, " ") end
	return table.concat(out, "; ")
end

-- Positive control: out of Layout Mode, Blizzard's re-anchor is followed by KstyleUI's own move, which the recorder sees.
env.ManageFramePositions()
env.RunTimers()
assert(#writes > 0, "positive control: the recorder sees KstyleUI move the column after Blizzard's re-anchor")
for i = #writes, 1, -1 do writes[i] = nil end

assert(K.Layout.Enter(), "Layout Mode opens")
local before = Points()
local key = "minimap.main"
local l, b, w, h = K.Layout.Rect(key)
assert(K.Layout.Update(key, K.Layout.Movement(key, l - 40, b - 30, w, h)), "the minimap's move commits")
env.RunTimers()
assert(#writes == 0, "a minimap moved in Layout Mode: KstyleUI wrote the column (" .. tostring(writes[1]) .. ")")
assert(Points() == before, "a minimap moved in Layout Mode: the column moved from " .. before .. " to " .. Points())
l, b, w, h = K.Layout.Rect(key)
assert(K.Layout.Update(key, K.Layout.Movement(key, l - 1, b, w, h), "nudge:" .. key), "the minimap's nudge commits")
env.RunTimers()
assert(#writes == 0, "a minimap nudged in Layout Mode: KstyleUI wrote the column (" .. tostring(writes[1]) .. ")")
env.ManageFramePositions()
env.RunTimers()
assert(#writes == 0, "Blizzard's re-anchor in Layout Mode: KstyleUI wrote the column (" .. tostring(writes[1]) .. ")")
Checks.AtBlizzard(env, "Blizzard's re-anchor in Layout Mode")

K.Layout.Exit(true)
env.RunTimers()
Checks.BesideMap(env, K, "Layout Mode closed after the minimap moved")

-- Move(x, y): the minimap moved in Layout Mode to x, y (root units) and Layout Mode closed.
local function Move(x, y)
	assert(K.Layout.Enter(), "Layout Mode opens")
	local _, _, width, height = K.Layout.Rect(key)
	assert(K.Layout.Update(key, K.Layout.Movement(key, x, y, width, height)), "the minimap's move commits")
	K.Layout.Exit(true)
	env.RunTimers()
end
local home = { K.Layout.Rect(key) }
Move(0, home[2])
Checks.AtBlizzard(env, "the map at the screen's left edge")
env.ManageFramePositions()
env.RunTimers()
Checks.AtBlizzard(env, "the map at the screen's left edge, after Blizzard's re-anchor")
Move(home[1], 0)
Checks.AtBlizzard(env, "the map at the screen's bottom edge")
Move(home[1], home[2])
Checks.BesideMap(env, K, "the map moved back")

-- A profile change closes Layout Mode without Layout.Exit; with the Minimap module off the column still goes back.
Battleground.Capture(env, 7, 50)
Checks.Styled(env, K, blizzard, "Birg with a capture bar")
assert(K.Store.CreateProfile("Stock"), "a fresh profile")
assert(K.Layout.Enter(), "Layout Mode opens")
assert(K.Modules.Disable("Minimap"), "the Minimap module turns off")
env.RunTimers()
assert(K.Store.SetProfile("Stock"), "the fresh profile is chosen")
env.RunTimers()
assert(not K.Layout.IsActive(), "the profile change closed Layout Mode")
Checks.AtBlizzard(env, "a profile change closed Layout Mode with the Minimap module off")
Checks.Plain(env, K, blizzard, "a profile change closed Layout Mode with the Minimap module off")
Checks.CapturePlain(env, blizzard, "a profile change closed Layout Mode with the Minimap module off")
Checks.NoErrors(env, K, "Layout Mode")
print("minimap battleground layout mode ok: the column stays put while Layout Mode is open and moves when it closes")
