-- test-nameplates-line-timer-room.lua: Nameplates > Thin-line bars with Time left on draws the timer under the cast line whether or not the spell name shows there, so the cast's room under the bar keeps a text row for it: downward debuffs start below the timer with Spell name off at Text size 20, and on a caster that is not selected while spell names show on target and focus only. With Time left off and no name under the line, the cast keeps no text row.
local N = dofile("Tools/regression/nameplates_env.lua")

local env, K, ns = N.New()
N.Add(env, "nameplate1", { name = "Bloodtalon Matriarch", level = 38, reaction = 2, canAttack = true })
N.Add(env, "nameplate2", { name = "Dark Strand Fanatic", level = 24, reaction = 2, canAttack = true })
N.Target(env, "nameplate1")
env.RunTimers()
local selected, other = ns.Plates.Get("nameplate1"), ns.Plates.Get("nameplate2")
local Settings = ns.Settings

local function Write(key, value)
	K.Options.Write("Nameplates", key, value)
end

Write("lineBars", true)
Write("debuffs.enabled", true)
Write("debuffs.growthY", "DOWN")
Write("cast.showIcon", false)
env.RunTimers()
N.Debuffs(env, "nameplate1", 1)
N.Debuffs(env, "nameplate2", 1)

local function StartCast(token)
	N.Cast(env, token, { name = "Screech", text = "Screech", texture = 135808 })
	env.RunTimers()
	N.Tick(env, 0.2)
end

-- The harness keeps a plate's measures secret, as the game does, so read the line's height from the size the code set.
local function LineFromBandBottom(plate)
	local _, band = plate:GetSize()
	local line = N.Last(plate.health, "SetSize")[2]
	return (band - line) / 2
end

-- Every distance is measured down from the health line's bottom, where downward debuffs hang.
local function TimerBottom(plate)
	local point, relative, relativePoint, _, castY = plate.cast:GetPoint(1)
	assert(point == "TOPLEFT" and relative == plate and relativePoint == "BOTTOMLEFT", "the cast hangs under the plate's band")
	local timerPoint, timerRelative, timerRelativePoint, _, timerY = plate.castTime:GetPoint(1)
	assert(timerPoint == "TOPRIGHT" and timerRelative == plate.castBar and timerRelativePoint == "BOTTOMRIGHT", "the timer stands under the line")
	local lineBottom = LineFromBandBottom(plate) - castY + plate.castBarOpts.height
	return lineBottom - timerY + select(2, plate.castTime:GetFont())
end

local function DebuffTop(plate)
	local _, relative, relativePoint, _, y = plate.auras:GetPoint(1)
	assert(relative == plate.health and relativePoint:find("^BOTTOM"), "downward debuffs hang from the health line")
	return -y
end

local function AssertTimerClear(plate, label)
	assert(plate.cast:IsShown() and plate.castTime:IsShown(), label .. ": the cast and its timer show")
	assert(not plate.castName:IsShown(), label .. ": the spell name does not")
	assert(N.Last(plate.castTime, "SetFormattedText"), label .. ": the countdown drew a value")
	local timer, debuffs = TimerBottom(plate), DebuffTop(plate)
	assert(debuffs >= timer, label .. ": downward debuffs start " .. debuffs .. " units down, over the timer that ends at " .. timer)
	assert(#env._errors == 0, label .. ": no error: " .. tostring(env._errors[1]))
end

-- Spell name off, Time left on: the timer alone holds the row under the line.
Write("cast.showName", false)
Write("cast.showTime", true)
Write("cast.textSize", 20)
StartCast("nameplate1")
AssertTimerClear(selected, "spell name off")

-- Spell names on target and focus only: the unselected caster's timer still holds its row.
Write("cast.showName", true)
assert(Settings.Get("cast.nameSelectedOnly"), "spell names show on target and focus only by default")
StartCast("nameplate2")
AssertTimerClear(other, "unselected caster")

-- Time left off, spell name off: nothing stands under the line, so the cast keeps no text row.
Write("cast.showName", false)
env.RunTimers()
local withTimer = ns.Cast.Room(selected)
Write("cast.showTime", false)
env.RunTimers()
local bare = ns.Cast.Room(selected)
assert(math.abs(withTimer - bare - (Settings.Get("cast.textSize") + K.Tokens.Size("gapTiny"))) < 1e-6,
	"the timer's row is one text row, got " .. tostring(withTimer - bare))

print("ok nameplates line timer room: the timer under a thin cast line keeps its row, named or not")
