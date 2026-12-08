-- test-minimap-battleground-idle.lua: with the Minimap module off, or out of the Birg layout, Blizzard's re-anchors, carrier bar updates and capture bar updates run none of the battleground column's work (no K.Call, no saved state replaced), and when Birg's look comes on again it hands back the bars as Blizzard last set them.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local OTHER_BAR = "Interface\\TargetingFrame\\UI-StatusBar-Other"
local env, K = Checks.Boot("Birg")
local blizzard = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)
Battleground.Capture(env, 7, 50)
Checks.Styled(env, K, blizzard, "Birg")

local function Passes()
	local calls, call = 0, K.Call
	K.Call = function(...)
		calls = calls + 1
		return call(...)
	end
	for _ = 1, 5 do
		env.ManageFramePositions()
		Battleground.Update(env, 1)
		Battleground.Capture(env, 7, 40)
	end
	env.RunTimers()
	K.Call = call
	return calls
end

local BARS = { env.ArenaEnemyMatchFrame1HealthBar, env.ArenaEnemyMatchFrame1ManaBar }
local function Saved()
	local out = {}
	for _, bar in ipairs(BARS) do
		local side = K.Safe.Side(bar)
		for key, value in pairs(side) do out[#out + 1] = tostring(bar) .. "." .. tostring(key) .. "=" .. tostring(value) end
	end
	table.sort(out)
	return table.concat(out, " ")
end

-- Positive control: in Birg with the module on, the same passes run the column's work.
assert(Passes() > 0, "positive control: Blizzard's passes run the column's work in Birg")

local function Idle(what)
	local saved = Saved()
	local calls = Passes()
	assert(calls == 0, what .. ": Blizzard's passes entered K.Call " .. calls .. " times")
	assert(Saved() == saved, what .. ": Blizzard's passes replaced the bars' saved state")
end

K.Modules.Disable("Minimap")
env.RunTimers()
Idle("Minimap off")

-- While off Blizzard locks carrier 1 and gives its mana bar another texture; Birg's look on and off again hands back
-- those, not what the bars had the first time.
Battleground.Lock(env, 1)
Battleground.Update(env, 1)
local was = env._secure
env._secure = true
env.ArenaEnemyMatchFrame1ManaBar:SetStatusBarTexture(OTHER_BAR)
env._secure = was
K.Modules.Enable("Minimap")
env.RunTimers()
K.Modules.Disable("Minimap")
env.RunTimers()
for _, bar in ipairs(BARS) do
	Checks.Colour(bar, { 0.5, 0.5, 0.5 }, "a bar locked while off, after Birg's look came and went")
end
assert(BARS[2]:GetStatusBarTexture():GetTexture() == OTHER_BAR, "the mana bar's texture Blizzard set while off is not handed back: " .. tostring(BARS[2]:GetStatusBarTexture():GetTexture()))
Battleground.Unlock(env, 1)

K.Modules.Enable("Minimap")
env.RunTimers()
Battleground.Apply(env, K, "DPS", "medallions")
env.RunTimers()
Idle("out of Birg")
Checks.NoErrors(env, K, "idle")
print("minimap battleground idle ok: no work while off or out of Birg, and fresh bars handed back")
