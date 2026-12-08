-- test-minimap-battleground-waiting.lua: in Birg, while combat or Layout Mode holds back the battleground column's work, what Blizzard changes keeps Blizzard's look until the wait ends (a carrier bar Blizzard updates is not repainted, and a capture bar opened meanwhile has no art faded and no backing); when combat ends or Layout Mode closes both take Birg's look, a carrier update alone in combat included, with no protected call in combat; and a carrier Blizzard first shows during a wait keeps Blizzard's look, with no backing of KstyleUI's, until the wait ends; a carrier slot Blizzard clears and fills again in one combat shows its new holder in Blizzard's look until combat ends, also after the Minimap switch turned off in that combat, and when the client refuses the cleared slot's hand-back once; and a carrier or capture bar shown while a fullscreen panel hides UIParent is not dressed, so nothing of KstyleUI's is built under the hidden parent, until a pass after the UI comes back.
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

-- Shown(i, what): carrier i (and its pet) first shown during a wait keeps Blizzard's look and gets no backing.
local function Shown(i, what)
	Battleground.Flag(env, i, true)
	for _, name in ipairs({ "ArenaEnemyMatchFrame" .. i, "ArenaEnemyMatchFrame" .. i .. "PetFrame" }) do
		Checks.PlainUnit(env, K, blizzard, name, what)
		assert(not Checks.Backing(env, env[name], blizzard), what .. ": " .. name .. " got a backing during the wait")
	end
end
env.SetCombat(true)
Shown(3, "carrier 3 first shown in combat")
env.SetCombat(false)
env.RunTimers()
assert(#blocked == 0, "a protected call after carrier 3 showed in combat: " .. tostring(blocked[1]))
Checks.Styled(env, K, blizzard, "carrier 3 once combat ends")
Checks.Valid(Checks.Backing(env, env.ArenaEnemyMatchFrame3, blizzard), "carrier 3, dressed once combat ends")
assert(K.Layout.Enter(), "Layout Mode opens again")
Shown(4, "carrier 4 first shown in Layout Mode")
K.Layout.Exit(true)
env.RunTimers()
Checks.Styled(env, K, blizzard, "carrier 4 once Layout Mode closes")

env.SetCombat(true)
Battleground.Flag(env, 1, false)
Battleground.Flag(env, 1, true)
Battleground.Update(env, 1)
for _, name in ipairs({ "ArenaEnemyMatchFrame1", "ArenaEnemyMatchFrame1PetFrame" }) do
	Checks.PlainUnit(env, K, blizzard, name, "carrier 1's slot cleared and filled again in combat")
end
assert(#blocked == 0, "a protected call when carrier 1's slot was cleared and filled again in combat: " .. tostring(blocked[1]))
env.SetCombat(false)
env.RunTimers()
Checks.Styled(env, K, blizzard, "carrier 1's new holder once combat ends")

-- UIParent hidden by a fullscreen panel (UIParentPanelManager.lua:445-449) while a carrier and a capture bar show.
env.UIParent:Hide()
Battleground.Flag(env, 5, true, false)
Battleground.Capture(env, 31, 50)
local hidden = env.UIWidgetBelowMinimapContainerFrame.widgetFrames[31]
Checks.PlainUnit(env, K, blizzard, "ArenaEnemyMatchFrame5", "carrier 5 shown under a hidden UIParent")
Checks.CaptureUntouched(env, hidden, blizzard, "a capture bar shown under a hidden UIParent")
assert(not Checks.Backing(env, env.ArenaEnemyMatchFrame5, blizzard), "carrier 5 got a backing under a hidden UIParent")
env.SetCombat(true)
env.UIParent:Show()
Checks.PlainUnit(env, K, blizzard, "ArenaEnemyMatchFrame5", "carrier 5 when the UI comes back in combat")
Checks.CaptureUntouched(env, hidden, blizzard, "the capture bar when the UI comes back in combat")
env.SetCombat(false)
env.ManageFramePositions()
env.RunTimers()
Checks.Styled(env, K, blizzard, "after the UI came back and combat ended")
Checks.CaptureStyled(env, blizzard, "after the UI came back and combat ended")

-- The Minimap switch turned off in combat, then carrier 1's slot cleared and filled again before combat ends: the new
-- holder shows Blizzard's look, with no backing of KstyleUI's shown and no protected call, and once combat ends every
-- carrier and capture bar has Blizzard's look.
env.SetCombat(true)
assert(K.Modules.Disable("Minimap"), "the Minimap switch turns off in combat")
Battleground.Flag(env, 1, false)
Battleground.Flag(env, 1, true)
Battleground.Update(env, 1)
for _, name in ipairs({ "ArenaEnemyMatchFrame1", "ArenaEnemyMatchFrame1PetFrame" }) do
	Checks.PlainUnit(env, K, blizzard, name, "carrier 1's slot filled again in combat after the switch turned off")
end
assert(#blocked == 0, "a protected call when carrier 1's slot was filled again after the switch turned off: " .. tostring(blocked[1]))
env.SetCombat(false)
env.RunTimers()
assert(#blocked == 0, "a protected call once combat ended with the switch off: " .. tostring(blocked[1]))
Checks.Plain(env, K, blizzard, "the switch off in combat, once combat ends")
Checks.CapturePlain(env, blizzard, "the switch off in combat, once combat ends")

-- The same, with the cleared slot's hand-back of Blizzard's bar refused once (the documented false): it is tried again
-- at once, so the slot's new holder still starts in Blizzard's look before combat ends.
K.Modules.Enable("Minimap")
env.RunTimers()
Checks.Styled(env, K, blizzard, "Birg again before the refused hand-back")
env.SetCombat(true)
assert(K.Modules.Disable("Minimap"), "the Minimap switch turns off in combat again")
local undo = Checks.Refuse(env.ArenaEnemyMatchFrame1HealthBar, "SetStatusBarTexture", "false")
Battleground.Flag(env, 1, false)
assert(undo(), "the client refused Blizzard's bar on carrier 1's cleared slot once")
Battleground.Flag(env, 1, true)
Battleground.Update(env, 1)
for _, name in ipairs({ "ArenaEnemyMatchFrame1", "ArenaEnemyMatchFrame1PetFrame" }) do
	Checks.PlainUnit(env, K, blizzard, name, "carrier 1's slot filled again after its refused hand-back")
end
assert(#blocked == 0, "a protected call when the refused hand-back was tried again: " .. tostring(blocked[1]))
env.SetCombat(false)
env.RunTimers()
Checks.Plain(env, K, blizzard, "the switch off in combat after a refused hand-back, once combat ends")
Untouched("the waits")
Checks.NoErrors(env, K, "the waits")
print("minimap battleground waiting ok: Blizzard's changes wait in Blizzard's look and take Birg's when combat ends or Layout Mode closes")
