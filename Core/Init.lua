-- Init.lua: create the KstyleUI namespace from the addon's private table.
local addonName, ns = ...

KstyleUI = ns
ns.VERSION = "@project-version@"
ns.CODE_BUILD = 1
ns.ADDON_NAME = addonName

local TRACE_PLACES = 6
local THIS_FILE = "KstyleUI/Core/Init.lua"
local SOURCE_FORMS = { "^%[string \"@?([^\"]*)\"%]:(%d+):", "^%[([^%]]*)%]:(%d+):", "^([^%[:]+):(%d+):" }
local OWN_FOLDERS = {}
for _, folder in ipairs({ "KstyleUI", "KstyleUI_ActionBars", "KstyleUI_Auras", "KstyleUI_Bags", "KstyleUI_Chat", "KstyleUI_CombatText", "KstyleUI_Cooldowns",
	"KstyleUI_DataBars", "KstyleUI_GroupFrames", "KstyleUI_Meters", "KstyleUI_Minimap", "KstyleUI_Nameplates", "KstyleUI_Options", "KstyleUI_QoL",
	"KstyleUI_Routes", "KstyleUI_Skins", "KstyleUI_Tooltips", "KstyleUI_UnitFrames" }) do
	OWN_FOLDERS[folder] = true
end

local errors = 0
local lastTrace

local function OwnPlace(line)
	for _, form in ipairs(SOURCE_FORMS) do
		local source, number = line:match(form)
		if source then
			local folder, file = source:gsub("\\", "/"):match("^Interface/AddOns/([^/]+)/([%w_/]+%.lua)$")
			if OWN_FOLDERS[folder] then
				return folder .. "/" .. file, number
			end
			return nil
		end
	end
end

local function OwnTrace()
	if type(debugstack) ~= "function" then
		return nil
	end
	local stack = debugstack(2)
	if issecretvalue and issecretvalue(stack) or type(stack) ~= "string" then
		return nil
	end
	local places = {}
	for line in stack:gmatch("[^\n]+") do
		local path, number = OwnPlace(line)
		if path and path ~= THIS_FILE then
			places[#places + 1] = path .. ":" .. number
			if #places == TRACE_PLACES then
				break
			end
		end
	end
	return places[1] and table.concat(places, " < ") or nil
end

local function report(err)
	errors = errors + 1
	local traced, trace = pcall(OwnTrace)
	trace = traced and trace or nil
	local DevTest = ns.DevTest
	if DevTest and DevTest.Log then
		DevTest.Log("Error", err)
		if trace then
			DevTest.Log("Error", "at " .. trace)
		end
	end
	local handler = geterrorhandler and geterrorhandler()
	if handler then
		handler(err)
	end
	lastTrace = trace
	return err
end

local XPCALL_PASSES_ARGS = select(2, xpcall(function(value)
	return value
end, report, true)) == true

function ns.Call(fn, ...)
	if XPCALL_PASSES_ARGS then
		return xpcall(fn, report, ...)
	end
	local n, args = select("#", ...), { ... }
	return xpcall(function()
		return fn(unpack(args, 1, n))
	end, report)
end

function ns.ErrorCount()
	return errors
end

function ns.LastErrorTrace()
	return lastTrace
end

function ns.Print(message)
	print("KstyleUI: " .. tostring(message))
end

function ns.IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

function ns.Logger(section, prefix)
	local logged = {}
	local function Log(message)
		local devtest = ns.DevTest
		if devtest and devtest.Log then
			if prefix then
				message = prefix .. message
			end
			pcall(devtest.Log, section, message)
		end
	end
	local function LogOnce(key, message)
		if not logged[key] then
			logged[key] = true
			Log(message)
		end
	end
	return Log, LogOnce
end
