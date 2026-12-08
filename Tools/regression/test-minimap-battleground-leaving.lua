-- test-minimap-battleground-leaving.lua: Birg's look on Blizzard's battleground column stops the moment the player no longer wants it, before the hand-back can run: with DPS picked in combat, or the Minimap module turned off while Layout Mode is open, Blizzard's carrier updates and a new capture bar run none of KstyleUI's work (no K.Call, no art faded, no backing), and the hand-back when combat ends or Layout Mode closes gives back what Blizzard set meanwhile (a carrier locked grey) and leaves the new bar plain; a carrier first shown with the module off in Layout Mode keeps Blizzard's look; and the Minimap module turned off in combat after Blizzard's update asked for the pass at combat's end styles nothing at that pass, not a capture bar shown meanwhile either.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local GREY = { 0.5, 0.5, 0.5 }
local env, K = Checks.Boot("Birg")
local blizzard, Untouched = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)

-- Positive control: in Birg the same updates run KstyleUI's work and dress the new bar.
local _, calls = Checks.Blizzard(env, K, 7)
assert(calls > 0, "positive control: Blizzard's updates run the column's work in Birg")
Checks.Styled(env, K, blizzard, "Birg")
Checks.CaptureStyled(env, blizzard, "Birg")

-- Blizzard locks carrier 1 (grey), updates it and opens a capture bar while the hand-back waits.
local function Stopped(widgetID, what)
	Battleground.Lock(env, 1)
	local bar, made = Checks.Blizzard(env, K, widgetID)
	assert(made == 0, what .. ": Blizzard's updates entered K.Call " .. made .. " times")
	Checks.CaptureUntouched(env, bar, blizzard, what)
	return bar
end

local function HandedBack(bar, what)
	for _, piece in ipairs({ "HealthBar", "ManaBar" }) do
		local statusbar = env["ArenaEnemyMatchFrame1" .. piece]
		Checks.Colour(statusbar, GREY, what .. ": carrier 1's " .. piece .. ", locked while the hand-back waited,")
		assert(statusbar:GetStatusBarTexture():GetTexture() == Battleground.BAR, what .. ": carrier 1's " .. piece .. " keeps Birg's flat bar")
	end
	Checks.CaptureUntouched(env, bar, blizzard, what)
	Checks.CapturePlain(env, blizzard, what)
	Checks.AtBlizzard(env, what)
	Battleground.Unlock(env, 1)
	Battleground.Update(env, 1)
	Checks.Plain(env, K, blizzard, what)
end

env.SetCombat(true)
Battleground.Apply(env, K, "DPS", "medallions")
local bar = Stopped(11, "DPS picked in combat")
env.SetCombat(false)
env.RunTimers()
HandedBack(bar, "DPS once combat ends")

Battleground.Apply(env, K, "Birg", "medallions")
Checks.Styled(env, K, blizzard, "Birg again")
Checks.CaptureStyled(env, blizzard, "Birg again")
assert(K.Layout.Enter(), "Layout Mode opens")
K.Modules.Disable("Minimap")
env.RunTimers()
assert(not K.Modules.IsRunning("Minimap"), "the Minimap module is off")
bar = Stopped(12, "Minimap off with Layout Mode open")
Battleground.Flag(env, 5, true)
for _, name in ipairs({ "ArenaEnemyMatchFrame5", "ArenaEnemyMatchFrame5PetFrame" }) do
	Checks.PlainUnit(env, K, blizzard, name, "first shown with Minimap off and Layout Mode open")
	assert(not Checks.Backing(env, env[name], blizzard), "first shown with Minimap off and Layout Mode open: " .. name .. " got a backing")
end
K.Layout.Exit(true)
env.RunTimers()
HandedBack(bar, "Minimap off once Layout Mode closes")

K.Modules.Enable("Minimap")
env.RunTimers()
Checks.Styled(env, K, blizzard, "the Minimap module on again")
env.SetCombat(true)
Battleground.Update(env, 1)
assert(K.Modules.Disable("Minimap"), "the Minimap module turns off in combat")
Battleground.Capture(env, 17, 50)
local fresh = env.UIWidgetBelowMinimapContainerFrame.widgetFrames[17]
local art, fades = fresh.BarBackground, 0
local own, setAlpha = rawget(art, "SetAlpha"), art.SetAlpha
art.SetAlpha = function(self, alpha)
	if alpha == 0 and not env._secure then fades = fades + 1 end
	return setAlpha(self, alpha)
end
env.SetCombat(false)
env.RunTimers()
art.SetAlpha = own
assert(not K.Modules.IsRunning("Minimap"), "the Minimap module stopped once combat ended")
assert(fades == 0, "Minimap turned off in combat: the pass at combat's end faded a capture bar " .. fades .. " times")
assert(not Checks.Backing(env, fresh, blizzard), "Minimap turned off in combat: the pass at combat's end made a backing for a capture bar")
Checks.AtBlizzard(env, "Minimap turned off in combat, once combat ends")
Checks.Plain(env, K, blizzard, "Minimap turned off in combat, once combat ends")
Checks.CapturePlain(env, blizzard, "Minimap turned off in combat, once combat ends")
Untouched("leaving Birg's look")
Checks.NoErrors(env, K, "leaving Birg's look")
print("minimap battleground leaving ok: no work once Birg's look is unwanted, and the hand-back gives back what Blizzard set")
