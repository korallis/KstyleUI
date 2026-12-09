-- test-tooltips-role-fonts.lua: a Fonts by role pick reaches the tooltip text a player reads: the Names face on a unit tooltip's name line, and the Title face on the font object an item tooltip's first line takes (GameTooltipHeaderText, SharedTooltipTemplates.lua:16 at Gethe/wow-ui-source 9dc84f0); each starts in another face, so the pick is what changes it, and Default gives the default back.
local T = dofile("Tools/regression/tooltips_env.lua")

local FACE = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Inter-SemiBold.ttf"

local function Boot()
	local env, K = T.New({ setup = function(e) e.SetCallLog(false) end })
	K.Modules.Enable("Tooltips")
	env.RunTimers()
	return env, K
end

-- Hover(env, kind, first, second) shows the game tooltip as the player hovering a unit or an item sees it.
local function Hover(env, kind, first, second)
	local tip = env.GameTooltip
	T.BlizzardShow(tip, false)
	tip:SetOwner(env.UIParent, "ANCHOR_CURSOR")
	tip:ClearLines()
	tip:AddLine(first, 1, 1, 1)
	tip:AddLine(second, 1, 1, 1)
	T.BlizzardShow(tip, true)
	T.PostCall(env, tip, { type = env.Enum.TooltipDataType[kind], id = kind == "Unit" and 5 or 19019 })
	env.RunTimers()
	return tip
end

local function Face(object)
	return (object:GetFont())
end

do
	local env, K = Boot()
	local function NameFace()
		return Face(Hover(env, "Unit", "Valerin Longname", "Level 60 Human Mage")._left[1])
	end
	local default = NameFace()
	assert(default ~= FACE, "control: the unit tooltip's name line starts in another face than the pick, got " .. tostring(default))
	K.Options.Write("Appearance", "roleFontNames", FACE)
	env.RunTimers()
	assert(NameFace() == FACE, "the Names pick reaches the unit tooltip's name line, got " .. tostring(NameFace()))
	K.Options.Write("Appearance", "roleFontNames", "")
	env.RunTimers()
	assert(NameFace() == default, "Default gives the name line its face back, got " .. tostring(NameFace()))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

do
	local env, K = Boot()
	local function TitleFace()
		Hover(env, "Item", "Thunderfury, Blessed Blade of the Windseeker", "Binds when picked up")
		return Face(env.GameTooltipHeaderText)
	end
	local default = TitleFace()
	assert(default ~= FACE, "control: an item tooltip's title starts in another face than the pick, got " .. tostring(default))
	K.Options.Write("Appearance", "roleFontTitle", FACE)
	env.RunTimers()
	assert(TitleFace() == FACE, "the Title pick reaches the font object an item tooltip's title line takes, got " .. tostring(TitleFace()))
	K.Options.Write("Appearance", "roleFontTitle", "")
	env.RunTimers()
	assert(TitleFace() == default, "Default gives the title its face back, got " .. tostring(TitleFace()))
	assert(#env._errors == 0, tostring(env._errors[1]))
end
print("tooltips role fonts ok")
