-- test-minimap-battleground-pool.lua: Blizzard's release of a capture bar ends KstyleUI's hold on its frame at once, in combat and in Layout Mode too: the frame goes back to the pool in Blizzard's look, so a capture bar that reuses it during a wait, or once Birg's look is unwanted, shows Blizzard's look until the wait ends, and outside a wait a reused frame takes Birg's look as a fresh one does; no release or reuse makes a protected call.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local env, K = Checks.Boot("Birg")
local blizzard, Untouched, Rebase = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)
local row = env.UIWidgetBelowMinimapContainerFrame

-- Unstyled(frame, what): the frame in Blizzard's look: its frame art at Blizzard's alpha, no backing of KstyleUI's shown.
local function Unstyled(frame, what)
	for _, piece in ipairs(Battleground.CAPTURE_ART) do
		assert(frame[piece]:GetAlpha() == env._captureAlpha[piece], what .. ": the frame's " .. piece .. " stays faded")
	end
	local backing = Checks.Backing(env, frame, blizzard)
	assert(not (backing and backing:IsShown()), what .. ": the frame keeps KstyleUI's backing shown")
end

local function Reuse(widgetID, frame)
	Battleground.Capture(env, widgetID, 50)
	assert(row.widgetFrames[widgetID] == frame, "the row's pool gives the released frame back for capture bar " .. widgetID)
end

Battleground.Capture(env, 7, 50)
local frame = row.widgetFrames[7]
Checks.CaptureStyled(env, blizzard, "a capture bar in Birg")
Battleground.Capture(env, 7, nil)
Unstyled(frame, "released in Birg")
Reuse(8, frame)
Checks.CaptureStyled(env, blizzard, "reused in Birg with nothing pending")

local blocked = Birg.Protect(env)
Rebase()
Battleground.Capture(env, 8, nil)
env.SetCombat(true)
Reuse(9, frame)
Unstyled(frame, "released before combat and reused in it")
env.SetCombat(false)
env.RunTimers()
Checks.CaptureStyled(env, blizzard, "combat over")

env.SetCombat(true)
Battleground.Capture(env, 9, nil)
Unstyled(frame, "released in combat")
Reuse(10, frame)
Unstyled(frame, "released and reused in one combat")
assert(#blocked == 0, "a protected call releasing or reusing a capture bar in combat: " .. tostring(blocked[1]))
env.SetCombat(false)
env.RunTimers()
assert(#blocked == 0, "a protected call at combat's end: " .. tostring(blocked[1]))
Checks.CaptureStyled(env, blizzard, "the second combat over")

Battleground.Capture(env, 10, nil)
assert(K.Layout.Enter(), "Layout Mode opens")
K.Modules.Disable("Minimap")
env.RunTimers()
Reuse(11, frame)
Unstyled(frame, "reused with Minimap off and Layout Mode open")
K.Layout.Exit(true)
env.RunTimers()
Checks.CapturePlain(env, blizzard, "Minimap off once Layout Mode closes")
Untouched("the pool")
Checks.NoErrors(env, K, "the pool")
print("minimap battleground pool ok: a released capture frame goes back in Blizzard's look, and a reuse during a wait stays so")
