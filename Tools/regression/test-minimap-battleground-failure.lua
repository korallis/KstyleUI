-- test-minimap-battleground-failure.lua: a failure inside one piece of the battleground column's work stays inside it: a carrier bar's paint that throws once is painted again once the timers run, with no further update from Blizzard, and leaves every bar's later updates followed, the next carrier's and its own, a lock Blizzard sets in the frame the paint threw included; a backing whose art throws once after it showed, on a carrier and on a capture bar, is drawn at the next pass; a bar or name face the client refuses once (the documented false) as Birg's look comes on, a bar it refuses once as the look goes, and a refused hand-back overtaken by Birg's look wanted again each end in the look that is wanted; a capture bar's dressing that throws part way is finished at the next pass without losing Blizzard's art, which the hand-back gives back; a carrier's dressing that throws in its name is finished at the next pass; a capture bar's restore refused once in combat still leaves the frame plain for the bar that reuses it in the same combat; a carrier's hand-back refused part way is tried again until it is whole, and Birg's look comes back whole after it; two moves in a row the client ignores never leave the column without a point, and the move is tried again until it holds; a hand-back whose anchor throws is tried again; and a hand-back the client ignores is tried again until the column is back at Blizzard's place.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local FILE = "KstyleUI_Minimap/Battleground.lua"
local env, K = Checks.Boot("Birg")
local blizzard, Untouched = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)

-- FromModule(): the battleground module is on the stack above the wrapper that calls this (it calls some writes
-- through KstyleUI.Call).
local function FromModule()
	for level = 3, 12 do
		local info = debug.getinfo(level, "S")
		if not info then return false end
		if info.short_src:find(FILE, 1, true) then return true end
	end
	return false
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
env.RunTimers()
Checks.StyledUnit(env, K, blizzard, "ArenaEnemyMatchFrame1", "carrier 1 once the timers run after its paint threw, with no further update from Blizzard")
Battleground.Update(env, 2)
Checks.StyledUnit(env, K, blizzard, "ArenaEnemyMatchFrame2", "carrier 2's update after carrier 1's paint threw")
Battleground.Update(env, 1)
Checks.StyledUnit(env, K, blizzard, "ArenaEnemyMatchFrame1", "carrier 1's next update after its paint threw")

-- The paint throws again and Blizzard locks carrier 1 in the same frame, before the pass that paints it again: the
-- bar's guard against the module's own setter calls was cleared, so the lock's grey is noted and the pass keeps it.
armed = true
health.SetStatusBarTexture = function(self, ...)
	if armed and FromModule() then
		armed = false
		error("TEST_PAINT_REFUSED")
	end
	return hooked(self, ...)
end
before = K.ErrorCount()
Battleground.Update(env, 1)
health.SetStatusBarTexture = hooked
assert(not armed, "the second paint's refusal fired")
Refused(before, "TEST_PAINT_REFUSED", "a carrier bar's paint before a lock")
Battleground.Lock(env, 1)
env.RunTimers()
Checks.Colour(health, { 0.5, 0.5, 0.5 }, "carrier 1 locked in the frame its paint threw: its health")
Battleground.Unlock(env, 1)
Battleground.Update(env, 1)
Checks.StyledUnit(env, K, blizzard, "ArenaEnemyMatchFrame1", "carrier 1 unlocked and updated again")

local Refuse = Checks.Refuse

-- The client refuses Birg's bar on carrier 1's health and Birg's face on its name once as Birg's look comes on, then
-- Blizzard's bar once as it goes: each is tried again, with no update from Blizzard, until the frame wears what is wanted.
K.Modules.Disable("Minimap")
env.RunTimers()
local undoBar = Refuse(env.ArenaEnemyMatchFrame1HealthBar, "SetStatusBarTexture")
local undoFace = Refuse(env.ArenaEnemyMatchFrame1Name, "SetFont")
K.Modules.Enable("Minimap")
env.RunTimers()
assert(undoBar() and undoFace(), "the client refused Birg's bar and face once")
Checks.Styled(env, K, blizzard, "Birg's look after the client refused carrier 1's bar and face once")
undoBar = Refuse(env.ArenaEnemyMatchFrame1HealthBar, "SetStatusBarTexture")
K.Modules.Disable("Minimap")
env.RunTimers()
assert(undoBar(), "the client refused Blizzard's bar once")
Checks.Plain(env, K, blizzard, "the Minimap module off after the client refused carrier 1's bar once")
K.Modules.Enable("Minimap")
env.RunTimers()
Checks.Styled(env, K, blizzard, "the Minimap module on again after the refusals")
-- The hand-back's bar refused once and Birg's look wanted again before the retry: the bar, its colour given back but
-- not its texture, is painted whole again.
undoBar = Refuse(env.ArenaEnemyMatchFrame1HealthBar, "SetStatusBarTexture")
K.Modules.Disable("Minimap")
K.Modules.Enable("Minimap")
assert(undoBar(), "the client refused Blizzard's bar once more")
env.RunTimers()
Checks.Styled(env, K, blizzard, "Birg's look wanted again before a refused hand-back was tried again")

-- Birg's backing for a carrier and for a capture bar, each first shown out of combat, throws once while drawing its
-- art, after the backing showed: the next pass draws it, with no further update from Blizzard.
local undoBare = Refuse(K.Widgets, "Bare", "throw")
before = K.ErrorCount()
Battleground.Flag(env, 3, true)
assert(undoBare(), "carrier 3's backing art threw once")
Refused(before, "TEST_REFUSED", "carrier 3's backing art")
env.RunTimers()
Checks.Styled(env, K, blizzard, "carrier 3 once the timers run after its backing's art threw")
undoBare = Refuse(K.Widgets, "Bare", "throw")
before = K.ErrorCount()
Battleground.Capture(env, 9, 50)
assert(undoBare(), "capture bar 9's backing art threw once")
Refused(before, "TEST_REFUSED", "capture bar 9's backing art")
env.RunTimers()
Checks.CaptureStyled(env, blizzard, "capture bar 9 once the timers run after its backing's art threw")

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

-- A capture bar's restore refused once in combat: the frame the next bar reuses in the same combat is still plain.
local row = env.UIWidgetBelowMinimapContainerFrame
local bar = row.widgetFrames[7]
local art = bar.BarBackground
local ownAlpha, setAlpha = rawget(art, "SetAlpha"), art.SetAlpha
armed = true
art.SetAlpha = function(self, alpha)
	if armed and alpha ~= 0 and FromModule() then
		armed = false
		error("TEST_RESTORE_REFUSED")
	end
	return setAlpha(self, alpha)
end
env.SetCombat(true)
before = K.ErrorCount()
Battleground.Capture(env, 7, nil)
art.SetAlpha = ownAlpha
assert(not armed, "the restore's refusal fired")
Refused(before, "TEST_RESTORE_REFUSED", "a capture bar's restore in combat")
Battleground.Capture(env, 8, 50)
assert(row.widgetFrames[8] == bar, "the row's pool gives the frame back")
Checks.CaptureBlizzard(env, bar, blizzard, "a frame whose restore was refused once, reused in the same combat")
env.SetCombat(false)
env.RunTimers()
Checks.CaptureStyled(env, blizzard, "the reused bar once combat ends")

-- A carrier's hand-back refused part way once (its background's restore): it is tried again until it is whole.
local background = env.ArenaEnemyMatchFrame1Background
ownAlpha, setAlpha = rawget(background, "SetAlpha"), background.SetAlpha
armed = true
background.SetAlpha = function(self, alpha)
	if armed and alpha ~= 0 and FromModule() then
		armed = false
		error("TEST_HANDBACK_REFUSED")
	end
	return setAlpha(self, alpha)
end
before = K.ErrorCount()
K.Modules.Disable("Minimap")
background.SetAlpha = ownAlpha
assert(not armed, "the hand-back's refusal fired")
Refused(before, "TEST_HANDBACK_REFUSED", "a carrier's hand-back")
env.RunTimers()
Checks.Plain(env, K, blizzard, "the Minimap module off after a hand-back refused part way")
K.Modules.Enable("Minimap")
env.RunTimers()
Checks.Styled(env, K, blizzard, "the Minimap module on again after a hand-back refused part way")

-- The client ignores the module's next two moves of the column (the move to Birg's corner, and whatever write follows
-- it): the column keeps its point throughout, and the move is tried again until it holds.
local column = env.RightManagedFrameContainer
local own, setPoint = rawget(column, "SetPoint"), column.SetPoint
K.Modules.Disable("Minimap")
env.RunTimers()
local skipped = 0
column.SetPoint = function(self, point, relativeTo, relativePoint, ...)
	if skipped < 2 and FromModule() and (skipped > 0 or relativePoint == "BOTTOMLEFT") then
		skipped = skipped + 1
		return
	end
	return setPoint(self, point, relativeTo, relativePoint, ...)
end
K.Modules.Enable("Minimap")
assert(skipped >= 1, "the move to Birg's corner was ignored")
assert(column:GetNumPoints() == 1, "the column was left without a point when the client ignored the move")
env.RunTimers()
column.SetPoint = own
Checks.LeftOfMap(env, K, "the move to Birg's corner tried again")

-- The hand-back's anchor throws once: the error is reported, and the hand-back is tried again.
armed = true
column.SetPoint = function(self, point, relativeTo, relativePoint, ...)
	if relativePoint == "TOPRIGHT" and armed and FromModule() then
		armed = false
		error("TEST_ANCHOR_REFUSED")
	end
	return setPoint(self, point, relativeTo, relativePoint, ...)
end
before = K.ErrorCount()
K.Modules.Disable("Minimap")
assert(not armed, "the hand-back's anchor refusal fired")
Refused(before, "TEST_ANCHOR_REFUSED", "the hand-back's anchor")
env.RunTimers()
column.SetPoint = own
Checks.AtBlizzard(env, "the Minimap module off after the hand-back's anchor threw once")
K.Modules.Enable("Minimap")
env.RunTimers()
Checks.LeftOfMap(env, K, "the Minimap module on again")

-- The client ignores the hand-back's anchor once: it is tried again, and the column ends at Blizzard's place.
local ignored = 0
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
