-- test-profiles-import-envelope.lua: a whole-profile envelope (KSS1: with scope everything, as a share with cooldowns per specialization is) imports the profile string it holds as that string imports on its own, so one just under Store's 131,072-character limit is not refused after the import encodes it again.
local W = dofile("Tools/regression/widget_env.lua")
local env, K = W.New()
local Store, Codec = K.Store, K.Codec
local LIMIT = 131072

-- DataBars is a section known only by its module switch here, so it takes any text value of up to 1,024 bytes.
local function ProfileString(filler)
	local notes = { last = string.rep("b", filler) }
	for i = 1, 94 do notes["note" .. i] = string.rep("a", 1024) end
	return W.CoreEnv.CraftLua({ kind = "KstyleUI profile", version = Store.DB_VERSION, name = "Big", settings = { DataBars = notes } })
end

-- The longest filler whose profile string still fits the limit.
local low, high = 0, 1024
while low < high do
	local middle = math.ceil((low + high) / 2)
	if #ProfileString(middle) <= LIMIT then low = middle else high = middle - 1 end
end
local filler = low
local profile = ProfileString(filler)
assert(#profile > LIMIT - 8, "the profile string sits just under the limit: " .. #profile)
local envelope = "KSS1:" .. Codec.EncodeBase64(Codec.Serialize({ scope = "everything", profile = profile }))

assert(Store.Import(profile, "Plain"), "the profile string imports on its own")
assert(Store.SetProfile("Default"))
local ok, name = Store.Import(envelope, "Enveloped")
assert(ok, "the envelope imports the same profile: " .. tostring(name))
assert(Store.ProfileName() == "Enveloped" and Store.Module("DataBars").last == string.rep("b", filler), "with the profile's own settings")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("profiles import envelope ok")
