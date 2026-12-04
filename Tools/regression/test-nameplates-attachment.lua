-- The nameplate audit requires bounded stacking refusals and one visible plate after late native setup.
local N = dofile("Tools/regression/nameplates_env.lua")
for _, combat in ipairs({ false, true }) do
	local env, _, ns = N.New({ stackingBounds = true })
	local base, calls = N.Base(env), 0
	local set = base.SetStackingBoundsFrame
	base.SetStackingBoundsFrame = function(...)
		calls = calls + 1
		if calls <= 32 then error("stacking bounds refused") end
		return set(...)
	end
	if combat then env.SetCombat(true) end
	N.Add(env, "nameplate1", nil, { base = base })
	assert(ns.Plates.Get("nameplate1"):IsShown() and calls == 1, "attachment made " .. calls .. " stacking attempts")
	if combat then env.SetCombat(false) end
	assert(calls == (combat and 2 or 1), "only a combat refusal gets one deferred attempt")
	print("bounds attempts after attach and combat end", combat, calls)
end
local env = N.New()
local base = N.Add(env, "nameplate1", nil, { lateUnitFrame = true })
local native = base.UnitFrame
base.UnitFrame = nil
env.RunTimers()
env.RunTickers()
base.UnitFrame = native
env.RunTickers()
assert(native:GetAlpha() == 0, "a frame arriving after the first callback still fades")
N.Remove(env, "nameplate1")
assert(native:GetAlpha() == 1, "detaching restores the native plate")
print("late native alpha: 0 attached, 1 detached")
local spare = N.Add(env, "nameplate2", nil, { lateUnitFrame = true })
spare.UnitFrame = nil
env.RunTimers()
N.Remove(env, "nameplate2")
local visible = N.Base(env).UnitFrame
spare.UnitFrame = visible
env.RunTickers()
assert(visible:GetAlpha() == 1, "a retired attachment cannot fade its replacement")
local missing = N.Add(env, "nameplate3", nil, { lateUnitFrame = true })
missing.UnitFrame = nil
local idle = env.LiveTickers()
env.RunTimers()
for _ = 1, 20 do env.RunTickers() end
assert(env.LiveTickers() == idle, "an absent native frame leaves no polling behind")

-- Detaching gives Blizzard's UnitFrame the alpha it had before the fade, or the last alpha Blizzard asked for while
-- the plate was attached, never a flat 1.
local dimEnv, dimK = N.New()
local dimBase = N.Base(dimEnv)
dimBase.UnitFrame:SetAlpha(0.6)
N.Add(dimEnv, "nameplate1", nil, { base = dimBase })
local dimNative = dimBase.UnitFrame
assert(dimNative:GetAlpha() == 0, "a dimmed native plate still fades")
N.Remove(dimEnv, "nameplate1")
assert(dimNative:GetAlpha() == 0.6, "detaching returns the native alpha from before the fade, got " .. tostring(dimNative:GetAlpha()))
dimBase.UnitFrame = dimNative
N.Add(dimEnv, "nameplate1", nil, { base = dimBase })
dimNative:SetAlpha(0.4)
assert(dimNative:GetAlpha() == 0, "Blizzard's request while attached is faded again")
dimK.Modules.Disable("Nameplates")
assert(dimNative:GetAlpha() == 0.4, "Disable returns the alpha Blizzard last asked for, got " .. tostring(dimNative:GetAlpha()))
assert(#dimEnv._errors == 0, tostring(dimEnv._errors[1]))
print("native alpha: 0.6 before the fade and 0.4 asked while attached both come back")

-- A base the game hands from a normal unit to a widgets-only one stays Blizzard's, so it must stop stacking by the
-- hidden plate's old footprint: detaching puts the registered bounds back over the base, as The game's own size does,
-- and the next normal unit on that base gets its own footprint again.
local reuseEnv, reuseK, reuseNs = N.New({ stackingBounds = true })
local reuseBase = N.Add(reuseEnv, "nameplate1")
local reused = reuseNs.Plates.Get("nameplate1")
reuseEnv.RunTimers()
local bounds = assert(N.Last(reuseBase, "SetStackingBoundsFrame"), "the plate registered its stacking bounds")[1]
assert(bounds == reused.stackBounds, "the base stacks by the plate's own bounds frame")

local function FollowsPlate(label)
	assert(bounds:GetNumPoints() == 1 and select(2, bounds:GetPoint(1)) == reused, label .. ": the bounds follow the plate's footprint")
end

local function CoversBase(label)
	assert(bounds:GetNumPoints() == 2 and select(2, bounds:GetPoint(1)) == reuseBase and select(2, bounds:GetPoint(2)) == reuseBase,
		label .. ": the native-only plate stacks by its base, not by the old KstyleUI plate")
end

local function HandBase(from, to, data)
	N.Remove(reuseEnv, from)
	N.Add(reuseEnv, to, data, { base = reuseBase })
end

FollowsPlate("a normal unit")
local firstHeight = N.Last(bounds, "SetSize")[2]
HandBase("nameplate1", "nameplate2", { widgetsOnly = true })
reuseEnv.RunTimers()
assert(not reuseNs.Plates.Get("nameplate2"), "a widgets-only unit keeps Blizzard's plate")
assert(N.Last(reuseBase, "SetStackingBoundsFrame")[1] == bounds, "the engine keeps the registered frame")
CoversBase("a widgets-only unit")
HandBase("nameplate2", "nameplate3")
assert(reuseNs.Plates.Get("nameplate3") == reused, "the next normal unit reuses the plate")
FollowsPlate("the next normal unit")

-- A stacking sync, such as a spacing change, settles every built plate, the pooled one included.
HandBase("nameplate3", "nameplate4", { widgetsOnly = true })
reuseK.Options.Write("Nameplates", "stacking.spacing", 1.2)
reuseEnv.RunTimers()
CoversBase("a stacking sync while the base is Blizzard's")
local sizedBefore = #N.Calls(bounds, "SetSize")
HandBase("nameplate4", "nameplate5")
FollowsPlate("a normal unit after the sync")
assert(#N.Calls(bounds, "SetSize") > sizedBefore, "the new unit sizes the bounds afresh")
local height = N.Last(bounds, "SetSize")[2]
assert(math.abs(height - firstHeight * 1.2) < 1e-6, "at the spacing changed while the base was Blizzard's: " .. height .. " for " .. firstHeight * 1.2)
assert(#reuseEnv._errors == 0, tostring(reuseEnv._errors[1]))
print("stacking bounds: plate, then the base for a widgets-only unit, then the plate again, through a stacking sync")
