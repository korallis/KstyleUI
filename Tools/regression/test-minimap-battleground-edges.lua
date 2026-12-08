-- test-minimap-battleground-edges.lua: with every frame's real rect (the stub's anchored-rect solver, on in battleground_env), the column stands left of the map only where everything it shows lands on the screen: a carrier's faction icon below the screen's bottom edge, a shown carrier's cast bar icon past its left edge (counted with Blizzard's interrupt shield, from the carrier's own rect, before any cast starts, since a cast shows with no re-anchor and a hidden cast bar may have no rect to read, unless Blizzard's cast bars are off), the objective tracker's header riding in the column (drawn or not), and a capture bar that grows in place each leave it at Blizzard's place, while the same moves without them keep it beside the map.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local KEY = "minimap.main"

-- AtBirg(env, what): the column stands at Birg's corner, anchored to UIParent's bottom left. With no carrier showing
-- there is no faction icon, so BesideMap, which measures the icons too, does not apply.
local function AtBirg(env, what)
	local _, relativeTo, relativePoint = env.RightManagedFrameContainer:GetPoint(1)
	assert(relativeTo == env.UIParent and relativePoint == "BOTTOMLEFT", what .. ": the column is not at Birg's corner")
end

-- Move(env, K, x, y): the minimap moved in Layout Mode to x, y (root units) and Layout Mode closed.
local function Move(env, K, x, y)
	assert(K.Layout.Enter(), "Layout Mode opens")
	local _, _, width, height = K.Layout.Rect(KEY)
	assert(K.Layout.Update(KEY, K.Layout.Movement(KEY, x, y, width, height)), "the minimap's move commits")
	K.Layout.Exit(true)
	env.RunTimers()
end

-- Carriers: two flags without pets; the faction icon and the cast icon reach past the carrier.
do
	local env, K = Checks.Boot("Birg")
	Battleground.Enter(env)
	for i = 1, 2 do Battleground.Flag(env, i, true, false) end
	env.RunTimers()
	-- Positive control: the solver is on, so GetRect answers where a carrier stands, not a box at the origin.
	local left = env.ArenaEnemyMatchFrame1:GetRect()
	assert(left > 0 and math.abs(left - env.ArenaEnemyMatchFrame1:GetLeft()) < 0.01, "positive control: GetRect answers a box at the origin, not where carrier 1 stands")
	local home = { K.Layout.Rect(KEY) }
	Move(env, K, home[1], 135)
	Checks.BesideMap(env, K, "the map at y 135, every faction icon on the screen")
	Move(env, K, home[1], 85)
	Checks.AtBlizzard(env, "the map at y 85, where carrier 2's faction icon would leave the screen's bottom")
	Move(env, K, home[1], home[2])
	Checks.BesideMap(env, K, "the map back home")
	-- A cast shows by itself, with no re-anchor (Deprecated_ArenaUI.lua:348), so the column keeps room for each shown
	-- carrier's cast bar and its icon before any cast starts. A cast bar Blizzard has not shown yet may have no rect to
	-- read, so here the hidden bars and icons answer none: the room comes from the carrier's own rect.
	for i = 1, 2 do
		local bar = env["ArenaEnemyMatchFrame" .. i .. "CastingBar"]
		for _, object in ipairs({ bar, bar.Icon }) do
			local getRect = object.GetRect
			object.GetRect = function(self, ...)
				if not self:IsVisible() then return nil end
				return getRect(self, ...)
			end
		end
	end
	local cast = env.ArenaEnemyMatchFrame1CastingBar
	cast:Show()
	env.RunTimers()
	Checks.BesideMap(env, K, "carrier 1 casting with the map home")
	assert(cast.Icon:GetLeft() >= 0, "carrier 1's cast icon left the screen with the map home")
	cast:Hide()
	Move(env, K, 272, home[2])
	Checks.AtBlizzard(env, "the map at x 272, where a cast's icon would pass the screen's left edge")
	cast:Show()
	env.RunTimers()
	Checks.AtBlizzard(env, "carrier 1 casting with the map at x 272")
	assert(cast.Icon:GetLeft() >= 0, "carrier 1's cast icon left the screen with the map at x 272")
	cast:Hide()
	-- Positive control: with Blizzard's cast bars turned off (showArenaEnemyCastbar), which then never show
	-- (CastingBarFrame.lua:276-278), the carriers alone fit at x 272.
	for i = 1, 2 do env["ArenaEnemyMatchFrame" .. i .. "CastingBar"].showCastbar = false end
	env.ManageFramePositions()
	env.RunTimers()
	Checks.BesideMap(env, K, "the map at x 272 with Blizzard's cast bars off")
	-- Blizzard's interrupt shield, which an uninterruptible cast shows (CastingBarFrame.lua:912-914; these cast bars ask
	-- for it, Deprecated_ArenaUI.lua:240), reaches 25 left of the cast bar, 4 past its icon. With the cast bars still off,
	-- the map moves to where the column's right edge stands 257 from the screen's left, so the icon (255 left of that edge)
	-- would clear the screen by 2 units and the shield (259) would not; with the cast bars on, the column keeps Blizzard's
	-- place, and the shield an uninterruptible cast shows stays on the screen.
	local k = K.Scale.Root():GetEffectiveScale() / env.UIParent:GetEffectiveScale()
	Move(env, K, 272 + (257 - env.RightManagedFrameContainer:GetRight()) / k, home[2])
	Checks.BesideMap(env, K, "the map moved for the shield's case, Blizzard's cast bars off")
	local edge = env.RightManagedFrameContainer:GetRight()
	assert(edge >= 255 and edge < 259, "the shield's case needs the column's right edge between 255 and 259, not " .. edge)
	for i = 1, 2 do env["ArenaEnemyMatchFrame" .. i .. "CastingBar"].showCastbar = true end
	env.ManageFramePositions()
	env.RunTimers()
	Checks.AtBlizzard(env, "the map where a cast's icon would clear the screen's left edge but its shield would not")
	cast:Show()
	cast.BorderShield:Show()
	env.RunTimers()
	assert(cast.Icon:GetLeft() >= 0 and cast.BorderShield:GetLeft() >= 0, "carrier 1's uninterruptible cast left the screen")
	cast.BorderShield:Hide()
	cast:Hide()
	-- In an arena Blizzard shows no faction icon, and the shield reaches 8 below the carrier (42 tall, centred 3 under
	-- the carrier's middle), 2 past Birg's backing. With the cast bars off, the map moves down to where the lowest carrier
	-- clears the screen's bottom by 7 units, so its backing does by 1; with them on, the column keeps Blizzard's place.
	for i = 1, 2 do
		env["ArenaEnemyMatchFrame" .. i .. "PVPIcon"]:Hide()
		env["ArenaEnemyMatchFrame" .. i .. "CastingBar"].showCastbar = false
	end
	Move(env, K, home[1], home[2])
	Move(env, K, home[1], home[2] + (7 - env.ArenaEnemyMatchFrame2:GetBottom()) / k)
	Checks.BesideMap(env, K, "the map moved for the shield's depth, Blizzard's cast bars off")
	local low = env.ArenaEnemyMatchFrame2:GetBottom()
	assert(low >= 6 and low < 8, "the shield's depth needs carrier 2's bottom between 6 and 8, not " .. low)
	for i = 1, 2 do env["ArenaEnemyMatchFrame" .. i .. "CastingBar"].showCastbar = true end
	env.ManageFramePositions()
	env.RunTimers()
	Checks.AtBlizzard(env, "the map where carrier 2 clears the screen's bottom but its cast's shield would not")
	for i = 1, 2 do env["ArenaEnemyMatchFrame" .. i .. "PVPIcon"]:Show() end
	Checks.NoErrors(env, K, "the carriers' edges")
end
collectgarbage("collect")

-- The objective tracker riding in the column, with no flag or capture bar showing.
do
	local env, K = Checks.Boot("Birg")
	Battleground.Enter(env)
	local tracker = Battleground.Tracker(env)
	env.ManageFramePositions()
	env.RunTimers()
	local home = { K.Layout.Rect(KEY) }
	AtBirg(env, "the tracker in the column, the map home")
	Move(env, K, 0, home[2])
	Checks.AtBlizzard(env, "the map at the screen's left edge, where the tracker's header would leave the screen")
	-- A header that draws nothing of its own still shows: its frame counts.
	for _, region in ipairs({ tracker.Header:GetRegions() }) do region:Hide() end
	env.ManageFramePositions()
	env.RunTimers()
	Checks.AtBlizzard(env, "the tracker's header drawing nothing, the map at the screen's left edge")
	Checks.NoErrors(env, K, "the tracker")
end
collectgarbage("collect")

-- A capture bar that grows in place: Blizzard's update changes only its scale, which marks no layout dirty.
do
	local env, K = Checks.Boot("Birg")
	Battleground.Enter(env)
	Battleground.Capture(env, 9, 50)
	env.RunTimers()
	local home = { K.Layout.Rect(KEY) }
	Move(env, K, 300, home[2])
	AtBirg(env, "a capture bar at its first size, the map at x 300")
	Battleground.Capture(env, 9, 51, 2)
	env.RunTimers()
	Checks.AtBlizzard(env, "the capture bar grown to twice its size, past the screen's left edge")
	Checks.NoErrors(env, K, "the capture bar's growth")
end
print("minimap battleground edges ok: the column keeps Blizzard's place wherever what it shows would leave the screen")
