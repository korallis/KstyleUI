-- test-names-other-alphabets.lua: on a German or English client a Cyrillic, Korean or Chinese name on the target and target-of-target frames draws in the game's own face for that alphabet, while a Latin name keeps KstyleUI's face, size and edge exactly as before (DC-20261206-3: a deDE tester saw Russian names as rows of boxes). The kit gives each text a font family whose roman face is KstyleUI's and whose other alphabets are the game's faces, keeps the text's colour, justification, spacing and indent when it does, and gives a Blizzard font object's other alphabets the same stand-ins. A face that draws Cyrillic itself keeps Cyrillic text, a Russian client keeps its own font for Cyrillic, and a client without CreateFontFamily keeps setting the face alone.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local OWN = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\"
local CYRILLIC_FACE, KOREAN_FACE, CHINESE_FACE = "Fonts\\FRIZQT___CYR.TTF", "Fonts\\2002.TTF", "Fonts\\ARKai_T.ttf"
local NAMES = { roman = "Arthas", russian = "Владимир", korean = "세종대왕", simplifiedchinese = "李白" }

-- The client picks a family's member from the alphabet of the text it draws (Total RP 3's FontUtil.GetFontForText
-- reads it back that way), and a family answers GetFont with its roman member's face.
local function Alphabet(text)
	if text:find("[\208-\211][\128-\191]") then
		return "russian"
	end
	if text:find("\234[\176-\191]") or text:find("[\235\236][\128-\191]") or text:find("\237[\128-\158]") then
		return "korean"
	end
	if text:find("[\228-\233][\128-\191][\128-\191]") then
		return "simplifiedchinese"
	end
	return "roman"
end

local function ModelFamilies(env)
	function env.CreateFontFamily(name, members)
		local family = env.CreateFont(name)
		local byAlphabet = {}
		for _, member in ipairs(members) do
			local font = env.CreateFont()
			font:SetFont(member.file, member.height, member.flags)
			byAlphabet[member.alphabet] = font
		end
		rawset(family, "_members", byAlphabet)
		rawset(family, "GetFontObjectForAlphabet", function(self, alphabet)
			return byAlphabet[alphabet] or self
		end)
		family:SetFont(byAlphabet.roman:GetFont())
		return family
	end
end

-- Drawn(env, text) -> face, height, flags: what the client draws the text's shown string with. A font SetFont gave the
-- string draws every alphabet; a font family draws each string with its member for that string's alphabet.
local function Drawn(env, text)
	local own = text._state.Font
	if own then
		return own[1], own[2], own[3]
	end
	local object = text._state.FontObject and text._state.FontObject[1]
	local members = type(object) == "table" and rawget(object, "_members")
	local face = members and members[Alphabet(U.Shown(env, text))] or object
	return face:GetFont()
end

local function Boot(locale, families)
	local env, K, ns = U.New({ setup = function(e)
		e.GetLocale = function()
			return locale
		end
		if families then
			ModelFamilies(e)
		end
	end })
	return env, K, ns
end

local function NameText(ns, kind)
	return ns.Frames.Get(kind).views[1].name
end

local function Show(env, name)
	U.SetUnit(env, "target", { name = name, level = 60, health = 3000, healthMax = 3000, reaction = 5, isPlayer = true, class = "MAGE" })
	U.SetUnit(env, "targettarget", { name = name, level = 60, health = 3000, healthMax = 3000, reaction = 5, isPlayer = true, class = "PRIEST" })
	env.SetTarget(true)
	env.RunTimers()
	W.Tick(env, 0.1)
end

local function Clean(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": no error: " .. tostring(env._errors[1]))
end

-- What a client without font families draws, for comparison: the face alone, for every name.
local plainEnv, plainK, plainNs = Boot("deDE", false)
Show(plainEnv, NAMES.roman)
local before = {}
for _, kind in ipairs({ "target", "targettarget" }) do
	local face, height, flags = Drawn(plainEnv, NameText(plainNs, kind))
	assert(face:find(OWN, 1, true) == 1, "a client without CreateFontFamily draws the " .. kind .. " name in KstyleUI's face, got " .. tostring(face))
	before[kind] = { face, height, flags }
end
Show(plainEnv, NAMES.russian)
assert(Drawn(plainEnv, NameText(plainNs, "target")) == before.target[1], "a client without CreateFontFamily keeps setting the face alone")
Clean(plainEnv, plainK, "no families")

-- German and English clients: every alphabet on both frames draws in a face that has its glyphs, and Latin is unchanged.
local WANT = { russian = CYRILLIC_FACE, korean = KOREAN_FACE, simplifiedchinese = CHINESE_FACE }
for _, locale in ipairs({ "deDE", "enUS" }) do
	local env, K, ns = Boot(locale, true)
	for alphabet, name in pairs(NAMES) do
		Show(env, name)
		for _, kind in ipairs({ "target", "targettarget" }) do
			local face, height, flags = Drawn(env, NameText(ns, kind))
			local where = locale .. ": the " .. kind .. " name " .. name
			if alphabet == "roman" then
				local was = before[kind]
				assert(face == was[1] and height == was[2] and flags == was[3], where .. " keeps " .. was[1] .. " at " .. tostring(was[2]) .. ", got " .. tostring(face) .. " at " .. tostring(height))
			else
				assert(face == WANT[alphabet], where .. " draws in " .. WANT[alphabet] .. ", which has its glyphs; got " .. tostring(face))
				assert(height == before[kind][2] and flags == before[kind][3], where .. " keeps the name's size and edge")
			end
		end
	end
	Clean(env, K, locale)
end

-- The kit: a face that has Cyrillic keeps Cyrillic text; the text keeps the colour, justification, spacing and indent it
-- had even when SetFontObject hands it the family's own (whether the client does is unproven).
do
	local env, K = Boot("deDE", true)
	local Widgets = K.Widgets
	local root = K.Scale.Root()
	local body = Widgets.Text(root, "body", "text")
	body:SetText(NAMES.russian)
	assert(Drawn(env, body) == K.Tokens.Font("body"), "PT Serif has Cyrillic, so a Cyrillic body text keeps it")

	local name = Widgets.Text(root, "names", "text")
	local function TakeFontObjectLook(self, font)
		self._state.TextColor = { 1, 1, 1, 1, n = 4 }
		self._state.JustifyH, self._state.JustifyV = { "CENTER", n = 1 }, { "MIDDLE", n = 1 }
		self._state.Spacing, self._state.IndentedWordWrap = { 0, n = 1 }, { false, n = 1 }
		self._state.FontObject, self._state.Font = { font, n = 1 }, nil
	end
	rawset(name, "SetFontObject", TakeFontObjectLook)
	name:SetTextColor(0.2, 0.4, 0.6, 0.8)
	name:SetJustifyH("LEFT")
	name:SetJustifyV("TOP")
	name:SetSpacing(3)
	name:SetIndentedWordWrap(true)
	Widgets.ApplyFont(name, K.Tokens.Font("names"), 23, "")
	name:SetText(NAMES.russian)
	assert(Drawn(env, name) == CYRILLIC_FACE, "a text the kit restyles takes a family that draws Cyrillic")
	local r, g, b, a = name:GetTextColor()
	assert(r == 0.2 and g == 0.4 and b == 0.6 and a == 0.8, "the text keeps its colour")
	assert(name:GetJustifyH() == "LEFT" and name:GetJustifyV() == "TOP", "the text keeps its justification")
	assert(name:GetSpacing() == 3 and name:GetIndentedWordWrap() == true, "the text keeps its spacing and indent")

	local header = env.CreateFontFamily("GameTooltipHeaderText", {
		{ alphabet = "roman", file = "Fonts\\FRIZQT__.TTF", height = 14, flags = "" },
		{ alphabet = "russian", file = "Fonts\\MORPHEUS_CYR.TTF", height = 14, flags = "" },
		{ alphabet = "korean", file = KOREAN_FACE, height = 15, flags = "" },
	})
	assert(Widgets.SetFont(header, K.Tokens.Font("names"), 16, "OUTLINE"), "a font object takes the face")
	assert(header:GetFont() == K.Tokens.Font("names"), "a Blizzard font object draws Latin in KstyleUI's face")
	local russian, korean = header:GetFontObjectForAlphabet("russian"), header:GetFontObjectForAlphabet("korean")
	assert(select(1, russian:GetFont()) == CYRILLIC_FACE and select(2, russian:GetFont()) == 16, "and Cyrillic in the game's Cyrillic face at the same size")
	assert(select(1, korean:GetFont()) == KOREAN_FACE and select(3, korean:GetFont()) == "OUTLINE", "and Korean in the game's Korean face with the same edge")
	Clean(env, K, "kit")
end

-- A Russian client draws Cyrillic in its own font, as before.
do
	local env, K, ns = Boot("ruRU", true)
	Show(env, NAMES.russian)
	assert(Drawn(env, NameText(ns, "target")) == CYRILLIC_FACE, "ruRU: a Cyrillic name draws in the client's Cyrillic font")
	Show(env, NAMES.korean)
	assert(Drawn(env, NameText(ns, "target")) == KOREAN_FACE, "ruRU: a Korean name draws in the game's Korean face")
	Clean(env, K, "ruRU")
end

print("names in other alphabets ok")
