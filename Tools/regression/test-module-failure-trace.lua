-- test-module-failure-trace.lua: a module whose Enable throws keeps the KstyleUI files and lines it stopped at, read
-- from the client's stack in the client's own format and never from the error's text; only KstyleUI's own folders count,
-- an error raised inside the client's error handler cannot replace the trace, a stack reader that throws or a secret
-- stack leaves no trace and still forwards the error once, the devlog and the copied report carry the trace only for a
-- part that reads error, and a clean restart clears it.
local TocFiles = dofile("Tools/regression/toc_files.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local PRIVATE = "Valerin-Silvermoon Player-123-456"

-- ClientPath(chunk) -> the path the Forever client prints for a file the stub loaded as chunk, or nil for test code.
local function ClientPath(chunk)
	if chunk:match("^Core/") then
		return "Interface/AddOns/KstyleUI/" .. chunk
	end
	if chunk:match("^KstyleUI_[%w_]+/") then
		return "Interface/AddOns/" .. chunk
	end
end

-- ClientStack(start) -> the real Lua stack from level start, printed the way the client's debugstack prints it
-- ("[Interface/AddOns/KstyleUI_ActionBars/SlabUnleashed.lua]:127: in function 'Dress'", from a BugGrabber capture).
local function ClientStack(start)
	local lines = {}
	for line in debug.traceback("", start + 1):gmatch("[^\n]+") do
		local chunk, number, rest = line:match("^%s*([^:%s]+%.lua):(%d+):(.*)$")
		local path = chunk and ClientPath(chunk)
		if path then
			lines[#lines + 1] = "[" .. path .. "]:" .. number .. ":" .. rest
		elseif line:match("^%s*%[C%]") then
			lines[#lines + 1] = (line:gsub("^%s*", ""))
		end
	end
	return table.concat(lines, "\n") .. "\n"
end

-- ClientXpcall is the client's xpcall: it passes the arguments and runs the handler at the throw, before the stack
-- unwinds, as the BugGrabber capture shows (Init.lua's reporter above the HookScript frame that threw). The shared
-- stub's runs the handler after pcall returns, which leaves no stack to read.
local function ClientXpcall(fn, handler, ...)
	local n, args = select("#", ...), { ... }
	return xpcall(function()
		return fn(unpack(args, 1, n))
	end, handler)
end

local function Install(env)
	env.xpcall = ClientXpcall
	env.C_AddOns = {
		DoesAddOnExist = function() return true end,
		IsAddOnLoaded = function(folder) local loaded = folder == "KstyleUI_UnitFrames"; return loaded, loaded end,
		GetAddOnMetadata = function() return env._version or "@project-version@" end,
		DoesAddOnHaveLoadError = function() return false end,
		GetAddOnInfo = function(folder) return folder, folder, "", false, "DEMAND_LOADED", "INSECURE" end,
		IsAddOnLoadOnDemand = function() return true end,
	}
end

-- Boot(stack) -> env, K, fail: UnitFrames' Enable lives in a chunk named like the addon's file and throws PRIVATE on
-- its third line while fail.on is true.
local function Boot(stack, setup)
	local env, K = CoreEnv.New({ setup = function(e)
		e.debugstack = stack
		Install(e)
		if setup then setup(e) end
	end })
	local fail = { on = true }
	local source = "local fail, text = ...\nreturn function()\n\tif fail.on then error(text, 0) end\nend\n"
	local enable = assert(loadstring(source, "@KstyleUI_UnitFrames/Module.lua"))(fail, PRIVATE)
	K.Modules.Register({ name = "UnitFrames", defaults = {}, Enable = enable, Disable = function() end })
	CoreEnv.LoadSaved(env)
	K.Store.Module("UnitFrames").enabled = true
	CoreEnv.Login(env)
	return env, K, fail
end

local function Logged(K, module, message)
	for _, entry in ipairs(K.Store.Data().devlog) do
		if entry.module == module and entry.message == message then
			return true
		end
	end
	return false
end

local function Row(K, name)
	for _, row in ipairs(K.Health.Modules()) do
		if row.name == name then
			return row
		end
	end
end

do
	local env, K, fail = Boot(ClientStack)
	assert(K.Modules.HasFailed("UnitFrames"), "the Enable that throws fails the module")
	local trace = assert(K.Modules.FailureTrace("UnitFrames"), "a failed Enable keeps where it stopped")
	assert(trace:find("^KstyleUI_UnitFrames/Module%.lua:3 < KstyleUI/Core/Modules%.lua:%d+"), "the throw comes first, then the KstyleUI code that started it: " .. trace)
	assert(not trace:find("Init.lua", 1, true), "the error reporter's own frames stay out: " .. trace)
	assert(select(2, trace:gsub(" < ", "")) <= 5, "at most six places: " .. trace)
	for _, private in ipairs({ "Valerin", "Silvermoon", "Player-" }) do
		assert(not trace:find(private, 1, true), "the trace never carries the error's text: " .. trace)
	end
	assert(Logged(K, "Error", PRIVATE), "the devlog keeps the error itself, as before")
	assert(Logged(K, "Error", "at " .. trace), "the devlog keeps where it happened")
	assert(Logged(K, "UnitFrames", "Enable failed at " .. trace .. "; Disable ran to clean up"), "the module's own line names where it stopped")
	assert(Row(K, "UnitFrames").state == "error" and Row(K, "UnitFrames").trace == trace, "the load check reads the trace for the part that hit the error")
	local report = K.Health.Report()
	assert(report:find("UnitFrames error at " .. trace, 1, true), "the copied report says where the part stopped:\n" .. report)
	for _, private in ipairs({ "Valerin", "Silvermoon", "Player-" }) do
		assert(not report:find(private, 1, true), "the report still carries no error text:\n" .. report)
	end
	assert(not report:find("\n", 1, true), "the report stays one line")
	assert(K.Modules.FailureTrace("Chat") == nil, "a module that is not registered has no trace")
	env._version = "0.0.1"
	assert(Row(K, "UnitFrames").state == "outdated" and Row(K, "UnitFrames").trace == nil, "a part read as another version shows no trace from its failed start")
	assert(K.Health.Report():find("UnitFrames outdated,", 1, true), "the report names only the version problem:\n" .. K.Health.Report())
	env._version = nil

	fail.on = false
	K.Modules.Disable("UnitFrames")
	K.Modules.Enable("UnitFrames")
	env.RunTimers()
	assert(K.Modules.IsRunning("UnitFrames") and not K.Modules.HasFailed("UnitFrames"), "the module starts once it stops throwing")
	assert(K.Modules.FailureTrace("UnitFrames") == nil, "a clean start clears the old trace")
	assert(not K.Health.Report():find(" at ", 1, true), "a running part has no trace in the report:\n" .. K.Health.Report())
end

do
	local older = table.concat({
		[[[string "@Interface\AddOns\KstyleUI\Core\Init.lua"]:19: in function <Interface\AddOns\KstyleUI\Core\Init.lua:11>]],
		"[C]: in function 'error'",
		[[[string "@Interface\AddOns\KstyleUI_ActionBars\Slab.lua"]:812: in function 'Enable']],
		[[[C]: in function <Interface\AddOns\KstyleUI_ActionBars\Decoy.lua:1>]],
		[[Interface\AddOns\KstyleUI_ActionBars\Module.lua:633: in function <Interface\AddOns\KstyleUI_ActionBars\Module.lua:583>]],
		"[C]: in function 'xpcall'",
		[[[string "@Interface\AddOns\KstyleUI\Core\Init.lua"]:30: in function 'Call']],
		[[[string "@Interface\AddOns\KstyleUI\Core\Modules.lua"]:33: in function <Interface\AddOns\KstyleUI\Core\Modules.lua:27>]],
		[[[string "@Interface\AddOns\KstyleUI\Core\Modules.lua"]:160: in function <Interface\AddOns\KstyleUI\Core\Modules.lua:152>]],
		[[[string "@Interface\AddOns\KstyleUI\Core\Events.lua"]:38: in function <Interface\AddOns\KstyleUI\Core\Events.lua:35>]],
		[[[string "@Interface\AddOns\KstyleUI\Core\Combat.lua"]:51: in function <Interface\AddOns\KstyleUI\Core\Combat.lua:47>]],
		[[[string "@Interface\AddOns\KstyleUI\Core\Events.lua"]:90: in function <Interface\AddOns\KstyleUI\Core\Events.lua:85>]],
	}, "\n")
	local _, K = Boot(function() return older end)
	local trace = K.Modules.FailureTrace("UnitFrames")
	assert(trace == "KstyleUI_ActionBars/Slab.lua:812 < KstyleUI_ActionBars/Module.lua:633 < KstyleUI/Core/Modules.lua:33 < KstyleUI/Core/Modules.lua:160 < KstyleUI/Core/Events.lua:38 < KstyleUI/Core/Combat.lua:51",
		"an older client's backslash paths read the same way, a C frame's function name and the seventh place stay out: " .. tostring(trace))
end

do
	local _, K = Boot(nil)
	assert(K.Modules.HasFailed("UnitFrames") and K.Modules.FailureTrace("UnitFrames") == nil, "a client without debugstack still fails the module, with no trace")
	local report = K.Health.Report()
	assert(report:find("UnitFrames error", 1, true) and not report:find("UnitFrames error at", 1, true), "the report reads as before:\n" .. report)
end

do
	local secret = "[Interface/AddOns/KstyleUI_UnitFrames/Module.lua]:3: in function 'Enable'\n"
	local env, K = Boot(function() return secret end, function(e)
		e.issecretvalue = function(value) return value == secret end
	end)
	assert(K.Modules.HasFailed("UnitFrames") and K.Modules.FailureTrace("UnitFrames") == nil, "a secret stack is never read")
	assert(#env._errors == 1, "only the Enable itself raises: " .. table.concat(env._errors, "\n"))
end

do
	for _, foreign in ipairs({
		"[Interface/AddOns/OtherAddon/KstyleUI_Valerin/Silvermoon.lua]:3: in function 'Run'",
		"[Interface/AddOns/KstyleUI_Valerin/Silvermoon.lua]:3: in function 'Run'",
		"[string \"KstyleUI_UnitFrames/Valerin-Silvermoon.lua\"]:1: in main chunk",
		"[string \"local c=KstyleUI_UnitFrames/Valerin.lua\"]:1: in main chunk",
		"[string \"Valerin Interface/AddOns/KstyleUI_UnitFrames/Module.lua\"]:1: in main chunk",
		"[string \"@Interface/AddOns/KstyleUI_UnitFrames/Valerin-Silvermoon.lua\"]:5: in main chunk",
		"[Interface/AddOns/KstyleUI_UnitFrames/../OtherAddon/Valerin-Silvermoon.lua]:5: in function 'Run'",
		"[Interface/AddOns/KstyleUI_UnitFrames/Valerin Silvermoon.lua]:5: in function 'Run'",
		"[C]: in function <Interface/AddOns/KstyleUI_UnitFrames/Module.lua:2>",
	}) do
		local _, K = Boot(function() return "[C]: in function 'error'\n" .. foreign .. "\n" end)
		assert(K.Modules.FailureTrace("UnitFrames") == nil, "only a frame in one of KstyleUI's own folders counts: " .. foreign .. " gave " .. tostring(K.Modules.FailureTrace("UnitFrames")))
	end
end

do
	local folders, count, line = {}, 0, nil
	local _, K = Boot(function() return line end)
	for _, path in ipairs(TocFiles("%.lua$")) do
		local own = path:match("^KstyleUI_[%w_]+/") and path or "KstyleUI/" .. path
		if own ~= "KstyleUI/Core/Init.lua" then
			folders[own:match("^[^/]+")] = true
			line = "[Interface/AddOns/" .. own .. "]:7: in function 'Run'\n"
			K.Call(error, "x", 0)
			assert(K.LastErrorTrace() == own .. ":7", "every Lua file a TOC loads counts as KstyleUI's own: " .. own .. " gave " .. tostring(K.LastErrorTrace()))
		end
	end
	for _ in pairs(folders) do count = count + 1 end
	assert(count == 18, "the TOCs load KstyleUI and its 17 module folders, got " .. count)
end

do
	local inner = "local text = ...\nreturn function()\n\n\n\terror(text, 0)\nend\n"
	local raiseInner = assert(loadstring(inner, "@KstyleUI_ActionBars/Module.lua"))("inside the handler")
	local reached = 0
	local env, K = Boot(ClientStack, function(e)
		e.geterrorhandler = function()
			return function(err)
				e._errors[#e._errors + 1] = err
				reached = reached + 1
				if reached == 1 then e.KstyleUI.Call(raiseInner) end
			end
		end
	end)
	assert(reached == 2 and env._errors[2] == "inside the handler", "the client's handler raised its own caught error: " .. table.concat(env._errors, " / "))
	local trace = K.Modules.FailureTrace("UnitFrames")
	assert(trace and trace:find("^KstyleUI_UnitFrames/Module%.lua:3 < "), "an error raised inside the client's handler cannot replace the trace of the one that stopped Enable: " .. tostring(trace))
end

do
	local env, K = Boot(function() error("no stack") end)
	assert(K.Modules.HasFailed("UnitFrames") and K.Modules.FailureTrace("UnitFrames") == nil, "a stack reader that throws leaves no trace")
	assert(K.ErrorCount() == 1 and #env._errors == 1 and env._errors[1] == PRIVATE, "the original error is counted and forwarded once: " .. K.ErrorCount() .. ", " .. table.concat(env._errors, " / "))
end

do
	local _, K = Boot(function() return "[C]: in function 'error'\n[Interface/AddOns/OtherAddon/Main.lua]:5: in function 'Run'\n" end)
	assert(K.Modules.FailureTrace("UnitFrames") == nil, "a stack with no KstyleUI code gives no trace")
end

print("module failure trace ok")
