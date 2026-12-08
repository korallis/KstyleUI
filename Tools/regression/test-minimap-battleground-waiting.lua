-- test-minimap-battleground-waiting.lua: in Birg, while combat or Layout Mode holds back the battleground column's work, what Blizzard changes keeps Blizzard's look until the wait ends (a carrier bar Blizzard updates is not repainted, and a capture bar opened meanwhile has no art faded and no backing); when combat ends or Layout Mode closes both take Birg's look, a carrier update alone in combat included, with no protected call in combat.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local env, K = Checks.Boot("Birg")
local blizzard, Untouched, Rebase = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)
Checks.Styled(env, K, blizzard, "Birg")

-- Blizzard updates carrier 1 (its health colour, its mana bar and colour) and opens a capture bar while KstyleUI waits.
local function Waits(widgetID, what)
	local bar = Checks.Blizzard(env, K, widgetID)
	Checks.CaptureUntouched(env, bar, blizzard, what)
	Checks.Colour(env.ArenaEnemyMatchFrame1HealthBar, { 0, 1, 0 }, what .. ": carrier 1's health, repainted before the wait ended,")
	local mana = env.ArenaEnemyMatchFrame1ManaBar
	assert(mana:GetStatusBarTexture():GetTexture() == Battleground.BAR, what .. ": carrier 1's mana bar was repainted before the wait ended")
	Checks.Colour(mana, { 0, 0, 1 }, what .. ": carrier 1's mana, repainted before the wait ended,")
end

local function Caught(what)
	Checks.Styled(env, K, blizzard, what)
	Checks.CaptureStyled(env, blizzard, what)
	Checks.LeftOfMap(env, K, what)
end

assert(K.Layout.Enter(), "Layout Mode opens")
Waits(11, "Layout Mode open")
K.Layout.Exit(true)
env.RunTimers()
Caught("Layout Mode closed")

local blocked = Birg.Protect(env)
Rebase()
env.SetCombat(true)
Waits(12, "in combat")
assert(#blocked == 0, "a protected call while waiting in combat: " .. tostring(blocked[1]))
env.SetCombat(false)
env.RunTimers()
assert(#blocked == 0, "a protected call at combat's end: " .. tostring(blocked[1]))
Caught("combat over")

-- A carrier update alone in combat, with no capture bar or re-anchor to ask for the pass at combat's end, still takes
-- Birg's look when combat ends.
env.SetCombat(true)
Battleground.Update(env, 1)
Checks.Colour(env.ArenaEnemyMatchFrame1HealthBar, { 0, 1, 0 }, "a carrier update alone in combat: carrier 1's health")
env.SetCombat(false)
env.RunTimers()
assert(#blocked == 0, "a protected call after a carrier update alone in combat: " .. tostring(blocked[1]))
Checks.Styled(env, K, blizzard, "a carrier update alone in combat, once combat ends")
Untouched("the waits")
Checks.NoErrors(env, K, "the waits")
print("minimap battleground waiting ok: Blizzard's changes wait in Blizzard's look and take Birg's when combat ends or Layout Mode closes")
