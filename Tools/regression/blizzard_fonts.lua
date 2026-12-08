-- blizzard_fonts.lua: the Blizzard font objects the stand-ins use, made as their XML defines them.
--
--   local Fonts = dofile("Tools/regression/blizzard_fonts.lua")
--   Fonts.Make(env, "GameTooltipText")   -- env.GameTooltipText, a Font, or a font family once env.ModelFontFamilies ran
--
-- Each is read from Blizzard_Fonts_Shared/Shared/FontStyles.xml and Fonts.xml at Forever 9dc84f0 and flattened through
-- its inherits: the font family's member faces, the member shadow, and the style's colour and justification. A shadow
-- colour leaves alpha at UI.xsd's ColorType default of 1 (:311). What the XML leaves out stays unset, so a strict
-- environment answers its test-only default (TEST_DEFAULT_LOOK): SystemFont_Shadow_Small gives no shadow offset, and the
-- tooltip families give no shadow. GameFontNormal's and GameFontNormalSmall's NORMAL_FONT_COLOR is an engine colour the
-- source does not define, so their colour is an engine look (env.EngineLook): in a strict environment it is defined, so
-- SetFontObject hands it over, and read from the stub's test-only table. A loose environment answers none of these.

local Fonts = {}

local function Members(roman, korean, simplified, traditional, russian)
	return {
		{ alphabet = "roman", file = "Fonts\\FRIZQT__.TTF", height = roman, flags = "" },
		{ alphabet = "korean", file = "Fonts\\2002.TTF", height = korean, flags = "" },
		{ alphabet = "simplifiedchinese", file = simplified[1], height = simplified[2], flags = "" },
		{ alphabet = "traditionalchinese", file = traditional[1], height = traditional[2], flags = "" },
		{ alphabet = "russian", file = "Fonts\\FRIZQT___CYR.TTF", height = russian, flags = "" },
	}
end

local BLACK = { 0, 0, 0, 1 }

local FAMILIES = {
	-- Fonts.xml:39
	SystemFont_Shadow_Small = {
		members = Members(10, 11, { "Fonts\\ARKai_T.ttf", 15 }, { "Fonts\\blei00d.TTF", 15 }, 10),
		shadowColor = BLACK,
	},
	-- Fonts.xml:275
	SystemFont_Shadow_Med1 = {
		members = Members(12, 12, { "Fonts\\ARKai_T.ttf", 15 }, { "Fonts\\blei00d.TTF", 15 }, 12),
		shadowColor = BLACK,
		shadowOffset = { 1, -1 },
	},
	-- Fonts.xml:597
	SystemFont_Shadow_Large = {
		members = Members(16, 14, { "Fonts\\ARKai_T.ttf", 17 }, { "Fonts\\blei00d.TTF", 17 }, 16),
		shadowColor = BLACK,
		shadowOffset = { 1, -1 },
	},
	-- Fonts.xml:1273
	GameTooltipHeader = {
		members = Members(14, 12, { "Fonts\\ARKai_T.ttf", 16 }, { "Fonts\\blei00d.TTF", 16 }, 14),
	},
	-- Fonts.xml:1385
	Tooltip_Med = {
		members = Members(12, 13, { "Fonts\\ARHei.ttf", 13 }, { "Fonts\\bHEI00M.TTF", 13 }, 12),
	},
	-- Fonts.xml:1403
	Tooltip_Small = {
		members = Members(10, 13, { "Fonts\\ARHei.ttf", 12 }, { "Fonts\\bHEI00M.TTF", 12 }, 10),
	},
}

local STYLES = {
	GameFontNormal = { family = "SystemFont_Shadow_Med1", engineColor = "NORMAL_FONT_COLOR" }, -- FontStyles.xml:50-51
	GameFontNormalSmall = { family = "SystemFont_Shadow_Small", engineColor = "NORMAL_FONT_COLOR" }, -- FontStyles.xml:56-57
	GameFontHighlightLarge = { family = "SystemFont_Shadow_Large", color = { 1, 1, 1, 1 } }, -- FontStyles.xml:196, 172
	GameFontDisableLarge = { family = "SystemFont_Shadow_Large", color = { 0.5, 0.5, 0.5, 1 } }, -- FontStyles.xml:200, 172
	GameTooltipHeaderText = { family = "GameTooltipHeader", color = { 1, 1, 1, 1 }, justifyH = "LEFT" }, -- FontStyles.xml:314
	GameTooltipText = { family = "Tooltip_Med", color = { 1, 1, 1, 1 }, justifyH = "LEFT" }, -- FontStyles.xml:317
	GameTooltipTextSmall = { family = "Tooltip_Small", color = { 1, 1, 1, 1 }, justifyH = "LEFT" }, -- FontStyles.xml:320
}

local function Dress(font, family)
	if family.shadowColor then
		font:SetShadowColor(unpack(family.shadowColor))
	end
	if family.shadowOffset then
		font:SetShadowOffset(unpack(family.shadowOffset))
	end
end

-- Make(env, name) -> the Blizzard font object of that name, made once per environment. Once env.ModelFontFamilies has
-- run it is a font family whose members carry the XML's faces and shadow; before, a Font with the roman face. A face
-- without the outline attribute has UI.xsd's outline default NONE (:506), which is no flags.
function Fonts.Make(env, name)
	local style = assert(STYLES[name], "no Blizzard font " .. tostring(name) .. " in Tools/regression/blizzard_fonts.lua")
	local made = rawget(env, name)
	if type(made) == "table" and rawget(made, "_type") == "Font" then
		return made
	end
	local family = FAMILIES[style.family]
	local font
	if env.CreateFontFamily then
		font = env.CreateFontFamily(name, family.members)
		for _, member in ipairs(family.members) do
			Dress(font:GetFontObjectForAlphabet(member.alphabet), family)
		end
	else
		font = env.CreateFont(name)
		font:SetFont(family.members[1].file, family.members[1].height, family.members[1].flags)
	end
	Dress(font, family)
	if style.color then
		font:SetTextColor(unpack(style.color))
	elseif style.engineColor then
		env.EngineLook(font, "TextColor", style.engineColor)
	end
	if style.justifyH then
		font:SetJustifyH(style.justifyH)
	end
	return font
end

return Fonts
