-- test-groupframes-blizzard-raid.lua: in a raid, Hide Blizzard raid frames takes the game's raid frames off screen and gives them back, live, each way; Keep raid tools available leaves the game's raid manager up and Off hides it; disabling the module gives every frame back.
local G = dofile("Tools/regression/group_env.lua")

local saved = { version = 42, profiles = { Default = { GroupFrames = { enabled = true } } }, characters = {}, layouts = {} }
local env, K = G.New({ saved = saved })
G.SetRoster(env, "raid", G.Members(10))
env.RunTimers()

local raid, manager = env.CompactRaidFrameContainer, env.CompactRaidFrameManager
local function Up(frame)
	return frame:IsVisible() and not K.Safe.IsHidden(frame)
end

assert(not Up(raid), "the game's raid frames are off screen while Hide Blizzard raid frames is on")
assert(Up(manager), "the game's raid manager stays up while Keep raid tools available is on")

K.Options.Write("GroupFrames", "blizzard.raid", false)
env.RunTimers()
assert(Up(raid), "switching Hide Blizzard raid frames off gives the game's raid frames back")
assert(Up(manager), "the raid manager is untouched by the raid frames row")

K.Options.Write("GroupFrames", "blizzard.raid", true)
env.RunTimers()
assert(not Up(raid), "switching Hide Blizzard raid frames on again takes them off screen")

K.Options.Write("GroupFrames", "blizzard.keepManager", false)
env.RunTimers()
assert(not Up(manager), "Keep raid tools available off takes the game's raid manager off screen")
K.Options.Write("GroupFrames", "blizzard.keepManager", true)
env.RunTimers()
assert(Up(manager), "Keep raid tools available on gives the raid manager back")

K.Options.Write("GroupFrames", "blizzard.keepManager", false)
env.RunTimers()
K.Modules.Disable("GroupFrames")
env.RunTimers()
assert(Up(raid) and Up(manager), "disabling the module gives the raid frames and the raid manager back")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("groupframes blizzard raid ok")
