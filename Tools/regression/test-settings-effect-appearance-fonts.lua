-- test-settings-effect-appearance-fonts.lua: each Fonts by role row (Appearance) redraws the text of its role, live and the same as a fresh load, wherever a player reads that role, under both HUD styles: Display, Capitals, Body and Caption in the setup window, Heading in Layout Mode, Number and Time on the minimap, Timer on the player's buffs, Names on a unit's tooltip, and Title on an item's tooltip and a KstyleUI tooltip; setting the row back to Default restores the look; a KstyleUI tooltip left open draws as one hovered again through Text size, HUD style and Title font writes.
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Appearance"
local FONTS = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\"

-- A face no style draws the role in by default. The capitals faces draw no shadow, so a capitals role takes the other
-- capitals face: going to a shadowed face and back leaves the shadow colour behind (a widget kit trace the part
-- report lists), which would read as a restore failure unrelated to the row.
local PICK = {
	roleFontDisplay = "Inter-SemiBold.ttf", roleFontHeading = "Inter-SemiBold.ttf", roleFontCaps = "CinzelCaps-Medium.ttf",
	roleFontNames = "Inter-SemiBold.ttf", roleFontBody = "Inter-SemiBold.ttf", roleFontCaption = "Inter-SemiBold.ttf",
	roleFontNumber = "Inter-SemiBold.ttf", roleFontTime = "Inter-SemiBold.ttf", roleFontTimer = "Inter-SemiBold.ttf",
	roleFontTitle = "Inter-SemiBold.ttf",
}

local function Pick(row, current, key)
	if not PICK[key] then return Effect.Values(row, current) end
	return { FONTS .. PICK[key] }
end

local function Quiet(e)
	e.SetCallLog(false)
end

-- TooltipFonts(env) -> the font each line of the game tooltip draws in, and the font object its first line takes
-- (GameTooltipHeaderText, textLeft1Font, Blizzard_SharedXML/SharedTooltipTemplates.xml:12 at 9dc84f0). The engine places
-- a tooltip's left lines and sizes the tooltip itself; the pinned source anchors neither (SharedTooltipTemplates.xml:35-44),
-- so the stand-in lines have no rect and the tooltip contexts are judged by the font the lines carry, as
-- test-tooltips-role-fonts.lua proves the player sees it.
local function TooltipFonts(env)
	local out = {}
	for i, line in ipairs(env.GameTooltip._left or {}) do
		local text = line:GetText()
		if text and text ~= "" then
			local face, size, flags = line:GetFont()
			out[#out + 1] = "GameTooltip line " .. i .. " font=" .. tostring(face) .. " " .. tostring(size) .. " " .. tostring(flags)
		end
	end
	local face, size, flags = env.GameTooltipHeaderText:GetFont()
	out[#out + 1] = "GameTooltipHeaderText=" .. tostring(face) .. " " .. tostring(size) .. " " .. tostring(flags)
	return out
end

-- The player hovers a unit; the tooltip is built at each hover, so the show hovers again at every look.
local UNIT_TOOLTIP = {
	"a unit's tooltip", { "roleFontNames" }, observe = TooltipFonts,
	function(saved)
		local T = dofile("Tools/regression/tooltips_env.lua")
		local env, K = T.New({ saved = saved, setup = Quiet })
		K.Modules.Enable("Tooltips")
		env.RunTimers()
		return env, K
	end,
	function(env)
		local T = dofile("Tools/regression/tooltips_env.lua")
		local tip = env.GameTooltip
		T.BlizzardShow(tip, false)
		tip:SetOwner(env.UIParent, "ANCHOR_CURSOR")
		tip:ClearLines()
		tip:AddLine("Valerin Longname", 0.2, 0.7, 0.4)
		tip:AddLine("Level 60 Human Mage", 1, 1, 1)
		T.BlizzardShow(tip, true)
		T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Unit, id = 5 })
		env.RunTimers()
	end,
}

-- The player hovers an item: its title is no one's name, so it draws in the Title font once the player picks one. The
-- stand-in lines do not inherit GameTooltipHeaderText, so TooltipFonts reads that object as well as the lines.
local ITEM_TOOLTIP = {
	"an item's tooltip", { "roleFontTitle" }, UNIT_TOOLTIP[3], observe = TooltipFonts,
	function(env)
		local T = dofile("Tools/regression/tooltips_env.lua")
		local tip = env.GameTooltip
		T.BlizzardShow(tip, false)
		tip:SetOwner(env.UIParent, "ANCHOR_CURSOR")
		tip:ClearLines()
		tip:AddLine("Thunderfury, Blessed Blade of the Windseeker", 1, 0.5, 0)
		tip:AddLine("Binds when picked up", 1, 1, 1)
		T.BlizzardShow(tip, true)
		T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Item, id = 19019 })
		env.RunTimers()
	end,
}

-- A KstyleUI tooltip, such as a settings row's, shown again at every look.
local KIT_TOOLTIP = {
	"a KstyleUI tooltip", { "roleFontTitle" },
	function(saved)
		local W = dofile("Tools/regression/widget_env.lua")
		return W.New({ saved = saved, setup = Quiet })
	end,
	function(env, K)
		local tip = K.Widgets.Tooltip()
		tip:Hide()
		tip:SetOwner(K.Scale.Root(), "ANCHOR_CURSOR")
		tip:AddTitle("Rail seat")
		tip:AddLine("The known ability this seat of the cooldown rail shows.")
		tip:Show()
		env.RunTimers()
	end,
}

-- Each scene is a boot(saved) -> env, K that leaves the role's text on screen, an optional show replayed at every look,
-- and the Fonts by role keys read there. Text size is the sibling that redraws every scene's text but the buffs', which
-- take their size and outline from the Auras module; there the Number font, which redraws the buffs' counts, is.
-- The setup window's one caption is the welcome's version, which a checkout leaves blank (Core/Setup/Window.lua keeps
-- the packager's @project-version@ marker off screen), so the scene runs as the packaged release players install.
local PACKAGED_VERSION = "v0.6.0"
local SCENES = {
	{
		"the setup window", { "roleFontDisplay", "roleFontCaps", "roleFontBody", "roleFontCaption" },
		function(saved)
			local W = dofile("Tools/regression/widget_env.lua")
			local env, K = W.New({ saved = saved, setup = Quiet })
			K.VERSION = PACKAGED_VERSION
			K.Setup.Open(false)
			env.RunTimers()
			local caption = K.Setup.window.pages[1].branded.version
			assert(caption:IsVisible() and caption:GetText() == PACKAGED_VERSION, "the welcome shows the packaged version as its caption")
			return env, K
		end,
	},
	{
		"Layout Mode", { "roleFontHeading" },
		function(saved)
			local W = dofile("Tools/regression/widget_env.lua")
			local env, K = W.New({ saved = saved, setup = Quiet })
			local sample = env.CreateFrame("Frame", nil, K.Scale.Root())
			K.Widgets.Size(sample, 100, 50)
			K.Layout.Register(sample, "appearance.sample", { anchor = "CENTER", x = 0, y = 0 })
			K.Layout.Enter()
			env.RunTimers()
			return env, K
		end,
	},
	{
		"the minimap", { "roleFontNumber", "roleFontTime" },
		function(saved)
			local M = dofile("Tools/regression/minimap_env.lua")
			local env, K = M.New({ saved = saved, setup = Quiet })
			K.Modules.Enable("Minimap")
			M.Settle(env)
			return env, K
		end,
	},
	{
		"the player's buffs", { "roleFontTimer" }, control = "roleFontNumber",
		function(saved)
			local A = dofile("Tools/regression/auras_env.lua")
			local env, K = A.New({ saved = saved, setup = Quiet })
			K.Modules.Enable("Auras")
			env.RunTimers()
			local container, group = A.Container(env, "HELPFUL")
			local key
			for name, each in pairs(container._groups) do
				if each == group then key = name end
			end
			A.Assign(env, container, key, 2)
			for _, button in ipairs(A.Buttons(container)) do
				if button._aura then A.Remaining(env, button, 95) end
			end
			A.Stacks(env, group.active[1], 3)
			env.RunTimers()
			return env, K
		end,
	},
	UNIT_TOOLTIP,
	ITEM_TOOLTIP,
	KIT_TOOLTIP,
}

-- resolved: under Frames a fresh load replays the kit's corner brackets (seen in Layout Mode) through Widgets.Reanchor
-- from the stub's GetPoint, so the same anchor reads ("BOTTOMLEFT", f, "BOTTOMLEFT", nil, nil) there and without offsets
-- live.
local results, keys = {}, {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, scene in ipairs(SCENES) do
		local family = {}
		for _, key in ipairs(scene[2]) do
			family[key] = true
			keys[key] = true
		end
		results[#results + 1] = Effect.Judge({
			module = MODULE, resolved = true, label = "Fonts by role under " .. style .. ", " .. scene[1], boot = scene[3], show = scene[4],
			profile = { HudStyle = { style = style } }, control = scene.control or "fontScale", observe = scene.observe,
			match = function(key) return family[key] end, values = Pick,
		})
	end
end

-- A KstyleUI tooltip left open draws what the same tooltip hovered again draws: through a Text size change and a HUD
-- style change, which restyle every text by its role (the title's is Body), its title keeps a saved Title font; and a
-- Title font written while it is open reaches it, the face and the spacing of its capitals alike (Alegreya Sans spaces
-- them, Tooltip.lua Tracked). The hovered title drawn in the picked face is the positive control that the comparison
-- reads the face at all.
local function OpenTooltip(env, K)
	local tip = K.Widgets.Tooltip()
	tip:Hide()
	tip:SetOwner(K.Scale.Root(), "ANCHOR_CURSOR")
	tip:AddTitle("Rail seat")
	tip:AddCaption("Cooldowns")
	tip:AddLine("The known ability this seat of the cooldown rail shows.")
	tip:Show()
	env.RunTimers()
	return tip
end

local function TooltipLines(tip)
	local out = {}
	for i, line in ipairs(tip.used) do
		local face, size, flags = line.left:GetFont()
		out[i] = table.concat({ line.kind, tostring(face), tostring(size), tostring(flags), tostring(line.left:GetText()) }, " | ")
	end
	return out
end

local stale = {}
local function KeptOpen(label, profile, face, act)
	local W = dofile("Tools/regression/widget_env.lua")
	local env, K = W.New({ saved = Effect.FreshSaved(profile), setup = Quiet })
	local tip = OpenTooltip(env, K)
	act(K)
	env.RunTimers()
	local open = TooltipLines(tip)
	local hovered = TooltipLines(OpenTooltip(env, K))
	local title = (tip.used[1].left:GetFont())
	if title ~= FONTS .. face then stale[#stale + 1] = label .. ": a fresh hover draws the title in " .. tostring(title) .. ", not " .. face end
	for i = 1, math.max(#open, #hovered) do
		if open[i] ~= hovered[i] then
			stale[#stale + 1] = label .. ": the open tooltip draws " .. tostring(open[i]) .. "; hovered again, " .. tostring(hovered[i])
		end
	end
end

local TITLE = PICK.roleFontTitle
local SAVED_TITLE = { Appearance = { roleFontTitle = FONTS .. TITLE } }
KeptOpen("Title font saved, then Text size 1.1", SAVED_TITLE, TITLE, function(K) K.Options.Write("Appearance", "fontScale", 1.1) end)
KeptOpen("Title font saved, then HUD style Frames", SAVED_TITLE, TITLE, function(K) K.Options.Write("HudStyle", "style", "frames") end)
for _, face in ipairs({ TITLE, "AlegreyaSansTabular-Bold.ttf" }) do
	KeptOpen("tooltip open, then Title font " .. face, {}, face, function(K) K.Options.Write("Appearance", "roleFontTitle", FONTS .. face) end)
end

local candidates = {}
for key in pairs(keys) do candidates[#candidates + 1] = key end
table.sort(candidates)
Effect.Print(results)
local problems = Effect.Covered(results, candidates)
for _, text in ipairs(stale) do problems[#problems + 1] = text end
Effect.Assert(results, problems)

print("appearance role fonts settings effect ok")
