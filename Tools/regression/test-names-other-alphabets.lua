-- test-names-other-alphabets.lua: on a German or English client a Cyrillic, Korean or Chinese name on the target and target-of-target frames draws in the game's own face for that alphabet, while a Latin name keeps KstyleUI's face, size and edge exactly as before (DC-20261206-3: a deDE tester saw Russian names as rows of boxes). The kit gives each text a font family whose roman face is KstyleUI's and whose other alphabets are the game's faces, keeps the text's colour, justification, spacing and indent when it does, and gives a Blizzard font object's other alphabets the same stand-ins, which Tooltips puts back when it turns off. A face that draws Cyrillic itself keeps Cyrillic text, a client's own alphabet takes the game's face whenever the chosen face lacks it, a chat window keeps its own font while its edit box and tabs take families, a text keeps its family until Blizzard hands it another font object, a family the client refuses leaves the face alone and is not asked for again, and a client without CreateFontFamily keeps setting the face alone.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local OWN = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\"
local CYRILLIC_FACE, KOREAN_FACE, CHINESE_FACE = "Fonts\\FRIZQT___CYR.TTF", "Fonts\\2002.TTF", "Fonts\\ARKai_T.ttf"
local TRADITIONAL_FACE = "Fonts\\blei00d.TTF"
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

-- Every client: a chosen face that lacks the client's own alphabet gives way to the game's face for it, a face with
-- Cyrillic keeps it, and the family has a member for each alphabet a name can use.
do
	local CINZEL, SERIF = OWN .. "CinzelNames-SemiBold.ttf", OWN .. "PTSerif-Regular.ttf"
	local NATIVE = {
		ruRU = { "russian", CYRILLIC_FACE },
		koKR = { "korean", KOREAN_FACE },
		zhCN = { "simplifiedchinese", CHINESE_FACE },
		zhTW = { "traditionalchinese", TRADITIONAL_FACE },
		deDE = { "traditionalchinese", TRADITIONAL_FACE },
	}
	for locale, want in pairs(NATIVE) do
		local env, K = W.New({ setup = function(e)
			e.GetLocale = function()
				return locale
			end
		end })
		local members = {}
		for _, standIn in ipairs(K.Locale.StandIns(CINZEL)) do
			members[standIn.alphabet] = standIn.path
		end
		assert(members[want[1]] == want[2], locale .. ": Cinzel's " .. want[1] .. " member is " .. want[2] .. ", got " .. tostring(members[want[1]]))
		local spelled = CINZEL:gsub("\\", "/"):lower()
		for _, standIn in ipairs(K.Locale.StandIns(spelled)) do
			if standIn.alphabet == want[1] then
				assert(standIn.path == want[2], locale .. ": " .. spelled .. " is Cinzel too, so its " .. want[1] .. " member is " .. want[2] .. ", got " .. tostring(standIn.path))
			end
		end
		for _, alphabet in ipairs({ "russian", "korean", "simplifiedchinese", "traditionalchinese" }) do
			assert(members[alphabet], locale .. ": the family has a " .. alphabet .. " member")
		end
		if locale == "ruRU" or locale == "deDE" then
			for _, standIn in ipairs(K.Locale.StandIns(SERIF)) do
				if standIn.alphabet == "russian" then
					assert(standIn.path == SERIF, locale .. ": PT Serif keeps its own Cyrillic, got " .. tostring(standIn.path))
				end
			end
		end
		Clean(env, K, locale .. " stand-ins")
	end
end

-- A family the client refuses leaves the face alone and is asked for once; one that answers with another of its
-- faces still takes the text; past the session's budget a new size keeps the face alone.
do
	local env, K = W.New({ setup = ModelFamilies })
	local Widgets, face = K.Widgets, K.Tokens.Font("names")
	local text = Widgets.Text(K.Scale.Root(), "names", "text")
	local model, asked = env.CreateFontFamily, 0
	env.CreateFontFamily = function()
		asked = asked + 1
		error("refused")
	end
	Widgets.ApplyFont(text, face, 21, "")
	Widgets.ApplyFont(text, face, 21, "")
	assert(asked == 1, "a refused family is asked for once per face, size and edge, got " .. asked)
	assert(text._state.Font and text._state.Font[1] == face, "and its text keeps the face alone")
	env.CreateFontFamily = function(name, members)
		local family = model(name, members)
		family:SetFont(family:GetFontObjectForAlphabet("russian"):GetFont())
		return family
	end
	Widgets.ApplyFont(text, face, 22, "")
	text:SetText(NAMES.russian)
	assert(Drawn(env, text) == CYRILLIC_FACE, "a family that answers with its Cyrillic face still takes the text")
	env.CreateFontFamily = model
	local last
	for height = 100, 1200 do
		last = K.Fonts.Family(face, height, "")
	end
	assert(last == nil, "past the budget a new size keeps the face alone")
	assert(K.Fonts.Family(face, 22, "") ~= nil, "and a family made before it stays")
	assert(#env._errors == 0, "no error: " .. tostring(env._errors[1]))
end

-- A text whose font was copied natively takes its family when the kit sets the same font.
do
	local env, K = W.New({ setup = ModelFamilies })
	local Widgets, face = K.Widgets, K.Tokens.Font("names")
	local text = Widgets.Text(K.Scale.Root(), "names", "text")
	Widgets.ApplyFont(text, face, 20, "")
	local copy = K.Scale.Root():CreateFontString(nil, "ARTWORK")
	copy:SetFont(text:GetFont())
	assert(select(2, copy:GetFont()) == select(2, text:GetFont()) and Widgets.FontSize(copy, 20) == Widgets.FontSize(text, 20), "the copy holds the very font the kit asks for")
	Widgets.ApplyFont(copy, face, 20, "")
	copy:SetText(NAMES.korean)
	assert(Drawn(env, copy) == KOREAN_FACE, "a text given the same font natively still takes the family")
	local window = env.CreateFrame("ScrollingMessageFrame", nil, K.Scale.Root())
	window:SetFont(face, Widgets.FontSize(window, 25), "")
	local model, made = env.CreateFontFamily, 0
	env.CreateFontFamily = function(...)
		made = made + 1
		return model(...)
	end
	Widgets.ApplyFont(window, face, 25, "")
	assert(made == 0 and window._state.Font, "a chat window that already has the font keeps it and spends no family")
	env.CreateFontFamily = model
	Clean(env, K, "copied font")
end

-- Chat: a window keeps setting its own font, as Blizzard's chat does (FontableFrameMixin.SetFont writes the window's
-- own copy of ChatFontNormal, whose family draws every alphabet), and its edit box and tab names take families.
do
	local C = dofile("Tools/regression/chat_env.lua")
	local env, K = C.New({ setup = ModelFamilies })
	K.Modules.Enable("Chat")
	env.RunTimers()
	local frame = env.ChatFrame1
	local function HasFamily(region)
		local object = region._state.FontObject and region._state.FontObject[1]
		return region._state.Font == nil and type(object) == "table" and rawget(object, "_members") ~= nil
	end
	assert(frame._state.Font and not HasFamily(frame), "a chat window sets its own font, never a family")
	assert(HasFamily(frame.editBox), "the edit box takes a family")
	assert(HasFamily(env.ChatFrame1Tab.Text), "the tab name takes a family, so a whisper tab draws the name's alphabet")
	local tabFamily = env.ChatFrame1Tab.Text._state.FontObject[1]
	assert(select(1, tabFamily:GetFontObjectForAlphabet("korean"):GetFont()) == KOREAN_FACE, "whose Korean member is the game's Korean face")
	env.FireEvent("UPDATE_CHAT_WINDOWS")
	frame:SetFont(frame:GetFont())
	env.RunTimers()
	assert(frame._state.Font and HasFamily(frame.editBox), "UPDATE_CHAT_WINDOWS writing the window's font back changes nothing")
	Clean(env, K, "chat")
end

-- A family text is kept while its family stays attached, whatever face the family answers with, and set again when
-- Blizzard hands the text another font object.
do
	local env, K = W.New({ setup = ModelFamilies })
	local model = env.CreateFontFamily
	env.CreateFontFamily = function(name, members)
		local family = model(name, members)
		family:SetFont(family:GetFontObjectForAlphabet("russian"):GetFont())
		return family
	end
	local Widgets, face = K.Widgets, K.Tokens.Font("names")
	local text = Widgets.Text(K.Scale.Root(), "names", "text")
	local function Attached()
		local count = 0
		for _, call in ipairs(text._calls) do
			if call.method == "SetFontObject" then
				count = count + 1
			end
		end
		return count
	end
	Widgets.ApplyFont(text, face, 24, "")
	local attachedOnce = Attached()
	assert(attachedOnce > 0, "the text took a family")
	Widgets.ApplyFont(text, face, 24, "")
	Widgets.ApplyFont(text, face, 24, "")
	assert(Attached() == attachedOnce, "the same font twice more attaches nothing, got " .. (Attached() - attachedOnce) .. " more")
	text:SetFontObject(env.CreateFont("GameFontNormal"))
	Widgets.ApplyFont(text, face, 24, "")
	text:SetText(NAMES.russian)
	assert(Drawn(env, text) == CYRILLIC_FACE, "after Blizzard hands the text another font object, the same font attaches the family again")
	Clean(env, K, "kept family")
end

-- Tooltips: the title font object's other alphabets take stand-ins at its size, and turning Tooltips off puts back
-- each member's own face, size and edge.
do
	local T = dofile("Tools/regression/tooltips_env.lua")
	local ORIGINAL = {
		russian = { "Fonts\\MORPHEUS_CYR.TTF", 14, "" },
		korean = { KOREAN_FACE, 12, "" },
		simplifiedchinese = { "Fonts\\ARHei.ttf", 16, "" },
	}
	local header
	local env, K = T.New({ setup = function(e)
		ModelFamilies(e)
		local members = { { alphabet = "roman", file = "Fonts\\FRIZQT__.TTF", height = 14, flags = "" } }
		for alphabet, font in pairs(ORIGINAL) do
			members[#members + 1] = { alphabet = alphabet, file = font[1], height = font[2], flags = font[3] }
		end
		header = e.CreateFontFamily("GameTooltipHeaderText", members)
		e.GameTooltipHeaderText = header
	end })
	K.Modules.Enable("Tooltips")
	env.RunTimers()
	local _, height, flags = header:GetFont()
	for alphabet in pairs(ORIGINAL) do
		local file, memberHeight, memberFlags = header:GetFontObjectForAlphabet(alphabet):GetFont()
		assert(memberHeight == height and memberFlags == flags, "Tooltips sets the title's " .. alphabet .. " member at the title's size and edge")
		if alphabet ~= "russian" then
			assert(file ~= "Fonts\\FRIZQT__.TTF" and file:sub(1, #OWN) ~= OWN or file == header:GetFont(), alphabet .. " keeps a face that has its glyphs, got " .. tostring(file))
		end
	end
	K.Modules.Disable("Tooltips")
	env.RunTimers()
	for alphabet, font in pairs(ORIGINAL) do
		local file, memberHeight, memberFlags = header:GetFontObjectForAlphabet(alphabet):GetFont()
		assert(file == font[1] and memberHeight == font[2] and memberFlags == font[3], "turning Tooltips off puts back the " .. alphabet .. " member's " .. font[1] .. " at " .. font[2] .. ", got " .. tostring(file) .. " at " .. tostring(memberHeight))
	end
	Clean(env, K, "tooltips")
end

print("names in other alphabets ok")
