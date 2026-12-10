-- test-logger.lua: KstyleUI.Logger writes each file's devlog lines, once per key where asked, and a failed write never stops its caller.
local CoreEnv = dofile("Tools/regression/core_env.lua")

local function messages(env, module)
	local out = {}
	for _, entry in ipairs(env.KstyleUIDB.devlog) do
		if entry.module == module then
			out[#out + 1] = entry.message
		end
	end
	return out
end

do
	local env, K = CoreEnv.New()
	CoreEnv.LoadSaved(env)
	local Log, LogOnce = K.Logger("LoggerTest")
	local _, OtherOnce = K.Logger("LoggerTest")
	local Prefixed = K.Logger("LoggerTest", "zygor: ")
	Log("plain line")
	LogOnce("engine", "first once")
	LogOnce("engine", "first once again")
	OtherOnce("engine", "second file's once")
	Prefixed("anchored")
	local got = messages(env, "LoggerTest")
	assert(#got == 4, "four lines reach the devlog, got " .. #got)
	assert(got[1] == "plain line", "Log writes the message unchanged")
	assert(got[2] == "first once", "LogOnce writes the first message for a key")
	assert(got[3] == "second file's once", "each Logger keeps its own once keys")
	assert(got[4] == "zygor: anchored", "the prefix goes before the message")
	print("ok Logger writes plain, once-per-key and prefixed lines under its section")
end

do
	local env, K = CoreEnv.New()
	CoreEnv.LoadSaved(env)
	local Log, LogOnce = K.Logger("LoggerTest")
	local real = K.DevTest.Log
	K.DevTest.Log = function()
		error("devlog unavailable")
	end
	local ok = pcall(Log, "dropped")
	assert(ok, "a failed devlog write does not throw into the caller")
	ok = pcall(LogOnce, "k", "dropped once")
	assert(ok, "a failed once write does not throw into the caller")
	K.DevTest.Log = nil
	assert(pcall(Log, "no writer"), "a missing DevTest.Log writes nothing and does not throw")
	K.DevTest.Log = real
	Log("back")
	local got = messages(env, "LoggerTest")
	assert(#got == 1 and got[1] == "back", "only the line written after the writer came back is kept")
	print("ok a failed or missing devlog writer never stops the caller")
end

do
	local env, K = CoreEnv.New()
	local saved = env.issecretvalue
	env.issecretvalue = nil
	assert(K.IsSecret("x") == false, "IsSecret is false where the client has no issecretvalue")
	env.issecretvalue = function(v)
		return v == "hidden"
	end
	assert(K.IsSecret("hidden") == true and K.IsSecret("shown") == false, "IsSecret asks issecretvalue at call time")
	assert(K.Widgets.IsSecret == K.IsSecret, "the kit's IsSecret is the Core one")
	env.issecretvalue = saved
	print("ok IsSecret reads issecretvalue at call time and is the kit's IsSecret")
end
