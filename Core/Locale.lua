-- Locale.lua: the locale table KstyleUI.L, which reads the client's string table and returns the key for a string with no entry, plus capitals that keep their accents and the game fonts that stand in where a face lacks the client's script or another alphabet a name can use.
local _, ns = ...

local L = setmetatable({}, {
	__index = function(_, key)
		return key
	end,
})
ns.L = L

local Locale = {}
ns.Locale = Locale

local CLIENT = type(GetLocale) == "function" and GetLocale() or "enUS"
if type(CLIENT) ~= "string" then
	CLIENT = "enUS"
end
local SHARED_TABLE = { esMX = "esES" }
local GAME_FONTS = {
	zhCN = { path = "Fonts\\ARKai_T.ttf", alphabet = "simplifiedchinese", every = true },
	zhTW = { path = "Fonts\\blei00d.TTF", alphabet = "traditionalchinese", every = true },
	koKR = { path = "Fonts\\2002.TTF", alphabet = "korean", every = true },
	ruRU = { path = "Fonts\\FRIZQT___CYR.TTF", alphabet = "russian" },
}
local STAND_IN_ORDER = { "ruRU", "koKR", "zhCN", "zhTW" }
local ALPHABETS = {}
for i, code in ipairs(STAND_IN_ORDER) do
	ALPHABETS[i] = GAME_FONTS[code].alphabet
end
local LATIN_ONLY = {}
for _, file in ipairs({ "Cinzel-SemiBold.ttf", "CinzelCaps-Medium.ttf", "CinzelNames-Medium.ttf", "CinzelUnit-Medium.ttf", "CinzelNames-SemiBold.ttf", "CinzelUnit-SemiBold.ttf", "FolioDisplay-Regular.ttf", "BarlowSemiCondensedTabular-SemiBold.ttf", "BarlowSemiCondensedTabular-Bold.ttf" }) do
	LATIN_ONLY[file:lower()] = true
end
local TRACKED_FACES = { ["CinzelCaps-Medium.ttf"] = true, ["CinzelNames-Medium.ttf"] = true, ["CinzelUnit-Medium.ttf"] = true, ["FolioCaps-SemiBold.ttf"] = true, ["CinzelNames-SemiBold.ttf"] = true, ["CinzelUnit-SemiBold.ttf"] = true }
local SPACED_FACES = { ["AlegreyaSansTabular-Regular.ttf"] = true, ["AlegreyaSansTabular-Medium.ttf"] = true, ["AlegreyaSansTabular-Bold.ttf"] = true, ["AlegreyaSansTabular-ExtraBold.ttf"] = true }
local OWN_ROOT = "interface\\addons\\kstyleui\\media\\fonts\\"
local OWN_FONTS = "\\kstyleui\\media\\fonts\\"
local CAPITALS = { ["\197\147"] = "\197\146", ["\195\191"] = "\197\184" }
local SMALLS = { ["\197\146"] = "\197\147", ["\197\184"] = "\195\191" }

local fallback = GAME_FONTS[CLIENT]

Locale.CLIENT = CLIENT
Locale.SPACED = not (fallback and fallback.every)
Locale.ALPHABETS = ALPHABETS

function Locale.Uses(code)
	return code == CLIENT or code == SHARED_TABLE[CLIENT]
end

local translations = {}

function Locale.Add(strings)
	for key, text in pairs(strings) do
		rawset(L, key, text)
		translations[text] = true
	end
end

function Locale.IsTranslation(text)
	return translations[text] == true
end

local ownFiles = {}

local function OwnFile(path)
	local file = ownFiles[path]
	if file == nil then
		local key = path:lower():gsub("/", "\\")
		local at = key:find(OWN_FONTS, 1, true)
		file = at and key:sub(at + #OWN_FONTS) or false
		ownFiles[path] = file
	end
	return file
end

function Locale.Font(path)
	if not fallback or type(path) ~= "string" then
		return path
	end
	local file = OwnFile(path)
	if file and (fallback.every or LATIN_ONLY[file]) then
		return fallback.path
	end
	return path
end

local function StandIn(path, game)
	if game == fallback then
		return Locale.Font(path)
	end
	local file = game.alphabet == "russian" and OwnFile(path)
	if file and not LATIN_ONLY[file] then
		return path
	end
	return game.path
end

function Locale.StandIns(path)
	local out = {}
	for i, code in ipairs(STAND_IN_ORDER) do
		local game = GAME_FONTS[code]
		out[i] = { alphabet = game.alphabet, path = StandIn(path, game) }
	end
	return out
end

local function Capital(lead, trail)
	local byte = trail:byte()
	if lead == "\195" and byte >= 160 and byte <= 190 and byte ~= 183 then
		return lead .. string.char(byte - 32)
	end
	return CAPITALS[lead .. trail]
end

function Locale.TrackMode(path)
	if type(path) == "string" then
		local lower = path:lower():gsub("/", "\\")
		local file = lower:sub(1, #OWN_ROOT) == OWN_ROOT and path:sub(#OWN_ROOT + 1)
		if file and TRACKED_FACES[file] then
			return "face"
		end
		if file and SPACED_FACES[file] and Locale.SPACED then
			return "space"
		end
	end
	return nil
end

function Locale.CanTrack(path)
	return Locale.TrackMode(path) ~= nil
end

function Locale.Upper(text)
	return (text:upper():gsub("([\195\197])([\128-\191])", Capital))
end

local function Small(lead, trail)
	local byte = trail:byte()
	if lead == "\195" and byte >= 128 and byte <= 158 and byte ~= 151 then
		return lead .. string.char(byte + 32)
	end
	return SMALLS[lead .. trail]
end

function Locale.Lower(text)
	return (text:lower():gsub("([\195\197])([\128-\191])", Small))
end

function Locale.Path(...)
	local parts = {}
	for i = 1, select("#", ...), 2 do
		local name, english = select(i, ...)
		if type(name) == "string" and name ~= "" then
			parts[#parts + 1] = name
		else
			parts[#parts + 1] = english
		end
	end
	return table.concat(parts, " > ")
end
