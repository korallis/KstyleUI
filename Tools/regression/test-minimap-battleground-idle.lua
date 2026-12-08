-- test-minimap-battleground-idle.lua: with the Minimap module off, or out of the Birg layout, Blizzard's re-anchors, carrier bar updates and capture bar updates run none of the battleground column's work (no K.Call, no saved state replaced), and when Birg's look comes on again it hands back the bars as Blizzard last set them; the Minimap switch turned off in combat idles the hooks at once, before the module stops (no K.Call, no Safe.Side read, no pass queued); and closing Layout Mode after the hand-back does nothing.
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
-- The Minimap switch turned off in combat: until the module stops at combat's end, Blizzard's re-anchor and a new
-- capture bar run none of the column's work: no K.Call, no KstyleUI.Safe.Side read, no pass queued for combat's end.
Battleground.Apply(env, K, "Birg", "medallions")
Checks.Styled(env, K, blizzard, "Birg before the switch turns off in combat")
-- Count(run) -> the battleground module's K.Call entries and KstyleUI.Safe.Side reads, and the passes queued for
-- combat's end, while run ran.
local FILE = "KstyleUI_Minimap/Battleground.lua"
local function Ours(source)
	return source ~= nil and source.short_src:find(FILE, 1, true) ~= nil
end
local function Count(run)
	local calls, sides = 0, 0
	local call, side, pending = K.Call, K.Safe.Side, K.Combat.Pending()
	K.Call = function(fn, ...)
		if type(fn) == "function" and Ours(debug.getinfo(fn, "S")) then calls = calls + 1 end
		return call(fn, ...)
	end
	K.Safe.Side = function(...)
		if Ours(debug.getinfo(2, "S")) then sides = sides + 1 end
		return side(...)
	end
	run()
	K.Call, K.Safe.Side = call, side
	return calls, sides, K.Combat.Pending() - pending
end
env.SetCombat(true)
assert(K.Modules.Disable("Minimap"), "the Minimap switch turns off in combat")
local calls, sides, queued = Count(function()
	env.ManageFramePositions()
	Battleground.Capture(env, 41, 50)
end)
assert(calls == 0 and sides == 0 and queued == 0, ("the switch off in combat: Blizzard's passes made %d K.Call entries, %d Safe.Side reads and queued %d passes"):format(calls, sides, queued))
env.SetCombat(false)
env.RunTimers()
assert(not K.Modules.IsRunning("Minimap"), "the Minimap module stopped once combat ended")
Checks.Plain(env, K, blizzard, "the switch off in combat, once combat ends")

-- With the hand-back done, closing Layout Mode does nothing, and reads no state for a capture bar never dressed.
Battleground.Capture(env, 42, 50)
calls, sides = Count(function()
	assert(K.Layout.Enter(), "Layout Mode opens")
	K.Layout.Exit(true)
	env.RunTimers()
end)
assert(calls == 0 and sides == 0, ("Layout Mode closed after the hand-back: %d K.Call entries and %d Safe.Side reads"):format(calls, sides))
Checks.NoErrors(env, K, "idle")
print("minimap battleground idle ok: no work while off or out of Birg, and fresh bars handed back")
