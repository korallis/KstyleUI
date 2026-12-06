-- Fonts.lua: asks the game for every font KstyleUI may use while it is loading, since this client loads a font file only when first asked for during a loading screen, and makes the font families that draw other alphabets in the game's own faces.
local addonName, ns = ...

local Tokens, Theme, Store, L = ns.Tokens, ns.Theme, ns.Store, ns.L

local Fonts = {}
ns.Fonts = Fonts

local SECTION = "Fonts"
local PROBE_SIZE = 12
local MAX_DEPTH = 8
local MAX_FAMILIES = 1024

local holders = {}
local loaded = {}
local reported = {}
local made = 0
local families = {}
local familiesMade = 0

local function Log(message)
	ns.DevTest.Log(SECTION, message)
end

function Fonts.Request(path)
	if not Theme.IsFontPath(path) then
		return false
	end
	if loaded[path] then
		return true
	end
	if type(CreateFont) ~= "function" then
		return false
	end
	local holder = holders[path]
	if not holder then
		made = made + 1
		holder = CreateFont("KstyleUIFont" .. made)
		holders[path] = holder
	end
	loaded[path] = holder:SetFont(path, PROBE_SIZE, "") ~= false
	return loaded[path]
end

function Fonts.IsLoaded(path)
	return loaded[path] == true
end

local function PathKey(path)
	return type(path) == "string" and (path:lower():gsub("/", "\\")) or nil
end

local function TookFaces(family, members)
	local face = PathKey(family:GetFont())
	for _, member in ipairs(members) do
		if face == PathKey(member.file) then
			return true
		end
	end
	return false
end

local function MakeFamily(path, height, flags)
	if familiesMade >= MAX_FAMILIES then
		if familiesMade == MAX_FAMILIES then
			familiesMade = familiesMade + 1
			Log(MAX_FAMILIES .. " font families made this session; new sizes keep their face alone until a reload")
		end
		return false
	end
	local members = { { alphabet = "roman", file = path, height = height, flags = flags } }
	for _, standIn in ipairs(ns.Locale.StandIns(path)) do
		members[#members + 1] = { alphabet = standIn.alphabet, file = standIn.path, height = height, flags = flags }
	end
	familiesMade = familiesMade + 1
	local ok, family = pcall(CreateFontFamily, "KstyleUIFamily" .. familiesMade, members)
	if ok and type(family) == "table" and TookFaces(family, members) then
		return family
	end
	local reason = ok and "it came back without its faces" or tostring(family)
	Log("the font family for " .. path .. " did not form (" .. reason .. "); its text keeps the face alone")
	return false
end

function Fonts.Family(path, height, flags)
	if type(CreateFontFamily) ~= "function" or type(path) ~= "string" then
		return nil
	end
	local byPath = families[path]
	if not byPath then
		byPath = {}
		families[path] = byPath
	end
	local byFlags = byPath[flags]
	if not byFlags then
		byFlags = {}
		byPath[flags] = byFlags
	end
	local family = byFlags[height]
	if family == nil and Fonts.Request(path) then
		family = MakeFamily(path, height, flags)
		byFlags[height] = family
	end
	return family or nil
end

local function Collect(value, out, depth, seen)
	if type(value) == "string" and Theme.IsFontPath(value) then
		out[#out + 1] = value
	elseif type(value) == "table" and depth < MAX_DEPTH and not seen[value] then
		seen[value] = true
		for _, child in pairs(value) do
			local kind = type(child)
			if kind == "table" then
				Collect(child, out, depth + 1, seen)
			elseif kind == "string" then
				if seen[child] == nil then
					seen[child] = Theme.IsFontPath(child)
				end
				if seen[child] then
					out[#out + 1] = child
				end
			end
		end
	end
end

local function Wanted()
	local out = {}
	for _, item in ipairs(Tokens.MediaList("font")) do
		out[#out + 1] = item.path
	end
	for _, path in ipairs(Tokens.RoleFontPaths()) do
		out[#out + 1] = path
	end
	if Store.IsLoaded() then
		Collect(Store.Profile(), out, 0, {})
	end
	return out
end

local function RequestAll(paths, atRuntime)
	for _, path in ipairs(paths) do
		if not Fonts.Request(path) and not reported[path] then
			reported[path] = true
			if atRuntime then
				ns.Print(string.format(L["the font %s shows after you type /reload."], path:match("([^\\/]+)$") or path))
			else
				Log("the font " .. path .. " did not load while the game was loading")
			end
		end
	end
end

RequestAll(Wanted(), false)

ns.Events.Register(SECTION, "ADDON_LOADED", function(_, name)
	if name == addonName and Store.IsLoaded() then
		ns.Events.Unregister(SECTION, "ADDON_LOADED")
		RequestAll(Wanted(), false)
	end
end)
ns.Events.Register(SECTION, "PLAYER_LOGIN", function()
	ns.Events.Unregister(SECTION, "PLAYER_LOGIN")
	RequestAll(Wanted(), false)
end)
ns.Callbacks.Register("SettingChanged", SECTION, function(_, _, _, value)
	local paths = {}
	Collect(value, paths, 0, {})
	RequestAll(paths, true)
end)
ns.Callbacks.Register("ProfileChanged", SECTION, function()
	RequestAll(Wanted(), true)
end)
