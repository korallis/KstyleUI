-- test-minimap-battleground-failure.lua: a failure inside one piece of the battleground column's work stays inside it: a carrier bar's paint that throws once leaves every bar's later updates followed, the next carrier's and its own; a capture bar's dressing that throws part way is finished at the next pass without losing Blizzard's art, which the hand-back gives back; a carrier's dressing that throws in its name is finished at the next pass; and a hand-back the client ignores is tried again until the column is back at Blizzard's place.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local FILE = "KstyleUI_Minimap/Battleground.lua"
local env, K = Checks.Boot("Birg")
local blizzard, Untouched = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)

-- FromModule(): the caller of the function that calls this is the battleground module.
local function FromModule()
	local info = debug.getinfo(3, "S")
	return info ~= nil and info.short_src:find(FILE, 1, true) ~= nil
end

-- Refused(before, text, what): the one refusal a case makes was reported once, as KstyleUI.Call reports an error; the
-- env's record of it is cleared so the next case starts clean.
local reported = 0
local function Refused(before, text, what)
	assert(K.ErrorCount() == before + 1, what .. ": the refused call was reported " .. (K.ErrorCount() - before) .. " times")
	assert(#env._errors == 1 and tostring(env._errors[1]):find(text, 1, true), what .. ": the reported error is " .. tostring(env._errors[1]))
	env._errors[1] = nil
	reported = reported + 1
end

local function Pick(layout)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
end

-- A carrier bar's paint throws once: the next carrier's update, and carrier 1's own next one, still take Birg's look.
local health = env.ArenaEnemyMatchFrame1HealthBar
local hooked, armed = health.SetStatusBarTexture, true
health.SetStatusBarTexture = function(self, ...)
	if armed and FromModule() then
		armed = false
		error("TEST_PAINT_REFUSED")
	end
	return hooked(self, ...)
end
local before = K.ErrorCount()
Battleground.Update(env, 1)
assert(not armed, "the paint's refusal fired")
health.SetStatusBarTexture = hooked
Refused(before, "TEST_PAINT_REFUSED", "a carrier bar's paint")
Battleground.Update(env, 2)
Checks.StyledUnit(env, K, blizzard, "ArenaEnemyMatchFrame2", "carrier 2's update after carrier 1's paint threw")
Battleground.Update(env, 1)
Checks.StyledUnit(env, K, blizzard, "ArenaEnemyMatchFrame1", "carrier 1's next update after its paint threw")

-- A capture bar's dressing throws after its fades: the next pass finishes it, and the hand-back gives back Blizzard's art.
local create = env.CreateFrame
armed = true
env.CreateFrame = function(...)
	if armed and FromModule() then
		armed = false
		error("TEST_BACKING_REFUSED")
	end
	return create(...)
end
before = K.ErrorCount()
Battleground.Capture(env, 7, 50)
env.CreateFrame = create
assert(not armed, "the backing's refusal fired")
Refused(before, "TEST_BACKING_REFUSED", "a capture bar's dressing")
env.ManageFramePositions()
env.RunTimers()
Checks.CaptureStyled(env, blizzard, "the next pass after a capture bar's dressing threw")
Pick("DPS")
Checks.CapturePlain(env, blizzard, "DPS after a capture bar's dressing threw once")

-- A carrier's dressing throws in its name when Birg's look comes on: the next pass finishes it.
local apply = K.Widgets.ApplyFont
armed = true
K.Widgets.ApplyFont = function(text, ...)
	if armed and text == env.ArenaEnemyMatchFrame2Name then
		armed = false
		error("TEST_FACE_REFUSED")
	end
	return apply(text, ...)
end
before = K.ErrorCount()
Pick("Birg")
K.Widgets.ApplyFont = apply
assert(not armed, "the face's refusal fired")
Refused(before, "TEST_FACE_REFUSED", "a carrier's dressing")
env.ManageFramePositions()
env.RunTimers()
Checks.Styled(env, K, blizzard, "the next pass after a carrier's dressing threw")
Checks.CaptureStyled(env, blizzard, "the capture bar in Birg again")

-- The client ignores the hand-back's anchor once: it is tried again, and the column ends at Blizzard's place.
local column = env.RightManagedFrameContainer
local own, setPoint, ignored = rawget(column, "SetPoint"), column.SetPoint, 0
column.SetPoint = function(self, point, relativeTo, relativePoint, ...)
	if relativePoint == "TOPRIGHT" and ignored == 0 and FromModule() then
		ignored = 1
		return
	end
	return setPoint(self, point, relativeTo, relativePoint, ...)
end
K.Modules.Disable("Minimap")
assert(column:GetNumPoints() == 1, "the column was left without an anchor while the client ignored the hand-back")
env.RunTimers()
column.SetPoint = own
assert(ignored == 1, "the hand-back's anchor was ignored once")
Checks.AtBlizzard(env, "the Minimap module off after the client ignored the hand-back once")
Checks.Plain(env, K, blizzard, "the Minimap module off after the failures")
Checks.CapturePlain(env, blizzard, "the Minimap module off after the failures")
Untouched("the failures")
assert(K.ErrorCount() == reported and #env._errors == 0, "an error beyond the " .. reported .. " made on purpose: " .. tostring(env._errors[1]))
print("minimap battleground failure ok: a refused paint, dressing or hand-back stays inside its piece")
