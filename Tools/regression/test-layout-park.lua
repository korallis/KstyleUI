-- test-layout-park.lua: Layout.Park, the owner-off state. An element its owner switched off and parked is neither shown nor watched: its
-- shown rule registers no event and a rule turning visible never shows it again, while an element only taken off Layout's screen with
-- SetLive(false), as a docked bar is, keeps following its rule. Unparking listens again and applies the rule at once.
local W = dofile("Tools/regression/widget_env.lua")

local function Element(K, env, key)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(120, 20)
	K.Layout.Register(frame, key, { anchor = "CENTER", x = 0, y = 0 }, { label = key })
	return frame
end

local function Listening(env, event)
	local n = 0
	for _, frame in ipairs(env._frames) do
		if not frame._blizzard and frame:IsEventRegistered(event) then n = n + 1 end
	end
	return n
end

local env, K = W.New()
local Layout = K.Layout
local base = Listening(env, "PLAYER_TARGET_CHANGED")
local parked, docked = Element(K, env, "Test.Parked"), Element(K, env, "Test.Docked")
assert(Layout.Set("Test.Parked", "shown", "target") and Layout.Set("Test.Docked", "shown", "target"))
env.SetTarget(false)
assert(not parked:IsShown() and not docked:IsShown(), "no target: the rule hides both")
assert(Listening(env, "PLAYER_TARGET_CHANGED") == base + 1, "Layout watches the target for their rules")

-- The owner switches one off and parks it; the other is only taken off Layout's screen, as a docked bar is.
assert(Layout.SetLive("Test.Parked", false) and Layout.Park("Test.Parked", true))
parked:Hide()
assert(Layout.SetLive("Test.Docked", false))
env.SetTarget(true)
assert(docked:IsShown(), "an element off Layout's screen still shows with a target")
assert(not parked:IsShown(), "a parked element stays hidden when its rule turns visible")
env.SetTarget(false)
assert(not docked:IsShown(), "and the docked one hides without a target")

-- Parked alone, the rule's event is let go.
assert(Layout.Park("Test.Docked", true))
docked:Hide()
assert(Listening(env, "PLAYER_TARGET_CHANGED") == base, "with every element that reads the target parked, Layout lets PLAYER_TARGET_CHANGED go")
env.SetTarget(true)
assert(not parked:IsShown() and not docked:IsShown(), "and shows neither")

-- Unparking listens again and applies the rule at once.
env.SetTarget(false)
parked:Show()
assert(Layout.SetLive("Test.Parked", true) and Layout.Park("Test.Parked", false))
assert(Listening(env, "PLAYER_TARGET_CHANGED") == base + 1, "unparked, Layout watches the target again")
assert(not parked:IsShown(), "and the rule hides it at once without a target")
env.SetTarget(true)
assert(parked:IsShown(), "and shows it with one")
assert(Layout.Park("Test.Unknown", true) == false, "an unknown key parks nothing")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("layout park ok")
