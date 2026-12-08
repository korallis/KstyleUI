-- test-minimap-battleground.lua: in the Birg layout Blizzard's battleground column (capture bars, flag carriers) stands left of the map below the durability doll, in Birg's faces, bars and backing, which come back over Blizzard's own updates (in combat, once combat ends); Blizzard's re-anchor in combat wins until combat ends, and no hook of KstyleUI's makes a protected call from Blizzard's updates; the Minimap module off hands back Blizzard's place and look; a client without the column raises nothing. -switch covers leaving Birg, -layouts the other layouts, -screens every screen, scale and meter config, -capture the capture bars, -layoutmode Layout Mode, -anchor an unreadable anchor, -idle the hooks while off, -leaving leaving Birg in combat or Layout Mode, -waiting Blizzard's changes in combat or Layout Mode, -frames Birg under the Frames HUD style.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local function Journey()
	local env, K = Checks.Boot("Birg")
	local blizzard, Untouched, Rebase = Checks.Guard(env)
	Battleground.Enter(env)
	local damageBefore = { Battleground.Rect(K, "meters.damage") }
	Checks.Prime(env, K)
	Checks.LeftOfMap(env, K, "Birg 1920x1080")
	Checks.Styled(env, K, blizzard, "Birg")
	assert(table.concat(damageBefore, ",") == table.concat({ Battleground.Rect(K, "meters.damage") }, ","), "the damage meter moved")
	Untouched("Birg")

	-- Blizzard's own updates put its bar and colours back; Birg's come back over them. A carrier Blizzard cannot see
	-- stays grey, and keeps Birg's flat bar through the update that resets only its mana bar's texture.
	Battleground.Update(env, 1)
	Checks.Styled(env, K, blizzard, "after Blizzard updates carrier 1")
	Battleground.Lock(env, 1)
	Battleground.Update(env, 1)
	for _, bar in ipairs({ "HealthBar", "ManaBar" }) do
		local what = "an unseen carrier's " .. bar
		Checks.Colour(env["ArenaEnemyMatchFrame1" .. bar], { 0.5, 0.5, 0.5 }, what)
		assert(env["ArenaEnemyMatchFrame1" .. bar]:GetStatusBarTexture():GetTexture() == (K.Tokens.Texture("barFlat")), what .. " keeps Blizzard's bar after Blizzard's update")
	end
	Battleground.Unlock(env, 1)
	Battleground.Update(env, 1)
	Checks.Styled(env, K, blizzard, "carrier 1 seen again")

	-- Draw on first show: the backing of a carrier first shown now draws every texture.
	Battleground.Flag(env, 3, true)
	env.RunTimers()
	Checks.Valid(Checks.Backing(env, env.ArenaEnemyMatchFrame3, blizzard), "carrier 3")
	Battleground.Flag(env, 3, false)

	-- Combat: Blizzard's secure re-anchor puts the column back under the map, KstyleUI makes no protected call, the
	-- bars Blizzard updates keep Blizzard's colours until combat ends, and then the column returns left of the map and
	-- the bars take Birg's look again.
	local blocked = Birg.Protect(env)
	local planted = false
	env.hooksecurefunc(env.ArenaEnemyMatchFrame1HealthBar, "SetStatusBarColor", function()
		if planted then
			planted = false
			env.RightManagedFrameContainer:SetPoint("TOPRIGHT", env.UIParent, "TOPRIGHT", 0, 0)
		end
	end)
	Rebase()
	env.SetCombat(true)
	env.RightManagedFrameContainer:SetPoint("TOPRIGHT", env.UIParent, "TOPRIGHT", 0, 0)
	assert(#blocked == 1, "positive control: Birg.Protect records an addon move of the column in combat")
	for i = #blocked, 1, -1 do blocked[i] = nil end
	planted = true
	Battleground.Update(env, 1)
	assert(#blocked >= 1, "positive control: Birg.Protect records an addon move of the column from a post-hook on Blizzard's bar update in combat")
	for i = #blocked, 1, -1 do blocked[i] = nil end
	env.ManageFramePositions()
	Battleground.Flag(env, 2, false)
	Battleground.Flag(env, 2, true)
	env.RunTimers()
	assert(#blocked == 0, "a protected call in combat: " .. tostring(blocked[1]))
	Checks.AtBlizzard(env, "a flag taken in combat")
	Battleground.Update(env, 1)
	assert(#blocked == 0, "a protected call from KstyleUI's bar hooks in combat: " .. tostring(blocked[1]))
	Checks.Colour(env.ArenaEnemyMatchFrame1HealthBar, { 0, 1, 0 }, "carrier 1's health, updated by Blizzard in combat,")
	env.SetCombat(false)
	env.RunTimers()
	assert(#blocked == 0, "a protected call at combat's end: " .. tostring(blocked[1]))
	Checks.LeftOfMap(env, K, "after combat")
	Checks.Styled(env, K, blizzard, "after combat")
	Checks.NoErrors(env, K, "combat")

	-- The Minimap module off: Blizzard's place and look, through Blizzard's next re-anchor too.
	K.Modules.Disable("Minimap")
	env.RunTimers()
	Checks.AtBlizzard(env, "Minimap off")
	Checks.Plain(env, K, blizzard, "Minimap off")
	env.ManageFramePositions()
	Checks.AtBlizzard(env, "Minimap off after Blizzard's re-anchor")
	K.Modules.Enable("Minimap")
	env.RunTimers()
	Checks.LeftOfMap(env, K, "Minimap on again")
	Checks.Styled(env, K, blizzard, "Minimap on again")
	Untouched("the journey")
	Checks.NoErrors(env, K, "the journey")
end

-- Nothing to move: no column, no carriers, no ManageFramePositions.
local function Missing()
	local env, K = Checks.Boot(nil)
	env.RightManagedFrameContainer, env.ManageFramePositions = nil, nil
	for i = 1, Battleground.CARRIERS do env["ArenaEnemyMatchFrame" .. i] = nil end
	Battleground.Apply(env, K, "Birg", "medallions")
	Checks.NoErrors(env, K, "Birg with no battleground column")
end

Journey()
collectgarbage("collect")
Missing()
print("minimap battleground ok: left of the map in Birg, in Birg's look, Blizzard's place in combat and with the module off")
